import 'package:flutter/material.dart';

import '../models/notification_item.dart';
import '../models/user_profile.dart';
import '../services/api_client.dart';
import '../theme.dart';
import 'admin_dashboard.dart';
import 'instructor_dashboard.dart';
import 'intern_dashboard.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'task_list_screen.dart';

class HomeRouter extends StatefulWidget {
  const HomeRouter({
    super.key,
    required this.profile,
    required this.api,
    required this.onSignOut,
  });

  final UserProfile profile;
  final ApiClient api;
  final VoidCallback onSignOut;

  @override
  State<HomeRouter> createState() => _HomeRouterState();
}

class _HomeRouterState extends State<HomeRouter> {
  int _index = 0;
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _loadUnread();
  }

  Future<void> _loadUnread() async {
    try {
      final items = await widget.api.notifications();
      if (mounted) {
        setState(() => _unread = items.where((n) => n.isUnread).length);
      }
    } catch (_) {}
  }

  void _onNotificationsOpened() {
    setState(() => _unread = 0);
  }

  @override
  Widget build(BuildContext context) {
    final tabs = _tabsForRole(widget.profile.role);
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: tabs.map((t) => t.body).toList(),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          final tab = tabs[i];
          if (tab.isNotifications) _onNotificationsOpened();
          setState(() => _index = i);
        },
        destinations: tabs.asMap().entries.map((e) {
          final tab = e.value;
          return NavigationDestination(
            icon: tab.isNotifications && _unread > 0
                ? Badge(label: Text('$_unread'), child: Icon(tab.icon))
                : Icon(tab.icon),
            selectedIcon: tab.isNotifications && _unread > 0
                ? Badge(label: Text('$_unread'), child: Icon(tab.activeIcon))
                : Icon(tab.activeIcon),
            label: tab.label,
          );
        }).toList(),
      ),
    );
  }

  List<_Tab> _tabsForRole(String role) {
    final p = widget.profile;
    final api = widget.api;
    final signOut = widget.onSignOut;

    final notifTab = _Tab(
      label: 'Notifications',
      icon: Icons.notifications_outlined,
      activeIcon: Icons.notifications_rounded,
      isNotifications: true,
      body: NotificationsScreen(api: api),
    );

    final profileTab = _Tab(
      label: 'Profil',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      body: ProfileScreen(profile: p, api: api, onSignOut: signOut),
    );

    switch (role) {
      case 'admin':
        return [
          _Tab(
            label: 'Tableau',
            icon: Icons.dashboard_outlined,
            activeIcon: Icons.dashboard_rounded,
            body: AdminDashboard(profile: p, api: api),
          ),
          _Tab(
            label: 'Tâches',
            icon: Icons.view_kanban_outlined,
            activeIcon: Icons.view_kanban_rounded,
            body: TaskListScreen(profile: p, api: api, title: 'Toutes les tâches'),
          ),
          notifTab,
          profileTab,
        ];

      case 'instructor':
        return [
          _Tab(
            label: 'Tableau',
            icon: Icons.dashboard_outlined,
            activeIcon: Icons.dashboard_rounded,
            body: InstructorDashboard(profile: p, api: api),
          ),
          _Tab(
            label: 'Kanban',
            icon: Icons.view_kanban_outlined,
            activeIcon: Icons.view_kanban_rounded,
            body: TaskListScreen(profile: p, api: api, title: 'Mes tâches'),
          ),
          notifTab,
          profileTab,
        ];

      default: // intern
        return [
          _Tab(
            label: 'Mes tâches',
            icon: Icons.task_outlined,
            activeIcon: Icons.task_rounded,
            body: InternDashboard(profile: p, api: api),
          ),
          notifTab,
          profileTab,
        ];
    }
  }
}

class _Tab {
  const _Tab({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.body,
    this.isNotifications = false,
  });
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final Widget body;
  final bool isNotifications;
}
