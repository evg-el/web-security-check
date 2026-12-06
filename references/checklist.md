# Checklist

Each item: **what to look at**, **safe test**, **fixed when**. Every "Test" runs against a local copy started from the project folder (`localhost`), never against the live site. Items 1–14 are the classic "how would I hack this site" list; the rest are what small sites usually miss.

## The 14 attacker moves

1. **Type /admin.** Look: does the admin page or its API return data without auth? Test: open `/admin`, `/admin.html`, and call admin API routes without the key. Fixed when: the page may load, but every admin API answers 401/403 with no data.
2. **Change the ID in a link.** Look: `?id=`, `/players/:id`, `/orders/:id`. Test: open other IDs; compare what's returned with what the page should show. Also check write endpoints: can a non-owner edit someone else's record (e.g. an already confirmed result)? Fixed when: other IDs show only public fields, and writes check ownership/role on the server.
3. **API key in the browser.** Look: secrets in JS bundles, HTML, `localStorage` defaults, network requests to paid APIs. Test: grep the built front-end for `key`, `secret`, `token`, `sk-`, `sk_live`, `sk_test`, `AIza`. Name a found key by its prefix only. Fixed when: only public keys ship to the browser; paid calls go through the server.
4. **Change the price.** Look: does the server trust a price/total sent by the client? Fixed when: the server recomputes totals from its own data. N/A without payments.
5. **Order −1 items.** Look: quantity/amount validation. Fixed when: the server rejects negative, zero, fractional and huge values.
6. **Fake payment.** Look: is "paid" set by the client redirect, or by a verified webhook from the payment provider? Fixed when: only a signed webhook marks an order paid.
7. **Use a promo code 100 times.** Look: per-user/per-order limits enforced on the server, atomically. Fixed when: concurrent requests can't double-redeem.
8. **Register as admin.** Look: can sign-up set `role`, `isAdmin`, or similar fields (mass assignment)? Fixed when: the server whitelists fields it accepts.
9. **Brute-force the login code.** Look: rate limit on failed logins, keyed on the real client IP; constant-time comparison; key length. Test: read the code; try the lockout on a local server. Judge the production key by length and charset only. Fixed when: N failures lock the IP out for a while, and the key is ≥ 20 random characters.
10. **Trick the AI.** Look: if the app calls an LLM, can user text override its instructions or make it reveal data/tools? Fixed when: the model can't reach data or actions the user couldn't reach anyway. N/A without an LLM.
11. **Script in a nickname.** Look: every input that ends up in HTML — public forms, admin forms, data from external sheets/APIs — and every `innerHTML`/template sink. Test locally: save `<img src=x onerror=alert(1)>` and `"` in each field, open the pages. Fixed when: no tag or attribute break-out renders anywhere.
12. **A virus instead of a photo.** Look: upload type/size checks, where files are stored and served from, whether they can be executed or served as HTML. Fixed when: type is checked by content, size is capped, files are served from a separate domain or with `Content-Disposition`/`nosniff`. N/A without uploads.
13. **.env on GitHub.** Look: `git log -p` for secrets, `.gitignore`, CI secrets. Fixed when: secrets live only in the server/CI environment; anything ever committed is rotated.
14. **Query the database.** Look: string-built SQL/NoSQL queries. Fixed when: every query is parameterized.

## Outside view (scripts/probe.sh)

- **Exposed files:** `.git`, `.env`, the database file, backups, source files, `node_modules`, dev folders. Fixed when: all 404.
- **http→https:** plain http redirects to https; HSTS is set on https responses.
- **Headers:** `X-Content-Type-Options: nosniff`, `X-Frame-Options`/`frame-ancestors`, `Referrer-Policy`, `Content-Security-Policy`, no `X-Powered-By`.
- **CORS:** a foreign `Origin` gets no `Access-Control-Allow-Origin`, especially on admin routes.
- **Cookies:** session cookies are `HttpOnly; Secure; SameSite`.
- **TLS grade:** run SSL Labs with publish off. TLS 1.0/1.1 still on is usually a CDN setting ("Minimum TLS version").

## Server and code

- **Error pages** don't leak stack traces or file paths (run in production mode, add an error handler).
- **Dependencies:** `npm audit` (or `pip-audit`, `bundle audit`) shows 0 known vulnerabilities.
- **Rate limits** on public write endpoints (sign-up, score reporting), keyed on the real client IP behind the CDN.
- **Input length caps** on public fields and a request body size limit.
- **CSP:** at least restrict script, connect and img sources to your own origin plus what you really use. Check in a real browser afterwards: CDN analytics may need an exception.

## Accounts and infrastructure (mostly the user's to do)

- **Who controls the domain and CDN.** If someone else owns the DNS account, they control the site. Get access or at least a member seat.
- **2FA** on GitHub, hosting and the CDN. If a push to main deploys, GitHub access = site access.
- **Branch protection** on the deploy branch.
- **Deploy key scope:** CI should not log in as root if it doesn't need to.
- **Firewall:** the origin accepts web traffic only from the CDN's IP ranges (otherwise IP-based limits can be bypassed by hitting the origin directly).
- **SSH:** key-only, no password login; fail2ban or equivalent.
- **The app runs as an unprivileged user**, not root.
- **OS and runtime updates** are automatic or scheduled.
- **Backups** are copied off the server and a restore has been tried once.
- **Personal data:** know what you store (names, phones), why, and how to delete it on request.
- **Monitoring:** an uptime alert, and a log of failed admin logins.
