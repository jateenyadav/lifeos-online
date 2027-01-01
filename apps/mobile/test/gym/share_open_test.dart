import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/gym/data/gym_db.dart';
import 'package:lifeos_mobile/gym/gym_controller.dart';
import 'package:lifeos_mobile/gym/health/gym_health.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<GymController> start(String? open) async {
    final native = FakeGymNative()..open = open;
    final gym = GymController(
      storage: MemoryGymStorage(),
      native: native,
      healthSource: FakeHealthSource(),
    );
    await gym.start();
    await Future<void>.delayed(Duration.zero);
    return gym;
  }

  test('a shared payment screenshot asks Home to open Money', () async {
    final gym = await start(GymController.moneyShareOpen);
    expect(gym.moneyShare.value, 1);
    // Not a Gym request: the Gym space must not react to it.
    expect(gym.openRequest.value, isNull);
    gym.dispose();
  });

  test('Gym requests still go to the Gym space', () async {
    final gym = await start('gym_health');
    expect(gym.openRequest.value, 'gym_health');
    expect(gym.moneyShare.value, 0);
    gym.dispose();
  });

  test('a home-screen widget tap goes to Home, not the Gym space', () async {
    final gym = await start('widget:payment');
    expect(gym.widgetOpen.value, 'widget:payment');
    expect(gym.openRequest.value, isNull);
    expect(gym.moneyShare.value, 0);
    gym.dispose();
  });
}
