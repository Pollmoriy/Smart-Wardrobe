import 'package:flutter/material.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/navigation/presentation/widgets/glass_bottom_nav.dart';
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
        bottomNavigationBar: keyboardOpen
            ? null
            : GlassBottomNav(
          currentIndex: _index,
          items: _items,
          onTap: (i) => setState(() => _index = i),
        ),
      ),
    );
  }
}