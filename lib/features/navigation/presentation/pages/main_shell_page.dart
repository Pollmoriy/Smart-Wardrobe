import 'package:flutter/material.dart';
import 'package:mm/core/theme/app_theme.dart';
import 'package:mm/features/navigation/presentation/widgets/bow_bottom_nav.dart';
import 'package:mm/features/wardrobe/presentation/pages/closet_page.dart';

class MainShellPage extends StatefulWidget {
  const MainShellPage({super.key});

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage> {
  int _index = 0;

  static const _items = [
    BowNavItem(icon: Icons.checkroom_rounded, label: 'Closet'),
    BowNavItem(icon: Icons.auto_awesome_rounded, label: 'Outfits'),
    BowNavItem(icon: Icons.camera_alt_rounded, label: 'Try-On'),
    BowNavItem(icon: Icons.history_rounded, label: 'History'),
    BowNavItem(icon: Icons.person_rounded, label: 'Profile'),
  ];

  // Placeholder screens — we'll replace these one by one as we build each section
  static const _pages = [
    ClosetPage(),
    _PlaceholderPage(title: 'Outfits'),
    _PlaceholderPage(title: 'Try-On'),
    _PlaceholderPage(title: 'History'),
    _PlaceholderPage(title: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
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
      bottomNavigationBar: BowBottomNav(
        currentIndex: _index,
        items: _items,
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }
}

class _PlaceholderPage extends StatelessWidget {
  final String title;
  const _PlaceholderPage({required this.title});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Text(title, style: Theme.of(context).textTheme.displaySmall),
      ),
    );
  }
}