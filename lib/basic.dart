
/// Whether the app was compiled in release mode.
///
/// Same as Flutter's kReleaseMode, with the same definition:
///   <https://api.flutter.dev/flutter/foundation/kReleaseMode-constant.html>
///
/// Having our own copy lets code that can't depend on Flutter use it,
/// in particular lib/api (#2335).
const bool kReleaseMode = bool.fromEnvironment('dart.vm.product');

/// Whether the app was compiled in profile mode.
///
/// Same as Flutter's kProfileMode, with the same definition:
///   <https://api.flutter.dev/flutter/foundation/kProfileMode-constant.html>
///
/// Having our own copy lets code that can't depend on Flutter use it,
/// in particular lib/api (#2335).
const bool kProfileMode = bool.fromEnvironment('dart.vm.profile');

/// Whether the app was compiled in debug mode.
///
/// Same as Flutter's kDebugMode, with the same definition:
///   <https://api.flutter.dev/flutter/foundation/kDebugMode-constant.html>
///
/// Having our own copy lets code that can't depend on Flutter use it,
/// in particular lib/api (#2335).
const bool kDebugMode = !kReleaseMode && !kProfileMode;

/// A small listener-notification base class, with no Flutter dependencies.
///
/// This has the same listener API as Flutter's `ChangeNotifier`, for model
/// objects that live in libraries that must also load on the plain Dart VM,
/// in particular lib/api (#2335).
class ModelNotifier {
  final List<void Function()> _listeners = [];

  /// Whether any listeners are currently registered.
  bool get hasListeners => _listeners.isNotEmpty;

  /// Register [listener] to be called by [notifyListeners].
  void addListener(void Function() listener) {
    assert(!_disposed);
    _listeners.add(listener);
  }

  /// Unregister [listener], if it was registered.
  void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }

  /// Call all registered listeners.
  ///
  /// The listener list is copied first, so listeners may safely add or remove
  /// listeners during notification.
  void notifyListeners() {
    assert(!_disposed);
    for (final listener in List<void Function()>.of(_listeners)) {
      listener();
    }
  }

  /// Discard all listeners.
  ///
  /// Like `ChangeNotifier.dispose`, this should be the last call on the object.
  void dispose() {
    assert(!_disposed);
    _listeners.clear();
    _disposed = true;
  }

  bool _disposed = false;
}

/// Either a value, or the absence of a value.
///
/// An `Option<T>` is either an `OptionSome` representing a `T` value,
/// or an `OptionNone` representing the absence of a value.
///
/// When `T` is non-nullable, this is the same information that is
/// normally represented as a `T?`.
/// This class is useful when T is nullable (or might be nullable).
/// In that case `null` is already a T value,
/// and so can't also be used to represent the absence of a T value,
/// but `OptionNone()` is a different value from `OptionSome(null)`.
///
/// This interface is small because members are added lazily when needed.
/// If adding another member, consider borrowing the naming from Rust:
///   https://doc.rust-lang.org/std/option/enum.Option.html
sealed class Option<T> {
  const Option();

  /// The value contained in this option, if any; else the given value.
  T or(T optb);

  /// The value contained in this option, if any;
  /// else the value returned by [fn].
  ///
  /// [fn] is called only if its return value is needed.
  T orElse(T Function() fn);
}

class OptionNone<T> extends Option<T> {
  const OptionNone();

  @override
  T or(T optb) => optb;

  @override
  T orElse(T Function() fn) => fn();

  @override
  bool operator ==(Object other) => other is OptionNone;

  @override
  int get hashCode => 'OptionNone'.hashCode;

  @override
  String toString() => 'OptionNone';
}

class OptionSome<T> extends Option<T> {
  const OptionSome(this.value);

  final T value;

  @override
  T or(T optb) => value;

  @override
  T orElse(T Function() fn) => value;

  @override
  bool operator ==(Object other) => other is OptionSome && value == other.value;

  @override
  int get hashCode => Object.hash('OptionSome', value);

  @override
  String toString() => 'OptionSome($value)';
}
