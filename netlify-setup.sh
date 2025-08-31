#!/usr/bin/env bash
set -euo pipefail

echo "🔧 Netlify setup wizard"

# 1) קבלת הטוקן
if [[ -z "${NETLIFY_AUTH_TOKEN:-}" ]]; then
  read -p "📋 הדבק כאן את NETLIFY_AUTH_TOKEN ואז Enter: " NETLIFY_AUTH_TOKEN_INPUT
  export NETLIFY_AUTH_TOKEN="$NETLIFY_AUTH_TOKEN_INPUT"
fi

# 2) בדיקת CLI (מותקן לוקאלית ע\"י npx)
echo "🧪 בודק גישה עם CLI..."
npx -y netlify@23.4.2 status --auth "$NETLIFY_AUTH_TOKEN" >/dev/null 2>&1 || true

# 3) ניסיון לשאוב את רשימת האתרים כדי להציע Site ID
echo "🌐 שולף רשימת אתרים..."
SITE_LINE=$(npx -y netlify@23.4.2 sites:list --auth "$NETLIFY_AUTH_TOKEN" 2>/dev/null | awk 'NR==2{print}')
if [[ -n "$SITE_LINE" ]]; then
  echo "נמצא אתר(ים). אם יש לך Site ID קיים – תוכל להדביק; אחרת אפשר להמשיך בלי."
fi

if [[ -z "${NETLIFY_SITE_ID:-}" ]]; then
  read -p "🆔 הזן NETLIFY_SITE_ID (או השאר ריק אם תגדיר אחר כך): " NETLIFY_SITE_ID_INPUT || true
  export NETLIFY_SITE_ID="${NETLIFY_SITE_ID_INPUT:-}"
fi

# 4) שמירה קבועה ב־~/.zshrc
ZSHRC="$HOME/.zshrc"
grep -q 'NETLIFY_AUTH_TOKEN' "$ZSHRC" 2>/dev/null && sed -i '' '/NETLIFY_AUTH_TOKEN/d' "$ZSHRC" || true
grep -q 'NETLIFY_SITE_ID' "$ZSHRC" 2>/dev/null && sed -i '' '/NETLIFY_SITE_ID/d' "$ZSHRC" || true
{
  echo ""
  echo "# >>> Netlify (autobuilder) >>>"
  echo "export NETLIFY_AUTH_TOKEN=\"$NETLIFY_AUTH_TOKEN\""
  if [[ -n "${NETLIFY_SITE_ID:-}" ]]; then
    echo "export NETLIFY_SITE_ID=\"$NETLIFY_SITE_ID\""
  fi
  echo "# <<< Netlify (autobuilder) <<<"
} >> "$ZSHRC"

# 5) יצירת סקריפט בריאות
mkdir -p ops
cat > ops/netlify-health.sh <<'EOS'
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
EOS
chmod +x ops/netlify-health.sh

echo ""
echo "✅ הוגדר. טען את המשתנים החדשים למסוף הנוכחי:"
echo "   source \"$ZSHRC\""
echo ""
echo "כדי לבדוק שהכל עובד, הרץ:"
echo "   ./ops/netlify-health.sh"
