import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/models/dokumen.dart';
import 'package:ppdb_smk/core/services/demo_data.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/supabase_service.dart';

/// Upload, baca, dan verifikasi dokumen persyaratan.
class DokumenService {
  static const _table = 'dokumen';

  static Future<List<Dokumen>> getByPendaftar(String pendaftarId) async {
    if (DemoSession.isActive) {
      return DemoData.dokumen
          .where((item) => item.pendaftarId == pendaftarId)
          .toList();
    }

    final data = await SupabaseService.client
        .from(_table)
        .select()
        .eq('pendaftar_id', pendaftarId)
        .order('uploaded_at', ascending: true);
    return data.map(Dokumen.fromJson).toList();
  }

  /// Pilih file dari galeri/kamera atau file picker, lalu upload.
  ///
  /// Mengembalikan `null` jika pengguna membatalkan pemilihan.
  static Future<Dokumen?> pickAndUpload({
    required String pendaftarId,
    required JenisDokumen jenis,
  }) async {
    if (!DemoSession.isActive) {
      final user = SupabaseService.currentUser;
      if (user == null) throw Exception('Sesi login tidak ditemukan');
    }

    Uint8List? bytes;
    String? fileName;
    String? mimeType;

    if (jenis == JenisDokumen.foto) {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return null;
      bytes = await picked.readAsBytes();
      fileName = picked.name;
      mimeType = picked.mimeType ?? _mimeFromName(picked.name);
    } else {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return null;

      final file = result.files.first;
      fileName = file.name;
      mimeType = _mimeFromName(file.name);
      if (file.bytes != null) {
        bytes = file.bytes;
      } else if (file.path != null) {
        bytes = await File(file.path!).readAsBytes();
      }
    }

    if (bytes == null || bytes.isEmpty) {
      throw Exception('File tidak dapat dibaca');
    }
    if (bytes.length > AppConstants.maxFileSize) {
      throw Exception('Ukuran file maksimal 5 MB');
    }

    return uploadBytes(
      pendaftarId: pendaftarId,
      jenis: jenis,
      bytes: bytes,
      fileName: fileName,
      mimeType: mimeType,
    );
  }

  /// Upload bytes yang sudah tersedia (mis. dari kamera kustom).
  static Future<Dokumen> uploadBytes({
    required String pendaftarId,
    required JenisDokumen jenis,
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  }) async {
    if (DemoSession.isActive) {
      final dokumen = Dokumen(
        id: 'demo-dok-${jenis.name}',
        pendaftarId: pendaftarId,
        jenisDokumen: jenis,
        filePath: 'demo/${jenis.name}_${DateTime.now().millisecondsSinceEpoch}',
        fileName: fileName,
        fileSize: bytes.length,
        statusVerifikasi: StatusVerifikasi.menunggu,
        uploadedAt: DateTime.now(),
      );
      DemoData.dokumen
        ..removeWhere((item) => item.jenisDokumen == jenis)
        ..add(dokumen);
      return dokumen;
    }

    final user = SupabaseService.currentUser;
    if (user == null) throw Exception('Sesi login tidak ditemukan');

    final isFoto = jenis == JenisDokumen.foto;
    final bucket =
        isFoto ? AppConstants.bucketFoto : AppConstants.bucketDokumen;
    final extension = _extensionOf(fileName);
    final path =
        '${user.id}/${jenis.name}_${DateTime.now().millisecondsSinceEpoch}.$extension';

    await SupabaseService.uploadBytes(
      bucket: bucket,
      path: path,
      bytes: bytes,
      contentType: mimeType,
    );

    final row = await SupabaseService.client
        .from(_table)
        .upsert({
          'pendaftar_id': pendaftarId,
          'jenis_dokumen': jenis.name,
          'file_path': path,
          'file_name': fileName,
          'file_size': bytes.length,
          'mime_type': mimeType,
          'status_verifikasi': StatusVerifikasi.menunggu.name,
          'catatan': null,
        }, onConflict: 'pendaftar_id,jenis_dokumen')
        .select()
        .single();

    if (isFoto) {
      final publicUrl =
          SupabaseService.client.storage.from(bucket).getPublicUrl(path);
      await SupabaseService.client
          .from('pendaftar')
          .update({'foto_url': publicUrl}).eq('id', pendaftarId);
    }

    return Dokumen.fromJson(row);
  }

  static Future<String> signedUrl(Dokumen dokumen) async {
    if (DemoSession.isActive) {
      throw Exception('Pratinjau berkas tidak tersedia pada mode demo.');
    }

    final bucket = dokumen.jenisDokumen == JenisDokumen.foto
        ? AppConstants.bucketFoto
        : AppConstants.bucketDokumen;
    return SupabaseService.createSignedUrl(
      bucket: bucket,
      path: dokumen.filePath,
    );
  }

  static Future<String> signedUrlByPath({
    required String path,
    required bool isFoto,
  }) async {
    if (DemoSession.isActive) {
      throw Exception('Pratinjau berkas tidak tersedia pada mode demo.');
    }

    return SupabaseService.createSignedUrl(
      bucket: isFoto ? AppConstants.bucketFoto : AppConstants.bucketDokumen,
      path: path,
    );
  }

  static Future<void> verifikasi(
    String dokumenId, {
    required StatusVerifikasi status,
    String? catatan,
  }) async {
    if (DemoSession.isActive) {
      final index = DemoData.dokumen.indexWhere((item) => item.id == dokumenId);
      if (index >= 0) {
        final item = DemoData.dokumen[index];
        DemoData.dokumen[index] = Dokumen(
          id: item.id,
          pendaftarId: item.pendaftarId,
          jenisDokumen: item.jenisDokumen,
          filePath: item.filePath,
          fileName: item.fileName,
          fileSize: item.fileSize,
          statusVerifikasi: status,
          catatan: catatan,
          uploadedAt: item.uploadedAt,
          verifiedAt: DateTime.now(),
        );
      }
      return;
    }

    await SupabaseService.client.from(_table).update({
      'status_verifikasi': status.name,
      'catatan': catatan,
      'verified_at': DateTime.now().toIso8601String(),
      'verified_by': SupabaseService.currentUser?.id,
    }).eq('id', dokumenId);
  }

  static Future<void> delete(Dokumen dokumen) async {
    if (DemoSession.isActive) {
      DemoData.dokumen.removeWhere((item) => item.id == dokumen.id);
      return;
    }

    final bucket = dokumen.jenisDokumen == JenisDokumen.foto
        ? AppConstants.bucketFoto
        : AppConstants.bucketDokumen;
    await SupabaseService.deleteFile(bucket: bucket, path: dokumen.filePath);
    if (dokumen.id != null) {
      await SupabaseService.client.from(_table).delete().eq('id', dokumen.id!);
    }
  }

  static String _mimeFromName(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
      return 'image/jpeg';
    }
    return 'application/octet-stream';
  }

  static String _extensionOf(String name) {
    final parts = name.split('.');
    if (parts.length < 2) return 'pdf';
    final ext = parts.last.toLowerCase();
    return ['pdf', 'jpg', 'jpeg', 'png'].contains(ext) ? ext : 'pdf';
  }
}
