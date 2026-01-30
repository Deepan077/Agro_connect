import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DatabaseSetupScreen extends StatefulWidget {
  const DatabaseSetupScreen({super.key});

  @override
  State<DatabaseSetupScreen> createState() => _DatabaseSetupScreenState();
}

class _DatabaseSetupScreenState extends State<DatabaseSetupScreen> {
  bool _checking = true;
  bool _tableExists = false;
  String _errorMessage = '';

  final String _sqlScript = '''
DROP TABLE IF EXISTS products CASCADE;

CREATE TABLE products (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  seller_id uuid NOT NULL,
  name text NOT NULL,
  category text NOT NULL,
  description text,
  price numeric NOT NULL CHECK (price >= 0),
  stock_quantity integer NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
  unit text NOT NULL DEFAULT 'piece',
  images text[],
  status text DEFAULT 'available',
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

CREATE INDEX idx_products_seller_id ON products(seller_id);
CREATE INDEX idx_products_status ON products(status);

ALTER TABLE products ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Shop owners manage products" 
  ON products FOR ALL 
  USING (auth.uid()::text = seller_id::text);

CREATE POLICY "All can view products" 
  ON products FOR SELECT 
  USING (auth.role() = 'authenticated');
''';

  @override
  void initState() {
    super.initState();
    _checkTable();
  }

  Future<void> _checkTable() async {
    setState(() {
      _checking = true;
      _errorMessage = '';
    });

    try {
      await Supabase.instance.client.from('products').select('id').limit(1);

      setState(() {
        _tableExists = true;
        _checking = false;
      });
    } catch (e) {
      setState(() {
        _tableExists = false;
        _checking = false;
        _errorMessage = e.toString();
      });
    }
  }

  void _copyToClipboard() {
    Clipboard.setData(ClipboardData(text: _sqlScript));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✅ SQL copied to clipboard!'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Database Setup Required'),
        backgroundColor: Colors.red,
      ),
      body:
          _checking
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      _tableExists ? Icons.check_circle : Icons.error,
                      size: 80,
                      color: _tableExists ? Colors.green : Colors.red,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _tableExists
                          ? '✅ Products Table Exists!'
                          : '❌ Products Table Missing',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (!_tableExists) ...[
                      const Text(
                        'The products table does not exist in your Supabase database. You MUST create it manually.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 30),
                      const Text(
                        '📋 Follow These Steps:',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 15),
                      _buildStep(
                        '1',
                        'Copy SQL',
                        'Tap button below to copy SQL',
                      ),
                      _buildStep(
                        '2',
                        'Open Supabase',
                        'Go to supabase.com/dashboard',
                      ),
                      _buildStep(
                        '3',
                        'SQL Editor',
                        'Click "SQL Editor" in sidebar',
                      ),
                      _buildStep('4', 'Paste & Run', 'Paste SQL and click RUN'),
                      _buildStep(
                        '5',
                        'Verify',
                        'Check Table Editor for "products"',
                      ),
                      _buildStep(
                        '6',
                        'Restart App',
                        'Close and reopen this app',
                      ),
                      const SizedBox(height: 30),
                      ElevatedButton.icon(
                        onPressed: _copyToClipboard,
                        icon: const Icon(Icons.copy),
                        label: const Text('COPY SQL TO CLIPBOARD'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.all(20),
                          textStyle: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      OutlinedButton.icon(
                        onPressed: _checkTable,
                        icon: const Icon(Icons.refresh),
                        label: const Text('CHECK AGAIN'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.all(15),
                        ),
                      ),
                      const SizedBox(height: 30),
                      ExpansionTile(
                        title: const Text('Show SQL Script'),
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            color: Colors.grey[900],
                            child: SelectableText(
                              _sqlScript,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_errorMessage.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: Colors.red[50],
                            border: Border.all(color: Colors.red),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Error Details:',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                _errorMessage,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.red[900],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                    if (_tableExists) ...[
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.all(20),
                        ),
                        child: const Text('CONTINUE TO APP'),
                      ),
                    ],
                  ],
                ),
              ),
    );
  }

  Widget _buildStep(String number, String title, String description) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: Colors.blue,
            child: Text(
              number,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  description,
                  style: TextStyle(color: Colors.grey[600], fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
