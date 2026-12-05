// Agents habitually end a command with `| tail -n 20` (or `| head`) so they read
// less output. Whatever gets cut is gone, and a fact that lived there has to be
// re-produced by running the command again. Redirect the whole output to a file
// instead; the agent can then read any part of it with `tail file`.

import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

// Only a pipeline that ends in the truncator is blocked: `tail -n50 build.log`
// on a file stays legal, and so does `cmd | tail -n20 | grep x`, where the
// truncated result is only an intermediate step.
const ENDS_WITH_TRUNCATOR = /\|\s*(?:sudo\s+)?(?:tail|head)\b[^|;&\n]*$/;

const REASON =
  "Piping command output into tail/head is blocked: everything outside the shown lines is discarded, " +
  "and any fact cut away has to be re-produced by rerunning the command. " +
  "Redirect the full output to a file instead, e.g. `cmd > ~/.cache/ai-agent/out.log 2>&1`, " +
  "then read it with `tail -n 50 ~/.cache/ai-agent/out.log` or any other reader.";

export default function noOutputTruncation(pi: ExtensionAPI): void {
  pi.on("before_agent_start", (event) => {
    event.systemPromptOptions.sections.command_output_guard = `# 命令输出限制

- **禁止**用 \`| tail\`、\`| head\` 收尾截断命令输出，该用法会被直接拦截。被截掉的部分丢失后只能重跑命令才能再看到
- 输出还要继续交给后面的命令处理时（如 \`... | tail -n 20 | grep x\`）不受限制，只有截断就是终点时才算违规
- 把完整输出重定向到文件，再按需读取文件：

  \`\`\`bash
  cmd > ~/.cache/ai-agent/output.log 2>&1
  tail -n 50 ~/.cache/ai-agent/output.log
  \`\`\`

- 直接读取已有文件时用 \`tail\`/\`head\` 不受限制，只有把命令通过管道接给它们才被禁止`;
  });

  pi.on("tool_call", async (event, _ctx) => {
    if (event.toolName !== "bash") return undefined;

    const command = event.input.command as string;
    if (!ENDS_WITH_TRUNCATOR.test(command)) return undefined;

    return { block: true, reason: REASON };
  });
}
