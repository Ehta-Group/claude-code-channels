#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Slack Channel — App Setup Helper
#
# Generates a Slack App Manifest and guides you through creating the app.
# Slack does not offer a CLI for app creation without a configuration token,
# so this script:
#   1. Generates the manifest JSON with all required scopes and events
#   2. Copies it to your clipboard (or prints it)
#   3. Opens the Slack app creation page
#   4. Guides you through the remaining manual steps
#
# Usage:
#   ./setup.sh <bot-name> [--workspace <workspace-name>]
#
# Examples:
#   ./setup.sh bubba
#   ./setup.sh paul --workspace my-team
#   ./setup.sh ringo
# ---------------------------------------------------------------------------

set -euo pipefail

BOT_NAME=""
WORKSPACE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --workspace)
      WORKSPACE="$2"
      shift 2
      ;;
    --help|-h)
      head -19 "$0" | tail -16
      exit 0
      ;;
    *)
      if [[ -z "$BOT_NAME" ]]; then
        BOT_NAME="$1"
      else
        echo "Error: unexpected argument '$1'" >&2
        exit 1
      fi
      shift
      ;;
  esac
done

if [[ -z "$BOT_NAME" ]]; then
  echo "Usage: ./setup.sh <bot-name> [--workspace <workspace-name>]"
  echo ""
  echo "Example: ./setup.sh bubba"
  exit 1
fi

DISPLAY_NAME="${BOT_NAME}"
ENV_DIR="${HOME}/.claude/channels/slack"
ENV_FILE="${ENV_DIR}/.env"
MANIFEST_FILE="${ENV_DIR}/${BOT_NAME}-manifest.json"

# ---------------------------------------------------------------------------
# Step 1: Generate App Manifest
# ---------------------------------------------------------------------------
mkdir -p "${ENV_DIR}"

cat > "${MANIFEST_FILE}" <<MANIFEST
{
  "display_information": {
    "name": "${DISPLAY_NAME}",
    "description": "Claude Code channel agent — ${DISPLAY_NAME}",
    "background_color": "#1a1a2e"
  },
  "features": {
    "bot_user": {
      "display_name": "${DISPLAY_NAME}",
      "always_online": true
    }
  },
  "oauth_config": {
    "scopes": {
      "bot": [
        "app_mentions:read",
        "channels:history",
        "chat:write",
        "files:read",
        "files:write",
        "groups:history",
        "im:history",
        "im:read",
        "im:write",
        "reactions:read",
        "reactions:write",
        "users:read"
      ]
    }
  },
  "settings": {
    "event_subscriptions": {
      "bot_events": [
        "app_mention",
        "message.channels",
        "message.groups",
        "message.im"
      ]
    },
    "org_deploy_enabled": false,
    "socket_mode_enabled": true,
    "token_rotation_enabled": false
  }
}
MANIFEST

echo "============================================"
echo "Slack Channel Setup: ${BOT_NAME}"
echo "============================================"
echo ""
echo "Manifest saved to: ${MANIFEST_FILE}"
echo ""

# Try to copy to clipboard
COPIED=false
if command -v clip.exe &>/dev/null; then
  cat "${MANIFEST_FILE}" | clip.exe
  COPIED=true
elif command -v pbcopy &>/dev/null; then
  cat "${MANIFEST_FILE}" | pbcopy
  COPIED=true
elif command -v xclip &>/dev/null; then
  cat "${MANIFEST_FILE}" | xclip -selection clipboard
  COPIED=true
fi

if $COPIED; then
  echo "✓ Manifest copied to clipboard!"
  echo ""
fi

# ---------------------------------------------------------------------------
# Step 2: Guide through manual steps
# ---------------------------------------------------------------------------
cat <<'GUIDE'
┌─────────────────────────────────────────────────────────────────┐
│ FOLLOW THESE STEPS to create the Slack app:                     │
│                                                                 │
│ 1. Go to: https://api.slack.com/apps?new_app=1                 │
│    → Select "From a manifest"                                   │
│    → Pick your workspace                                        │
│    → Switch to JSON tab                                         │
│    → Paste the manifest (already in your clipboard)             │
│    → Click Create                                               │
│                                                                 │
│ 2. On the app page, go to:                                      │
│    "Basic Information" → scroll to "App-Level Tokens"           │
│    → Generate Token and Scopes                                  │
│    → Token Name: "socket"                                       │
│    → Add scope: connections:write                               │
│    → Generate                                                   │
│    → Copy the token (starts with xapp-)                         │
│                                                                 │
│ 3. Go to "Install App" → Install to Workspace → Allow           │
│    → Copy the "Bot User OAuth Token" (starts with xoxb-)        │
│                                                                 │
│ 4. Come back here and paste both tokens when prompted.          │
└─────────────────────────────────────────────────────────────────┘
GUIDE

# Try to open the browser
if command -v xdg-open &>/dev/null; then
  xdg-open "https://api.slack.com/apps?new_app=1" 2>/dev/null &
elif command -v open &>/dev/null; then
  open "https://api.slack.com/apps?new_app=1" 2>/dev/null &
elif command -v start &>/dev/null; then
  start "https://api.slack.com/apps?new_app=1" 2>/dev/null &
fi

echo ""

# ---------------------------------------------------------------------------
# Step 3: Collect tokens
# ---------------------------------------------------------------------------
read -p "Paste your Bot Token (xoxb-...): " BOT_TOKEN
read -p "Paste your App Token (xapp-...): " APP_TOKEN

if [[ -z "$BOT_TOKEN" || -z "$APP_TOKEN" ]]; then
  echo ""
  echo "Tokens not provided. You can set them later with:"
  echo "  /slack:configure <bot-token> <app-token>"
  exit 0
fi

# Validate token prefixes
if [[ "$BOT_TOKEN" != xoxb-* ]]; then
  echo "Warning: Bot token doesn't start with 'xoxb-'. Double-check it."
fi
if [[ "$APP_TOKEN" != xapp-* ]]; then
  echo "Warning: App token doesn't start with 'xapp-'. Double-check it."
fi

# ---------------------------------------------------------------------------
# Step 4: Save tokens to .env
# ---------------------------------------------------------------------------
echo ""
echo "→ Saving tokens to ${ENV_FILE}..."

if [[ -f "${ENV_FILE}" ]]; then
  grep -v '^SLACK_BOT_TOKEN=' "${ENV_FILE}" | \
  grep -v '^SLACK_APP_TOKEN=' > "${ENV_FILE}.tmp" || true
  mv "${ENV_FILE}.tmp" "${ENV_FILE}"
fi

cat >> "${ENV_FILE}" <<EOF
SLACK_BOT_TOKEN=${BOT_TOKEN}
SLACK_APP_TOKEN=${APP_TOKEN}
EOF

chmod 600 "${ENV_FILE}"

echo ""
echo "============================================"
echo "  Slack app '${BOT_NAME}' configured!"
echo "============================================"
echo ""
echo "Tokens saved to: ${ENV_FILE}"
echo ""
echo "Next steps in Claude Code:"
echo "  1. Start with channels:"
echo "     claude --dangerously-load-development-channels plugin:slack@mmackelprang/claude-code-channels"
echo ""
echo "  2. DM your bot on Slack, then pair:"
echo "     /slack:access pair <code>"
echo ""
echo "  3. Lock down access:"
echo "     /slack:access policy allowlist"
