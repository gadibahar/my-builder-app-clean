#!/usr/bin/env bash
set -euo pipefail

echo "== Netlify env =="
echo "NETLIFY_AUTH_TOKEN: ${NETLIFY_AUTH_TOKEN:-<empty>}"
echo "NETLIFY_SITE_ID:   ${NETLIFY_SITE_ID:-<empty>}"

if [[ -z "${NETLIFY_AUTH_TOKEN:-}" ]]; then
  echo "❌ חסר NETLIFY_AUTH_TOKEN"; exit 1
fi

echo
echo "== whoami =="
npx -y netlify@23.4.2 api listSites --data '{}' 1>/dev/null \
  && echo "✅ token valid" || { echo "❌ token invalid"; exit 1; }

if [[ -n "${NETLIFY_SITE_ID:-}" ]]; then
  echo
  echo "== site info =="
  npx -y netlify@23.4.2 api getSite --data "{\"site_id\":\"$NETLIFY_SITE_ID\"}" | jq .
fi
