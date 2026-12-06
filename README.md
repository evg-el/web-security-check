# web-security-check

A Claude skill that runs a practical security check on a small web app you own: a club site, a side project, an MVP. Then it fixes what it finds, one change at a time, with your OK.

It started as a real check of a small Node/Express site behind Cloudflare. That run found and fixed seven issues: an admin code with no limit on guesses, a rate limit shared by every visitor, scores anyone could rewrite, vulnerable dependencies, HTML injection through admin and spreadsheet data, no https redirect, and no Content-Security-Policy.

## What it checks

- **The 14 classic attacker moves:** typing `/admin`, changing IDs in links, API keys in the browser, prices, negative quantities, fake payments, promo-code reuse, registering as admin, brute-forcing the login, prompt injection, scripts in nicknames, malicious uploads, `.env` on GitHub, SQL injection.
- **The outside view:** exposed `.git`/`.env`/database/backups, https redirect and HSTS, security headers, CORS, cookies, TLS grade.
- **Server and code:** error pages, vulnerable dependencies, rate limits behind a CDN, input limits, CSP.
- **Accounts and infrastructure:** who controls the domain, 2FA, deploy keys, firewall, SSH, backups, personal data.

The full list with safe tests is in [references/checklist.md](references/checklist.md).

## Safe by design

- Only for sites you own.
- Production is read-only: no test data, no brute force, no writes. Write-side bugs are proven on a local copy.
- Secrets are never printed. Keys are judged by length and character set only.
- Fixes need your OK; deploys need an explicit "deploy".
- After deploy it re-checks in a real browser, because CDNs inject scripts that a new CSP can silently block.

## Install

Copy the folder into your skills directory:

```bash
git clone https://github.com/Shuba666/web-security-check ~/.claude/skills/web-security-check
```

Then ask Claude something like "check my site for security holes" from inside your project.

## Quick outside check without Claude

```bash
bash scripts/probe.sh https://your-site.com
```

It sends only GET, HEAD and OPTIONS requests and prints OK/WARN for exposed files, https, headers, CORS and cookies.

## License

MIT
