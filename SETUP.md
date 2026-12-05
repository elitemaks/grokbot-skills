# Setup

Follow this runbook in order when the user asks you to set up Claude cloud coding for a project. The short human overview is in [README.md](README.md).

## Setup (in order)

**1. Toolkit, launcher, checkout.** Clone this repo into its own folder and run `./install.sh`. It links `claude-cloud` into `~/.local/bin`, or into `INSTALL_DIR`, and never overwrites an existing `claude-cloud`. If the folder is not on `PATH`, always call the launcher by its full path (also in the routine prompt). Saving `SKILL.md` as a Grok Bot skill named `grokbot-claude-cloud` is recommended but optional: if you skip it, point the routine prompt at the `SKILL.md` file path. If a skill with that name already exists, save under another name (change `name:` in the frontmatter and use that name in the routine prompt) or skip saving and use the file path; never overwrite the existing skill. Then clone the project repo into a checkout folder; do this first, because the routine prompt needs the path.

If the project repo is private, clone it with `GH_TOKEN` using Basic auth and `x-access-token`, from that environment variable, never in the URL or `.git/config`:

```bash
git -c http.extraHeader="Authorization: Basic $(printf 'x-access-token:%s' "$GH_TOKEN" | base64 -w0)" clone https://github.com/OWNER/REPO.git
```

If the clone still fails, `git init` plus `git remote add origin https://github.com/ME/APP.git` is enough: the launcher only checks that `origin` is a github.com URL. Add `.claude/settings.local.json` to the checkout's `.git/info/exclude` so the file in step 6 never gets committed.

"Current GitHub repo" means: `origin` is `https://github.com/OWNER/REPO`, the Claude GitHub app has access to that repo, and the checked-out branch exists on GitHub. The cloud session clones from GitHub, not from your files, so push local commits first. If the app has no access, the session is uploaded as a bundle with no `origin`, and pushes fail.

**2. Log in to Claude Code, and check which account.** Run `env -u CLAUDE_CODE_OAUTH_TOKEN claude auth status --text` (the launcher unsets that variable so it uses the full login, and the check must match). If not logged in, run `env -u CLAUDE_CODE_OAUTH_TOKEN claude auth login`, show the user the URL and take the code on a secure card. Confirm the email shown is the account the user uses at claude.ai (the GitHub connection and the environments belong to that account). Anthropic's docs say a `claude setup-token` token cannot establish Remote Control sessions, so a full login is required.

**3. Check that Claude can see the repo (before any other browser work).** In the bot's browser open [claude.ai/code](https://claude.ai/code), sign in, and open the environment dialog's repository picker (see the manual steps below). If the project repo is missing, install or extend the Claude GitHub app for that repo's owner at [github.com/apps/claude](https://github.com/apps/claude) (pick the repo under "Only select repositories"), reload, and check again. Do not continue until the repo is listed.

**4. Create the webhook routine.** Create a routine with a **webhook trigger** from [`webhook-prompt.md`](webhook-prompt.md), filling in the launcher path, the skill name or the `SKILL.md` file path, and the checkout path. The routine tool returns the webhook **URL**; use that as `GROKBOT_WEBHOOK_URL`. The **key** is a secure value the browser can fill into the Network secret field — fill it there, and never print it or paste it into chat. Requests to the URL need `Authorization: Bearer <key>`. The webhook host is `api2.cursor.sh` (public docs: `https://api2.cursor.sh/automations/webhook/<routine-id>`); if the URL shows another host, use that host below.

**5. Create the Claude cloud environment** in the bot's browser, with the clicks under [Manual steps](#manual-steps-create-the-environment). The values:

| Setting | Value |
| --- | --- |
| Name | e.g. `my-app` |
| Repository | the project repo (the dialog may prefill the last-used repo: remove it if it is wrong) |
| Network access | **Limited** (the default), leave **Allow package managers** checked, and add `api2.cursor.sh` as an allowed domain |
| Environment variable | `GROKBOT_WEBHOOK_URL` = the routine URL |
| Setup script | the short snippet below, which downloads [`setup-hooks.sh`](setup-hooks.sh) from this repo at a pinned commit |
| Network secret | the webhook key, Bearer, host `api2.cursor.sh`, filled by the browser as a secure value |

Store the key as a **network secret**, not an environment variable: variables are a plain text box anyone using the environment can read, while a network secret is attached by Anthropic's agent proxy and never enters the VM. This was tested end to end: the stop alert arrived with the key stored only as a network secret. (Fallback only if that fails: environment variable `GROKBOT_WEBHOOK_KEY`, which anyone using the environment can read.)

Paste this into the Setup script box (it is short enough to type). It downloads `setup-hooks.sh` from this public repo at commit `da3b93552172ddde3d9375b8e80cd149306acc76` and runs it. Do not point it at `main`: a pinned commit stays reproducible if the file on `main` changes. Leave **Allow package managers** checked (the default); Anthropic's default allowlist already includes `raw.githubusercontent.com`, so you do not need to add it. Optional project installs go below the snippet.

```bash
#!/usr/bin/env bash
set -euo pipefail
curl -fsSL https://raw.githubusercontent.com/elitemaks/grokbot-skills/da3b93552172ddde3d9375b8e80cd149306acc76/setup-hooks.sh | bash
```

**6. Point the CLI at that environment.** In the environment dropdown (the first control under the message box), find the environment you just created: it may be at the top level or under **More**. The row for its name has a hidden attribute `data-star-key="cloud:env_…"`. Copy the `env_…` part into the checkout's `.claude/settings.local.json`:

```json
{ "remote": { "defaultEnvironmentId": "env_..." } }
```

This is a page detail and may change. Anthropic's settings docs say a repo's project settings take precedence over the user default, and the setting is valid in any settings file for `env_` ids.

If that attribute is missing, the last resort is `/remote-env` in the Claude Code CLI, which writes a **global** default to `~/.claude/settings.json`. On a shared computer: note the current `remote.defaultEnvironmentId` if any, pick the new environment, copy the id into the project file above, then put the user settings back as they were. On a computer used only for this bot you may leave the user setting. The CLI has no command to list environments or pick one by name (`--environment` is for self-hosted `ccpool_` ids).

**7. Smoke test.** Run `claude-cloud <checkout> "Add a HELLO.md with one line saying hello, on a new branch, and push that branch. Never push main. Do not touch other files."` The launcher marks the checkout trusted in `~/.claude.json` first (it leaves a `.bak-claude-cloud` copy beside it), so Claude Code does not stop on its folder-trust prompt. Send the user the printed `https://claude.ai/code/...` link. When the session stops, the stop alert should reach this chat, and the branch should exist on GitHub. If the alert does not arrive, check that the routine is active, the URL variable, the network secret, and that `api2.cursor.sh` is allowed.

**8. Daily use.** The user asks for coding work in chat. The bot starts a session with `claude-cloud <checkout> "<task>"`, follows up with `claude-cloud --session <id-or-url> <checkout> "<message>"`, sends the session link, and handles webhook alerts as `SKILL.md` describes.

## Tear down

1. At [claude.ai/code](https://claude.ai/code), edit the environment: **delete** its network secret first (Anthropic says a secret can stay stored after archiving), then **Archive environment**. Archive only the environment you created.
2. Delete the webhook routine.
3. `./install.sh --uninstall`, delete the `grokbot-claude-cloud` skill if you saved one, delete `.claude/settings.local.json` in the checkout, and restore `~/.claude/settings.json` if you changed it.
4. Delete the local clones (this toolkit folder and the project checkout) and any temporary files from setup.

## Manual steps: create the environment

From Anthropic's public docs and a real run; labels can change, so trust the screen.

1. Open [claude.ai/code](https://claude.ai/code) and sign in. The page can load blank until you click **New**.
2. Open the environment selector (the first control under the message box) → **New environment** → the **Cloud** tab. After saving, the new environment may be at the top level or under **More**.
3. **Name**, then **Repositories** → **Add** → pick the project repo. The dialog may prefill the last-used repo: remove it if it is wrong. (This list is also the step 3 check.)
4. **Network access**: it already defaults to **Limited** with **Allow package managers** checked (leave that checked: the default allowlist already includes `raw.githubusercontent.com`). Add `api2.cursor.sh` under Allowed domains (one per line).
5. **Environment variables**: `GROKBOT_WEBHOOK_URL=<routine URL>`.
6. **Setup script**: the short snippet in step 5 (downloads `setup-hooks.sh` at `da3b93552172ddde3d9375b8e80cd149306acc76`). Optional project installs go below it.
7. **Network secrets** → **Add secret**: Secret type **Bearer** (default), Allowed websites `api2.cursor.sh`, Custom header `Authorization` with prefix `Bearer`. Fill the Value from the routine key as a secure browser value (never from chat). On a Team plan with the User or Admin role the form is shorter: Host `api2.cursor.sh`, Secret type Token, key in the Token field. Network secrets need an Anthropic-hosted environment. If the dialog has no Network secrets row while creating, add it after creating: reopen the environment (settings icon) → Network secrets. Secrets save at once and cannot be viewed again.
8. Select **Add environment** (when editing later, **Save changes**).

## Notes

- Hook events: `Stop`, `StopFailure`, `PermissionRequest` and `Notification`. Duplicates within 10 seconds are dropped. Credentials are removed from the repo URL before it is posted.
- The launcher edits `~/.claude.json` only to mark the checkout trusted, and only if it is not already.
