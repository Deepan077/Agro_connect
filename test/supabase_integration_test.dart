import 'package:flutter_test/flutter_test.dart';
import 'package:agro_connect/core/services/supabase_service.dart';

void main() {
  group('Supabase Service Tests', () {
    test('SupabaseService can be instantiated', () {
      final service = SupabaseService();
      expect(service, isNotNull);
    });

    test('Service methods exist', () {
      final service = SupabaseService();

      // Verify that our new getUserProfile method exists
      expect(service.getUserProfile, isNotNull);
      expect(service.updateUserProfile, isNotNull);
    });
  });
}
