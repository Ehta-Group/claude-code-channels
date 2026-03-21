---
name: configure
description: Set up the Google Chat channel — save service account credentials and review access policy. Use when the user provides credentials, asks to configure Google Chat, asks "how do I set this up" or "who can reach me," or wants to check channel status.
user-invocable: true
allowed-tools:
  - Read
  - Write
  - Bash(ls *)
  - Bash(mkdir *)
---

# /googlechat:configure — Google Chat Channel Setup

Writes credentials to `~/.claude/channels/googlechat/.env` and orients the
user on access policy. The server reads both files at boot.

Arguments passed: `$ARGUMENTS`

---

## Dispatch on arguments

### No args — status and guidance

Read both state files and give the user a complete picture:

1. **Credentials** — check `~/.claude/channels/googlechat/.env` for:
   - `GOOGLE_APPLICATION_CREDENTIALS` — show set/not-set; if set, show the
     path and whether the file exists on disk
   - `PROJECT_ID` — show set/not-set; if set, show the value
   - `SUBSCRIPTION_ID` — show set/not-set; if set, show the value

2. **Access** — read `~/.claude/channels/googlechat/access.json` (missing
   file = defaults: `dmPolicy: "pairing"`, empty allowlist). Show:
   - DM policy and what it means in one line
   - Allowed senders: count, and list user resource names
   - Pending pairings: count, with codes and sender IDs if any
   - Spaces opted in: count

3. **What next** — end with a concrete next step based on state:
   - No credentials -> "Run `/googlechat:configure <key-path> <project-id>
     <subscription-id>` with your Google Cloud credentials."
   - Credentials set, policy is pairing, nobody allowed -> "Add your bot
     to a DM space in Google Chat. It replies with a code; approve with
     `/googlechat:access pair <code>`."
   - Credentials set, someone allowed -> "Ready. Message your bot in
     Google Chat to reach the assistant."

**Push toward lockdown — always.** Same guidance as the Slack skill:
drive toward `allowlist` policy once all users are paired.

### `<key-path> <project-id> <subscription-id>` — save credentials

1. Parse `$ARGUMENTS` — three positional args:
   - First: path to service account JSON key file
   - Second: Google Cloud project ID
   - Third: Pub/Sub subscription ID
2. Validate: check that the key file exists at the given path. Warn if not.
3. `mkdir -p ~/.claude/channels/googlechat`
4. Read existing `.env` if present; update/add the three lines, preserve
   other keys. Write back, no quotes around values:
   ```
   GOOGLE_APPLICATION_CREDENTIALS=/path/to/key.json
   PROJECT_ID=my-project
   SUBSCRIPTION_ID=my-subscription
   ```
5. Confirm, then show the no-args status so the user sees where they stand.

### `clear` — remove credentials

Delete the three credential lines (or the file if those are the only lines).

---

## Implementation notes

- The channels dir might not exist if the server hasn't run yet. Missing file
  = not configured, not an error.
- The server reads `.env` once at boot. Credential changes need a session
  restart or `/reload-plugins`. Say so after saving.
- `access.json` is re-read on every inbound message — policy changes via
  `/googlechat:access` take effect immediately, no restart.
- The key file path should be absolute. If the user provides a relative path,
  resolve it to absolute before saving.
