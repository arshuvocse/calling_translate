class AppConfig {
  static const String _defaultUrl = 'https://livetracking.amarthikanaa.com';
  static const String _envBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: _defaultUrl,
  );

  static String _customBaseUrl = '';

  /// Sets a runtime base URL override if needed.
  static void setBaseUrl(String url) {
    _customBaseUrl = url.trim();
  }

  /// Normalized base URL without trailing slash.
  static String get apiBaseUrl {
    var raw = _customBaseUrl.isNotEmpty ? _customBaseUrl : _envBaseUrl;
    raw = raw.trim();
    while (raw.endsWith('/')) {
      raw = raw.substring(0, raw.length - 1);
    }
    return raw;
  }

  /// Safely resolves an API endpoint URI.
  static Uri api(String path) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$apiBaseUrl$cleanPath');
  }

  /// Safely resolves a Hub/WebSocket connection string.
  static String hub(String path) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    return '$apiBaseUrl$cleanPath';
  }
}

