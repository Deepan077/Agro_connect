import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter/foundation.dart';

/// Offline-first local storage service for products
/// Stores products locally in Hive and syncs to Supabase when online
class LocalProductStorage {
  static const String _boxName = 'local_products';

  /// Initialize Hive storage
  static Future<void> init() async {
    if (!Hive.isBoxOpen(_boxName)) {
      await Hive.openBox(_boxName);
    }
  }

  /// Save product locally
  static Future<bool> saveProduct(Map<String, dynamic> productData) async {
    try {
      await init();
      final box = Hive.box(_boxName);

      // Generate local ID if not exists
      final String id =
          productData['id'] ?? DateTime.now().millisecondsSinceEpoch.toString();

      final product = {
        ...productData,
        'id': id,
        'created_at':
            productData['created_at'] ?? DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
        'synced': false, // Mark as not synced to server
      };

      await box.put(id, product);
      debugPrint('✅ Product saved locally: $id');
      return true;
    } catch (e) {
      debugPrint('❌ Error saving product locally: $e');
      return false;
    }
  }

  /// Get all products for a seller
  static Future<List<Map<String, dynamic>>> getProductsForSeller(
    String sellerId,
  ) async {
    try {
      await init();
      final box = Hive.box(_boxName);

      final allProducts =
          box.values
              .where((p) => p['seller_id'] == sellerId)
              .map((p) => Map<String, dynamic>.from(p as Map))
              .toList();

      debugPrint(
        '📦 Loaded ${allProducts.length} products from local storage for seller: $sellerId',
      );
      return allProducts;
    } catch (e) {
      debugPrint('❌ Error loading local products: $e');
      return [];
    }
  }

  /// Get all unsynced products
  static Future<List<Map<String, dynamic>>> getUnsyncedProducts() async {
    try {
      await init();
      final box = Hive.box(_boxName);

      final unsynced =
          box.values
              .where((p) => p['synced'] == false)
              .map((p) => Map<String, dynamic>.from(p as Map))
              .toList();

      debugPrint('🔄 Found ${unsynced.length} unsynced products');
      return unsynced;
    } catch (e) {
      debugPrint('❌ Error getting unsynced products: $e');
      return [];
    }
  }

  /// Mark product as synced
  static Future<void> markAsSynced(String productId) async {
    try {
      await init();
      final box = Hive.box(_boxName);
      final product = box.get(productId);

      if (product != null) {
        final updated = Map<String, dynamic>.from(product as Map);
        updated['synced'] = true;
        await box.put(productId, updated);
        debugPrint('✅ Product marked as synced: $productId');
      }
    } catch (e) {
      debugPrint('❌ Error marking product as synced: $e');
    }
  }

  /// Update product
  static Future<bool> updateProduct(
    String productId,
    Map<String, dynamic> updates,
  ) async {
    try {
      await init();
      final box = Hive.box(_boxName);
      final existing = box.get(productId);

      if (existing != null) {
        final updated = Map<String, dynamic>.from(existing as Map);
        updates.forEach((key, value) {
          updated[key] = value;
        });
        updated['updated_at'] = DateTime.now().toIso8601String();
        updated['synced'] = false; // Mark as needing sync

        await box.put(productId, updated);
        debugPrint('✅ Product updated locally: $productId');
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('❌ Error updating local product: $e');
      return false;
    }
  }

  /// Delete product
  static Future<bool> deleteProduct(String productId) async {
    try {
      await init();
      final box = Hive.box(_boxName);
      await box.delete(productId);
      debugPrint('✅ Product deleted locally: $productId');
      return true;
    } catch (e) {
      debugPrint('❌ Error deleting local product: $e');
      return false;
    }
  }

  /// Clear all local products (use with caution)
  static Future<void> clearAll() async {
    try {
      await init();
      final box = Hive.box(_boxName);
      await box.clear();
      debugPrint('✅ All local products cleared');
    } catch (e) {
      debugPrint('❌ Error clearing local products: $e');
    }
  }

  /// Get total product count
  static Future<int> getProductCount() async {
    try {
      await init();
      final box = Hive.box(_boxName);
      return box.length;
    } catch (e) {
      debugPrint('❌ Error getting product count: $e');
      return 0;
    }
  }
}
