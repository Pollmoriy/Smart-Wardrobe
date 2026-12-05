import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/messages/data/messages_data_source.dart';
import 'package:mm/features/navigation/presentation/widgets/glass_bottom_nav.dart';
import 'package:mm/features/notifications/data/notifications_data_source.dart';
import 'package:mm/features/notifications/presentation/widgets/in_app_alert_host.dart';
import 'package:mm/features/wardrobe/presentation/pages/closet_page.dart';
import 'package:mm/features/calendar/presentation/pages/calendar_page.dart';
import 'package:mm/features/outfits/presentation/pages/outfits_page.dart';
import 'package:mm/features/profile/presentation/pages/profile_page.dart';
import 'package:mm/features/community/presentation/pages/community_page.dart';

class MainShellPage extends StatefulWidget {
  const MainShellPage({super.key});

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage> {
  int _index = 0;

  final _client = Supabase.instance.client;
  late final Stream<int> _notifUnread =
  NotificationsDataSource(client: _client).watchUnreadCount();
  late final Stream<int> _messageUnread =
  MessagesDataSource(client: _client).watchUnreadCount();

  static const _items = [
    GlassNavItem(
      icon: Icons.checkroom_outlined,
      activeIcon: Icons.checkroom_rounded,
      label: 'Closet',
    ),
    GlassNavItem(
      icon: Icons.auto_awesome_outlined,
      activeIcon: Icons.auto_awesome_rounded,
      label: 'Outfits',
    ),
    GlassNavItem(
      icon: Icons.explore_outlined,
      activeIcon: Icons.explore_rounded,
      label: 'Community',
    ),
    GlassNavItem(
      icon: Icons.calendar_month_outlined,
      activeIcon: Icons.calendar_month_rounded,
      label: 'Calendar',
    ),
    GlassNavItem(
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: 'Profile',
    ),
  ];

  static final _pages = [
    const ClosetPage(),
    const OutfitsPage(),
    const CommunityPage(),
    const CalendarPage(),
    const ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;

    return AuthBackdrop(
      child: InAppAlertHost(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.97, end: 1.0).animate(animation),
                child: child,
              ),
            ),
            child: KeyedSubtree(key: ValueKey(_index), child: _pages[_index]),
          ),
          // The StreamBuilders stay mounted even while the keyboard hides the bar.
          bottomNavigationBar: StreamBuilder<int>(
            stream: _notifUnread,
            initialData: 0,
            builder: (context, notif) => StreamBuilder<int>(
              stream: _messageUnread,
              initialData: 0,
              builder: (context, msgs) {
                if (keyboardOpen) return const SizedBox.shrink();
                return GlassBottomNav(
                  currentIndex: _index,
                  items: _items,
                  badges: {2: (notif.data ?? 0) + (msgs.data ?? 0)},
                  onTap: (i) => setState(() => _index = i),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}