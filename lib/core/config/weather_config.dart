// Weather API Configuration
// Replace 'your_openweathermap_api_key_here' with your actual API key from https://openweathermap.org/api
class WeatherConfig {
  // Get your free API key from: https://openweathermap.org/api
  static const String apiKey = 'abb25a85ab0ef263df1b9b5c054cd97d';

  // API endpoints
  static const String baseUrl = 'https://api.openweathermap.org/data/2.5';
  static const String currentWeatherUrl = '$baseUrl/weather';
  static const String forecastUrl = '$baseUrl/forecast';

  // Default settings
  static const String units = 'metric'; // metric, imperial, kelvin
  static const String language = 'en';

  // Check if API key is configured
  static bool get isConfigured =>
      apiKey != 'your_openweathermap_api_key_here' && apiKey.isNotEmpty;
}
