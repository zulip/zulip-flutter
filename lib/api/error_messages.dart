/// User-facing messages for errors thrown by `lib/api`.
///
/// These are plain strings, rather than generated localization values, so that
/// `lib/api` can load on the plain Dart VM (#2335). The app replaces [instance]
/// at startup with strings from its localizations; plain-Dart clients get the
/// English defaults here.
class ApiErrorMessages {
  const ApiErrorMessages({
    this.networkRequestFailed = _defaultNetworkRequestFailed,
    this.requestFailed = _defaultRequestFailed,
    this.malformedResponse = _defaultMalformedResponse,
    this.malformedResponseWithCause = _defaultMalformedResponseWithCause,
  });

  /// The messages currently used by [ApiErrorMessages].
  ///
  /// Set during app startup, once the user's locale is known. Until then, and
  /// in plain-Dart clients, these have their English defaults.
  static ApiErrorMessages instance = const ApiErrorMessages();

  final String networkRequestFailed;
  final String Function(int httpStatus) requestFailed;
  final String Function(int httpStatus) malformedResponse;
  final String Function(int httpStatus, String details) malformedResponseWithCause;
}

const _defaultNetworkRequestFailed = 'Network request failed';

String _defaultRequestFailed(int httpStatus) =>
    'Network request failed: HTTP status $httpStatus';

String _defaultMalformedResponse(int httpStatus) =>
    'Server gave malformed response; HTTP status $httpStatus';

String _defaultMalformedResponseWithCause(int httpStatus, String details) =>
    'Server gave malformed response; HTTP status $httpStatus; $details';
