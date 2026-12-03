# Money in the LifeOS app = SpendSense

Since mobile 0.3.0 the **Money** space of the LifeOS Android app is the complete
SpendSense app: Google sign-in that restores your backup, fingerprint lock,
encrypted Google Drive backup, SMS and payment-notification capture, floating
banner, Share → LifeOS, Quick Settings tile, Khata, cards, reimbursements and
analytics. Nothing was rewritten: the code is copied from SpendSense.

## How the code is shared

- SpendSense (private repo `spendsense`) is the single source of truth.
- `apps/mobile/tool/sync_spendsense.py` copies it here:
  - Dart `lib/` → `apps/mobile/lib/spendsense/` (do not edit there),
  - Kotlin capture layer → `android/.../lifeos_mobile/spendsense/`,
  - drawables and the Plus Jakarta Sans font.
  - Real names in examples are replaced with made-up ones (this repo is public); the
    script fails if any remain. Tests built from personal notes stay in the private repo.
- LifeOS glue lives outside the copied folder: `lib/money/money_space.dart`
  (embeds `SpendSenseApp`, maps its five sections onto LifeOS's nav bar, back button),
  `lib/money/money_palette.dart` (LifeOS colours for SpendSense screens) and
  `configureMoney()` in `lib/main.dart` (`HostApp.lifeOs`, palette, one shared
  Google sign-in set-up).
- Update: change SpendSense, run its tests, then `python3 tool/sync_spendsense.py`.

Money data is stored on the phone (SQLite) and in the user's own Drive. It is not part
of the LifeOS server account, so the website's Money pages (`/api/money`) are separate.

## Same backup in both apps

Both apps write encrypted `spendsense-*.ssbackup` files (same format, same key file
`spendsense-key.json`) into Drive's hidden app folder. Each backup is tagged with the app,
a random install id and a fingerprint of the data (Drive `appProperties`).

`DriveBackupService.syncNow()` runs when the app opens, every 90 s while it is open and
(with `push`) when it goes to the background:

| Situation | What happens |
|---|---|
| A newer backup from the other app / phone, and no changes here since the last sync | Restored silently ("Synced with SpendSense ✓") |
| A newer backup elsewhere **and** changes here | Nothing is overwritten; Home shows *"SpendSense saved newer data"* with *Keep LifeOS's* / *Use SpendSense's* |
| Only changes here | Uploaded on leaving the app, so the other app picks them up |
| Own backup, identical data, older untagged backups | Nothing |

"Keep in sync with …" can be turned off in Google Drive backup. Only one app should read
SMS and notifications on a phone: LifeOS turns its own reading off while SpendSense is
installed (Settings → Permissions → *Read payments in LifeOS*), so nothing is counted twice.

## Change the Google account

Google Drive backup → account → **Change**: Android's account list opens (including *Add
account*). If the new account has no backup, this phone's data and key are uploaded at once.
If it already has one, the app asks: *Use that backup* or *Keep this phone's*. Old backups
stay in the old account. Both apps must use the same account to stay in sync.

## One-time Google Cloud setup (owner)

Drive's hidden app folder is shared only by apps whose Android OAuth clients are in the
**same Google Cloud project**, and one package + SHA-1 pair can exist in only one project.
LifeOS already has its project (Google sign-in). Put SpendSense into that project:

1. LifeOS project → APIs & Services → Library → enable **Google Drive API**.
2. Google Auth Platform → Data access → add scope `.../auth/drive.appdata`.
   (Testing mode: add your Gmail under Audience → Test users.)
3. Clients → make sure an **Android** client exists for LifeOS:
   package `com.lifeos.lifeos_mobile`, SHA-1 of the release key
   `25:F3:49:7A:9B:9F:01:E6:DA:9A:AD:2B:FC:ED:22:EA:77:CE:14:DC`
   (plus the Play App Signing SHA-1 if the Play build is used).
4. In the old SpendSense project, delete the Android client for `com.spendsense.app`,
   then in the LifeOS project create an Android client: package `com.spendsense.app`,
   SHA-1 `2F:88:A1:67:66:D2:11:75:BE:41:1C:FD:89:95:DE:D9:DA:4A:D0:28`.
   If Google says the pair is still in use, the deleted client is still reserved: wait and retry.
5. Open SpendSense → Google Drive backup → **Back up now** (backups in the old project are
   not visible any more; the phone still has all data). Then open LifeOS → Money →
   *Continue with Google* with the same account: it restores SpendSense's data.
