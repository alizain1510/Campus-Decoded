import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../firebase_options.dart';

// Runs when a notification arrives while the app is closed or in the
// background. Android shows the notification by itself, so we only need
// to make sure Firebase is started. It must be a top-level function.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

// Talks to Firebase Cloud Messaging (push notifications).
class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  // Every phone joins this topic, so one message from the Firebase
  // console (target: Topic "all_students") reaches all students.
  static const String topic = 'all_students';

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  bool _started = false;

  // What to do with this phone's FCM ID (set by HomeController)
  void Function(String fid)? _onRegistered;

  // Asks for permission, joins the topic and registers this phone.
  // [onRegistered] receives this phone's own FCM ID.
  Future<void> init({required void Function(String fid) onRegistered}) async {
    _onRegistered = onRegistered;

    // Asks "Allow notifications?" (needed on Android 13 and newer)
    final settings = await _messaging.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      return; // user said no, nothing else to do
    }

    await _messaging.subscribeToTopic(topic);

    // Only add the listener once (Home can open more than once)
    if (!_started) {
      _started = true;
      _messaging.onRegistered.listen((fid) => _onRegistered?.call(fid));
    }

    await _messaging.register();
  }

  // Notifications that arrive while the app is open. Android does not show
  // these by itself, so the Home screen shows them in a SnackBar.
  Stream<RemoteMessage> get foregroundMessages => FirebaseMessaging.onMessage;
}
