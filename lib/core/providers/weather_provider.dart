import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:weather/weather.dart';
import 'package:agro_connect/core/config/weather_config.dart';

class WeatherProvider extends ChangeNotifier {
  WeatherFactory? _weatherFactory;
  
  Weather? _currentWeather;
  List<Weather>? _forecast;
  bool _isLoading = false;
  String? _error;

  Weather? get currentWeather => _currentWeather;
  List<Weather>? get forecast => _forecast;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isApiKeySet => WeatherConfig.isConfigured;  Future<void> loadWeather() async {
    _setLoading(true);
    _error = null;
    
    try {
      // Check if API key is set
      if (!isApiKeySet) {
        throw 'Weather API key not configured. Please set up OpenWeatherMap API key.';
      }
      
      // Initialize weather factory if not already done
      _weatherFactory ??= WeatherFactory(WeatherConfig.apiKey);
      
      // Check location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw 'Location permissions are denied';
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        throw 'Location permissions are permanently denied';
      }
      
      // Get current position
      final position = await Geolocator.getCurrentPosition();
      
      // Get current weather
      _currentWeather = await _weatherFactory!.currentWeatherByLocation(
        position.latitude,
        position.longitude,
      );
      
      // Get 5-day forecast
      _forecast = await _weatherFactory!.fiveDayForecastByLocation(
        position.latitude,
        position.longitude,
      );
      
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }
  
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
