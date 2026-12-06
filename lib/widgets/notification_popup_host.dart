import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../models/app_notification.dart';
import '../screens/shared/notifications_screen.dart';
import '../services/app_service.dart';
import '../theme/app_colors.dart';
import 'common_widgets.dart';

/// Wraps the whole app and shows a banner that slides down from the top
/// whenever a new notification arrives. Tap it to open the notifications,
/// or swipe it up to dismiss it.
class NotificationPopupHost extends StatefulWidget {
  final Widget? child;
  final GlobalKey<NavigatorState> navigatorKey;

  const NotificationPopupHost({
    super.key,
    required this.child,
    required this.navigatorKey,
  });

  @override
  State<NotificationPopupHost> createState() => _NotificationPopupHostState();
}

class _NotificationPopupHostState extends State<NotificationPopupHost>
    with WidgetsBindingObserver {
  StreamSubscription<AppNotification>? _subscription;
  final List<AppNotification> _queue = [];
  AppNotification? _current;
  bool _visible = false;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _subscription = AppService.instance.popups.listen(_enqueue);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _subscription?.cancel();
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Check straight away when the user comes back to the app.
    if (state == AppLifecycleState.resumed) {
      AppService.instance.pollNotifications();
    }
  }

  void _enqueue(AppNotification n) {
    _queue.add(n);
    if (_current == null) _showNext();
  }

  void _showNext() {
    if (!mounted) return;
    if (_queue.isEmpty) {
      setState(() => _current = null);
      return;
    }
    setState(() {
      _current = _queue.removeAt(0);
      _visible = false;
    });
    // Show on the next frame so the slide-in animation plays.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _current != null) setState(() => _visible = true);
    });
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 5), _hide);
  }

  void _hide() {
    _hideTimer?.cancel();
    if (!mounted) return;
    setState(() => _visible = false);
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() => _current = null);
      _showNext();
    });
  }

  void _open() {
    final notification = _current;
    _hide();
    if (notification != null && notification.id != 'summary') {
      AppService.instance.markRead(notification);
    }
    widget.navigatorKey.currentState?.push(
      MaterialPageRoute(
          builder: (_) => const NotificationsScreen(showBack: true)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final n = _current;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (widget.child != null) widget.child!,
        if (n != null)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: AnimatedSlide(
                offset: _visible ? Offset.zero : const Offset(0, -1.6),
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                child: AnimatedOpacity(
                  opacity: _visible ? 1 : 0,
                  duration: const Duration(milliseconds: 250),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                    child: Material(
                      color: Colors.transparent,
                      child: GestureDetector(
                        onTap: _open,
                        onVerticalDragEnd: (details) {
                          if ((details.primaryVelocity ?? 0) < 0) _hide();
                        },
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x33000000),
                                blurRadius: 16,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                    Icons.notifications_active_rounded,
                                    color: Colors.white,
                                    size: 22),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Expanded(
                                          child: Text('FixTrack',
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.primary)),
                                        ),
                                        Text(timeAgo(n.time),
                                            style: const TextStyle(
                                                fontSize: 11,
                                                color: AppColors.textMuted)),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(n.title,
                                        style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textDark)),
                                    const SizedBox(height: 2),
                                    Text(n.message,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 13,
                                            color: AppColors.textMuted)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}