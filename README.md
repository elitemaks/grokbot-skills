# grokbot-skills

This toolkit lets a Grok Bot run your project's coding as Claude Code cloud sessions. You use one bot and one cloud environment per project. When a session stops, asks a question, or needs a permission, an alert comes back to the bot's chat.

Paste this into your bot (use your own repo URL):

> Set up Claude cloud coding for my project https://github.com/ME/APP using https://github.com/elitemaks/grokbot-skills (follow its SETUP.md)

Your bot will follow [SETUP.md](SETUP.md).

## What to have ready

- A Grok Bot on its own computer
- A Claude plan that includes Claude Code cloud sessions
- A GitHub repo for the project, with at least one commit on `main` (if it's empty, make that commit, or ask the bot to)

## What you will be asked to do

Sign in to claude.ai in the bot's browser once, install the Claude GitHub app on the project repo if it isn't already, and approve the Claude login code on a secure card. If this toolkit is still private and the bot can't read it, also give a GitHub token as `GH_TOKEN` on a secure card. The bot handles the rest, and will not ask you to paste webhook URLs, keys, or tokens into chat.

## How to remove it

Ask the bot to tear the setup down. It will delete the network secret and archive the environment it created, delete the webhook routine, uninstall the launcher, and remove local clones and temporary files. Details are in [SETUP.md](SETUP.md).

## Files

`SETUP.md` (the bot's runbook), `SKILL.md`, `webhook-prompt.md`, `install.sh`, `bin/claude-cloud`, `setup-hooks.sh`, and [LICENSE](LICENSE) (MIT).
