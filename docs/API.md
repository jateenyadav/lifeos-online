# Shared authentication API

Development base: `http://localhost:4000/api`. Flutter appends endpoint paths to its configured `API_BASE_URL`, which must include `/api`.

## Endpoints

- `GET /health`: check server and database readiness.
- `POST /auth/register`: create an email/password account and sign in.
- `POST /auth/login`: sign in with an ID or email and password.
- `POST /auth/google`: verify a Google ID token and sign in.
- `GET /auth/me`: return the current user.
- `POST /auth/logout`: revoke this session and clear the cookie.
- `DELETE /auth/account`: permanently delete this account, all its sessions, daily spaces, money records, gym records, saved AI knowledge, and AI app keys after identity confirmation.
- `GET /workspaces`: load this account's daily spaces.
- `POST`, `PATCH`, and `DELETE /workspaces/...`: create, update, and remove owned entries. See [the workspace guide](WORKSPACES.md) for the routes and fields.
- `POST /workspaces/money/notifications`: queue a parsed INR payment for review. The current Android reader uses this route.
- `POST /workspaces/money/payments` and `/payments/:id/confirm`: save reviewed payment details.
- `POST /workspaces/money/payments/:id/dismiss`: ignore a pending payment.
- `POST /workspaces/money/trips` and `/trip-items`: save trip plans, shared costs, and repayments.
- `GET /workspaces/money/summary`: get people and trip balances. See [Money review](MONEY_REVIEW.md) for all fields.
- `POST /workspaces/notification-expenses`: legacy automatic expense import for older clients only. The current client does not use it.
- `POST /gym/sync`: send and receive Gym records. See [Gym sync](#gym-sync) below and [the Gym contract](GYM.md).
- `/mcp`: where AI apps connect with their own key. See [AI apps](#ai-apps-mcp) below and [Connect your AI](CONNECT_AI.md).
- `GET /connect`, `POST /connect/keys` and `DELETE /connect/keys/:id`: the "Connect your AI" part of Settings.

### Legacy notification expense request

Older native Android readers send structured fields, never the full notification.
For current pending-review requests, follow [Money review](MONEY_REVIEW.md).
Use the same mobile session header as other workspace requests.

```json
{
  "title": "Payment to Lunch shop",
  "date": "2026-10-07",
  "amountMinor": 12550,
  "category": "Other",
  "payment": "UPI",
  "note": "Auto-added from a new notification. Please check the details.",
  "currency": "INR",
  "sourceApp": "com.example.bank",
  "notificationKey": "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
}
```

`amountMinor` is whole paise. `notificationKey` is a 64-character lowercase hexadecimal SHA-256 code.
The server adds `source: "notification"` and does not return the duplicate code.
It returns HTTP 200 with `{ "entry": ... }` for both a new import and a retry.
A retry does not overwrite your edits.
If you previously deleted the imported expense, it returns `{ "entry": null }` and does not restore it.
Deleting an imported expense keeps a hidden duplicate marker in storage.
The normal expense endpoint does not accept notification metadata from manual editors.

The date is the local day the notification was posted, not an independently verified bank settlement date.
Only INR is accepted. Other currencies need separate accounting support.

### Registration request

```json
{
  "name": "New Learner",
  "email": "learner@example.com",
  "password": "YOUR_NEW_PASSWORD",
  "confirmPassword": "YOUR_NEW_PASSWORD"
}
```

The name must contain 1 to 100 characters after trimming.
The email must be valid and at most 254 characters.
Emails are trimmed and lowercased before storage.
Passwords need at least 8 characters and at most 72 UTF-8 bytes.
Confirmation must match exactly. Password whitespace is preserved.
Registration returns `201` with the same session response as login.
Duplicate emails return `409`, including emails already used by Google accounts.
Unique database indexes also prevent duplicate accounts during simultaneous requests.
Registered accounts have `loginId: null` and sign in using their email.
No email is sent. Email ownership is not verified by password registration.

### Password request

```json
{ "identifier": "demo", "password": "YOUR_PASSWORD" }
```

Identifiers are trimmed and lowercased. Passwords are not trimmed. Passwords longer than 72 UTF-8 bytes are rejected to avoid bcrypt’s truncation behavior.

### Google request

```json
{ "idToken": "TOKEN_RETURNED_BY_GOOGLE" }
```

The backend verifies the actual token. Sending a name, email or Google user ID alone cannot authenticate a user.

### Account deletion request

Send a valid session cookie or mobile Bearer token.
Password accounts send:

```json
{ "confirmation": "DELETE", "password": "YOUR_PASSWORD" }
```

Google accounts send:

```json
{ "confirmation": "DELETE", "idToken": "FRESH_TOKEN_RETURNED_BY_GOOGLE" }
```

The verified Google identity must match the signed-in account.
The server chooses the account from the session. Caller-supplied account IDs are rejected.
Success returns `204`, clears the browser cookie, and revokes every session for that account.
Cleanup uses a database transaction. If any storage operation fails, deletion is rolled back.
This endpoint requires MongoDB with transaction support, such as Atlas or a local replica set.
See [Account deletion](ACCOUNT_DELETION.md) for the mobile confirmation and deployment limits.

### Website response

```json
{
  "user": {
    "id": "MONGODB_USER_ID",
    "name": "LifeOS Learner",
    "email": "demo@lifeos.local",
    "loginId": "demo",
    "provider": "password"
  },
  "expiresAt": "SESSION_EXPIRY_ISO_TIMESTAMP"
}
```

The backend sets an HttpOnly session cookie; it does **not** include a token in the JSON response for browser requests. The browser uses `credentials: 'include'`. Google users have `provider: "google"` and may have a null `loginId`.

### Native response

Native clients send `X-Client-Type: mobile`, without a browser Origin. The response additionally contains `token`. Later requests send `Authorization: Bearer TOKEN`. Flutter stores this token in platform secure storage.

The client-type header only selects a transport; it is **not proof of identity**. All authenticated endpoints still verify the session. A request with a browser Origin cannot bypass origin validation by claiming to be mobile.

### Error response

```json
{ "message": "Incorrect ID/email or password." }
```

- `400`: invalid request data or JSON.
- `401`: incorrect credentials, invalid Google identity or missing/expired session.
- `403`: rejected request origin.
- `409`: email already registered, or a Google account conflicts with an existing account.
- `413`: request body exceeds 16 KB.
- `429`: too many requests/sign-in attempts.
- `503`: Google configuration missing, or database unavailable at the health endpoint.

Logout returns `204` with no JSON body. It is idempotent: calling it for an already-ended session is safe.

## Gym sync

`POST /gym/sync` is the only Gym route. It needs the signed-in session (cookie or `Authorization: Bearer`). The full record shapes are in [GYM.md](GYM.md) §3.

```json
{
  "cursor": 0,
  "changes": [
    {
      "col": "session",
      "id": "<uuid v4>",
      "updatedAt": 1764825600000,
      "deleted": false,
      "data": {}
    }
  ]
}
```

- Every change is checked before anything is saved. One bad change returns `400` with `{ "error": "...", "index": 3 }` (the position of the bad change) and nothing is saved.
- Ids: lowercase UUID v4, except `profile` (`"me"`) and `day` / `health` (the date `YYYY-MM-DD`). Unknown keys are refused. Weights are rounded to 1 decimal.
- Last write wins on `updatedAt`. When the stored record is the same age or newer, the server keeps it (a tie keeps the stored copy, so a resent change does nothing). Each saved change gets the next per-user `seq`.
- Tombstones (`deleted: true`) skip the data check and are stored with `data: {}`. Tombstones older than 90 days are purged once a day.
- `health` changes are accepted only with the header `X-LifeOS-Client: mobile` (the phone app). The website can read them.
- Limits: 500 changes per call, 2 MB body, 64 KB `data` per record, 20,000 records per user per collection (only new records count; updates are always allowed), 60 syncs per minute per user.

Reply (`200`), every record of this user with `seq > cursor`, ordered by `seq`, at most 1000:

```json
{
  "cursor": 42,
  "more": false,
  "changes": [
    { "col": "...", "id": "...", "updatedAt": 0, "deleted": false, "data": {} }
  ]
}
```

Keep calling with the returned `cursor` (and no changes) while `more` is `true`. Records you just sent come back too.

## Money sync

Two-way sync of the phone's Money space (SpendSense) with the server. The contract is [MONEY_SYNC.md](MONEY_SYNC.md); record shapes are §3 there. All routes are under `/api/money` and need the signed-in session.

- `POST /money/link` (phone only, header `X-LifeOS-Client: mobile`): switches the account to synced records and **deletes** the account's old website-only Money documents. Reply `{ linked: true, lastPhoneSyncAt, seq, removed }`. Calling it again changes nothing (`removed: 0`).
- `POST /money/sync` (phone only, linked): same body, reply, paging and last-write-wins rules as `POST /gym/sync`, with these differences:
  - `col` is one of `account, card, snapshot, category, merchant, alias, txn, split, contact, entry, adjustment, settlement, attachment, budget, device`.
  - `id` is the row's `uid`: 24 lowercase hex characters. `device` uses id `me` with `data: { tz }` (an IANA zone; default `Asia/Kolkata`).
  - `data` is the drift row as JSON without its int `id`; foreign keys are parent uids, DateTimes are epoch ms. Known keys are type-checked; **unknown keys are kept as sent**. At most 16 KB per record, 100,000 records per collection.
  - `updatedAt` later than now + 5 minutes is stored as now + 5 minutes.
  - The server keeps server-only fields (purpose, caption, …) in a hidden `ext` that is never sent and never lost when the phone changes the record.
- `GET /money/sync/status` → `{ linked, lastPhoneSyncAt (ISO or null), seq }`. The website refetches when `seq` changes.
- `PUT /money/sync/blobs/:id` (phone only, linked): the photo bytes of an `attachment` record, raw body, `Content-Type: image/jpeg|image/png|image/webp` matching the record's `mimeType`, at most 1.5 MB. If the record has `blob.sha256`, the bytes must match. Reply `{ id, bytes, sha256 }`. `GET /money/photos/:id` serves them (404 until uploaded).
- `DELETE /money/link` ("Stop syncing", phone or website): deletes the server's Money records and photos and goes back to an empty Money store. The phone keeps its data. `seq` never goes back.
- `GET /money/categories` → `{ source: 'records' | 'fixed', items: [{ id, name, kind, color, iconCode, colorValue, isSystem, sortOrder }] }`. A linked account's category fields accept only these names (any case) or `Uncategorized`.

Error codes (in the body next to `error`): `phone_only` (403), `not_linked` (409), `no_record` (404, sync the attachment first), `hash_mismatch` (409), `bad_image` (400), `too_large` (413), `photo_limit` (400, 500 photos). A bad change is `400 { error, index }` and nothing from that call is saved. Rate limits: 60 syncs and 120 photo uploads per minute per user.

## AI apps (MCP)

`/mcp` speaks [MCP](https://modelcontextprotocol.io) over HTTP (`POST` only, JSON body up to 256 KB). It accepts only an AI app key in `Authorization: Bearer lifeos_...`. Cookies and mobile tokens do not work here, and an AI app key works nowhere else. The tools are listed in [Connect your AI](CONNECT_AI.md).

- `401 { error: 'invalid_key' }`: no key, a wrong key, or one that is switched off or too old.
- `403 { error: 'origin_not_allowed' }`: a browser page that is not Claude or this app.
- `429`: more than 30 wrong keys a minute from one network, or 120 requests a minute with one key.
- `503 { error: 'not_available' }`: this server has no storage for keys.

`/connect` needs the normal sign-in:

- `GET /connect` → `{ address, keys: [{ id, name, access, hint, createdAt, lastUsedAt, expiresAt }], changes: [{ id, at, app, summary, takenBack }] }`.
- `POST /connect/keys` with `{ name, access: 'read' | 'add' | 'edit', timeZone? }` → `201 { key, item }`. `key` is never sent again. At most 10 keys.
- `DELETE /connect/keys/:id` → `204`. The key stops at once.
- `GET /connect/requests/:id` → `{ name, host }`: the AI app that waits for an Allow.
- `POST /connect/requests/:id` with `{ allow: true, access, timeZone? }` or `{ allow: false }` → `{ redirectTo }`.

Apps that sign in instead of using a key (OAuth 2.1, no `/api` in front): `GET /.well-known/oauth-protected-resource`, `GET /.well-known/oauth-authorization-server`, `POST /oauth/register`, `GET /oauth/authorize`, `POST /oauth/token`, `POST /oauth/revoke`.

## Database collections

`users` contains normalized email, optional login ID, display name, optional bcrypt password hash, optional unique Google subject ID and timestamps. Password hashes are excluded from normal queries and never returned in public responses.

`sessions` contains a SHA-256 hash of a random 32-byte token, user reference, expiry and timestamps. Token hashes are unique. Expiry has a MongoDB TTL index; the API also checks it on every session lookup.

`gymrecords` holds one row per Gym record (`userId, col, id, updatedAt, deleted, data, seq`; unique `{userId, col, id}`, index `{userId, seq}`). `gymcounters` holds each user's last `seq`.

`moneyrecords` holds one row per synced Money record (`userId, col, id, updatedAt, deleted, data, ext, seq`; unique `{userId, col, id}`, index `{userId, seq}`). `moneycounters` holds each user's last `seq` and last phone sync time. `moneyblobs` holds photo bytes (`userId, id, mime, bytes, sha256, data`). Tombstones older than 90 days are purged daily. Account deletion removes all three.

`aikeys` holds AI app keys (`userId, keyHash, hint, name, access, timeZone, lastUsedAt, expiresAt`; unique `keyHash`; removed after `expiresAt`). `aichanges` holds what AI apps saved (`userId, keyId, keyName, tool, kind, summary, place, entryIds, undo, undoneIds, fingerprint`) and is removed after 30 days. Account deletion removes both.

Session duration defaults to seven days. Sessions are not refreshed indefinitely. Every device/browser gets its own session; a fresh login with an existing session rotates/revokes that old session.

## Included safeguards

- Backend schema validation and fixed string-based queries.
- bcrypt password hashing; no plaintext password persistence.
- Verified Google signature/issuer/expiry/audience and verified email.
- No automatic email-based account linking.
- HttpOnly browser cookies, Secure host-prefixed cookies in production, and explicit SameSite settings.
- Exact web-origin allowlist, mutation-origin checks and credentialed CORS.
- API rate limiting and a stricter sign-in limiter.
- Secure mobile token storage, disabled Android backups and debug-only local HTTP exceptions.
- Session revocation, explicit expiry and no-store responses.
- Validated, rate-limited password registration with hashed passwords and unique emails.
- No default production seed account.

## Personal AI

The signed-in user can access `/api/ai`. Write requests use the same origin checks as workspace routes.

- `GET /api/ai/status`: `{ lifeos: { available, providers, dailyLimit, message } }`. The apps hide AI while `available` is false.
- `GET /api/ai/knowledge`: the user's saved knowledge documents.
- `POST /api/ai/knowledge`: save `{ title, topic, content }`. Topic is `workouts`, `routines`, or `spending`.
- `DELETE /api/ai/knowledge/:id`: remove one owned knowledge document.
- `POST /api/ai/chat`: answer a question using selected private saved data.

Chat fields are `question`, `topics`, `cloudConsent: true`, optional `provider: 'lifeos'` and optional `history`.
`history` contains at most three alternating user/assistant pairs, with 1,000 characters per message.
Only the free server-side LifeOS AI is offered. There is no local model and no bring-your-own key.
Responses include `answer`, `provider`, `model`, `remainingToday`, `sources`, scanned `counts`, and `limited`.
Only one answer may run per user at a time. Chat is limited to 12 requests per minute per user.
AI request bodies have a 64 KB limit. Chat is not persisted.
`POST /api/ai/act` (Tell LifeOS) returns `{ reply, proposal? }`; save a proposal by POSTing
`proposal.values` to `/api${proposal.path}` (for spending that is `/api/money/txns`).
See [Personal AI](PERSONAL_AI.md) for setup, privacy, retrieval limits, and examples.

## Before deploying publicly

1. Use HTTPS for both website and API; update all public origins and OAuth settings. Host the website and `/api` behind one origin/reverse proxy when possible.
2. The web app’s default `/api` URL needs a real production reverse proxy. Vite’s development proxy does not exist in the built files. Otherwise, set `VITE_API_URL` to your HTTPS API URL before building and configure credentialed CORS.
3. Set `NODE_ENV=production`, a protected MongoDB connection and exact HTTPS `WEB_ORIGINS`. Use authenticated MongoDB/Atlas with restricted network access; the provided no-auth Docker service is localhost-only development infrastructure.
4. Set `COOKIE_SAME_SITE=none` only when cross-site cookies are truly required. Production cookies are Secure. Browser third-party-cookie restrictions may still block cross-site sessions; prefer same-origin deployment.
5. Set `TRUST_PROXY_HOPS` only to match your real proxy topology; never blindly trust every incoming forwarded address.
6. Replace the in-memory rate-limit store with a shared persistent limiter when running multiple instances. Add account-focused abuse controls and monitoring, not just IP limits.
7. Remove demo access, define real account provisioning, and add registration/email verification/password reset as deliberate separate features.
8. Add password changes, session management/revoke-all, CSRF protections appropriate to your deployed architecture, operational logging without secrets, and security review.
9. Configure Android release signing and Apple provisioning, real app IDs/icons and approved Google branding. Review iOS Google-login rules and implement another login option if required.
10. Test real Google sign-in and native secure storage on actual devices. Unit tests/mock providers are not a replacement for SDK, OAuth or store-review checks.
