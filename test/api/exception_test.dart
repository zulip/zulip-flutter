import 'package:checks/checks.dart';
import 'package:test/scaffolding.dart';
import 'package:zulip/api/error_messages.dart';
import 'package:zulip/api/exception.dart';

void main() {
  test('ZulipApiException.toString', () {
    void checkValue(String expected,
        {required int httpStatus, required String code,
         required Map<String, dynamic> data}) {
      check(ZulipApiException(
        code: code, httpStatus: httpStatus, data: data,
        routeName: 'aRoute', message: 'oops',
      ).toString()).equals('ZulipApiException:$expected aRoute: oops');
    }

    checkValue(httpStatus: 400, code: 'BAD_REQUEST', data: {}, '');
    checkValue(httpStatus: 401, code: 'BAD_REQUEST', data: {}, ' 401');
    checkValue(httpStatus: 400, code: 'PROBLEM',     data: {}, ' PROBLEM');
    checkValue(httpStatus: 400, code: 'BAD_REQUEST', data: {'x': 'y'}, ' {"x":"y"}');

    check(ZulipApiException(
      httpStatus: 401, code: 'PROBLEM', data: {'x': 'y'},
      routeName: 'aRoute', message: 'oops').toString()
    ).equals('ZulipApiException: 401 PROBLEM {"x":"y"} aRoute: oops');
  });

  test('server exception messages use plain strings', () {
    check(Server5xxException(
      routeName: 'aRoute', httpStatus: 500, data: {},
    ).message).equals('Network request failed: HTTP status 500');

    check(MalformedServerResponseException(
      routeName: 'aRoute', httpStatus: 200, data: {},
    ).message).equals('Server gave malformed response; HTTP status 200');

    check(MalformedServerResponseException(
      routeName: 'aRoute', httpStatus: 200, data: {},
      causeException: const FormatException('oops'),
    ).message).equals('Server gave malformed response; HTTP status 200; FormatException: oops');
  });

  test('server exception messages can be localized by the app', () {
    final original = ApiErrorMessages.instance;
    addTearDown(() => ApiErrorMessages.instance = original);
    ApiErrorMessages.instance = const ApiErrorMessages(
      networkRequestFailed: 'offline',
      requestFailed: _localizedRequestFailed,
      malformedResponse: _localizedMalformedResponse,
      malformedResponseWithCause: _localizedMalformedResponseWithCause,
    );

    check(Server5xxException(
      routeName: 'aRoute', httpStatus: 503, data: {},
    ).message).equals('failed 503');
    check(MalformedServerResponseException(
      routeName: 'aRoute', httpStatus: 200, data: {},
    ).message).equals('bad response 200');
    check(MalformedServerResponseException(
      routeName: 'aRoute', httpStatus: 200, data: {},
      causeException: const FormatException('oops'),
    ).message).equals('bad response 200 because FormatException: oops');
  });

  // NetworkException.toString: see "API network errors" test in core_test.dart
}

String _localizedRequestFailed(int httpStatus) => 'failed $httpStatus';

String _localizedMalformedResponse(int httpStatus) => 'bad response $httpStatus';

String _localizedMalformedResponseWithCause(int httpStatus, String details) =>
    'bad response $httpStatus because $details';
