import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/core/services/notifikasi_service.dart';
import 'package:ppdb_smk/shared/widgets/empty_state.dart';

class NotifikasiScreen extends ConsumerStatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  ConsumerState<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends ConsumerState<NotifikasiScreen> {
  final _markingIds = <String>{};
  bool _markingAll = false;

  @override
  Widget build(BuildContext context) {
    final notificationsAsync = ref.watch(notifikasiProvider);
    final unreadCount = ref.watch(notifikasiUnreadProvider).valueOrNull ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.lime,
              disabledForegroundColor: AppColors.onInkMuted,
            ),
            onPressed: unreadCount == 0 || _markingAll ? null : _markAllRead,
            child: _markingAll
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.lime,
                    ),
                  )
                : const Text('Baca semua'),
          ),
        ],
      ),
      body: notificationsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.wifi_off,
          title: 'Gagal memuat notifikasi',
          subtitle: error.toString(),
          actionLabel: 'Coba Lagi',
          onAction: () => ref.invalidate(notifikasiProvider),
        ),
        data: (notifications) {
          if (notifications.isEmpty) {
            return const EmptyState(
              icon: Icons.notifications_none,
              title: 'Belum ada notifikasi',
              subtitle: 'Informasi terkait pendaftaran akan muncul di sini.',
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(notifikasiProvider);
              ref.invalidate(notifikasiUnreadProvider);
              await ref.read(notifikasiProvider.future);
            },
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              itemCount: notifications.length,
              separatorBuilder: (_, __) => const SizedBox(height: 4),
              itemBuilder: (context, index) {
                final notification = notifications[index];
                return _notificationTile(notification);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _notificationTile(Map<String, dynamic> notification) {
    final id = notification['id'] as String?;
    final isRead = notification['is_read'] as bool? ?? false;
    final title = notification['title'] as String? ?? 'Notifikasi';
    final body = notification['body'] as String? ?? '';
    final createdAt = notification['created_at'] is String
        ? DateTime.tryParse(notification['created_at'] as String)
        : null;

    return Card(
      margin: EdgeInsets.zero,
      color: isRead ? null : AppColors.primary.withOpacity(0.06),
      child: ListTile(
        leading: Icon(
          isRead ? Icons.notifications_none : Icons.notifications_active,
          color: isRead ? AppColors.textHint : AppColors.primary,
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isRead ? FontWeight.w500 : FontWeight.w700,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(body, style: const TextStyle(fontSize: 12, height: 1.4)),
              if (createdAt != null) ...[
                const SizedBox(height: 6),
                Text(
                  DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(createdAt),
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textHint,
                  ),
                ),
              ],
            ],
          ),
        ),
        trailing: !isRead
            ? IconButton(
                tooltip: 'Tandai sudah dibaca',
                onPressed: id == null || _markingIds.contains(id)
                    ? null
                    : () => _markRead(id),
                icon: _markingIds.contains(id)
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.done, size: 20),
              )
            : null,
        onTap: !isRead && id != null ? () => _markRead(id) : null,
      ),
    );
  }

  Future<void> _markRead(String id) async {
    if (_markingIds.contains(id)) return;
    setState(() => _markingIds.add(id));
    try {
      await NotifikasiService.markRead(id);
      ref.invalidate(notifikasiProvider);
      ref.invalidate(notifikasiUnreadProvider);
    } catch (error) {
      if (mounted) _showError('Gagal memperbarui notifikasi: $error');
    } finally {
      if (mounted) setState(() => _markingIds.remove(id));
    }
  }

  Future<void> _markAllRead() async {
    setState(() => _markingAll = true);
    try {
      await NotifikasiService.markAllRead();
      ref.invalidate(notifikasiProvider);
      ref.invalidate(notifikasiUnreadProvider);
    } catch (error) {
      if (mounted) _showError('Gagal memperbarui notifikasi: $error');
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }
}
