// Market API Configuration
class MarketConfig {
  // Market data API key
  static const String apiKey =
      '579b464db66ec23bdd0000015b7a2bb806004d176a73474203bc0a21';

  // API endpoints (update with actual market API endpoints when available)
  static const String baseUrl = 'https://api.marketdata.com/v1';
  static const String pricesUrl = '$baseUrl/prices';
  static const String commoditiesUrl = '$baseUrl/commodities';

  // Check if API key is configured
  static bool get isConfigured => apiKey.isNotEmpty;

  // Common headers for API requests
  static Map<String, String> get headers => {
    'Authorization': 'Bearer $apiKey',
    'Content-Type': 'application/json',
  };
}
