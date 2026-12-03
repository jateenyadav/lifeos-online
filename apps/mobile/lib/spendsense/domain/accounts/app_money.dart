/// Money that lives inside a payment app instead of a bank account:
/// UPI Lite (PhonePe, Google Pay, Paytm, BHIM…) and gift card / app balance
/// (Amazon Pay balance, Flipkart gift card, Tata Neu NeuCoins…).
library;

import '../models.dart';

enum AppMoneyKind { upiLite, giftCard }

extension AppMoneyKindX on AppMoneyKind {
  AccountType get accountType => this == AppMoneyKind.upiLite ? AccountType.upiLite : AccountType.giftCard;
  String get label => this == AppMoneyKind.upiLite ? 'UPI Lite' : 'Gift card';

  /// "UPI Lite · PhonePe", "Gift card · Amazon Pay", or just "UPI Lite".
  String nickname(String? app) => app == null || app.trim().isEmpty ? label : '$label · ${app.trim()}';

  static AppMoneyKind? fromAccountType(String? t) => t == AccountType.upiLite.name
      ? AppMoneyKind.upiLite
      : t == AccountType.giftCard.name
      ? AppMoneyKind.giftCard
      : null;
}

class AppMoneyHint {
  final AppMoneyKind kind;
  final String? app;
  const AppMoneyHint(this.kind, this.app);
  @override
  String toString() => 'AppMoneyHint(${kind.name}, $app)';
}

class AppMoney {
  AppMoney._();

  /// Apps people usually hold UPI Lite or a gift card / balance in.
  static const upiLiteApps = [
    'PhonePe',
    'Google Pay',
    'Paytm',
    'BHIM',
    'Amazon Pay',
    'Tata Neu',
    'CRED',
    'Navi',
    'super.money',
  ];
  static const giftCardApps = [
    'Amazon Pay',
    'Flipkart',
    'Tata Neu',
    'Myntra',
    'Swiggy',
    'Zomato',
    'Paytm',
    'PhonePe',
    'Google Play',
    'Apple',
  ];

  static final _apps = <String, RegExp>{
    'PhonePe': RegExp(r'phone\s?pe', caseSensitive: false),
    'Google Pay': RegExp(r'google\s?pay|\bgpay\b', caseSensitive: false),
    'Paytm': RegExp(r'\bpaytm\b', caseSensitive: false),
    'BHIM': RegExp(r'\bbhim\b', caseSensitive: false),
    'Amazon Pay': RegExp(r'amazon\s?pay|\bamazon\b', caseSensitive: false),
    'Tata Neu': RegExp(r'tata\s?neu|neu\s?coins?', caseSensitive: false),
    'Flipkart': RegExp(r'\bflipkart\b', caseSensitive: false),
    'CRED': RegExp(r'\bcred\b', caseSensitive: false),
    'Navi': RegExp(r'\bnavi\b', caseSensitive: false),
    'super.money': RegExp(r'super\.?money', caseSensitive: false),
    'Myntra': RegExp(r'\bmyntra\b', caseSensitive: false),
    'Swiggy': RegExp(r'\bswiggy\b', caseSensitive: false),
    'Zomato': RegExp(r'\bzomato\b', caseSensitive: false),
    'Google Play': RegExp(r'google\s?play', caseSensitive: false),
    'MobiKwik': RegExp(r'mobikwik', caseSensitive: false),
    'Freecharge': RegExp(r'freecharge', caseSensitive: false),
  };

  // Only "paid via/using/from UPI Lite" counts: bank SMS footers like
  // "Small txns? Use UPI Lite!" must not move a bank payment.
  static final _upiLite = RegExp(
    r'((via|using|from|through|thru|by|with|on)\s+(your\s+)?([a-z]+\s+)?upi[\s-]?lite\b|\bupi[\s-]?lite\s+(payment|txn|transaction|paid)|\bpaid\s+(with\s+)?upi[\s-]?lite\b)',
    caseSensitive: false,
  );
  static final _giftCard = RegExp(
    r'((via|using|from|through|thru|by|with)\s+(your\s+)?([a-z]+\s+){0,2}(gift\s?cards?|gift\s?vouchers?|e-?gift\s?card|pay\s?balance|wallet\s?balance|neu\s?coins?|supercoins?|store\s?credit)\b|\b(gift\s?card|pay\s?balance|neu\s?coins?)\s+(used|redeemed|debited|payment))',
    caseSensitive: false,
  );
  static final _topUp = RegExp(
    r'(add(ed)?\s+(money\s+)?(to|in(to)?)\s+(your\s+)?upi[\s-]?lite|upi[\s-]?lite\s+(top[\s-]?up|load(ed|ing)?|add\s?money|recharge)|top[\s-]?up\s+(of\s+)?(your\s+)?upi[\s-]?lite|load(ed)?\s+(to|in(to)?)\s+(your\s+)?upi[\s-]?lite|for\s+upi[\s-]?lite)',
    caseSensitive: false,
  );

  /// App name mentioned in the text (first known one), or the fallback.
  static String? appIn(String text, {String? fallback}) {
    for (final e in _apps.entries) {
      if (e.value.hasMatch(text)) return e.key;
    }
    return fallback;
  }

  /// Money moved FROM a bank INTO UPI Lite (not spending).
  static bool isUpiLiteTopUp(String text) => _topUp.hasMatch(text);

  /// A payment made FROM UPI Lite or a gift card / app balance.
  /// [appLabel] is the notifying app (e.g. "PhonePe") when known.
  /// [loose] (payment receipts / screenshots): any "UPI Lite" / "gift card"
  /// on screen counts, since a receipt has no ad footer.
  static AppMoneyHint? detectPayment(String text, {String? appLabel, bool loose = false}) {
    if (isUpiLiteTopUp(text)) return null;
    final lite = loose ? _upiLiteAny : _upiLite;
    final gift = loose ? _giftCardAny : _giftCard;
    if (lite.hasMatch(text)) return AppMoneyHint(AppMoneyKind.upiLite, appLabel ?? appIn(text));
    if (gift.hasMatch(text)) return AppMoneyHint(AppMoneyKind.giftCard, appLabel ?? appIn(text));
    return null;
  }

  static final _upiLiteAny = RegExp(r'\bupi[\s-]?lite\b', caseSensitive: false);
  static final _giftCardAny = RegExp(
    r'\b(gift\s?cards?|gift\s?vouchers?|e-?gift|amazon\s?pay\s?balance|pay\s?balance|wallet\s?balance|neu\s?coins?|supercoins?)\b',
    caseSensitive: false,
  );

  /// Does [accountApp] (an account's bankName) match [app]? Case/space-insensitive.
  static bool sameApp(String? accountApp, String? app) {
    String n(String? s) => (s ?? '').toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    if (n(app).isEmpty || n(accountApp).isEmpty) return false;
    return n(accountApp) == n(app) || n(accountApp).contains(n(app)) || n(app).contains(n(accountApp));
  }
}
