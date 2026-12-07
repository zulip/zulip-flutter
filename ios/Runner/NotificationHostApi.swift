import UserNotifications

class NotificationHostApiImpl: NotificationHostApi {
  func iosRequestAuthorization() async throws -> IosNotificationAuthorizationStatus {
    let center = UNUserNotificationCenter.current()
    _ = try await center.requestAuthorization(options: [.alert, .badge, .sound])
    let settings = await center.notificationSettings()
    return IosNotificationAuthorizationStatus(settings.authorizationStatus)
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
