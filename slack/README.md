# Slack Channel for Claude Code

Slack messaging bridge for Claude Code — send and receive messages via Slack DMs and channels with built-in access control and thread-aware conversations.

## Prerequisites

- [Claude Code](https://code.claude.com) v2.1.80+, authenticated with claude.ai
- [Bun](https://bun.sh) runtime (`bun --version`)
- A Slack workspace where you can create apps
- bash shell (for the setup script)

## Quick Start

The setup script generates a complete app manifest, walks you through app creation, and saves your tokens automatically.

```bash
cd slack
./setup.sh bubba
```

That's it for setup. Then skip to [Install the Plugin](#3-install-the-plugin) below.

---

## Step-by-Step Setup

### 1. Run the setup script

```bash
cd slack
./setup.sh <bot-name>
```

Replace `<bot-name>` with a friendly name for your agent (e.g. `bubba`, `code-agent`, `frontend-dev`).

The script will:
1. Generate a Slack App Manifest JSON with all 12 required bot scopes, 4 event subscriptions, and Socket Mode enabled
2. Copy the manifest to your clipboard
3. Open the Slack app creation page in your browser

### 2. Create the app in Slack

When the browser opens to [api.slack.com/apps](https://api.slack.com/apps):

1. Click **Create New App**
2. Select **From a manifest**
3. Pick your workspace from the dropdown, click **Next**
4. Switch to the **JSON** tab
5. **Clear** the existing content, then **paste** the manifest from your clipboard
6. Click **Next**, review the summary, then click **Create**

You now have a Slack app with all the right scopes and events configured.

### 2a. Generate the App-Level Token

Still on the app page in your browser:

1. Scroll down to **App-Level Tokens** (under Basic Information)
2. Click **Generate Token and Scopes**
3. Token Name: `socket` (or anything you like)
4. Click **Add Scope** → select `connections:write`
5. Click **Generate**
6. **Copy the token** — it starts with `xapp-`

### 2b. Install to Workspace and get the Bot Token

1. In the left sidebar, click **Install App**
2. Click **Install to Workspace** → **Allow**
3. **Copy the Bot User OAuth Token** — it starts with `xoxb-`

### 2c. Paste tokens into the script

Switch back to your terminal. The setup script is waiting for you to paste:

```
Paste your Bot Token (xoxb-...): xoxb-YOUR-TOKEN-HERE
Paste your App Token (xapp-...): xapp-YOUR-TOKEN-HERE
```

The script saves both tokens to `~/.claude/channels/slack/.env`.

### 3. Install the Plugin

In Claude Code, add the plugin marketplace (first time only) and install:

```bash
/plugin marketplace add mmackelprang/claude-code-channels
/plugin install slack@mmackelprang/claude-code-channels
```

### 4. Start Claude Code with Channels

```bash
claude --dangerously-load-development-channels plugin:slack@mmackelprang/claude-code-channels
```

> **Note:** During the Claude Code channels research preview, custom plugins require the `--dangerously-load-development-channels` flag. Once your plugin is on the approved allowlist, use `--channels` instead.

### 5. Pair Your Account

1. Open Slack and **DM your bot** — send it any message
2. The bot replies with a pairing code:
   ```
   Pairing required — run in Claude Code:
   /slack:access pair a1b2c3
   ```
3. In Claude Code, run:
   ```bash
   /slack:access pair a1b2c3
   ```
4. The bot sends you "Paired! Say hi to Claude."

### 6. Lock Down Access

Once you've paired everyone who should have access:

```bash
/slack:access policy allowlist
```

This prevents anyone else from generating pairing codes. Only users in the allowlist can message the bot.

---

## Sharing Data with Claude

There are several ways to feed information into your Claude Code agent through Slack:

### Text messages

Type or paste text directly into the chat. Claude receives it as the message body. Good for short instructions, questions, and code snippets. Slack's message limit is 4,000 characters — for longer content, upload a file instead.

### File uploads

Drag and drop any file into the chat, or click the **+** button → **Upload from your computer**. Claude automatically downloads and reads the file based on its type:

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

Take a screenshot and paste it directly into Slack (Ctrl+V / Cmd+V). Claude downloads and visually processes it — great for sharing:
- UI bugs or layout issues
- Terminal output that's hard to copy as text
- Diagrams or architecture sketches
- Error dialogs or notifications

### Sending files back

Claude can send files back to you using the `reply` tool with file attachments — uploaded directly to Slack via the `files:write` API.

---

## Multi-Agent Setup

Run multiple Claude Code agents in the same Slack channel, each with their own named bot:

### Create one app per agent

Run the setup script once for each agent:

```bash
./setup.sh bubba        # frontend developer
./setup.sh paul         # database engineer
./setup.sh george       # PM / architect
./setup.sh ringo        # test runner
```

Each run creates a separate Slack app with its own identity. Repeat steps 2-2c for each.

### Invite all bots to a shared channel

1. Create a channel in Slack (e.g. `#project-alpha`)
2. For each bot: go to the channel → click the channel name → **Integrations** → **Add apps** → search for each bot name

### Configure each Claude Code session

On each machine where an agent runs:

```bash
# Install plugin (once per machine)
/plugin marketplace add mmackelprang/claude-code-channels
/plugin install slack@mmackelprang/claude-code-channels

# Configure with this agent's tokens (already done if you used setup.sh)
/slack:configure xoxb-THIS-AGENTS-BOT-TOKEN xapp-THIS-AGENTS-APP-TOKEN

# Opt into the shared channel
/slack:access group add C0123CHANNELID

# Start
claude --dangerously-load-development-channels plugin:slack@mmackelprang/claude-code-channels
```

> **Tip:** To find a channel ID, right-click the channel name in Slack → **Copy link**. The ID is the last segment of the URL (starts with `C`).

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

## Commands Reference

| Command | Description |
|---------|-------------|
| `/slack:configure` | Check status — tokens, access policy, allowed users |
| `/slack:configure <bot-token> <app-token>` | Save tokens |
| `/slack:configure clear` | Remove saved tokens |
| `/slack:access` | Show current access policy and allowed users |
| `/slack:access pair <code>` | Approve a pending pairing |
| `/slack:access deny <code>` | Reject a pending pairing |
| `/slack:access allow <userId>` | Manually add a user to the allowlist |
| `/slack:access remove <userId>` | Remove a user from the allowlist |
| `/slack:access policy <mode>` | Set DM policy: `pairing`, `allowlist`, or `disabled` |
| `/slack:access group add <channelId>` | Opt into a channel (mention-required by default) |
| `/slack:access group add <channelId> --no-mention` | Opt into a channel, respond to all messages |
| `/slack:access group rm <channelId>` | Stop listening in a channel |
| `/slack:access set ackReaction <emoji>` | React to messages on receipt (e.g. `eyes`) |

## Troubleshooting

**Bot doesn't respond to DMs:**
- Is Claude Code running with `--dangerously-load-development-channels`?
- Check `~/.claude/channels/slack/.env` has both `SLACK_BOT_TOKEN` and `SLACK_APP_TOKEN`
- Check the terminal for error messages

**Bot doesn't respond to @mentions in channels:**
- Did you opt in? Run `/slack:access group add <channelId>`
- Is the bot a member of the channel? Add it via Integrations → Add apps

**"Plugin not found" on install:**
- Add the marketplace first: `/plugin marketplace add mmackelprang/claude-code-channels`

**Duplicate responses:**
- Both `message` and `app_mention` events fire for @mentions. The plugin deduplicates these automatically. If you still see duplicates, check you're on the latest version.
