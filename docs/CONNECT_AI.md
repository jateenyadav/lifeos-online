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
  `get_food_and_weight`, `list_transactions`, `spending_summary`, `list_khata`.
- **Look and add:** all of those, plus `add_note`, `append_to_note`, `add_reminder`,
  `complete_reminder`, `add_routine`, `tick_routine`, `log_workout`, `log_gym_session`, `log_meal`,
  `log_body_weight`, `add_transaction`, `add_khata_entry` and `undo_add`.
- **Look, add and change:** all of those, plus `update_note`, `update_routine`, `update_workout`,
  `update_transaction` and `set_budget`.

There is no delete tool. An AI app can only take back what an AI app added, and only for 24 hours.

## 4. How it is kept safe

- A key looks like `lifeos_...` and is 256 random bits. The database keeps only a one-way
  fingerprint (SHA-256) and the last 4 characters.
- A key opens one account, and only the AI address. It does not work on the normal API or in Settings.
  Your website login does not work on the AI address.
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
- The AI address goes straight to Render, not through Netlify. Netlify stops a request after about
  26 seconds, which is too short when Render is waking up.
- [netlify/functions/keep-awake.mjs](../netlify/functions/keep-awake.mjs) visits the server every
  10 minutes from 6:30 to 00:20 India time, because Render's free server falls asleep after
  15 quiet minutes. It uses about 570 of the 750 free hours a month. If you add a second free Render
  service, shorten the hours or delete the file.

## 6. If something is wrong

- **"This key does not work":** it was switched off, is too old, or a character is missing. Make a
  new key. In Claude, remove the connector and add it again: its sign-in settings cannot be edited.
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
