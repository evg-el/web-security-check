#!/usr/bin/env bash
# Read-only outside check of a site you own: exposed files, https, headers, CORS, cookies.
# Sends only GET/HEAD/OPTIONS. Usage: bash probe.sh https://example.com
set -u
URL="${1:?usage: probe.sh https://example.com}"; URL="${URL%/}"
HOST="${URL#*://}"; HOST="${HOST%%/*}"
# Ownership gate: only localhost or a domain that this project's own files mention.
NAME="${HOST%%:*}"; NAME="${NAME#www.}"; case "$HOST" in \[::1\]*) NAME=localhost;; esac
case "$NAME" in localhost|127.0.0.1|*.localhost|*.test) ;; *)
  grep -rqsF --exclude-dir=.git --exclude-dir=node_modules --exclude-dir=.claude --exclude-dir=.agents --exclude-dir=web-security-check "$NAME" . || {
    echo "Refusing: $NAME is not mentioned in this project's files. Run this from your site's code folder; it checks only your own site."; exit 2; } ;;
esac
ok()   { printf '  OK    %s\n' "$*"; }
warn() { printf '  WARN  %s\n' "$*"; }
code() { curl -s -o /dev/null -w '%{http_code}' -m 15 --path-as-is "$@"; }

# 000 = no answer; without this a crashed server would pass every check below
alive() { [ "$(code "$URL/")" != 000 ] || { echo "  ERROR the site stopped answering (crash? this is a finding too)"; exit 1; }; }
alive

echo "Exposed files (should not be 200):"
for p in /.git/HEAD /.git/config /.env /.env.local /config.json /data.sqlite /db.sqlite /database.sqlite /app.db /shop.db /data.db \
         /backup.zip /backups/ /server.js /package.json /package-lock.json \
         /node_modules/ /.env.production /wp-config.php.bak /phpinfo.php /.DS_Store /.claude/ /docker-compose.yml /../server.js; do
  c=$(code "$URL$p")
  # shortcut: a SPA that answers 200 with index.html for every path shows up here as WARN; open those by hand
  case "$c" in 200) warn "$p answers 200";; 000) warn "$p: no answer"; alive;; *) ok "$p -> $c";; esac
done
alive

echo "HTTPS (skip for a local http://127.0.0.1 run):"
loc=$(curl -sI -m 15 "http://$HOST/" | tr -d '\r' | awk 'tolower($1)=="location:"{print $2}')
case "$loc" in https://*) ok "http redirects to $loc";; *) warn "http does not redirect to https";; esac

echo "Headers on the home page:"
H=$(curl -sI -m 15 "$URL/" | tr -d '\r' | tr 'A-Z' 'a-z')
for h in strict-transport-security x-content-type-options content-security-policy referrer-policy; do
  grep -q "^$h:" <<<"$H" && ok "$h" || warn "no $h"
done
grep -qE '^x-frame-options:|frame-ancestors' <<<"$H" && ok "framing restricted" || warn "page can be framed (clickjacking)"
grep -q '^x-powered-by:' <<<"$H" && warn "x-powered-by reveals the stack" || ok "no x-powered-by"
grep '^set-cookie:' <<<"$H" | grep -vq 'httponly' && warn "a cookie without HttpOnly" || ok "cookies: none or HttpOnly"

echo "CORS (foreign origin):"
acao=$(curl -s -D - -o /dev/null -m 15 -H 'Origin: https://evil.example' "$URL/" | tr -d '\r' | grep -i '^access-control-allow-origin')
[ -z "$acao" ] && ok "no Access-Control-Allow-Origin for a foreign site" || warn "$acao"

echo "TLS grade: run https://www.ssllabs.com/ssltest/ with 'Do not show the results on the boards' ticked."
