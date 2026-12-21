import 'package:meta/meta.dart';

/// The Flutter-independent part of the app's `ZulipBinding` that `lib/api` needs.
///
/// `lib/api` imports this library instead of the full binding, so it can load
/// on the plain Dart VM (#2335). The app's bindings extend this class through
/// the full `ZulipBinding` in `lib/model/binding.dart`.
abstract class ZulipBindingBase {
  ZulipBindingBase() {
    assert(_instance == null);
    initInstance();
  }

  /// The single binding instance, of whatever concrete type.
  static ZulipBindingBase get instance => _checkInstance(_instance);

  static ZulipBindingBase? _instance;

  static T _checkInstance<T extends ZulipBindingBase>(T? instance) {
    assert(() {
      if (instance == null) {
        throw StateError(
          'Zulip binding has not yet been initialized. '
          'In the app, call LiveZulipBinding.ensureInitialized() in main(); '
          'in a test, call TestZulipBinding.ensureInitialized() first.');
      }
      return true;
    }());
    return instance!;
  }

  @protected
  @mustCallSuper
  void initInstance() {
    _instance = this;
  }

  /// Device information used to build the API user-agent header.
  UserAgentDeviceInfo? get userAgentDeviceInfo;

  /// Package information used to build the API user-agent header.
  UserAgentPackageInfo? get userAgentPackageInfo;
}

/// The parts of device information that go into the API user-agent header.
class UserAgentDeviceInfo {
  const UserAgentDeviceInfo(this.osInfo);

  /// A description of the OS, like 'Android 14' or 'Linux; Fedora Linux 40'.
  final String osInfo;
}

/// The parts of package information that go into the API user-agent header.
class UserAgentPackageInfo {
  const UserAgentPackageInfo({
    required this.version,
    required this.buildNumber,
  });

  final String version;
  final String buildNumber;
}
