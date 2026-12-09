import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';

/// Service utama untuk koneksi Supabase
class SupabaseService {
  static SupabaseClient get client => Supabase.instance.client;

  /// Initialize Supabase
  static Future<void> initialize() async {
    final url = AppConstants.supabaseUrl.trim();
    final anonKey = AppConstants.supabaseAnonKey.trim();
    validateConfiguration(
      url: url,
      anonKey: anonKey,
    );
    await Supabase.initialize(
      url: url,
      publishableKey: anonKey,
    );
  }

  static void validateConfiguration({
    required String url,
    required String anonKey,
  }) {
    final parsedUrl = Uri.tryParse(url.trim());
    final isHttps = parsedUrl?.scheme == 'https';
    final isLoopbackHost = parsedUrl?.host == 'localhost' ||
        parsedUrl?.host == '127.0.0.1' ||
        parsedUrl?.host == '::1';
    final isLocalHttp = parsedUrl?.scheme == 'http' && isLoopbackHost;
    if (parsedUrl == null ||
        !parsedUrl.hasAuthority ||
        !(isHttps == true || isLocalHttp == true) ||
        parsedUrl.host.isEmpty) {
      throw StateError(
        'Supabase URL belum dikonfigurasi atau tidak valid. Gunakan HTTPS '
        '(HTTP hanya untuk localhost), lalu jalankan aplikasi dengan '
        '--dart-define=SUPABASE_URL=<url> dan '
        '--dart-define=SUPABASE_ANON_KEY=<publishable-key>.',
      );
    }
    if (anonKey.trim().isEmpty) {
      throw StateError(
        'Supabase anon key belum dikonfigurasi. Jalankan aplikasi dengan '
        '--dart-define=SUPABASE_ANON_KEY=<anon-key>.',
      );
    }
  }

  /// Get current authenticated user
  static User? get currentUser {
    try {
      return client.auth.currentUser;
    } catch (_) {
      // Klien belum siap (mis. saat mode demo/offline).
      return null;
    }
  }

  /// Check if user is authenticated
  static bool get isAuthenticated => currentUser != null;

  /// Auth state changes stream
  static Stream<AuthState> get authStateChanges =>
      client.auth.onAuthStateChange;

  // ============================================================
  // AUTH METHODS
  // ============================================================

  /// Sign up with email and password
  static Future<AuthResponse> signUp({
    required String email,
    required String password,
    Map<String, dynamic>? data,
  }) async {
    return await client.auth.signUp(
      email: email,
      password: password,
      data: data,
    );
  }

  /// Sign in with email and password
  static Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  /// Sign out
  static Future<void> signOut() async {
    await client.auth.signOut();
  }

  /// Reset password
  static Future<void> resetPassword(String email) async {
    await client.auth.resetPasswordForEmail(email);
  }

  // ============================================================
  // DATABASE METHODS
  // ============================================================

  /// Get all records from a table
  static Future<List<Map<String, dynamic>>> getAll(
    String table, {
    String? orderBy,
    bool ascending = true,
    int? limit,
    int? offset,
  }) async {
    PostgrestTransformBuilder<PostgrestList> query =
        client.from(table).select();

    if (orderBy != null) {
      query = query.order(orderBy, ascending: ascending);
    }

    if (limit != null) {
      query = query.limit(limit);
    }

    if (offset != null) {
      query =
          query.range(offset, offset + (limit ?? AppConstants.pageSize) - 1);
    }

    return await query;
  }

  /// Get a single record by ID
  static Future<Map<String, dynamic>?> getById(
    String table,
    String id,
  ) async {
    final response =
        await client.from(table).select().eq('id', id).maybeSingle();
    return response;
  }

  /// Insert a new record
  static Future<Map<String, dynamic>> insert(
    String table,
    Map<String, dynamic> data,
  ) async {
    final response = await client.from(table).insert(data).select().single();
    return response;
  }

  /// Update a record
  static Future<Map<String, dynamic>> update(
    String table,
    String id,
    Map<String, dynamic> data,
  ) async {
    final response =
        await client.from(table).update(data).eq('id', id).select().single();
    return response;
  }

  /// Delete a record
  static Future<void> delete(String table, String id) async {
    await client.from(table).delete().eq('id', id);
  }

  /// Count records in a table
  static Future<int> count(
    String table, {
    Map<String, dynamic>? filters,
  }) async {
    var query = client.from(table).select('id');

    if (filters != null) {
      for (final entry in filters.entries) {
        query = query.eq(entry.key, entry.value);
      }
    }

    final response = await query;
    return (response as List).length;
  }

  // ============================================================
  // STORAGE METHODS
  // ============================================================

  /// Upload bytes ke Supabase Storage dan kembalikan path (bukan URL).
  ///
  /// Untuk bucket privat (dokumen-pendaftar), gunakan [createSignedUrl].
  static Future<String> uploadBytes({
    required String bucket,
    required String path,
    required Uint8List bytes,
    String? contentType,
  }) async {
    await client.storage.from(bucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: contentType,
            upsert: true,
          ),
        );
    return path;
  }

  /// Upload file dan kembalikan URL publik (untuk bucket publik seperti foto).
  static Future<String> uploadFile({
    required String bucket,
    required String path,
    required Uint8List fileBytes,
    String? contentType,
  }) async {
    await uploadBytes(
      bucket: bucket,
      path: path,
      bytes: fileBytes,
      contentType: contentType,
    );
    return client.storage.from(bucket).getPublicUrl(path);
  }

  /// URL sementara untuk bucket privat.
  static Future<String> createSignedUrl({
    required String bucket,
    required String path,
    int expiresInSeconds = 3600,
  }) async {
    return client.storage.from(bucket).createSignedUrl(path, expiresInSeconds);
  }

  /// Memanggil Edge Function.
  static Future<FunctionResponse> invokeFunction(
    String name, {
    Map<String, dynamic>? body,
  }) async {
    return client.functions.invoke(name, body: body);
  }

  /// Memanggil RPC PostgreSQL.
  static Future<dynamic> rpc(
    String function, {
    Map<String, dynamic>? params,
  }) async {
    return client.rpc(function, params: params);
  }

  /// Delete a file from Storage
  static Future<void> deleteFile({
    required String bucket,
    required String path,
  }) async {
    await client.storage.from(bucket).remove([path]);
  }

  /// Get public URL of a file
  static String getFileUrl({
    required String bucket,
    required String path,
  }) {
    return client.storage.from(bucket).getPublicUrl(path);
  }

  // ============================================================
  // REALTIME METHODS
  // ============================================================

  /// Subscribe to changes on a table
  static RealtimeChannel subscribeToTable(
    String table, {
    required void Function(Map<String, dynamic> payload) onInsert,
    void Function(Map<String, dynamic> payload)? onUpdate,
    void Function(Map<String, dynamic> payload)? onDelete,
  }) {
    return client
        .channel('public:$table')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: table,
          callback: (payload) => onInsert(payload.newRecord),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: table,
          callback: (payload) {
            if (onUpdate != null) onUpdate(payload.newRecord);
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.delete,
          schema: 'public',
          table: table,
          callback: (payload) {
            if (onDelete != null) onDelete(payload.oldRecord);
          },
        )
        .subscribe();
  }
}
