import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:agro_connect/core/providers/weather_provider.dart';
import 'package:agro_connect/features/weather/screens/weather_setup_screen.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WeatherProvider>().loadWeather();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Weather'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const WeatherSetupScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<WeatherProvider>().loadWeather();
            },
          ),
        ],
      ),
      body: Consumer<WeatherProvider>(
        builder: (context, weatherProvider, child) {
          if (weatherProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (weatherProvider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    weatherProvider.error!.contains(
                          'Weather API key not configured',
                        )
                        ? Icons.settings
                        : Icons.error_outline,
                    size: 64,
                    color:
                        weatherProvider.error!.contains(
                              'Weather API key not configured',
                            )
                            ? Colors.orange
                            : Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    weatherProvider.error!.contains(
                          'Weather API key not configured',
                        )
                        ? 'Weather API Setup Required'
                        : 'Weather Error',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      weatherProvider.error!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (weatherProvider.error!.contains(
                    'Weather API key not configured',
                  ))
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const WeatherSetupScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.settings),
                      label: const Text('Setup Weather API'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                      ),
                    )
                  else
                    ElevatedButton(
                      onPressed: () {
                        context.read<WeatherProvider>().loadWeather();
                      },
                      child: const Text('Retry'),
                    ),
                ],
              ),
            );
          }

          final weather = weatherProvider.currentWeather;
          final forecast = weatherProvider.forecast;

          if (weather == null) {
            return const Center(child: Text('No weather data available'));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Current Weather Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Text(
                          weather.areaName ?? 'Unknown Location',
                          style: Theme.of(context).textTheme.headlineSmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            Column(
                              children: [
                                Text(
                                  '${weather.temperature?.celsius?.round() ?? 0}°C',
                                  style: Theme.of(context)
                                      .textTheme
                                      .displayMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  weather.weatherDescription ?? '',
                                  style: Theme.of(context).textTheme.bodyLarge,
                                ),
                              ],
                            ),
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: Theme.of(
                                  context,
                                ).primaryColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(40),
                              ),
                              child: Icon(
                                _getWeatherIcon(weather.weatherMain ?? ''),
                                size: 40,
                                color: Theme.of(context).primaryColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildWeatherDetail(
                              context,
                              'Feels Like',
                              '${weather.tempFeelsLike?.celsius?.round() ?? 0}°C',
                              Icons.thermostat,
                            ),
                            _buildWeatherDetail(
                              context,
                              'Humidity',
                              '${weather.humidity?.round() ?? 0}%',
                              Icons.water_drop,
                            ),
                            _buildWeatherDetail(
                              context,
                              'Wind',
                              '${weather.windSpeed?.round() ?? 0} m/s',
                              Icons.air,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Forecast Section
                if (forecast != null && forecast.isNotEmpty) ...[
                  Text(
                    '5-Day Forecast',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 120,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: forecast.length > 5 ? 5 : forecast.length,
                      itemBuilder: (context, index) {
                        final dayWeather = forecast[index];
                        return Container(
                          width: 100,
                          margin: const EdgeInsets.only(right: 12),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  Text(
                                    _formatDate(dayWeather.date),
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                    textAlign: TextAlign.center,
                                  ),
                                  Icon(
                                    _getWeatherIcon(
                                      dayWeather.weatherMain ?? '',
                                    ),
                                    color: Theme.of(context).primaryColor,
                                  ),
                                  Text(
                                    '${dayWeather.temperature?.celsius?.round() ?? 0}°C',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // Agricultural Tips Based on Weather
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Agricultural Tips',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        ...(_getAgriculturalTips(weather)).map(
                          (tip) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.lightbulb_outline,
                                  size: 16,
                                  color: Theme.of(context).primaryColor,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    tip,
                                    style:
                                        Theme.of(context).textTheme.bodyMedium,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildWeatherDetail(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    return Column(
      children: [
        Icon(icon, color: Theme.of(context).primaryColor),
        const SizedBox(height: 4),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        Text(
          value,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  IconData _getWeatherIcon(String weatherMain) {
    switch (weatherMain.toLowerCase()) {
      case 'clear':
        return Icons.wb_sunny;
      case 'clouds':
        return Icons.cloud;
      case 'rain':
        return Icons.umbrella;
      case 'thunderstorm':
        return Icons.flash_on;
      case 'snow':
        return Icons.ac_unit;
      case 'mist':
      case 'fog':
        return Icons.blur_on;
      default:
        return Icons.wb_cloudy;
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    final now = DateTime.now();
    final difference = date.difference(now).inDays;

    if (difference == 0) return 'Today';
    if (difference == 1) return 'Tomorrow';

    final weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return weekdays[date.weekday - 1];
  }

  List<String> _getAgriculturalTips(dynamic weather) {
    List<String> tips = [];
    final temp = weather.temperature?.celsius ?? 0;
    final humidity = weather.humidity ?? 0;
    final weatherMain = weather.weatherMain?.toLowerCase() ?? '';

    if (temp > 30) {
      tips.add(
        'High temperature detected. Ensure adequate irrigation for crops.',
      );
      tips.add('Consider providing shade for livestock during hot hours.');
    } else if (temp < 10) {
      tips.add('Low temperature warning. Protect frost-sensitive crops.');
      tips.add('Check heating systems for livestock shelters.');
    }

    if (humidity > 80) {
      tips.add(
        'High humidity may promote fungal diseases. Monitor crops closely.',
      );
    } else if (humidity < 30) {
      tips.add('Low humidity detected. Increase watering frequency.');
    }

    if (weatherMain.contains('rain')) {
      tips.add('Rain expected. Good time for planting new crops.');
      tips.add('Check drainage systems to prevent waterlogging.');
    }

    if (tips.isEmpty) {
      tips.add(
        'Weather conditions are favorable for most agricultural activities.',
      );
      tips.add('Regular monitoring of crops and livestock recommended.');
    }

    return tips;
  }
}
