# grokbot-skills

Let your Grok Bot run Claude Code cloud sessions for your project and ping you when they stop, ask something, or need a permission. **The bot does the setup.** Paste this into your bot (use your own repo URL):

> Set up Claude cloud coding for my project https://github.com/ME/APP using https://github.com/elitemaks/grokbot-skills

## Before you start

- A Grok Bot on its own computer.
- A Claude plan that includes Claude Code cloud sessions.
- A GitHub repo for the project, with Claude's GitHub app given access to it ([claude.ai/code](https://claude.ai/code) → connect GitHub).

You will be asked for three things: sign in to claude.ai once, approve secure cards for secrets, and copy the webhook URL and key from the routine. Everything else is the bot's job.

## Setup (the bot does this, in order)

**1. Get the toolkit and install the launcher.** Clone this repo into its own folder, then `./install.sh`. It links `claude-cloud` into `~/.local/bin`, or into `INSTALL_DIR` if set, and never overwrites an existing `claude-cloud` (if it refuses, use another `INSTALL_DIR` or call `bin/claude-cloud` by its full path). Save `SKILL.md` as a skill named `grokbot-claude-cloud`, and pick a name that does not clash with an existing skill. Clone the project repo to a checkout folder. If cloning fails (for example a private repo without credentials), `git init` plus `git remote add origin https://github.com/ME/APP.git` is enough: the launcher only checks `origin`.

**2. Log in to Claude Code.** Run `claude auth status`. If it is not logged in, run `claude auth login`, show the user the URL, and take their code through a secure card. The launcher deliberately ignores `CLAUDE_CODE_OAUTH_TOKEN`: Anthropic's docs say a `claude setup-token` token cannot establish Remote Control sessions (the infrastructure cloud sessions use), so use the full login.

**3. Create the webhook routine.** Create a routine with a **webhook trigger** from [`webhook-prompt.md`](webhook-prompt.md), filling in the launcher path, the `SKILL.md` location (if not saved as a skill) and the checkout path. Open the routine: its Webhook section shows the **URL** and the **key** (requests need `Authorization: Bearer <key>`). The user copies both and gives them to you through a secure card; the bot never sees the key otherwise. The webhook host is `api2.cursor.sh` (public docs: `https://api2.cursor.sh/automations/webhook/<routine-id>`); if the URL shows another host, use that host below.

**4. Create the Claude cloud environment.** The bot does this in its own browser at [claude.ai/code](https://claude.ai/code); the user signs in once. The exact clicks are in [Manual fallback](#manual-fallback-create-the-environment-by-hand) below. Settings:

- Name: anything, e.g. `my-app`. Repository: the project repo.
- Network access: **Limited**, with `api2.cursor.sh` under Allowed domains (plus anything the project needs).
- Environment variable `GROKBOT_WEBHOOK_URL` = the routine URL.
- Setup script: paste [`setup-hooks.sh`](setup-hooks.sh) as is.
- Store the **webhook key as a Network secret**, not an env var. Environment variables are a plain text box that anyone using the environment can read; Anthropic's docs say a network secret's key stays outside the VM because the agent proxy adds it to requests for the hosts you list. After creating the environment, open it for editing → **Network secrets** → **Add secret**, keep Secret type **Bearer**, Allowed websites `api2.cursor.sh`, Custom header `Authorization` with prefix `Bearer`, Value = the key, then **Add** (it saves at once and cannot be viewed again). On a Team or Enterprise plan with the Admin or User role the form is shorter: Host `api2.cursor.sh`, Secret type Token. Network secrets need an Anthropic-hosted environment. Whether the hook's `curl` goes through the agent proxy is not stated in the docs, so the smoke test (step 6) is the proof. If the alert never arrives, fall back to an environment variable `GROKBOT_WEBHOOK_KEY` (the hook sends it as the Bearer key; remember anyone using the environment can read it).

**5. Point the CLI at that environment, for this project only.** Put the environment id in the checkout's `.claude/settings.local.json`:

```json
{ "remote": { "defaultEnvironmentId": "env_..." } }
```

Anthropic's settings docs list `remote.defaultEnvironmentId` as valid in any settings file (only `ccpool_` ids are limited to user settings) and say a repo's project settings take precedence over the user default. The docs do **not** say where the UI shows the `env_` id. Look for it in the environment's page or URL (unverified). If you cannot find it, the fallback is `/remote-env` in the CLI, which saves your pick to `~/.claude/settings.json`. That setting is **global**: on a shared computer it changes the default for every project and person using that account, so note the old value, restore it afterwards, and copy the new id into the project file. Check with `claude-cloud` that the right environment is used.

**6. Smoke test.** Run `claude-cloud <checkout> "Add a HELLO.md with one line saying hello, on a new branch. Do not touch other files."`. Send the user the printed `https://claude.ai/code/...` link. When the session stops, the stop alert should reach this chat. If it does not: check the routine is active, the URL variable, the network secret (or the key variable), and that `api2.cursor.sh` is allowed.

**7. Daily use.** Tell the user to ask for coding work in chat. The bot starts a session (`claude-cloud <checkout> "<task>"`), follows up with `claude-cloud --session <id-or-url> <checkout> "<message>"`, sends the session link, and handles webhook alerts as `SKILL.md` describes.

## Tear down

1. At [claude.ai/code](https://claude.ai/code): open the environment's edit dialog and **Delete** its network secret first (Anthropic says a secret can stay stored after archiving), then **Archive environment**. Archive only the environment you created.
2. Delete the webhook routine.
3. `./install.sh --uninstall`, delete the `grokbot-claude-cloud` skill, and remove `remote.defaultEnvironmentId` from the checkout's `.claude/settings.local.json` (and restore `~/.claude/settings.json` if you used `/remote-env`).

## Manual fallback: create the environment by hand

This is the same as step 4, one click at a time (from Anthropic's public docs; the exact labels can change). If any label differs, trust the screen.

1. Open [claude.ai/code](https://claude.ai/code), sign in, connect GitHub and install the Claude GitHub app on the project repo if you have not.
2. Open the environment selector (the first control under the message box) → **New environment** → the **Cloud** tab.
3. **Name**: e.g. `my-app`. **Repositories** → **Add** → pick the project repo.
4. **Network access** row: **Limited**; under Allowed domains add `api2.cursor.sh` (one per line).
5. **Environment variables** row: `GROKBOT_WEBHOOK_URL=<routine URL>` (one `KEY=value` per line).
6. **Setup script** row: paste `setup-hooks.sh`. Optional project-specific installs go below its marked line.
7. Select **Create environment**.
8. Reopen the environment for editing (settings icon) → **Network secrets** row → **Add secret** as in step 4, then close the dialog. Use **Save changes** only for other edits.

## Notes

- Hook events: `Stop`, `StopFailure`, `PermissionRequest` and `Notification`. Duplicates within 10 seconds are dropped. Credentials are removed from the repo URL before it is posted.
- Verified at write time against Anthropic's cloud-environments, settings and authentication docs and Grok Bot's webhook docs: network secrets, `remote.defaultEnvironmentId`, the Bearer key, host `api2.cursor.sh`. Not verified: where the UI shows an `env_` id, and whether hook `curl` calls use network secrets.

MIT licensed. See [LICENSE](LICENSE).
