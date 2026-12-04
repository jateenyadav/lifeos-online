import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/gym/data/catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the app bundles the exercise and food data', () async {
    final catalog = await GymCatalog.load();
    expect(catalog.exercises.length, greaterThan(800));
    expect(catalog.foods.length, greaterThan(100));
    expect(catalog.imageBase, startsWith('https://'));
  });
}
