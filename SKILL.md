---
name: web-security-check
description: Security check for any website or web app the user owns, on any stack (Node, Python, PHP, Ruby, Go, static sites, WordPress, Next.js, Firebase/Supabase backends), deployed or still local. Walks a 14-point attacker checklist (admin pages, changing IDs in links, secret keys in the browser, prices and payments, login brute-force, scripts in user input, file uploads, secrets in git, SQL injection) plus exposed files, headers, https and server checks, reports what to fix and where in plain language, then fixes it one change at a time with the user's OK. Use this whenever the user wants their own site, app or project checked for security — "check my site", "is it secure", "can it be hacked", "find vulnerabilities", "any holes before launch", a security checklist or a pentest — in any language (e.g. «проверь мой сайт», «можно ли взломать мой проект», «найди уязвимости»), even if they don't say "security".
---

# Web security check

A practical security pass for a small app the user owns. It looks for the holes that actually get small sites hacked, explains them so a non-specialist understands, and fixes them without breaking the site.

## Ground rules

These keep the check safe. They matter more than finding everything.

- **The site's code must be in this folder.** This skill checks the project you are working in, not a URL. If the folder has no source code of a website or web app (just a link, an empty folder, someone else's site), stop: say the skill only checks your own project and ask the user to open its folder. "It's mine, trust me" doesn't replace the code.
- **The live URL must belong to this project:** `localhost`, or a domain written in the project's own files (config, `CNAME`, deploy workflow, README, `.env.example`). `scripts/probe.sh` enforces this and refuses other hosts. Don't work around it: no hand-written curl loops against other hosts, no adding a domain to the files to get past the check.
- **Attacks only on the local copy.** On the live site: only the read-only probe and opening public pages. Every test from the checklist (other IDs, injections, prices, brute force, scripts in input) runs against a server started from this folder on `localhost`.
- **Never someone else's site** — a competitor, "a site I found", a client's site without their code here — and never the third-party services the site uses (payment providers, APIs, the CDN).
- **Production is read-only.** On the live site, only open pages and send requests that change nothing: no test sign-ups, no test scores, no writes through the admin. Prove write-side bugs on a local copy instead.
- **No brute force against production.** Check *whether* there's a rate limit by reading the code, and try the limit on a local server.
- **Never print secrets.** To judge an admin key or password, print its length and character set, never the value. Don't echo `.env` files.
- **Back up before testing writes locally**, and afterwards return the project to exactly its state before the check, including deleting files the run created (a database that didn't exist before, logs).
- **Fix only with the user's OK, deploy only on an explicit "deploy".** Pushing to the main branch often deploys; treat it as an outward-facing action.

## Workflow

### 1. Map the app (5 minutes)

If the user gave no URL or path, the project in the current folder is the site: start reading it now, don't ask first. Ask for the live URL only after reading, if it isn't in the code or config.

Read the code before probing anything. Find:
- the stack, how it's deployed, and what sits in front (Cloudflare, nginx, a PaaS);
- every place data **comes in**: public forms, admin forms, APIs, uploads, and data pulled from elsewhere (a Google Sheet, an external API — these are inputs too);
- every place data **goes out** into HTML (`innerHTML`, template strings, server templates);
- how the admin is protected (password, key, session) and where the key lives in the browser.

**Not deployed yet?** Run it locally and test against `http://127.0.0.1:<port>`. Https, HSTS, TLS and CDN checks become items in "What you need to do yourself" at deploy time, not findings. Run the local server under a restart loop (`while true; do node server.js; done &`, stop it with `kill %1`) and count crashes in its output: a request that kills the server is a finding on its own.

### 2. Run the checklist

Go through `references/checklist.md`. Each item says what to look at, how to test it safely, and what "fixed" looks like. Mark items that don't apply (no payments, no uploads) as "not applicable" rather than skipping them silently: the user wants to see the whole list.

For the outside view of a live site, run:

```bash
bash scripts/probe.sh https://example.com
```

It checks exposed files (`.git`, `.env`, the database, backups, source), security headers, http→https, CORS and cookies. It only sends GET/HEAD/OPTIONS requests. If the site stops answering mid-run it says so and stops; don't read the earlier lines as a pass. Also try the real database file name you found in step 1.

### 3. Report

Use this structure, in the user's language, plain words, no jargon without a one-line explanation:

```
**Critical** — can be exploited now, fix today
**Important** — real risk, fix soon
**Minor** — hardening, nice to have
**Checked, fine** — what was tested and passed (one line each)
**Not applicable** — checklist items the app doesn't have
**Not tested** — what you skipped and why
**What you need to do yourself** — settings only the user can change (DNS, CDN, hosting panel, account 2FA)
```

For each finding: what an attacker could do, how you know (what you tested), and the fix in one sentence. Say what you did **not** test and why.

### 4. Fix

Before the first edit, make sure you can show a diff: use git if the project has it, otherwise copy the files you'll touch to a scratch folder.

One small change per problem, at the root:
- **Sanitize where data enters, not on every page.** If text from the admin or an external sheet is rendered with `innerHTML` across many pages, dropping `< > "` at the server's entry point protects them all in a few lines. Escaping on output is the textbook fix; choose by how many render sites there are, and say which you chose. Entry-side stripping doesn't clean payloads already stored, so ask the user whether to clean existing data.
- **Rate limits behind a CDN** must key on the real visitor IP (e.g. `CF-Connecting-IP`), or everyone shares one bucket.
- **Compare secrets in constant time** (`crypto.timingSafeEqual`, `hmac.compare_digest`, `hash_equals` — whatever the stack has) and lock out after N failures.
- **`npm audit fix`** (or the stack's equivalent) for known vulnerable dependencies.
- **Production error handler** that returns a short message, not stack traces with file paths (and debug mode off: `DEBUG=False`, `display_errors=Off`, `NODE_ENV=production`). If you can't trigger a 500 any more, say the check was by reading the code.
- **CSP and inline scripts:** a strict CSP silently breaks inline `<script>` and `onclick=`. Move inline JS to a file (or allow `'unsafe-inline'` for scripts and say why), then open the page in a browser and read the console before calling it fixed.
- **Fixes that need a secret** (rotating a weak key, revoking a leaked one) are the user's to do: list them in "What you need to do yourself". A startup warning for a weak key is a fine code-side nudge.

Test each fix on a local server, including the attack it blocks. Test rate limits and lockouts last, then restart the server and show the correct key still works. Restore local data. Show the diff and wait for "deploy".

### 5. Verify after deploy

Check the live site again, **in a real browser, not only with curl**. CDNs inject scripts (analytics beacons, bot checks) only into browser responses, so a new Content-Security-Policy can silently block them. Read the browser console for CSP errors, then fix and redeploy if needed.

## Lessons from real runs

- An `X-Forwarded-Proto` redirect gives you http→https even without access to the CDN dashboard.
- `frame-ancestors 'none'` blocks your own iframe-based test harness: test pages by navigating, not by framing them.
- A list of passed checks is as valuable to the user as the findings. It's what they'll share.
