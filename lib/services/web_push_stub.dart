/// No-op implementation used on non-web platforms (Android/iOS use
/// flutter_local_notifications instead — see notification_service.dart).
Future<void> requestWebNotificationPermission() async {}

void showWebNotification({required String title, required String body}) {}
