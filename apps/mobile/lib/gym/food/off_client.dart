import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../formulas.dart' show round1;

/// One product from Open Food Facts, per serving when the label gives a
/// serving, else per 100 g.
class OffProduct {
  const OffProduct({
    required this.barcode,
    required this.name,
    required this.serving,
    this.grams,
    required this.kcal,
    this.proteinG = 0,
    this.carbsG = 0,
    this.fatG = 0,
  });
  final String barcode;
  final String name;
  final String serving;
  final double? grams;
  final double kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
}

class OffException implements Exception {
  const OffException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Barcode lookup (phone only). Sends only the barcode; no personal data.
class OpenFoodFactsClient {
  OpenFoodFactsClient([http.Client? client]) : _http = client ?? http.Client();
  final http.Client _http;

  static const userAgent = 'LifeOS/0.4 (Android)';

  static bool validBarcode(String code) =>
      RegExp(r'^\d{6,14}$').hasMatch(code.trim());

  /// Null when Open Food Facts does not know this barcode.
  Future<OffProduct?> lookup(String code) async {
    final c = code.trim();
    if (!validBarcode(c)) {
      throw const OffException('That is not a food barcode.');
    }
    final uri =
        Uri.parse(
          'https://world.openfoodfacts.org/api/v2/product/$c.json',
        ).replace(
          queryParameters: {
            'fields':
                'product_name,product_name_en,brands,serving_size,serving_quantity,nutriments',
          },
        );
    http.Response res;
    try {
      res = await _http
          .get(uri, headers: {'User-Agent': userAgent})
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const OffException('Open Food Facts took too long. Try again.');
    } catch (_) {
      throw const OffException('No internet. Add this food by hand instead.');
    }
    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) {
      throw OffException('Open Food Facts error ${res.statusCode}.');
    }
    final j = jsonDecode(utf8.decode(res.bodyBytes));
    if (j is! Map || j['status'] != 1 || j['product'] is! Map) return null;
    return parse(c, Map<String, dynamic>.from(j['product'] as Map));
  }

  static double? _n(Object? v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  static OffProduct? parse(String code, Map<String, dynamic> p) {
    final n = Map<String, dynamic>.from(p['nutriments'] as Map? ?? const {});
    String name =
        (p['product_name'] as String?)?.trim() ??
        (p['product_name_en'] as String?)?.trim() ??
        '';
    final brand = (p['brands'] as String?)?.split(',').first.trim() ?? '';
    if (name.isEmpty) name = brand.isEmpty ? 'Scanned food' : brand;
    if (brand.isNotEmpty && !name.toLowerCase().contains(brand.toLowerCase())) {
      name = '$name ($brand)';
    }
    if (name.length > 80) name = name.substring(0, 80);
    final servingKcal = _n(n['energy-kcal_serving']);
    final perServing = servingKcal != null;
    String k(String key) => perServing ? '${key}_serving' : '${key}_100g';
    final kcal =
        _n(n[k('energy-kcal')]) ??
        (_n(n[k('energy')]) == null ? null : _n(n[k('energy')])! / 4.184);
    if (kcal == null) return null;
    var serving = perServing
        ? ((p['serving_size'] as String?)?.trim() ?? '1 serving')
        : '100 g';
    if (serving.isEmpty) serving = '1 serving';
    if (serving.length > 40) serving = serving.substring(0, 40);
    return OffProduct(
      barcode: code,
      name: name,
      serving: serving,
      grams: perServing ? _n(p['serving_quantity']) : 100,
      kcal: round1(kcal.clamp(0, 5000)),
      proteinG: round1((_n(n[k('proteins')]) ?? 0).clamp(0, 500)),
      carbsG: round1((_n(n[k('carbohydrates')]) ?? 0).clamp(0, 500)),
      fatG: round1((_n(n[k('fat')]) ?? 0).clamp(0, 500)),
    );
  }
}
