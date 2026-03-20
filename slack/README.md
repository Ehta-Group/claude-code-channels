# Slack Channel for Claude Code

Slack messaging bridge for Claude Code — send and receive messages via Slack DMs and channels with built-in access control and thread-aware conversations.

## Prerequisites

- [Claude Code](https://code.claude.com) v2.1.80+, authenticated with claude.ai
- [Bun](https://bun.sh) runtime (`bun --version`)
- A Slack workspace where you can create apps

## Setup

### 1. Create a Slack App

1. Go to [api.slack.com/apps](https://api.slack.com/apps) → **Create New App** → **From scratch**
2. Name the app (e.g. `bubba` or `code-agent`) and select your workspace
3. **OAuth & Permissions** → Add these Bot Token Scopes:
   - `app_mentions:read`, `channels:history`, `chat:write`, `files:read`, `files:write`
   - `groups:history`, `im:history`, `im:read`, `im:write`
   - `reactions:read`, `reactions:write`, `users:read`
4. **Socket Mode** → Enable → **Generate Token and Scopes** → add `connections:write` → Generate
   - Copy the **App-Level Token** (`xapp-...`)
5. **Event Subscriptions** → Enable Events → Subscribe to bot events:
   - `message.im`, `app_mention`, `message.channels`, `message.groups`
6. **Install to Workspace** → Copy the **Bot User OAuth Token** (`xoxb-...`)

### 2. Install the Plugin

```bash
/plugin install slack@mmackelprang/claude-code-channels
```

### 3. Configure Tokens

```bash
/slack:configure xoxb-YOUR-BOT-TOKEN xapp-YOUR-APP-TOKEN
```

### 4. Start with Channels Enabled

```bash
claude --channels plugin:slack@mmackelprang/claude-code-channels
```

Or for development/testing:

```bash
claude --dangerously-load-development-channels plugin:slack@mmackelprang/claude-code-channels
```

### 5. Pair Your Account

DM your bot on Slack. It replies with a pairing code. Approve it:

```bash
/slack:access pair <code>
```

Then lock down access:

```bash
/slack:access policy allowlist
```

## Multi-Agent Setup

To run multiple agents in one channel, create separate Slack apps with distinct names:

1. Create a new app at api.slack.com (e.g. `bubba`, `paul`, `ringo`)
2. Give each app the same scopes and event subscriptions
3. Install each to the workspace and invite them to the shared channel
4. On each machine, configure with that agent's tokens
5. Set group access: `/slack:access group add C0123CHANNELID`

## Commands

- `/slack:configure` — Set up tokens and check status
- `/slack:access` — Manage pairing, allowlists, and channel policies
- `/slack:access pair <code>` — Approve a pairing
- `/slack:access policy allowlist` — Lock down to approved senders only
- `/slack:access group add <channelId>` — Opt into a channel
