import 'package:pigeon/pigeon.dart';

// To rebuild this pigeon's output after editing this file,
// run `tools/check pigeon --fix`.
@ConfigurePigeon(PigeonOptions(
  dartOut: 'lib/host/notifications.g.dart',
  swiftOut: 'ios/Runner/Notifications.g.swift',
  kotlinOut: 'android/app/src/main/kotlin/com/zulip/flutter/notifications/Notifications.g.kt',
  kotlinOptions: KotlinOptions(package: 'com.zulip.flutter.notifications'),
))

sealed class NotificationTapEvent {
  const NotificationTapEvent();
}

/// On iOS, an event emitted when a notification is tapped.
///
/// See [notificationTapEvents].
class IosNotificationTapEvent extends NotificationTapEvent {
  const IosNotificationTapEvent({required this.payload});

  /// The iOS APNs payload of the notification.
  ///
  /// See [notificationTapEvents].
  final Map<Object?, Object?> payload;
}

/// On Android, an event emitted when a notification is tapped.
///
/// See [notificationTapEvents].
class AndroidNotificationTapEvent extends NotificationTapEvent {
  const AndroidNotificationTapEvent({required this.dataUrl});

  /// The intent data URL of the notification.
  ///
  /// This is an internal URL that is generated using
  /// `NotificationOpenPayload.buildNotificationUrl` while creating the
  /// notification during `AndroidNotificationDisplayManager._onNotifPayloadNewMessage`.
  ///
  /// See [notificationTapEvents].
  final String dataUrl;
}

/// On iOS, whether the app may show notifications.
///
/// This mirrors `UNAuthorizationStatus`.
/// See docs:
///   https://developer.apple.com/documentation/usernotifications/unauthorizationstatus
enum IosNotificationAuthorizationStatus {
  notDetermined,
  denied,
  authorized,
  provisional,
  ephemeral,
}

@HostApi()
abstract class NotificationHostApi {
  /// On iOS, ask the user to authorize the app to show notifications,
  /// with alerts, badges and sounds,
  /// and report the resulting authorization status.
  ///
  /// This calls `UNUserNotificationCenter.requestAuthorization`,
  /// whose result says only whether the user granted any authorization,
  /// and then reads the status from
  /// `UNUserNotificationCenter.notificationSettings`.
  /// See docs:
  ///   https://developer.apple.com/documentation/usernotifications/unusernotificationcenter/requestauthorization(options:completionhandler:)
  ///
  /// Not implemented on Android.
  @async
  IosNotificationAuthorizationStatus iosRequestAuthorization();

  /// On iOS, register with APNs, and return the device token.
  ///
  /// This calls `UIApplication.registerForRemoteNotifications`,
  /// and completes when the app delegate gets the result:
  /// `application(_:didRegisterForRemoteNotificationsWithDeviceToken:)`,
  /// or else `application(_:didFailToRegisterForRemoteNotificationsWithError:)`,
  /// in which case this throws.
  /// See docs:
  ///   https://developer.apple.com/documentation/uikit/uiapplication/registerforremotenotifications()
  ///
  /// Not implemented on Android.
  @async
  Uint8List iosRegisterApns();
}

/// An event stream that emits a notification payload
/// when a notification is tapped.
///
/// On iOS, emits [IosNotificationTapEvent] when
/// `userNotificationCenter(_:didReceive:withCompletionHandler:)` gets
/// called, indicating that the user has tapped on a notification. The
/// emitted event carries a payload which will be the raw APNs data
/// dictionary from the `UNNotificationResponse` passed to that method.
///
/// On Android, emits [AndroidNotificationTapEvent] when the initial launch
/// intent (`MainActivity.intent`) or the intent received via
/// `MainActivity.onNewIntent` is an ACTION_VIEW intent and the associated
/// data URL has the "zulip" scheme, and "notification" authority. The
/// emitted event will carry the intent data URL.
@EventChannelApi()
abstract class NotificationEventChannelApi {
  NotificationTapEvent notificationTapEvents();
}
