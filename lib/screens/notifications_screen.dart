import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/notification_item.dart';
import '../services/api_client.dart';
import '../theme.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late Future<List<NotificationItem>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<NotificationItem>> _load() async {
    final items = await widget.api.notifications();
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  Future<void> _markRead(NotificationItem item) async {
    if (!item.isUnread) return;
    try {
      await widget.api.markNotificationRead(item.notificationId);
      setState(() => _future = _load());
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Actualiser',
            onPressed: () => setState(() => _future = _load()),
          ),
        ],
      ),
      body: FutureBuilder<List<NotificationItem>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Erreur',
              subtitle: snapshot.error.toString(),
            );
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'Aucune notification',
              subtitle: 'Vous êtes à jour !',
            );
          }

          final unreadCount = items.where((i) => i.isUnread).length;

          return Column(
            children: [
              if (unreadCount > 0)
                Container(
                  color: AppTheme.primaryLight,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text('$unreadCount non lue${unreadCount > 1 ? 's' : ''}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600)),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () async {
                          for (final item
                              in items.where((i) => i.isUnread)) {
                            await widget.api
                                .markNotificationRead(item.notificationId);
                          }
                          setState(() => _future = _load());
                        },
                        child: const Text('Tout marquer lu',
                            style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return _NotifCard(
                        item: item, onMarkRead: () => _markRead(item));
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _NotifCard extends StatelessWidget {
  const _NotifCard({required this.item, required this.onMarkRead});

  final NotificationItem item;
  final VoidCallback onMarkRead;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onMarkRead,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: item.isUnread
                    ? AppTheme.primary
                    : AppTheme.slateLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                item.isUnread
                    ? Icons.notifications_active_rounded
                    : Icons.notifications_rounded,
                size: 18,
                color: item.isUnread ? Colors.white : AppTheme.slate,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: item.isUnread
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: AppTheme.textPrimary),
                  ),
                  const SizedBox(height: 3),
                  Text(item.message,
                      style: const TextStyle(
                          fontSize: 13, color: AppTheme.textSecondary)),
                  const SizedBox(height: 6),
                  Text(
                    DateFormat('d MMM yyyy, HH:mm', 'fr')
                        .format(item.createdAt.toLocal()),
                    style: const TextStyle(
                        fontSize: 11, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
            if (item.isUnread)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(top: 4),
                decoration: const BoxDecoration(
                  color: AppTheme.primary,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
