// Real-world Indian bank SMS formats (2024-2026 templates). Each must be read
// as a transaction with the right amount, direction and (when given) account.
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/spendsense/domain/models.dart';
import 'package:lifeos_mobile/spendsense/domain/parsing/sms_parser.dart';

class S {
  final String sender, body;
  final int amount;
  final TxnDirection dir;
  final String? acct, merchant;
  const S(this.sender, this.body, this.amount, this.dir, {this.acct, this.merchant});
}

const d = TxnDirection.debit;
const c = TxnDirection.credit;

const cases = <S>[
  S(
    'VM-HDFCBK-S',
    'Sent Rs.250.00\nFrom HDFC Bank A/C *1234\nTo SWIGGY\nOn 24/11/26\nRef 433012345678\nNot You?\nCall 18002586161/SMS BLOCK UPI to 7308080808',
    25000,
    d,
    acct: '1234',
    merchant: 'swiggy',
  ),
  S(
    'AD-HDFCBK',
    'Txn Rs.250.00\nOn HDFC Bank Card 5678\nAt swiggy@icici\nby UPI 433012345678\nOn 24-11\nNot You?\nCall 18002586161/SMS BLOCK DC 5678 to 7308080808',
    25000,
    d,
    acct: '5678',
    merchant: 'swiggy',
  ),
  S(
    'VM-HDFCBK',
    'Credit Alert!\nRs.500.00 credited to HDFC Bank A/c XX1234 on 24-11-26 from VPA rahul@okaxis (UPI 433012345678)',
    50000,
    c,
    acct: '1234',
  ),
  S(
    'JD-HDFCBK',
    'UPDATE: INR 1,200.00 debited from HDFC Bank XX1234 on 24-NOV-26. Info: UPI-ZOMATO-zomato@hdfcbank-HDFC0000001-433012345678-Payment. Avl bal:INR 5,000.00',
    120000,
    d,
    acct: '1234',
    merchant: 'zomato',
  ),
  S(
    'VM-HDFCBK',
    'Amt Sent Rs.40.00\nFrom HDFC Bank A/C *1234\nTo RAMESH KUMAR\nOn 24-11\nRef 433012345678\nNot You? Call 18002586161/SMS BLOCK UPI to 7308080808',
    4000,
    d,
    acct: '1234',
    merchant: 'ramesh',
  ),
  S(
    'VM-HDFCBK',
    'Rs.2,000 withdrawn from HDFC Bank Card x1234 at ATM MG ROAD on 2026-11-24:10:10:10. Avl Bal Rs.3000',
    200000,
    d,
    acct: '1234',
  ),
  S(
    'BZ-SBIUPI',
    'Dear UPI user A/C X1234 debited by 250.0 on date 24Nov26 trf to SWIGGY Refno 433012345678. If not u? call 1800111109. -SBI',
    25000,
    d,
    acct: '1234',
    merchant: 'swiggy',
  ),
  S(
    'BZ-SBIUPI',
    'Dear SBI User, your A/c X1234-credited by Rs.500 on 24Nov26 transfer from RAHUL KUMAR Ref No 433012345678 -SBI',
    50000,
    c,
    acct: '1234',
    merchant: 'rahul',
  ),
  S(
    'AD-SBIINB',
    'Your A/C XXXXX1234 Debited INR 1,500.00 on 24/11/26 -Transferred to Mr. RAMESH KUMAR. Avl Balance INR 10,000.00-SBI',
    150000,
    d,
    acct: '1234',
  ),
  S(
    'AD-SBIINB',
    'Dear Customer, Your A/C XXXXX1234 has a debit by transfer of Rs 500.00 on 24/11/26. Avl Bal Rs 9,500.00.-SBI',
    50000,
    d,
    acct: '1234',
  ),
  S(
    'AD-CBSSBI',
    'Your a/c no. XXXXXXXX1234 is credited by Rs.25,000.00 on 24-11-26 by a/c linked to mobile 98XXXXXX10-SALARY (IMPS Ref no 433012345678).-SBI',
    2500000,
    c,
    acct: '1234',
  ),
  S(
    'VM-ATMSBI',
    'Dear Customer, transaction number 1234 for Rs.2000.00 by SBI Debit Card X5678 done at ATM on 24Nov26 at 10:10:10. Your updated available balance is Rs.3000.00. If not done by you, forward this SMS to 7400165218',
    200000,
    d,
    acct: '5678',
  ),
  S(
    'VM-SBICRD',
    'Rs.799.00 spent on your SBI Credit Card ending 3344 at NETFLIX COM on 24/11/26. Trxn. not done by you? Report at https://sbicard.com/Dispute',
    79900,
    d,
    acct: '3344',
    merchant: 'netflix',
  ),
  S(
    'JD-ICICIB',
    'ICICI Bank Acct XX123 debited for Rs 250.00 on 24-Nov-26; SWIGGY credited. UPI:433012345678. Call 18002662 for dispute. SMS BLOCK 123 to 9215676766.',
    25000,
    d,
    acct: '123',
    merchant: 'swiggy',
  ),
  S(
    'JD-ICICIB',
    'Dear Customer, Acct XX123 is credited with Rs 500.00 on 24-Nov-26 from RAHUL KUMAR. UPI:433012345678-ICICI Bank.',
    50000,
    c,
    acct: '123',
    merchant: 'rahul',
  ),
  S(
    'JD-ICICIT',
    'INR 2,450.00 spent using ICICI Bank Card XX9012 on 24-Nov-26 on SWIGGY. Avl Limit: INR 1,12,550.00. If not you, call 1800 2662/SMS BLOCK 9012 to 9215676766.',
    245000,
    d,
    acct: '9012',
    merchant: 'swiggy',
  ),
  S(
    'JD-ICICIB',
    'ICICI Bank Account XX123 credited:Rs. 25,000.00 on 24-Nov-26. Info NEFT-ACME PVT LTD. Available Balance is Rs. 30,000.00.',
    2500000,
    c,
    acct: '123',
  ),
  S(
    'AX-AXISBK',
    'INR 250.00 debited\nA/c no. XX1234\n24-11-26, 13:22:10\nUPI/P2M/433012345678/SWIGGY\nNot you? SMS BLOCKUPI Cust ID to 919951860002\nAxis Bank',
    25000,
    d,
    acct: '1234',
    merchant: 'swiggy',
  ),
  S(
    'AX-AXISBK',
    'Spent\nCard no. XX1234\nINR 499\n24-11-26 13:22:10\nAMAZON PAY IN\nAvl Lmt INR 99,501\nSMS BLOCK 1234 to 919951860002, if not you - Axis Bank',
    49900,
    d,
    acct: '1234',
  ),
  S(
    'AX-AXISBK',
    'Spent INR 499\nAxis Bank Card no. XX1234\n24-11-26 13:22:10 IST\nAMAZON\nAvl Limit: INR 99501\nNot you? SMS BLOCK 1234 to 919951860002',
    49900,
    d,
    acct: '1234',
  ),
  S(
    'VM-KOTAKB',
    'Sent Rs.250.00 from Kotak Bank AC X1234 to swiggy@icici on 24-11-26.UPI Ref 433012345678. Not you, https://kotak.com/KBANKT/Fraud',
    25000,
    d,
    acct: '1234',
    merchant: 'swiggy',
  ),
  S(
    'VM-KOTAKB',
    'Received Rs.500.00 in your Kotak Bank AC X1234 from rahul@okaxis on 24-11-26.UPI Ref:433012345678.',
    50000,
    c,
    acct: '1234',
  ),
  S(
    'VM-PNBSMS',
    'A/c XX1234 debited INR 250.00 Dt 24-11-26 13:22:10 thru UPI:433012345678.Bal INR 5000.00 Not u?Fwd this SMS to 9264092640 to block UPI.Download PNB ONE-PNB',
    25000,
    d,
    acct: '1234',
  ),
  S(
    'VM-BOBTXN',
    'Rs.250.00 transferred from A/c ...1234 to:UPI/433012345678. Total Bal:Rs.5000.00CR. Avlbl Amt:Rs.5000.00(24-11-2026 13:22:10) - Bank of Baroda',
    25000,
    d,
    acct: '1234',
  ),
  S(
    'VM-BOBTXN',
    'Dear BOB UPI User: Your account is debited with INR 250.00 on 2026-11-24 13:22:10 PM by UPI Ref No 433012345678; AvlBal: Rs5000.00 - Bank of Baroda',
    25000,
    d,
  ),
  S(
    'VM-CANBNK',
    'An amount of INR 250.00 has been DEBITED to your account XXX1234 on 24/11/2026 towards UPI/433012345678/SWIGGY. Total Avail.bal INR 5,000.00. - Canara Bank',
    25000,
    d,
    acct: '1234',
  ),
  S(
    'VM-CANBNK',
    'An amount of INR 500.00 has been CREDITED to your account XXX1234 on 24/11/2026 towards UPI/433012345678/RAHUL. Total Avail.bal INR 5,500.00. - Canara Bank',
    50000,
    c,
    acct: '1234',
  ),
  S(
    'VM-UNIONB',
    'A/c *1234 Debited for Rs:250.00 on 24-11-2026 13:22:10 by Mob Bk ref no 433012345678 Avl Bal Rs:5000.00.Never Share OTP/PIN/CVV-Union Bank of India',
    25000,
    d,
    acct: '1234',
  ),
  S(
    'VM-UNIONB',
    'Your A/c *1234 Credited for Rs:500.00 on 24-11-2026 by UPI ref no 433012345678. Avl Bal Rs:5500.00 -Union Bank of India',
    50000,
    c,
    acct: '1234',
  ),
  S(
    'VM-INDBNK',
    'A/c *1234 debited Rs. 250.00 on 24-11-26 to SWIGGY. UPI:433012345678. Not you? SMS BLOCK to 9444394443 -Indian Bank',
    25000,
    d,
    acct: '1234',
    merchant: 'swiggy',
  ),
  S(
    'VM-IDFCFB',
    'Your A/C XXXXXX1234 is debited by INR 250.00 on 24/11/26 13:22. New Bal :INR 5000.00. If not done by you, call 18004194332-IDFC FIRST Bank',
    25000,
    d,
    acct: '1234',
  ),
  S(
    'VM-FEDBNK',
    'Rs 250.00 debited via UPI on 24-11-2026 13:22:10 to VPA swiggy@icici.Ref No 433012345678.Small txns? Use UPI Lite!-Federal Bank',
    25000,
    d,
    merchant: 'swiggy',
  ),
  S(
    'VM-YESBNK',
    'INR 250.00 has been debited from your YES BANK A/c XX1234 on 24-11-2026 towards UPI/433012345678/SWIGGY. Avl Bal INR 5,000.00',
    25000,
    d,
    acct: '1234',
  ),
  S(
    'VM-INDUSB',
    'Your IndusInd Bank A/C 1234XXXX5678 debited by INR 250.00 towards UPI/433012345678/SWIGGY on 24-11-26. Avl Bal INR 5000.00',
    25000,
    d,
    acct: '5678',
  ),
  S(
    'VM-CENTBK',
    'Your A/c XX1234 is debited for Rs.250.00 on 24-11-2026 thru UPI/433012345678. Bal Rs.5000.00 -Central Bank of India',
    25000,
    d,
    acct: '1234',
  ),
  S(
    'VM-PAYTMB',
    'Paid Rs.250 to Swiggy from Paytm Payments Bank a/c 1234. UPI Ref: 433012345678',
    25000,
    d,
    acct: '1234',
    merchant: 'swiggy',
  ),
  S(
    'VM-AIRBNK',
    'Rs.250.00 debited from your Airtel Payments Bank a/c 1234 for UPI txn 433012345678 to swiggy@icici. Bal Rs.5000',
    25000,
    d,
    acct: '1234',
  ),
  S(
    'VM-HDFCBK',
    'Rs.500 debited from a/c **1234 on 24-11-26 to add money to UPI Lite. UPI Ref 433012345678.',
    50000,
    d,
    acct: '1234',
  ),
  S('VM-ICICIB', 'Rs 250 paid via UPI Lite to SWIGGY on 24-Nov-26. UPI Lite balance Rs 250. -ICICI Bank', 25000, d),
  S('VM-HDFCBK', 'Rs.1,000.00 refunded to your HDFC Bank Card 1234 by AMAZON on 24-11-26.', 100000, c, acct: '1234'),
  S(
    'VM-ICICIB',
    'Your ICICI Bank Credit Card XX9012 has been used for a transaction of INR 1,050.00 on Nov 24, 2026 at UBER INDIA. Avl Limit INR 50,000',
    105000,
    d,
    acct: '9012',
  ),
  S(
    'VM-HDFCBK',
    'You have done a UPI txn. Rs 250.00 debited from A/c XX1234 to VPA swiggy@icici on 24-11-26. Ref 433012345678',
    25000,
    d,
    acct: '1234',
  ),
  S(
    'VM-SBIINB',
    'आपके खाते XX1234 से रु.250.00 डेबिट किए गए हैं दिनांक 24-11-26 UPI संदर्भ 433012345678 -SBI',
    25000,
    d,
    acct: '1234',
  ),
  S(
    'VM-JKBANK',
    'Your A/C XXXXXXXX1234 has been debited with Rs 250.00 on 24/11/2026 for UPI-433012345678-SWIGGY. Avail Bal Rs 5000.00',
    25000,
    d,
    acct: '1234',
  ),
  S(
    'VM-AUBANK',
    'Rs.250 is debited from your AU Bank A/c XX1234 on 24-11-2026 for UPI-SWIGGY. Avl Bal Rs.5000',
    25000,
    d,
    acct: '1234',
  ),
  S(
    'VM-HDFCBK',
    'Rs. 250.00 paid thru A/C XX1234 on 24-11-26 13:22:10 to Swiggy, UPI Ref 433012345678. If not done, SMS BLOCKUPI to 7308080808.',
    25000,
    d,
    acct: '1234',
    merchant: 'swiggy',
  ),
  S(
    'VM-ICICIB',
    'Rs 250.00 debited from ICICI Bank Savings Account XXX123 on 24-Nov-26 towards UPI. Avl Bal Rs 5,000.00.',
    25000,
    d,
    acct: '123',
  ),
  S(
    'VM-HDFCBK',
    'Money Received - INR 500.00 in HDFC Bank A/c xx1234 on 24-11-26 by A/c linked to VPA rahul@okaxis (UPI Ref No 433012345678).',
    50000,
    c,
    acct: '1234',
  ),
];

void main() {
  final engine = SmsParserEngine();
  final now = DateTime(2026, 11, 24, 14);
  for (final (i, s) in cases.indexed) {
    test('real sms #$i ${s.sender}', () {
      final out = engine.parse(sender: s.sender, body: s.body, receivedAt: now);
      expect(
        out.transaction,
        isNotNull,
        reason: 'not read: ${out.classification.kind} ${out.classification.reason}\n${s.body}',
      );
      final t = out.transaction!;
      expect(t.amountPaise, s.amount, reason: s.body);
      expect(t.direction, s.dir, reason: s.body);
      if (s.acct != null) expect(t.accountSuffix, s.acct, reason: s.body);
      expect((t.merchant ?? '').toLowerCase(), isNot(contains('rs ')), reason: 'amount used as name: ${t.merchant}');
      if (s.merchant != null) {
        expect((t.merchant ?? '').toLowerCase(), contains(s.merchant), reason: s.body);
      }
    });
  }
}
