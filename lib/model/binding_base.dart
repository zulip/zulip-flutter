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

  /// Used by the plain-Dart fallback, without registering an app binding.
  ZulipBindingBase._();

  /// The app's binding, or a no-op fallback when none is initialized.
  ///
  /// In the app and in tests, this is the `ZulipBinding` instance. Plain-Dart
  /// tools have no app binding, and get a fallback with no device or package
  /// data; the API user-agent then uses its fallback value.
  static ZulipBindingBase get instance => _instance ?? _plainDartBinding;

  static final ZulipBindingBase _plainDartBinding = _PlainDartZulipBinding();

  static ZulipBindingBase? _instance;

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

class _PlainDartZulipBinding extends ZulipBindingBase {
  _PlainDartZulipBinding() : super._();

  @override
  UserAgentDeviceInfo? get userAgentDeviceInfo => null;

  @override
  UserAgentPackageInfo? get userAgentPackageInfo => null;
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
