// Web-only implementation using the browser's native Notification API.
// This shows a real OS-level desktop notification (like Gmail/WhatsApp Web)
// as long as the browser is running with the admin dashboard open in some
// tab — it doesn't need to be the focused tab or window. Fully free, no
// Cloud Functions / Blaze plan required.
import 'dart:html' as html;

Future<void> requestWebNotificationPermission() async {
  if (html.Notification.supported) {
    await html.Notification.requestPermission();
  }
}

void showWebNotification({required String title, required String body}) {
  if (html.Notification.supported && html.Notification.permission == 'granted') {
    html.Notification(title, body: body);
  }
}
