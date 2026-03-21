#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Google Chat Channel — GCP Infrastructure Teardown
#
# Removes all Google Cloud resources created by setup.sh for a given bot.
#
# Usage:
#   ./teardown.sh <bot-name> [--project <project-id>]
#
# Examples:
#   ./teardown.sh bubba
#   ./teardown.sh paul --project my-proj
# ---------------------------------------------------------------------------

set -euo pipefail

BOT_NAME=""
PROJECT_ID=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --project)
      PROJECT_ID="$2"
      shift 2
      ;;
    --help|-h)
      head -12 "$0" | tail -9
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
  echo "Usage: ./teardown.sh <bot-name> [--project <project-id>]"
  exit 1
fi

RESOURCE_NAME=$(echo "$BOT_NAME" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9-]/-/g')
TOPIC_NAME="claude-chat-${RESOURCE_NAME}"
SUBSCRIPTION_NAME="claude-chat-${RESOURCE_NAME}-sub"
SERVICE_ACCOUNT_NAME="claude-chat-${RESOURCE_NAME}"

if [[ -z "$PROJECT_ID" ]]; then
  PROJECT_ID=$(gcloud config get-value project 2>/dev/null)
  if [[ -z "$PROJECT_ID" ]]; then
    echo "Error: no project specified and no default project set."
    exit 1
  fi
fi

SERVICE_ACCOUNT_EMAIL="${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com"
KEY_FILE="${HOME}/.claude/channels/googlechat/${RESOURCE_NAME}-key.json"

echo "============================================"
echo "Google Chat Channel Teardown: ${BOT_NAME}"
echo "============================================"
echo ""

read -p "This will delete all GCP resources for '${BOT_NAME}'. Continue? [y/N] " confirm
if [[ "${confirm}" != "y" && "${confirm}" != "Y" ]]; then
  echo "Aborted."
  exit 0
fi

echo ""

# Delete subscription
echo "→ Deleting subscription: ${SUBSCRIPTION_NAME}..."
gcloud pubsub subscriptions delete "${SUBSCRIPTION_NAME}" \
  --project="${PROJECT_ID}" --quiet 2>/dev/null || echo "  (not found, skipping)"

# Delete topic
echo "→ Deleting topic: ${TOPIC_NAME}..."
gcloud pubsub topics delete "${TOPIC_NAME}" \
  --project="${PROJECT_ID}" --quiet 2>/dev/null || echo "  (not found, skipping)"

# Delete service account (also revokes all keys)
echo "→ Deleting service account: ${SERVICE_ACCOUNT_EMAIL}..."
gcloud iam service-accounts delete "${SERVICE_ACCOUNT_EMAIL}" \
  --project="${PROJECT_ID}" --quiet 2>/dev/null || echo "  (not found, skipping)"

# Remove local key file
if [[ -f "${KEY_FILE}" ]]; then
  echo "→ Removing local key file: ${KEY_FILE}..."
  rm -f "${KEY_FILE}"
else
  echo "→ No local key file found."
fi

echo ""
echo "Done. Remember to also delete the Chat API app configuration"
echo "in the Google Cloud Console if you no longer need it."
