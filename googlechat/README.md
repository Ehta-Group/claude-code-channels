# Google Chat Channel for Claude Code

Google Chat messaging bridge for Claude Code — send and receive messages via Google Chat DMs and spaces with built-in access control and thread-aware conversations.

## Prerequisites

- [Claude Code](https://code.claude.com) v2.1.80+, authenticated with claude.ai
- [Bun](https://bun.sh) runtime (`bun --version`)
- A Google Workspace account with Google Chat
- A Google Cloud project with billing enabled

## Setup

### 1. Enable APIs

In the [Google Cloud Console](https://console.cloud.google.com):
1. Select or create a project
2. Go to **APIs & Services** → **Enable APIs**
3. Enable **Google Chat API**
4. Enable **Cloud Pub/Sub API**

### 2. Create Pub/Sub Topic

1. Go to **Pub/Sub** → **Topics** → **Create Topic**
2. Name it (e.g. `claude-code-agent`)
3. On the topic, click **Permissions** → **Add Principal**
   - Principal: `chat-api-push@system.gserviceaccount.com`
   - Role: **Pub/Sub Publisher**

### 3. Create Pull Subscription

1. On your topic, click **Create Subscription**
2. Name it (e.g. `claude-code-agent-sub`)
3. Delivery type: **Pull**

### 4. Create Service Account

1. Go to **IAM & Admin** → **Service Accounts** → **Create Service Account**
2. Name it (e.g. `claude-chat-bot`)
3. Grant **Pub/Sub Subscriber** role on the subscription
4. Go to **Keys** → **Add Key** → **Create new key** → **JSON**
5. Download and save the key file securely

### 5. Configure Chat API

1. Go to **APIs & Services** → **Google Chat API** → **Configuration**
2. Set **App name** (e.g. `bubba`), avatar, description
3. **Functionality**: check "Join spaces and group conversations"
4. **Connection settings**: select **Cloud Pub/Sub**, enter topic: `projects/YOUR-PROJECT/topics/YOUR-TOPIC`
5. **Visibility**: your domain or specific people

### 6. Install the Plugin

```bash
/plugin install googlechat@mmackelprang/claude-code-channels
```

### 7. Configure Credentials

```bash
/googlechat:configure /path/to/service-account-key.json my-project-id my-subscription-id
```

### 8. Start with Channels Enabled

```bash
claude --channels plugin:googlechat@mmackelprang/claude-code-channels
```

Or for development/testing:

```bash
claude --dangerously-load-development-channels plugin:googlechat@mmackelprang/claude-code-channels
```

### 9. Pair Your Account

Add your bot to a DM space in Google Chat. Send it a message. It replies with a pairing code. Approve it:

```bash
/googlechat:access pair <code>
```

Then lock down access:

```bash
/googlechat:access policy allowlist
```

## Multi-Agent Setup

To run multiple agents in one space, create separate Chat API configurations:

1. Create separate GCP projects (or use the same project with different Pub/Sub topics)
2. Give each bot a distinct name in Chat API Configuration
3. Add all bots to the shared space
4. On each machine, configure with that agent's credentials
5. Set group access: `/googlechat:access group add spaces/SPACEID`

## Commands

- `/googlechat:configure` — Set up credentials and check status
- `/googlechat:access` — Manage pairing, allowlists, and space policies
- `/googlechat:access pair <code>` — Approve a pairing
- `/googlechat:access policy allowlist` — Lock down to approved senders only
- `/googlechat:access group add <spaceId>` — Opt into a space
