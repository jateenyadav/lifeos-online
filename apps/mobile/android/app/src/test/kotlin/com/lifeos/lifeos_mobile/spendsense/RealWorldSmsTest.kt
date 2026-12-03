package com.lifeos.lifeos_mobile.spendsense

import com.lifeos.lifeos_mobile.MainActivity
import com.lifeos.lifeos_mobile.R

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Same real-world SMS corpus as test/unit/sms_real_world_test.dart: the native gate must keep every one. */
class RealWorldSmsTest {
    private val cases = listOf(
        Triple("Sent Rs.250.00\nFrom HDFC Bank A/C *1234\nTo SWIGGY\nOn 24/11/26\nRef 433012345678\nNot You?\nCall 18002586161/SMS BLOCK UPI to 7308080808", 25000L, true),
        Triple("Txn Rs.250.00\nOn HDFC Bank Card 5678\nAt swiggy@icici\nby UPI 433012345678\nOn 24-11\nNot You?\nCall 18002586161/SMS BLOCK DC 5678 to 7308080808", 25000L, true),
        Triple("Credit Alert!\nRs.500.00 credited to HDFC Bank A/c XX1234 on 24-11-26 from VPA rahul@okaxis (UPI 433012345678)", 50000L, false),
        Triple("UPDATE: INR 1,200.00 debited from HDFC Bank XX1234 on 24-NOV-26. Info: UPI-ZOMATO-zomato@hdfcbank-HDFC0000001-433012345678-Payment. Avl bal:INR 5,000.00", 120000L, true),
        Triple("Amt Sent Rs.40.00\nFrom HDFC Bank A/C *1234\nTo RAMESH KUMAR\nOn 24-11\nRef 433012345678\nNot You? Call 18002586161/SMS BLOCK UPI to 7308080808", 4000L, true),
        Triple("Rs.2,000 withdrawn from HDFC Bank Card x1234 at ATM MG ROAD on 2026-11-24:10:10:10. Avl Bal Rs.3000", 200000L, true),
        Triple("Dear UPI user A/C X1234 debited by 250.0 on date 24Nov26 trf to SWIGGY Refno 433012345678. If not u? call 1800111109. -SBI", 25000L, true),
        Triple("Dear SBI User, your A/c X1234-credited by Rs.500 on 24Nov26 transfer from RAHUL KUMAR Ref No 433012345678 -SBI", 50000L, false),
        Triple("Your A/C XXXXX1234 Debited INR 1,500.00 on 24/11/26 -Transferred to Mr. RAMESH KUMAR. Avl Balance INR 10,000.00-SBI", 150000L, true),
        Triple("Dear Customer, Your A/C XXXXX1234 has a debit by transfer of Rs 500.00 on 24/11/26. Avl Bal Rs 9,500.00.-SBI", 50000L, true),
        Triple("Your a/c no. XXXXXXXX1234 is credited by Rs.25,000.00 on 24-11-26 by a/c linked to mobile 98XXXXXX10-SALARY (IMPS Ref no 433012345678).-SBI", 2500000L, false),
        Triple("Dear Customer, transaction number 1234 for Rs.2000.00 by SBI Debit Card X5678 done at ATM on 24Nov26 at 10:10:10. Your updated available balance is Rs.3000.00. If not done by you, forward this SMS to 7400165218", 200000L, true),
        Triple("Rs.799.00 spent on your SBI Credit Card ending 3344 at NETFLIX COM on 24/11/26. Trxn. not done by you? Report at https://sbicard.com/Dispute", 79900L, true),
        Triple("ICICI Bank Acct XX123 debited for Rs 250.00 on 24-Nov-26; SWIGGY credited. UPI:433012345678. Call 18002662 for dispute. SMS BLOCK 123 to 9215676766.", 25000L, true),
        Triple("Dear Customer, Acct XX123 is credited with Rs 500.00 on 24-Nov-26 from RAHUL KUMAR. UPI:433012345678-ICICI Bank.", 50000L, false),
        Triple("INR 2,450.00 spent using ICICI Bank Card XX9012 on 24-Nov-26 on SWIGGY. Avl Limit: INR 1,12,550.00. If not you, call 1800 2662/SMS BLOCK 9012 to 9215676766.", 245000L, true),
        Triple("ICICI Bank Account XX123 credited:Rs. 25,000.00 on 24-Nov-26. Info NEFT-ACME PVT LTD. Available Balance is Rs. 30,000.00.", 2500000L, false),
        Triple("INR 250.00 debited\nA/c no. XX1234\n24-11-26, 13:22:10\nUPI/P2M/433012345678/SWIGGY\nNot you? SMS BLOCKUPI Cust ID to 919951860002\nAxis Bank", 25000L, true),
        Triple("Spent\nCard no. XX1234\nINR 499\n24-11-26 13:22:10\nAMAZON PAY IN\nAvl Lmt INR 99,501\nSMS BLOCK 1234 to 919951860002, if not you - Axis Bank", 49900L, true),
        Triple("Spent INR 499\nAxis Bank Card no. XX1234\n24-11-26 13:22:10 IST\nAMAZON\nAvl Limit: INR 99501\nNot you? SMS BLOCK 1234 to 919951860002", 49900L, true),
        Triple("Sent Rs.250.00 from Kotak Bank AC X1234 to swiggy@icici on 24-11-26.UPI Ref 433012345678. Not you, https://kotak.com/KBANKT/Fraud", 25000L, true),
        Triple("Received Rs.500.00 in your Kotak Bank AC X1234 from rahul@okaxis on 24-11-26.UPI Ref:433012345678.", 50000L, false),
        Triple("A/c XX1234 debited INR 250.00 Dt 24-11-26 13:22:10 thru UPI:433012345678.Bal INR 5000.00 Not u?Fwd this SMS to 9264092640 to block UPI.Download PNB ONE-PNB", 25000L, true),
        Triple("Rs.250.00 transferred from A/c ...1234 to:UPI/433012345678. Total Bal:Rs.5000.00CR. Avlbl Amt:Rs.5000.00(24-11-2026 13:22:10) - Bank of Baroda", 25000L, true),
        Triple("Dear BOB UPI User: Your account is debited with INR 250.00 on 2026-11-24 13:22:10 PM by UPI Ref No 433012345678; AvlBal: Rs5000.00 - Bank of Baroda", 25000L, true),
        Triple("An amount of INR 250.00 has been DEBITED to your account XXX1234 on 24/11/2026 towards UPI/433012345678/SWIGGY. Total Avail.bal INR 5,000.00. - Canara Bank", 25000L, true),
        Triple("An amount of INR 500.00 has been CREDITED to your account XXX1234 on 24/11/2026 towards UPI/433012345678/RAHUL. Total Avail.bal INR 5,500.00. - Canara Bank", 50000L, false),
        Triple("A/c *1234 Debited for Rs:250.00 on 24-11-2026 13:22:10 by Mob Bk ref no 433012345678 Avl Bal Rs:5000.00.Never Share OTP/PIN/CVV-Union Bank of India", 25000L, true),
        Triple("Your A/c *1234 Credited for Rs:500.00 on 24-11-2026 by UPI ref no 433012345678. Avl Bal Rs:5500.00 -Union Bank of India", 50000L, false),
        Triple("A/c *1234 debited Rs. 250.00 on 24-11-26 to SWIGGY. UPI:433012345678. Not you? SMS BLOCK to 9444394443 -Indian Bank", 25000L, true),
        Triple("Your A/C XXXXXX1234 is debited by INR 250.00 on 24/11/26 13:22. New Bal :INR 5000.00. If not done by you, call 18004194332-IDFC FIRST Bank", 25000L, true),
        Triple("Rs 250.00 debited via UPI on 24-11-2026 13:22:10 to VPA swiggy@icici.Ref No 433012345678.Small txns? Use UPI Lite!-Federal Bank", 25000L, true),
        Triple("INR 250.00 has been debited from your YES BANK A/c XX1234 on 24-11-2026 towards UPI/433012345678/SWIGGY. Avl Bal INR 5,000.00", 25000L, true),
        Triple("Your IndusInd Bank A/C 1234XXXX5678 debited by INR 250.00 towards UPI/433012345678/SWIGGY on 24-11-26. Avl Bal INR 5000.00", 25000L, true),
        Triple("Your A/c XX1234 is debited for Rs.250.00 on 24-11-2026 thru UPI/433012345678. Bal Rs.5000.00 -Central Bank of India", 25000L, true),
        Triple("Paid Rs.250 to Swiggy from Paytm Payments Bank a/c 1234. UPI Ref: 433012345678", 25000L, true),
        Triple("Rs.250.00 debited from your Airtel Payments Bank a/c 1234 for UPI txn 433012345678 to swiggy@icici. Bal Rs.5000", 25000L, true),
        Triple("Rs.500 debited from a/c **1234 on 24-11-26 to add money to UPI Lite. UPI Ref 433012345678.", 50000L, true),
        Triple("Rs 250 paid via UPI Lite to SWIGGY on 24-Nov-26. UPI Lite balance Rs 250. -ICICI Bank", 25000L, true),
        Triple("Rs.1,000.00 refunded to your HDFC Bank Card 1234 by AMAZON on 24-11-26.", 100000L, false),
        Triple("Your ICICI Bank Credit Card XX9012 has been used for a transaction of INR 1,050.00 on Nov 24, 2026 at UBER INDIA. Avl Limit INR 50,000", 105000L, true),
        Triple("You have done a UPI txn. Rs 250.00 debited from A/c XX1234 to VPA swiggy@icici on 24-11-26. Ref 433012345678", 25000L, true),
        Triple("आपके खाते XX1234 से रु.250.00 डेबिट किए गए हैं दिनांक 24-11-26 UPI संदर्भ 433012345678 -SBI", 25000L, true),
        Triple("Your A/C XXXXXXXX1234 has been debited with Rs 250.00 on 24/11/2026 for UPI-433012345678-SWIGGY. Avail Bal Rs 5000.00", 25000L, true),
        Triple("Rs.250 is debited from your AU Bank A/c XX1234 on 24-11-2026 for UPI-SWIGGY. Avl Bal Rs.5000", 25000L, true),
        Triple("Rs. 250.00 paid thru A/C XX1234 on 24-11-26 13:22:10 to Swiggy, UPI Ref 433012345678. If not done, SMS BLOCKUPI to 7308080808.", 25000L, true),
        Triple("Rs 250.00 debited from ICICI Bank Savings Account XXX123 on 24-Nov-26 towards UPI. Avl Bal Rs 5,000.00.", 25000L, true),
        Triple("Money Received - INR 500.00 in HDFC Bank A/c xx1234 on 24-11-26 by A/c linked to VPA rahul@okaxis (UPI Ref No 433012345678).", 50000L, false),
    )

    @Test fun nativeGateKeepsEveryRealBankSms() {
        val missed = cases.filter { !QuickParser.looksFinancial(it.first) }.map { it.first }
        assertTrue("Dropped by native gate:\n" + missed.joinToString("\n---\n"), missed.isEmpty())
    }

    @Test fun bannerAmountAndDirection() {
        for ((body, amount, debit) in cases) {
            val q = QuickParser.parse(body)
            assertNotNull(body, q)
            assertEquals(body, amount, q!!.amountPaise)
            assertEquals(body, debit, q.isDebit)
        }
    }
}
