import 'package:flutter_test/flutter_test.dart';
import 'package:ppdb_smk/core/services/supabase_service.dart';

void main() {
  group('SupabaseService.validateConfiguration', () {
    test('rejects missing project URL and anon key', () {
      expect(
        () => SupabaseService.validateConfiguration(url: '', anonKey: ''),
        throwsA(isA<StateError>()),
      );
    });

    test('rejects a URL without a supported scheme', () {
      expect(
        () => SupabaseService.validateConfiguration(
          url: 'project.supabase.co',
          anonKey: 'anon-key',
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('rejects insecure URLs outside loopback', () {
      expect(
        () => SupabaseService.validateConfiguration(
          url: 'http://project.supabase.co',
          anonKey: 'anon-key',
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('accepts a local HTTP project', () {
      expect(
        () => SupabaseService.validateConfiguration(
          url: 'http://127.0.0.1:54321',
          anonKey: 'anon-key',
        ),
        returnsNormally,
      );
    });

    test('accepts a configured HTTPS project', () {
      expect(
        () => SupabaseService.validateConfiguration(
          url: 'https://project.supabase.co',
          anonKey: 'anon-key',
        ),
        returnsNormally,
      );
    });
  });
}
