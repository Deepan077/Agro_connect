import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:agro_connect/core/config/weather_config.dart';

class WeatherSetupScreen extends StatelessWidget {
  const WeatherSetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Weather Setup'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Colors.blue, Colors.lightBlue],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  const Icon(Icons.wb_sunny, size: 48, color: Colors.white),
                  const SizedBox(height: 12),
                  const Text(
                    'Weather API Setup',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    WeatherConfig.isConfigured
                        ? '✅ API Key Configured'
                        : '⚠️ API Key Required',
                    style: const TextStyle(fontSize: 16, color: Colors.white),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Instructions
            _buildStepCard(
              context,
              '1',
              'Get Free API Key',
              'Visit OpenWeatherMap and sign up for a free account',
              [
                '• Go to: https://openweathermap.org/api',
                '• Click "Sign Up" to create a free account',
                '• Verify your email address',
                '• Go to "API Keys" section in your dashboard',
                '• Copy your default API key',
              ],
              actionButton: ElevatedButton.icon(
                onPressed: () {
                  Clipboard.setData(
                    const ClipboardData(text: 'https://openweathermap.org/api'),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('URL copied to clipboard!')),
                  );
                },
                icon: const Icon(Icons.copy),
                label: const Text('Copy URL'),
              ),
            ),

            _buildStepCard(
              context,
              '2',
              'Configure API Key',
              'Add your API key to the app configuration',
              [
                '• Open: lib/core/config/weather_config.dart',
                '• Replace "your_openweathermap_api_key_here"',
                '• Save the file and restart the app',
                '• The weather feature will work automatically',
              ],
              actionButton: ElevatedButton.icon(
                onPressed: () {
                  Clipboard.setData(
                    const ClipboardData(
                      text: 'lib/core/config/weather_config.dart',
                    ),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('File path copied to clipboard!'),
                    ),
                  );
                },
                icon: const Icon(Icons.copy),
                label: const Text('Copy Path'),
              ),
            ),

            _buildStepCard(
              context,
              '3',
              'Features Included',
              'What you\'ll get with the weather integration',
              [
                '• Current weather conditions',
                '• 5-day weather forecast',
                '• Agricultural tips based on weather',
                '• Location-based weather data',
                '• Temperature, humidity, wind speed',
                '• Weather alerts and notifications',
              ],
            ),

            // API Limits Info
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.info, color: Colors.orange),
                      SizedBox(width: 8),
                      Text(
                        'Free Plan Limits',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text('• 1,000 API calls per day'),
                  const Text('• Current weather + 5-day forecast'),
                  const Text('• Perfect for testing and small apps'),
                  const SizedBox(height: 8),
                  const Text(
                    'For production apps with many users, consider upgrading to a paid plan.',
                    style: TextStyle(fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Test Button
            if (WeatherConfig.isConfigured)
              Center(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Weather API is configured! Go to Weather tab to test.',
                        ),
                        backgroundColor: Colors.green,
                      ),
                    );
                  },
                  icon: const Icon(Icons.check_circle),
                  label: const Text('API Configured - Go to Weather'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                ),
              )
            else
              Center(
                child: ElevatedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please configure your API key first!'),
                        backgroundColor: Colors.orange,
                      ),
                    );
                  },
                  icon: const Icon(Icons.warning),
                  label: const Text('Configure API Key First'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepCard(
    BuildContext context,
    String stepNumber,
    String title,
    String subtitle,
    List<String> points, {
    Widget? actionButton,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Theme.of(context).primaryColor,
                  child: Text(
                    stepNumber,
                    style: const TextStyle(
                      color: Colors.white,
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
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        subtitle,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...points.map(
              (point) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  point,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),
            if (actionButton != null) ...[
              const SizedBox(height: 12),
              actionButton,
            ],
          ],
        ),
      ),
    );
  }
}
