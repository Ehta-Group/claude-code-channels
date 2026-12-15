# Google Chat Channel for Claude Code

Google Chat messaging bridge for Claude Code — send and receive messages via Google Chat DMs and spaces with built-in access control and thread-aware conversations.

## Prerequisites

- [Claude Code](https://code.claude.com) v2.1.80+, authenticated with claude.ai
- [Bun](https://bun.sh) runtime (`bun --version`)
- A Google Workspace account with Google Chat
- A Google Cloud project with billing enabled
- [Google Cloud CLI](https://cloud.google.com/sdk/docs/install) (`gcloud`) installed and authenticated

## Quick Start

The setup script automates all GCP resource creation. Only the Chat API app configuration requires a manual step.

```bash
cd googlechat
./setup.sh bubba --project my-gcp-project
```

Then follow the one manual step printed by the script, and skip to [Install the Plugin](#7-install-the-plugin) below.

---

## Step-by-Step Setup

### 1. Install and authenticate the Google Cloud CLI

If you haven't already:

```bash
# Install gcloud (see https://cloud.google.com/sdk/docs/install)

# Log in
gcloud auth login

# Set your default project
gcloud config set project YOUR_PROJECT_ID
```

### 2. Run the setup script

```bash
cd googlechat
./setup.sh <bot-name> [--project <project-id>]
```

Replace `<bot-name>` with a friendly name for your agent (e.g. `bubba`, `paul`, `george`).

```bash
# Examples:
./setup.sh bubba                         # uses default gcloud project
./setup.sh paul --project my-gcp-proj    # specifies project explicitly
```

The script automatically:
1. Enables the Google Chat API, Cloud Pub/Sub API, and **Google Drive API** (for file uploads)
2. Creates a Pub/Sub topic named `claude-chat-<bot-name>`
3. Grants the Chat API service account permission to publish to the topic
4. Creates a pull subscription named `claude-chat-<bot-name>-sub`
5. Creates a service account named `claude-chat-<bot-name>`
6. Grants the service account subscriber permissions on the subscription
7. Generates a JSON key file at `~/.claude/channels/googlechat/<bot-name>-key.json`
8. Writes all credentials to `~/.claude/channels/googlechat/.env`

The service account uses the `drive.file` scope, which only allows access to files it creates — it cannot read or modify any other files in your Drive.

All resources are idempotent — re-running the script skips resources that already exist.

### 3. Estimated cost

All GCP resources created by this script fall within free tiers for typical usage:
- **Pub/Sub:** First 10 GiB/month free (~10 million messages)
- **Chat API:** Free with Google Workspace
- **Google Drive API:** Free (15 GB storage per account, uploaded files count against this)
- **Service accounts:** Free

See [Pub/Sub pricing](https://cloud.google.com/pubsub/pricing) for details.

### 4. Configure the Chat API app (manual step)

This is the one step that can't be automated — Google does not provide an API for Chat app configuration.

1. Open the Google Cloud Console. The setup script prints the direct URL, or navigate to:
   **APIs & Services** → **Google Chat API** → **Configuration**

2. Fill in the form:

   | Field | Value |
   |-------|-------|
   | **App name** | Your bot name (e.g. `bubba`) |
   | **Avatar URL** | Optional — a URL to an image for the bot's avatar |
   | **Description** | e.g. "Claude Code frontend dev agent" |
   | **Functionality** | Check **"Join spaces and group conversations"** |
   | **Connection settings** | Select **Cloud Pub/Sub** |
   | **Topic name** | The full topic name printed by the script, e.g. `projects/my-project/topics/claude-chat-bubba` |
   | **Visibility** | Select **"Specific people and groups"** and add yourself, or select your entire domain |

3. Click **Save**

### 5. Add the bot to a space

1. Open **Google Chat**
2. To DM the bot: click **New chat** → search for your bot name → start a conversation
3. To add to a space: open the space → **Manage members** → **Add people & apps** → search for the bot name

### 6. Verify the bot is receiving messages

Send a test message to the bot. In your terminal, you should see:
```
googlechat channel: listening on claude-chat-bubba-sub
```

If the bot doesn't respond, check:
- Is Claude Code running? (Step 8)
- Did you complete the Chat API configuration? (Step 4)
- Is the topic name in the Chat API config correct?

### 7. Install the Plugin

In Claude Code, add the plugin marketplace (first time only) and install:

```bash
/plugin marketplace add mmackelprang/claude-code-channels
/plugin install googlechat@mmackelprang/claude-code-channels
```

### 8. Start Claude Code with Channels

```bash
claude --dangerously-load-development-channels plugin:googlechat@mmackelprang/claude-code-channels
```

> **Note:** During the Claude Code channels research preview, custom plugins require the `--dangerously-load-development-channels` flag. Once your plugin is on the approved allowlist, use `--channels` instead.

### 9. Pair Your Account

1. Open Google Chat and **message your bot** in a DM
2. The bot replies with a pairing code:
   ```
   Pairing required — run in Claude Code:
   /googlechat:access pair a1b2c3
   ```
3. In Claude Code, run:
   ```bash
   /googlechat:access pair a1b2c3
   ```
4. The bot sends you "Paired! Say hi to Claude."

### 10. Lock Down Access

Once you've paired everyone who should have access:

```bash
/googlechat:access policy allowlist
```

This prevents anyone else from generating pairing codes. Only users in the allowlist can message the bot.

---

## Sharing Data with Claude

There are several ways to feed information into your Claude Code agent through Google Chat:

### Text messages

Type or paste text directly into the chat. Claude receives it as the message body. Good for short instructions, questions, and code snippets. Google Chat's message limit is 32,000 bytes (~28,000 characters) — for longer content, upload a file.

### File uploads

Click the **upload/attachment icon** in the message box, or **drag and drop** any file into the chat. Claude automatically downloads and reads the file based on its type:

| File Type | What Claude Does |
|-----------|-----------------|
| **Images** (png, jpg, gif, webp, svg) | Downloads and **visually reads** the image — screenshots, diagrams, mockups, error messages, photos |
| **Text/code** (md, txt, json, yaml, csv, py, ts, js, html, css, sql, sh, log) | Downloads and **reads the full text** — specs, configs, source code, logs |
| **PDFs** | Downloads and **reads the document** — reports, documentation, papers |
| **Other binary** (zip, tar, exe) | Downloads and **saves locally** — tells you the file path but can't read the raw content |

Claude processes attached files **proactively** — you don't need to ask it to read them.

### Pasting content

You can paste content directly into the message box:
- **Code snippets** — paste code and ask Claude to review, explain, or fix it
- **Error messages** — paste stack traces or error output
- **Markdown** — paste specs, docs, or notes (rendered as plain text in the message)
- **URLs** — paste links for Claude to reference (it won't fetch them automatically, but can use them in context)

### Screenshots

Take a screenshot and paste it directly into Google Chat (Ctrl+V / Cmd+V). Claude downloads and visually processes it — great for sharing:
- UI bugs or layout issues
- Terminal output that's hard to copy as text
- Diagrams or architecture sketches
- Error dialogs or notifications

### Sending files back

Claude can send files back to you using the `upload_file` tool — uploads to Google Drive and shares a viewable link in the chat. This is useful for:
- Long code output that exceeds message limits
- Generated files (reports, configs, scripts)
- Images or diagrams Claude creates

See [File Uploads via Google Drive](#file-uploads-via-google-drive) for details.

---

## Multi-Agent Setup

Run multiple Claude Code agents in the same Google Chat space, each with their own named bot:

### Create one bot per agent

Run the setup script once for each agent:

```bash
./setup.sh bubba --project my-gcp-proj     # frontend developer
./setup.sh paul --project my-gcp-proj      # database engineer
./setup.sh george --project my-gcp-proj    # PM / architect
./setup.sh ringo --project my-gcp-proj     # test runner
```

Each run creates separate GCP resources (topic, subscription, service account) with the bot name in the resource names. Then complete [Step 4](#4-configure-the-chat-api-app-manual-step) for each bot — each needs its own Chat API app configuration with a distinct name and its own Pub/Sub topic.

### Add all bots to a shared space

1. Create a space in Google Chat (e.g. "Project Alpha")
2. Go to **Manage members** → **Add people & apps**
3. Search for and add each bot

### Configure each Claude Code session

On each machine where an agent runs:

```bash
# Install plugin (once per machine)
/plugin marketplace add mmackelprang/claude-code-channels
/plugin install googlechat@mmackelprang/claude-code-channels

# Credentials are already configured if you used setup.sh
# Otherwise: /googlechat:configure /path/to/key.json project-id subscription-id

# Opt into the shared space
/googlechat:access group add spaces/SPACE_ID

# Start
claude --dangerously-load-development-channels plugin:googlechat@mmackelprang/claude-code-channels
```

> **Tip:** To find a space ID, open the space in Google Chat → click the space name → **Copy link**. The space ID is in the URL (starts with `spaces/`).

### Set agent-specific instructions

In each Claude Code session's `CLAUDE.md`:

```markdown
# Agent Role: Frontend Developer
You are @bubba. You handle frontend work — React components, pages, styling.
When you finish, hand off to @ringo for testing.
Always work in the thread you were mentioned in.
```

### How it works

```
Alice:   @bubba implement the login page
bubba:   [works in a thread, posts result]
         Done. @paul I need a users table with email + password_hash
paul:    [creates migration in the same thread]
         Ready. @bubba the table is public.users
bubba:   [integrates, posts in thread]
         @ringo run the auth test suite
ringo:   [runs tests]
         23/23 passing. @alice ready for sign-off.
```

Each bot only responds to @mentions of itself. All work stays in one thread.

---

## Teardown

To remove all GCP resources for a bot:

```bash
./teardown.sh bubba --project my-gcp-proj
```

This deletes the Pub/Sub topic, subscription, service account, and local key file. You'll still need to manually delete the Chat API app configuration in the Cloud Console.

---

## File Uploads via Google Drive

Google Chat's API does not support file uploads from service accounts. To work around this, the plugin uploads files to **Google Drive** and shares a viewable link in the chat message.

### How it works

When Claude needs to share a file (code output, logs, images, etc.), it uses the `upload_file` tool which:
1. Uploads the file to Google Drive using the service account
2. Sets the file to "anyone with the link can view"
3. Posts a message in the chat with the Drive link

### What you need

The `setup.sh` script handles this automatically:
- Enables the **Google Drive API** on your GCP project
- The service account uses the `drive.file` scope (can only access files it creates)

### Security notes

- The service account uses `drive.file` scope — the **most restrictive** Drive scope. It can only access files the bot itself created. It cannot read, list, or modify any of your existing Drive files.
- Uploaded files are set to "anyone with the link can view" so chat participants can access them.
- Files are owned by the service account and stored in its own Drive space (not your personal Drive).
- To delete uploaded files, use the Google Drive API or Cloud Console.

### Storage limits

- **Max file size:** 200 MB per file
- **Drive storage:** Service accounts get 15 GB of storage. Large files or high volume may require cleanup.

---

## Commands Reference

| Command | Description |
|---------|-------------|
| `/googlechat:configure` | Check status — credentials, access policy, allowed users |
| `/googlechat:configure <key-path> <project> <subscription>` | Save credentials |
| `/googlechat:configure clear` | Remove saved credentials |
| `/googlechat:access` | Show current access policy and allowed users |
| `/googlechat:access pair <code>` | Approve a pending pairing |
| `/googlechat:access deny <code>` | Reject a pending pairing |
| `/googlechat:access allow <userId>` | Manually add a user to the allowlist |
| `/googlechat:access remove <userId>` | Remove a user from the allowlist |
| `/googlechat:access policy <mode>` | Set DM policy: `pairing`, `allowlist`, or `disabled` |
| `/googlechat:access group add <spaceId>` | Opt into a space (mention-required by default) |
| `/googlechat:access group add <spaceId> --no-mention` | Opt into a space, respond to all messages |
| `/googlechat:access group rm <spaceId>` | Stop listening in a space |
| `/googlechat:access set ackReaction <emoji>` | React to messages on receipt (e.g. `eyes`) |

## Troubleshooting

**Bot doesn't respond to DMs:**
- Is Claude Code running with `--dangerously-load-development-channels`?
- Check `~/.claude/channels/googlechat/.env` has all three credentials
- Check the key file path exists: `ls $(grep GOOGLE_APPLICATION_CREDENTIALS ~/.claude/channels/googlechat/.env | cut -d= -f2)`
- Check the terminal for Pub/Sub error messages

**Bot doesn't respond to @mentions in spaces:**
- Did you opt in? Run `/googlechat:access group add spaces/SPACE_ID`
- Is the bot a member of the space? Check Manage members

**"Plugin not found" on install:**
- Add the marketplace first: `/plugin marketplace add mmackelprang/claude-code-channels`

**Pub/Sub permission errors:**
- Verify the Chat API publisher binding: `gcloud pubsub topics get-iam-policy claude-chat-<name> --project=<project>`
- Verify the subscriber binding: `gcloud pubsub subscriptions get-iam-policy claude-chat-<name>-sub --project=<project>`

**"GOOGLE_APPLICATION_CREDENTIALS required" on start:**
- Re-run the setup script or manually set credentials: `/googlechat:configure <key-path> <project> <subscription>`

## Ehta fork

Changes in [Ehta-Group/claude-code-channels](https://github.com/Ehta-Group/claude-code-channels):

- `upload_file` shares the Drive file only with the Workspace domain set in `GOOGLECHAT_SHARE_DOMAIN`
  (in `~/.claude/channels/googlechat/.env`), never "anyone with the link". Without it, uploads are refused.
- `bun install --frozen-lockfile`: dependencies come from `bun.lock` only, never newer versions at startup.
