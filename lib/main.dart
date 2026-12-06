import 'package:material_ui/material_ui.dart';
import 'screens/auth/login_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/notification_popup_host.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() {
  runApp(const FixTrackApp());
}

class FixTrackApp extends StatelessWidget {
  const FixTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FixTrack',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      navigatorKey: navigatorKey,
      // Shows the notification pop-up banner on top of every screen.
      builder: (context, child) =>
          NotificationPopupHost(navigatorKey: navigatorKey, child: child),
      home: const LoginScreen(),
    );
  }
}