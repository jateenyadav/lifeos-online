# Money sync: phone ⇄ LifeOS server ⇄ website

Payments, accounts, cards, bank balances, categories, merchants, khata and budgets that
the phone's Money space (SpendSense) holds are synced both ways with the LifeOS server.
The website's Money pages show them and can edit them; edits come back to the phone.

Decisions (user, 2026-12-04): two-way sync of everything listed above; photos sync too
with their own on/off switch; existing website-only money data is
replaced by the phone's when the phone links (no import screen). Since 2027-01-01 it is first copied
to `moneyarchives`, so nothing is lost.

## 1. Architecture

- The phone's SpendSense rows are the source of truth. The server stores them as
  **records** (same envelope and rules as Gym, `docs/GYM.md` §3–4).
- The existing Money service (`server/src/money/service.js`) keeps working unchanged on
  top of them through a new **record store** (`server/src/money/record-store.js`) that
  implements the same store contract as `store-mongo.js` / `memory-store.js`
  (`list/find/findOne/count/create/update/updateMany/remove/removeMany`), translating
  record data ⇄ the server row shapes (`translate.js`). Website, Personal AI, Tell LifeOS,
  Today keep calling `/api/money/*`.
- A phone push stores rows as-is (no service logic runs). Service logic runs only for
  website actions; its effects become ordinary record changes the phone pulls.
- Per user: `moneyStore` = `'mongo'` (today, default) or `'records'` (after linking).

## 2. Identity (SpendSense schema v6)

Drive restore deletes every table and re-inserts rows with their int ids
(`backup_service.dart` `restore()`), so int ids are not stable. Every synced row gets a
`uid` column that travels inside backups:

- `uid TEXT` on: BankAccounts, CardDetails, BalanceSnapshots, Categories, Merchants,
  MerchantAliases, Transactions, TransactionSplits, KhataContacts, KhataEntries,
  KhataAdjustments, Settlements, Attachments, Budgets.
- New rows: 24 lowercase hex chars (96 random bits) — same shape as Mongo ObjectIds, so the
  money router's 24-hex id check keeps working.
- System categories: fixed uid = first 24 hex chars of `sha1('sys:' + name)`, so two
  installs never create two "Groceries".
- v6 migration backfills existing rows; `AppDatabase.ensureUids()` runs in `beforeOpen`
  and after every restore (so v5 backups get uids).
- `BackupService.restore` writes AppSetting `sync_restored_from = <backup exportedAt ms>`;
  the key is in `SettingKeys.driveKeys` (kept on restore, not part of the data hash).
- **Release note:** older SpendSense refuses newer-schema backups, so the SpendSense app
  and LifeOS must both be updated to schema v6 together.

## 3. Records

Envelope `{col, id, updatedAt, deleted, data}`; `id` = the row's `uid`.

| col | phone table |
|---|---|
| `account` | BankAccounts |
| `card` | CardDetails |
| `snapshot` | BalanceSnapshots (latest per account + last 120 days) |
| `category` | Categories |
| `merchant` | Merchants (without `txnCount`) |
| `alias` | MerchantAliases |
| `txn` | Transactions |
| `split` | TransactionSplits |
| `contact` | KhataContacts |
| `entry` | KhataEntries |
| `adjustment` | KhataAdjustments |
| `settlement` | Settlements |
| `attachment` | Attachments (without `filePath`; plus `blob:{bytes, sha256}`) |
| `budget` | Budgets |
| `device` | id `me`: `{tz}` (IANA zone, e.g. `Asia/Kolkata`) |

`data` = drift `toJson()` of the row minus its int `id`; every foreign-key int is replaced
by the parent's **uid** under the same key (`accountId: "<uid>"`); DateTimes are epoch ms.
Unknown keys are allowed (known keys validated; record ≤ 16 KB). Never synced:
AppSettings, NotificationEvents, ImportJobs, AuditLogs, message bodies.

Server-only fields (purpose, sourceApp, splitPeople, photo captions, …) live in `ext`,
which only the server writes; applying a phone change keeps the stored `ext`.

## 4. Sync protocol

`POST /api/money/sync` — phone only (`X-LifeOS-Client: mobile`). Body/reply, limits
(≤ 500 changes, 2 MB body, 1000 per page, `more`), per-user serial queue, last-write-wins
on `updatedAt` (ties keep the stored copy), clamp to now + 5 min, tombstones `data:{}`,
`{error, index}` for a rejected change (client parks it and continues): exactly as Gym.

Other routes:
- `GET /api/money/sync/status` → `{linked, lastPhoneSyncAt, seq}` (website shows
  "Phone synced 2 min ago" and refetches when `seq` changes or the tab regains focus).
- `POST /api/money/link` (phone): switches the user to `'records'`, copies the user's old Mongo
  money documents to `moneyarchives` and then deletes them (txns, accounts, khata, budgets, merchant memory, photos,
  audits). Idempotent.
- `DELETE /api/money/link`: "Stop syncing": deletes the server's money records + blobs and
  switches back to an empty `'mongo'` store. The phone keeps its data.
- `PUT /api/money/sync/blobs/:id` (phone, image bytes for an attachment record),
  `GET /api/money/photos/:id` (existing route) serves them. Web uploads create an
  attachment record + blob; the phone downloads them lazily.
- `GET /api/money/categories` → the user's categories (records), for the website.

Server storage: `moneyrecords {userId, col, id, updatedAt, deleted, data, ext, seq}`
(unique `{userId, col, id}`, index `{userId, seq}`), `moneycounters`, `moneyblobs
{userId, id, mime, bytes, data}`; tombstones purged after 90 days; all included in
account deletion. Never log record data.

## 5. Phone

LifeOS glue only (`apps/mobile/lib/money/sync/*`, wired in `main.dart`), never through
SpendSense repos:
- A separate state database `lifeos_money_sync.sqlite` (never backed up): per
  `(col, uid)` the hash of the last version agreed with the server, `dirty`, `parked`;
  meta: cursor, LifeOS user id, last restore seen.
- **Change detection by diff**: read synced tables → build records → hash → compare
  (new uid = create, changed hash = update, missing uid = tombstone).
- `updatedAt` for a detected change: the row's own `updatedAt` if it moved forward; else,
  if a restore happened since the last diff, the restored backup's `exportedAt`
  (`sync_restored_from`); else now.
- **Applying pulls**: one transaction, parents first, UPDATE existing / INSERT new (never
  `insertOrReplace`: REPLACE fires ON DELETE CASCADE); unknown parent → keep in an inbox and
  retry; after writing, store the new hash so it is not echoed back. Local dirty vs
  incoming: newer `updatedAt` wins.
- Runs on open/resume, every 90 s while open, on background, 3 s after a local change.
  After a pull that changed rows, run the Drive sync with push so the SpendSense app gets
  the web edits quickly.
- First sync: blank phone + server data → pull; phone data + empty server → upload all
  (500 per call); both → pull first, then diff.
- Photos (switch, default on): shrink to 1280 px JPEG (~q70, ≤ 400 KB target, 1.5 MB max),
  upload after the record is accepted; keep the server's 500-photos-per-user cap.
- Settings (Money settings or More → Money sync): on/off with a plain privacy note
  ("your money data will also be stored on your LifeOS server"), photos switch, status,
  "Stop syncing and delete from server".

## 6. Website

- Categories come from `/api/money/categories` (names + colours), not the fixed list.
- Budgets read "every month".
- "Phone synced N min ago" line; refetch on `seq` change / focus.
- Split payments: totals use the split rows (or show a "split" note) — must match the phone.

## 7. Tests that must exist

- SpendSense: v5→v6 backfill; restore of a v5 backup gets uids; uids survive
  export/restore; data hash unaffected by `sync_restored_from`.
- Server: the whole existing Money test suite also runs against `record-store.js`;
  record → row → no-op patch → identical record; LWW, tombstones, paging, `ext` kept;
  link deletes old data; stop-sync deletes records; account deletion; parity fixture
  (same totals as the phone's Dart domain); 20k transactions per request stays fast.
- Phone: codecs; diff (insert/update/delete, restore uses exportedAt, txnCount ignored);
  updating a contact keeps its khata entries (no cascade); deferred foreign keys; first-sync
  cases; restore then sync never overwrites a newer web edit.
- Website: categories from the server; sync status line.
