import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Supabase (you'll need to add your credentials)
  await Supabase.initialize(
    url: 'YOUR_SUPABASE_URL',
    anonKey: 'YOUR_SUPABASE_ANON_KEY',
  );
  
  runApp(ReviewDebugApp());
}

class ReviewDebugApp extends StatelessWidget {
  const ReviewDebugApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: ReviewDebugScreen(),
    );
  }
}

class ReviewDebugScreen extends StatefulWidget {
  const ReviewDebugScreen({super.key});

  @override
  _ReviewDebugScreenState createState() => _ReviewDebugScreenState();
}

class _ReviewDebugScreenState extends State<ReviewDebugScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  List<String> _debugOutput = [];

  @override
  void initState() {
    super.initState();
    _runDiagnostics();
  }

  Future<void> _runDiagnostics() async {
    setState(() {
      _debugOutput = ['Starting diagnostics...'];
    });

    try {
      // Test 1: Check if reviews table exists
      await _addOutput('🔍 Checking reviews table structure...');
      
      final tableInfo = await _supabase
          .from('information_schema.columns')
          .select('column_name, data_type, column_default')
          .eq('table_name', 'reviews')
          .order('ordinal_position');
      
      await _addOutput('✅ Reviews table columns found: ${tableInfo.length}');
      
      for (var column in tableInfo) {
        await _addOutput('   - ${column['column_name']}: ${column['data_type']}');
      }

      // Test 2: Check if required columns exist
      final requiredColumns = ['reviewee_type', 'reviewer_type', 'category_ratings', 'is_verified'];
      for (String column in requiredColumns) {
        bool exists = tableInfo.any((col) => col['column_name'] == column);
        if (exists) {
          await _addOutput('✅ Column $column exists');
        } else {
          await _addOutput('❌ Column $column is MISSING');
        }
      }

      // Test 3: Check current user
      final user = _supabase.auth.currentUser;
      if (user != null) {
        await _addOutput('✅ User authenticated: ${user.email}');
        
        // Test 4: Check user's role in users table
        try {
          final userResponse = await _supabase
              .from('users')
              .select('role, name')
              .eq('id', user.id)
              .single();
          
          await _addOutput('✅ User role: ${userResponse['role']}');
          await _addOutput('✅ User name: ${userResponse['name']}');
        } catch (e) {
          await _addOutput('❌ Error fetching user data: $e');
        }
      } else {
        await _addOutput('❌ User not authenticated');
      }

      // Test 5: Try to fetch existing reviews
      try {
        final reviews = await _supabase
            .from('reviews')
            .select('*')
            .limit(1);
        
        await _addOutput('✅ Can read reviews table: ${reviews.length} reviews found');
        if (reviews.isNotEmpty) {
          await _addOutput('   Sample review keys: ${reviews[0].keys.join(', ')}');
        }
      } catch (e) {
        await _addOutput('❌ Error reading reviews: $e');
      }

      // Test 6: Try to create a test review (without submitting)
      try {
        final testReview = {
          'reviewer_id': user?.id ?? 'test-id',
          'reviewee_id': 'test-reviewee-id',
          'rating': 5,
          'comment': 'Test review',
          'reviewer_type': 'farmer',
          'reviewee_type': 'buyer',
          'category_ratings': {'quality': 5.0, 'service': 4.0},
          'is_verified': false,
        };
        
        await _addOutput('✅ Test review object created successfully');
        await _addOutput('   Review data: ${testReview.toString()}');
        
      } catch (e) {
        await _addOutput('❌ Error creating test review: $e');
      }

    } catch (e) {
      await _addOutput('❌ Diagnostic error: $e');
    }
  }

  Future<void> _addOutput(String message) async {
    setState(() {
      _debugOutput.add(message);
    });
    // Small delay to make output readable
    await Future.delayed(Duration(milliseconds: 100));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Review System Debug'),
        backgroundColor: Colors.blue,
      ),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Review System Diagnostics',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _debugOutput.map((output) => Padding(
                      padding: EdgeInsets.only(bottom: 4),
                      child: Text(
                        output,
                        style: TextStyle(
                          color: output.startsWith('❌') ? Colors.red :
                                 output.startsWith('✅') ? Colors.green :
                                 Colors.white,
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                      ),
                    )).toList(),
                  ),
                ),
              ),
            ),
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _debugOutput.clear();
                });
                _runDiagnostics();
              },
              child: Text('Re-run Diagnostics'),
            ),
          ],
        ),
      ),
    );
  }
}