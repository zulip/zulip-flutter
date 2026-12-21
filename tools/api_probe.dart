// Verify that the API bindings load on the plain Dart VM, without Flutter.
//
// See https://github.com/zulip/zulip-flutter/issues/2335.
// ignore_for_file: unused_import
import 'package:zulip/api/core.dart';
import 'package:zulip/api/model/model.dart';
import 'package:zulip/api/route/messages.dart';

void main() {
  // No app binding exists here; the user-agent should fall back cleanly.
  if (userAgentHeader()['User-Agent'] != 'ZulipFlutter') {
    throw StateError('Expected the fallback user-agent in plain Dart');
  }
  print('lib/api loads on the plain Dart VM'); // ignore: avoid_print
}
