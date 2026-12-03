import 'package:flutter/material.dart';

/// Constant IconData lookup so release builds can tree-shake icon fonts.
/// Category rows store Icons.x.codePoint; resolve through this map.

const List<IconData> pickableCategoryIcons = [
  Icons.local_grocery_store,
  Icons.restaurant,
  Icons.shopping_bag,
  Icons.directions_car,
  Icons.local_gas_station,
  Icons.receipt_long,
  Icons.home,
  Icons.local_hospital,
  Icons.movie,
  Icons.flight,
  Icons.school,
  Icons.spa,
  Icons.account_balance,
  Icons.trending_up,
  Icons.card_giftcard,
  Icons.request_quote,
  Icons.category,
  Icons.work,
  Icons.storefront,
  Icons.savings,
  Icons.redeem,
  Icons.attach_money,
  Icons.pets,
  Icons.sports_esports,
  Icons.fitness_center,
  Icons.child_care,
  Icons.phone_android,
  Icons.wifi,
  Icons.local_cafe,
  Icons.local_bar,
];

IconData categoryIcon(int? code) {
  if (code == null) return Icons.help_outline;
  for (final i in pickableCategoryIcons) {
    if (i.codePoint == code) return i;
  }
  return Icons.category;
}
