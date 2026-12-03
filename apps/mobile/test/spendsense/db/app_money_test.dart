// UPI Lite / gift card ("money inside an app") end to end.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/spendsense/data/db/database.dart';
import 'package:lifeos_mobile/spendsense/data/repos/accounts_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/mappers.dart';
import 'package:lifeos_mobile/spendsense/data/repos/transactions_repo.dart';
import 'package:lifeos_mobile/spendsense/domain/accounts/app_money.dart';
import 'package:lifeos_mobile/spendsense/domain/ledger/ledger.dart';
import 'package:lifeos_mobile/spendsense/domain/models.dart';
import 'package:lifeos_mobile/spendsense/services/ingestion_service.dart';

void main() {
  group('AppMoney detection', () {
    test('UPI Lite payment, top-up and bank footer', () {
      expect(
        AppMoney.detectPayment('Paid ₹40 to Chai Point using UPI Lite', appLabel: 'PhonePe')?.kind,
        AppMoneyKind.upiLite,
      );
      expect(AppMoney.detectPayment('Rs 250 paid via UPI Lite to SWIGGY')?.kind, AppMoneyKind.upiLite);
      // Ad footer in a normal bank SMS must not move the payment.
      expect(
        AppMoney.detectPayment('Rs 250.00 debited via UPI to VPA x@icici. Small txns? Use UPI Lite!-Federal Bank'),
        isNull,
      );
      expect(AppMoney.isUpiLiteTopUp('Rs.500 debited from a/c **1234 on 24-11-26 to add money to UPI Lite.'), isTrue);
      expect(AppMoney.detectPayment('Rs.500 debited from a/c **1234 to add money to UPI Lite.'), isNull);
      expect(AppMoney.detectPayment('₹299 paid using Amazon Pay balance')?.kind, AppMoneyKind.giftCard);
      expect(AppMoney.detectPayment('₹299 paid using Amazon Pay balance')?.app, 'Amazon Pay');
      expect(AppMoney.detectPayment('Paid ₹120 with gift card', appLabel: 'Flipkart')?.app, 'Flipkart');
      // Screenshots: any "UPI Lite" on the receipt counts.
      expect(AppMoney.detectPayment('Paid to Ramesh\n₹30\nUPI Lite\nPhonePe', loose: true)?.app, 'PhonePe');
    });
  });

  group('ingestion', () {
    late AppDatabase db;
    late IngestionService svc;
    late AccountsRepo accounts;
    late int hdfc;
    final t0 = DateTime(2026, 11, 24, 10);

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      svc = IngestionService(db);
      accounts = AccountsRepo(db);
      hdfc = await accounts.create(
        bankName: 'HDFC Bank',
        nickname: 'HDFC',
        suffix: '1234',
        type: AccountType.savings,
        openingBalancePaise: 1000000,
      );
    });
    tearDown(() => db.close());

    Future<int> bal(int id) async => (await accounts.balances()).firstWhere((b) => b.account.id == id).balancePaise;

    test('UPI Lite notification lands in "UPI Lite · PhonePe", top-up is a transfer', () async {
      final top = await svc.ingestSms(
        sender: 'VM-HDFCBK',
        receivedAt: t0,
        body: 'Rs.500 debited from a/c **1234 on 24-11-26 to add money to UPI Lite. UPI Ref 433012345678.',
      );
      final pay = await svc.ingestNotification(
        packageName: 'com.phonepe.app',
        title: 'Payment successful',
        text: 'Paid ₹40 to Chai Point using UPI Lite',
        postedAt: t0.add(const Duration(hours: 1)),
      );
      expect(pay.status, IngestStatus.imported);
      final lite = (await accounts.appMoneyAccounts(kind: AppMoneyKind.upiLite));
      expect(lite, hasLength(1));
      expect(lite.single.nickname, 'UPI Lite · PhonePe');
      final payRow = await TransactionsRepo(db).byId(pay.transactionId!);
      expect(payRow!.accountId, lite.single.id);

      final topRow = await TransactionsRepo(db).byId(top.transactionId!);
      expect(topRow!.isTransfer, isTrue);
      expect(topRow.transferGroupId, isNotNull);
      // Bank down 500, Lite up 500 then down 40; only the ₹40 chai is spending.
      expect(await bal(hdfc), 1000000 - 50000);
      expect(await bal(lite.single.id), 50000 - 4000);
      final totals = PeriodCalculator.totals((await db.select(db.transactions).get()).map(toLedger));
      expect(totals.expensePaise, 4000);
    });

    test('Amazon Pay balance payment goes to a gift card account', () async {
      final r = await svc.ingestNotification(
        packageName: 'in.amazon.mShop.android.shopping',
        title: 'Payment successful',
        text: '₹299 paid using Amazon Pay balance to Swiggy',
        postedAt: t0,
      );
      expect(r.status, IngestStatus.imported);
      final row = await TransactionsRepo(db).byId(r.transactionId!);
      final acct = await accounts.byId(row!.accountId!);
      expect(acct!.accountType, AccountType.giftCard.name);
      expect(acct.nickname, 'Gift card · Amazon Pay');
    });

    test('setAccount moves a payment and clears the "which account" review', () async {
      final r = await svc.ingestNotification(
        packageName: 'com.google.android.apps.nbu.paisa.user',
        title: 'Google Pay',
        text: 'You paid ₹60 to Raju Tea Stall',
        postedAt: t0,
      );
      final repo = TransactionsRepo(db);
      expect((await repo.byId(r.transactionId!))!.reviewReason, contains('no_account'));
      final lite = await accounts.findOrCreateAppMoney(AppMoneyKind.upiLite, 'Google Pay');
      await repo.setAccount(r.transactionId!, lite.id);
      final row = (await repo.byId(r.transactionId!))!;
      expect(row.accountId, lite.id);
      expect(row.reviewReason ?? '', isNot(contains('no_account')));
      // Same app again reuses the account.
      expect((await accounts.findOrCreateAppMoney(AppMoneyKind.upiLite, 'google pay')).id, lite.id);
    });
  });
}
