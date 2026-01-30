import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NetworkDiagnosticsScreen extends StatefulWidget {
  const NetworkDiagnosticsScreen({super.key});

  @override
  State<NetworkDiagnosticsScreen> createState() =>
      _NetworkDiagnosticsScreenState();
}

class _NetworkDiagnosticsScreenState extends State<NetworkDiagnosticsScreen> {
  bool _testing = false;
  final List<Map<String, dynamic>> _results = [];

  @override
  void initState() {
    super.initState();
    _runDiagnostics();
  }

  Future<void> _runDiagnostics() async {
    setState(() {
      _testing = true;
      _results.clear();
    });

    // Test 1: Basic DNS lookup
    await _runTest(
      'DNS Lookup',
      'Checking if device can resolve Supabase hostname',
      () async {
        final result = await InternetAddress.lookup(
          'nptnisllrrylrfoboyuw.supabase.co',
        );
        if (result.isEmpty) throw Exception('DNS lookup failed');
        return 'Success: ${result.first.address}';
      },
    );

    // Test 2: General internet connectivity
    await _runTest(
      'Internet Check',
      'Checking general internet connectivity',
      () async {
        final result = await InternetAddress.lookup('google.com');
        if (result.isEmpty) throw Exception('No internet connection');
        return 'Success: Connected to internet';
      },
    );

    // Test 3: Supabase Auth endpoint
    await _runTest(
      'Supabase Auth',
      'Testing Supabase authentication endpoint',
      () async {
        final client = Supabase.instance.client;
        final session = client.auth.currentSession;
        if (session == null) {
          return 'No active session (you may need to login)';
        }
        return 'Active session found';
      },
    );

    // Test 4: Supabase Database query
    await _runTest('Database Connection', 'Testing database query', () async {
      final client = Supabase.instance.client;
      await client.from('users').select('id').limit(1);
      return 'Database query successful';
    });

    setState(() {
      _testing = false;
    });
  }

  Future<void> _runTest(
    String title,
    String description,
    Future<String> Function() test,
  ) async {
    try {
      final result = await test();
      setState(() {
        _results.add({
          'title': title,
          'description': description,
          'status': 'success',
          'message': result,
        });
      });
    } catch (e) {
      setState(() {
        _results.add({
          'title': title,
          'description': description,
          'status': 'error',
          'message': e.toString(),
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Network Diagnostics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _testing ? null : _runDiagnostics,
          ),
        ],
      ),
      body:
          _testing
              ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 20),
                    Text('Running diagnostics...'),
                  ],
                ),
              )
              : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildSummaryCard(),
                  const SizedBox(height: 20),
                  ..._results.map((result) => _buildTestCard(result)),
                  const SizedBox(height: 20),
                  _buildHelpCard(),
                ],
              ),
    );
  }

  Widget _buildSummaryCard() {
    final successCount = _results.where((r) => r['status'] == 'success').length;
    final totalCount = _results.length;
    final allPassed = successCount == totalCount;

    return Card(
      color: allPassed ? Colors.green[50] : Colors.red[50],
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(
              allPassed ? Icons.check_circle : Icons.error,
              size: 60,
              color: allPassed ? Colors.green : Colors.red,
            ),
            const SizedBox(height: 12),
            Text(
              allPassed ? '✅ All Tests Passed' : '❌ Some Tests Failed',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              '$successCount of $totalCount tests passed',
              style: TextStyle(fontSize: 16, color: Colors.grey[700]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTestCard(Map<String, dynamic> result) {
    final isSuccess = result['status'] == 'success';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(
          isSuccess ? Icons.check_circle : Icons.error,
          color: isSuccess ? Colors.green : Colors.red,
          size: 32,
        ),
        title: Text(
          result['title'],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(result['description']),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSuccess ? Colors.green[100] : Colors.red[100],
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                result['message'],
                style: TextStyle(
                  fontSize: 12,
                  color: isSuccess ? Colors.green[900] : Colors.red[900],
                ),
              ),
            ),
          ],
        ),
        isThreeLine: true,
      ),
    );
  }

  Widget _buildHelpCard() {
    final hasErrors = _results.any((r) => r['status'] == 'error');

    if (!hasErrors) return const SizedBox.shrink();

    return Card(
      color: Colors.orange[50],
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.help_outline, color: Colors.orange),
                SizedBox(width: 8),
                Text(
                  'Troubleshooting Steps',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildHelpStep(
              '1',
              'Check Wi-Fi or Mobile Data',
              'Make sure your device is connected to internet',
            ),
            _buildHelpStep(
              '2',
              'Restart Your Device',
              'Sometimes a simple restart fixes network issues',
            ),
            _buildHelpStep(
              '3',
              'Check Airplane Mode',
              'Ensure airplane mode is turned OFF',
            ),
            _buildHelpStep(
              '4',
              'Try Different Network',
              'Switch between Wi-Fi and mobile data',
            ),
            _buildHelpStep(
              '5',
              'Check Firewall/VPN',
              'Disable VPN or check firewall settings',
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _runDiagnostics,
              icon: const Icon(Icons.refresh),
              label: const Text('Run Tests Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHelpStep(String number, String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: Colors.orange,
            child: Text(
              number,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  description,
                  style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
