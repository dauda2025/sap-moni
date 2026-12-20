import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatters.dart';
import '../providers.dart';
import '../widgets/common_widgets.dart';

/// Notifications list.
class NotificationsScreen extends ConsumerWidget {
  /// Creates the notifications screen.
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppState state = ref.watch(appControllerProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: <Widget>[
          if (state.unreadCount > 0)
            TextButton(
              onPressed: () => ref.read(appControllerProvider.notifier).markAllRead(),
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: state.notifications.isEmpty
          ? const EmptyState(icon: Icons.notifications_off_outlined, title: 'No notifications', message: 'Mission alerts, proof results and payout updates will appear here.')
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: state.notifications.length,
              separatorBuilder: (BuildContext context, int index) => const SizedBox(height: 10),
              itemBuilder: (BuildContext context, int index) {
                final notification = state.notifications[index];
                return Card(
                  color: notification.isRead ? Colors.white : const Color(0xFFE8F5E9),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(color: const Color(0xFF0B7A3E).withValues(alpha: 0.12), shape: BoxShape.circle),
                          child: const Icon(Icons.notifications_active_outlined, color: Color(0xFF064E2A), size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Expanded(child: Text(notification.title, style: const TextStyle(fontWeight: FontWeight.w800))),
                                  Text(SapMoney.relative(notification.date), style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(notification.body, style: TextStyle(color: Colors.grey.shade800, height: 1.4)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
