import '../api/error_messages.dart';
import '../generated/l10n/zulip_localizations.dart';

abstract final class GlobalLocalizations {
  /// The [ZulipLocalizations] for the user's chosen language and locale.
  ///
  /// Where possible, the [ZulipLocalizations] should be acquired
  /// through [ZulipLocalizations.of] instead, using a [BuildContext].
  /// This static field is to be used where access to a [BuildContext]
  /// is impractical, such as in the API bindings
  /// (which use localizations when throwing exceptions).
  ///
  /// This gets set during app startup once we have the user's choice of locale.
  /// If accessed before that point, it uses the app's first supported locale,
  /// namely 'en'.
  ///
  /// Setting this also updates the messages used by `lib/api`, so that plain
  /// Dart clients can keep using those bindings without importing Flutter.
  static ZulipLocalizations get zulipLocalizations => _zulipLocalizations;

  static set zulipLocalizations(ZulipLocalizations value) {
    _zulipLocalizations = value;
    ApiErrorMessages.instance = ApiErrorMessages(
      networkRequestFailed: value.errorNetworkRequestFailed,
      requestFailed: value.errorRequestFailed,
      malformedResponse: value.errorMalformedResponse,
      malformedResponseWithCause: value.errorMalformedResponseWithCause,
    );
  }

  static ZulipLocalizations _zulipLocalizations =
    lookupZulipLocalizations(ZulipLocalizations.supportedLocales.first);
}
