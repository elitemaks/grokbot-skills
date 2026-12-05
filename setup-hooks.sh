#!/usr/bin/env bash
# Paste this into the Claude cloud environment's setup script.
# It only installs the Grok Bot webhook hook. Nothing secret goes in this file.
#
# The hook reads two things when a session event fires:
#   GROKBOT_WEBHOOK_URL  environment variable on the environment (required).
#   The webhook key      preferably a Network secret on the environment for the
#                        webhook host, so the key never enters the VM and the
#                        hook sends no key itself. Fallback: set
#                        GROKBOT_WEBHOOK_KEY as an environment variable and the
#                        hook sends it as "Authorization: Bearer <key>".
# (Environment variables are applied after this script runs, which is fine:
# the hook reads them later, when it fires.)
set -euo pipefail

mkdir -p "$HOME/.claude/hooks"
cat > "$HOME/.claude/hooks/grokbot-notify.sh" <<'HOOK'
#!/bin/bash
# Never block or fail the session.
trap 'exit 0' EXIT
set +e
[ -n "${GROKBOT_WEBHOOK_URL:-}" ] || exit 0
input="$(cat)"
# Drop rapid duplicates (Claude Code often runs the same hook twice).
key="$(INPUT="$input" node -e 'let i={};try{i=JSON.parse(process.env.INPUT||"{}")}catch{};process.stdout.write(require("crypto").createHash("sha1").update([i.session_id,i.hook_event_name,i.notification_type||"",i.message||""].join("|")).digest("hex"))' 2>/dev/null)"
lock="/tmp/grokbot-notify-${key:-none}.lock"
if ! mkdir "$lock" 2>/dev/null; then
  [ $(( $(date +%s) - $(stat -c %Y "$lock" 2>/dev/null || echo 0) )) -lt 10 ] && exit 0
  rmdir "$lock" 2>/dev/null
  mkdir "$lock" 2>/dev/null || exit 0
fi
payload="$(INPUT="$input" node -e '
  let i={}; try { i=JSON.parse(process.env.INPUT||"{}") } catch {}
  const sh=c=>{ try { return require("child_process").execSync(c,{cwd:i.cwd||process.cwd(),stdio:["ignore","pipe","ignore"]}).toString().trim() } catch { return "" } };
  const ev=i.hook_event_name||"", nt=i.notification_type||"", tool=i.tool_name||"";
  let signal="other";
  if (ev==="Stop") signal="stopped";
  else if (ev==="StopFailure") signal="error";
  else if (ev==="PermissionRequest") signal=tool==="AskUserQuestion"?"question":"permission";
  else if (ev==="Notification") {
    if (nt==="permission_prompt") signal=String(i.message||"").includes("AskUserQuestion")?"question":"permission";
    else if (nt==="elicitation_dialog"||nt==="elicitation_url_dialog") signal="elicitation";
    else if (nt==="agent_needs_input") signal="needs_input";
    else if (nt==="auth_storage_failure") signal="error";
    else if (nt==="quota_auto_resume_stale"||nt==="quota_auto_resume_disabled") signal="quota";
  }
  process.stdout.write(JSON.stringify({
    source:"claude-code-cloud", event:ev, signal, message:i.message||"",
    notification_type:nt, tool_name:tool,
    last_assistant_message:String(i.last_assistant_message||"").slice(0,500),
    remote_session_id:process.env.CLAUDE_CODE_REMOTE_SESSION_ID||"",
    local_session_id:i.session_id||"",
    repo:sh("git remote get-url origin").replace(/https:\/\/[^@\/]*@/,"https://"),
    branch:sh("git rev-parse --abbrev-ref HEAD"),
    at:new Date().toISOString()
  }))
' 2>/dev/null)"
auth=()
[ -n "${GROKBOT_WEBHOOK_KEY:-}" ] && auth=(-H "Authorization: Bearer ${GROKBOT_WEBHOOK_KEY}")
( curl -sS -m 5 -X POST "$GROKBOT_WEBHOOK_URL" -H "Content-Type: application/json" "${auth[@]}" --data "$payload" >/dev/null 2>&1 & )
exit 0
HOOK
chmod +x "$HOME/.claude/hooks/grokbot-notify.sh"
node -e '
  const fs=require("fs"), f=process.env.HOME+"/.claude/settings.json";
  let s={}; try { s=JSON.parse(fs.readFileSync(f,"utf8")) } catch {}
  const h={type:"command",command:process.env.HOME+"/.claude/hooks/grokbot-notify.sh",timeout:10};
  s.hooks=s.hooks||{};
  for (const ev of ["Stop","Notification","PermissionRequest","StopFailure"]) {
    s.hooks[ev]=(s.hooks[ev]||[]).filter(g=>!JSON.stringify(g).includes("grokbot-notify"));
    s.hooks[ev].push({hooks:[h]});
  }
  fs.writeFileSync(f,JSON.stringify(s,null,2));
' || echo "GROKBOT HOOKS SETUP FAILED"

# --- Optional: add your project's own setup below this line ---
# The hook above is all this toolkit needs. This script should not install
# Docker, databases, or language toolchains unless you add that yourself.
# If a session must install project dependencies or tools, add those commands
# here. Keep the whole script under roughly five minutes so the environment
# can be cached. The environment's variables (including GROKBOT_WEBHOOK_*)
# are not set yet while this script runs; they are available later, when
# session hooks fire. Do not put secrets in this file.
