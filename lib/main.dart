import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';

enum NotificationType { alert, reminder, promotion, update, unknown }

class NotificationVisuals {
  NotificationVisuals({
    required this.title,
    required this.icon,
    required this.color,
  });

  final String title;
  final IconData icon;
  final Color color;
}

NotificationType _parseNotificationType(RemoteMessage message) {
  final rawType = (message.data['type'] ??
          message.notification?.android?.channelId ??
          message.notification?.title ??
          '')
      .toString()
      .toLowerCase();

  switch (rawType) {
    case 'alert':
      return NotificationType.alert;
    case 'reminder':
      return NotificationType.reminder;
    case 'promotion':
      return NotificationType.promotion;
    case 'update':
      return NotificationType.update;
    default:
      return NotificationType.unknown;
  }
}

NotificationVisuals _buildVisuals(NotificationType type) {
  switch (type) {
    case NotificationType.alert:
      return NotificationVisuals(
        title: 'Important Alert',
        icon: Icons.warning_rounded,
        color: Colors.red.shade600,
      );
    case NotificationType.reminder:
      return NotificationVisuals(
        title: 'Reminder',
        icon: Icons.alarm_rounded,
        color: Colors.blue.shade600,
      );
    case NotificationType.promotion:
      return NotificationVisuals(
        title: 'Special Offer',
        icon: Icons.local_offer_rounded,
        color: Colors.green.shade600,
      );
    case NotificationType.update:
      return NotificationVisuals(
        title: 'Update Available',
        icon: Icons.system_update_alt_rounded,
        color: Colors.orange.shade600,
      );
    case NotificationType.unknown:
    default:
      return NotificationVisuals(
        title: 'Notification',
        icon: Icons.notifications_rounded,
        color: Colors.grey.shade700,
      );
  }
}

Future<void> _messageHandler(RemoteMessage message) async {
  final type = _parseNotificationType(message);
  final content =
      message.notification?.body ?? message.data['body'] ?? 'You have a notice.';
  debugPrint(
      'Background message (${type.name}): ${message.messageId} -> $content');
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  FirebaseMessaging.onBackgroundMessage(_messageHandler);
  runApp(MessagingTutorial());
}

class MessagingTutorial extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Firebase Messaging',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: MyHomePage(title: 'Firebase Messaging'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  MyHomePage({Key? key, this.title}) : super(key: key);

  final String? title;

  @override
  _MyHomePageState createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  late FirebaseMessaging messaging;
  String? notificationText;

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final type = _parseNotificationType(message);
    final visuals = _buildVisuals(type);
    final content =
        message.notification?.body ?? message.data['body'] ?? 'No details.';

    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: visuals.color.withOpacity(0.15),
          title: Row(
            children: [
              Icon(
                visuals.icon,
                color: visuals.color,
              ),
              const SizedBox(width: 8),
              Text(
                visuals.title,
                style: TextStyle(color: visuals.color),
              ),
            ],
          ),
          content: Text(content),
          actions: [
            TextButton(
              child: Text(
                'Dismiss',
                style: TextStyle(color: visuals.color),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
          ],
        );
      },
    );
  }

  void _handleMessageInteraction(RemoteMessage message) {
    final type = _parseNotificationType(message);
    debugPrint('Notification tapped with type ${type.name}');
    setState(() {
      notificationText =
          'Last opened notification type: ${type.name.toUpperCase()}';
    });
  }
  @override
  void initState() {
    super.initState();
    messaging = FirebaseMessaging.instance;
    messaging.subscribeToTopic("messaging");
    messaging.getToken().then((value) {
      print(value);
    });
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageInteraction);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title!),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Messaging Tutorial'),
            if (notificationText != null) ...[
              const SizedBox(height: 12),
              Text(notificationText!),
            ],
          ],
        ),
      ),
    );
  }
}