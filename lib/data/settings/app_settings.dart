import 'dart:convert';

enum AppThemeMode { system, light, dark }

/// User preferences. Persisted as JSON in the [KeyValueStore].
final class AppSettings {
  const AppSettings({
    this.themeMode = AppThemeMode.system,
    this.languageCode,
    this.refreshSeconds = 10,
    this.appLock = false,
    this.lockAfterSeconds = 0,
  });

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
    themeMode: AppThemeMode.values.asNameMap()[j['theme']] ?? AppThemeMode.system,
    languageCode: j['lang'] as String?,
    refreshSeconds: j['refresh'] as int? ?? 10,
    appLock: j['appLock'] as bool? ?? false,
    lockAfterSeconds: j['lockAfter'] as int? ?? 0,
  );

  static AppSettings decode(String? raw) {
    if (raw == null) return const AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on FormatException {
      return const AppSettings();
    } on TypeError {
      return const AppSettings();
    }
  }

  static const refreshChoices = [0, 5, 10, 30, 60];
  static const lockChoices = [0, 60, 300];
  static const supportedLanguages = ['de', 'en'];

  final AppThemeMode themeMode;

  /// `de`, `en` or null to follow the system language.
  final String? languageCode;

  /// Auto refresh interval; 0 disables auto refresh.
  final int refreshSeconds;
  final bool appLock;

  /// Grace period after leaving the app before it locks again.
  final int lockAfterSeconds;

  Duration? get refreshInterval => refreshSeconds <= 0 ? null : Duration(seconds: refreshSeconds);

  String encode() => jsonEncode({
    'theme': themeMode.name,
    if (languageCode != null) 'lang': languageCode,
    'refresh': refreshSeconds,
    'appLock': appLock,
    'lockAfter': lockAfterSeconds,
  });

  AppSettings copyWith({
    AppThemeMode? themeMode,
    String? languageCode,
    bool clearLanguage = false,
    int? refreshSeconds,
    bool? appLock,
    int? lockAfterSeconds,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    languageCode: clearLanguage ? null : (languageCode ?? this.languageCode),
    refreshSeconds: refreshSeconds ?? this.refreshSeconds,
    appLock: appLock ?? this.appLock,
    lockAfterSeconds: lockAfterSeconds ?? this.lockAfterSeconds,
  );
}
