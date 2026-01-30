import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

// Simple test script to check and fix review database issues
void main() async {
  // Initialize Supabase
  await Supabase.initialize(
    url: 'https://nptnisllrrylrfoboyuw.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5wdG5pc2xscnJ5bHJmb2JveXV3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjA3MDI3NTksImV4cCI6MjA3NjI3ODc1OX0.bxVzZkmSlM2hwhXvbwp-CnRAcbt_ty2SeaNXzBQUQBE',
  );

  final supabase = Supabase.instance.client;
  
  print('🔍 Checking reviews table structure...');
  
  try {
    // Check if reviews table exists and get its structure
    final columns = await supabase.rpc('get_table_columns', params: {
      'table_name': 'reviews'
    });
    
    print('✅ Found reviews table with columns: $columns');
    
    // Try to query the table directly to see what columns exist
    final testQuery = await supabase
        .from('reviews')
        .select('*')
        .limit(1);
    
    if (testQuery.isNotEmpty) {
      print('✅ Table has data. Sample row keys: ${testQuery[0].keys.join(', ')}');
    } else {
      print('ℹ️  Table exists but is empty');
    }
    
  } catch (e) {
    print('❌ Error checking table: $e');
    
    // Try a different approach - check table existence
    try {
      await supabase.from('reviews').select('count').limit(1);
      print('✅ Reviews table exists but column check failed');
    } catch (e2) {
      print('❌ Reviews table may not exist: $e2');
    }
  }

  // Test specific columns that are causing issues
  final requiredColumns = ['reviewee_type', 'reviewer_type', 'category_ratings', 'is_verified'];
  
  for (String column in requiredColumns) {
    try {
      await supabase
          .from('reviews')
          .select(column)
          .limit(1);
      print('✅ Column $column exists');
    } catch (e) {
      print('❌ Column $column missing: $e');
    }
  }

  print('\n🔧 Recommended fix: Run this SQL in Supabase Dashboard:');
  print('''
-- Add missing columns to reviews table
ALTER TABLE reviews ADD COLUMN IF NOT EXISTS reviewee_type VARCHAR(50) DEFAULT 'user';
ALTER TABLE reviews ADD COLUMN IF NOT EXISTS reviewer_type VARCHAR(50) DEFAULT 'user';
ALTER TABLE reviews ADD COLUMN IF NOT EXISTS category_ratings JSONB;
ALTER TABLE reviews ADD COLUMN IF NOT EXISTS is_verified BOOLEAN DEFAULT FALSE;
  ''');

  exit(0);
}