#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Google Chat Channel — GCP Infrastructure Setup
#
# Creates all Google Cloud resources needed for a Google Chat channel plugin:
#   - Pub/Sub topic with Chat API publisher permissions
#   - Pull subscription
#   - Service account with subscriber permissions
#   - Service account key (JSON)
#
# Usage:
#   ./setup.sh <bot-name> [--project <project-id>]
#
# Examples:
#   ./setup.sh bubba                    # uses current gcloud project
#   ./setup.sh paul --project my-proj   # specifies project
#   ./setup.sh george --project my-proj
#
# After running this script, you still need to manually configure the
# Chat API app in the Google Cloud Console (no API exists for this):
#   1. Go to APIs & Services → Google Chat API → Configuration
#   2. Set app name, avatar, description
#   3. Functionality: check "Join spaces and group conversations"
#   4. Connection: Cloud Pub/Sub → enter the topic name printed below
#   5. Visibility: your domain or specific people
# ---------------------------------------------------------------------------

set -euo pipefail

# ---------------------------------------------------------------------------
# Parse arguments
# ---------------------------------------------------------------------------
BOT_NAME=""
PROJECT_ID=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --project)
      PROJECT_ID="$2"
      shift 2
      ;;
    --help|-h)
      head -25 "$0" | tail -22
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
  echo "Usage: ./setup.sh <bot-name> [--project <project-id>]"
  echo ""
  echo "Example: ./setup.sh bubba"
  exit 1
fi

# Sanitize bot name for resource IDs (lowercase, hyphens only)
RESOURCE_NAME=$(echo "$BOT_NAME" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9-]/-/g')
TOPIC_NAME="claude-chat-${RESOURCE_NAME}"
SUBSCRIPTION_NAME="claude-chat-${RESOURCE_NAME}-sub"
SERVICE_ACCOUNT_NAME="claude-chat-${RESOURCE_NAME}"

# Use current project if not specified
if [[ -z "$PROJECT_ID" ]]; then
  PROJECT_ID=$(gcloud config get-value project 2>/dev/null)
  if [[ -z "$PROJECT_ID" ]]; then
    echo "Error: no project specified and no default project set."
    echo "Run: gcloud config set project YOUR_PROJECT_ID"
    exit 1
  fi
fi

SERVICE_ACCOUNT_EMAIL="${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com"
KEY_FILE="${HOME}/.claude/channels/googlechat/${RESOURCE_NAME}-key.json"

echo "============================================"
echo "Google Chat Channel Setup: ${BOT_NAME}"
echo "============================================"
echo "  Project:          ${PROJECT_ID}"
echo "  Topic:            ${TOPIC_NAME}"
echo "  Subscription:     ${SUBSCRIPTION_NAME}"
echo "  Service Account:  ${SERVICE_ACCOUNT_EMAIL}"
echo "  Key File:         ${KEY_FILE}"
echo ""

# ---------------------------------------------------------------------------
# Step 1: Enable APIs
# ---------------------------------------------------------------------------
echo "→ Enabling Google Chat API, Pub/Sub API, and Google Drive API..."
gcloud services enable chat.googleapis.com pubsub.googleapis.com drive.googleapis.com \
  --project="${PROJECT_ID}" --quiet

# ---------------------------------------------------------------------------
# Step 2: Create Pub/Sub topic
# ---------------------------------------------------------------------------
echo "→ Creating Pub/Sub topic: ${TOPIC_NAME}..."
if gcloud pubsub topics describe "${TOPIC_NAME}" --project="${PROJECT_ID}" &>/dev/null; then
  echo "  (topic already exists, skipping)"
else
  gcloud pubsub topics create "${TOPIC_NAME}" --project="${PROJECT_ID}"
fi

# Grant Chat API permission to publish to the topic
echo "→ Granting Chat API publisher access..."
gcloud pubsub topics add-iam-policy-binding "${TOPIC_NAME}" \
  --project="${PROJECT_ID}" \
  --member="serviceAccount:chat-api-push@system.gserviceaccount.com" \
  --role="roles/pubsub.publisher" \
  --quiet

# ---------------------------------------------------------------------------
# Step 3: Create pull subscription
# ---------------------------------------------------------------------------
echo "→ Creating pull subscription: ${SUBSCRIPTION_NAME}..."
if gcloud pubsub subscriptions describe "${SUBSCRIPTION_NAME}" --project="${PROJECT_ID}" &>/dev/null; then
  echo "  (subscription already exists, skipping)"
else
  gcloud pubsub subscriptions create "${SUBSCRIPTION_NAME}" \
    --project="${PROJECT_ID}" \
    --topic="${TOPIC_NAME}" \
    --ack-deadline=60
fi

# ---------------------------------------------------------------------------
# Step 4: Create service account
# ---------------------------------------------------------------------------
echo "→ Creating service account: ${SERVICE_ACCOUNT_NAME}..."
if gcloud iam service-accounts describe "${SERVICE_ACCOUNT_EMAIL}" --project="${PROJECT_ID}" &>/dev/null; then
  echo "  (service account already exists, skipping)"
else
  gcloud iam service-accounts create "${SERVICE_ACCOUNT_NAME}" \
    --project="${PROJECT_ID}" \
    --display-name="Claude Chat Bot - ${BOT_NAME}" \
    --description="Service account for Claude Code channel plugin (${BOT_NAME})"
fi

# Grant subscriber role on the subscription
echo "→ Granting subscriber access..."
gcloud pubsub subscriptions add-iam-policy-binding "${SUBSCRIPTION_NAME}" \
  --project="${PROJECT_ID}" \
  --member="serviceAccount:${SERVICE_ACCOUNT_EMAIL}" \
  --role="roles/pubsub.subscriber" \
  --quiet

# ---------------------------------------------------------------------------
# Step 5: Generate service account key
# ---------------------------------------------------------------------------
echo "→ Generating service account key..."
mkdir -p "$(dirname "${KEY_FILE}")"

if [[ -f "${KEY_FILE}" ]]; then
  echo "  Key file already exists at ${KEY_FILE}"
  echo "  To regenerate, delete it and re-run this script."
else
  gcloud iam service-accounts keys create "${KEY_FILE}" \
    --iam-account="${SERVICE_ACCOUNT_EMAIL}" \
    --project="${PROJECT_ID}"
  chmod 600 "${KEY_FILE}"
  echo "  Key saved to: ${KEY_FILE}"
fi

# ---------------------------------------------------------------------------
# Step 6: Write .env file
# ---------------------------------------------------------------------------
ENV_DIR="${HOME}/.claude/channels/googlechat"
ENV_FILE="${ENV_DIR}/.env"

echo "→ Writing credentials to ${ENV_FILE}..."
mkdir -p "${ENV_DIR}"

# Update or create .env, preserving other keys
if [[ -f "${ENV_FILE}" ]]; then
  # Remove existing credential lines
  grep -v '^GOOGLE_APPLICATION_CREDENTIALS=' "${ENV_FILE}" | \
  grep -v '^PROJECT_ID=' | \
  grep -v '^SUBSCRIPTION_ID=' > "${ENV_FILE}.tmp" || true
  mv "${ENV_FILE}.tmp" "${ENV_FILE}"
fi

cat >> "${ENV_FILE}" <<EOF
GOOGLE_APPLICATION_CREDENTIALS=${KEY_FILE}
PROJECT_ID=${PROJECT_ID}
SUBSCRIPTION_ID=${SUBSCRIPTION_NAME}
EOF

chmod 600 "${ENV_FILE}"

# ---------------------------------------------------------------------------
# Done — print summary and manual steps
# ---------------------------------------------------------------------------
FULL_TOPIC="projects/${PROJECT_ID}/topics/${TOPIC_NAME}"

echo ""
echo "============================================"
echo "  GCP resources created successfully!"
echo "============================================"
echo ""
echo "Credentials written to: ${ENV_FILE}"
echo ""
echo "┌─────────────────────────────────────────────────────────────────┐"
echo "│ MANUAL STEP REQUIRED: Configure Chat API                       │"
echo "│                                                                │"
echo "│ 1. Go to: https://console.cloud.google.com/apis/api/          │"
echo "│    chat.googleapis.com/hangouts-chat?project=${PROJECT_ID}"
echo "│                                                                │"
echo "│ 2. Click 'Configuration' tab                                   │"
echo "│ 3. App name: ${BOT_NAME}"
echo "│ 4. Functionality: ✓ Join spaces and group conversations        │"
echo "│ 5. Connection: Cloud Pub/Sub                                   │"
echo "│    Topic: ${FULL_TOPIC}"
echo "│ 6. Visibility: your domain or specific people                  │"
echo "│ 7. Click Save                                                  │"
echo "└─────────────────────────────────────────────────────────────────┘"
echo ""
echo "Then in Claude Code:"
echo "  /googlechat:configure ${KEY_FILE} ${PROJECT_ID} ${SUBSCRIPTION_NAME}"
echo ""
echo "Start with:"
echo "  claude --dangerously-load-development-channels plugin:googlechat@mmackelprang/claude-code-channels"
