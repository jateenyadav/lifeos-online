# Connect your AI

Talk to Claude, and LifeOS is updated. No app to open, no form to fill.

> You: "I had 3 rotis and dal for lunch, and paid 250 for it by UPI."
> Claude: saves the meal in Gym and ₹250 under Food in Money.

LifeOS does this with **MCP** (Model Context Protocol). MCP is a standard plug between AI apps and
other apps. Claude is on one end, LifeOS is on the other.

```text
You  ->  Claude (website, phone, Claude Code)
              |  your question + your LifeOS key
              v
         LifeOS server  /api/mcp   checks the key, runs one small tool
              |
              v
         your own data in MongoDB  ->  shows up on the website and phone
```

## 1. Connect Claude (2 minutes)

1. Open LifeOS on the web. Go to **Settings**, then **Connect your AI**, then **Open**.
2. Choose what it may do. Press **Make a key**.
3. Keep that screen open. The key is shown only once.

**Claude website or app**

1. Open [Claude's connectors page](https://claude.ai/customize/connectors).
2. Press **+ Add**, then **Add custom connector**.
3. Paste the address. Press **Continue**.
4. Under **Sign-in method** choose **API key**. Paste the key. Leave **Send as** on **Authorization: Bearer**.
5. Press **Add**.

Do this once on the website. It then also works in the Claude phone app.
Claude's free plan allows one custom connector.

**Claude Code**

Choose **Claude Code** on the key screen. Copy the command, paste it in the terminal, press Enter.

Another AI app works too if it can use a remote MCP server with an `Authorization: Bearer` key.

**Muse (Meta)**

Muse takes no key. It signs in to LifeOS, and you press Allow.

1. In LifeOS on the web: **Settings**, **Connect your AI**, **Open**, **Connect Muse**.
2. Copy message 1. Paste it in a new Muse chat.
3. Muse shows a sign-in link. Open it in Safari or Chrome, not inside WhatsApp: Google sign-in is
   often blocked there. Sign in, choose **Look and add**, press **Allow**.
4. On the phone: LifeOS, **More**, **Money sync**, turn on **Sync Money with LifeOS**.
5. Copy message 2 into the same chat. It sets up the daily payments.

## 1b. Payments from your e-mail

Muse reads your e-mails (and INDmoney, when that is connected to Muse). LifeOS never sees your
mailbox. Muse only sends the payments it found, and LifeOS decides what is new:

- Every payment carries the id of its e-mail. The same e-mail is saved once, on any day.
- The phone's bank SMS and the e-mail about one payment become one entry. They match by bank
  reference, or by amount, direction, account and time (3 hours).
- When the SMS arrives after the e-mail, the phone's entry stays and the e-mail's entry goes. Its
  category and note move over.
- Not sure? It is saved and waits in **Money**, **Review**. Nothing is dropped.
- A payment you deleted does not come back.
- Before **Money sync** is on, nothing is saved and Muse says why.

## 2. Things you can say

- "What is left for me today?"
- "Remind me to pay the electricity bill on the 5th at 10 in the morning."
- "Tick Vitamin D and the evening walk."
- "Add milk and eggs to my shopping note."
- "Bench press 3 sets of 8 at 50 kg, then 20 minutes of walking. Save it."
- "How much did I spend on food this month, compared with last month?"
- "Rahul gave me back 500."
- "That lunch was 280, not 250. Fix it."
- "Take that back." (an entry an AI app added in the last 24 hours)

## 3. What the AI may do

You choose one level for each key.

- **Only look:** `get_today`, `search_notes`, `get_note`, `list_routines`, `list_workouts`,
  `get_food_and_weight`, `list_transactions`, `spending_summary`, `list_khata`,
  `payment_import_status`.
- **Look and add:** all of those, plus `add_note`, `append_to_note`, `add_reminder`,
  `complete_reminder`, `add_routine`, `tick_routine`, `log_workout`, `log_gym_session`, `log_meal`,
  `log_body_weight`, `add_transaction`, `import_payments`, `add_khata_entry` and `undo_add`.
- **Look, add and change:** all of those, plus `update_note`, `update_routine`, `update_workout`,
  `update_transaction` and `set_budget`.

There is no delete tool. An AI app can only take back what an AI app added, and only for 24 hours.

## 4. How it is kept safe

- A key looks like `lifeos_...` and is 256 random bits. The database keeps only a one-way
  fingerprint (SHA-256) and the last 4 characters.
- A key opens one account, and only the AI address. It does not work on the normal API or in Settings.
  Your website login does not work on the AI address.
- An app that signs in (Muse) gets a token for one hour and renews it by itself. Only its fingerprint
  is stored. It ends when you press **Switch off**, or after 90 days without use.
- Only known apps may sign in: meta.ai, muse.ai, claude.ai, claude.com, chatgpt.com, and programs on
  your own computer. Nobody else can pretend to be Muse.
- Switch a key off at any time in Settings. It stops at once.
- A key stops by itself after 90 days without use. One person can have 10 keys.
- Other websites are refused. Wrong keys are limited to 30 tries a minute, a working key to
  120 requests a minute, and one person to 120 tool calls a minute over all keys.
- Settings shows the newest 20 things AI apps saved, with the app name and the time. The list is
  kept for 30 days.
- An AI can take back only what an AI added in the last 24 hours, and not after you changed it.
- The same save sent twice within 10 minutes is stored once.
- The AI is told that text inside your notes and payments is data, not orders.
- Deleting your account deletes its keys and this list.

What you ask Claude to read is sent to Claude. If you do not want that for something, do not ask about it.

## 5. Settings for the server

- `PUBLIC_API_URL` (optional): the public address of the API, for example `https://api.example.com`.
  It is only used to show the right address on the key screen. On Render it is found by itself.
- `OAUTH_REDIRECT_HOSTS` (optional): more web addresses AI apps may sign in from, separated by
  commas. When an app is refused, the server log says `AI app with an unknown address: <host>`.
- The first address in `WEB_ORIGINS` is the website that shows the Allow screen.
- The AI address goes straight to Render, not through Netlify. Netlify stops a request after about
  26 seconds, which is too short when Render is waking up.
- [netlify/functions/keep-awake.mjs](../netlify/functions/keep-awake.mjs) visits the server every
  10 minutes from 6:30 to 00:20 India time, because Render's free server falls asleep after
  15 quiet minutes. It uses about 570 of the 750 free hours a month. If you add a second free Render
  service, shorten the hours or delete the file.

## 6. If something is wrong

- **"This key does not work":** it was switched off, is too old, or a character is missing. Make a
  new key. In Claude, remove the connector and add it again: its sign-in settings cannot be edited.
- **Muse says the sign-in did not finish:** the free server was asleep. Ask Muse to connect again. A
  link works for 15 minutes and once.
- **Muse asks for a client ID or a secret:** answer "Use dynamic client registration, there is none".
- **The first answer is slow, or fails once:** the free server was asleep (at night). Ask again
  after a minute.
- **Claude says it can only read:** the key is **Only look**. Make a new one with more access.
- **Claude asks for permission every time:** in Claude, open the connector and set the tools you
  trust to **Always allow**.
- **A wrong entry was saved:** say "take that back", or fix it in LifeOS like any other entry.

## 7. For developers

- `server/src/mcp/endpoint.js`: the door. Checks origin, limits and key, then hands over to the
  official MCP library. Works with the 2026-07-28 version of MCP and the older 2025 ones.
- `server/src/mcp/keys.js`: make, check, list and switch off keys.
- `server/src/mcp/oauth.js`: signing in without a key (OAuth 2.1, PKCE, app registration), and the
  addresses under `/.well-known/` and `/oauth/`.
- `server/src/money/mail-import.js`: when two payments are the same one.
- `server/src/mcp/toolbox.js`: gives a key its tools, saves the list of changes, stops repeats.
- `server/src/mcp/tools/*.js`: the tools. They call the same code as the website, so all rules and
  limits are the same.
- `server/src/mcp/connect-router.js`: `/api/connect` for the Settings screen.
- `apps/web/src/connect/`: the Settings screen.

To add a tool, add one object to the right file in `tools/`: name, title, access level, input,
description, and a `run` function. Then test it in `server/test/mcp-tools.test.js`.

Try it on your computer:

```sh
npm run dev
# make a key on http://localhost:5173, then:
claude mcp add --scope local --transport http lifeos-local http://localhost:4000/api/mcp --header "Authorization: Bearer YOUR_KEY"
```

Tests: `npm test`, and `npm run test:integration --workspace server` with a throwaway MongoDB.
