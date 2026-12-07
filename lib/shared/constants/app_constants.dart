class AppConstants {
  // Pagination
  static const int defaultPageSize = 20;

  // Animation durations
  static const Duration animationDuration = Duration(milliseconds: 300);
  static const Duration shortAnimationDuration = Duration(milliseconds: 150);

  // Debounce durations
  static const Duration searchDebounce = Duration(milliseconds: 500);

  // Cache durations
  static const Duration lookupCacheDuration = Duration(hours: 24);

  // Date format patterns
  static const String apiDatePattern = 'yyyy-MM-dd';
  static const String displayDatePattern = 'dd MMM yyyy';

  // Error messages
  static const String genericError = 'Something went wrong. Please try again.';
  static const String networkError = 'Please check your internet connection.';
  static const String sessionExpired = 'Session expired. Please login again.';
}

class StorageKeys {
  static const String authToken = 'auth_token';
  static const String userData = 'user_data';
  static const String templeData = 'temple_data';
  static const String lookupData = 'lookup_data';
}
