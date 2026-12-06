# web-security-check

An AI agent skill (works in Claude, Codex, Cursor, Copilot, Gemini CLI and any agent that reads `SKILL.md`) that runs a practical security check on any website or web app you own, on any stack. Then it fixes what it finds, one change at a time, with your OK.

It started as a real check of a small Node/Express site behind Cloudflare. That run found and fixed seven issues: an admin code with no limit on guesses, a rate limit shared by every visitor, scores anyone could rewrite, vulnerable dependencies, HTML injection through admin and spreadsheet data, no https redirect, and no Content-Security-Policy.

## What it checks

- **The 14 classic attacker moves:** typing `/admin`, changing IDs in links, API keys in the browser, prices, negative quantities, fake payments, promo-code reuse, registering as admin, brute-forcing the login, prompt injection, scripts in nicknames, malicious uploads, `.env` on GitHub, SQL injection.
- **The outside view:** exposed `.git`/`.env`/database/backups, https redirect and HSTS, security headers, CORS, cookies, TLS grade.
- **Server and code:** error pages, vulnerable dependencies, rate limits behind a CDN, input limits, CSP.
- **Accounts and infrastructure:** who controls the domain, 2FA, deploy keys, firewall, SSH, backups, personal data.

The full list with safe tests is in [references/checklist.md](references/checklist.md).

## Safe by design

- **Only your own project.** It needs the site's source code in the folder you're working in. Give it just a URL, or someone else's site, and it declines.
- **The live check is locked to your domain.** `probe.sh` only runs against `localhost` or a domain written in the project's own files; any other host is refused.
- **Attacks run only on a local copy** started from your code. Production gets read-only requests: no test data, no brute force, no writes.
- Secrets are never printed. Keys are judged by length and character set only.
- Fixes need your OK; deploys need an explicit "deploy".
- After deploy it re-checks in a real browser, because CDNs inject scripts that a new CSP can silently block.

## Responsible use

This skill is for checking **your own** site or a site you have written permission to test. Scanning or attacking someone else's site without permission is illegal in most countries. The skill refuses when the site's code isn't in your folder, and its probe refuses domains your project doesn't mention. Please don't remove those checks.

The skill holds no exploits or attack lists: only a checklist and a read-only probe. The official version lives at **github.com/Shuba666/web-security-check**; copies elsewhere may be changed.

## Install

It uses the open [Agent Skills](https://agentskills.io) format: a folder with `SKILL.md`. Put the folder where your agent looks for skills.

| Agent | All projects | One project |
|---|---|---|
| Claude Code | `~/.claude/skills/` | `.claude/skills/` |
| Codex | `~/.agents/skills/` | `.agents/skills/` |
| GitHub Copilot | — | `.github/skills/` |
| Cursor, Gemini CLI, others | see below | see below |

For example, Codex for all projects:

```bash
git clone https://github.com/Shuba666/web-security-check ~/.agents/skills/web-security-check
```

**Any agent at once:** `npx skills add Shuba666/web-security-check` puts it in the right folder for the agents it finds.

**Claude.ai / Claude desktop app:** download the repo as a ZIP (Code → Download ZIP), then upload it in Settings → Capabilities → Skills.

**Agent without skill support:** clone the repo anywhere and add one line to your project's `AGENTS.md` (or just say it in chat): *"For security checks, read and follow `<path>/web-security-check/SKILL.md`."*

Then open your project and say something like "check my site for security" — in any language.

The outside check (`scripts/probe.sh`) needs `bash` and `curl`: built in on macOS and Linux; on Windows use Git Bash or WSL. Without them the agent still does the code review and runs the same checks by hand.

## Quick outside check without an agent

Run it from your site's code folder (it refuses domains your project doesn't mention):

```bash
cd your-site
bash ~/.claude/skills/web-security-check/scripts/probe.sh https://your-site.com
```

It sends only GET, HEAD and OPTIONS requests and prints OK/WARN for exposed files, https, headers, CORS and cookies.

## License

MIT
