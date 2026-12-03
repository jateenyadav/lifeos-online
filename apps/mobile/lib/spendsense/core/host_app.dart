/// Which app this SpendSense code is running inside.
///
/// The same code ships as the SpendSense app and as the Money space of
/// LifeOS. Both use the same encrypted Google Drive backups, so each app can
/// pick up what the other saved.
class HostApp {
  /// Stored in each Drive backup so the other app can show where it came from.
  final String id;
  final String name;

  /// The partner app that shares the same Drive backups.
  final String otherName;
  final String otherPackage;

  /// Shown in the Google Drive setup help (Android OAuth client).
  final String package;
  final String sha1;
  const HostApp({
    required this.id,
    required this.name,
    required this.otherName,
    required this.otherPackage,
    required this.package,
    required this.sha1,
  });

  static const spendSense = HostApp(
    id: 'spendsense',
    name: 'SpendSense',
    otherName: 'LifeOS',
    otherPackage: 'com.lifeos.lifeos_mobile',
    package: 'com.spendsense.app',
    sha1: '2F:88:A1:67:66:D2:11:75:BE:41:1C:FD:89:95:DE:D9:DA:4A:D0:28',
  );
  static const lifeOs = HostApp(
    id: 'lifeos',
    name: 'LifeOS',
    otherName: 'SpendSense',
    otherPackage: 'com.spendsense.app',
    package: 'com.lifeos.lifeos_mobile',
    sha1: '25:F3:49:7A:9B:9F:01:E6:DA:9A:AD:2B:FC:ED:22:EA:77:CE:14:DC',
  );

  /// Set once in main() before runApp. SpendSense by default.
  static HostApp current = spendSense;

  /// Friendly name for a backup's `app` tag.
  static String labelFor(String? appId) => switch (appId) {
    'lifeos' => 'LifeOS',
    'spendsense' => 'SpendSense',
    _ => 'SpendSense',
  };
}
