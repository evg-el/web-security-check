---
name: web-security-check
description: Security check for a small web app or site you own — a club site, side project, MVP, landing page with a form, a Node/Express or similar backend behind Cloudflare. Walks a 14-point attacker checklist (admin URL, changing IDs in links, keys in the browser, prices and payments, brute-forcing the login, scripts in names, file uploads, secrets on GitHub, SQL injection) plus server and header checks, reports findings in plain language, then fixes them one by one with the user's OK. Use this whenever the user asks to check, audit, test, pentest or "harden" their own site or app, asks "is my site secure / can it be hacked", shares a security checklist, or wants a pre-launch security pass — even if they don't say "audit".
---

# Web security check

A practical security pass for a small app the user owns. It looks for the holes that actually get small sites hacked, explains them so a non-specialist understands, and fixes them without breaking the site.

## Ground rules

These keep the check safe. They matter more than finding everything.

- **Only the user's own site.** If ownership is unclear, ask. Don't probe third-party services the site uses.
- **Production is read-only.** On the live site, only open pages and send requests that change nothing: no test sign-ups, no test scores, no writes through the admin. Prove write-side bugs on a local copy instead.
- **No brute force against production.** Check *whether* there's a rate limit by reading the code, and try the limit on a local server.
- **Never print secrets.** To judge an admin key or password, print its length and character set, never the value. Don't echo `.env` files.
- **Back up before testing writes locally**, and restore afterwards.
- **Fix only with the user's OK, deploy only on an explicit "deploy".** Pushing to the main branch often deploys; treat it as an outward-facing action.

## Workflow

### 1. Map the app (5 minutes)

Read the code before probing anything. Find:
- the stack, how it's deployed, and what sits in front (Cloudflare, nginx, a PaaS);
- every place data **comes in**: public forms, admin forms, APIs, uploads, and data pulled from elsewhere (a Google Sheet, an external API — these are inputs too);
- every place data **goes out** into HTML (`innerHTML`, template strings, server templates);
- how the admin is protected (password, key, session) and where the key lives in the browser.

### 2. Run the checklist

Go through `references/checklist.md`. Each item says what to look at, how to test it safely, and what "fixed" looks like. Mark items that don't apply (no payments, no uploads) as "not applicable" rather than skipping them silently: the user wants to see the whole list.

For the outside view of a live site, run:

```bash
bash scripts/probe.sh https://example.com
```

It checks exposed files (`.git`, `.env`, the database, backups, source), security headers, http→https, CORS and cookies. It only sends GET/HEAD/OPTIONS requests.

### 3. Report

Use this structure, in the user's language, plain words, no jargon without a one-line explanation:

```
**Critical** — can be exploited now, fix today
**Important** — real risk, fix soon
**Minor** — hardening, nice to have
**Checked, fine** — what was tested and passed (one line each)
**Not applicable** — checklist items the app doesn't have
**What you need to do yourself** — settings only the user can change (DNS, CDN, hosting panel, account 2FA)
```

For each finding: what an attacker could do, how you know (what you tested), and the fix in one sentence. Say what you did **not** test and why.

### 4. Fix

One small change per problem, at the root:
- **Sanitize where data enters, not on every page.** If text from the admin or an external sheet is rendered with `innerHTML` across many pages, dropping `< > "` at the server's entry point protects them all in a few lines. Escaping on output is the textbook fix; choose by how many render sites there are, and say which you chose.
- **Rate limits behind a CDN** must key on the real visitor IP (e.g. `CF-Connecting-IP`), or everyone shares one bucket.
- **Compare secrets in constant time** (`crypto.timingSafeEqual`) and lock out after N failures.
- **`npm audit fix`** (or the stack's equivalent) for known vulnerable dependencies.
- **Production error handler** that returns a short message, not stack traces with file paths.

Test each fix on a local server, including the attack it blocks. Restore local data. Show the diff and wait for "deploy".

### 5. Verify after deploy

Check the live site again, **in a real browser, not only with curl**. CDNs inject scripts (analytics beacons, bot checks) only into browser responses, so a new Content-Security-Policy can silently block them. Read the browser console for CSP errors, then fix and redeploy if needed.

## Lessons from real runs

- An `X-Forwarded-Proto` redirect gives you http→https even without access to the CDN dashboard.
- `frame-ancestors 'none'` blocks your own iframe-based test harness: test pages by navigating, not by framing them.
- A list of passed checks is as valuable to the user as the findings. It's what they'll share.
