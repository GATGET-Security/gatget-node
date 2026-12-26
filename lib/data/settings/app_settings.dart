import 'dart:convert';

import 'dashboard_layout.dart';

enum AppThemeMode { system, light, dark }

/// The two halves of the main view "Maintenance".
enum MaintenanceTab { updates, backups }

/// The two halves of the main view "Data".
enum DataTab { files, sync, storage }

/// User preferences. Persisted as JSON in the [KeyValueStore].
final class AppSettings {
  const AppSettings({
    this.themeMode = AppThemeMode.system,
    this.languageCode,
    this.refreshSeconds = 10,
    this.appLock = false,
    this.lockAfterSeconds = 0,
    this.haptics = true,
    this.terminalFontSize = defaultTerminalFontSize,
    this.alertsCollapsed = false,
    this.activityExpanded = false,
    this.updateCheck = false,
    this.maintenanceTab = MaintenanceTab.updates,
    this.dataTab = DataTab.files,
    this.verifyUploads = true,
    this.standalone = false,
    this.dashboard = DashboardLayout.standard,
  });

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
    themeMode: AppThemeMode.values.asNameMap()[j['theme']] ?? AppThemeMode.system,
    languageCode: supportedLanguages.contains(j['lang']) ? j['lang'] as String : null,
    refreshSeconds: j['refresh'] as int? ?? 10,
    appLock: j['appLock'] as bool? ?? false,
    lockAfterSeconds: j['lockAfter'] as int? ?? 0,
    haptics: j['haptics'] as bool? ?? true,
    terminalFontSize: ((j['termFont'] as num?)?.toDouble() ?? defaultTerminalFontSize).clamp(
      minTerminalFontSize,
      maxTerminalFontSize,
    ),
    alertsCollapsed: j['alertsCollapsed'] as bool? ?? false,
    activityExpanded: j['activityExpanded'] as bool? ?? false,
    updateCheck: j['updateCheck'] as bool? ?? false,
    maintenanceTab: MaintenanceTab.values.asNameMap()[j['maintenanceTab']] ?? MaintenanceTab.updates,
    dataTab: DataTab.values.asNameMap()[j['dataTab']] ?? DataTab.files,
    verifyUploads: j['verifyUploads'] != false,
    standalone: j['standalone'] == true,
    dashboard: DashboardLayout.of([...(j['dashboard'] as List? ?? const []).whereType<String>()]),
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

  /// Every language has an ARB file; `pt` is Brazilian Portuguese and `zh`
  /// simplified Chinese.
  static const supportedLanguages = ['en', 'de', 'es', 'fr', 'id', 'pt', 'ru', 'zh'];
  static const defaultTerminalFontSize = 13.0;
  static const minTerminalFontSize = 8.0;
  static const maxTerminalFontSize = 24.0;

  final AppThemeMode themeMode;

  /// One of [supportedLanguages], or null to follow the system language.
  final String? languageCode;

  /// Auto refresh interval; 0 disables auto refresh.
  final int refreshSeconds;
  final bool appLock;

  /// Grace period after leaving the app before it locks again.
  final int lockAfterSeconds;

  /// Subtle vibration on taps that change something.
  final bool haptics;
  final double terminalFontSize;

  /// Dashboard alerts folded into their summary line.
  final bool alertsCollapsed;

  /// The latest tasks on the dashboard are shown, not only their heading.
  final bool activityExpanded;

  /// Opt-in: look for a new release on GitHub when the settings page opens
  /// the update section. Off by default; nothing is contacted while off.
  final bool updateCheck;

  /// Where the user was last in these two main views.
  final MaintenanceTab maintenanceTab;
  final DataTab dataTab;

  /// Servers send back what was uploaded, to compare it.
  final bool verifyUploads;

  /// The user chose to start without a Proxmox server.
  final bool standalone;

  /// The cards of the overview.
  final DashboardLayout dashboard;

  Duration? get refreshInterval => refreshSeconds <= 0 ? null : Duration(seconds: refreshSeconds);

  String encode() => jsonEncode({
    'theme': themeMode.name,
    if (languageCode != null) 'lang': languageCode,
    'refresh': refreshSeconds,
    'appLock': appLock,
    'lockAfter': lockAfterSeconds,
    'haptics': haptics,
    'termFont': terminalFontSize,
    'alertsCollapsed': alertsCollapsed,
    'activityExpanded': activityExpanded,
    'updateCheck': updateCheck,
    'maintenanceTab': maintenanceTab.name,
    'dataTab': dataTab.name,
    'verifyUploads': verifyUploads,
    if (standalone) 'standalone': true,
    if (!dashboard.isStandard) 'dashboard': dashboard.encode(),
  });

  AppSettings copyWith({
    AppThemeMode? themeMode,
    String? languageCode,
    bool clearLanguage = false,
    int? refreshSeconds,
    bool? appLock,
    int? lockAfterSeconds,
    bool? haptics,
    double? terminalFontSize,
    bool? alertsCollapsed,
    bool? activityExpanded,
    bool? updateCheck,
    MaintenanceTab? maintenanceTab,
    DataTab? dataTab,
    bool? verifyUploads,
    bool? standalone,
    DashboardLayout? dashboard,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    languageCode: clearLanguage ? null : (languageCode ?? this.languageCode),
    refreshSeconds: refreshSeconds ?? this.refreshSeconds,
    appLock: appLock ?? this.appLock,
    lockAfterSeconds: lockAfterSeconds ?? this.lockAfterSeconds,
    haptics: haptics ?? this.haptics,
    terminalFontSize: terminalFontSize ?? this.terminalFontSize,
    alertsCollapsed: alertsCollapsed ?? this.alertsCollapsed,
    activityExpanded: activityExpanded ?? this.activityExpanded,
    updateCheck: updateCheck ?? this.updateCheck,
    maintenanceTab: maintenanceTab ?? this.maintenanceTab,
    dataTab: dataTab ?? this.dataTab,
    verifyUploads: verifyUploads ?? this.verifyUploads,
    standalone: standalone ?? this.standalone,
    dashboard: dashboard ?? this.dashboard,
  );
}
