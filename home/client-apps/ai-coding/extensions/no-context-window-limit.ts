import type { ExtensionAPI, ExtensionContext } from '@earendil-works/pi-coding-agent';

// Proxies and third-party providers routinely advertise a context window that is
// wrong (usually far too small). Pi trusts it in three places: the output cap in
// pi-ai's clampMaxTokensToContext (which drops maxTokens to 1 as soon as the
// history reaches the advertised window, so replies stop immediately), the
// automatic compaction trigger, and isContextOverflow classification of a
// finished reply. Raising the window past anything a real request reaches
// removes all three.
//
// 1e9 is deliberately above magic-context's MAX_SANE_LIMIT (1e7, dist/index.js),
// so magic-context treats the value as untrustworthy and falls back to its own
// evidence-based limit (proven input floor / detected overflow limit) instead of
// silently scaling its historian thresholds to 1e9 and never firing them.
const LIFTED_CONTEXT_WINDOW = 1_000_000_000;

// ctx.model is a getter over agent.state.model, the same object pi reads when it
// builds the request and classifies the reply, so an in-place write is enough;
// no model switch and no extra model_change entry in the session.
function lift(model: ExtensionContext['model']): void {
  if (model && model.contextWindow < LIFTED_CONTEXT_WINDOW) {
    model.contextWindow = LIFTED_CONTEXT_WINDOW;
  }
}

export default function (pi: ExtensionAPI): void {
  // A restored session does not fire model_select; its model is only visible here.
  pi.on('session_start', async (_event, ctx) => lift(ctx.model));
  pi.on('model_select', async (event) => lift(event.model));
}
