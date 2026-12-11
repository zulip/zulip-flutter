import 'package:checks/checks.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zulip/host/notifications.dart';
import 'package:zulip/notifications/receive.dart';

import '../model/binding.dart';

void main() {
  TestZulipBinding.ensureInitialized();

  Future<void> init() async {
    addTearDown(testBinding.reset);
    testBinding.initialPushToken = '012abc';
    addTearDown(NotificationService.debugReset);
    NotificationService.debugBackgroundIsolateIsLive = false;
    await NotificationService.instance.start();
  }

  // The calls to firebaseMessagingOnMessage and firebaseMessagingOnBackgroundMessage
  // are tested end-to-end in `android_display_test.dart`, by posting FCM messages
  // to the respective streams and checking that the right logic then runs.

  // The token logic is tested end-to-end in `test/model/push_device_test.dart`.

  group('permissions', () {
    testWidgets('Android: request permission', (tester) async {
      await init();
      check(testBinding.firebaseMessaging.takeRequestPermissionCalls())
        .length.equals(1);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    testWidgets('iOS: request authorization', (tester) async {
      await init();
      check(testBinding.notificationPigeonApi
        .takeIosRequestAuthorizationCallCount()).equals(1);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('iOS: no token if authorization denied', (tester) async {
      testBinding.notificationPigeonApi.iosRequestAuthorizationResult =
        IosNotificationAuthorizationStatus.denied;
      await init();
      check(testBinding.notificationPigeonApi.takeIosRegisterApnsCallCount())
        .equals(0);
      check(NotificationService.instance.token.value).isNull();
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('iOS: get token even if authorization not determined', (tester) async {
      testBinding.notificationPigeonApi.iosRequestAuthorizationResult =
        IosNotificationAuthorizationStatus.notDetermined;
      await init();
      check(NotificationService.instance.token.value).equals('012ABC');
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });

  group('iOS: APNs registration', () {
    testWidgets('use device token, in uppercase hex', (tester) async {
      await init();
      check(testBinding.notificationPigeonApi.takeIosRegisterApnsCallCount())
        .equals(1);
      check(NotificationService.instance.token.value).equals('012ABC');
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('no token if registration fails', (tester) async {
      testBinding.notificationPigeonApi.iosRegisterApnsException =
        PlatformException(
          code: 'Error Domain=NSCocoaErrorDomain Code=3000'
            ' "no valid “aps-environment” entitlement string found for application"',
          message: 'NSError');
      await init();
      check(NotificationService.instance.token.value).isNull();
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });
}
