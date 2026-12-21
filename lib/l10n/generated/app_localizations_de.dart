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
  String get accessHint => 'Lege ein root-Passwort, einen SSH-Schlüssel oder beides fest.';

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
  String get add => 'Hinzufügen';

  @override
  String get addCommandTitle => 'Befehl speichern';

  @override
  String get addDemoServer => 'Demo-Server hinzufügen';

  @override
  String get addDemoServerHint => 'Simuliertes Homelab mit Beispieldaten';

  @override
  String get addFavorite => 'Zu Favoriten hinzufügen';

  @override
  String get addGib => 'Hinzufügen';

  @override
  String get addInterface => 'Schnittstelle hinzufügen';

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
  String alertBackupFailed(String name) {
    return 'Backup von $name fehlgeschlagen';
  }

  @override
  String alertBackupJobFailed(String node) {
    return 'Backup-Job auf $node fehlgeschlagen';
  }

  @override
  String alertBackupOverdue(String name) {
    return 'Backup von $name ist überfällig';
  }

  @override
  String get alertConnection => 'Server nicht erreichbar';

  @override
  String alertDiskFailed(String disk) {
    return '$disk: SMART-Prüfung fehlgeschlagen';
  }

  @override
  String alertDiskTemperature(String disk) {
    return '$disk ist sehr warm';
  }

  @override
  String alertDiskWear(String disk, int used) {
    return '$disk: $used % der Lebensdauer verbraucht';
  }

  @override
  String alertNodeOffline(String node) {
    return 'Node $node ist offline';
  }

  @override
  String get alertNodeOfflineHint => 'Seine Instanzen sind über diesen Cluster nicht erreichbar';

  @override
  String alertStorageFull(String storage, String percent) {
    return '$storage ist zu $percent belegt';
  }

  @override
  String alertZfs(String pool, String health) {
    return 'ZFS-Pool $pool ist $health';
  }

  @override
  String get alertsCollapse => 'Warnungen ausblenden';

  @override
  String alertsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Hinweise', one: '1 Hinweis');
    return '$_temp0';
  }

  @override
  String alertsCritical(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Warnungen', one: '1 Warnung');
    return '$_temp0';
  }

  @override
  String get alertsExpand => 'Warnungen anzeigen';

  @override
  String alertsSummaryCritical(int count) {
    return '$count kritisch';
  }

  @override
  String alertsSummaryInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Hinweise', one: '1 Hinweis');
    return '$_temp0';
  }

  @override
  String alertsSummaryWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Warnungen', one: '1 Warnung');
    return '$_temp0';
  }

  @override
  String allocated(String size) {
    return '$size zugewiesen';
  }

  @override
  String get alreadyDownloaded => 'Bereits auf diesem Speicher';

  @override
  String andMore(int count) {
    return '… und $count weitere';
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
  String archiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Archive',
      one: '1 Archiv',
      zero: 'keine Archive',
    );
    return '$_temp0';
  }

  @override
  String get archiveDelete => 'Archiv löschen';

  @override
  String get archiveDeleteBody => 'Das Archiv wird dauerhaft gelöscht. Es kann danach nicht wiederhergestellt werden.';

  @override
  String get archiveDeleteHint => 'Entfernt dieses Archiv dauerhaft.';

  @override
  String get archiveDeleteProtected => 'Geschützte Archive können nicht gelöscht werden. Hebe zuerst den Schutz auf.';

  @override
  String archiveDeleteTitle(String name) {
    return 'Backup von $name löschen?';
  }

  @override
  String get archiveDeleted => 'Archiv gelöscht';

  @override
  String get archiveEncrypted => 'verschlüsselt';

  @override
  String get archiveProtect => 'Schützen';

  @override
  String get archiveProtectHint => 'Wird nie durch Aufbewahrungsregeln oder Bereinigungen entfernt.';

  @override
  String get archiveProtected => 'Geschützt';

  @override
  String get archiveProtectedDone => 'Archiv geschützt';

  @override
  String get archiveUnprotect => 'Schutz aufheben';

  @override
  String get archiveUnprotectBody =>
      'Ohne Schutz kann der nächste Backup-Lauf oder eine Bereinigung dieses Archiv gemäß den Aufbewahrungsregeln löschen.';

  @override
  String get archiveUnprotectHint => 'Aufbewahrungsregeln können es danach entfernen.';

  @override
  String get archiveUnprotectedDone => 'Schutz aufgehoben';

  @override
  String archivesSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Archive', one: '1 Archiv');
    return '$_temp0 · $size';
  }

  @override
  String get authApiToken => 'API-Token';

  @override
  String get authMethodLabel => 'Anmelden mit';

  @override
  String get authPassword => 'Passwort';

  @override
  String get back => 'Zurück';

  @override
  String backupAllExcept(String ids) {
    return 'Alle außer $ids';
  }

  @override
  String get backupAllGuests => 'Alle Instanzen';

  @override
  String get backupAllNodes => 'Alle Knoten';

  @override
  String get backupComment => 'Kommentar';

  @override
  String get backupCoverageUnknown => 'Auftragszuordnung unbekannt';

  @override
  String backupDone(String name) {
    return 'Backup von $name abgeschlossen';
  }

  @override
  String get backupExcludeHint => 'Ausschließen (optional):';

  @override
  String get backupFailed => 'Backup fehlgeschlagen';

  @override
  String get backupHealthFailed => 'Fehlgeschlagen';

  @override
  String get backupHealthNoArchive => 'Kein Archiv';

  @override
  String get backupHealthNotCovered => 'Kein Auftrag';

  @override
  String get backupHealthOk => 'Aktuell';

  @override
  String get backupHealthOverdue => 'Überfällig';

  @override
  String get backupHint => 'Snapshot-Modus mit zstd-Kompression. Die Instanz läuft weiter.';

  @override
  String get backupIncludeHint => 'Diese Instanzen sichern:';

  @override
  String get backupIncompleteNote =>
      'Einige Backup-Daten konnten nicht gelesen werden (fehlende Berechtigungen oder nicht erreichbarer Speicher). Diese Teile werden als unbekannt angezeigt – nicht als fehlend.';

  @override
  String backupJobDisable(String id) {
    return '$id deaktivieren';
  }

  @override
  String get backupJobDisabled => 'deaktiviert';

  @override
  String backupJobDisabledDone(String id) {
    return '$id deaktiviert';
  }

  @override
  String get backupJobEdit => 'Auftrag bearbeiten';

  @override
  String backupJobEnable(String id) {
    return '$id aktivieren';
  }

  @override
  String backupJobEnabled(String id) {
    return '$id aktiviert';
  }

  @override
  String get backupJobNew => 'Neuer Auftrag';

  @override
  String get backupJobOptions => 'Optionen';

  @override
  String get backupJobSaved => 'Backup-Auftrag gespeichert';

  @override
  String backupJobStartedOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Backup auf $count Knoten gestartet',
      one: 'Backup auf 1 Knoten gestartet',
    );
    return '$_temp0 – verfolge es in der Aufgabenliste.';
  }

  @override
  String get backupJobs => 'Backup-Aufträge';

  @override
  String get backupJobsUnreadable => 'Backup-Aufträge konnten nicht gelesen werden. Dafür ist Sys.Audit auf / nötig.';

  @override
  String get backupLastRun => 'Letzter Lauf';

  @override
  String backupLastTaskFailed(String when) {
    return 'Backup fehlgeschlagen $when';
  }

  @override
  String backupLatestArchive(String when, String storage) {
    return 'Zuletzt $when auf $storage';
  }

  @override
  String get backupManagement => 'Backup-Verwaltung';

  @override
  String get backupManagementHint => 'Aufträge, Zeitpläne, Aufbewahrung, Archive';

  @override
  String get backupModeSnapshot => 'Snapshot';

  @override
  String get backupModeStop => 'Stoppen';

  @override
  String get backupModeSuspend => 'Pausieren';

  @override
  String get backupNextRun => 'Nächster Lauf';

  @override
  String backupNextRuns(String times) {
    return 'Nächste: $times';
  }

  @override
  String get backupNoArchiveFound => 'Kein Archiv gefunden';

  @override
  String get backupNoJobs => 'Noch keine Backup-Aufträge. Ohne Auftrag sichert Proxmox nichts automatisch.';

  @override
  String get backupNoProblems => 'Keine Backup-Probleme gefunden.';

  @override
  String get backupNoStorage => 'Auf diesem Node ist kein Speicher für Backups verfügbar.';

  @override
  String get backupNoTargets => 'Kein Speicher für Backups gefunden.';

  @override
  String backupOnNode(String node) {
    return 'nur auf $node';
  }

  @override
  String get backupPickAtLeastOne => 'Wähle mindestens eine Instanz.';

  @override
  String get backupPickGuest => 'Welche Instanz sichern?';

  @override
  String backupPool(String pool) {
    return 'Pool $pool';
  }

  @override
  String get backupPoolName => 'Pool-Name';

  @override
  String get backupProblemsOnly => 'Probleme';

  @override
  String get backupRecentRuns => 'Letzte Backup-Aufgaben';

  @override
  String backupRunNodes(String nodes) {
    return 'Knoten: $nodes';
  }

  @override
  String get backupRunNow => 'Jetzt ausführen';

  @override
  String get backupRunNowBody =>
      'Startet den Auftrag einmalig mit seinen gespeicherten Einstellungen. Der Zeitplan bleibt unverändert.';

  @override
  String backupRunNowTitle(String name) {
    return '„$name“ jetzt ausführen?';
  }

  @override
  String backupSchedule(String schedule, String storage) {
    return 'Zeitplan $schedule · nach $storage';
  }

  @override
  String get backupScheduleCustom => 'Zeitplan (Proxmox-Format)';

  @override
  String get backupScheduleHelp => 'z. B. 03:00 · mon..fri 22:30 · sat,sun 04:00';

  @override
  String get backupScheduleLabel => 'Zeitplan';

  @override
  String get backupSchedulePreviewUnavailable =>
      'Keine Vorschau für diesen Zeitplan – Proxmox prüft ihn beim Speichern.';

  @override
  String backupScheduleZone(String zone) {
    return 'Proxmox führt ihn in der Server-Zeitzone ($zone) aus; die Zeiten oben sind in deiner Gerätezeit angegeben.';
  }

  @override
  String get backupSelectAll => 'Alle';

  @override
  String get backupSelectInclude => 'Ausgewählte';

  @override
  String get backupSelectPool => 'Pool';

  @override
  String get backupSelection => 'Instanzen';

  @override
  String backupStarted(String name) {
    return 'Backup von $name gestartet';
  }

  @override
  String get backupStatusExplained =>
      '„Aktuell“ heißt: Ein aktuelles Archiv ist vorhanden. Ob es sich wiederherstellen lässt, ist nur bei Archiven bestätigt, die Proxmox Backup Server verifiziert hat. Fehler werden einer Instanz nur zugeordnet, wenn die Aufgabe allein zu ihr gehört.';

  @override
  String get backupTabArchives => 'Archive';

  @override
  String get backupTabGuests => 'Instanzen';

  @override
  String get backupTabJobs => 'Aufträge';

  @override
  String get backupTarget => 'Zielspeicher';

  @override
  String get backupTargets => 'Backup-Ziele';

  @override
  String get backupTimezone => 'Zeitzone';

  @override
  String backupTitle(String name) {
    return '$name sichern';
  }

  @override
  String get backups => 'Backups';

  @override
  String balloonAboveMemory(int balloon) {
    return 'Der Mindest-Arbeitsspeicher (Ballooning, $balloon MiB) ist größer als der neue Wert. Senke ihn zuerst in der Weboberfläche.';
  }

  @override
  String get bootCdFirst => 'Zuerst CD/ISO';

  @override
  String get bootCdFirstHint => 'Startet immer das ISO; nach der Installation umstellen';

  @override
  String get bootDiskFirst => 'Zuerst Festplatte';

  @override
  String get bootDiskFirstHint => 'Startet den Installer nur, solange die Festplatte leer ist';

  @override
  String get bootOrder => 'Bootreihenfolge';

  @override
  String bridge(String bridge) {
    return 'Bridge $bridge';
  }

  @override
  String get bridgeLabel => 'Bridge';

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
  String get checksum => 'Prüfsumme';

  @override
  String get checksumHint =>
      'Proxmox prüft die Datei nach dem Download und löscht sie, wenn die Prüfsumme nicht passt.';

  @override
  String get checksumOptional => 'Prüfsumme (empfohlen)';

  @override
  String get chooseTemplate => 'Wähle eine Vorlage';

  @override
  String get clear => 'Leeren';

  @override
  String get clearFilters => 'Filter zurücksetzen';

  @override
  String get clone => 'Klonen';

  @override
  String cloneDone(String name, int vmid) {
    return '$name ($vmid) erstellt';
  }

  @override
  String get cloneHint => 'Vollständige Kopie erstellen';

  @override
  String get cloneMode => 'Klon-Art';

  @override
  String cloneOf(String name) {
    return '$name klonen';
  }

  @override
  String get cloneRunningHint =>
      'Die Instanz läuft. Container lassen sich im laufenden Betrieb nur klonen, wenn ihr Speicher Snapshots unterstützt.';

  @override
  String get cloneTemplateHint => 'Instanz aus dieser Vorlage erstellen';

  @override
  String cloneTitle(String name, int vmid) {
    return '$name nach $vmid klonen';
  }

  @override
  String get close => 'Schließen';

  @override
  String get commandInserted => 'Eingefügt. Drücke Enter, um ihn auszuführen.';

  @override
  String get commandLabel => 'Bezeichnung';

  @override
  String get commandNoSecrets =>
      'Eine Zeile. Speichere hier keine Passwörter oder Tokens; gespeicherte Befehle sind nicht verschlüsselt.';

  @override
  String get commandText => 'Befehl';

  @override
  String get configSaved => 'Konfiguration gespeichert';

  @override
  String get configSavedRunning => 'Gespeichert. Manche Änderungen gelten evtl. erst nach einem Neustart.';

  @override
  String get configuration => 'Konfiguration';

  @override
  String get configurationHint => 'CPU, Arbeitsspeicher, Festplatten, Netzwerk';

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
  String confirmTarget(String server, String node) {
    return 'Server: $server · Knoten: $node';
  }

  @override
  String get connect => 'Verbinden';

  @override
  String get console => 'Konsole';

  @override
  String containerCreated(String name) {
    return 'Container $name erstellt';
  }

  @override
  String get containerTemplate => 'CT-Vorlage';

  @override
  String get copied => 'Kopiert';

  @override
  String copiedValue(String value) {
    return '$value kopiert';
  }

  @override
  String get copy => 'Kopieren';

  @override
  String get cores => 'CPU-Kerne';

  @override
  String coresCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Kerne', one: '1 Kern');
    return '$_temp0';
  }

  @override
  String get cpu => 'CPU';

  @override
  String get cpuAndMemory => 'CPU & Arbeitsspeicher';

  @override
  String get cpuLastHour => 'CPU · letzte Stunde';

  @override
  String get create => 'Erstellen';

  @override
  String get createBackup => 'Jetzt sichern';

  @override
  String createContainerTitle(int vmid, String name) {
    return 'CT $vmid ($name) erstellen';
  }

  @override
  String get createInstance => 'Erstellen';

  @override
  String get createTaskHint =>
      'Proxmox führt das Erstellen als Task aus. Du kannst Fortschritt und Log verfolgen; erst wenn Proxmox den Erfolg bestätigt, wird er angezeigt.';

  @override
  String createVmTitle(int vmid, String name) {
    return 'VM $vmid ($name) erstellen';
  }

  @override
  String get created => 'Erstellt';

  @override
  String get credentialsIdentityChanged =>
      'Adresse, Port, Benutzer oder Anmeldeart geändert: Gib die Zugangsdaten erneut ein. Gespeicherte Zugangsdaten werden nur für das Ziel verwendet, für das sie eingegeben wurden.';

  @override
  String dataAsOf(String time) {
    return 'Daten von $time';
  }

  @override
  String dateAt(String date, String time) {
    return '$date, $time';
  }

  @override
  String get decrease => 'Verringern';

  @override
  String get delete => 'Löschen';

  @override
  String get deleteCommandTitle => 'Diesen Befehl löschen?';

  @override
  String get deleteGuest => 'Löschen';

  @override
  String get deleteGuestBackupsKept => 'Vorhandene Backups bleiben erhalten.';

  @override
  String get deleteGuestBody => 'Das kann nicht rückgängig gemacht werden.';

  @override
  String get deleteGuestDisks => 'Alle Festplatten dieser Instanz werden gelöscht, auch nicht referenzierte.';

  @override
  String get deleteGuestHint => 'Entfernt die Instanz und ihre Festplatten';

  @override
  String get deleteGuestJobs => 'Sie wird aus Backup-Jobs, Replikation und HA entfernt.';

  @override
  String deleteGuestTitle(String name) {
    return '$name löschen?';
  }

  @override
  String get deleteNeedsStop => 'Nur gestoppte Instanzen können gelöscht werden. Fahre sie zuerst herunter.';

  @override
  String get deleteNeedsStopShort => 'Stoppe die Instanz zuerst';

  @override
  String get deletePermanently => 'Endgültig löschen';

  @override
  String get deleteServerBody =>
      'Die Verbindung und ihre gespeicherten Zugangsdaten werden von diesem Gerät entfernt. Auf dem Server ändert sich nichts.';

  @override
  String deleteServerTitle(String name) {
    return '$name entfernen?';
  }

  @override
  String get deleteSnapshot => 'Snapshot löschen';

  @override
  String get deleteSnapshotBody => 'Du kannst danach nicht mehr zu diesem Zustand zurückkehren.';

  @override
  String get deleteSnapshotHint => 'Der aktuelle Zustand bleibt unverändert';

  @override
  String deleteSnapshotTitle(String snapshot) {
    return 'Snapshot $snapshot löschen?';
  }

  @override
  String get demoBadge => 'Demo';

  @override
  String get demoServerSubtitle => 'Demo · simuliertes Homelab';

  @override
  String get descriptionOptional => 'Beschreibung (optional)';

  @override
  String get diagnosticsClear => 'Protokoll leeren';

  @override
  String get diagnosticsClearConfirm => 'Alle Diagnoseeinträge auf diesem Gerät löschen?';

  @override
  String get diagnosticsCleared => 'Protokoll geleert';

  @override
  String get diagnosticsCopied => 'Bericht in die Zwischenablage kopiert';

  @override
  String get diagnosticsCopy => 'Bericht kopieren';

  @override
  String get diagnosticsEmpty => 'Noch keine Einträge.';

  @override
  String diagnosticsErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fehler',
      one: '1 Fehler',
      zero: 'keine Fehler',
    );
    return '$_temp0';
  }

  @override
  String diagnosticsEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Einträge', one: '1 Eintrag');
    return '$_temp0';
  }

  @override
  String get diagnosticsIntro =>
      'Die App führt ein kleines Protokoll über Verbindungs-, Netzwerk- und Terminal-Ereignisse sowie Fehler, nur auf diesem Gerät. Nichts wird automatisch gesendet: Du entscheidest, ob du den Bericht teilst.';

  @override
  String get diagnosticsPreview => 'Neueste Einträge';

  @override
  String get diagnosticsPrivacy =>
      'Vor dem Speichern bereinigt: keine Passwörter, Tokens, Adressen, Server-, Knoten- oder Gastnamen und keine Terminal-Ein- oder -Ausgaben.';

  @override
  String get diagnosticsReportSubject => 'GATGET Node Diagnose';

  @override
  String get diagnosticsShare => 'Bericht teilen';

  @override
  String get diagnosticsSubtitle => 'Lokales Fehlerprotokoll für Fehlerberichte';

  @override
  String get diagnosticsTitle => 'Diagnose';

  @override
  String get disabled => 'Deaktiviert';

  @override
  String get disk => 'Disk';

  @override
  String diskResized(String disk) {
    return '$disk vergrößert';
  }

  @override
  String get diskSize => 'Festplattengröße (GiB)';

  @override
  String get diskUnknown => 'Unbekannt';

  @override
  String get disks => 'Festplatten';

  @override
  String get download => 'Herunterladen';

  @override
  String downloadDone(String file) {
    return '$file heruntergeladen';
  }

  @override
  String get downloadHint => 'Der Node lädt die Datei direkt auf einen Speicher';

  @override
  String get downloadIso => 'ISO herunterladen';

  @override
  String get downloadSecurityHint =>
      'Es wird nur HTTPS mit Zertifikatsprüfung verwendet. Übernimm URL und Prüfsumme von der offiziellen Seite des Anbieters.';

  @override
  String get downloadTemplates => 'Vorlagen herunterladen';

  @override
  String get downloadTitle => 'ISO / Vorlage herunterladen';

  @override
  String get downloadUrl => 'HTTPS-URL';

  @override
  String downloadingFile(String file) {
    return '$file herunterladen';
  }

  @override
  String durationDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(days, locale: localeName, other: '$days Tage', one: '1 Tag');
    return '$_temp0';
  }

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
  String durationHours(int hours) {
    return '$hours Std.';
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
  String get editCommandTitle => 'Befehl bearbeiten';

  @override
  String get editConfiguration => 'Konfiguration bearbeiten';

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
  String get favoriteMissing => 'Auf diesem Server nicht gefunden';

  @override
  String get favorites => 'Favoriten';

  @override
  String get favoritesEmpty => 'Markiere Instanzen mit dem Stern, um sie hier zu sehen.';

  @override
  String get fileName => 'Dateiname';

  @override
  String get filterAll => 'Alle';

  @override
  String get filterRunning => 'Laufend';

  @override
  String get filterStopped => 'Gestoppt';

  @override
  String get firewall => 'Firewall';

  @override
  String get firewallHint => 'Proxmox-Firewall-Regeln auf diese Schnittstelle anwenden';

  @override
  String get firmware => 'Firmware';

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
  String freeRam(String free) {
    return '$free RAM frei';
  }

  @override
  String get fromUrlTab => 'Von URL';

  @override
  String get fullClone => 'Vollständig';

  @override
  String get fullCloneHint => 'Unabhängige Kopie aller Festplatten; braucht den vollen Speicherplatz.';

  @override
  String get gatewayOptional => 'Gateway (optional)';

  @override
  String get general => 'Allgemein';

  @override
  String growDisk(String disk) {
    return '$disk vergrößern';
  }

  @override
  String get growDiskAction => 'Festplatte vergrößern';

  @override
  String get guestAgent => 'QEMU Guest Agent';

  @override
  String get guestAgentHint => 'Aktivieren, wenn du den qemu-guest-agent in der VM installierst';

  @override
  String guestDeleted(String name) {
    return '$name gelöscht';
  }

  @override
  String get hapticsHint => 'Kurze Vibration bei Aktionen und Bestätigungen';

  @override
  String get hapticsTitle => 'Haptisches Feedback';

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
  String get historyAverage => 'Durchschnitt';

  @override
  String historyClusterSource(String step) {
    return 'Proxmox-RRD-Daten aller Online-Knoten, gemittelt je $step.';
  }

  @override
  String get historyCpu => 'CPU-Auslastung';

  @override
  String get historyDay => 'Tag';

  @override
  String get historyHour => 'Stunde';

  @override
  String get historyIn => 'Eingehend';

  @override
  String get historyLatest => 'Aktuell';

  @override
  String get historyMemory => 'Arbeitsspeicher';

  @override
  String historyMemoryOf(String used, String total) {
    return '$used von $total';
  }

  @override
  String get historyMonth => 'Monat';

  @override
  String get historyNetwork => 'Netzwerkverkehr';

  @override
  String get historyNoData => 'Proxmox hat für diesen Zeitraum noch keine Daten.';

  @override
  String get historyOpen => 'Verlauf öffnen';

  @override
  String get historyOut => 'Ausgehend';

  @override
  String get historyPeak => 'Spitze';

  @override
  String historySource(String node, String step) {
    return 'Proxmox-RRD-Daten von $node, gemittelt je $step.';
  }

  @override
  String get historyTitle => 'Verlauf';

  @override
  String get historyWeek => 'Woche';

  @override
  String get historyYear => 'Jahr';

  @override
  String get hostname => 'Hostname';

  @override
  String get hostnameHint => 'z. B. web-01';

  @override
  String get ifaceBond => 'Bond';

  @override
  String get ifaceBridge => 'Bridge';

  @override
  String get ifaceBridgeVlanAware => 'Bridge, VLAN-fähig';

  @override
  String ifaceGateway(String address) {
    return 'Gateway $address';
  }

  @override
  String get ifaceInactive => 'Inaktiv';

  @override
  String ifaceOn(String device) {
    return 'auf $device';
  }

  @override
  String get ifacePending => 'Ausstehend';

  @override
  String get ifacePort => 'Netzwerkport';

  @override
  String ifacePorts(String ports) {
    return 'Ports $ports';
  }

  @override
  String get ifaceThisApp => 'Diese App';

  @override
  String ifaceVlan(String id) {
    return 'VLAN $id';
  }

  @override
  String get inactive => 'Inaktiv';

  @override
  String get includeRam => 'RAM einschließen';

  @override
  String get includeRamHint => 'Sichert den laufenden Zustand; dauert länger und braucht Platz für den RAM';

  @override
  String get increase => 'Erhöhen';

  @override
  String get instance => 'Instanz';

  @override
  String instanceNotFound(int vmid) {
    return 'Instanz $vmid nicht gefunden';
  }

  @override
  String get instances => 'Instanzen';

  @override
  String interfaceRemoved(String key) {
    return '$key entfernt';
  }

  @override
  String interfaceSaved(String key) {
    return '$key gespeichert';
  }

  @override
  String get invalidNumber => 'Ungültige Zahl';

  @override
  String ioWait(String value) {
    return 'IO-Wartezeit $value';
  }

  @override
  String get ipAddressCidr => 'Adresse/Präfix';

  @override
  String ipNone(String family) {
    return 'kein $family';
  }

  @override
  String get ipOff => 'Aus';

  @override
  String get ipStatic => 'Statisch';

  @override
  String get isoImage => 'ISO-Image';

  @override
  String get jobRunNotFound => 'Kein Lauf gefunden';

  @override
  String get jobRunUnknown => 'Nicht zuordenbar';

  @override
  String get jobRunUnknownHint =>
      'Der letzte Lauf wird nur angezeigt, wenn er diesem Auftrag eindeutig zugeordnet werden kann (tägliche oder wöchentliche Zeitpläne).';

  @override
  String get keepDaily => 'Täglich';

  @override
  String get keepHourly => 'Stündlich';

  @override
  String get keepLast => 'Letzte';

  @override
  String get keepMonthly => 'Monatlich';

  @override
  String get keepSecretHint => 'Leer lassen, um den gespeicherten Wert zu behalten';

  @override
  String get keepWeekly => 'Wöchentlich';

  @override
  String get keepYearly => 'Jährlich';

  @override
  String get languageSystem => 'Systemsprache';

  @override
  String get languageTitle => 'Sprache';

  @override
  String lastBackupAt(String time) {
    return 'Letztes Backup: $time';
  }

  @override
  String get legalese => '© GATGET-Mitwirkende · Apache License 2.0';

  @override
  String get licenses => 'Open-Source-Lizenzen';

  @override
  String get linkedClone => 'Verknüpft';

  @override
  String get linkedCloneHint =>
      'Teilt die Festplatten der Vorlage; schnell und klein, aber die Vorlage muss erhalten bleiben.';

  @override
  String get linkedCloneOnlyTemplates => 'Verknüpfte Klone sind nur von Vorlagen möglich.';

  @override
  String get load => 'Auslastung';

  @override
  String loadAverage(String values) {
    return 'Last $values';
  }

  @override
  String get loadFailed => 'Daten konnten nicht vom Server geladen werden.';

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
  String lockedAs(String lock) {
    return 'gesperrt: $lock';
  }

  @override
  String get login => 'Anmelden';

  @override
  String loginTitle(String name) {
    return 'Bei $name anmelden';
  }

  @override
  String get lxcNetLiveHint => 'Netzwerkänderungen laufender Container gelten sofort.';

  @override
  String get lxcSnapshotHint =>
      'Container-Snapshots brauchen einen Speicher mit Snapshot-Unterstützung (z. B. ZFS, LVM-Thin, Ceph). Snapshots ersetzen keine Backups.';

  @override
  String get machine => 'Maschinentyp';

  @override
  String get manageServers => 'Server verwalten';

  @override
  String get memory => 'Arbeitsspeicher';

  @override
  String minutesLong(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Minuten', one: '1 Minute');
    return '$_temp0';
  }

  @override
  String missingPrivilege(String privilege) {
    return 'Deinem Konto fehlt die Berechtigung $privilege.';
  }

  @override
  String get mode => 'Modus';

  @override
  String get more => 'Mehr';

  @override
  String get moveUp => 'Nach oben';

  @override
  String get name => 'Name';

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
  String get nesting => 'Nesting';

  @override
  String get nestingHint => 'Nötig für aktuelle systemd-Distributionen und für Docker im Container';

  @override
  String get netChangeRunningHint => 'Der Gast läuft. Eine Netzwerkänderung kann deine Verbindung zu ihm unterbrechen.';

  @override
  String get network => 'Netzwerk';

  @override
  String get networkDevices => 'Netzwerkgeräte';

  @override
  String networkSemantics(String down, String up) {
    return 'Netzwerk: Empfang $down, Senden $up';
  }

  @override
  String get newContainer => 'Neuer Container';

  @override
  String get newContainerHint => 'Leichtgewichtiger Linux-Container (LXC)';

  @override
  String newSize(String size) {
    return 'Neue Größe: $size';
  }

  @override
  String get newVm => 'Neue virtuelle Maschine';

  @override
  String get newVmHint => 'Vollständige VM (QEMU/KVM) aus einem ISO-Image';

  @override
  String get newVmid => 'Neue ID (VMID)';

  @override
  String get next => 'Weiter';

  @override
  String get no => 'Nein';

  @override
  String get noAlerts => 'Keine Probleme erkannt';

  @override
  String get noBackups => 'Noch keine Backups dieser Instanz';

  @override
  String get noBackupsYet => 'Keine Backups gefunden';

  @override
  String get noBridges => 'Keine Netzwerk-Bridge auf diesem Node gefunden.';

  @override
  String get noDisks => 'Keine vergrößerbaren Festplatten';

  @override
  String get noInstances => 'Noch keine Instanzen auf diesem Server';

  @override
  String get noMatches => 'Keine Instanzen passen zum Filter';

  @override
  String get noMedium => 'Kein Medium';

  @override
  String get noMediumHint => 'ISO später einlegen oder über das Netzwerk booten';

  @override
  String get noNetworkDevices => 'Keine Netzwerkgeräte';

  @override
  String get noOnlineNode => 'Kein Node ist online.';

  @override
  String get noOnlineNodes => 'Kein Node ist online';

  @override
  String get noServer => 'Kein Server';

  @override
  String get noServerHint => 'Füge deinen Proxmox-VE-Server hinzu oder probiere die Demo aus.';

  @override
  String get noSnapshots => 'Noch keine Snapshots.';

  @override
  String noStorageFor(String content) {
    return 'Kein aktiver Speicher auf diesem Node akzeptiert „$content“.';
  }

  @override
  String get noStorages => 'Kein Speicher gefunden';

  @override
  String get noTasks => 'Keine aktuellen Aufgaben';

  @override
  String get noTemplates => 'Auf diesem Node gibt es noch keine Container-Vorlagen.';

  @override
  String get node => 'Node';

  @override
  String get nodeActions => 'Aktionen';

  @override
  String get nodeConnectionLost => 'Diese App verliert die Verbindung, bis der Knoten wieder da ist.';

  @override
  String get nodeCpuModel => 'Prozessor';

  @override
  String get nodeDisks => 'Laufwerke und ZFS';

  @override
  String nodeFailedTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fehlgeschlagene Aufgaben in 7 Tagen',
      one: '1 fehlgeschlagene Aufgabe in 7 Tagen',
    );
    return '$_temp0';
  }

  @override
  String get nodeKernel => 'Kernel';

  @override
  String get nodeNeedsPowerOn =>
      'Der Knoten startet nicht von selbst wieder (nur per Einschaltknopf, Wake-on-LAN oder IPMI).';

  @override
  String get nodeNetwork => 'Netzwerkschnittstellen';

  @override
  String get nodeNetworkReadOnly =>
      'Nur Anzeige. Änderungen am Netzwerk – besonders an der Schnittstelle, über die diese App verbunden ist – können die Verbindung zum Server trennen; nimm sie in der Proxmox-Weboberfläche vor, mit Konsolenzugang in Reichweite.';

  @override
  String get nodeNoDiskData => 'Keine Laufwerksdaten gemeldet.';

  @override
  String get nodeNoInterfaces => 'Keine Schnittstellen gemeldet.';

  @override
  String get nodeNoUpdates => 'Keine Updates verfügbar.';

  @override
  String get nodeOffline => 'Offline';

  @override
  String get nodePveVersion => 'Proxmox VE';

  @override
  String get nodeReboot => 'Knoten neu starten';

  @override
  String get nodeRebootBody =>
      'Proxmox fährt die laufenden Instanzen herunter (wie konfiguriert), startet den Host neu und startet Instanzen mit „Beim Booten starten“. Gib zur Bestätigung den Knotennamen ein.';

  @override
  String get nodeRebootHint => 'Startet den Host und alle laufenden Instanzen darauf neu.';

  @override
  String nodeRebootRequested(String node) {
    return 'Neustart von $node angefordert';
  }

  @override
  String nodeRebootTitle(String node) {
    return '$node neu starten?';
  }

  @override
  String get nodeRootFs => 'Systemlaufwerk';

  @override
  String nodeRunningGuests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count laufende Instanzen werden heruntergefahren',
      one: '1 laufende Instanz wird heruntergefahren',
      zero: 'Keine laufenden Instanzen',
    );
    return '$_temp0';
  }

  @override
  String get nodeSectionUnavailable => 'Gerade nicht verfügbar.';

  @override
  String get nodeShell => 'Knoten-Shell';

  @override
  String get nodeShutdown => 'Knoten herunterfahren';

  @override
  String get nodeShutdownBody =>
      'Proxmox fährt die laufenden Instanzen herunter und schaltet den Host aus. Gib zur Bestätigung den Knotennamen ein.';

  @override
  String get nodeShutdownHint => 'Schaltet den Host aus. Jemand muss ihn wieder einschalten.';

  @override
  String nodeShutdownRequested(String node) {
    return 'Herunterfahren von $node angefordert';
  }

  @override
  String nodeShutdownTitle(String node) {
    return '$node herunterfahren?';
  }

  @override
  String nodeSockets(int count) {
    return '$count Sockel';
  }

  @override
  String get nodeSystem => 'System';

  @override
  String get nodeTasks => 'Aufgaben auf diesem Knoten';

  @override
  String get nodeUpdates => 'Systemupdates';

  @override
  String nodeUpdatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Updates verfügbar',
      one: '1 Update verfügbar',
    );
    return '$_temp0';
  }

  @override
  String get nodeUpdatesReadOnly =>
      'Stand der letzten Paketlisten-Aktualisierung des Knotens. Installieren kannst du Updates über die Weboberfläche oder die Shell.';

  @override
  String get nodes => 'Nodes';

  @override
  String get notes => 'Notizen';

  @override
  String get notesEdit => 'Notizen bearbeiten';

  @override
  String get notesEmpty => 'Noch keine Notizen.';

  @override
  String get notesHint => 'Was hier läuft, wie man es erreicht, worauf zu achten ist …';

  @override
  String get notesSaved => 'Notizen gespeichert';

  @override
  String get online => 'Online';

  @override
  String get openInBrowser => 'Im Browser öffnen';

  @override
  String get openInBrowserHint => 'Proxmox-Weboberfläche';

  @override
  String get openInBrowserVmHint => 'Grafische Konsole (noVNC) in der Proxmox-Weboberfläche';

  @override
  String get operatingSystem => 'Betriebssystem';

  @override
  String get optional => 'Optional';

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
  String get outcomeUnknown => 'Unbekannt';

  @override
  String get outcomeWarning => 'Mit Warnungen';

  @override
  String get password => 'Passwort';

  @override
  String get passwordOrKeyRequired => 'Lege ein Passwort oder mindestens einen SSH-Schlüssel fest.';

  @override
  String get passwordRequired => 'Bitte das Passwort eingeben';

  @override
  String get paste => 'Einfügen';

  @override
  String get pasteMultilineBody =>
      'Jeder Zeilenumbruch kann sofort einen Befehl ausführen. Prüfe den Text, bevor du ihn einfügst.';

  @override
  String pasteMultilineTitle(int count) {
    return '$count Zeilen einfügen?';
  }

  @override
  String get pendingBackup => 'Sichert …';

  @override
  String get pendingClone => 'Wird geklont…';

  @override
  String get pendingDelete => 'Wird gelöscht…';

  @override
  String get pendingGeneric => 'Wird ausgeführt …';

  @override
  String get pendingReboot => 'Startet neu …';

  @override
  String pendingRestart(String keys) {
    return 'Wird erst nach einem Neustart wirksam: $keys';
  }

  @override
  String get pendingRestore => 'Wird wiederhergestellt…';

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
  String get period24Hours => '24 Stunden';

  @override
  String get period30Days => '30 Tage';

  @override
  String get period7Days => '7 Tage';

  @override
  String get permissionUnknownNote =>
      'Deine Berechtigungen konnten nicht geprüft werden. Proxmox entscheidet beim Ausführen.';

  @override
  String get physicalDisks => 'Physische Laufwerke';

  @override
  String get pressBackAgainToExit => 'Zum Beenden erneut zurück drücken';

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
  String get privacyPoint5 =>
      'Nur wenn du sie einschaltest, fragt die Update-Prüfung bei GitHub das neueste Release ab, ohne Konto. Das Diagnoseprotokoll bleibt auf dem Gerät, bis du es teilst.';

  @override
  String get privacySubtitle => 'Keine Telemetrie, keine Cloud';

  @override
  String get privacyTitle => 'Datenschutz';

  @override
  String get privileged => 'Privilegiert';

  @override
  String get privilegedNeedsSysModify => 'Privilegierte Container benötigen die Berechtigung Sys.Modify auf /.';

  @override
  String get privilegedWarning =>
      'Privilegierte Container können den Host gefährden, wenn sie kompromittiert werden. Nutze sie nur, wenn es nötig ist.';

  @override
  String get pruneChanged =>
      'Die Archivliste hat sich seit der Vorschau geändert. Es wurde nichts gelöscht – prüfe die Vorschau erneut.';

  @override
  String get pruneConfirmBody =>
      'Genau die Archive aus der Vorschau werden dauerhaft gelöscht. Hat sich die Liste inzwischen geändert, wird nichts gelöscht. Gib zur Bestätigung die Anzahl der Archive ein.';

  @override
  String pruneConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Archive entfernen?',
      one: '1 Archiv entfernen?',
    );
    return '$_temp0';
  }

  @override
  String pruneDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Archive entfernt',
      one: '1 Archiv entfernt',
    );
    return '$_temp0';
  }

  @override
  String get pruneExplained =>
      'Nur Vorschau: Es wird nichts gelöscht, bevor du bestätigst. Geschützte Archive werden nie entfernt.';

  @override
  String get pruneKeep => 'Bleibt';

  @override
  String get prunePickStorage => 'Wähle einen Speicher, um eine Bereinigung vorab zu prüfen.';

  @override
  String get prunePreview => 'Bereinigen';

  @override
  String get pruneRemove => 'Würde entfernt';

  @override
  String pruneRun(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Archive entfernen',
      one: '1 Archiv entfernen',
      zero: 'Nichts zu entfernen',
    );
    return '$_temp0';
  }

  @override
  String pruneSummary(int remove, int keep) {
    return 'Würde $remove entfernen · $keep behalten';
  }

  @override
  String get pruneUntouched => 'Unberührt (Name nicht im vzdump-Format)';

  @override
  String get quietCauseConsoleGetty =>
      'Hilft Enter nicht: Der Konsolenmodus „console“ braucht im Container einen Login-Dienst (getty) auf /dev/console.';

  @override
  String get quietCauseConsoleOff => 'Das Konsolengerät des Containers ist deaktiviert (console: 0).';

  @override
  String get quietCauseLoginPrompt =>
      'Ein Login-Prompt, der vor dem Verbinden ausgegeben wurde, wird nicht erneut angezeigt. Mit Enter erscheint er wieder.';

  @override
  String get quietCauseNoTty =>
      'Der Container hat keine Terminals (tty: 0). Setze tty auf mindestens 1 oder nutze den Konsolenmodus „shell“.';

  @override
  String get quietCauseNotConfirmed =>
      'Der Server hat die Konsolenanmeldung noch nicht bestätigt. Das deutet auf die Verbindung hin, nicht auf den Container. Verbinde dich neu.';

  @override
  String get quietCauseShell =>
      'Der Konsolenmodus „shell“ zeigt normalerweise sofort einen Prompt. Die Shell ist eventuell beschäftigt oder wartet auf eine Eingabe.';

  @override
  String get quietCauseTtyGetty =>
      'Hilft Enter nicht: Der Konsolenmodus „tty“ braucht im Container einen Login-Dienst (getty) auf tty1. Manche Minimal-Vorlagen haben keinen.';

  @override
  String quietConsoleSettings(String mode, int tty, int console) {
    return 'Konsolenmodus: $mode · tty: $tty · console: $console';
  }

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
  String get remove => 'Entfernen';

  @override
  String get removeFavorite => 'Aus Favoriten entfernen';

  @override
  String get removeInterfaceBody =>
      'Der Gast verliert diese Netzwerkverbindung sofort oder nach dem nächsten Neustart.';

  @override
  String removeInterfaceTitle(String key) {
    return '$key entfernen?';
  }

  @override
  String get repeatPassword => 'Passwort wiederholen';

  @override
  String get required => 'Pflichtfeld';

  @override
  String resizeDiskTitle(String disk, String name) {
    return '$disk von $name vergrößern';
  }

  @override
  String get resizeLxcHint =>
      'Festplatten können nur wachsen, nie schrumpfen. Proxmox vergrößert das Dateisystem des Containers automatisch.';

  @override
  String get resizeVmHint =>
      'Festplatten können nur wachsen, nie schrumpfen. Vergrößere danach Partition und Dateisystem in der VM.';

  @override
  String get resources => 'Ressourcen';

  @override
  String get restore => 'Wiederherstellen';

  @override
  String get restoreAsNew => 'Neue Instanz';

  @override
  String get restoreBackup => 'Backup wiederherstellen';

  @override
  String restoreDone(int vmid) {
    return 'Backup nach $vmid wiederhergestellt';
  }

  @override
  String get restoreFromArchiveHint => 'Ziel und Optionen wählst du auf der nächsten Seite.';

  @override
  String get restoreNeedsGuest =>
      'Die Instanz existiert nicht mehr. Stelle sie über die Proxmox-Weboberfläche wieder her.';

  @override
  String get restoreNeedsStop => 'Die Instanz muss gestoppt sein, bevor sie ersetzt werden kann.';

  @override
  String get restoreOverwriteAction => 'Durch Backup ersetzen';

  @override
  String restoreOverwriteBody(String date) {
    return 'Der aktuelle Zustand wird durch das Backup vom $date ersetzt. Das kann nicht rückgängig gemacht werden.';
  }

  @override
  String restoreOverwriteTitle(String name) {
    return '$name ersetzen?';
  }

  @override
  String get restoreReplace => 'Ersetzen';

  @override
  String restoreReplaceHint(String code) {
    return '$code wird mit dem Backup überschrieben. Die aktuellen Festplatten werden gelöscht.';
  }

  @override
  String get restoreTarget => 'Wiederherstellen als';

  @override
  String restoreTitle(int vmid) {
    return 'Backup nach $vmid wiederherstellen';
  }

  @override
  String get retention => 'Aufbewahrung';

  @override
  String get retentionEmpty => 'Setze mindestens einen Wert oder wähle „Alle behalten“.';

  @override
  String get retentionFromStorage => 'Einstellungen des Speichers';

  @override
  String get retentionHint =>
      'Aufbewahrungsregeln legen fest, welche älteren Archive Proxmox nach jedem Lauf entfernt.';

  @override
  String get retentionKeepAll => 'Alle behalten';

  @override
  String get retentionOwn => 'Eigene Aufbewahrung für diesen Auftrag';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get rollback => 'Zurücksetzen';

  @override
  String get rollbackBody =>
      'Alle Änderungen seit diesem Snapshot gehen verloren. Ein laufender Gast wird dafür gestoppt.';

  @override
  String rollbackDone(String snapshot) {
    return 'Auf $snapshot zurückgesetzt';
  }

  @override
  String get rollbackHint => 'Zu diesem Zustand zurückkehren';

  @override
  String rollbackTitle(String name, String snapshot) {
    return '$name auf $snapshot zurücksetzen?';
  }

  @override
  String get rootDisk => 'Speicher für die Root-Disk';

  @override
  String get rootPassword => 'root-Passwort';

  @override
  String runningCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count laufen', one: '1 läuft');
    return '$_temp0';
  }

  @override
  String get sameStorage => 'Gleicher Speicher wie die Quelle';

  @override
  String get save => 'Speichern';

  @override
  String get saveAndTest => 'Testen & speichern';

  @override
  String get saveChanges => 'Änderungen speichern';

  @override
  String saveConfigTitle(String name) {
    return 'Konfiguration von $name speichern';
  }

  @override
  String saveInterfaceTitle(String key, String name) {
    return '$key von $name speichern';
  }

  @override
  String get savedCommands => 'Gespeicherte Befehle';

  @override
  String get savedCommandsEmpty => 'Noch keine gespeicherten Befehle.';

  @override
  String get savedCommandsHint => 'Ein Befehl wird nur eingetippt, nie ausgeführt. Prüfe ihn und drücke selbst Enter.';

  @override
  String get schedulePresetDaily => 'Täglich 03:00';

  @override
  String get schedulePresetSixHours => 'Alle 6 Std.';

  @override
  String get schedulePresetWeekdays => 'Mo–Fr 03:00';

  @override
  String get schedulePresetWeekly => 'Sonntags 03:00';

  @override
  String get seabiosHint => 'Klassisches BIOS; funktioniert mit fast jedem Betriebssystem';

  @override
  String get searchInstances => 'Name, ID oder Tag suchen';

  @override
  String get searchTemplates => 'Vorlagen durchsuchen';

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
  String get serverChangedAbort => 'Der aktive Server hat sich geändert. Es wurde nichts ausgeführt.';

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
  String get sharedStorage => 'Gemeinsamer Speicher';

  @override
  String get showAll => 'Alle anzeigen';

  @override
  String get showInstances => 'Instanzen anzeigen';

  @override
  String get showLess => 'Weniger anzeigen';

  @override
  String get showMore => 'Mehr anzeigen';

  @override
  String get showPassword => 'Anzeigen';

  @override
  String get size => 'Größe';

  @override
  String get snapshotBase => 'aktuelle Basis';

  @override
  String snapshotCreateTitle(String snapshot, String name) {
    return 'Snapshot $snapshot von $name';
  }

  @override
  String snapshotCreated(String snapshot) {
    return 'Snapshot $snapshot erstellt';
  }

  @override
  String snapshotDeleted(String snapshot) {
    return 'Snapshot $snapshot gelöscht';
  }

  @override
  String get snapshots => 'Snapshots';

  @override
  String get sockets => 'CPU-Sockel';

  @override
  String get socketsHint => 'Meistens 1';

  @override
  String get sortBy => 'Sortieren';

  @override
  String get sortCpu => 'CPU-Auslastung';

  @override
  String get sortFavorites => 'Favoriten sortieren';

  @override
  String get sortFavoritesHint => 'Ziehe am Griff oder nutze den Pfeil, um einen Eintrag zu verschieben.';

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
  String get spaceFull => 'Fast voll';

  @override
  String get spaceMayNotFit => 'Nächster Lauf passt evtl. nicht';

  @override
  String get spaceNearlyFull => 'Wird knapp';

  @override
  String get sshAddHost => 'SSH-Host hinzufügen';

  @override
  String get sshAddHostHint => 'Direktes SSH mit Passwort oder Schlüssel';

  @override
  String get sshAuthFailedHint => 'Der Server hat Benutzername, Passwort oder Schlüssel abgelehnt.';

  @override
  String get sshAuthentication => 'Anmeldung';

  @override
  String get sshConnect => 'Verbinden';

  @override
  String get sshConnection => 'Verbindung';

  @override
  String get sshConnectionHint =>
      'Prüfe Hostname, Port und Netzwerk. SSH muss von diesem Handy aus erreichbar sein (z. B. per VPN).';

  @override
  String get sshDeleteHostBody =>
      'Gespeichertes Passwort, Schlüssel und der gemerkte Host-Schlüssel werden von diesem Gerät entfernt.';

  @override
  String sshDeleteHostTitle(String name) {
    return '$name löschen?';
  }

  @override
  String get sshDemoOnlyHint =>
      'Deine eigenen SSH-Hosts stehen zur Verfügung, sobald du zu einem echten Server wechselst.';

  @override
  String get sshDemoOnlyTitle => 'Demomodus: nur simulierter Host';

  @override
  String get sshDisplayName => 'Anzeigename';

  @override
  String get sshEditHost => 'SSH-Host bearbeiten';

  @override
  String get sshForgetHostKey => 'Host-Schlüssel vergessen';

  @override
  String get sshForgetHostKeyBody =>
      'Tu das nur, wenn du weißt, warum sich der Schlüssel geändert hat, z. B. nach einer Neuinstallation des Servers. Beim nächsten Verbinden bestätigst du den neuen Schlüssel.';

  @override
  String get sshForgetHostKeyTitle => 'Host-Schlüssel vergessen?';

  @override
  String get sshHostAddress => 'Hostname oder IP-Adresse';

  @override
  String get sshHostKey => 'Host-Schlüssel';

  @override
  String sshHostKeyMismatchHint(String fingerprint) {
    return 'Der Server hat einen anderen Schlüssel ($fingerprint) gezeigt als den, den du bestätigt hast. Das kann ein Angriff sein. Die Verbindung wurde blockiert. Wenn du den Server neu installiert hast, vergiss den alten Schlüssel in den Host-Einstellungen.';
  }

  @override
  String get sshHostKeyMismatchTitle => 'Host-Schlüssel hat sich geändert';

  @override
  String get sshHostKeyNotPinned => 'Noch unbekannt. Du bestätigst ihn bei der ersten Verbindung.';

  @override
  String get sshHostKeyRejectedHint => 'Die Verbindung wurde nicht aufgebaut.';

  @override
  String get sshHostKeyRejectedTitle => 'Host-Schlüssel nicht bestätigt';

  @override
  String get sshHostKeyUnknown => 'Host-Schlüssel noch nicht bestätigt';

  @override
  String get sshHostSaved => 'SSH-Host gespeichert';

  @override
  String get sshKeyInvalid => 'Schlüssel nicht lesbar';

  @override
  String get sshKeyInvalidHint => 'Prüfe den privaten Schlüssel und seine Passphrase in den Host-Einstellungen.';

  @override
  String sshNewHostKeyBody(String address) {
    return 'Das ist die erste Verbindung zu $address. Der Server zeigt diesen Schlüssel:';
  }

  @override
  String get sshNewHostKeyHint =>
      'Vergleiche ihn mit der Ausgabe von „ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub“ auf dem Server. Er wird gemerkt und bei jeder Verbindung geprüft.';

  @override
  String get sshNewHostKeyTitle => 'Unbekannter Host-Schlüssel';

  @override
  String get sshPassphrase => 'Passphrase';

  @override
  String sshPassphraseFor(String name) {
    return 'Passphrase für den Schlüssel von $name';
  }

  @override
  String get sshPassphraseHint => 'Nur für verschlüsselte Schlüssel. Leer lassen, um beim Verbinden gefragt zu werden.';

  @override
  String get sshPassphraseNeeded => 'Dieser Schlüssel braucht seine Passphrase';

  @override
  String sshPasswordFor(String address) {
    return 'Passwort für $address';
  }

  @override
  String get sshPort => 'Port';

  @override
  String get sshPrivateKey => 'Privater Schlüssel';

  @override
  String get sshPrivateKeyHint => 'Füge den Schlüssel im OpenSSH- oder PEM-Format ein (Ed25519, ECDSA oder RSA).';

  @override
  String get sshPublicKeys => 'Öffentliche SSH-Schlüssel (optional)';

  @override
  String get sshPublicKeysHint => 'Ein Schlüssel pro Zeile, z. B. ssh-ed25519 AAAA…';

  @override
  String get sshRememberPassword => 'Passwort merken';

  @override
  String get sshRememberPasswordHint => 'Sonst wirst du bei jeder Verbindung gefragt.';

  @override
  String get sshSecretKeep => 'Gespeichert. Leer lassen, um es zu behalten.';

  @override
  String get sshSecretsStored => 'Passwörter und Schlüssel liegen nur im verschlüsselten Schlüsselspeicher des Geräts.';

  @override
  String get sshTrustAndConnect => 'Vertrauen und verbinden';

  @override
  String get stageCertificate => 'Prüfe Zertifikat …';

  @override
  String get stageFinishing => 'Schließe ab …';

  @override
  String get stageLogin => 'Melde an …';

  @override
  String get staleData => 'Angezeigt werden die zuletzt bekannten Daten; sie sind eventuell veraltet.';

  @override
  String staleDataSince(String time) {
    return 'Zuletzt bekannte Daten von $time; sie sind eventuell veraltet.';
  }

  @override
  String get startAfterCreate => 'Nach dem Erstellen starten';

  @override
  String get startAfterRestore => 'Nach dem Wiederherstellen starten';

  @override
  String get startBackup => 'Backup starten';

  @override
  String get startDownload => 'Download starten';

  @override
  String get startOnBoot => 'Beim Booten starten';

  @override
  String get startOnBootHint => 'Automatisch starten, wenn der Node hochfährt';

  @override
  String get statePaused => 'Pausiert';

  @override
  String get stateRunning => 'Läuft';

  @override
  String get stateStopped => 'Gestoppt';

  @override
  String get stateUnknown => 'Unbekannt';

  @override
  String get stepAccess => 'Zugang';

  @override
  String get stepConfirm => 'Bestätigen';

  @override
  String get stepGeneral => 'Allgemein';

  @override
  String get stepMedium => 'Installationsmedium';

  @override
  String get stepNetwork => 'Netzwerk';

  @override
  String stepOf(int current, int total) {
    return 'Schritt $current von $total';
  }

  @override
  String get stepResources => 'Ressourcen';

  @override
  String get stepSystem => 'System';

  @override
  String get stepTemplate => 'Vorlage';

  @override
  String stoppedCount(int count) {
    return '$count gestoppt';
  }

  @override
  String get storage => 'Speicher';

  @override
  String storageFree(String free, String total) {
    return '$free frei von $total';
  }

  @override
  String get storageFromBackup => 'Speicher wie im Backup';

  @override
  String storageLocalKind(String type) {
    return 'Speicher ($type)';
  }

  @override
  String get storageLocations => 'Speicherorte';

  @override
  String get storagePbs => 'Proxmox Backup Server';

  @override
  String get storageShared => 'gemeinsam';

  @override
  String get storageTypeDir => 'Verzeichnis';

  @override
  String get swap => 'Swap';

  @override
  String get switchServer => 'Server wechseln';

  @override
  String get takeSnapshot => 'Snapshot erstellen';

  @override
  String takeSnapshotOf(String name) {
    return 'Snapshot von $name';
  }

  @override
  String get tapBackupToRestore => 'Tippe auf ein Backup, um es wiederherzustellen.';

  @override
  String get targetStorage => 'Ziel-Speicher';

  @override
  String get taskAptUpdate => 'Paketlisten aktualisieren';

  @override
  String get taskBackup => 'Backup';

  @override
  String get taskClone => 'Klonen';

  @override
  String get taskConsole => 'Konsole';

  @override
  String get taskContinuesInBackground => 'Der Task läuft auf dem Server weiter, auch wenn du dies schließt.';

  @override
  String get taskCreate => 'Erstellen';

  @override
  String get taskDestroy => 'Löschen';

  @override
  String get taskEndedUnknown => 'Ohne Ergebnis beendet – prüfe das Protokoll';

  @override
  String taskFailed(String title, String exit) {
    return '$title fehlgeschlagen: $exit';
  }

  @override
  String taskFailedStatus(String status) {
    return 'Fehlgeschlagen: $status';
  }

  @override
  String taskFailedTitle(String title) {
    return '$title fehlgeschlagen';
  }

  @override
  String get taskLog => 'Aufgabenprotokoll';

  @override
  String get taskLogEmpty => 'Noch keine Log-Ausgabe.';

  @override
  String get taskMigrate => 'Migrieren';

  @override
  String get taskOk => 'Erfolgreich abgeschlossen';

  @override
  String get taskReboot => 'Neustart';

  @override
  String get taskRestore => 'Wiederherstellen';

  @override
  String get taskResult => 'Ergebnis';

  @override
  String get taskResume => 'Fortsetzen';

  @override
  String get taskRollback => 'Snapshot zurücksetzen';

  @override
  String get taskRunning => 'Läuft…';

  @override
  String get taskShutdown => 'Herunterfahren';

  @override
  String get taskSnapshot => 'Snapshot';

  @override
  String get taskStart => 'Start';

  @override
  String get taskStartAll => 'Alle starten';

  @override
  String taskStillRunning(String title) {
    return '$title läuft auf dem Server weiter';
  }

  @override
  String get taskStop => 'Stopp';

  @override
  String get taskStopAll => 'Alle stoppen';

  @override
  String taskSucceeded(String title) {
    return '$title: erledigt';
  }

  @override
  String taskSucceededWithWarnings(String title) {
    return '$title: erledigt, mit Warnungen – prüfe das Aufgabenprotokoll';
  }

  @override
  String get taskSuspend => 'Pausieren';

  @override
  String get taskType => 'Typ';

  @override
  String taskUnknown(String title) {
    return '$title: Ergebnis unbekannt, prüfe das Task-Log';
  }

  @override
  String taskWarnings(String status) {
    return 'Mit Warnungen abgeschlossen: $status';
  }

  @override
  String get tasksHistoryNote =>
      'Zeigt die Aufgaben aus der aktuellen Aufgabenliste von Proxmox (mit Knotenfilter zusätzlich den Verlauf dieses Knotens).';

  @override
  String get tasksTitle => 'Aufgaben';

  @override
  String get template => 'Vorlage';

  @override
  String get templatesTab => 'Container-Vorlagen';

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
  String get terminalDuplicate => 'Zweite Sitzung öffnen';

  @override
  String get terminalExitFullscreen => 'Vollbild beenden';

  @override
  String get terminalFontBigger => 'Größere Schrift';

  @override
  String get terminalFontSize => 'Schriftgröße';

  @override
  String get terminalFontSmaller => 'Kleinere Schrift';

  @override
  String get terminalFullscreen => 'Vollbild';

  @override
  String get terminalGaveUp => 'Verbindung verloren. Verbindet neu, sobald das Netz zurück ist.';

  @override
  String get terminalHideHint => 'Ausblenden';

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
  String get terminalNewSessionNotice =>
      'Wieder verbunden. Das ist eine neue Sitzung; vorher laufende Programme wurden nicht fortgesetzt.';

  @override
  String get terminalNoTargets => 'Kein Node oder laufender Container verfügbar';

  @override
  String terminalNodeShell(String node) {
    return 'Shell auf $node';
  }

  @override
  String get terminalNodeShellHint => 'Node-Shell';

  @override
  String get terminalQuietConfirmed => 'Die Verbindung steht. Die Konsole hat nur noch nichts gesendet.';

  @override
  String get terminalQuietGeneric => 'Manche Systeme zeigen ihren Prompt erst, nachdem du Enter drückst.';

  @override
  String get terminalQuietTitle => 'Verbunden – noch keine Ausgabe';

  @override
  String get terminalReconnect => 'Neu verbinden';

  @override
  String terminalReconnecting(int attempt) {
    return 'Verbindung unterbrochen. Neuer Verbindungsversuch ($attempt, neue Sitzung)…';
  }

  @override
  String get terminalRetryNow => 'Jetzt versuchen';

  @override
  String get terminalSendEnter => 'Enter senden';

  @override
  String terminalSessionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Sitzungen', one: '1 Sitzung');
    return '$_temp0';
  }

  @override
  String get terminalTitle => 'Terminal';

  @override
  String get terminalVmHint => 'VM · grafische Konsole im Browser';

  @override
  String get terminalWaitingForNetwork => 'Verbindung unterbrochen, verbinde neu…';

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
  String typeToConfirm(String value) {
    return 'Zum Bestätigen $value eingeben';
  }

  @override
  String get typeVm => 'Virtuelle Maschine (QEMU)';

  @override
  String get uefiHint => 'Moderne Firmware; legt eine EFI-Disk an';

  @override
  String get uniqueMac => 'Neue MAC-Adressen';

  @override
  String get uniqueMacHint => 'Vermeidet Konflikte, wenn das Original weiterläuft';

  @override
  String get unprivileged => 'Unprivilegiert';

  @override
  String get unprivilegedContainer => 'Unprivilegierter Container';

  @override
  String get unprivilegedHint => 'Empfohlen: root im Container ist nicht root auf dem Host';

  @override
  String updatedMinutesAgo(int minutes) {
    return 'Aktualisiert vor $minutes Min.';
  }

  @override
  String updatedSecondsAgo(int seconds) {
    return 'Aktualisiert vor $seconds Sek.';
  }

  @override
  String get updatesAndroidOnly => 'Updates lassen sich nur in der Android-App installieren.';

  @override
  String get updatesAutoHint => 'Höchstens einmal täglich beim Start der App. Standardmäßig aus.';

  @override
  String get updatesAutoTitle => 'Automatisch prüfen';

  @override
  String updatesAvailable(String version) {
    return 'Version $version ist verfügbar';
  }

  @override
  String updatesAvailableShort(String version) {
    return '$version verfügbar';
  }

  @override
  String updatesBuild(String code) {
    return 'Build $code';
  }

  @override
  String get updatesCertificate => 'Signaturzertifikat';

  @override
  String get updatesCheckNow => 'Jetzt prüfen';

  @override
  String get updatesCheckPackage => 'Gleiche App-ID';

  @override
  String get updatesCheckSha => 'SHA-256 stimmt mit der veröffentlichten Prüfsumme überein';

  @override
  String get updatesCheckSignature => 'Mit dem installierten Zertifikat signiert';

  @override
  String get updatesCheckVersion => 'Neuerer Build (versionCode)';

  @override
  String get updatesChecking => 'Wird geprüft …';

  @override
  String get updatesChecksTitle => 'Prüfungen vor der Installation';

  @override
  String updatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Updates', one: '1 Update');
    return '$_temp0';
  }

  @override
  String updatesDownload(String size) {
    return 'Herunterladen und prüfen ($size)';
  }

  @override
  String get updatesDownloadFailed => 'Der Download ist fehlgeschlagen. Versuche es erneut.';

  @override
  String get updatesDownloading => 'Wird heruntergeladen …';

  @override
  String get updatesFailed => 'Die Update-Prüfung ist fehlgeschlagen. Prüfe die Verbindung und versuche es erneut.';

  @override
  String get updatesInstall => 'Installieren';

  @override
  String get updatesInstallFailed => 'Der System-Installer konnte nicht geöffnet werden.';

  @override
  String get updatesInstallHint => 'Android fragt nach einer Bestätigung. Server und Einstellungen bleiben erhalten.';

  @override
  String get updatesInstalled => 'Installiert';

  @override
  String get updatesIntro =>
      'Die Update-Prüfung fragt bei GitHub das neueste Release ab, ohne Konto oder Token. GitHub sieht dabei wie jede Website deine IP-Adresse; sonst wird nichts gesendet.';

  @override
  String updatesLastChecked(String time) {
    return 'Zuletzt geprüft: $time';
  }

  @override
  String get updatesNeedsPermission =>
      'Erlaube GATGET Node in den Android-Einstellungen, Apps zu installieren, und tippe dann erneut auf Installieren.';

  @override
  String get updatesNoApk => 'Dieses Release enthält keine APK.';

  @override
  String get updatesNoPublicRelease =>
      'Kein öffentliches Release gefunden. Solange das Repository privat ist, sieht die App ohne Zugangsdaten keine Releases, und sie speichert keine. Testversionen bitte vorerst manuell installieren.';

  @override
  String get updatesOpenRelease => 'Release-Seite öffnen';

  @override
  String get updatesRateLimited =>
      'Das GitHub-Limit für anonyme Anfragen ist erreicht. Versuche es in einer Stunde erneut.';

  @override
  String get updatesRejected => 'Diese APK wird nicht zur Installation angeboten.';

  @override
  String get updatesSignatureMismatch =>
      'Die APK ist mit einem anderen Zertifikat signiert als die installierte App. Android würde sie erst nach einer Deinstallation annehmen, die deine Server und Einstellungen löscht.';

  @override
  String get updatesSubtitle => 'Auf GitHub nach einer neuen Version suchen';

  @override
  String get updatesTitle => 'Updates';

  @override
  String get updatesUnreadable => 'Android kann die APK oder ihre Signatur nicht lesen.';

  @override
  String get updatesUpToDate => 'GATGET Node ist aktuell.';

  @override
  String get updatesVerified => 'Alle Prüfungen bestanden.';

  @override
  String get updatesVerifying => 'Wird verifiziert …';

  @override
  String get uptime => 'Laufzeit';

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
  String get vChecksum => 'Prüfsumme passt nicht zum gewählten Verfahren';

  @override
  String get vCidr => 'Format Adresse/Präfix, z. B. 192.168.1.20/24';

  @override
  String get vFileName => 'Ungültiger Dateiname oder ungültige Endung';

  @override
  String get vHostname => 'Nur Buchstaben, Ziffern und Bindestriche; kein Bindestrich am Anfang oder Ende';

  @override
  String get vHttpsOnly => 'Nur HTTPS-Adressen sind erlaubt';

  @override
  String get vIp => 'Keine gültige IP-Adresse';

  @override
  String get vNewline => 'Zeilenumbrüche sind nicht erlaubt';

  @override
  String get vOutOfRange => 'Wert außerhalb des erlaubten Bereichs';

  @override
  String get vPasswordMismatch => 'Passwörter stimmen nicht überein';

  @override
  String vPasswordShort(int min) {
    return 'Mindestens $min Zeichen';
  }

  @override
  String vRange(int min, int max) {
    return 'Erlaubt: $min – $max';
  }

  @override
  String get vRequired => 'Pflichtfeld';

  @override
  String get vSnapshotName => 'Mit einem Buchstaben beginnen; nur Buchstaben, Ziffern, - und _';

  @override
  String get vSshKey => 'Kein gültiger öffentlicher SSH-Schlüssel (einer pro Zeile)';

  @override
  String get vTooLong => 'Zu lang';

  @override
  String get vUrl => 'Keine gültige URL';

  @override
  String get vUserName => 'Keine Leerzeichen, Steuerzeichen oder @';

  @override
  String get vVmidTaken => 'Diese ID ist bereits vergeben';

  @override
  String get verified => 'Verifiziert';

  @override
  String get verifyFailed => 'Verifizierung fehlgeschlagen';

  @override
  String get verifyNone => 'Nicht verifiziert';

  @override
  String get verifyNotSupported => 'Archiv vorhanden';

  @override
  String get vlanAware => 'VLAN-fähig';

  @override
  String get vlanTag => 'VLAN-Tag (optional)';

  @override
  String get vlanTagHint => 'Leer lassen für ungetaggten Verkehr';

  @override
  String get vmConsoleDemo =>
      'Die grafische VM-Konsole öffnet sich in der Proxmox-Weboberfläche – in der Demo nicht verfügbar.';

  @override
  String vmCreated(String name) {
    return 'VM $name erstellt';
  }

  @override
  String get vmDefaultsHint =>
      'Verwendet werden CPU-Typ x86-64-v2-AES und VirtIO SCSI single, wie in der Proxmox-Weboberfläche.';

  @override
  String vmDiskHint(String bus) {
    return 'Bus: $bus';
  }

  @override
  String get vmHotplugHint =>
      'Bei laufenden VMs brauchen CPU- und RAM-Änderungen Hotplug-Unterstützung, sonst gelten sie erst nach dem nächsten Neustart.';

  @override
  String get vmNameHint => 'z. B. win11-test';

  @override
  String get vmNetworkHint => 'Die VM konfiguriert ihre IP-Adresse selbst (DHCP oder im Gast).';

  @override
  String get vmSnapshotHint =>
      'Snapshots brauchen qcow2-Disks oder einen Speicher mit Snapshot-Unterstützung. Snapshots ersetzen keine Backups.';

  @override
  String get vmid => 'ID (VMID)';

  @override
  String get vmidHint => 'Vom Server vorgeschlagen; muss im Cluster eindeutig sein';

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
  String get win11NeedsUefi => 'Windows 11 braucht UEFI und ein TPM; beides wird automatisch hinzugefügt.';

  @override
  String get windowsHint =>
      'Windows braucht VirtIO-Treiber für die Standard-Festplatte und -Netzwerkkarte. Die Proxmox-Vorgaben für Windows nutzen stattdessen emulierte Geräte.';

  @override
  String get withRam => 'mit RAM';

  @override
  String get yes => 'Ja';

  @override
  String yesterdayAt(String time) {
    return 'Gestern, $time';
  }

  @override
  String get zfsPool => 'ZFS-Pool';
}
