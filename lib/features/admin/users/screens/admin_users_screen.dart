import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/models/app_user.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/core/services/user_service.dart';
import 'package:ppdb_smk/shared/widgets/empty_state.dart';
import 'package:ppdb_smk/shared/widgets/status_badge.dart';

/// Manajemen pengguna & role (admin/kepala sekolah).
class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  final _searchController = TextEditingController();
  UserRole? _roleFilter;

  static const _filters = <(String, UserRole?)>[
    ('Semua', null),
    ('Calon Siswa', UserRole.calonSiswa),
    ('Operator', UserRole.operator),
    ('Admin', UserRole.admin),
    ('Kepala Sekolah', UserRole.kepalaSekolah),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(allUsersProvider);
    final me = ref.watch(currentProfileProvider).valueOrNull;
    final canManage = me?.isAdmin == true;

    return Column(
      children: [
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Cari nama atau email...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        ),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _filters.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (context, index) {
                    final filter = _filters[index];
                    return ChoiceChip(
                      label: Text(
                        filter.$1,
                        style: const TextStyle(fontSize: 11),
                      ),
                      selected: _roleFilter == filter.$2,
                      onSelected: (_) =>
                          setState(() => _roleFilter = filter.$2),
                      selectedColor: AppColors.primary.withOpacity(0.18),
                      visualDensity: VisualDensity.compact,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        if (me != null && !canManage)
          Container(
            width: double.infinity,
            color: AppColors.warning.withOpacity(0.1),
            padding: const EdgeInsets.all(10),
            child: const Text(
              'Hanya admin/kepala sekolah yang dapat mengubah role pengguna.',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ),
        Expanded(
          child: usersAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => EmptyState(
              icon: Icons.wifi_off,
              title: 'Gagal memuat pengguna',
              subtitle: error.toString(),
              actionLabel: 'Coba Lagi',
              onAction: () => ref.invalidate(allUsersProvider),
            ),
            data: (users) {
              final search = _searchController.text.trim().toLowerCase();
              final filtered = users.where((user) {
                if (_roleFilter != null && user.role != _roleFilter) {
                  return false;
                }
                if (search.isEmpty) return true;
                return (user.namaLengkap ?? '')
                        .toLowerCase()
                        .contains(search) ||
                    user.email.toLowerCase().contains(search);
              }).toList();

              if (filtered.isEmpty) {
                return const EmptyState(
                  icon: Icons.manage_accounts_outlined,
                  title: 'Tidak ada pengguna',
                  subtitle: 'Coba ubah kata kunci atau filter role.',
                );
              }

              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(allUsersProvider);
                  await ref.read(allUsersProvider.future);
                },
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final user = filtered[index];
                    return _buildTile(context, user, me, canManage);
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTile(
    BuildContext context,
    AppUser user,
    AppUser? me,
    bool canManage,
  ) {
    final isMe = me?.id == user.id;
    Color color;
    switch (user.role) {
      case UserRole.admin:
      case UserRole.kepalaSekolah:
        color = AppColors.primary;
        break;
      case UserRole.operator:
        color = AppColors.info;
        break;
      case UserRole.calonSiswa:
        color = AppColors.success;
        break;
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: color.withOpacity(0.12),
          child: Text(
            (user.namaLengkap ?? user.email).substring(0, 1).toUpperCase(),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
        title: Text(
          user.namaLengkap ?? 'Tanpa Nama',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              user.email,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                StatusBadge(label: user.role.label, color: color),
                if (isMe) ...[
                  const SizedBox(width: 6),
                  const Text(
                    '(Anda)',
                    style: TextStyle(
                      fontSize: 9,
                      color: AppColors.textHint,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        trailing: canManage && !isMe
            ? PopupMenuButton<UserRole>(
                tooltip: 'Ubah role',
                icon: const Icon(Icons.more_vert, size: 18),
                onSelected: (role) => _changeRole(user, role),
                itemBuilder: (context) => UserRole.values
                    .where((role) => role != user.role)
                    .map(
                      (role) => PopupMenuItem(
                        value: role,
                        child: Text(
                          'Jadikan ${role.label}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    )
                    .toList(),
              )
            : user.createdAt == null
                ? null
                : Tooltip(
                    message: DateFormat('dd MMM yyyy', 'id_ID')
                        .format(user.createdAt!),
                    child: const Icon(
                      Icons.verified_user_outlined,
                      size: 16,
                      color: AppColors.textHint,
                    ),
                  ),
      ),
    );
  }

  Future<void> _changeRole(AppUser user, UserRole role) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah Role Pengguna'),
        content: Text(
          '${user.namaLengkap ?? user.email} akan dijadikan ${role.label}. '
          'Pengguna perlu login ulang agar perubahan hak akses berlaku.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ubah'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await UserService.updateRole(user.id, role);
      ref.invalidate(allUsersProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Role diubah menjadi ${role.label}.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengubah role: $error'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }
}
