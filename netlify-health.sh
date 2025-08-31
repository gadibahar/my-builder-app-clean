#!/usr/bin/env bash
set -euo pipefail
: "${NETLIFY_AUTH_TOKEN:?NETLIFY_AUTH_TOKEN חסר (export NETLIFY_AUTH_TOKEN=...)}"
echo "🧪 בדיקת Netlify…"
echo "• בדיקת API בסיסית:"
curl -fsS https://api.netlify.com/api/v1/user \
  -H "Authorization: Bearer ${NETLIFY_AUTH_TOKEN}" \
  -H "accept: application/json" | (jq . 2>/dev/null || cat)
echo ""
echo "• בדיקת CLI (sites:list):"
npx -y netlify@23.4.2 sites:list --auth "${NETLIFY_AUTH_TOKEN}" || true
echo ""
if [[ -n "${NETLIFY_SITE_ID:-}" ]]; then
  echo "• בדיקת Site ID: ${NETLIFY_SITE_ID}"
  curl -fsS "https://api.netlify.com/api/v1/sites/${NETLIFY_SITE_ID}" \
    -H "Authorization: Bearer ${NETLIFY_AUTH_TOKEN}" \
    -H "accept: application/json" | (jq . 2>/dev/null || cat) || true
fi
echo "✅ סיום בדיקות"
