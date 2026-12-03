import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:lifeos_mobile/spendsense/data/repos/accounts_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/khata_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/settings_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/transactions_repo.dart';
import 'package:lifeos_mobile/spendsense/domain/khata/khata.dart';
import 'package:lifeos_mobile/spendsense/domain/models.dart';
import 'package:lifeos_mobile/spendsense/domain/ocr/screenshot_parser.dart';
import 'package:lifeos_mobile/spendsense/services/native_bridge.dart';

import 'package:lifeos_mobile/spendsense/services/drive_backup.dart';
import 'package:lifeos_mobile/spendsense/widgets/buddy.dart';

import 'helpers.dart';

void main() {
  testWidgets('Dashboard shows totals, accounts, khata and recent transactions', (tester) async {
    final env = newEnv(status: const PermissionStatus(sms: true, notificationListener: true));
    await io(tester, () async {
      final a = AccountsRepo(env.db);
      final t = TransactionsRepo(env.db);
      final hdfc = await a.create(
        bankName: 'HDFC Bank',
        nickname: 'HDFC',
        suffix: '1234',
        type: AccountType.savings,
        openingBalancePaise: 3000000,
      );
      final sbi = await a.create(
        bankName: 'SBI',
        nickname: 'SBI',
        suffix: '5678',
        type: AccountType.savings,
        openingBalancePaise: 2000000,
      );
      final now = DateTime.now();
      await t.addManual(
        amountPaise: 45000,
        direction: TxnDirection.debit,
        occurredAt: now,
        accountId: hdfc,
        merchantName: 'Sharma Store',
      );
      await t.addManual(
        amountPaise: 200000,
        direction: TxnDirection.credit,
        occurredAt: now,
        accountId: sbi,
        merchantName: 'Rahul',
      );
      final d = await t.addManual(amountPaise: 500000, direction: TxnDirection.debit, occurredAt: now, accountId: hdfc);
      final c = await t.addManual(amountPaise: 500000, direction: TxnDirection.credit, occurredAt: now, accountId: sbi);
      await t.linkTransfer(d, c);
      final k = KhataRepo(env.db);
      final r = await k.addContact('Rahul');
      await k.addEntry(contactId: r, direction: KhataDirection.gave, amountPaise: 300000, occurredAt: now);
    });
    await pumpApp(tester, env);
    expect(find.text('SpendSense'), findsOneWidget);
    expect(amountText(tester, const Key('total_balance')), '₹51,550');
    expect(amountText(tester, const Key('month_income')), '₹2,000');
    expect(amountText(tester, const Key('month_expense')), '₹450');
    expect(amountText(tester, const Key('receivable')), '₹3,000');
    expect(find.text('Turn on automatic tracking'), findsNothing);
    await tester.scrollUntilVisible(find.text('Recent transactions'), 300, scrollable: find.byType(Scrollable).first);
    await settle(tester);
    expect(find.text('Sharma Store'), findsWidgets);
    await disposeEnv(tester, env);
  });

  testWidgets('Dashboard empty state prompts for permissions', (tester) async {
    final env = newEnv();
    await pumpApp(tester, env);
    expect(find.text('Turn on automatic tracking'), findsOneWidget);
    expect(amountText(tester, const Key('total_balance')), '₹0');
    await disposeEnv(tester, env);
  });

  testWidgets('Account creation form saves an account', (tester) async {
    final env = newEnv();
    await pumpApp(tester, env, location: '/accounts');
    expect(find.text('No accounts yet'), findsOneWidget);
    await tester.tap(find.byKey(const Key('add_account_fab')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('bank_field')), 'HDFC Bank');
    await tester.enterText(find.byKey(const Key('nickname_field')), 'Salary');
    await tester.enterText(find.byKey(const Key('suffix_field')), '1234');
    await tester.enterText(find.byKey(const Key('opening_field')), '30000');
    await tester.ensureVisible(find.byKey(const Key('save_account')));
    await tester.tap(find.byKey(const Key('save_account')));
    await settle(tester, rounds: 10);
    final accounts = await io(tester, () => AccountsRepo(env.db).all());
    expect(accounts.single.nickname, 'Salary');
    expect(accounts.single.suffix, '1234');
    expect(accounts.single.openingBalancePaise, 3000000);
    expect(find.text('Salary'), findsWidgets);
    await disposeEnv(tester, env);
  });

  testWidgets('Account form validates suffix', (tester) async {
    final env = newEnv();
    await pumpApp(tester, env, location: '/accounts/new');
    await tester.enterText(find.byKey(const Key('bank_field')), 'SBI');
    await tester.enterText(find.byKey(const Key('suffix_field')), '12a');
    await tester.ensureVisible(find.byKey(const Key('save_account')));
    await tester.tap(find.byKey(const Key('save_account')));
    await settle(tester);
    expect(find.text('Enter 3–4 digits'), findsOneWidget);
    expect(await io(tester, () => AccountsRepo(env.db).all()), isEmpty);
    await disposeEnv(tester, env);
  });

  testWidgets('Transaction entry saves with category and updates balance', (tester) async {
    final env = newEnv();
    final acct = await io(
      tester,
      () => AccountsRepo(
        env.db,
      ).create(bankName: 'HDFC Bank', nickname: 'HDFC', type: AccountType.savings, openingBalancePaise: 100000),
    );
    await pumpApp(tester, env, location: '/txn/new?account=$acct');
    await tester.enterText(find.byKey(const Key('amount_field')), '250.50');
    await tester.enterText(find.byKey(const Key('merchant_field')), 'Dosa Corner');
    await tester.tap(find.byKey(const Key('category_tile')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('cat_Food & Dining')));
    await settle(tester);
    await tester.ensureVisible(find.byKey(const Key('save_txn')));
    await tester.tap(find.byKey(const Key('save_txn')));
    await settle(tester, rounds: 10);
    final rows = await io(tester, () => env.db.select(env.db.transactions).get());
    expect(rows.single.amountPaise, 25050);
    expect(rows.single.accountId, acct);
    expect(rows.single.categoryId, isNotNull);
    final bal = await io(tester, () => AccountsRepo(env.db).balances());
    expect(bal.single.balancePaise, 100000 - 25050);
    await disposeEnv(tester, env);
  });

  testWidgets('Transaction entry rejects invalid amount', (tester) async {
    final env = newEnv();
    await pumpApp(tester, env, location: '/txn/new');
    await tester.enterText(find.byKey(const Key('amount_field')), '12.345');
    await tester.ensureVisible(find.byKey(const Key('save_txn')));
    await tester.tap(find.byKey(const Key('save_txn')));
    await settle(tester);
    expect(find.textContaining('valid amount'), findsOneWidget);
    expect(await io(tester, () => env.db.select(env.db.transactions).get()), isEmpty);
    await disposeEnv(tester, env);
  });

  testWidgets('Transaction history lists, searches and filters', (tester) async {
    final env = newEnv();
    await io(tester, () async {
      final t = TransactionsRepo(env.db);
      final now = DateTime.now();
      await t.addManual(
        amountPaise: 45000,
        direction: TxnDirection.debit,
        occurredAt: now,
        merchantName: 'Sharma Store',
      );
      await t.addManual(amountPaise: 30000, direction: TxnDirection.debit, occurredAt: now, merchantName: 'Zomato');
      await t.addManual(amountPaise: 200000, direction: TxnDirection.credit, occurredAt: now, merchantName: 'Employer');
    });
    await pumpApp(tester, env, location: '/transactions');
    expect(find.text('Sharma Store'), findsOneWidget);
    expect(find.text('Zomato'), findsOneWidget);
    expect(find.text('Employer'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('txn_search')), 'zom');
    await settle(tester);
    expect(find.text('Zomato'), findsOneWidget);
    expect(find.text('Sharma Store'), findsNothing);
    await tester.enterText(find.byKey(const Key('txn_search')), '');
    await settle(tester);
    await tester.drag(find.text('Any date'), const Offset(-300, 0));
    await settle(tester);
    await tester.tap(find.text('Debit/Credit'));
    await settle(tester);
    await tester.tap(find.text('Credits').last);
    await settle(tester);
    expect(find.text('Employer'), findsOneWidget);
    expect(find.text('Zomato'), findsNothing);
    await disposeEnv(tester, env);
  });

  testWidgets('Transaction detail: categorising is remembered for the merchant', (tester) async {
    final env = newEnv();
    final id = await io(
      tester,
      () => TransactionsRepo(env.db).addManual(
        amountPaise: 45000,
        direction: TxnDirection.debit,
        occurredAt: DateTime.now(),
        merchantName: 'Sharma Store',
        learnCategory: false,
      ),
    );
    await pumpApp(tester, env, location: '/txn/$id');
    expect(find.text('Uncategorised'), findsOneWidget);
    await tester.tap(find.byKey(const Key('detail_category')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('cat_Groceries')));
    await settle(tester, rounds: 10);
    expect(find.text('Groceries'), findsOneWidget);
    final merchant = await io(tester, () => env.db.select(env.db.merchants).getSingle());
    expect(merchant.categoryId, isNotNull);
    await disposeEnv(tester, env);
  });

  testWidgets('Khata contact creation opens the person ledger', (tester) async {
    final env = newEnv();
    await pumpApp(tester, env, location: '/khata');
    expect(find.text('Your digital Khata'), findsOneWidget);
    await tester.tap(find.byKey(const Key('add_contact_fab')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('contact_name')), 'Rahul');
    await tester.tap(find.byKey(const Key('save_contact')));
    await settle(tester, rounds: 10);
    expect(find.text('Rahul'), findsWidgets);
    expect(find.text('You gave'), findsOneWidget);
    // Record "you gave 5000" through the UI.
    await tester.tap(find.byKey(const Key('you_gave')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('entry_amount')), '5000');
    await tester.tap(find.byKey(const Key('save_entry')));
    await settle(tester, rounds: 10);
    expect(amountText(tester, const Key('actual_balance')), '₹5,000');
    await disposeEnv(tester, env);
  });

  testWidgets('Khata adjustment keeps actual and shows adjusted; settlement records', (tester) async {
    final env = newEnv();
    final c = await io(tester, () async {
      final k = KhataRepo(env.db);
      final c = await k.addContact('Rahul');
      await k.addEntry(
        contactId: c,
        direction: KhataDirection.gave,
        amountPaise: 500000,
        occurredAt: DateTime(2026, 11, 1),
      );
      await k.addEntry(
        contactId: c,
        direction: KhataDirection.got,
        amountPaise: 200000,
        occurredAt: DateTime(2026, 11, 5),
      );
      return c;
    });
    await pumpApp(tester, env, location: '/khata/$c');
    expect(amountText(tester, const Key('actual_balance')), '₹3,000');
    expect(amountText(tester, const Key('adjusted_balance')), '₹3,000');
    await tester.tap(find.byKey(const Key('adjust_btn')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('adj_waived')));
    await tester.enterText(find.byKey(const Key('adj_amount')), '500');
    await tester.tap(find.byKey(const Key('save_adjustment')));
    await settle(tester, rounds: 10);
    expect(amountText(tester, const Key('actual_balance')), '₹3,000');
    expect(amountText(tester, const Key('adjusted_balance')), '₹2,500');
    // Partial settlement of ₹1,000.
    await tester.tap(find.byKey(const Key('settle_btn')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('settle_amount')), '1000');
    await tester.tap(find.byKey(const Key('save_settlement')));
    await settle(tester, rounds: 10);
    expect(amountText(tester, const Key('adjusted_balance')), '₹1,500');
    expect(amountText(tester, const Key('actual_balance')), '₹2,000');
    expect((await io(tester, () => env.db.select(env.db.settlements).get())).single.amountPaise, 100000);
    await disposeEnv(tester, env);
  });

  testWidgets('Screenshot import: extracts, flags duplicate, imports only new', (tester) async {
    final env = newEnv();
    final now = DateTime.now();
    final day =
        '${now.day} ${['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][now.month - 1]}';
    await io(
      tester,
      () => TransactionsRepo(env.db).addManual(
        amountPaise: 2000,
        direction: TxnDirection.debit,
        occurredAt: DateTime(now.year, now.month, now.day, 9, 2),
        merchantName: 'Chai Point',
      ),
    );
    OcrLine l(String s, double left, double top) =>
        OcrLine(s, left: left, top: top, right: left + 200, bottom: top + 30);
    await pumpApp(
      tester,
      env,
      location: '/import/screenshot',
      ocr: [
        l('Sharma Grocery', 80, 200),
        l('₹45', 820, 200),
        l('$day, 8:15 am', 80, 240),
        l('Chai Point', 80, 340),
        l('₹20', 820, 340),
        l('$day, 9:02 am', 80, 380),
      ],
    );
    await tester.tap(find.byKey(const Key('pick_screenshot')));
    await settle(tester, rounds: 12);
    expect(find.byKey(const Key('candidate_0')), findsOneWidget);
    expect(find.byKey(const Key('candidate_1')), findsOneWidget);
    expect(find.byKey(const Key('dup_warning_1')), findsOneWidget);
    expect(find.text('Import 1'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm_import')));
    await settle(tester, rounds: 12);
    final rows = await io(tester, () => env.db.select(env.db.transactions).get());
    expect(rows, hasLength(2));
    expect(rows.where((r) => r.source == 'screenshot').single.amountPaise, 4500);
    expect((await io(tester, () => env.db.select(env.db.importJobs).get())).single.status, 'done');
    await disposeEnv(tester, env);
  });

  testWidgets('Permissions screen shows live status', (tester) async {
    final env = newEnv(
      status: const PermissionStatus(sms: true, overlay: false, notificationListener: false, postNotifications: true),
    );
    await pumpApp(tester, env, location: '/settings/permissions');
    Finder chip(String key, String text) => find.descendant(of: find.byKey(Key(key)), matching: find.text(text));
    expect(chip('perm_sms', 'On'), findsOneWidget);
    expect(find.byKey(const Key('buddy_message')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('perm_notif')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(chip('perm_notif', 'Off'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('perm_overlay')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(chip('perm_overlay', 'Off'), findsOneWidget);
    expect(find.text('Open settings'), findsWidgets);
    await disposeEnv(tester, env);
  });

  testWidgets('Settings: hide amounts masks values and syncs banner config', (tester) async {
    final env = newEnv();
    await io(
      tester,
      () => AccountsRepo(
        env.db,
      ).create(bankName: 'HDFC', nickname: 'HDFC', type: AccountType.savings, openingBalancePaise: 123400),
    );
    await pumpApp(tester, env, location: '/settings');
    await tester.scrollUntilVisible(
      find.byKey(const Key('hide_amounts_switch')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const Key('hide_amounts_switch')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('hide_amounts_switch')));
    await settle(tester, rounds: 10);
    expect(await io(tester, () => SettingsRepo(env.db).getBool(SettingKeys.hideAmounts)), isTrue);
    expect(env.bridge.lastBannerConfig?['hideAmounts'], isTrue);
    await disposeEnv(tester, env);
  });

  testWidgets('Quick add saves a transaction', (tester) async {
    final env = newEnv();
    await io(tester, () => AccountsRepo(env.db).create(bankName: 'HDFC', nickname: 'HDFC', type: AccountType.savings));
    await pumpApp(tester, env, location: '/quick-add');
    await tester.enterText(find.byKey(const Key('quick_amount')), '150');
    await tester.enterText(find.byKey(const Key('quick_merchant')), 'Tea Stall');
    await tester.tap(find.text('Food & Dining'));
    await tester.scrollUntilVisible(
      find.byKey(const Key('quick_save')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const Key('quick_save')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('quick_save')));
    await settle(tester, rounds: 10);
    final row = (await io(tester, () => env.db.select(env.db.transactions).get())).single;
    expect(row.amountPaise, 15000);
    expect(row.accountId, isNotNull);
    await disposeEnv(tester, env);
  });

  testWidgets('Analytics renders with data and excludes transfers', (tester) async {
    final env = newEnv();
    await io(tester, () async {
      final a = AccountsRepo(env.db);
      final t = TransactionsRepo(env.db);
      final x = await a.create(bankName: 'A', nickname: 'A', type: AccountType.savings);
      final y = await a.create(bankName: 'B', nickname: 'B', type: AccountType.savings);
      final d = await t.addManual(
        amountPaise: 100000,
        direction: TxnDirection.debit,
        occurredAt: DateTime.now(),
        accountId: x,
      );
      final c = await t.addManual(
        amountPaise: 100000,
        direction: TxnDirection.credit,
        occurredAt: DateTime.now(),
        accountId: y,
      );
      await t.linkTransfer(d, c);
      await t.addManual(
        amountPaise: 5000,
        direction: TxnDirection.debit,
        occurredAt: DateTime.now(),
        accountId: x,
        merchantName: 'Cafe',
      );
    });
    await pumpApp(tester, env, location: '/analytics');
    expect(find.textContaining('Cash flow'), findsOneWidget);
    expect(find.textContaining('Self-transfers ₹1,000 excluded'), findsOneWidget);
    await disposeEnv(tester, env);
  });

  testWidgets('Home shows Chillar the wallet buddy with a tip', (tester) async {
    final env = newEnv();
    await pumpApp(tester, env);
    expect(find.byType(WalletBuddy), findsWidgets);
    expect(find.textContaining('automatic tracking'), findsWidgets);
    await disposeEnv(tester, env);
  });

  testWidgets('Google Drive backup: connect, back up with no password, optional extra password', (tester) async {
    final env = newEnv();
    await pumpApp(tester, env, location: '/settings/drive');
    await tester.tap(find.byKey(const Key('drive_connect')));
    await settle(tester, rounds: 10);
    expect(find.text('me@example.com'), findsOneWidget);
    expect(env.driveAuth.prompts, 1);
    expect(find.text('Extra password: off (optional)'), findsOneWidget);

    // No password needed. (Let the "Connected" snackbar go first.)
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(seconds: 5));
    }
    await settle(tester, rounds: 4);
    await tester.ensureVisible(find.byKey(const Key('drive_backup_now')));
    await tester.tap(find.byKey(const Key('drive_backup_now')));
    await settle(tester, rounds: 16);
    final names = env.drive.files.values.map((f) => f.name).toList();
    expect(names.where((n) => n.endsWith('.ssbackup')), hasLength(1));
    expect(names, contains(DriveBackupService.autoKeyFile));
    expect(env.drive.files.values.every((f) => f.parents.contains('appDataFolder')), isTrue);
    expect(find.textContaining('Last backup'), findsOneWidget);

    // Optional extra lock.
    await tester.tap(find.byKey(const Key('drive_password')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'secret123');
    await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
    await tester.tap(find.text('OK'));
    await settle(tester, rounds: 10);
    expect(find.text('Extra password: on'), findsOneWidget);
    expect(await env.secrets.read(DriveBackupService.passwordKey), 'secret123');
    await disposeEnv(tester, env);
  });

  group('Share → SpendSense', () {
    // What on-device OCR returns for a GPay-style receipt (₹ read as 7).
    const receipt = [
      OcrLine('To Ramesh Kumar'),
      OcrLine('71,250', rupeeGlyph: true),
      OcrLine('Completed'),
      OcrLine('17 Nov 2026, 1:42 pm'),
      OcrLine('UPI transaction ID'),
      OcrLine('431987654321'),
    ];

    testWidgets('sharing a screenshot while the app is open reads it and saves it', (tester) async {
      final env = newEnv();
      await pumpApp(tester, env, ocr: receipt);
      env.bridge.share(['/cache/shared/shot-1.png']);
      await settle(tester, rounds: 14);
      expect(find.text('Shared payment'), findsOneWidget);
      expect(find.byKey(const Key('candidate_0')), findsOneWidget);
      expect(find.text('Ramesh Kumar'), findsOneWidget);
      expect(find.text('-₹1,250'), findsOneWidget);
      expect(find.text('Save 1'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm_import')));
      await settle(tester, rounds: 14);
      final rows = await io(tester, () => env.db.select(env.db.transactions).get());
      expect(rows.single.amountPaise, 125000);
      expect(rows.single.source, 'screenshot');
      expect(rows.single.reference, '431987654321');
      expect(find.text('Shared payment'), findsNothing, reason: 'returns to where the user was');
      await disposeEnv(tester, env);
    });

    testWidgets('sharing when the app was closed opens the reader on launch', (tester) async {
      final env = newEnv();
      env.bridge.sharedQueue.add('/cache/shared/shot-2.png');
      await pumpApp(tester, env, ocr: receipt);
      await settle(tester, rounds: 14);
      expect(find.text('Shared payment'), findsOneWidget);
      expect(find.byKey(const Key('candidate_0')), findsOneWidget);
      expect(env.bridge.sharedQueue, isEmpty);
      await disposeEnv(tester, env);
    });

    testWidgets('non-payment image shows a helpful message', (tester) async {
      final env = newEnv();
      await pumpApp(tester, env, ocr: const [OcrLine('Holiday photos'), OcrLine('Goa 2026')]);
      env.bridge.share(['/cache/shared/cat.png']);
      await settle(tester, rounds: 14);
      expect(find.textContaining('No payment found'), findsOneWidget);
      await disposeEnv(tester, env);
    });
  });

  testWidgets('Notification reader stopped: home warns, permissions offers Fix it', (tester) async {
    final env = newEnv(
      status: const PermissionStatus(sms: true, notificationListener: true, listenerRunning: false, overlay: true),
    );
    await pumpApp(tester, env);
    expect(find.byKey(const Key('listener_stopped_banner')), findsOneWidget);
    await tester.tap(find.byKey(const Key('listener_stopped_banner')));
    await settle(tester, rounds: 8);
    await tester.ensureVisible(find.byKey(const Key('listener_fix')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('listener_fix')));
    await tester.pump(const Duration(seconds: 3));
    await settle(tester, rounds: 6);
    expect(env.bridge.rebindCalls, 1);
    await disposeEnv(tester, env);
  });

  testWidgets('Notification access off: explains Android "restricted setting"', (tester) async {
    final env = newEnv(status: const PermissionStatus(sms: true));
    await pumpApp(tester, env, location: '/settings/permissions');
    await tester.scrollUntilVisible(
      find.byKey(const Key('listener_restricted_help')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Allow restricted settings'), findsOneWidget);
    await disposeEnv(tester, env);
  });

  testWidgets('Notification reader running shows health line', (tester) async {
    final env = newEnv(status: PermissionStatus(sms: true, notificationListener: true, lastCapturedAt: DateTime.now()));
    await pumpApp(tester, env, location: '/settings/permissions');
    await tester.scrollUntilVisible(
      find.byKey(const Key('listener_running')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Reader running'), findsOneWidget);
    await disposeEnv(tester, env);
  });

  testWidgets('Google Drive not registered: shows setup steps with package and SHA-1', (tester) async {
    final env = newEnv();
    env.driveAuth.error = GoogleDriveAuth.driveAuthError(
      GoogleSignInExceptionCode.clientConfigurationError,
      'DEVELOPER_ERROR',
      interactive: true,
    );
    await pumpApp(tester, env, location: '/settings/drive');
    await tester.tap(find.byKey(const Key('drive_connect')));
    await settle(tester, rounds: 10);
    expect(find.byKey(const Key('drive_setup_needed')), findsOneWidget);
    expect(find.text('com.spendsense.app'), findsOneWidget);
    expect(find.text('2F:88:A1:67:66:D2:11:75:BE:41:1C:FD:89:95:DE:D9:DA:4A:D0:28'), findsOneWidget);
    await disposeEnv(tester, env);
  });
}
