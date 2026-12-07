import Flutter
import UIKit
import UserNotifications

@MainActor
class NotificationHostApiImpl: NotificationHostApi {
  func iosRequestAuthorization() async throws -> IosNotificationAuthorizationStatus {
    let center = UNUserNotificationCenter.current()
    _ = try await center.requestAuthorization(options: [.alert, .badge, .sound])
    let settings = await center.notificationSettings()
    return IosNotificationAuthorizationStatus(settings.authorizationStatus)
  }

  // A list, because Dart can call again before the result comes,
  // as after a hot restart; each waiting call gets that result.
  private var apnsRegistrationContinuations: [CheckedContinuation<Data, Error>] = []

  func iosRegisterApns() async throws -> FlutterStandardTypedData {
    let deviceToken = try await withCheckedThrowingContinuation { continuation in
      apnsRegistrationContinuations.append(continuation)
      UIApplication.shared.registerForRemoteNotifications()
    }
    return FlutterStandardTypedData(bytes: deviceToken)
  }

  /// To be called from the app delegate's
  /// `application(_:didRegisterForRemoteNotificationsWithDeviceToken:)`.
  func didRegisterForRemoteNotifications(deviceToken: Data) {
    let continuations = apnsRegistrationContinuations
    apnsRegistrationContinuations = []
    for continuation in continuations {
      continuation.resume(returning: deviceToken)
    }
  }

  /// To be called from the app delegate's
  /// `application(_:didFailToRegisterForRemoteNotificationsWithError:)`.
  func didFailToRegisterForRemoteNotifications(error: Error) {
    let continuations = apnsRegistrationContinuations
    apnsRegistrationContinuations = []
    for continuation in continuations {
      continuation.resume(throwing: error)
    }
  }
}

extension IosNotificationAuthorizationStatus {
  init(_ status: UNAuthorizationStatus) {
    switch status {
    case .notDetermined: self = .notDetermined
    case .denied: self = .denied
    case .authorized: self = .authorized
    case .provisional: self = .provisional
    case .ephemeral: self = .ephemeral
    @unknown default: self = .notDetermined
    }
  }
}
