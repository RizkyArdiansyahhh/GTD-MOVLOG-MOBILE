import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/assignments/presentation/screens/assignment_list_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/notifications/presentation/providers/notification_providers.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import 'gtd_bottom_nav_bar.dart';

/// Main Application Navigation Shell wrapping primary feature screens:
/// 0: Home ([DashboardScreen])
/// 1: Tugas Aktif ([AssignmentListScreen])
/// 2: Riwayat Tugas ([AssignmentListScreen])
/// 3: Profil ([ProfileScreen])
class MainNavigationShell extends ConsumerStatefulWidget {
  const MainNavigationShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  ConsumerState<MainNavigationShell> createState() =>
      _MainNavigationShellState();
}

class _MainNavigationShellState extends ConsumerState<MainNavigationShell>
    with WidgetsBindingObserver {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _currentIndex = _clampIndex(widget.initialIndex);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(unreadNotificationCountProvider.notifier).refreshIfStale();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(unreadNotificationCountProvider.notifier).refreshIfStale();
    }
  }

  @override
  void didUpdateWidget(covariant MainNavigationShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialIndex != widget.initialIndex) {
      _currentIndex = _clampIndex(widget.initialIndex);
    }
  }

  int _clampIndex(int idx) => idx.clamp(0, 3);

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = _clampIndex(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          DashboardScreen(),
          AssignmentListScreen(mode: AssignmentListMode.active),
          AssignmentListScreen(mode: AssignmentListMode.history),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: GtdBottomNavBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
      ),
    );
  }
}
