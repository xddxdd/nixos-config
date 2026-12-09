import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import type { ExtensionAPI } from '@earendil-works/pi-coding-agent';
import { getAgentDir } from '@earendil-works/pi-coding-agent';

type LastModel = { provider: string; id: string };

// settings.json is nix-managed, so the last-used model is persisted here instead.
function statePath(): string {
  return join(getAgentDir(), 'last-model.json');
}

function loadLastModel(): LastModel | undefined {
  if (!existsSync(statePath())) return undefined;
  try {
    const parsed = JSON.parse(readFileSync(statePath(), 'utf-8')) as Partial<LastModel>;
    if (typeof parsed.provider === 'string' && typeof parsed.id === 'string') {
      return { provider: parsed.provider, id: parsed.id };
    }
  } catch {
    // Corrupt state: fall back to the configured default.
  }
  return undefined;
}

function saveLastModel(model: LastModel): void {
  try {
    writeFileSync(statePath(), JSON.stringify(model, null, 2), 'utf-8');
  } catch {
    // Best-effort: a persistence failure must not break model switching.
  }
}

export default function lastModel(pi: ExtensionAPI): void {
  // Record explicit user choices (/model, Ctrl+P). "resume" (resumed session)
  // is skipped so an old session's model does not leak into new sessions.
  pi.on('model_select', async (event) => {
    if (event.source === 'set' || event.source === 'cycle') {
      saveLastModel({ provider: event.model.provider, id: event.model.id });
    }
  });

  pi.on('session_start', async (event, ctx) => {
    // Subagent children (pi-subagents runner sessions) bind extensions in
    // print mode; their model must stay whatever the launch specified.
    // Tradeoff: manual `pi -p` (also print mode) no longer restores the
    // last-used model and falls back to the settings default.
    if (ctx.mode !== 'tui') return;
    // pi-web also binds extensions in "tui" mode, and when we switch the model
    // under it, its own startup-model apply step sees the session no longer
    // built on the model the web UI requested and skips it, so the web-chosen
    // model is lost. The service unit marks the process with these env vars.
    if (process.env.PI_WEB_ALLOWED_HOSTS) return;
    if (event.reason !== 'startup' && event.reason !== 'new') return;
    // Resumed sessions restore their own recorded model; only fresh sessions
    // (no messages yet) get the last-used model applied over the settings default.
    if (ctx.sessionManager.getBranch().some((entry) => entry.type === 'message')) return;
    const last = loadLastModel();
    if (!last) return;
    const model = ctx.modelRegistry
      .getAvailable()
      .find((m) => m.provider === last.provider && m.id === last.id);
    if (!model) return;
    if (
      ctx.model &&
      ctx.model.provider === model.provider &&
      ctx.model.id === model.id
    ) {
      return;
    }
    try {
      await pi.setModel(model);
    } catch {
      // No auth configured for that provider: keep the settings default.
    }
  });
}
