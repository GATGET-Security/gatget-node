// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get aboutTagline => 'Freier, quelloffener Proxmox-VE-Client';

  @override
  String actionDone(String action, String name) {
    return '$name: $action abgeschlossen';
  }

  @override
  String actionFailed(String action) {
    return '$action fehlgeschlagen';
  }

  @override
  String get actionReboot => 'Neustart';

  @override
  String get actionResume => 'Fortsetzen';

  @override
  String get actionShutdown => 'Herunterfahren';

  @override
  String get actionStart => 'Starten';

  @override
  String get actionStop => 'Hart stoppen';

  @override
  String get actionStopHint => 'Wie Stecker ziehen – ungespeicherte Daten können verloren gehen.';

  @override
  String get actionSuspend => 'Pausieren';

  @override
  String get actions => 'Aktionen';

  @override
  String activeServer(String name) {
    return 'Aktiv: $name';
  }

  @override
  String get addDemoServer => 'Demo-Server hinzufügen';

  @override
  String get addDemoServerHint => 'Simuliertes Homelab mit Beispieldaten';

  @override
  String get addFavorite => 'Zu Favoriten hinzufügen';

  @override
  String get addServer => 'Server hinzufügen';

  @override
  String get addServerIntro =>
      'Verbinde dich direkt mit deinem Proxmox-VE-Server. Keine Cloud, kein Konto – deine Daten bleiben zwischen diesem Gerät und deinem Server.';

  @override
  String get addressHelper => 'IP-Adresse oder Hostname, optional mit Port (Standard 8006)';

  @override
  String get addressInsecure => 'Unverschlüsseltes HTTP wird nicht unterstützt. Proxmox verwendet immer HTTPS.';

  @override
  String get addressInvalid => 'Ungültige Adresse';

  @override
  String get addressLabel => 'Serveradresse';

  @override
  String get addressRequired => 'Bitte die Serveradresse eingeben';

  @override
  String get addresses => 'IP-Adressen';

  @override
  String get addressesNoAgent =>
      'Keine Adressen gemeldet. Installiere und aktiviere den QEMU Guest Agent, um VM-Adressen zu sehen.';

  @override
  String get addressesNone => 'Keine IP-Adressen gemeldet';

  @override
  String get addressesStopped => 'Starte die Instanz, um ihre Adressen zu sehen';

  @override
  String allocated(String size) {
    return '$size zugewiesen';
  }

  @override
  String get appLockHint => 'Fingerabdruck, Gesicht oder Geräte-PIN beim Öffnen';

  @override
  String get appLockTitle => 'App-Sperre';

  @override
  String get appLockUnsupported => 'Auf diesem Gerät ist keine Displaysperre eingerichtet.';

  @override
  String get appTitle => 'GATGET Node';

  @override
  String get architecture => 'Architektur';

  @override
  String get authApiToken => 'API-Token';

  @override
  String get authMethodLabel => 'Anmelden mit';

  @override
  String get authPassword => 'Passwort';

  @override
  String backupDone(String name) {
    return 'Backup von $name abgeschlossen';
  }

  @override
  String get backupFailed => 'Backup fehlgeschlagen';

  @override
  String get backupHint => 'Snapshot-Modus mit zstd-Kompression. Die Instanz läuft weiter.';

  @override
  String get backupNoStorage => 'Auf diesem Node ist kein Speicher für Backups verfügbar.';

  @override
  String get backupPickGuest => 'Welche Instanz sichern?';

  @override
  String backupSchedule(String schedule, String storage) {
    return 'Zeitplan $schedule · nach $storage';
  }

  @override
  String backupStarted(String name) {
    return 'Backup von $name gestartet';
  }

  @override
  String backupTitle(String name) {
    return '$name sichern';
  }

  @override
  String get backups => 'Backups';

  @override
  String bridge(String bridge) {
    return 'Bridge $bridge';
  }

  @override
  String get cancel => 'Abbrechen';

  @override
  String certChangedBody(String host) {
    return 'Das Zertifikat von $host unterscheidet sich von dem, dem du zuvor vertraut hast. Das passiert nach einer Zertifikatserneuerung – oder bei einem Angriff. Fahre nur fort, wenn du das Zertifikat selbst geändert hast.';
  }

  @override
  String get certChangedTitle => 'Zertifikat geändert';

  @override
  String get certCompareHint =>
      'Vergleiche den Fingerabdruck mit der Proxmox-Weboberfläche: Node → System → Zertifikate.';

  @override
  String get certExpired => 'Abgelaufen';

  @override
  String get certFingerprint => 'SHA-256-Fingerabdruck';

  @override
  String get certIssuer => 'Aussteller';

  @override
  String get certReviewAction => 'Zertifikat prüfen';

  @override
  String certReviewBody(String host) {
    return '$host verwendet ein Zertifikat, das nicht von einer bekannten Stelle signiert ist. Das ist bei Proxmox normal: Bei der Installation wird ein selbstsigniertes Zertifikat erzeugt.';
  }

  @override
  String get certReviewTitle => 'Diesem Zertifikat vertrauen?';

  @override
  String get certSelfSigned => 'Selbstsigniert';

  @override
  String get certSubject => 'Ausgestellt für';

  @override
  String get certTrust => 'Vertrauen und verbinden';

  @override
  String get certTrustNew => 'Neuem Zertifikat vertrauen';

  @override
  String get certType => 'Typ';

  @override
  String get certValidUntil => 'Gültig bis';

  @override
  String get certificatePinned => 'Gepinnt – nur genau dieses Zertifikat wird akzeptiert:';

  @override
  String get certificateSystemTrusted =>
      'Verwendet ein vom System vertrautes Zertifikat (z. B. Let\'s Encrypt). Nichts gepinnt.';

  @override
  String get certificatesEmpty => 'Noch keine Server hinzugefügt';

  @override
  String get certificatesIntro =>
      'Selbstsignierten Zertifikaten wird bei der ersten Verbindung vertraut, danach werden sie gepinnt. Legt ein Server später ein anderes Zertifikat vor, verweigert GATGET Node die Verbindung und fragt nach.';

  @override
  String get certificatesSubtitle => 'Vertraute Serverzertifikate';

  @override
  String get certificatesTitle => 'Zertifikate';

  @override
  String get clear => 'Leeren';

  @override
  String get confirm => 'Bestätigen';

  @override
  String confirmActionTitle(String action, String name) {
    return '$action für $name?';
  }

  @override
  String get confirmRebootBody => 'Darauf laufende Dienste sind kurz nicht erreichbar.';

  @override
  String get confirmShutdownBody =>
      'Das Gastsystem wird gebeten, sauber herunterzufahren. Seine Dienste sind danach nicht erreichbar.';

  @override
  String get confirmStopBody =>
      'Die Instanz wird sofort ausgeschaltet, wie beim Ziehen des Steckers. Ungespeicherte Daten können verloren gehen.';

  @override
  String get confirmSuspendBody =>
      'Die VM wird angehalten und behält ihren Arbeitsspeicher. Dienste sind bis zum Fortsetzen nicht erreichbar.';

  @override
  String get connect => 'Verbinden';

  @override
  String get console => 'Konsole';

  @override
  String get copied => 'Kopiert';

  @override
  String copiedValue(String value) {
    return '$value kopiert';
  }

  @override
  String get copy => 'Kopieren';

  @override
  String coresCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Kerne', one: '1 Kern');
    return '$_temp0';
  }

  @override
  String get cpu => 'CPU';

  @override
  String get cpuLastHour => 'CPU · letzte Stunde';

  @override
  String get createBackup => 'Jetzt sichern';

  @override
  String dateAt(String date, String time) {
    return '$date, $time';
  }

  @override
  String get delete => 'Löschen';

  @override
  String get deleteServerBody =>
      'Die Verbindung und ihre gespeicherten Zugangsdaten werden von diesem Gerät entfernt. Auf dem Server ändert sich nichts.';

  @override
  String deleteServerTitle(String name) {
    return '$name entfernen?';
  }

  @override
  String get demoBadge => 'Demo';

  @override
  String get demoServerSubtitle => 'Demo · simuliertes Homelab';

  @override
  String get disabled => 'Deaktiviert';

  @override
  String get disk => 'Disk';

  @override
  String get diskUnknown => 'Unbekannt';

  @override
  String get disks => 'Laufwerke';

  @override
  String durationDaysHours(int days, int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days Tage $hours Std.',
      one: '1 Tag $hours Std.',
    );
    return '$_temp0';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours Std. $minutes Min.';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes Min.';
  }

  @override
  String get edit => 'Bearbeiten';

  @override
  String get editServer => 'Server bearbeiten';

  @override
  String get enabled => 'Aktiviert';

  @override
  String get errorApiTitle => 'Proxmox meldet einen Fehler';

  @override
  String get errorAuthHint => 'Prüfe Benutzername, Token bzw. Passwort und die Berechtigungen des Benutzers.';

  @override
  String get errorAuthTitle => 'Anmeldung fehlgeschlagen';

  @override
  String get errorCertificateChangedHint =>
      'Der Server legt ein anderes als das gepinnte Zertifikat vor. Wenn du es erneuert hast, prüfe das neue Zertifikat und vertraue ihm.';

  @override
  String get errorCertificateChangedTitle => 'Zertifikat hat sich geändert';

  @override
  String get errorCertificateHint =>
      'Dem Serverzertifikat wird noch nicht vertraut. Prüfe den Fingerabdruck, um fortzufahren.';

  @override
  String get errorCertificateTitle => 'Nicht vertrautes Zertifikat';

  @override
  String get errorConnectionHint =>
      'Prüfe die Adresse und ob dieses Gerät im selben Netzwerk oder VPN wie der Server ist.';

  @override
  String get errorConnectionTitle => 'Server nicht erreichbar';

  @override
  String get errorMissingSecretHint =>
      'Die gespeicherten Zugangsdaten fehlen auf diesem Gerät. Bearbeite den Server und gib sie erneut ein.';

  @override
  String get errorMissingSecretTitle => 'Zugangsdaten fehlen';

  @override
  String get errorPermissionHint =>
      'Dem Benutzer oder Token fehlen die für diese Aktion nötigen Proxmox-Berechtigungen.';

  @override
  String get errorPermissionTitle => 'Keine Berechtigung';

  @override
  String get errorProtocolHint => 'Der Server hat unerwartet geantwortet. Ist das ein Proxmox-VE-Server?';

  @override
  String get errorProtocolTitle => 'Unerwartete Antwort';

  @override
  String get errorTimeoutTitle => 'Zeitüberschreitung bei der Verbindung';

  @override
  String get errorUnknownTitle => 'Etwas ist schiefgelaufen';

  @override
  String get favorites => 'Favoriten';

  @override
  String get favoritesEmpty => 'Markiere Instanzen mit dem Stern, um sie hier zu sehen.';

  @override
  String get filterAll => 'Alle';

  @override
  String get filterRunning => 'Laufend';

  @override
  String get filterStopped => 'Gestoppt';

  @override
  String get firewall => 'Firewall';

  @override
  String get forget => 'Vergessen';

  @override
  String get forgetCertificateBody => 'Bei der nächsten Verbindung wirst du erneut gebeten, das Zertifikat zu prüfen.';

  @override
  String get forgetCertificateTitle => 'Zertifikat vergessen?';

  @override
  String fragmentation(String value) {
    return 'Fragmentierung $value';
  }

  @override
  String freeOf(String free, String total) {
    return '$free von $total frei';
  }

  @override
  String get general => 'Allgemein';

  @override
  String get guestAgent => 'QEMU Guest Agent';

  @override
  String get hardware => 'Hardware';

  @override
  String get healthCritical => 'Kritisch';

  @override
  String get healthGood => 'Gut';

  @override
  String get healthUnknown => 'Unbekannt';

  @override
  String get healthWarning => 'Warnung';

  @override
  String get healthy => 'Intakt';

  @override
  String get hidePassword => 'Verbergen';

  @override
  String get hostname => 'Hostname';

  @override
  String get inactive => 'Inaktiv';

  @override
  String instanceNotFound(int vmid) {
    return 'Instanz $vmid nicht gefunden';
  }

  @override
  String get instances => 'Instanzen';

  @override
  String get keepSecretHint => 'Leer lassen, um den gespeicherten Wert zu behalten';

  @override
  String get languageSystem => 'Systemsprache';

  @override
  String get languageTitle => 'Sprache';

  @override
  String get legalese => '© GATGET-Mitwirkende · Apache License 2.0';

  @override
  String get licenses => 'Open-Source-Lizenzen';

  @override
  String get load => 'Auslastung';

  @override
  String get lockAfterTitle => 'Sperren nach';

  @override
  String get lockFailed => 'Nicht entsperrt. Bitte erneut versuchen.';

  @override
  String get lockImmediately => 'Sofort';

  @override
  String get lockReason => 'GATGET Node entsperren';

  @override
  String get lockReasonDisable => 'Bestätigen, um die App-Sperre auszuschalten';

  @override
  String get lockReasonEnable => 'Bestätigen, um die App-Sperre einzuschalten';

  @override
  String get lockSubtitle => 'Entsperre mit Fingerabdruck, Gesicht oder Geräte-PIN.';

  @override
  String get lockTitle => 'GATGET Node ist gesperrt';

  @override
  String get lockUnlock => 'Entsperren';

  @override
  String locked(String lock) {
    return 'Gesperrt: $lock';
  }

  @override
  String get login => 'Anmelden';

  @override
  String loginTitle(String name) {
    return 'Bei $name anmelden';
  }

  @override
  String get machine => 'Maschinentyp';

  @override
  String get manageServers => 'Server verwalten';

  @override
  String minutesLong(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Minuten', one: '1 Minute');
    return '$_temp0';
  }

  @override
  String get more => 'Mehr';

  @override
  String get navInstances => 'Instanzen';

  @override
  String get navOverview => 'Übersicht';

  @override
  String get navSettings => 'Einstellungen';

  @override
  String get navStorage => 'Speicher';

  @override
  String get navTerminal => 'Terminal';

  @override
  String get network => 'Netzwerk';

  @override
  String get networkDevices => 'Netzwerkgeräte';

  @override
  String get no => 'Nein';

  @override
  String get noBackups => 'Noch keine Backups dieser Instanz';

  @override
  String get noBackupsYet => 'Keine Backups gefunden';

  @override
  String get noInstances => 'Noch keine Instanzen auf diesem Server';

  @override
  String get noMatches => 'Keine Instanzen passen zum Filter';

  @override
  String get noNetworkDevices => 'Keine Netzwerkgeräte';

  @override
  String get noOnlineNodes => 'Kein Node ist online';

  @override
  String get noServer => 'Kein Server';

  @override
  String get noServerHint => 'Füge deinen Proxmox-VE-Server hinzu oder probiere die Demo aus.';

  @override
  String get noStorages => 'Kein Speicher gefunden';

  @override
  String get noTasks => 'Keine aktuellen Aufgaben';

  @override
  String get nodeOffline => 'Offline';

  @override
  String get nodes => 'Nodes';

  @override
  String get notes => 'Notizen';

  @override
  String get openInBrowser => 'Im Browser öffnen';

  @override
  String get openInBrowserHint => 'Proxmox-Weboberfläche';

  @override
  String get openInBrowserVmHint => 'Grafische Konsole (noVNC) in der Proxmox-Weboberfläche';

  @override
  String get os => 'Betriebssystem';

  @override
  String get osOther => 'Andere';

  @override
  String get osUnmanaged => 'Nicht verwaltet';

  @override
  String get outcomeFailed => 'Fehlgeschlagen';

  @override
  String get outcomeOk => 'Erfolgreich';

  @override
  String get outcomeRunning => 'Läuft';

  @override
  String get outcomeWarning => 'Mit Warnungen';

  @override
  String get password => 'Passwort';

  @override
  String get passwordRequired => 'Bitte das Passwort eingeben';

  @override
  String get pendingBackup => 'Sichert …';

  @override
  String get pendingGeneric => 'Wird ausgeführt …';

  @override
  String get pendingReboot => 'Startet neu …';

  @override
  String get pendingResume => 'Wird fortgesetzt …';

  @override
  String get pendingShutdown => 'Fährt herunter …';

  @override
  String get pendingStart => 'Startet …';

  @override
  String get pendingStop => 'Stoppt …';

  @override
  String get pendingSuspend => 'Wird pausiert …';

  @override
  String get physicalDisks => 'Physische Laufwerke';

  @override
  String get privacyPoint1 => 'Keine Telemetrie, keine Analyse, keine Werbung, keine Tracker.';

  @override
  String get privacyPoint2 =>
      'Die App kommuniziert ausschließlich mit den Proxmox-Servern, die du hinzufügst. Es gibt keine GATGET-Cloud und kein Konto.';

  @override
  String get privacyPoint3 =>
      'Token-Secrets und Passwörter werden verschlüsselt im Android Keystore bzw. iOS-Schlüsselbund gespeichert und nicht in Backups übernommen.';

  @override
  String get privacyPoint4 => 'Der vollständige Quellcode ist öffentlich und kann von allen geprüft werden.';

  @override
  String get privacySubtitle => 'Keine Telemetrie, keine Cloud';

  @override
  String get privacyTitle => 'Datenschutz';

  @override
  String get ram => 'RAM';

  @override
  String get ramLastHour => 'RAM · letzte Stunde';

  @override
  String get recentActivity => 'Letzte Aktivität';

  @override
  String get refresh => 'Aktualisieren';

  @override
  String get refreshHint => 'Wie oft geöffnete Ansichten aktualisiert werden';

  @override
  String get refreshOff => 'Aus';

  @override
  String get refreshTitle => 'Automatisch aktualisieren';

  @override
  String get rememberPassword => 'Passwort merken';

  @override
  String get rememberPasswordHint =>
      'Wird verschlüsselt auf diesem Gerät gespeichert. Tipp: API-Tokens sind die sicherere Wahl.';

  @override
  String get removeFavorite => 'Aus Favoriten entfernen';

  @override
  String get resources => 'Ressourcen';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String runningCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count laufen', one: '1 läuft');
    return '$_temp0';
  }

  @override
  String get saveAndTest => 'Testen & speichern';

  @override
  String get searchInstances => 'Name, ID oder Tag suchen';

  @override
  String secondsShort(int seconds) {
    return '$seconds Sek.';
  }

  @override
  String get secretRequired => 'Bitte das Token-Secret eingeben';

  @override
  String get secretsStoredLocally =>
      'Zugangsdaten werden nur verschlüsselt auf diesem Gerät gespeichert und ausschließlich an diesen Server gesendet.';

  @override
  String serverAdded(String name) {
    return '$name hinzugefügt';
  }

  @override
  String get serverNameHelper => 'Optional – standardmäßig der Cluster- oder Node-Name';

  @override
  String get serverNameLabel => 'Anzeigename';

  @override
  String get serverSaved => 'Server gespeichert';

  @override
  String get serversTitle => 'Server';

  @override
  String get sessionConnecting => 'Verbinde …';

  @override
  String sessionConnectingTo(String name) {
    return 'Verbinde mit $name …';
  }

  @override
  String get sessionLoginRequired => 'Anmeldung erforderlich';

  @override
  String get sessionOffline => 'Nicht verbunden';

  @override
  String get settingsAbout => 'Über';

  @override
  String get settingsAppearance => 'Darstellung';

  @override
  String get settingsData => 'Daten';

  @override
  String get settingsSecurity => 'Sicherheit';

  @override
  String get settingsServers => 'Server';

  @override
  String get showAll => 'Alle anzeigen';

  @override
  String get showInstances => 'Instanzen anzeigen';

  @override
  String get showPassword => 'Anzeigen';

  @override
  String get sortBy => 'Sortieren';

  @override
  String get sortCpu => 'CPU-Auslastung';

  @override
  String get sortId => 'ID';

  @override
  String get sortMemory => 'RAM-Nutzung';

  @override
  String get sortName => 'Name';

  @override
  String get sourceCode => 'Quellcode';

  @override
  String get sourceCodeHint => 'GitHub · Apache-2.0';

  @override
  String get stageCertificate => 'Prüfe Zertifikat …';

  @override
  String get stageFinishing => 'Schließe ab …';

  @override
  String get stageLogin => 'Melde an …';

  @override
  String get startBackup => 'Backup starten';

  @override
  String get startOnBoot => 'Beim Booten starten';

  @override
  String get statePaused => 'Pausiert';

  @override
  String get stateRunning => 'Läuft';

  @override
  String get stateStopped => 'Gestoppt';

  @override
  String get stateUnknown => 'Unbekannt';

  @override
  String stoppedCount(int count) {
    return '$count gestoppt';
  }

  @override
  String get storage => 'Speicher';

  @override
  String get storageLocations => 'Speicherorte';

  @override
  String get storageTypeDir => 'Verzeichnis';

  @override
  String get swap => 'Swap';

  @override
  String get switchServer => 'Server wechseln';

  @override
  String get taskAptUpdate => 'Paketlisten aktualisieren';

  @override
  String get taskBackup => 'Backup';

  @override
  String get taskClone => 'Klonen';

  @override
  String get taskConsole => 'Konsole';

  @override
  String get taskCreate => 'Erstellen';

  @override
  String get taskDestroy => 'Löschen';

  @override
  String get taskLog => 'Aufgabenprotokoll';

  @override
  String get taskMigrate => 'Migrieren';

  @override
  String get taskReboot => 'Neustart';

  @override
  String get taskRestore => 'Wiederherstellen';

  @override
  String get taskResume => 'Fortsetzen';

  @override
  String get taskRollback => 'Snapshot zurücksetzen';

  @override
  String get taskShutdown => 'Herunterfahren';

  @override
  String get taskSnapshot => 'Snapshot';

  @override
  String get taskStart => 'Start';

  @override
  String get taskStartAll => 'Alle starten';

  @override
  String get taskStop => 'Stopp';

  @override
  String get taskStopAll => 'Alle stoppen';

  @override
  String get taskSuspend => 'Pausieren';

  @override
  String get tasksTitle => 'Aufgaben';

  @override
  String get template => 'Vorlage';

  @override
  String get terminalCloseSession => 'Sitzung schließen';

  @override
  String get terminalClosed => 'Sitzung beendet';

  @override
  String terminalConnecting(String name) {
    return 'Verbinde mit $name …';
  }

  @override
  String get terminalCtrlHint => 'Strg gilt für die nächste Taste';

  @override
  String get terminalFontBigger => 'Größere Schrift';

  @override
  String get terminalFontSmaller => 'Kleinere Schrift';

  @override
  String get terminalInterrupt => 'Abbrechen (Strg+C)';

  @override
  String get terminalIntro =>
      'Öffne eine Shell auf einem Node oder die Konsole eines laufenden Containers. VMs nutzen die grafische Konsole im Browser.';

  @override
  String get terminalKeyDown => 'Pfeil nach unten';

  @override
  String get terminalKeyLeft => 'Pfeil nach links';

  @override
  String get terminalKeyRight => 'Pfeil nach rechts';

  @override
  String get terminalKeyUp => 'Pfeil nach oben';

  @override
  String get terminalKeyboard => 'Tastatur ein- oder ausblenden';

  @override
  String get terminalNewSession => 'Neue Sitzung';

  @override
  String get terminalNoTargets => 'Kein Node oder laufender Container verfügbar';

  @override
  String terminalNodeShell(String node) {
    return 'Shell auf $node';
  }

  @override
  String get terminalNodeShellHint => 'Node-Shell';

  @override
  String get terminalReconnect => 'Neu verbinden';

  @override
  String get terminalTitle => 'Terminal';

  @override
  String get terminalVmHint => 'VM · grafische Konsole im Browser';

  @override
  String get tfaInvalid => 'Code nicht akzeptiert';

  @override
  String get tfaRecoveryHint => 'Gib einen deiner Wiederherstellungsschlüssel ein.';

  @override
  String get tfaTitle => 'Zwei-Faktor-Authentifizierung';

  @override
  String get tfaTotpHint => 'Gib den Code aus deiner Authenticator-App ein.';

  @override
  String get tfaUseRecovery => 'Wiederherstellungsschlüssel verwenden';

  @override
  String get tfaUseTotp => 'Authenticator-Code verwenden';

  @override
  String get tfaWebauthnUnsupported =>
      'Dieses Konto nutzt als zweiten Faktor nur WebAuthn/Passkeys, was die App noch nicht unterstützt. Richte TOTP in der Proxmox-Weboberfläche ein oder nutze einen API-Token.';

  @override
  String get themeDark => 'Dunkel';

  @override
  String get themeLight => 'Hell';

  @override
  String get themeSystem => 'System';

  @override
  String get themeTitle => 'Design';

  @override
  String todayAt(String time) {
    return 'Heute, $time';
  }

  @override
  String get tokenHelpBody =>
      '1. Öffne in der Proxmox-Weboberfläche Rechenzentrum → Berechtigungen → API-Token → Hinzufügen.\n2. Wähle einen Benutzer (z. B. root@pam) und eine Token-ID (z. B. gatget).\n3. Kopiere das Secret – es wird nur einmal angezeigt.\n4. Bei aktivierter Privilegientrennung gib dem Token unter Rechenzentrum → Berechtigungen eine Rolle, z. B. PVEAuditor (nur lesen) oder PVEVMUser (Ein/Aus und Konsole).\n\nDie Token-ID hat die Form benutzer@realm!tokenid.';

  @override
  String get tokenHelpTitle => 'Wie erstelle ich einen API-Token?';

  @override
  String get tokenIdInvalid => 'Format: benutzer@realm!tokenid';

  @override
  String get tokenIdLabel => 'Token-ID';

  @override
  String get tokenSecretLabel => 'Secret';

  @override
  String get trademarkNote =>
      'Proxmox® ist eine eingetragene Marke der Proxmox Server Solutions GmbH. GATGET Node ist ein unabhängiges Open-Source-Projekt und steht in keiner Verbindung zu ihr.';

  @override
  String get tryDemo => 'Demo ausprobieren';

  @override
  String get type => 'Typ';

  @override
  String get typeContainer => 'Container (LXC)';

  @override
  String get typeVm => 'Virtuelle Maschine (QEMU)';

  @override
  String get unprivileged => 'Unprivilegiert';

  @override
  String updatedMinutesAgo(int minutes) {
    return 'Aktualisiert vor $minutes Min.';
  }

  @override
  String updatedSecondsAgo(int seconds) {
    return 'Aktualisiert vor $seconds Sek.';
  }

  @override
  String uptimeLabel(String uptime) {
    return 'Laufzeit $uptime';
  }

  @override
  String usedOf(String used, String total) {
    return '$used von $total belegt';
  }

  @override
  String get usernameHelper => 'Mit Realm, z. B. root@pam oder admin@pve';

  @override
  String get usernameLabel => 'Benutzername';

  @override
  String get usernameRequired => 'Bitte den Benutzernamen eingeben';

  @override
  String get verified => 'Verifiziert';

  @override
  String get vmConsoleDemo =>
      'Die grafische VM-Konsole öffnet sich in der Proxmox-Weboberfläche – in der Demo nicht verfügbar.';

  @override
  String wearout(String value) {
    return 'Verschleiß $value';
  }

  @override
  String get welcomeDemoHint => 'Die Demo nutzt realistische Beispieldaten und braucht keinen Server.';

  @override
  String get welcomeFeature1 =>
      'Auslastung, Instanzen und Backups auf einen Blick – starten, stoppen oder Konsole öffnen mit einem Tipp.';

  @override
  String get welcomeFeature1Title => 'Dein Homelab in der Hosentasche';

  @override
  String get welcomeFeature2 =>
      'Direkte HTTPS-Verbindung mit Zertifikat-Pinning. Secrets bleiben im sicheren Speicher deines Geräts.';

  @override
  String get welcomeFeature2Title => 'Von Grund auf sicher';

  @override
  String get welcomeFeature3 => 'Kostenlos und quelloffen. Kein Konto, keine Cloud, keine Telemetrie, keine Werbung.';

  @override
  String get welcomeFeature3Title => 'Frei & privat';

  @override
  String get welcomeSubtitle => 'Der moderne, quelloffene Begleiter für Proxmox VE.';

  @override
  String get welcomeTitle => 'Willkommen bei GATGET Node';

  @override
  String get yes => 'Ja';

  @override
  String yesterdayAt(String time) {
    return 'Gestern, $time';
  }

  @override
  String get zfsPool => 'ZFS-Pool';
}
