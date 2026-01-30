import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DatabaseHealthCheck {
  static bool _hasChecked = false;
  static bool _productsTableExists = false;

  static Future<bool> checkProductsTable() async {
    if (_hasChecked) {
      return _productsTableExists;
    }

    try {
      await Supabase.instance.client.from('products').select('id').limit(1);

      _productsTableExists = true;
      _hasChecked = true;
      return true;
    } catch (e) {
      debugPrint('Products table check failed: $e');
      _productsTableExists = false;
      _hasChecked = true;
      return false;
    }
  }

  static void reset() {
    _hasChecked = false;
    _productsTableExists = false;
  }

  static Widget buildWarningBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red[100],
        border: Border.all(color: Colors.red, width: 2),
      ),
      child: Column(
        children: [
          const Icon(Icons.error, color: Colors.red, size: 40),
          const SizedBox(height: 8),
          const Text(
            '⚠️ DATABASE NOT SET UP',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.red,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Products table is missing!\nYou MUST run SQL in Supabase Dashboard.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pushNamed(context, '/database-setup');
            },
            icon: const Icon(Icons.build),
            label: const Text('FIX NOW - Get SQL Script'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}
