# grokbot-skills

Let your Grok Bot run Claude Code cloud sessions for your project and ping you when they stop, ask something, or need a permission. **The bot does the setup.** Paste this into your bot (use your own repo URL):

> Set up Claude cloud coding for my project https://github.com/ME/APP using https://github.com/elitemaks/grokbot-skills

## Before you start

- A Grok Bot on its own computer.
- A Claude plan that includes Claude Code cloud sessions.
- A GitHub repo for the project with at least one commit on `main` (an empty repo: make a first commit on `main`, or ask the user to).

## What the user will be asked to do

1. Sign in to claude.ai in the bot's browser (once).
2. Install the Claude GitHub app on the project repo, if it is not already (step 3).
3. Approve the Claude login code on a secure card. If this toolkit repo can't be read (it is private until published), also give a GitHub token as `GH_TOKEN` on a secure card.

Everything else is the bot's job. Never ask for the webhook URL, the webhook key, or a token in plain chat, and never print the key.

## Setup (the bot does this, in order)

**1. Toolkit, launcher, checkout.** Clone this repo into its own folder and run `./install.sh`. It links `claude-cloud` into `~/.local/bin`, or into `INSTALL_DIR`, and never overwrites an existing `claude-cloud`. If the folder is not on `PATH`, always call the launcher by its full path (also in the routine prompt). Saving `SKILL.md` as a Grok Bot skill named `grokbot-claude-cloud` is recommended but optional: if you skip it, point the routine prompt at the `SKILL.md` file path. If a skill with that name already exists, save under another name (change `name:` in the frontmatter and use that name in the routine prompt) or skip saving and use the file path; never overwrite the existing skill. Then clone the project repo into a checkout folder; do this first, because the routine prompt needs the path.

Git access to a private repo, or to this toolkit while it is private, uses `GH_TOKEN` with Basic auth and `x-access-token`, from that environment variable, never in the URL or `.git/config`:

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
| Network access | **Limited** (the default), plus `api2.cursor.sh` as an allowed domain |
| Environment variable | `GROKBOT_WEBHOOK_URL` = the routine URL |
| Setup script | the text of [`setup-hooks.sh`](setup-hooks.sh), unchanged |
| Network secret | the webhook key, Bearer, host `api2.cursor.sh`, filled by the browser as a secure value |

Store the key as a **network secret**, not an environment variable: variables are a plain text box anyone using the environment can read, while a network secret is attached by Anthropic's agent proxy and never enters the VM. This was tested end to end: the stop alert arrived with the key stored only as a network secret. (Fallback only if that fails: environment variable `GROKBOT_WEBHOOK_KEY`, which anyone using the environment can read.)

To get `setup-hooks.sh` into the form, serve it from a temporary localhost HTTP server bound to 127.0.0.1 (typing or a `file://` URL does not work: browsers block `file://`, and a 4.5 KB paste is unreliable). From the toolkit folder:

```bash
python3 -m http.server 8765 --bind 127.0.0.1
```

In the same browser open `http://127.0.0.1:8765/setup-hooks.sh`, copy the text into the Setup script box, then stop the server. Serve only this folder (the script contains no secrets). Do not paste the webhook key into chat or into this server.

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
4. Delete the local clones (this toolkit folder and the project checkout) and any temporary files from setup (the localhost server, its working directory, leftover paste buffers).

## Manual steps: create the environment

From Anthropic's public docs and a real run; labels can change, so trust the screen.

1. Open [claude.ai/code](https://claude.ai/code) and sign in. The page can load blank until you click **New**.
2. Open the environment selector (the first control under the message box) → **New environment** → the **Cloud** tab. After saving, the new environment may be at the top level or under **More**.
3. **Name**, then **Repositories** → **Add** → pick the project repo. The dialog may prefill the last-used repo: remove it if it is wrong. (This list is also the step 3 check.)
4. **Network access**: it already defaults to **Limited**; add `api2.cursor.sh` under Allowed domains (one per line).
5. **Environment variables**: `GROKBOT_WEBHOOK_URL=<routine URL>`.
6. **Setup script**: the text of `setup-hooks.sh`, copied from the localhost server in step 5. Optional project installs go below its marked line.
7. **Network secrets** → **Add secret**: Secret type **Bearer** (default), Allowed websites `api2.cursor.sh`, Custom header `Authorization` with prefix `Bearer`. Fill the Value from the routine key as a secure browser value (never from chat). On a Team plan with the User or Admin role the form is shorter: Host `api2.cursor.sh`, Secret type Token, key in the Token field. Network secrets need an Anthropic-hosted environment. If the dialog has no Network secrets row while creating, add it after creating: reopen the environment (settings icon) → Network secrets. Secrets save at once and cannot be viewed again.
8. Select **Add environment** (when editing later, **Save changes**).

## Notes

- Hook events: `Stop`, `StopFailure`, `PermissionRequest` and `Notification`. Duplicates within 10 seconds are dropped. Credentials are removed from the repo URL before it is posted.
- The launcher edits `~/.claude.json` only to mark the checkout trusted, and only if it is not already.

MIT licensed. See [LICENSE](LICENSE).
