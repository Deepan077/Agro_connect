import 'dart:io';
import 'package:flutter/material.dart';
import 'package:agro_connect/core/routes/app_routes.dart';

class NetworkCheckBanner extends StatefulWidget {
  const NetworkCheckBanner({super.key});

  @override
  State<NetworkCheckBanner> createState() => _NetworkCheckBannerState();
}

class _NetworkCheckBannerState extends State<NetworkCheckBanner> {
  bool _isOnline = true;
  bool _checking = false;
  bool _dismissed = false; // Allow user to dismiss banner

  @override
  void initState() {
    super.initState();
    _checkConnection();
  }

  Future<void> _checkConnection() async {
    if (_checking) return;

    setState(() {
      _checking = true;
    });

    try {
      final result = await InternetAddress.lookup(
        'nptnisllrrylrfoboyuw.supabase.co',
      ).timeout(const Duration(seconds: 3)); // Add timeout
      setState(() {
        _isOnline = result.isNotEmpty && result[0].rawAddress.isNotEmpty;
        _checking = false;
      });
    } catch (e) {
      setState(() {
        _isOnline = false;
        _checking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isOnline || _dismissed) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      color: Colors.orange,
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.wifi_off, color: Colors.white),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Working in Offline Mode',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () {
                  setState(() {
                    _dismissed = true;
                  });
                },
                tooltip: 'Dismiss',
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _checkConnection,
                  icon:
                      _checking
                          ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                          : const Icon(Icons.refresh, size: 16),
                  label: Text(_checking ? 'Checking...' : 'Try Connect'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pushNamed(context, AppRoutes.networkDiagnostics);
                  },
                  icon: const Icon(Icons.troubleshoot, size: 16),
                  label: const Text('Diagnostics'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'App will use local storage. Connect to internet to sync.',
            style: TextStyle(color: Colors.white70, fontSize: 11),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
