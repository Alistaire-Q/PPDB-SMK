import 'package:ppdb_smk/core/constants/app_constants.dart';

/// Model data user (profil pengguna)
class AppUser {
  final String id;
  final String email;
  final String? namaLengkap;
  final UserRole role;
  final String? avatarUrl;
  final String? noHp;
  final DateTime? createdAt;

  const AppUser({
    required this.id,
    required this.email,
    this.namaLengkap,
    this.role = UserRole.calonSiswa,
    this.avatarUrl,
    this.noHp,
    this.createdAt,
  });

  bool get isAdmin => role == UserRole.admin || role == UserRole.kepalaSekolah;
  bool get isOperator => role == UserRole.operator;
  bool get isCalonSiswa => role == UserRole.calonSiswa;

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as String,
      email: json['email'] as String,
      namaLengkap: json['nama_lengkap'] as String?,
      role: UserRole.values.firstWhere(
        (e) => e.name == json['role'],
        orElse: () => UserRole.calonSiswa,
      ),
      avatarUrl: json['avatar_url'] as String?,
      noHp: json['no_hp'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'nama_lengkap': namaLengkap,
      'role': role.name,
      'avatar_url': avatarUrl,
      'no_hp': noHp,
    };
  }
}
