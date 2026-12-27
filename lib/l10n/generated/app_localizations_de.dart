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
  String get accChange => 'Ändern';

  @override
  String get accConsole => 'Selbst in der Proxmox-Konsole machen';

  @override
  String get accConsoleHint =>
      'Geführte Alternative: Dort startet das Upgrade von Proxmox selbst, und du beantwortest seine Fragen. Die App verfolgt das Ergebnis nicht.';

  @override
  String accFirstTime(String node) {
    return 'Beim ersten Mal fragt die App nach dem Zugang zum Knoten $node. Der gilt dann für alle seine Container.';
  }

  @override
  String get accMatches => 'passt vermutlich';

  @override
  String get accNewSsh => 'Neue SSH-Verbindung';

  @override
  String get accNewSshHint => 'Adresse und Name sind schon ausgefüllt';

  @override
  String get accNoShell =>
      'Du bist als Root angemeldet, aber die Proxmox-Konsole dieses Knotens hat gerade keine nutzbare Shell geöffnet. Versuch es in ein paar Minuten erneut oder nutze SSH.';

  @override
  String get accNodeHint =>
      'Um Updates zu installieren, braucht die App einmal Root-Rechte auf diesem Knoten. Damit sind auch alle Container darauf abgedeckt.';

  @override
  String accNodeRow(String node) {
    return 'Zugang zu $node einrichten';
  }

  @override
  String accNodeRowHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Einmal, für $count Container',
      one: 'Einmal, für 1 Container',
    );
    return '$_temp0';
  }

  @override
  String get accOrSsh => 'Oder dauerhaft über SSH';

  @override
  String accOtherHosts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count andere SSH-Hosts',
      one: '1 anderer SSH-Host',
    );
    return '$_temp0';
  }

  @override
  String get accRootHint =>
      'Geht nur an deinen Proxmox-Server und wird nicht gespeichert. Gilt, bis die Sitzung endet. SSH ist nicht nötig.';

  @override
  String get accRootPassword => 'Passwort von root@pam';

  @override
  String get accSetUp => 'Zugang einrichten';

  @override
  String accTitle(String name) {
    return 'Zugang zu $name';
  }

  @override
  String get accVia => 'Zugang';

  @override
  String get accViaAgent => 'QEMU-Gast-Agent';

  @override
  String get accViaApi => 'Proxmox-API (nur die Liste der Updates)';

  @override
  String accViaHost(String name, String address) {
    return 'SSH: $name ($address)';
  }

  @override
  String get accViaRoot => 'Root-Sitzung von Proxmox, ohne SSH';

  @override
  String get accViaSsh => 'SSH';

  @override
  String get accVmHint =>
      'Wähle die SSH-Verbindung zu dieser VM. Bevor die App sie benutzt, vergleicht sie deren Netzwerkadressen (MAC) mit der VM-Konfiguration.';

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
  String get browserVpnAnyway => 'Browser trotzdem öffnen';

  @override
  String get browserVpnBody =>
      'Der VPN gehört nur GATGET Node. Der Browser erreicht den Server bloß zuhause oder über einen anderen VPN. Die Konsole in der App funktioniert auch hier.';

  @override
  String get browserVpnConsole => 'Konsole in der App öffnen';

  @override
  String get browserVpnTitle => 'Der Browser kann diesen VPN nicht nutzen';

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
  String certUnconfirmedBody(String host) {
    return '$host ist schon gespeichert, aber dieses Zertifikat wurde noch nie bestätigt, und keine bekannte Stelle hat es signiert. Hatte der Server bisher ein vertrauenswürdiges Zertifikat, hört vielleicht jemand die Verbindung ab. Vergleiche den Fingerabdruck, bevor du fortfährst.';
  }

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
  String get ctAccessBody =>
      'Mit der SSH-Verbindung zu einem Proxmox-Host verwaltest du die Dateien seiner Container, ohne in jedem SSH einzurichten. Lesend und schreibend.';

  @override
  String get ctAccessSafe =>
      'In den Containern wird nichts installiert oder verändert, und kein Port wird geöffnet. Die App bleibt in dem Container, den du geöffnet hast.';

  @override
  String get ctAccessTitle => 'Container-Dateien über Proxmox';

  @override
  String get ctConsole => 'Konsole des Containers';

  @override
  String get ctErrChanged => 'Das ist ein anderer Container';

  @override
  String get ctErrChangedHint =>
      'Der Container mit dieser Nummer sieht anders aus als der, den du geöffnet hattest. Es wurde nichts geöffnet.';

  @override
  String get ctErrFailed => 'Der Container ließ sich nicht öffnen';

  @override
  String get ctErrFailedHint =>
      'Der Host nennt keinen Grund. Versuch es erneut; die Konsole des Containers zeigt vielleicht mehr.';

  @override
  String get ctErrNoServer => 'Im Container fehlt der Dateizugriff';

  @override
  String get ctErrNoServerHint =>
      'Das Programm dafür (sftp-server) ist dort nicht installiert. Es gehört zu OpenSSH, etwa im Paket openssh-sftp-server unter Debian, Ubuntu und Alpine. Ein SSH-Dienst muss nicht laufen. Die App installiert nichts von selbst.';

  @override
  String get ctErrNotHere => 'Der Container ist nicht auf diesem Host';

  @override
  String get ctErrNotHereHint =>
      'Vielleicht ist er auf einen anderen Knoten umgezogen oder wurde entfernt. Es wurde nichts geöffnet.';

  @override
  String get ctErrStopped => 'Der Container läuft nicht';

  @override
  String get ctGone => 'Dieser Container steht nicht mehr auf dem Server.';

  @override
  String get ctLookAgain => 'Neu suchen';

  @override
  String get ctNoConfig => 'Der Container ließ sich nicht prüfen';

  @override
  String get ctNoMarks =>
      'Dieser Container ist von anderen nicht zu unterscheiden. Damit nichts im falschen passiert, wird er nicht geöffnet.';

  @override
  String ctNoNodeBody(String node, String name) {
    return 'Um die Dateien von $name über Proxmox zu öffnen, braucht die App eine SSH-Verbindung zum Host $node.';
  }

  @override
  String ctNoNodeTitle(String node) {
    return 'SSH zu $node fehlt';
  }

  @override
  String get ctOff => 'Aus';

  @override
  String get ctOffHint =>
      'Ausgeschaltet öffnen sich Container nur noch über eigene SSH-Verbindungen. In ihnen ändert sich nichts.';

  @override
  String ctOffer(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Container ließen sich über Proxmox öffnen',
      one: '1 Container ließe sich über Proxmox öffnen',
    );
    return '$_temp0';
  }

  @override
  String get ctOn => 'Ein';

  @override
  String get ctOpenVia => 'Dateien über Proxmox öffnen';

  @override
  String get ctOwnSsh => 'Eigenes SSH verwenden';

  @override
  String ctReplaced(int vmid) {
    return 'CT $vmid ist ein anderer Container als beim letzten Mal. Verlauf und Favoriten beginnen neu.';
  }

  @override
  String get ctRiskBackup => 'Papierkorb und frühere Versionen helfen bei vielen Versehen, ersetzen aber kein Backup.';

  @override
  String get ctRiskLoss => 'Was du löschst oder überschreibst, kann endgültig verloren sein.';

  @override
  String get ctRiskOutage =>
      'Falsche Änderungen können Dienste beschädigen oder verhindern, dass ein Container startet.';

  @override
  String get ctRiskRoot =>
      'Du arbeitest als root: Der Container hält dich bei nichts auf, auch nicht bei Systemdateien.';

  @override
  String get ctRiskTitle => 'Das solltest du wissen';

  @override
  String get ctStoppedBody =>
      'Die Dateien eines Containers lassen sich nur öffnen, während er läuft. Die App startet ihn nicht von selbst.';

  @override
  String ctStoppedTitle(String name) {
    return '$name ist gestoppt';
  }

  @override
  String get ctToContainer => 'Zum Container';

  @override
  String get ctTurnOff => 'Ausschalten';

  @override
  String get ctTurnOn => 'Einschalten';

  @override
  String get ctUnderstood => 'Ich habe das verstanden und trage die Verantwortung für meine Änderungen';

  @override
  String get ctVia => 'Über Proxmox';

  @override
  String ctViaHint(String node) {
    return 'Über die SSH-Verbindung zu $node, ohne Anmeldung im Container';
  }

  @override
  String get ctWeakBody =>
      'Er hat keine Netzwerkkarte, an der die App ihn erkennen könnte. Bekommt später ein anderer Container seine Nummer, merkt die App das vielleicht nicht.';

  @override
  String ctWeakTitle(String name) {
    return 'Ist das der richtige Container: $name?';
  }

  @override
  String ctWhere(int vmid, String node) {
    return 'CT $vmid auf $node';
  }

  @override
  String get dashAllHidden => 'Alle Karten sind ausgeblendet.';

  @override
  String get dashCustomize => 'Übersicht anpassen';

  @override
  String get dashCustomizeHint =>
      'Ziehe die Karten in deine Reihenfolge und blende aus, was du nicht brauchst. Direkt in der Übersicht geht das auch: Karte gedrückt halten und verschieben. Hinweise auf Probleme bleiben immer oben.';

  @override
  String get dashReset => 'Standard wiederherstellen';

  @override
  String dashShowCard(String card) {
    return '$card anzeigen';
  }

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
  String get dgAgain => 'Erneut prüfen';

  @override
  String get dgAllGood => 'Alles funktioniert: Verbindung, Anmeldung und Dateizugriff.';

  @override
  String get dgCancelled => 'Nicht angemeldet';

  @override
  String get dgCancelledHint => 'Ohne das Passwort endet die Prüfung hier. Bis hierher funktioniert alles.';

  @override
  String get dgDisabled => 'Der SSH-Dienst ist deaktiviert: Er läuft nicht und startet nicht mit dem System.';

  @override
  String get dgFailed => 'Fehlgeschlagen';

  @override
  String get dgInside => 'Im System nachsehen';

  @override
  String get dgInsideFailed => 'Das Nachsehen hat nicht geklappt.';

  @override
  String get dgInsideNoChange => 'Die App hat nur nachgesehen und nichts verändert.';

  @override
  String get dgInsideNothing =>
      'SSH läuft dort, und in den Einstellungen steht nichts im Weg. Es kann am Netzwerk, an einer Firewall oder an den Anmeldedaten liegen.';

  @override
  String dgInsideTitle(String name) {
    return 'In $name gesehen';
  }

  @override
  String get dgInsideUnknown => 'Ein SSH-Server ist vorhanden. Ob er läuft, ließ sich nicht feststellen.';

  @override
  String get dgNoKeys => 'Der Server bietet keine Anmeldung mit Schlüssel an';

  @override
  String get dgNoKeysHint =>
      'Er nennt nur andere Wege, etwa ein Passwort. Manche Server verlangen mehrere Schritte nacheinander.';

  @override
  String get dgNoPasswords => 'Der Server bietet keine Anmeldung mit Passwort an';

  @override
  String get dgNoPasswordsHint =>
      'Er nennt nur andere Wege, etwa einen privaten Schlüssel. Manche Server verlangen mehrere Schritte nacheinander.';

  @override
  String get dgNoSftp => 'Der Dateizugriff per SFTP ist im SSH-Server nicht eingerichtet.';

  @override
  String get dgNotInstalled => 'Es ist kein SSH-Server installiert.';

  @override
  String get dgNotRunning => 'Der SSH-Dienst läuft nicht.';

  @override
  String get dgOk => 'In Ordnung';

  @override
  String dgOtherAddress(String name) {
    return '$name hat eine andere Adresse';
  }

  @override
  String dgOtherAddressHint(String saved, String found) {
    return 'Diese Verbindung führt zu $saved, Proxmox meldet für das System aber $found. Vielleicht hat sich die Adresse geändert. Nach dem Ändern bestätigst du den Host-Schlüssel neu.';
  }

  @override
  String dgOtherPort(String ports, int port) {
    return 'SSH ist dort auf Port $ports eingestellt. Die Verbindung nutzt Port $port.';
  }

  @override
  String get dgRefused => 'Der Server lehnt die Anmeldung ab';

  @override
  String get dgRefusedKey => 'Er nimmt Schlüssel an, aber nicht diesen für diesen Benutzer.';

  @override
  String get dgRefusedPassword => 'Er nimmt Passwörter an, aber nicht diesen Benutzernamen mit diesem Passwort.';

  @override
  String get dgRefusedRoot =>
      'Viele Systeme lassen root nur mit einem Schlüssel herein. Ob das hier so ist, sagt der Server nicht.';

  @override
  String get dgRootKeysOnly => 'root darf sich nur mit einem Schlüssel anmelden, nicht mit einem Passwort.';

  @override
  String get dgRootNever => 'root darf sich nicht über SSH anmelden.';

  @override
  String get dgStepFiles => 'Dateizugriff (SFTP)';

  @override
  String get dgStepGreeting => 'SSH antwortet';

  @override
  String get dgStepName => 'Adresse gefunden';

  @override
  String dgStepPort(int port) {
    return 'Port $port erreichbar';
  }

  @override
  String dgStepSignIn(String user) {
    return 'Anmeldung als $user';
  }

  @override
  String get dgTitle => 'SSH-Verbindung prüfen';

  @override
  String dgUseAddress(String address) {
    return '$address übernehmen';
  }

  @override
  String get dgViaHint => 'Braucht kein SSH im Container.';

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
  String get diskCapacity => 'Kapazität';

  @override
  String get diskDevice => 'Gerät';

  @override
  String diskResized(String disk) {
    return '$disk vergrößert';
  }

  @override
  String get diskSerial => 'Seriennummer';

  @override
  String get diskSize => 'Festplattengröße (GiB)';

  @override
  String get diskTemperature => 'Temperatur';

  @override
  String get diskUnknown => 'Unbekannt';

  @override
  String get diskUsedAs => 'Verwendet für';

  @override
  String get diskWear => 'Verschleiß';

  @override
  String get disks => 'Festplatten';

  @override
  String get dkActionBusy => 'Auf diesem System wird gerade schon etwas geändert. Warte, bis es fertig ist.';

  @override
  String get dkActionFailed => 'Docker konnte das nicht ausführen';

  @override
  String get dkActionUnknown => 'Keine Antwort';

  @override
  String get dkActionUnknownHint =>
      'Es ist unklar, ob die Aktion ausgeführt wurde. Die Liste zeigt den aktuellen Zustand, sobald das System antwortet. Es wird nichts erneut gesendet.';

  @override
  String dkActionsFor(String name) {
    return 'Aktionen für $name';
  }

  @override
  String get dkAllCurrent => 'Images sind aktuell';

  @override
  String get dkAnonymous => 'Ohne Namen';

  @override
  String get dkAreaHint => 'Container und Compose-Projekte';

  @override
  String get dkAreaNone => 'Noch kein System mit Docker bekannt';

  @override
  String get dkAskAuth => 'Die Registry verlangt eine Anmeldung, oder das Image gibt es dort nicht mehr';

  @override
  String get dkAskLimit => 'Die Registry begrenzt gerade die Anfragen. Versuche es später erneut.';

  @override
  String get dkAskMissing => 'Die Registry bietet diesen Tag nicht mehr an';

  @override
  String get dkAskNetwork => 'Die Registry hat nicht geantwortet';

  @override
  String get dkAskSkipped => 'Nicht geprüft: Es hätte zu lange gedauert. Prüfe erneut.';

  @override
  String get dkAskTool => 'Zum Prüfen braucht das System curl oder docker buildx';

  @override
  String get dkAsking => 'Registries werden gefragt …';

  @override
  String get dkBlockAutoRemove =>
      'Dieser Container löscht sich beim Stoppen selbst (--rm). Er kann nicht für den Rückweg aufgehoben werden.';

  @override
  String get dkBlockCompose => 'Dieser Container gehört zu einem Compose-Projekt. Aktualisiere das Projekt.';

  @override
  String get dkBlockConfig => 'Docker Compose kann die Dateien dieses Projekts nicht lesen. Prüfe sie auf dem System.';

  @override
  String get dkBlockFilesDiffer =>
      'Die Container dieses Projekts wurden mit verschiedenen Compose-Dateien gestartet. Starte es einmal einheitlich.';

  @override
  String get dkBlockFilesMissing =>
      'Die Compose-Dateien liegen nicht dort, wo das Projekt gestartet wurde. Vielleicht verwaltet sie ein anderes Werkzeug. Aktualisiere das Projekt dann dort.';

  @override
  String get dkBlockGone => 'Diesen Container oder dieses Projekt gibt es nicht mehr.';

  @override
  String get dkBlockKept =>
      'Die Version vor dem letzten Update ist noch aufgehoben. Entferne sie zuerst, wenn alles läuft.';

  @override
  String get dkBlockLeftover =>
      'Eine frühere Änderung wurde unterbrochen, zum Beispiel durch einen Stromausfall, und hat einen zweiten Container hinterlassen: Sein Name endet auf .gatget-new oder .gatget-swap oder beginnt mit 12 Zeichen und _ (Compose). Sieh ihn dir zuerst auf dem System an und entferne ihn.';

  @override
  String get dkBlockManaged => 'Um diesen Container kümmert sich ein anderes Programm. Aktualisiere ihn dort.';

  @override
  String get dkBlockName => 'Mit dem Namen dieses Containers oder Dienstes kann die App nicht umgehen.';

  @override
  String get dkBlockNetwork =>
      'Dieser Container teilt sein Netzwerk oder seine Prozesse mit anderen. Ihn allein zu ersetzen könnte sie trennen.';

  @override
  String get dkBlockNoCompose => 'Docker Compose fehlt auf diesem System oder ist zu alt.';

  @override
  String get dkBlockNoCurl => 'Dafür braucht das System curl. Die App installiert nichts von selbst.';

  @override
  String get dkBlockNoPrevious => 'Es gibt keine vorherige Version, zu der du zurückkannst.';

  @override
  String get dkBlockNothing => 'Alles ist aktuell.';

  @override
  String get dkBlockPreview =>
      'Compose kann vorher nicht sagen, was dieses Update ändern würde. Aktualisiere dieses Projekt direkt auf dem System.';

  @override
  String get dkBlockResources =>
      'Ein Netzwerk oder Volume dieses Projekts ist in den Compose-Dateien anders beschrieben als beim Start. Compose würde es löschen und neu anlegen. Sieh dir das zuerst auf dem System an.';

  @override
  String get dkBlockSameImage =>
      'Mehrere Dienste nutzen dasselbe Image, aber nicht in derselben Version. Zurückgehen würde auch den anderen eine ältere geben.';

  @override
  String get dkBlockServiceGone =>
      'Ein laufender Dienst steht nicht mehr in den Compose-Dateien. Kläre das zuerst auf dem System.';

  @override
  String get dkBlockSideEffects =>
      'Das Update würde auch Container starten oder ersetzen, die gerade nicht laufen. Sieh dir dieses Projekt zuerst auf dem System an.';

  @override
  String get dkBlockStopped =>
      'Es läuft gerade nicht. Starte es zuerst, damit die App erkennt, ob die neue Version funktioniert.';

  @override
  String get dkBlockUntrusted =>
      'Die App kann nicht sicher sein, woher die Compose-Dateien dieses Projekts stammen: Ein Container könnte sie verändert haben. Sie führt sie nicht aus.';

  @override
  String get dkBlockVolumes => 'Dieser Container nutzt ein Volume ohne Namen, das sich nicht sicher übernehmen lässt.';

  @override
  String get dkCheckUpdates => 'Nach Image-Updates suchen';

  @override
  String get dkContainerId => 'Container-ID';

  @override
  String get dkContainers => 'Container';

  @override
  String dkContainersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Container', one: '1 Container');
    return '$_temp0';
  }

  @override
  String get dkCpuLimit => 'CPU-Limit';

  @override
  String get dkDenied =>
      'Das verwendete Konto darf auf diesem System nicht auf Docker zugreifen. Dafür ist root nötig.';

  @override
  String get dkDown => 'Docker ist installiert, aber der Dienst antwortet nicht.';

  @override
  String get dkEmpty => 'Keine Container';

  @override
  String dkExited(int code) {
    return 'Mit Fehler $code beendet';
  }

  @override
  String get dkFailDaemon => 'Docker hat nicht geantwortet. Es wurde nichts geändert.';

  @override
  String get dkFailPull =>
      'Das neue Image konnte nicht heruntergeladen werden. Die Container laufen unverändert weiter.';

  @override
  String get dkFailRecreate =>
      'Docker konnte einen Container nicht ersetzen. Die Ausgabe zeigt den Grund. Prüfe, welche Container laufen.';

  @override
  String get dkFailUndone => 'Der neue Container ist nicht gestartet. Der vorherige ist wieder in Betrieb.';

  @override
  String get dkFailUnhealthy =>
      'Die Container wurden ersetzt, aber mindestens einer läuft nicht richtig. Sieh dir seine Logs an oder kehre zur vorherigen Version zurück.';

  @override
  String get dkFiles => 'Compose-Dateien';

  @override
  String get dkImageId => 'Image-ID';

  @override
  String dkImageUpdates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Image-Updates',
      one: '1 Image-Update',
    );
    return '$_temp0';
  }

  @override
  String get dkImages => 'Images';

  @override
  String get dkImgLocal => 'Auf diesem System gebaut oder geladen';

  @override
  String get dkImgPinned => 'Auf ein bestimmtes Image festgelegt';

  @override
  String get dkImgPulled => 'Neueres Image schon heruntergeladen';

  @override
  String get dkInternal => 'Nur intern';

  @override
  String get dkJobGoBackHint => 'Logs ansehen oder zur vorherigen Version zurückkehren';

  @override
  String get dkJobPlanChanged => 'Inzwischen hat sich etwas geändert';

  @override
  String get dkJobPlanChangedHint =>
      'Images, Container oder Compose-Dateien sind nicht mehr die, die du bestätigt hast. Die laufenden Container blieben unberührt. Beginne von vorn, um den aktuellen Stand zu sehen.';

  @override
  String get dkJobRestoreFailed => 'Rückkehr fehlgeschlagen';

  @override
  String get dkJobRestored => 'Vorherige Version läuft wieder';

  @override
  String get dkJobRestoredHint => 'Die verlassene Version bleibt aufgehoben, falls du wieder zu ihr willst.';

  @override
  String get dkJobRestoring => 'Vorherige Version wird wiederhergestellt';

  @override
  String get dkJobStillStarting =>
      'Eine Zustandsprüfung war am Ende der Wartezeit noch nicht fertig. Sieh in ein paar Minuten noch einmal nach.';

  @override
  String get dkJobUpdated => 'Container aktualisiert';

  @override
  String get dkJobUpdatedHint => 'Die neuen Container laufen. Die vorherige Version ist aufgehoben.';

  @override
  String get dkKept => 'Vorherige Version';

  @override
  String get dkKeptHint => 'Gestoppt aufgehoben, vom Stand vor dem letzten Update';

  @override
  String get dkKeptImage => 'für den Rückweg aufgehoben';

  @override
  String get dkLoading => 'Docker wird gelesen …';

  @override
  String get dkLogs => 'Logs';

  @override
  String get dkLogsEmpty => 'Dieser Container hat nichts ausgegeben';

  @override
  String get dkLogsFollow => 'Mitlesen';

  @override
  String get dkLogsMore => 'Mehr anzeigen';

  @override
  String dkLook(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Docker auf $count Systemen suchen',
      one: 'Docker auf 1 System suchen',
    );
    return '$_temp0';
  }

  @override
  String get dkLookHint =>
      'Sieht auf den Systemen nach, die noch nicht nach Docker gefragt wurden. Es wird nichts installiert oder verändert.';

  @override
  String dkManaged(String name) {
    return 'Verwaltet von $name';
  }

  @override
  String get dkMemoryLimit => 'Speicherlimit';

  @override
  String get dkMounts => 'Daten';

  @override
  String get dkNetworks => 'Netzwerke';

  @override
  String get dkNeverStarted => 'Nie gestartet';

  @override
  String get dkNoCli => 'Docker läuft hier, aber der Befehl „docker“ fehlt. Die App braucht ihn.';

  @override
  String get dkNone => 'Auf diesem System gibt es kein Docker. Die App installiert es nicht.';

  @override
  String get dkNotAsked => 'Image-Updates noch nicht geprüft';

  @override
  String dkNoteAlso(String names) {
    return 'Compose ersetzt oder startet außerdem neu: $names';
  }

  @override
  String get dkNoteData => 'Volumes und Daten bleiben unberührt. Es wird nichts gelöscht.';

  @override
  String get dkNoteDowntime => 'Diese Container werden ersetzt und sind kurz nicht erreichbar.';

  @override
  String dkNoteDrift(String names) {
    return 'Seit dem letzten Start in den Compose-Dateien geändert und wird mit übernommen: $names';
  }

  @override
  String get dkNoteKeepContainer => 'Der jetzige Container bleibt gestoppt erhalten, damit du zurückkannst.';

  @override
  String get dkNoteKeepImage => 'Die jetzigen Images bleiben erhalten, damit du zurückkannst.';

  @override
  String get dkNoteRelease =>
      'Ob eine neue Version Handarbeit verlangt, kann die App nicht wissen. Lies im Zweifel zuerst die Versionshinweise.';

  @override
  String get dkNoteRestoreData =>
      'Daten kehren dabei nicht zurück. Hat die neuere Version ihre Datenbank umgebaut, startet die ältere vielleicht nicht. Dann hilft ein Backup.';

  @override
  String get dkNoteRestoreSwap => 'Die jetzt laufende Version bleibt aufgehoben, falls du wieder zu ihr willst.';

  @override
  String dkNoteSpace(String free) {
    return 'Nur noch $free frei, wo Docker seine Images ablegt';
  }

  @override
  String get dkNothingDeleted => 'Die App löscht nie Images, Volumes oder Netzwerke';

  @override
  String get dkNothingHere => 'Hier ist nichts';

  @override
  String get dkPhaseReplacing => 'Container werden ersetzt';

  @override
  String get dkPlanLoading => 'Prüfe, was sich ändern würde …';

  @override
  String get dkPodman => 'Hier antwortet Podman statt Docker. Das verwaltet die App nicht.';

  @override
  String get dkPortInside => 'Nur zwischen Containern';

  @override
  String get dkPortLocal => 'Nur auf dem System selbst';

  @override
  String get dkPortPublic => 'Im Netzwerk erreichbar';

  @override
  String get dkPorts => 'Ports';

  @override
  String get dkPrivileged => 'Dieser Container läuft mit vollen Rechten über das System.';

  @override
  String dkProblems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mit Problemen',
      one: '1 mit Problem',
    );
    return '$_temp0';
  }

  @override
  String get dkProject => 'Compose-Projekt';

  @override
  String get dkProjectAsWhole => 'Ein Compose-Projekt wird als Ganzes aktualisiert.';

  @override
  String get dkReadOnly => 'nur lesend';

  @override
  String get dkRemoveKept => 'Entfernen';

  @override
  String get dkRemoveKeptHint =>
      'Du kannst danach von hier aus nicht mehr zu ihr zurück. Image und Volumes bleiben auf dem System.';

  @override
  String get dkRemoveKeptTitle => 'Vorherige Version entfernen?';

  @override
  String get dkRestart => 'Neu starten';

  @override
  String get dkRestartHint => 'Kurzzeitig ist er nicht erreichbar.';

  @override
  String get dkRestartPolicy => 'Neustart-Regel';

  @override
  String dkRestartTitle(String name) {
    return '$name neu starten?';
  }

  @override
  String get dkRestarting => 'Startet immer wieder neu';

  @override
  String get dkRestarts => 'Automatische Neustarts';

  @override
  String get dkRestore => 'Vorherige Version …';

  @override
  String get dkRestoreNow => 'Jetzt zurückkehren';

  @override
  String dkRestoreTitle(String name) {
    return 'Zur vorherigen Version von $name zurückkehren?';
  }

  @override
  String get dkRootless => 'Docker läuft hier ohne Root, für einen einzelnen Benutzer. Die App verwaltet es nicht.';

  @override
  String dkRunningOf(int running, int total) {
    return '$running von $total laufen';
  }

  @override
  String get dkSingle => 'Einzelne Container';

  @override
  String get dkSocket => 'Dieser Container kann Docker steuern und damit das ganze System.';

  @override
  String get dkStartedAt => 'Gestartet';

  @override
  String get dkStarting => 'Startet';

  @override
  String get dkStop => 'Stoppen';

  @override
  String get dkStopHint => 'Danach bleibt es aus, bis du es wieder startest. Daten bleiben erhalten.';

  @override
  String dkStopTitle(String name) {
    return '$name stoppen?';
  }

  @override
  String get dkStoppedAt => 'Gestoppt';

  @override
  String dkSystems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Systeme mit Docker',
      one: '1 System mit Docker',
    );
    return '$_temp0';
  }

  @override
  String get dkUnavailable => 'Docker ist nicht verfügbar';

  @override
  String dkUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nicht prüfbar',
      one: '1 nicht prüfbar',
    );
    return '$_temp0';
  }

  @override
  String get dkUnhealthy => 'Meldet Fehler';

  @override
  String get dkUnused => 'Unbenutzt';

  @override
  String get dkUpdate => 'Aktualisieren …';

  @override
  String get dkUpdateAvailable => 'Update verfügbar';

  @override
  String dkUpdateNamed(String name) {
    return '$name aktualisieren …';
  }

  @override
  String get dkUpdateNow => 'Jetzt aktualisieren';

  @override
  String get dkUpdateShort => 'Update';

  @override
  String dkUpdateTitle(String name) {
    return '$name aktualisieren?';
  }

  @override
  String get dkVolumes => 'Volumes';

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
  String get fmAccessChange => 'SSH-Verbindung ändern';

  @override
  String fmAccessChanged(String name) {
    return '$name hat sich geändert, seit diese Verbindung zugeordnet wurde. Es kann ein anderes System mit derselben Nummer oder demselben Namen sein.';
  }

  @override
  String get fmAccessDemo => 'In der Demo gibt es für dieses System keine SSH-Verbindung';

  @override
  String get fmAccessHint =>
      'Wähle die SSH-Verbindung, die zu diesem System führt. Die App prüft, ob das stimmt. Du siehst und änderst nur, was der angemeldete Benutzer darf.';

  @override
  String get fmAccessNone => 'SSH-Verbindung zuordnen oder einrichten';

  @override
  String fmAccessUnprovenBody(String address, String name) {
    return 'Die Verbindung funktioniert, aber mit diesem Benutzer kann die App nicht erkennen, welcher Rechner es ist. Ist $address nicht $name, würdest du später Dateien auf dem falschen System ändern.';
  }

  @override
  String get fmAccessUnprovenDo => 'Ja, zuordnen';

  @override
  String fmAccessUnprovenTitle(String name) {
    return 'Führt das zu $name?';
  }

  @override
  String fmActionsFor(String name) {
    return 'Aktionen für $name';
  }

  @override
  String get fmAdd => 'Hochladen oder anlegen';

  @override
  String get fmArchiveDamaged => 'Archiv ist beschädigt';

  @override
  String get fmArchiveDamagedHint =>
      'Der Inhalt passt nicht zu den Prüfsummen oder zum Aufbau. Es wurde nichts entpackt.';

  @override
  String get fmArchiveDuplicate => 'doppelt vorhanden';

  @override
  String fmArchiveHolds(String files, String size) {
    return '$files, entpackt $size';
  }

  @override
  String get fmArchiveHostile => 'Archiv wirkt gefährlich';

  @override
  String get fmArchiveHostileHint => 'Es ist so gebaut, dass es sich riesig aufbläht. Die App entpackt es nicht.';

  @override
  String get fmArchiveIncompleteHint => 'Das Ende fehlt. Es wurde nichts entpackt.';

  @override
  String fmArchiveLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge werden ausgelassen, weil sie unsicher sind oder nicht unterstützt werden',
      one: '$count Eintrag wird ausgelassen, weil er unsicher ist oder nicht unterstützt wird',
    );
    return '$_temp0';
  }

  @override
  String get fmArchiveReading => 'Archiv wird gelesen …';

  @override
  String get fmArchiveUnsafeLink => 'Verknüpfung nach außen';

  @override
  String get fmArchiveUnsafePath => 'führt aus dem Ordner heraus';

  @override
  String get fmArchiveUnsupported => 'verschlüsselt oder unbekanntes Verfahren';

  @override
  String get fmAscending => 'Aufsteigend';

  @override
  String get fmBroken => 'Ziel fehlt';

  @override
  String fmCancelTransfer(String name) {
    return '$name abbrechen';
  }

  @override
  String get fmCancelled => 'Abgebrochen';

  @override
  String get fmChangedBody =>
      'Jemand oder etwas hat diese Datei geändert, nachdem du sie geöffnet hast. Überschreiben ersetzt diese Änderungen; die Version auf dem System bleibt als Sicherung erhalten. Neu laden verwirft deine Änderungen.';

  @override
  String get fmChangedDeleted =>
      'Diese Datei gibt es auf dem System nicht mehr. Speichern legt sie neu an. Öffnen darf sie dann nur ihr Eigentümer.';

  @override
  String get fmChangedLoad => 'Neu laden';

  @override
  String get fmChangedOutside => 'Diese Datei wurde auf dem System geändert, während sie hier offen war.';

  @override
  String get fmChangedOverwrite => 'Trotzdem speichern';

  @override
  String get fmClearTransfers => 'Fertige ausblenden';

  @override
  String fmClipCopy(String host, String what) {
    return '$what von $host kopieren';
  }

  @override
  String fmClipMove(String host, String what) {
    return '$what auf $host verschieben';
  }

  @override
  String get fmClipWhere => 'Öffne den Zielordner, auf jedem System möglich.';

  @override
  String fmCloseTab(String name) {
    return 'Tab $name schließen';
  }

  @override
  String get fmCompareTitle => 'Von dieser Version zu deinem Text';

  @override
  String get fmCompress => 'Als Archiv packen';

  @override
  String get fmCompressDo => 'Packen';

  @override
  String get fmCompressHint =>
      'Das Archiv darf nur der angemeldete Benutzer öffnen, egal was darin ist. Der Inhalt läuft durch dieses Handy.';

  @override
  String get fmCompressTarHint => 'behält Linux-Rechte und Verknüpfungen';

  @override
  String get fmCompressZipHint => 'lässt sich überall öffnen, auch unter Windows';

  @override
  String get fmConfigFiles => 'Konfigurationsdateien';

  @override
  String get fmConflictFolderHint => 'Ordner werden nie zusammengeführt oder überschrieben.';

  @override
  String get fmConflictHint =>
      'Überschreiben schreibt den neuen Inhalt endgültig in die vorhandenen Dateien. Deren Eigentümer, Berechtigungen und Zugriffslisten bleiben.';

  @override
  String fmConflictLargeHint(int mib) {
    return 'Dateien über $mib MiB überschreibt die App nicht: Bei einem Abbruch könnte eine halbe Datei zurückbleiben. Behalte beide, oder lösche die alte vorher.';
  }

  @override
  String get fmConflictMoveHint => 'Verschieben ersetzt nie etwas. Behalte beide, oder lösche das Vorhandene vorher.';

  @override
  String fmConflictTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Namen sind schon vorhanden',
      one: '$count Name ist schon vorhanden',
    );
    return '$_temp0';
  }

  @override
  String get fmCopyAccessBody =>
      'Die App kann nicht erkennen, ob ein Original durch eine Zugriffsliste (ACL) geschützt ist. Mit denselben Berechtigungen könnten dann mehr Nutzer die Kopie lesen als das Original.';

  @override
  String get fmCopyAccessPrivate => 'Nur der Eigentümer';

  @override
  String get fmCopyAccessSame => 'Berechtigungen wie beim Original';

  @override
  String get fmCopyAccessTitle => 'Wer darf die Kopien öffnen?';

  @override
  String get fmCopyHere => 'Hierher kopieren';

  @override
  String fmCopyHereTo(String host) {
    return 'Nach $host kopieren';
  }

  @override
  String get fmCopyPath => 'Pfad kopieren';

  @override
  String get fmCopyTo => 'Kopieren nach …';

  @override
  String get fmCounting => 'Inhalt wird gezählt …';

  @override
  String get fmCriticalAdd => 'In einen Systemordner legen?';

  @override
  String get fmCriticalBody =>
      'Davon hängt das System oder die Anmeldung ab. Ein Fehler kann Dienste lahmlegen, dich aussperren oder den Start verhindern.';

  @override
  String get fmCriticalDelete => 'Davon hängt das System oder die Anmeldung ab.';

  @override
  String fmCriticalSave(String name) {
    return 'Systemdatei $name speichern?';
  }

  @override
  String get fmCrossFrom => 'Von';

  @override
  String get fmCrossHint =>
      'Alles läuft verschlüsselt durch dieses Handy, ohne darauf gespeichert zu werden. Das kostet Datenvolumen für Empfang und Versand. Eigentümer, Zugriffslisten und besondere Rechte werden nicht übernommen.';

  @override
  String get fmCrossMoveHint =>
      'Das Original bleibt. Zwischen Systemen verschiebt die App nicht. Du kannst es danach löschen, wenn du die Kopie angesehen hast.';

  @override
  String get fmCrossPrivate => 'Nur der angemeldete Benutzer darf sie öffnen';

  @override
  String get fmCrossPrivateHint =>
      'Sonst bekommen die Kopien die Rechte der Originale, ohne deren Zugriffslisten zu kennen.';

  @override
  String get fmCrossTitle => 'Auf ein anderes System kopieren';

  @override
  String get fmCrossTo => 'Nach';

  @override
  String get fmCrossVerify => 'Zurücklesen und vergleichen';

  @override
  String get fmCrossVerifyHint =>
      'Beweist, dass jede Datei unverändert angekommen ist. Braucht etwa doppelt so viel Datenvolumen.';

  @override
  String get fmDeleteBody => 'Das lässt sich nicht rückgängig machen.';

  @override
  String fmDeleteFolderBody(String files, String folders) {
    return 'Das löscht $files in $folders endgültig. Das lässt sich nicht rückgängig machen.';
  }

  @override
  String fmDeleteMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge löschen?',
      one: '$count Eintrag löschen?',
    );
    return '$_temp0';
  }

  @override
  String fmDeleteSize(String size) {
    return 'Größe: $size';
  }

  @override
  String fmDeleteTitle(String name) {
    return '$name löschen?';
  }

  @override
  String fmDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge gelöscht',
      one: '$count Eintrag gelöscht',
    );
    return '$_temp0';
  }

  @override
  String get fmDeleting => 'Wird gelöscht …';

  @override
  String get fmDescending => 'Absteigend';

  @override
  String get fmDiscard => 'Verwerfen';

  @override
  String fmDone(String size) {
    return 'Fertig, $size';
  }

  @override
  String get fmDownload => 'Herunterladen';

  @override
  String get fmEmpty => 'Dieser Ordner ist leer';

  @override
  String get fmEnter => 'Öffnen';

  @override
  String fmEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Einträge', one: '$count Eintrag');
    return '$_temp0';
  }

  @override
  String get fmErrAttributes => 'Eigentümer oder Berechtigungen lassen sich nicht erhalten';

  @override
  String get fmErrAttributesCopied => 'Es wurde alles kopiert, aber manche Ordner darf nur ihr Eigentümer öffnen.';

  @override
  String get fmErrAttributesHint => 'Der angemeldete Benutzer darf sie nicht setzen. Es wurde nichts geändert.';

  @override
  String get fmErrChanged => 'Inzwischen geändert';

  @override
  String fmErrChangedHint(String path) {
    return '$path ist nicht mehr das, was du gesehen hast. Es wurde nichts weiter geändert.';
  }

  @override
  String get fmErrCrossDevice => 'Auf einem anderen Dateisystem';

  @override
  String get fmErrCrossDeviceHint => 'Dorthin lässt es sich nicht einfach verschieben.';

  @override
  String get fmErrDevice => 'Das Handy kann das nicht öffnen';

  @override
  String get fmErrDeviceFull => 'Kein Platz mehr auf dem Handy';

  @override
  String get fmErrDeviceHint => 'Wähle einen anderen Ort oder eine andere Datei.';

  @override
  String get fmErrExists => 'Schon vorhanden';

  @override
  String fmErrExistsHint(String name) {
    return '$name gibt es dort schon. Es wurde nichts überschrieben.';
  }

  @override
  String get fmErrFailed => 'Der Server hat das abgelehnt';

  @override
  String get fmErrIncomplete => 'Nicht vollständig übertragen';

  @override
  String get fmErrIncompleteHint =>
      'Was angekommen ist, stimmt nicht mit dem Original überein. Das Ziel wurde nicht ersetzt.';

  @override
  String get fmErrIntoItself => 'Ein Ordner passt nicht in sich selbst';

  @override
  String get fmErrLost => 'Verbindung verloren';

  @override
  String get fmErrLostHint =>
      'Es ist nicht sicher, ob die letzte Änderung noch wirksam wurde. Sieh dir den Ordner erneut an, bevor du sie wiederholst.';

  @override
  String get fmErrMount => 'Hier ist etwas eingehängt';

  @override
  String fmErrMountHint(String path) {
    return '$path ist ein anderes Dateisystem, vielleicht eine Platte oder Freigabe. Von hier aus wird es nicht gelöscht.';
  }

  @override
  String get fmErrNoSftp => 'Kein Dateizugriff';

  @override
  String get fmErrNoSftpHint =>
      'Der SSH-Server bietet kein SFTP an. Die App ändert daran nichts; das Terminal geht weiterhin.';

  @override
  String get fmErrNoSpace => 'Kein Speicherplatz mehr';

  @override
  String get fmErrNoSpaceHint => 'Das Dateisystem des Servers ist voll.';

  @override
  String get fmErrNotFound => 'Nicht mehr vorhanden';

  @override
  String fmErrNotFoundHint(String path) {
    return '$path gibt es nicht.';
  }

  @override
  String get fmErrPermission => 'Keine Berechtigung';

  @override
  String fmErrPermissionHint(String path) {
    return 'Der angemeldete Benutzer darf das mit $path nicht.';
  }

  @override
  String get fmErrProtected => 'Teil des Systems';

  @override
  String fmErrProtectedHint(String path) {
    return 'Ohne $path würde das System nicht funktionieren. Die App löscht oder verschiebt es nicht.';
  }

  @override
  String get fmErrReadOnly => 'Dateisystem ist schreibgeschützt';

  @override
  String get fmErrTooMany => 'Zu groß für hier';

  @override
  String fmErrTooManyHint(int count) {
    return 'Die App bearbeitet höchstens $count Einträge auf einmal. Nimm dafür das Terminal.';
  }

  @override
  String get fmErrUnsafe => 'Lässt sich nicht sicher überschreiben';

  @override
  String get fmErrUnsupported => 'Damit nicht möglich';

  @override
  String get fmExecute => 'Ausführen';

  @override
  String get fmExternal => 'Weitere SSH-Server';

  @override
  String get fmExtract => 'Entpacken';

  @override
  String get fmExtractFolder => 'Name des neuen Ordners';

  @override
  String get fmExtractHint =>
      'Entpackt wird immer in einen neuen Ordner, nie über Vorhandenes. Der Inhalt läuft durch dieses Handy, weil SFTP auf dem Server nichts entpacken kann.';

  @override
  String get fmExtractInto => 'Zielordner';

  @override
  String get fmExtractKeep => 'Berechtigungen aus dem Archiv';

  @override
  String get fmExtractKeepHint =>
      'Sonst darf nur der angemeldete Benutzer die Dateien öffnen. Schreiben dürfen andere nie.';

  @override
  String fmFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Dateien', one: '$count Datei');
    return '$_temp0';
  }

  @override
  String fmFilesOf(String name) {
    return 'Dateien von $name';
  }

  @override
  String get fmFind => 'Suchen';

  @override
  String get fmFindSpace => 'Was belegt den Platz?';

  @override
  String fmFirst(String name) {
    return '$name als Nächstes';
  }

  @override
  String fmFolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Ordnern', one: '$count Ordner');
    return '$_temp0';
  }

  @override
  String get fmForeverHint => 'Macht Platz frei. Lässt sich nicht rückgängig machen.';

  @override
  String fmFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Treffer unterhalb dieses Ordners',
      one: '$count Treffer unterhalb dieses Ordners',
    );
    return '$_temp0';
  }

  @override
  String fmFoundMany(int count) {
    return 'Die ersten $count Treffer. Gib mehr ein, um einzugrenzen.';
  }

  @override
  String fmFree(String free, String size) {
    return '$free von $size frei';
  }

  @override
  String get fmGoTo => 'Zu Pfad gehen';

  @override
  String get fmGroup => 'Gruppe';

  @override
  String get fmGroupAclHint =>
      'Hat der Eintrag eine Zugriffsliste (ACL), gelten Rechte der Gruppe auch für die Nutzer und Gruppen darin.';

  @override
  String get fmHidden => 'Versteckte Dateien';

  @override
  String get fmHiddenHint => 'Namen mit Punkt am Anfang, auch die Sicherungen dieser App';

  @override
  String get fmHomeFolder => 'Persönlicher Ordner';

  @override
  String get fmHomeSearch => 'Systeme suchen';

  @override
  String get fmInPlaceDo => 'Direkt schreiben';

  @override
  String get fmInPlaceNoBackup =>
      'In diesem Ordner darfst du keine Dateien anlegen. Deshalb gibt es keine Sicherung. Bricht die Verbindung beim Schreiben ab, kann die Datei unvollständig bleiben.';

  @override
  String get fmInPlaceTitle => 'Direkt in die Datei schreiben?';

  @override
  String fmInterrupted(String amount) {
    return 'Unterbrochen bei $amount';
  }

  @override
  String get fmKeepBoth => 'Beide behalten';

  @override
  String get fmKeepEditing => 'Weiter bearbeiten';

  @override
  String get fmKindFile => 'Datei';

  @override
  String get fmKindFolder => 'Ordner';

  @override
  String get fmKindLink => 'Verknüpfung';

  @override
  String get fmKindSpecial => 'Gerät oder Socket';

  @override
  String get fmLineNumbers => 'Zeilennummern';

  @override
  String fmLinksOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Verknüpfungen ausgelassen, weil sie nach außen führen',
      one: '$count Verknüpfung ausgelassen, weil sie nach außen führt',
    );
    return '$_temp0';
  }

  @override
  String get fmLogs => 'Protokolle ansehen';

  @override
  String get fmMatchCase => 'Groß- und Kleinschreibung';

  @override
  String fmMatchOf(int at, int count) {
    return '$at von $count';
  }

  @override
  String get fmModified => 'Geändert';

  @override
  String fmMorePlaces(int count) {
    return 'Weitere Orte ($count)';
  }

  @override
  String get fmMountsUnknown =>
      'Der Server verrät nicht, ob darin eine Platte oder Freigabe eingehängt ist. Deren Inhalt würde dann mit gelöscht.';

  @override
  String get fmMove => 'Verschieben';

  @override
  String get fmMoveByCopy =>
      'Dorthin kann die App nur kopieren, über das Handy und mit Datenverbrauch. Zugriffslisten und besondere Attribute kommen dabei nicht mit. Deshalb bleibt das Original. Lösche es selbst, wenn du die Kopie geprüft hast.';

  @override
  String get fmMoveByCopyDo => 'Stattdessen kopieren';

  @override
  String get fmMoveHere => 'Hierher verschieben';

  @override
  String get fmMoveTo => 'Verschieben nach …';

  @override
  String get fmMoving => 'Wird verschoben …';

  @override
  String get fmNameInvalid => 'Dieser Name geht nicht';

  @override
  String get fmNameTaken => 'Diesen Namen gibt es hier schon';

  @override
  String get fmNewFile => 'Neue Textdatei';

  @override
  String get fmNewFolder => 'Neuer Ordner';

  @override
  String get fmNewTab => 'Neuer Tab';

  @override
  String get fmNext => 'Nächster';

  @override
  String get fmNoHost => 'Diesen SSH-Host gibt es nicht mehr.';

  @override
  String get fmNoTransfers => 'Keine Übertragungen';

  @override
  String get fmNoVersions => 'Bei jedem Speichern hebt die App die vorherige Version auf. Bisher gibt es keine.';

  @override
  String fmNotSetUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Systeme ohne SSH-Verbindung',
      one: '$count System ohne SSH-Verbindung',
    );
    return '$_temp0';
  }

  @override
  String get fmNotText => 'Das ist keine Textdatei. Du kannst sie herunterladen.';

  @override
  String get fmNothingFound => 'Nichts gefunden';

  @override
  String get fmOnePane => 'Ein Fenster';

  @override
  String get fmOnlyHidden => 'Hier gibt es nur versteckte Dateien. Unter „Ansicht“ kannst du sie einblenden.';

  @override
  String get fmOpenFolder => 'Öffnen';

  @override
  String get fmOpenInTab => 'In neuem Tab öffnen';

  @override
  String get fmOpenText => 'Als Text öffnen';

  @override
  String get fmOtherServerOpen => 'Ja, öffnen';

  @override
  String fmOtherServerUnproven(String server, String address, String name) {
    return 'Die App ist gerade nicht mit $server verbunden, deshalb kann sie es nicht prüfen. Ist $address noch $name? Sonst würdest du Dateien auf dem falschen System ändern.';
  }

  @override
  String get fmOthers => 'Andere';

  @override
  String fmOverwrite(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien überschreiben',
      one: '$count Datei überschreiben',
    );
    return '$_temp0';
  }

  @override
  String fmOverwriteTitle(String name) {
    return '$name überschreiben?';
  }

  @override
  String get fmOwner => 'Eigentümer';

  @override
  String get fmOwnerChange => 'Eigentümer ändern';

  @override
  String get fmOwnerFolder => 'Nur der Ordner selbst ändert sich, nicht sein Inhalt.';

  @override
  String fmOwnerOf(String name) {
    return 'Eigentümer von $name';
  }

  @override
  String get fmOwnerSpecialBits => 'Ein Programm mit besonderen Rechten (setuid, Capabilities) verliert diese dabei.';

  @override
  String get fmOwnerUnknown => 'Diesen Namen gibt es hier nicht. Eine Nummer geht auch.';

  @override
  String get fmPartEnd => 'Ende der Datei';

  @override
  String fmPartHint(String size) {
    return 'Dateien über $size werden in Teilen gezeigt und lassen sich hier nicht bearbeiten.';
  }

  @override
  String fmPartOf(String from, String to, String size) {
    return '$from bis $to von $size';
  }

  @override
  String get fmPartStart => 'Anfang der Datei';

  @override
  String get fmPath => 'Pfad';

  @override
  String get fmPathInvalid => 'Ein Pfad beginnt mit /';

  @override
  String fmPause(String name) {
    return '$name anhalten';
  }

  @override
  String get fmPauseAll => 'Alle anhalten';

  @override
  String fmPaused(String amount) {
    return 'Angehalten bei $amount';
  }

  @override
  String get fmPermissions => 'Berechtigungen';

  @override
  String get fmPermissionsChange => 'Berechtigungen ändern';

  @override
  String fmPermissionsOf(String name) {
    return 'Berechtigungen von $name';
  }

  @override
  String get fmPictureFailed => 'Dieses Bild lässt sich nicht anzeigen. Du kannst es herunterladen.';

  @override
  String fmPictureTooLarge(String size) {
    return 'Bilder über $size zeigt die App nicht an. Du kannst es herunterladen.';
  }

  @override
  String get fmPin => 'Anheften';

  @override
  String get fmPlaceAdd => 'Ordner hinzufügen';

  @override
  String get fmPlaceDocker => 'Docker-Daten';

  @override
  String fmPlaceEdit(String name) {
    return '$name bearbeiten';
  }

  @override
  String get fmPlaceEtc => 'Systemkonfiguration';

  @override
  String get fmPlaceLog => 'Systemprotokolle';

  @override
  String get fmPlaceMnt => 'Eingebundene Speicher';

  @override
  String get fmPlaceName => 'Name (optional)';

  @override
  String get fmPlaceNas => 'Freigaben des NAS';

  @override
  String get fmPlaceOpt => 'Zusatzsoftware';

  @override
  String get fmPlacePve => 'Proxmox-Konfiguration';

  @override
  String fmPlaceRemove(String name) {
    return '$name entfernen';
  }

  @override
  String get fmPlaceRoot => 'Gesamtes Dateisystem';

  @override
  String get fmPlaceSrv => 'Daten von Diensten';

  @override
  String get fmPlaceUsers => 'Benutzerordner';

  @override
  String get fmPlaceVz => 'Lokaler Proxmox-Speicher';

  @override
  String get fmPlaces => 'Schnellzugriff';

  @override
  String get fmPlacesEdit => 'Schnellzugriff bearbeiten';

  @override
  String get fmPlacesHint =>
      'Weitere wichtige Ordner erscheinen hier, sobald die App einmal verbunden war und sie gefunden hat.';

  @override
  String get fmPlacesOn => 'System';

  @override
  String fmPlacesOwn(String host) {
    return 'Deine Ordner auf $host';
  }

  @override
  String get fmPlacesOwnEmpty => 'Füge Ordner hinzu, die du oft brauchst. Der Stern in einem Ordner macht dasselbe.';

  @override
  String get fmPrevious => 'Vorheriger';

  @override
  String fmProgressOf(int done, int total) {
    return '$done von $total';
  }

  @override
  String get fmRead => 'Lesen';

  @override
  String get fmRecent => 'Zuletzt geöffnet';

  @override
  String get fmRecentClear => 'Verlauf löschen';

  @override
  String get fmRecentCleared => 'Verlauf gelöscht';

  @override
  String get fmRecentEmpty =>
      'Textdateien, die du öffnest, erscheinen hier. Gemerkt werden nur Ort und Zeit, nur auf diesem Handy.';

  @override
  String get fmRecentKeep => 'Geöffnete Dateien merken';

  @override
  String get fmRecentOff => 'Der Verlauf ist aus. Die App merkt sich nicht, welche Dateien du öffnest.';

  @override
  String get fmRecentOptions => 'Optionen für den Verlauf';

  @override
  String get fmRecentRemove => 'Aus dem Verlauf entfernen';

  @override
  String get fmReconnecting => 'Verbindung verloren, neuer Versuch …';

  @override
  String get fmRedo => 'Wiederholen';

  @override
  String fmRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unsichere Einträge ausgelassen',
      one: '$count unsicherer Eintrag ausgelassen',
    );
    return '$_temp0';
  }

  @override
  String get fmRename => 'Umbenennen';

  @override
  String fmRenameTitle(String name) {
    return '$name umbenennen';
  }

  @override
  String get fmReplace => 'Ersetzen';

  @override
  String get fmReplaceAll => 'Alle ersetzen';

  @override
  String get fmReplaceWith => 'Ersetzen durch';

  @override
  String get fmResumeAll => 'Alle fortsetzen';

  @override
  String fmRetryTransfer(String name) {
    return '$name erneut übertragen';
  }

  @override
  String get fmReview => 'Deine Änderungen';

  @override
  String fmReviewCount(int added, int removed) {
    return 'Zeilen neu: $added, entfernt: $removed';
  }

  @override
  String get fmReviewFirst => 'Änderungen vor dem Speichern zeigen';

  @override
  String get fmReviewNone => 'Es gibt keinen Unterschied';

  @override
  String get fmReviewRough => 'Die Dateien sind zu verschieden, um sie Zeile für Zeile zu vergleichen.';

  @override
  String get fmReviewShow => 'Änderungen anzeigen';

  @override
  String get fmRootHint => 'Du arbeitest hier mit root-Rechten';

  @override
  String get fmSaveUnknown =>
      'Verbindung verloren. Es ist nicht sicher, ob die Datei gespeichert wurde. Dein Text ist noch hier; speichere erneut, dann zeigt es sich.';

  @override
  String get fmSaved => 'Gespeichert. Die vorherige Version bleibt erhalten.';

  @override
  String get fmSavedNoBackup => 'Gespeichert, ohne Sicherung';

  @override
  String get fmSearch => 'Suchen';

  @override
  String get fmSearchBelow => 'Auch in Unterordnern suchen';

  @override
  String get fmSearchHint => 'Name';

  @override
  String get fmSelectAll => 'Alle auswählen';

  @override
  String fmSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ausgewählt',
      one: '$count ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String get fmSetUp => 'Einrichten';

  @override
  String get fmShowFolder => 'Ordner öffnen';

  @override
  String get fmShowPicture => 'Bild anzeigen';

  @override
  String get fmShowRights => 'Rechte und Eigentümer anzeigen';

  @override
  String get fmSkip => 'Auslassen';

  @override
  String get fmSkipDenied => 'keine Berechtigung';

  @override
  String get fmSkipMount => 'anderer Datenträger';

  @override
  String get fmSkipNetwork => 'Netzwerkfreigabe';

  @override
  String get fmSkipVirtual => 'virtuell, belegt keinen Platz';

  @override
  String fmSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Spezialdateien ausgelassen',
      one: '$count Spezialdatei ausgelassen',
    );
    return '$_temp0';
  }

  @override
  String get fmSourceChanged => 'das Original wurde währenddessen geändert';

  @override
  String get fmSpace => 'Speicheranalyse';

  @override
  String get fmSpaceCut => 'Zu viele Einträge: Es wurde nur ein Teil gezählt. Beginne in einem Unterordner.';

  @override
  String get fmSpaceDirect => 'Dateien direkt hier';

  @override
  String get fmSpaceFolders => 'Ordner nach Größe';

  @override
  String get fmSpaceLargestFiles => 'Größte Dateien';

  @override
  String get fmSpaceLargestFolders => 'Größte Ordner';

  @override
  String get fmSpaceMountsUnknown =>
      'Der Server verrät nicht, was wo eingehängt ist. Freigaben und andere Platten können mitgezählt sein.';

  @override
  String get fmSpaceNote =>
      'Gezählt werden die Dateigrößen, wie SFTP sie meldet. Dateien mit Lücken, etwa Festplatten von VMs, wirken größer als ihr Platzbedarf, und Hardlinks zählen jedes Mal. Es wird nichts geändert oder gelöscht.';

  @override
  String get fmSpacePartly => 'teilweise';

  @override
  String get fmSpaceSkipped => 'Nicht mitgezählt';

  @override
  String fmSpaceSoFar(String files, String size) {
    return 'Bisher $files, $size';
  }

  @override
  String get fmSpaceUpTo => 'Eine Ebene höher';

  @override
  String fmSpaceUsedBy(String path, String size) {
    return '$size in $path';
  }

  @override
  String get fmSpaceVirtual => 'Dieser Ordner kommt vom Kernel und belegt keinen Platz.';

  @override
  String get fmStateConnected => 'verbunden';

  @override
  String get fmStateOff => 'ausgeschaltet';

  @override
  String fmStorageMounted(String path) {
    return 'Liegt auf dem eingebundenen Speicher $path. Auch andere Systeme nutzen ihn vielleicht.';
  }

  @override
  String fmStorageShared(String path) {
    return 'Liegt auf dem Netzwerkspeicher $path. Eine Änderung sehen alle, die ihn nutzen.';
  }

  @override
  String fmSwitchServer(String name) {
    return 'Zu $name wechseln';
  }

  @override
  String get fmSwitchServerBody =>
      'Dieses System gehört zu einem anderen Proxmox-Server. Beim Wechsel enden offene Ordner, Übertragungen und Terminalsitzungen.';

  @override
  String fmSwitchServerTitle(String name) {
    return 'Zu $name wechseln?';
  }

  @override
  String get fmSystemsUnknown => 'Die Systeme erscheinen hier, sobald die App einmal mit diesem Server verbunden war.';

  @override
  String fmTabCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Tabs', one: '$count Tab');
    return '$_temp0';
  }

  @override
  String fmTabOf(String folder, String host) {
    return '$folder auf $host';
  }

  @override
  String get fmTabs => 'Offene Ordner';

  @override
  String get fmTarget => 'Zeigt auf';

  @override
  String get fmTerminalHere => 'Terminal in diesem Ordner';

  @override
  String get fmTerminalHereNot =>
      'Der Name dieses Ordners ist für einen Befehl nicht sicher. Öffne das Terminal und wechsle selbst dorthin.';

  @override
  String fmTerminalOf(String name) {
    return 'Terminal von $name';
  }

  @override
  String fmTimeLeft(String time) {
    return 'noch $time';
  }

  @override
  String get fmTitle => 'Dateien';

  @override
  String get fmToTrash => 'In den Papierkorb';

  @override
  String get fmToTrashHint => 'Lässt sich wiederherstellen. Belegt den Platz, bis du den Papierkorb leerst.';

  @override
  String fmTooLargeToSave(String size) {
    return 'Hier lassen sich nur Dateien bis $size bearbeiten';
  }

  @override
  String get fmTransfers => 'Übertragungen';

  @override
  String fmTransfersDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Übertragungen beendet',
      one: '$count Übertragung beendet',
    );
    return '$_temp0';
  }

  @override
  String fmTransfersFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fehlgeschlagen',
      one: '$count fehlgeschlagen',
    );
    return '$_temp0';
  }

  @override
  String get fmTransfersHint =>
      'Lass die App offen, solange etwas übertragen wird. Unterbrochenes geht später weiter, auch nach einem Neustart.';

  @override
  String get fmTransfersOk => 'Ohne Fehler';

  @override
  String fmTransfersOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count offene Übertragungen',
      one: '$count offene Übertragung',
    );
    return '$_temp0';
  }

  @override
  String get fmTrash => 'Papierkorb';

  @override
  String fmTrashAbout(String host) {
    return 'Papierkorb des angemeldeten Benutzers auf $host, gemeinsam mit dem Desktop, falls es einen gibt. Von selbst wird darin nie etwas gelöscht.';
  }

  @override
  String get fmTrashEmpty => 'Der Papierkorb ist leer';

  @override
  String get fmTrashEmptyDo => 'Papierkorb leeren';

  @override
  String get fmTrashEmptyTitle => 'Papierkorb leeren?';

  @override
  String fmTrashFrom(String folder) {
    return 'aus $folder';
  }

  @override
  String get fmTrashNoTitle => 'Hier ist kein Papierkorb möglich';

  @override
  String get fmTrashNotPrivate =>
      'Die App kann dort keinen Papierkorb führen, der vor anderen Benutzern des Systems sicher ist. Du kannst nur endgültig löschen.';

  @override
  String get fmTrashOtherDisk =>
      'Das liegt auf einer Netzwerkfreigabe oder einem Dateisystem ohne eigenen Papierkorb. Wegbewegen hieße, alles zu kopieren. Du kannst nur endgültig löschen.';

  @override
  String get fmTrashPurgeBody => 'Das löscht endgültig und lässt sich nicht rückgängig machen.';

  @override
  String get fmTrashRestore => 'Wiederherstellen';

  @override
  String fmTrashRestored(String folder, String name) {
    return '$name liegt wieder in $folder';
  }

  @override
  String fmTrashStays(int count) {
    return 'Bleibt liegen, von hier nicht löschbar: $count';
  }

  @override
  String fmTrashed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge in den Papierkorb gelegt',
      one: '$count Eintrag in den Papierkorb gelegt',
    );
    return '$_temp0';
  }

  @override
  String get fmTwoPanes => 'Zwei Fenster';

  @override
  String get fmType => 'Typ';

  @override
  String get fmUndo => 'Rückgängig';

  @override
  String fmUnfit(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Namen sind dort nicht möglich und wurden ausgelassen',
      one: '1 Name ist dort nicht möglich und wurde ausgelassen',
    );
    return '$_temp0';
  }

  @override
  String get fmUnpin => 'Nicht mehr anheften';

  @override
  String get fmUnreadableName =>
      'Die App kann diesen Namen nicht genau darstellen. Zur Sicherheit ändert sie hier nichts; nimm dafür das Terminal.';

  @override
  String get fmUnsaved => 'Nicht gespeichert';

  @override
  String get fmUnsavedBody => 'Deine Änderungen an dieser Datei sind nicht gespeichert.';

  @override
  String get fmUnsavedTitle => 'Änderungen verwerfen?';

  @override
  String get fmUpload => 'Vom Handy hochladen';

  @override
  String get fmVerified => 'geprüft';

  @override
  String get fmVerifyUploads => 'Uploads zurücklesen';

  @override
  String get fmVerifyUploadsHint =>
      'Vergleicht, was angekommen ist, mit der Datei. Braucht noch einmal so viele Daten.';

  @override
  String fmVerifying(String amount) {
    return 'Prüft $amount';
  }

  @override
  String get fmVersionLoad => 'In den Editor laden';

  @override
  String get fmVersionLoaded => 'In den Editor geladen. Speichere, um sie zu verwenden.';

  @override
  String get fmVersions => 'Frühere Versionen';

  @override
  String get fmVersionsHint =>
      'Sie liegen als versteckte Dateien neben dem Original und sind nur für dessen Eigentümer lesbar. Die App löscht sie nie von selbst.';

  @override
  String fmVersionsOf(String name) {
    return 'Frühere Versionen von $name';
  }

  @override
  String get fmView => 'Ansicht';

  @override
  String get fmWaiting => 'Wartet';

  @override
  String fmWaitingAt(int n) {
    return 'Wartet, Platz $n';
  }

  @override
  String get fmWorldWritable => 'Jeder Benutzer des Systems könnte das ändern.';

  @override
  String get fmWrapLines => 'Lange Zeilen umbrechen';

  @override
  String get fmWrite => 'Schreiben';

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
  String get guideHint =>
      'Die App tippt den Befehl nur ein. Du schickst ihn mit Enter ab und beantwortest Rückfragen selbst.';

  @override
  String get guideInsert => 'Einfügen';

  @override
  String get guideNext => 'Nächster Schritt';

  @override
  String get guidePrevious => 'Vorheriger Schritt';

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
  String mntAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Systeme brauchen Wartung',
      one: '1 System braucht Wartung',
    );
    return '$_temp0';
  }

  @override
  String get mntAvailable => 'Verfügbare Updates';

  @override
  String get mntBackupChecking => 'Suche das letzte Backup …';

  @override
  String get mntBackupFirst => 'Zuerst sichern';

  @override
  String get mntBackupLastFailed => 'Das letzte Backup ist fehlgeschlagen.';

  @override
  String get mntBackupNone => 'Kein Backup gefunden.';

  @override
  String mntBackupOld(String when) {
    return 'Letztes Backup: $when – nicht mehr ganz frisch';
  }

  @override
  String mntBackupRecent(String when) {
    return 'Letztes Backup: $when';
  }

  @override
  String get mntBackupSpace => 'Der Backup-Speicher wird knapp. Ein weiteres Backup passt eventuell nicht mehr.';

  @override
  String get mntBackupUnknown => 'Der Backup-Status konnte nicht gelesen werden.';

  @override
  String get mntBrokenBlock => 'Eine frühere Installation wurde nicht abgeschlossen. Schließe sie zuerst ab.';

  @override
  String get mntBrokenPackages => 'Pakete nicht vollständig installiert';

  @override
  String get mntBrokenPackagesHint =>
      'Einige Pakete sind nur halb installiert oder nicht eingerichtet. Das muss vor weiteren Updates behoben werden.';

  @override
  String mntBusy(String program) {
    return 'Die Paketverwaltung ist belegt ($program). Die App wartet darauf und hebt die Sperre nie selbst auf.';
  }

  @override
  String get mntCertAutoHint =>
      'Dieses Zertifikat erneuert Proxmox normalerweise selbst. Passiert das nicht, sieh in den Aufgaben des Knotens nach.';

  @override
  String get mntCertCustomHint =>
      'Das ist dein eigenes Zertifikat. Erneuere es auf dem Weg, auf dem du es eingerichtet hast (zum Beispiel ACME). Diese App fragt dich danach nach dem neuen.';

  @override
  String mntCertExpired(String date) {
    return 'Abgelaufen am $date';
  }

  @override
  String get mntCertUnknown => 'Gültigkeit unbekannt';

  @override
  String mntCertValid(String date) {
    return 'Gültig bis $date';
  }

  @override
  String get mntCertificate => 'Zertifikat der Weboberfläche';

  @override
  String get mntCertificates => 'Zertifikate der Knoten';

  @override
  String get mntCertificatesHint => 'Sieh nach, wie lange sie gültig sind';

  @override
  String get mntCertificatesIntro =>
      'Proxmox erneuert eigene Zertifikate rechtzeitig selbst. Du musst nur etwas tun, wenn eines bald abläuft.';

  @override
  String get mntCertificatesTrusted => 'Fingerabdrücke, die diese App akzeptiert';

  @override
  String get mntChangelog => 'Änderungsprotokoll anzeigen';

  @override
  String get mntChangelogUnavailable => 'Für dieses Paket ist kein Änderungsprotokoll verfügbar.';

  @override
  String get mntCheck => 'Nach Updates suchen';

  @override
  String get mntCheckAgain => 'Erneut prüfen';

  @override
  String mntCheckAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Systeme prüfen',
      one: '1 System prüfen',
    );
    return '$_temp0';
  }

  @override
  String get mntCheckFailed => 'Die letzte Prüfung ist fehlgeschlagen';

  @override
  String get mntCheckFailedHint => 'Prüfe erneut, um den Grund zu sehen.';

  @override
  String mntCheckedAt(String when) {
    return 'Geprüft: $when';
  }

  @override
  String get mntChecking => 'Suche nach Updates …';

  @override
  String mntCheckingAll(int done, int total) {
    return '$done von $total geprüft';
  }

  @override
  String mntChecksBlocked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Punkte verhindern das Upgrade',
      one: '1 Punkt verhindert das Upgrade',
    );
    return '$_temp0';
  }

  @override
  String mntChecksOk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Prüfungen bestanden',
      one: '1 Prüfung bestanden',
    );
    return '$_temp0';
  }

  @override
  String get mntChecksPassed => 'Alle Prüfungen bestanden';

  @override
  String mntChecksWarnings(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Hinweise', one: '1 Hinweis');
    return '$_temp0';
  }

  @override
  String get mntCkBackports => 'Backports sind aktiv';

  @override
  String get mntCkBackportsHint => 'Pakete aus Backports können stören. Schalte die Quelle für das Upgrade ab.';

  @override
  String get mntCkBackup => 'Backup aus den letzten 24 Stunden';

  @override
  String get mntCkBackupHint => 'Ohne aktuelles, erfolgreiches Backup gibt es keinen Weg zurück.';

  @override
  String get mntCkBootSpace => 'Freier Platz auf /boot';

  @override
  String get mntCkBusy => 'Paketverwaltung belegt';

  @override
  String get mntCkContainer => 'Proxmox kann die neue Version als Container starten';

  @override
  String mntCkContainerBad(String version) {
    return 'pve-container $version auf deinem Knoten kennt diese Version noch nicht. Der Container startet danach eventuell nicht mehr. Aktualisiere zuerst den Knoten.';
  }

  @override
  String get mntCkContainerUnknown =>
      'Die Version von pve-container konnte nicht gelesen werden. Stelle sicher, dass der Knoten aktuell ist.';

  @override
  String get mntCkExcluded => 'Daten außerhalb des Backups';

  @override
  String get mntCkExcludedHint =>
      'Diese Laufwerke sind in keinem Backup enthalten. Sichere wichtige Daten daraus separat.';

  @override
  String mntCkFailedUnits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fehlgeschlagene Dienste',
      one: '1 fehlgeschlagener Dienst',
    );
    return '$_temp0';
  }

  @override
  String mntCkForeign(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Pakete ohne Quelle',
      one: '1 Paket ohne Quelle',
    );
    return '$_temp0';
  }

  @override
  String get mntCkForeignHint => 'Von Hand installiert oder übrig geblieben. Sie werden nicht mit hochgestuft.';

  @override
  String mntCkHeld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zurückgehaltene Pakete',
      one: '1 zurückgehaltenes Paket',
    );
    return '$_temp0';
  }

  @override
  String get mntCkHeldHint => 'Zurückgehaltene Pakete bleiben auf der alten Version und können das Upgrade blockieren.';

  @override
  String get mntCkNesting => 'Container-Option „Nesting“';

  @override
  String get mntCkNestingHint =>
      'Neuere Versionen brauchen in unprivilegierten Containern „Nesting“, sonst starten einige Dienste nicht. Aktiviere es in den Container-Optionen.';

  @override
  String get mntCkNoBroken => 'Keine unvollständigen Pakete';

  @override
  String get mntCkNoHeld => 'Keine zurückgehaltenen Pakete';

  @override
  String get mntCkNoThirdParty => 'Keine Drittanbieter-Quellen';

  @override
  String get mntCkNotVerified => 'Backup nicht verifiziert';

  @override
  String get mntCkNotVerifiedHint =>
      'Nur Proxmox Backup Server kann Archive verifizieren. Sicherheit gibt ein testweises Wiederherstellen.';

  @override
  String mntCkPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count normale Updates stehen aus',
      one: '1 normales Update steht aus',
    );
    return '$_temp0';
  }

  @override
  String get mntCkPendingHint => 'Installiere zuerst die normalen Updates.';

  @override
  String get mntCkRebootHint => 'Starte das System vor dem Upgrade neu.';

  @override
  String get mntCkRoot => 'Root-Rechte';

  @override
  String get mntCkServices => 'Programme mit eigenen Upgrade-Schritten';

  @override
  String get mntCkServicesHint =>
      'Datenbanken und Laufzeitumgebungen wechseln oft die Hauptversion. Lies vorher deren Upgrade-Hinweise.';

  @override
  String get mntCkSources => 'Paketquellen der Distribution';

  @override
  String mntCkSourcesMixed(String names) {
    return 'Es sind Quellen einer anderen Version aktiv: $names';
  }

  @override
  String get mntCkSourcesNone => 'Es ist keine Paketquelle der Distribution aktiv.';

  @override
  String get mntCkSpace => 'Freier Speicherplatz';

  @override
  String get mntCkSpaceUnknown => 'Konnte nicht ermittelt werden.';

  @override
  String mntCkSpaceValue(String free, String needed) {
    return '$free frei, $needed empfohlen';
  }

  @override
  String get mntCkSystem => 'Unterstützte Ausgangsversion';

  @override
  String get mntCkSystemBad => 'Das System hat nicht mehr die Version, von der dieses Upgrade ausgeht.';

  @override
  String mntCkThirdParty(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Drittanbieter-Quellen',
      one: '1 Drittanbieter-Quelle',
    );
    return '$_temp0';
  }

  @override
  String get mntCkThirdPartyHint =>
      'Kläre, ob es dort schon Pakete für die neue Version gibt. Wenn nicht, schalte sie vor dem Upgrade ab.';

  @override
  String get mntCkUpToDate => 'Alle normalen Updates installiert';

  @override
  String get mntCkVerified => 'Backup verifiziert';

  @override
  String get mntCkVerifyFailed => 'Die Verifikation des Backups ist fehlgeschlagen';

  @override
  String get mntConsoleOnlyHint =>
      'Auf diesem System zeigt nur der Paketmanager selbst alle Änderungen, auch entfernte Pakete und neue Signaturschlüssel. Du bestätigst sie in der Konsole:';

  @override
  String get mntConsoleOnlyTitle => 'In der Konsole installieren';

  @override
  String mntConsoleTab(String name) {
    return 'Upgrade $name';
  }

  @override
  String get mntDetails => 'Details';

  @override
  String mntDownloadSize(String size) {
    return '$size Download';
  }

  @override
  String mntDuration(String duration) {
    return 'Dauer: $duration';
  }

  @override
  String get mntFailInterruptedBefore =>
      'Eine frühere Installation wurde unterbrochen und muss zuerst abgeschlossen werden.';

  @override
  String get mntFailLocked =>
      'Ein anderes Programm hat die Paketverwaltung benutzt. Versuche es erneut, wenn es fertig ist.';

  @override
  String get mntFailNetwork =>
      'Pakete konnten nicht heruntergeladen werden. Prüfe Netzwerk und Paketquellen des Systems.';

  @override
  String get mntFailNoSpace => 'Der Datenträger ist voll. Schaffe Platz und prüfe dann erneut.';

  @override
  String get mntFailPackage => 'Ein Paket konnte nicht installiert werden. Die Ausgabe zeigt, welches.';

  @override
  String get mntFilterAll => 'Alle';

  @override
  String get mntFilterEmpty => 'Keine passenden Systeme.';

  @override
  String get mntFilterKind => 'Nach Typ filtern';

  @override
  String get mntFilterOutdated => 'Alte Version';

  @override
  String get mntFilterProblems => 'Probleme';

  @override
  String get mntFilterRestart => 'Neustart';

  @override
  String get mntFilterUpdates => 'Updates';

  @override
  String mntFreeSpaceOn(String mount) {
    return 'Frei auf $mount';
  }

  @override
  String get mntGiveUp => 'Nicht weiter nachfragen';

  @override
  String get mntGiveUpHint =>
      'Am System ändert sich dadurch nichts: Eine noch laufende Installation läuft weiter. Sinnvoll, wenn das System wiederhergestellt, ersetzt oder entfernt wurde.';

  @override
  String get mntGiveUpTitle => 'Nicht weiter nach dem Ausgang fragen?';

  @override
  String get mntGuided => 'Mehrere nacheinander aktualisieren';

  @override
  String get mntGuidedContinue => 'Trotzdem weiter';

  @override
  String get mntGuidedDone => 'Alle Systeme erledigt';

  @override
  String get mntGuidedDoneHint =>
      'Neustarts passieren nie automatisch. Die Übersicht zeigt, welche Systeme einen brauchen.';

  @override
  String get mntGuidedFinish => 'Abschließen';

  @override
  String get mntGuidedHint =>
      'Die App geht die Systeme nacheinander durch. Du bestätigst jede Installation einzeln. Schlägt eine fehl, hält die App dort an.';

  @override
  String mntGuidedInstall(String name) {
    return '$name prüfen und aktualisieren';
  }

  @override
  String mntGuidedNext(String name) {
    return 'Weiter mit $name';
  }

  @override
  String get mntGuidedSkip => 'Überspringen';

  @override
  String get mntGuidedSkipped => 'Übersprungen';

  @override
  String mntGuidedStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mit $count Systemen beginnen',
      one: 'Mit 1 System beginnen',
    );
    return '$_temp0';
  }

  @override
  String get mntGuidedStopped =>
      'Dieses Update war nicht erfolgreich. Sieh es dir an, bevor du mit dem nächsten System weitermachst.';

  @override
  String get mntGuidedTitle => 'Geführte Wartung';

  @override
  String get mntGuidedWaiting => 'Warte auf das Ergebnis …';

  @override
  String get mntHeld => 'Von dir zurückgehalten';

  @override
  String get mntHistory => 'Update-Verlauf';

  @override
  String get mntHistoryEmpty => 'Noch keine Updates mit der App installiert.';

  @override
  String get mntHistoryNote => 'Zeigt Updates, die mit dieser App auf diesem Gerät gestartet wurden.';

  @override
  String get mntImpact => 'Was dich erwartet';

  @override
  String get mntImpactDuration => 'Meist 15 bis 60 Minuten, auf langsamen Datenträgern länger.';

  @override
  String get mntImpactLxc => 'Der Container nutzt den Kernel des Knotens; es wird kein Kernel ausgetauscht.';

  @override
  String get mntImpactNoWayBack => 'Zurück geht es nur über das Wiederherstellen des Backups.';

  @override
  String get mntImpactQuestions =>
      'Die Paketverwaltung stellt Rückfragen, zum Beispiel zu geänderten Konfigurationsdateien. Du entscheidest in der Konsole.';

  @override
  String get mntImpactServices => 'Dienste halten während des Upgrades an und starten neu.';

  @override
  String get mntImpactVm => 'Ein neuer Kernel wird installiert und braucht am Ende einen Neustart.';

  @override
  String get mntIncomplete => 'Unvollständige Antwort';

  @override
  String get mntIncompleteHint =>
      'Die Antwort des Systems war abgeschnitten. Deshalb wird nichts als aktuell angezeigt. Versuche es erneut.';

  @override
  String get mntIndexAge => 'Paketlisten vom';

  @override
  String get mntInstall => 'Updates installieren …';

  @override
  String get mntInstallConfigNote => 'Von dir geänderte Konfigurationsdateien bleiben erhalten.';

  @override
  String get mntInstallNodeNote => 'Deine Instanzen laufen weiter. Der Knoten wird nicht automatisch neu gestartet.';

  @override
  String get mntInstallNow => 'Jetzt installieren';

  @override
  String get mntInstallServicesNote => 'Dienste können kurz neu starten. Das System selbst wird nicht neu gestartet.';

  @override
  String mntInstallTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Updates installieren?',
      one: '1 Update installieren?',
    );
    return '$_temp0';
  }

  @override
  String get mntInstalledVersion => 'Installierte Version';

  @override
  String get mntJobFailed => 'Installation fehlgeschlagen';

  @override
  String get mntJobInterrupted => 'Installation unterbrochen';

  @override
  String get mntJobInterruptedHint =>
      'Das System wurde neu gestartet oder die Installation beendet, bevor sie fertig war. Prüfe das System.';

  @override
  String get mntJobLost => 'Ausgang nicht feststellbar';

  @override
  String get mntJobLostHint =>
      'Die Installation kann ganz, teilweise oder gar nicht gelaufen sein. Prüfe das System, bevor du erneut installierst.';

  @override
  String get mntJobNotStarted => 'Installation nicht gestartet';

  @override
  String get mntJobNotStartedHint => 'Der Auftrag kam nie beim System an. Es wurde nichts installiert.';

  @override
  String get mntJobOtherServer => 'Das gehört zu einem anderen als dem aktiven Server.';

  @override
  String get mntJobPlanChanged => 'Die Updates haben sich geändert';

  @override
  String get mntJobPlanChangedHint =>
      'Nach deiner Bestätigung gab es neue Paketversionen. Es wurde nichts installiert. Prüfe erneut.';

  @override
  String get mntJobRunning => 'Updates werden installiert';

  @override
  String get mntJobRunningHint =>
      'Die Installation läuft auf dem System selbst. Sie geht weiter, wenn du die App schließt oder die Verbindung abbricht.';

  @override
  String get mntJobSucceeded => 'Updates installiert';

  @override
  String get mntJobSucceededHint => 'Die Paketverwaltung hat ohne Fehler abgeschlossen.';

  @override
  String get mntJobUnknown => 'Ausgang noch unbekannt';

  @override
  String get mntJobUnknownHint =>
      'Es ist unklar, ob die Installation begonnen hat. Die App fragt nach, sobald das System antwortet, und startet sie nicht erneut.';

  @override
  String get mntJobWrongSystem => 'Falsches System';

  @override
  String get mntJobWrongSystemHint => 'Das System ist nicht das geprüfte. Es wurde nichts installiert.';

  @override
  String get mntKeptBack => 'Vorerst nicht installiert';

  @override
  String mntKeptConfigs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Konfigurationsdateien behalten',
      one: '1 Konfigurationsdatei behalten',
    );
    return '$_temp0';
  }

  @override
  String get mntKeptConfigsHint =>
      'Die Pakete brachten neue Versionen mit. Deine waren geändert und bleiben aktiv, die neuen liegen daneben:';

  @override
  String get mntKindNode => 'Proxmox-Node';

  @override
  String get mntKindSsh => 'SSH-Host';

  @override
  String mntLastContact(String time) {
    return 'letzter Kontakt $time';
  }

  @override
  String get mntLinkFailed => 'Nicht zugewiesen';

  @override
  String get mntLinkVerifying => 'Prüfe, ob es der richtige Rechner ist …';

  @override
  String mntLinked(String host, String name) {
    return '$host ist jetzt $name zugewiesen';
  }

  @override
  String mntMinutes(int count) {
    return '$count min';
  }

  @override
  String get mntMore => 'Weitere Wartung';

  @override
  String get mntNewVersion => 'Neue Version';

  @override
  String get mntNoConsole =>
      'Für dieses System hat die App keine Konsole. Führe die Schritte in einem anderen Terminal aus.';

  @override
  String get mntNoContact => 'Keine Verbindung zum System';

  @override
  String get mntNoContactHint =>
      'Das sagt nichts über das Update aus: Es läuft auf dem System weiter. Die Anzeige geht weiter, sobald die Verbindung wieder da ist.';

  @override
  String get mntNoSpaceBlock => 'Für diese Updates ist nicht genug Speicherplatz frei.';

  @override
  String get mntNotStarted => 'Es wurde nichts installiert';

  @override
  String get mntNotStartedCheckAgain => 'Die Updateliste ist veraltet. Prüfe zuerst erneut.';

  @override
  String get mntNotStartedInProgress => 'Auf diesem System läuft noch ein anderes Update oder eine Prüfung.';

  @override
  String get mntNotStartedRefused =>
      'Das System konnte die Installation nicht starten, zum Beispiel weil der Datenträger voll oder schreibgeschützt ist.';

  @override
  String get mntNotStartedWrongSystem =>
      'Das System, das geantwortet hat, ist nicht das geprüfte. Prüfe erneut, bevor du installierst.';

  @override
  String get mntNothingToInstall => 'Alles ist aktuell.';

  @override
  String get mntOpenConsole => 'Konsole öffnen';

  @override
  String get mntOrigin => 'Quelle';

  @override
  String get mntOutput => 'Ausgabe';

  @override
  String get mntPackageManager => 'Paketverwaltung';

  @override
  String mntPackageNew(String version) {
    return 'Neu: $version';
  }

  @override
  String get mntPackageRemoved => 'Wird entfernt';

  @override
  String mntPackages(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Pakete', one: '1 Paket');
    return '$_temp0';
  }

  @override
  String get mntPhaseChecking => 'Ergebnis wird geprüft';

  @override
  String get mntPhaseDownloading => 'Wird heruntergeladen';

  @override
  String get mntPhaseInstalling => 'Wird installiert';

  @override
  String get mntPhaseStarting => 'Wird gestartet';

  @override
  String get mntPhaseVerifying => 'System und Updates werden geprüft';

  @override
  String get mntPlanFailed =>
      'Die Paketverwaltung konnte die Updates nicht berechnen. Deshalb kann hier nichts installiert werden.';

  @override
  String get mntProblemAgentDisabled => 'Gast-Agent ausgeschaltet';

  @override
  String get mntProblemAgentDisabledHint =>
      'Eine VM erreicht die App über den QEMU-Gast-Agenten. Installiere ihn in der VM, aktiviere ihn in den VM-Optionen und starte die VM neu – oder weise einen SSH-Host zu.';

  @override
  String get mntProblemAgentExec => 'Gast-Agent erlaubt keine Befehle';

  @override
  String get mntProblemAgentExecHint =>
      'Der Gast-Agent in der VM ist so eingestellt, dass er Befehle ablehnt. Ändere das in der VM oder weise einen SSH-Host zu.';

  @override
  String get mntProblemAgentForbidden => 'Berechtigung für den Gast-Agenten fehlt';

  @override
  String get mntProblemAgentForbiddenHint =>
      'Deine Anmeldung darf keine Befehle über den Gast-Agenten ausführen. Proxmox VE 9 braucht dafür VM.GuestAgent.Unrestricted, Version 8 VM.Monitor. Alternativ kannst du einen SSH-Host zuweisen.';

  @override
  String get mntProblemAgentNotRunning => 'Gast-Agent antwortet nicht';

  @override
  String get mntProblemAgentNotRunningHint =>
      'Der Gast-Agent ist aktiviert, läuft in der VM aber nicht. Installiere oder starte ihn dort (Paket qemu-guest-agent) – oder weise einen SSH-Host zu.';

  @override
  String get mntProblemMissing => 'Instanz nicht gefunden';

  @override
  String get mntProblemMissingHint =>
      'Der Knoten kennt diese Instanz nicht. Vielleicht wurde sie verschoben oder gelöscht.';

  @override
  String get mntProblemNoShell => 'Keine nutzbare Shell';

  @override
  String get mntProblemNoShellHint =>
      'Das System hat keine Linux-Shell, die die App nutzen könnte. Bei Windows und geschlossenen Appliances ist das normal.';

  @override
  String get mntProblemNotLinked => 'Zugang zum Knoten fehlt';

  @override
  String get mntProblemNotLinkedHint =>
      'Container werden über ihren Knoten aktualisiert. Richte den Zugang einmal ein, dann gilt er für alle.';

  @override
  String get mntProblemNotRoot => 'Root-Rechte fehlen';

  @override
  String get mntProblemNotRootHint =>
      'Updates brauchen Root-Rechte. Melde dich als root an oder erlaube dem Benutzer auf dem System sudo ohne Passwort.';

  @override
  String get mntProblemSignIn => 'Anmeldung nötig';

  @override
  String get mntProblemSignInHint =>
      'Passwort oder Passphrase für den SSH-Host ist nicht gespeichert. Melde dich an, um fortzufahren.';

  @override
  String get mntProblemStopped => 'Läuft nicht';

  @override
  String get mntProblemStoppedHint =>
      'Updates lassen sich nur prüfen, während die Instanz läuft. Die App startet sie nicht von selbst.';

  @override
  String get mntProblemWindows => 'Windows wird nicht unterstützt';

  @override
  String get mntProblemWindowsHint =>
      'Für Windows gibt es keinen verlässlichen offiziellen Weg, Updates über den Gast-Agenten zu installieren. Nutze Windows Update in der VM.';

  @override
  String get mntProblemWrongMachine => 'Das ist ein anderer Rechner';

  @override
  String get mntProblemWrongMachineHint =>
      'Der SSH-Host weist sich nicht als dieses System aus. Deshalb passiert dort nichts. Wähle den richtigen Host.';

  @override
  String get mntPveAllBackedUp => 'Jede Instanz hat ein Backup';

  @override
  String get mntPveChecking => 'Der Knoten führt die offizielle Checkliste aus …';

  @override
  String get mntPveGuide => 'Offizielle Anleitung';

  @override
  String get mntPveIncomplete =>
      'Die Checkliste lief nicht bis zum Ende durch. Dass Probleme fehlen, beweist deshalb nichts.';

  @override
  String mntPveNoBackup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Instanzen ohne Backup',
      one: '1 Instanz ohne Backup',
    );
    return '$_temp0';
  }

  @override
  String get mntPveNoTool =>
      'Deine Proxmox-Version enthält keine Checkliste für eine nächste Hauptversion. Es gibt gerade also nichts vorzubereiten.';

  @override
  String get mntPveNotAutomated =>
      'Dieses Upgrade führt die App bewusst nicht aus: Geht es schief, sind alle Instanzen offline. Folge der offiziellen Anleitung, am besten mit direktem Zugriff auf den Rechner.';

  @override
  String get mntPveReadiness => 'Nächste Proxmox-Version';

  @override
  String get mntPveReadinessHint => 'Führt die offizielle Checkliste aus, ändert nichts';

  @override
  String mntPveResult(String tool) {
    return 'Ergebnis von $tool';
  }

  @override
  String get mntRecovery => 'Falls etwas schiefgeht';

  @override
  String get mntRecoveryGuest =>
      'Bricht das Upgrade ab, melde dich wieder in der Konsole an und wiederhole den letzten Schritt. Funktioniert das System nicht mehr, stelle das Backup über die Backup-Seite der Instanz wieder her.';

  @override
  String get mntRecoverySsh =>
      'Bricht das Upgrade ab, verbinde dich erneut und wiederhole den letzten Schritt. Dieses System sichert Proxmox nicht: Nutze dein eigenes Backup, falls es nicht mehr funktioniert.';

  @override
  String get mntRefreshFailed =>
      'Die Paketlisten konnten nicht vollständig aktualisiert werden. Die angezeigten Updates sind eventuell veraltet.';

  @override
  String mntRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Updates stehen noch aus',
      one: '1 Update steht noch aus',
    );
    return '$_temp0';
  }

  @override
  String mntRemovals(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Pakete werden entfernt: $names',
      one: '1 Paket wird entfernt: $names',
    );
    return '$_temp0';
  }

  @override
  String get mntRepairConfigure => 'Ausstehende Pakete einrichten';

  @override
  String get mntRepairFix => 'Fehlende Abhängigkeiten installieren';

  @override
  String get mntRepairOpen => 'In der Konsole beheben';

  @override
  String get mntRepairTitle => 'Installation abschließen';

  @override
  String get mntRestartBecause => 'Neustart wegen';

  @override
  String get mntRestartFlagged => 'Einige Updates wirken erst nach einem Neustart.';

  @override
  String get mntRestartKernel => 'Ein neuer Kernel wird erst nach einem Neustart aktiv.';

  @override
  String get mntRestartKernelListed =>
      'Ein neuerer Kernel ist installiert. Normalerweise wird er nach dem nächsten Neustart benutzt.';

  @override
  String get mntRestartNeeded => 'Neustart nötig';

  @override
  String get mntRestartNotNeeded => 'Kein Neustart nötig';

  @override
  String get mntRestartRecommended => 'Neustart empfohlen';

  @override
  String get mntRestartServices =>
      'Einige Programme nutzen noch ersetzte Dateien. Ein Neustart erneuert alle auf einmal.';

  @override
  String get mntRestartUnknown => 'Unbekannt, ob ein Neustart nötig ist';

  @override
  String get mntSafety => 'Absicherung';

  @override
  String mntSeconds(int count) {
    return '$count s';
  }

  @override
  String get mntSecurity => 'Sicherheit';

  @override
  String mntSecurityCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sicherheitsupdates',
      one: '1 Sicherheitsupdate',
    );
    return '$_temp0';
  }

  @override
  String get mntSecurityNone => 'Keine Sicherheitsupdates dabei';

  @override
  String get mntSecurityUnknown => 'Sicherheitsupdates: nicht ermittelbar';

  @override
  String mntShowAllPackages(int count) {
    return 'Alle $count anzeigen';
  }

  @override
  String get mntSignIn => 'Anmelden';

  @override
  String get mntSnapshotNote =>
      'Ein Snapshot ist ein schneller zusätzlicher Rückweg, aber kein Ersatz für ein Backup: Er liegt auf demselben Speicher und geht mit ihm verloren.';

  @override
  String get mntSources => 'Paketquellen';

  @override
  String get mntSourcesEnterprise =>
      'Die Enterprise-Quelle ist ohne Subscription aktiv. Ihre Updates können nicht geladen werden.';

  @override
  String get mntSourcesNoProxmox => 'Keine Proxmox-Quelle ist aktiv: Dieser Knoten bekommt keine Proxmox-Updates.';

  @override
  String mntSourcesOk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aktive Quellen',
      one: '1 aktive Quelle',
    );
    return '$_temp0';
  }

  @override
  String mntSpaceFreed(String size) {
    return '$size werden frei';
  }

  @override
  String mntSpaceUsed(String size) {
    return '$size mehr Speicherbedarf';
  }

  @override
  String get mntStale => 'Prüfung älter als eine Woche';

  @override
  String get mntStaleServices => 'Dienste mit alten Dateien';

  @override
  String mntStaleServicesHint(String names) {
    return 'Diese Programme nutzen noch ersetzte Dateien, bis sie neu gestartet werden: $names';
  }

  @override
  String mntStartedAt(String when) {
    return 'Gestartet: $when';
  }

  @override
  String get mntStarting => 'Wird gestartet …';

  @override
  String get mntStatusFailed => 'Update fehlgeschlagen';

  @override
  String get mntStatusNotChecked => 'Nicht geprüft';

  @override
  String get mntStatusProblem => 'Prüfung nicht möglich';

  @override
  String get mntStatusRestart => 'Neustart nötig';

  @override
  String get mntStatusRunning => 'Wird installiert';

  @override
  String get mntStatusUnknownJob => 'Ausgang offen';

  @override
  String get mntStatusUnsupported => 'Nicht unterstützt';

  @override
  String get mntStatusUpToDate => 'Aktuell';

  @override
  String get mntStepFull => 'Vollständiges Upgrade';

  @override
  String get mntStepHold => 'Sitzung absichern';

  @override
  String get mntStepHoldHint =>
      'Führe diesen Befehl nach einem Verbindungsabbruch erneut aus, um in dieselbe Sitzung zurückzukehren.';

  @override
  String get mntStepInstallUpgrader => 'Upgrade-Werkzeug von Ubuntu installieren';

  @override
  String get mntStepMinimal => 'Zuerst minimales Upgrade';

  @override
  String get mntStepRefresh => 'Paketlisten aktualisieren';

  @override
  String get mntStepRelease => 'Release-Upgrade starten';

  @override
  String get mntStepSaveSources => 'Paketquellen sichern';

  @override
  String get mntStepSwitchSources => 'Quellen auf die neue Version umstellen';

  @override
  String get mntSteps => 'Upgrade-Schritte';

  @override
  String get mntStepsConsoleHint =>
      'Melde dich in der Container-Konsole als root an. Die Konsole läuft auf dem Knoten weiter, wenn dein Handy die Verbindung verliert.';

  @override
  String get mntStepsSshHint =>
      'Ohne den ersten Schritt endet eine SSH-Sitzung zusammen mit deiner Verbindung – mitten im Upgrade.';

  @override
  String mntSumChecked(int checked, int total) {
    return '$checked von $total Systemen geprüft';
  }

  @override
  String mntSumFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fehlgeschlagene Updates',
      one: '1 fehlgeschlagenes Update',
    );
    return '$_temp0';
  }

  @override
  String get mntSumNone => 'Noch kein System geprüft';

  @override
  String get mntSumOk => 'Alle geprüften Systeme sind aktuell';

  @override
  String mntSumRestart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Neustarts nötig',
      one: '1 Neustart nötig',
    );
    return '$_temp0';
  }

  @override
  String mntSumRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Updates laufen',
      one: '1 Update läuft',
    );
    return '$_temp0';
  }

  @override
  String mntSumSecurity(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mit Sicherheitsupdates',
      one: '1 mit Sicherheitsupdates',
    );
    return '$_temp0';
  }

  @override
  String mntSumUpdates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Systeme mit Updates',
      one: '1 System mit Updates',
    );
    return '$_temp0';
  }

  @override
  String mntSupportEnded(String date) {
    return 'Keine Sicherheitsupdates mehr seit $date';
  }

  @override
  String get mntSupportEndedShort => 'Version nicht mehr unterstützt';

  @override
  String mntSupportEnding(String date) {
    return 'Unterstützung endet $date';
  }

  @override
  String get mntSupportEndingShort => 'Unterstützung endet bald';

  @override
  String mntSupportLts(String date) {
    return 'Langzeitunterstützung bis $date';
  }

  @override
  String get mntSupportUnknown => 'Keine Angaben zum Supportzeitraum';

  @override
  String mntSupportedUntil(String date) {
    return 'Unterstützt bis $date';
  }

  @override
  String get mntSystemGone => 'Dieses System gibt es auf dem aktiven Server nicht mehr.';

  @override
  String get mntSystems => 'Systeme';

  @override
  String get mntTechnicalDetails => 'Technische Details';

  @override
  String get mntTemplateDownload => 'Neue Version herunterladen';

  @override
  String mntTemplateNewer(String version) {
    return 'Version $version verfügbar';
  }

  @override
  String get mntTemplates => 'Container-Vorlagen';

  @override
  String get mntTemplatesCurrent => 'Deine Vorlagen sind aktuell';

  @override
  String get mntTemplatesHint => 'Nach neueren Versionen suchen';

  @override
  String get mntTemplatesIntro =>
      'Vergleicht deine heruntergeladenen Vorlagen mit dem Proxmox-Katalog. Bestehende Container ändern sich dadurch nicht.';

  @override
  String get mntUnlink => 'Zuweisung aufheben';

  @override
  String get mntUnmanagedConsoleHint =>
      'Die App kann diese Pakete nicht selbst anzeigen oder installieren. Mit dem üblichen Befehl kannst du in der Konsole aktualisieren:';

  @override
  String get mntUnmanagedHint =>
      'Dieses System aktualisiert sich selbst oder hat keine Paketverwaltung, die die App kennt.';

  @override
  String mntUnmanagedTitle(String os) {
    return '$os: keine direkten Updates';
  }

  @override
  String get mntUpdates => 'Updates';

  @override
  String mntUpdatesOf(String name) {
    return 'Updates · $name';
  }

  @override
  String get mntUpgradeBlocked => 'Behebe zuerst die rot markierten Punkte.';

  @override
  String get mntUpgradeChecking => 'System wird geprüft …';

  @override
  String get mntUpgradeConfirmBody =>
      'Zurück geht es nur über das Wiederherstellen des Backups. Dienste auf diesem System werden unterbrochen.';

  @override
  String mntUpgradeConfirmTitle(String name, String os, String version) {
    return '$name auf $os $version hochstufen?';
  }

  @override
  String mntUpgradeDone(String os) {
    return 'Jetzt läuft $os';
  }

  @override
  String get mntUpgradeDoneHint =>
      'Alle Pakete sind installiert. Starte das System neu und prüfe deine Dienste. Behalte das Backup, bis alles funktioniert.';

  @override
  String get mntUpgradeIntro =>
      'Das ist kein normales Update: Das ganze System wechselt auf eine neue Hauptversion. Die App prüft und bereitet vor, das Upgrade selbst führst du in der Konsole aus.';

  @override
  String get mntUpgradeNone => 'Keine neuere Version, zu der die App einen sicheren Weg kennt.';

  @override
  String get mntUpgradeStart => 'Geführtes Upgrade beginnen';

  @override
  String get mntUpgradeSubtitle => 'Neue Hauptversion mit Prüfung und Anleitung';

  @override
  String mntUpgradeTo(String os, String version) {
    return 'Upgrade auf $os $version';
  }

  @override
  String get mntUpgradeUnfinished =>
      'Das Upgrade hat begonnen, ist aber nicht abgeschlossen. Mach mit den Schritten in der Konsole weiter; einen Schritt zu wiederholen schadet nicht.';

  @override
  String get mntUpgradeVerify => 'Ergebnis prüfen';

  @override
  String get mntUpgrades => 'System-Upgrades';

  @override
  String mntUpgradesEnded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Systeme ohne Unterstützung',
      one: '1 System ohne Unterstützung',
    );
    return '$_temp0';
  }

  @override
  String get mntUpgradesHint => 'Neue Hauptversionen von Proxmox und deinen Systemen';

  @override
  String get mntUpgradesNone =>
      'Nichts fällig. Die geprüften Systeme laufen mit einer unterstützten Version, und die App kennt kein Upgrade für sie.';

  @override
  String mntUpgradesReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Neuere Version für $count Systeme',
      one: 'Neuere Version für 1 System',
    );
    return '$_temp0';
  }

  @override
  String get mntUpgradesSystems => 'Betriebssysteme';

  @override
  String mntUpgradesUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Systeme wurden noch nicht geprüft und fehlen hier.',
      one: '1 System wurde noch nicht geprüft und fehlt hier.',
    );
    return '$_temp0';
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
  String get navData => 'Daten';

  @override
  String get navMaintenance => 'Wartung';

  @override
  String get navOverview => 'Übersicht';

  @override
  String get navSettings => 'Einstellungen';

  @override
  String get navSystems => 'Systeme';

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
  String get noServerHint => 'Dieser Bereich gehört zu Proxmox VE. Verbinde deinen Server, um ihn zu nutzen.';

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
  String get nodeOffline => 'Offline';

  @override
  String get nodePveVersion => 'Proxmox VE';

  @override
  String get nodeReboot => 'Knoten neu starten';

  @override
  String get nodeRebootHint => 'Startet den Host und alle laufenden Instanzen darauf neu.';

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
      'Proxmox fährt die laufenden Instanzen herunter und schaltet den Host aus. Instanzen, die nicht rechtzeitig herunterfahren (meist 3 Minuten), schaltet Proxmox dabei hart aus. Gib zur Bestätigung den Knotennamen ein.';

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
      'Die App kommuniziert ausschließlich mit den Proxmox-Servern, die du hinzufügst, und mit deinem eigenen VPN-Server, falls du einen einrichtest. Es gibt keine GATGET-Cloud und kein Konto.';

  @override
  String get privacyPoint3 =>
      'Token-Secrets, Passwörter und VPN-Schlüssel werden verschlüsselt im Android Keystore bzw. iOS-Schlüsselbund gespeichert und nicht in Backups übernommen.';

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
  String get rstActive => 'Startet neu …';

  @override
  String rstBlockAccess(String privilege, String path) {
    return 'Diese Anmeldung darf hier nicht neu starten. Ein Administrator kann in Proxmox unter Rechenzentrum → Berechtigungen das Recht $privilege für $path vergeben.';
  }

  @override
  String get rstBlockBusy =>
      'Dort werden gerade Pakete installiert, oder ein Programm bittet, nicht herunterzufahren. Ein Neustart könnte das System jetzt beschädigen.';

  @override
  String rstBlockLock(String lock) {
    return 'Von Proxmox gesperrt ($lock). Warte, bis der Vorgang fertig ist.';
  }

  @override
  String get rstBlockOther => 'Hier läuft schon ein Neustart.';

  @override
  String get rstBlockStopped => 'Läuft gerade nicht, es gibt also nichts neu zu starten.';

  @override
  String rstBlockUpdate(String names) {
    return 'Es werden gerade Updates installiert: $names. Warte, bis das fertig ist.';
  }

  @override
  String get rstBody =>
      'Das System fährt geordnet herunter und startet wieder. Dienste darauf sind kurz nicht erreichbar. Es wird nichts erzwungen.';

  @override
  String get rstBodyCt =>
      'Der Container fährt geordnet herunter und startet wieder. Seine Dienste sind kurz nicht erreichbar. Es wird nichts erzwungen: Fährt er nicht herunter, entscheidest du, wie es weitergeht.';

  @override
  String get rstCanClose => 'Du kannst das schließen. Der Stand bleibt auf der Seite des Systems sichtbar.';

  @override
  String get rstCheckAgain => 'Erneut prüfen';

  @override
  String get rstChecking => 'Prüfe, was gerade läuft …';

  @override
  String get rstConsent => 'Trotzdem neu starten und Laufendes abbrechen';

  @override
  String get rstDone => 'Neu gestartet';

  @override
  String rstDoneHint(String name) {
    return '$name ist wieder da. Der Neustart ist bestätigt.';
  }

  @override
  String get rstFailed => 'Nicht neu gestartet';

  @override
  String get rstFailedHint => 'Der Neustart hat nicht geklappt.';

  @override
  String get rstForce => 'Hart ausschalten und neu starten …';

  @override
  String rstForceBody(String name) {
    return 'Das wirkt wie ein gezogener Stecker: Was $name noch nicht gespeichert hat, geht verloren, und Datenbanken können beschädigt werden. Danach startet Proxmox den Container wieder.';
  }

  @override
  String get rstForceNow => 'Jetzt hart ausschalten und neu starten';

  @override
  String get rstGuestsBusy =>
      'In einem Container darauf wird gerade Software installiert. Ein Neustart würde das unterbrechen.';

  @override
  String get rstHangs => 'Container fährt nicht herunter';

  @override
  String rstHangsHint(String name) {
    return '$name lief beim letzten Nachsehen noch, erzwungen wurde nichts. Solange der Neustart wartet, sperrt Proxmox den Container für andere Vorgänge, zum Beispiel Backups.';
  }

  @override
  String rstInhibited(String name) {
    return '„$name“ bittet darum, jetzt nicht herunterzufahren.';
  }

  @override
  String get rstKeepWaiting => 'Weiter warten';

  @override
  String rstManaged(String names) {
    return 'Hochverfügbar. Der Cluster entscheidet, ob sie umziehen oder neu starten: $names';
  }

  @override
  String get rstNodeBody =>
      'Proxmox fährt die laufenden Instanzen herunter und startet den Host neu. Instanzen, die nicht rechtzeitig herunterfahren (meist 3 Minuten), schaltet Proxmox dabei hart aus. Danach starten die Instanzen mit „Beim Booten starten“. Bis dahin ist alles darauf nicht erreichbar.';

  @override
  String get rstNotRestarted => 'Wohl nicht neu gestartet';

  @override
  String get rstNotRestartedHint =>
      'Es kam keine eindeutige Antwort, und das System lief einfach weiter. Die Anfrage wurde nicht noch einmal gesendet.';

  @override
  String get rstNow => 'Jetzt neu starten';

  @override
  String get rstOffline => 'Startet neu …';

  @override
  String get rstOfflineHint =>
      'Die Verbindung ist weg. Das ist bei einem Neustart normal. Die App sieht weiter nach und meldet, wenn das System zurück ist.';

  @override
  String get rstOverdue =>
      'Das dauert länger als üblich. Die App sieht weiter nach. Wenn nichts passiert, sieh am Gerät selbst nach: Bildschirm, Strom, Netzwerk.';

  @override
  String get rstQuorum =>
      'Ohne diesen Knoten verliert der Cluster wahrscheinlich seine Mehrheit. Bis er zurück ist, können die anderen Knoten nichts starten oder ändern.';

  @override
  String get rstRecheck => 'Seit der Prüfung hat sich etwas geändert. Bitte sieh es dir noch einmal an.';

  @override
  String get rstRequesting => 'Neustart wird angefordert …';

  @override
  String get rstSignIn => 'Zum Nachsehen anmelden';

  @override
  String get rstSignInHint =>
      'Das Passwort dieses SSH-Hosts ist nicht gespeichert, deshalb kann die App nicht selbst nachsehen.';

  @override
  String get rstStayedOff => 'Heruntergefahren, aber nicht wieder gestartet';

  @override
  String rstStayedOffHint(String name) {
    return '$name ist aus. Die letzten Aufgaben in Proxmox zeigen, warum. Du kannst es auf seiner Seite starten.';
  }

  @override
  String rstStaysOff(String names) {
    return 'Diese starten danach nicht von selbst: $names';
  }

  @override
  String rstStaysOffUnknown(String names) {
    return 'Ob diese danach wieder starten, war nicht zu ermitteln: $names';
  }

  @override
  String get rstStopping => 'Fährt herunter …';

  @override
  String get rstStoppingHint => 'Dienste werden geordnet beendet, danach startet das System wieder.';

  @override
  String get rstStoppingNodeHint => 'Zuerst werden die Instanzen heruntergefahren. Das kann einige Minuten dauern.';

  @override
  String rstTarget(String name) {
    return '$name wird um einen Neustart gebeten.';
  }

  @override
  String rstTasks(String tasks) {
    return 'Läuft gerade: $tasks';
  }

  @override
  String get rstTasksPartly =>
      'Diese Anmeldung sieht vielleicht nicht alle laufenden Aufgaben. Vergewissere dich, dass kein Backup und keine Migration läuft.';

  @override
  String rstTitle(String name) {
    return '$name neu starten?';
  }

  @override
  String get rstUnreachable => 'Noch nicht wieder erreichbar';

  @override
  String get rstUnreachableHint =>
      'Das System ging offline und kam nicht zurück, solange die App nachgesehen hat. Sieh am Gerät selbst nach: Bildschirm, Strom, Netzwerk.';

  @override
  String get rstWithdraw => 'Neustart abbrechen';

  @override
  String get rstWithdrawn => 'Neustart abgebrochen';

  @override
  String rstWithdrawnHint(String name) {
    return '$name wurde vorher schon gebeten herunterzufahren und kann deshalb später noch ausgehen. Die App startet den Container dann nicht von selbst.';
  }

  @override
  String runningCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count laufen', one: '1 läuft');
    return '$_temp0';
  }

  @override
  String get saConnections => 'Verbindungen';

  @override
  String get saEmpty =>
      'Richte deine erste Verbindung ein: zu einem Server, einem NAS, einer Cloud oder einem Ordner dieses Handys.';

  @override
  String get saProxmoxHint => 'Ergänzt Nodes, Container, VMs, Auslastung und Backups';

  @override
  String get saSystemsEmpty => 'Hier stehen die Systeme, die du über SSH erreichst.';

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
  String get settingsAppUpdates => 'App-Updates';

  @override
  String get settingsAppearance => 'Darstellung';

  @override
  String get settingsData => 'Daten';

  @override
  String get settingsGeneral => 'Allgemein';

  @override
  String get settingsSecurity => 'Sicherheit';

  @override
  String get shAdd => 'Verbindung hinzufügen';

  @override
  String get shAddressInvalid => 'Das ist keine gültige Adresse';

  @override
  String get shAllGood => 'Alles funktioniert: Verbindung, Anmeldung und Dateien.';

  @override
  String get shAppPassword => 'App-Passwort';

  @override
  String get shAppPasswordHelp =>
      'In Nextcloud unter Einstellungen › Sicherheit. Dort kannst du es jederzeit widerrufen.';

  @override
  String get shBrowser => 'Im Browser anmelden';

  @override
  String get shBrowserHint =>
      'Nextcloud erstellt dann ein App-Passwort nur für diese App, auch bei Zwei-Faktor-Anmeldung. Dein eigentliches Passwort sieht die App nie.';

  @override
  String get shBrowserPinned =>
      'Dein Browser kennt dieses Zertifikat nicht und wird warnen. Vergleiche es dort mit dem bestätigten Fingerabdruck, bevor du dein Passwort eingibst. Oder erstelle in Nextcloud selbst ein App-Passwort und gib es hier ein.';

  @override
  String get shBrowserWaiting => 'Warte, bis du im Browser den Zugriff erlaubst …';

  @override
  String get shByHand => 'App-Passwort selbst eingeben';

  @override
  String get shCertConfirmed => 'Von dir bestätigtes Zertifikat';

  @override
  String get shCertForget => 'Zertifikat vergessen';

  @override
  String get shConnectSave => 'Verbinden und speichern';

  @override
  String get shDavAddress => 'Adresse';

  @override
  String get shDavAddressHelp => 'Bei Nextcloud reicht die Adresse, die du im Browser öffnest.';

  @override
  String get shDelete => 'Verbindung löschen';

  @override
  String get shDeleteBody =>
      'Es verschwindet nur die in dieser App gespeicherte Verbindung mit ihrem Passwort. Keine einzige Datei wird gelöscht.';

  @override
  String get shDeleteDevice => 'Ordner entfernen';

  @override
  String get shDeleteDeviceBody =>
      'Die App gibt ihren Zugriff auf diesen Ordner zurück. Die Dateien bleiben, wo sie sind.';

  @override
  String get shDiagnose => 'Verbindung prüfen';

  @override
  String get shDomain => 'Domäne';

  @override
  String get shDomainHelp => 'Nur für Konten einer Windows-Domäne';

  @override
  String get shEdit => 'Verbindung bearbeiten';

  @override
  String get shEncrypted => 'Nur verschlüsselt';

  @override
  String get shEncryptedHint =>
      'Lehnt Server ohne SMB-3-Verschlüsselung ab. Ohne diese Option sind Inhalte immer gegen Veränderung geschützt und verschlüsselt, wenn der Server es kann.';

  @override
  String get shErrAccount => 'Das Konto darf sich nicht anmelden';

  @override
  String get shErrAccountHint =>
      'Es ist gesperrt, abgeschaltet oder braucht erst ein neues Passwort. Das lässt sich nur auf dem Server lösen.';

  @override
  String get shErrBusy => 'Zu viele Versuche';

  @override
  String get shErrBusyHint => 'Der Server bittet um eine Pause. Versuche es in ein paar Minuten wieder.';

  @override
  String get shErrCert => 'Zertifikat nicht vertrauenswürdig';

  @override
  String get shErrCertHint =>
      'Es ist nicht das bestätigte, oder niemand bürgt dafür. Wenn du es nicht selbst gewechselt hast, verbinde dich nicht. In den Einstellungen der Verbindung kannst du es ansehen.';

  @override
  String get shErrFolder => 'Der Ordner ist nicht erreichbar';

  @override
  String get shErrFolderHint =>
      'Er wurde verschoben oder gelöscht, die Speicherkarte fehlt, oder Android hat das Recht zurückgenommen. Wähle den Ordner neu aus.';

  @override
  String get shErrForbidden => 'Kein Zugriff';

  @override
  String get shErrForbiddenHint => 'Die Anmeldung klappte, aber dieser Benutzer darf das nicht öffnen.';

  @override
  String get shErrGuest => 'Nur als Gast angemeldet';

  @override
  String get shErrGuestHint =>
      'Der Server kennt diesen Benutzer nicht und würde dich als Gast ohne Schutz hereinlassen. Prüfe den Benutzernamen.';

  @override
  String get shErrLostHint => 'Die Verbindung ist abgebrochen. Versuche es noch einmal.';

  @override
  String get shErrMaintenance => 'Der Server ist im Wartungsmodus';

  @override
  String get shErrMaintenanceHint => 'Versuche es wieder, wenn er fertig ist.';

  @override
  String get shErrMissing => 'Auf dem Server nicht gefunden';

  @override
  String get shErrMissingHint => 'Die Freigabe oder die Adresse auf dem Server gibt es nicht. Prüfe die Schreibweise.';

  @override
  String get shErrMoved => 'Der Server schickt die App woanders hin';

  @override
  String get shErrMovedHint =>
      'Die App folgt nicht, damit dein Passwort nur an die eingegebene Adresse geht. Gib die endgültige Adresse ein.';

  @override
  String get shErrOld => 'Nur SMB 1';

  @override
  String get shErrOldHint =>
      'Dieser Server bietet nur das veraltete, unsichere SMB 1. Schalte auf dem Server SMB 2 oder 3 ein.';

  @override
  String get shErrPassword => 'Passwort nötig';

  @override
  String get shErrPasswordHint => 'Für diese Verbindung ist kein Passwort gespeichert.';

  @override
  String get shErrPlain => 'Der Server verschlüsselt nicht';

  @override
  String get shErrPlainHint =>
      'Du verlangst Verschlüsselung, aber dieser Server bietet keine. Schalte sie dort ein oder ändere es in dieser Verbindung.';

  @override
  String get shErrService => 'Dort antwortet etwas anderes';

  @override
  String get shErrServiceHint =>
      'Der Server ist erreichbar, spricht aber dieses Protokoll nicht. Prüfe Adresse und Port.';

  @override
  String get shErrSignInHint => 'Der Server lehnt diesen Benutzernamen mit diesem Passwort ab.';

  @override
  String get shErrTampered => 'Unterwegs wurde etwas verändert';

  @override
  String get shErrTamperedHint =>
      'Eine Antwort trug nicht die richtige Signatur. Die App hat die Verbindung beendet. Passiert das wieder, greift womöglich jemand ein.';

  @override
  String get shErrUnsafe => 'Keine sichere Verbindung möglich';

  @override
  String get shErrUnsafeHint =>
      'App und Server konnten sich auf kein sicheres Verfahren einigen. Darunter geht die App nicht.';

  @override
  String shExists(String name) {
    return '$name ist schon eingerichtet';
  }

  @override
  String shFactEncrypted(String dialect) {
    return '$dialect, verschlüsselt';
  }

  @override
  String shFactOpen(String dialect) {
    return '$dialect, ohne jeden Schutz (Gast)';
  }

  @override
  String shFactSigned(String dialect) {
    return '$dialect, gegen Veränderung geschützt, aber nicht verschlüsselt';
  }

  @override
  String get shFindAgain => 'Erneut suchen';

  @override
  String get shFindAway =>
      'Die App durchsucht deine Proxmox-Systeme nur, wenn sie Proxmox über eine private Adresse erreicht, also zu Hause oder per VPN.';

  @override
  String shFindCount(int count) {
    return '$count in Proxmox gefunden';
  }

  @override
  String get shFindKnown => 'bereits eingerichtet';

  @override
  String get shFindNone => 'In Proxmox nichts gefunden. Gib die Adresse selbst ein.';

  @override
  String get shFindNoneCloud => 'In Proxmox nichts gefunden. Gib die Adresse ein, die du im Browser öffnest.';

  @override
  String get shFindRunning => 'Deine laufenden Proxmox-Systeme werden geprüft …';

  @override
  String get shFindUnsure => 'Nicht bestätigt: erst Zertifikat prüfen';

  @override
  String get shFolderAgain => 'Ordner neu auswählen';

  @override
  String get shFolderOther =>
      'Dieser Ordner gehört einer anderen App. Wähle einen im internen Speicher, auf einer Speicherkarte oder einem USB-Laufwerk.';

  @override
  String get shGroup => 'Freigaben und Clouds';

  @override
  String get shGroupDevice => 'Dieses Handy';

  @override
  String get shGuest => 'Ohne Benutzer (Gast)';

  @override
  String get shGuestHint =>
      'Für Gäste gibt es keinen Schutz: Jeder im selben Netz könnte mitlesen oder verändern, was übertragen wird. Nur für Dateien, die ohnehin öffentlich sind.';

  @override
  String get shHomeEmpty =>
      'Verwalte hier die Dateien deiner Server, deines NAS und deiner Cloud sowie Ordner dieses Handys: über SSH, SMB, WebDAV oder über Proxmox.';

  @override
  String get shHttpsOnly => 'Nur https:// – sonst könnte unterwegs jeder dein Passwort mitlesen.';

  @override
  String get shKindDav => 'Nextcloud oder WebDAV';

  @override
  String get shKindDavHint => 'Cloudspeicher über HTTPS';

  @override
  String get shKindDevice => 'Ordner auf diesem Handy';

  @override
  String get shKindDeviceHint => 'Du wählst ihn in Android aus. Mehr sieht die App nicht.';

  @override
  String get shKindProxmox => 'Proxmox-System (SSH)';

  @override
  String get shKindProxmoxHint => 'Node, virtuelle Maschine oder Container';

  @override
  String get shKindSmb => 'Netzwerkfreigabe (SMB)';

  @override
  String get shKindSmbHint => 'NAS, Samba oder Windows';

  @override
  String get shKindSsh => 'SSH-Server (manuell)';

  @override
  String get shKindSshHint => 'Dateien und Terminal eines Linux-Servers, NAS oder VPS';

  @override
  String get shMore => 'Weitere Optionen';

  @override
  String shNameNotHere(String chars) {
    return 'Geht auf diesem System nicht: $chars sowie Namen wie CON und Punkt oder Leerzeichen am Ende';
  }

  @override
  String get shNeedsPassword => 'Ohne gespeichertes Passwort ist keine Synchronisierung im Hintergrund möglich.';

  @override
  String get shNoTrash => 'Hier gibt es keinen Papierkorb, den diese App nutzen kann. Gelöscht ist gelöscht.';

  @override
  String get shNoTrashCloud =>
      'Ob der Server Gelöschtes in einem eigenen Papierkorb aufhebt, kann die App nicht feststellen. Verlass dich nicht darauf.';

  @override
  String get shPassword => 'Passwort';

  @override
  String get shPlaceRoot => 'Alle Dateien';

  @override
  String get shPlaceShares => 'Alle Freigaben';

  @override
  String get shSaveAnyway => 'Ohne Verbindung speichern';

  @override
  String get shSaved => 'Verbindung gespeichert';

  @override
  String get shServer => 'Server';

  @override
  String get shShares => 'Weitere Freigaben';

  @override
  String get shSharesHelp => 'Namen mit Komma getrennt, falls der Server sie nicht selbst auflistet';

  @override
  String get shSmbAddressHelp =>
      'Name oder Adresse, auch als \\\\nas\\freigabe. Nach der Anmeldung siehst du alle Freigaben.';

  @override
  String get shStepCertificate => 'Zertifikat';

  @override
  String get shStepFiles => 'Dateien werden aufgelistet';

  @override
  String get shStepSafe => 'Sichere Verbindung vereinbart';

  @override
  String get shStepService => 'WebDAV antwortet';

  @override
  String get shUser => 'Benutzername';

  @override
  String get shWhat => 'Was möchtest du hinzufügen?';

  @override
  String get sharedStorage => 'Gemeinsamer Speicher';

  @override
  String get showAll => 'Alle anzeigen';

  @override
  String get showInstances => 'Instanzen anzeigen';

  @override
  String get showMore => 'Mehr anzeigen';

  @override
  String get showPassword => 'Anzeigen';

  @override
  String get size => 'Größe';

  @override
  String get smartFailing => 'Unter Grenzwert';

  @override
  String get smartNone => 'Dieses Laufwerk liefert keine SMART-Werte, oder dein Zugang darf sie nicht lesen.';

  @override
  String smartRow(String value, String worst, String limit) {
    return 'Wert $value · schlechtester $worst · Grenze $limit';
  }

  @override
  String get smartTitle => 'SMART-Werte';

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
  String get sshAddressManual => 'Andere Adresse eingeben';

  @override
  String get sshAuthFailedHint =>
      'Der Server hat Benutzername, Passwort oder Schlüssel abgelehnt. Viele Systeme lassen „root“ nur mit Schlüssel herein: Nimm dann einen Schlüssel oder einen anderen Benutzer.';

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
  String get sshDelete => 'SSH-Verbindung löschen';

  @override
  String sshDeleteContainers(String names) {
    return 'Diese Container öffnen sich darüber und verlieren diesen Weg: $names.';
  }

  @override
  String sshDeleteHostTitle(String name) {
    return '$name löschen?';
  }

  @override
  String get sshDeleteOnly =>
      'Entfernt wird nur die in dieser App gespeicherte Verbindung. Auf dem Server wird nichts gelöscht: keine Dateien, keine Container und keine virtuellen Maschinen.';

  @override
  String get sshDeleteSecrets => 'Passwort, Schlüssel und der gemerkte Host-Schlüssel verschwinden von diesem Gerät.';

  @override
  String sshDeleteSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Terminal-Sitzungen werden beendet.',
      one: '1 Terminal-Sitzung wird beendet.',
    );
    return '$_temp0';
  }

  @override
  String sshDeleteSystems(String systems) {
    return 'Verwendet für: $systems. Dort wählst du beim nächsten Mal eine neue Verbindung.';
  }

  @override
  String sshDeleteTabs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count offene Tabs im Dateimanager werden geschlossen.',
      one: '1 offener Tab im Dateimanager wird geschlossen.',
    );
    return '$_temp0';
  }

  @override
  String sshDeleteTransfers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Übertragungen sind noch nicht fertig und werden abgebrochen.',
      one: '1 Übertragung ist noch nicht fertig und wird abgebrochen.',
    );
    return '$_temp0';
  }

  @override
  String sshDeleted(String name) {
    return 'Verbindung $name entfernt';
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
  String sshHostExists(String name) {
    return 'Diese Verbindung gibt es schon: $name';
  }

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
  String get sshKindNode => 'Proxmox-Host';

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
  String sshNoRouteHint(String host) {
    return 'Dieses Handy ist nicht im selben Netz wie $host. Nimm zu Hause das WLAN, unterwegs das VPN, und prüfe, ob das VPN diese Adresse abdeckt.';
  }

  @override
  String get sshNoRouteTitle => 'Kein Weg zu dieser Adresse';

  @override
  String sshNotSshHint(String host) {
    return 'Unter $host antwortet etwas, aber kein SSH. Prüfe den Port: SSH nutzt meist 22, die Proxmox-Oberfläche 8006.';
  }

  @override
  String get sshNotSshTitle => 'Das ist kein SSH-Server';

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
  String get sshRefusedHint =>
      'Das System ist erreichbar, aber auf diesem Port antwortet nichts. Prüfe den Port und auf dem System selbst, ob der SSH-Server installiert ist und läuft („systemctl status ssh“). Die App schaltet ihn nicht für dich ein.';

  @override
  String get sshRefusedTitle => 'Kein SSH-Dienst antwortet';

  @override
  String get sshRememberPassword => 'Passwort merken';

  @override
  String get sshRememberPasswordHint => 'Sonst wirst du bei jeder Verbindung gefragt.';

  @override
  String get sshSecretKeep => 'Gespeichert. Leer lassen, um es zu behalten.';

  @override
  String get sshSecretsStored => 'Passwörter und Schlüssel liegen nur im verschlüsselten Schlüsselspeicher des Geräts.';

  @override
  String sshTimeoutHint(String host) {
    return '$host antwortet nicht. Vielleicht ist das System aus, eine Firewall blockiert, oder das VPN fehlt.';
  }

  @override
  String get sshTrustAndConnect => 'Vertrauen und verbinden';

  @override
  String sshUnknownNameHint(String host) {
    return 'Zu $host wurde keine Adresse gefunden. Prüfe die Schreibweise oder trage die IP-Adresse ein. Manche Namen gibt es nur zu Hause oder im VPN.';
  }

  @override
  String get sshUnknownNameTitle => 'Dieser Name ist unbekannt';

  @override
  String sshWhichAddress(String name) {
    return 'Welche Adresse von $name?';
  }

  @override
  String get sshWhichAddressHint => 'Nimm die, die dieses Handy erreicht, zum Beispiel über das VPN.';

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
  String get storageOpen => 'Speicher öffnen';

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
  String get syAccess => 'Rechte übernehmen';

  @override
  String get syAccessHint => 'Sonst kann nur dein Benutzer dort neue Dateien lesen.';

  @override
  String get syAdd => 'Neuer Sync';

  @override
  String syAlarmEmpty(String name) {
    return '$name enthält keine Dateien mehr. Ist das Laufwerk da?';
  }

  @override
  String get syAlarmMany => 'Es würden ungewöhnlich viele Dateien gelöscht. Sieh dir bitte erst die Liste an.';

  @override
  String get syBoth => 'Beide';

  @override
  String get syBothWays => 'Beide Richtungen';

  @override
  String get syBothWaysHint => 'Änderungen auf einer Seite kommen auf die andere.';

  @override
  String get syBusy => 'Es läuft gerade eine andere Synchronisierung. Versuch es gleich noch einmal.';

  @override
  String get syCharging => 'Nur beim Laden';

  @override
  String syComparing(String a, String b) {
    return 'Vergleiche: bisher $a und $b Einträge';
  }

  @override
  String get syConfAsk => 'Mich fragen';

  @override
  String get syConfBoth => 'Beide behalten';

  @override
  String syConfFrom(String name) {
    return 'Die von $name bleibt';
  }

  @override
  String get syConfKept =>
      'Die unterlegene Fassung bleibt im Ordner „.gatget-removed“ erhalten, außer du löschst endgültig.';

  @override
  String get syConfNewer => 'Die neuere bleibt';

  @override
  String get syConfirm => 'Wirklich synchronisieren?';

  @override
  String get syConfirmBody => 'Das geht über das Kopieren neuer und geänderter Dateien hinaus:';

  @override
  String get syConflict => 'Wenn sich eine Datei auf beiden Seiten geändert hat';

  @override
  String get syConflictBody => 'Diese sind auf beiden Seiten unterschiedlich. Welche Fassung bleibt?';

  @override
  String syConflicts(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n Konflikte', one: '1 Konflikt');
    return '$_temp0';
  }

  @override
  String get syDaily => 'Einmal am Tag';

  @override
  String get syDelForever => 'Dort endgültig löschen';

  @override
  String get syDelKeep => 'Dort nach „.gatget-removed“ verschieben';

  @override
  String get syDelNever => 'Auf der anderen Seite behalten';

  @override
  String get syDelete => 'Sync löschen';

  @override
  String get syDeleteBody =>
      'Die Dateien auf beiden Seiten bleiben, wie sie sind. Nur die Einstellungen und der Verlauf gehen verloren.';

  @override
  String get syDeletion => 'Wenn eine Datei auf einer Seite gelöscht wurde';

  @override
  String get syDirection => 'Richtung';

  @override
  String syDoneDeleted(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n gelöscht', one: '1 gelöscht');
    return '$_temp0';
  }

  @override
  String get syDoneNothing => 'Nichts zu tun';

  @override
  String syDoneTo(int n, String name) {
    return '$n nach $name';
  }

  @override
  String get syEdit => 'Sync bearbeiten';

  @override
  String get syEmpty =>
      'Halte zwei Ordner gleich: auf diesem Handy, einem NAS, in einer Cloud oder auf einem Server. Gelöscht wird nichts, außer du stellst es ein.';

  @override
  String syEveryHours(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: 'Alle $n Stunden', one: 'Jede Stunde');
    return '$_temp0';
  }

  @override
  String syEveryMinutes(int n) {
    return 'Alle $n Minuten';
  }

  @override
  String get syExchange => 'Große geänderte Dateien austauschen';

  @override
  String get syExchangeHint =>
      'Über 8 MiB lässt sich eine Datei nicht sicher überschreiben. Eine neue tritt an ihre Stelle: Besitzer und Rechte bleiben, Zugriffslisten (ACL) nicht.';

  @override
  String get syExclude => 'Auslassen';

  @override
  String get syExcludeHelp => 'Eins pro Zeile, etwa *.tmp, cache/ oder fotos/raw/*';

  @override
  String get syFilter => 'Was dabei ist';

  @override
  String get syFolderA => 'Erster Ordner';

  @override
  String get syFolderB => 'Zweiter Ordner';

  @override
  String get syForAll => 'Für alle';

  @override
  String get syHidden => 'Versteckte Dateien einbeziehen';

  @override
  String get syHistory => 'Verlauf';

  @override
  String get syLater => 'Später';

  @override
  String get syMaxSize => 'Größte Datei (MiB)';

  @override
  String get syNested => 'Ein Ordner liegt im anderen. Wähle zwei getrennte.';

  @override
  String get syNever => 'Nur wenn ich tippe';

  @override
  String get syNeverRan => 'Noch nicht synchronisiert';

  @override
  String get syNoFolders => 'Keine Ordner hier';

  @override
  String get syNoLimit => 'Leer heißt: keine Grenze';

  @override
  String get syNotWhole => 'Wähle einen Ordner, nicht alles auf einmal.';

  @override
  String get syNothing => 'Es gibt nichts zu tun.';

  @override
  String get syNow => 'Synchronisieren';

  @override
  String syNowOf(String name) {
    return '$name synchronisieren';
  }

  @override
  String get syOneWay => 'Eine Richtung';

  @override
  String get syOneWayHint => 'Der erste Ordner ist das Original und wird nie verändert.';

  @override
  String syOnlyOpen(String name) {
    return '$name wird über den Proxmox-Server erreicht. Das geht nur, solange die App offen und dieser Server aktiv ist.';
  }

  @override
  String syPairs(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n Ordnerpaare', one: '1 Ordnerpaar');
    return '$_temp0';
  }

  @override
  String syPlanBoth(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Dateien bleiben in beiden Fassungen',
      one: '1 Datei bleibt in beiden Fassungen',
    );
    return '$_temp0';
  }

  @override
  String syPlanChanged(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n geänderte Dateien nach $name',
      one: '1 geänderte Datei nach $name',
    );
    return '$_temp0';
  }

  @override
  String syPlanCompare(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n gleich große Dateien werden verglichen',
      one: '1 gleich große Datei wird verglichen',
    );
    return '$_temp0';
  }

  @override
  String syPlanDeleted(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Dateien werden auf $name gelöscht',
      one: '1 Datei wird auf $name gelöscht',
    );
    return '$_temp0';
  }

  @override
  String syPlanMoved(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Dateien kommen auf $name nach „.gatget-removed“',
      one: '1 Datei kommt auf $name nach „.gatget-removed“',
    );
    return '$_temp0';
  }

  @override
  String syPlanNew(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n neue Dateien nach $name',
      one: '1 neue Datei nach $name',
    );
    return '$_temp0';
  }

  @override
  String get syPreview => 'Vorschau';

  @override
  String syProgress(String done, String total) {
    return '$done von $total';
  }

  @override
  String get sySchedule => 'Von selbst';

  @override
  String get syScheduleHint =>
      'Wann genau, entscheidet Android. Ein Lauf darf zehn Minuten dauern, der nächste macht dort weiter. Auffälliges, Konflikte und Passwörter werden nie ohne dich entschieden.';

  @override
  String get syScheduled => 'geplant';

  @override
  String get syStop => 'Anhalten';

  @override
  String get syStopAlarm => 'Wartet auf dich: Etwas sieht falsch aus';

  @override
  String get syStopCancelled => 'Angehalten';

  @override
  String get syStopGone => 'Ein Ordner ist nicht da';

  @override
  String get syStopLost => 'Die Verbindung brach ab; der nächste Lauf macht weiter';

  @override
  String get syStopNoHost => 'Die Verbindung fehlt oder ihr Server ist nicht aktiv';

  @override
  String get syStopOffline => 'Nicht erreichbar';

  @override
  String get syStopSignIn => 'Anmeldung nötig';

  @override
  String get syStopTooMany => 'Mehr als 200.000 Dateien; wähle einen kleineren Ordner';

  @override
  String get syStopTrust => 'Der Server weist sich anders aus als bisher';

  @override
  String get sySwap => 'Ordner tauschen';

  @override
  String get syTBroken =>
      'Bei einem abgebrochenen Lauf nur teilweise überschrieben und gerade nicht zu reparieren. Die Datei bleibt auf beiden Seiten unberührt.';

  @override
  String get syTChanged => 'Hat sich inzwischen geändert; nächstes Mal';

  @override
  String get syTDamaged => 'Kam nicht unversehrt an und wurde verworfen';

  @override
  String get syTFailed => 'Fehlgeschlagen';

  @override
  String get syTKind => 'Hier eine Datei, dort ein Ordner';

  @override
  String get syTLarge => 'Geändert und über 8 MiB; siehe „Große geänderte Dateien austauschen“';

  @override
  String get syTLink => 'Eine Verknüpfung; denen wird weder gefolgt noch werden sie kopiert';

  @override
  String get syTName => 'Die andere Seite erlaubt diesen Namen nicht';

  @override
  String get syTPermission => 'Nicht erlaubt';

  @override
  String get syTSameName => 'Ein anderer Name unterscheidet sich nur in Groß- und Kleinschreibung';

  @override
  String get syTUnreadable => 'Lässt sich nicht einsehen';

  @override
  String get syTab => 'Sync';

  @override
  String syTrouble(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n ausgelassen', one: '1 ausgelassen');
    return '$_temp0';
  }

  @override
  String get syUnmetered => 'Nicht über mobile Daten';

  @override
  String get syUseFolder => 'Diesen Ordner nehmen';

  @override
  String syUsedBy(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Synchronisierungen funktionieren dann nicht mehr',
      one: '1 Synchronisierung funktioniert dann nicht mehr',
    );
    return '$_temp0';
  }

  @override
  String get syVerify => 'Jede Datei nach dem Kopieren prüfen';

  @override
  String get syVerifyHint => 'Liest zurück, was angekommen ist. Das braucht noch einmal so viele Daten.';

  @override
  String get syVpnHint =>
      'Was nur über das VPN dieser App erreichbar ist, wird synchronisiert, solange die App offen ist.';

  @override
  String get syWeekly => 'Einmal in der Woche';

  @override
  String get syWhere => 'Wo liegt der Ordner?';

  @override
  String get systemsHint => 'Name, ID, Tag oder Node suchen';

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
  String get terminalGraphical => 'Grafische Konsole';

  @override
  String get terminalHelp => 'Hilfe zum Terminal';

  @override
  String get terminalHideHint => 'Ausblenden';

  @override
  String get terminalInterrupt => 'Abbrechen (Strg+C)';

  @override
  String get terminalIntro =>
      'Öffne eine Shell auf einem Node oder die Konsole eines laufenden Containers. VMs öffnen ihre grafische Konsole.';

  @override
  String get terminalIntroSessions =>
      'Sitzungen bleiben offen, während du andere Bereiche nutzt. Der Dateimanager verwendet dieselben SSH-Verbindungen.';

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
  String get vmConsoleDemo => 'Die grafische VM-Konsole ist in der Demo nicht verfügbar.';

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
  String vncConnecting(String name) {
    return 'Verbindung zu $name …';
  }

  @override
  String get vncCtrlAltDel => 'Strg+Alt+Entf senden';

  @override
  String get vncEnded => 'Die Konsole wurde beendet';

  @override
  String get vncHelp =>
      'Tippen klickt, Halten ist ein Rechtsklick, Halten und Ziehen verschiebt. Zoome mit zwei Fingern.';

  @override
  String get vncKeyboard => 'Tastatur';

  @override
  String get vncLayout => 'Tastaturbelegung in der VM';

  @override
  String get vncLayoutDe => 'Deutsch';

  @override
  String get vncLayoutFr => 'Französisch';

  @override
  String get vncLayoutUs => 'Englisch (US)';

  @override
  String get vncPaste => 'Zwischenablage eintippen';

  @override
  String get vncPasteDo => 'Eintippen';

  @override
  String get vncPasteEmpty => 'Die Zwischenablage enthält keinen Text.';

  @override
  String vncPasteEnters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Enter (⏎) wird $count-mal gedrückt. In einer Konsole führt das Befehle aus.',
      one: 'Enter (⏎) wird einmal gedrückt. In einer Konsole führt das Befehle aus.',
    );
    return '$_temp0';
  }

  @override
  String vncPasteMissing(String chars) {
    return 'Nicht auf der gewählten Tastatur, wird ausgelassen: $chars';
  }

  @override
  String get vncPasteTitle => 'In die VM eintippen?';

  @override
  String vncPasteTooLong(int max) {
    return 'Der Text ist zu lang. Höchstens $max Zeichen lassen sich eintippen.';
  }

  @override
  String vncScreen(String name) {
    return 'Bildschirm von $name';
  }

  @override
  String get vncSkipped => 'Einige Zeichen gibt es auf der gewählten Tastatur nicht. Sie wurden ausgelassen.';

  @override
  String get vpnAdd => 'VPN-Profil hinzufügen';

  @override
  String get vpnAddFile => 'Aus Datei oder Archiv importieren';

  @override
  String get vpnAddFileHint => 'Konfiguration (.conf) oder ZIP';

  @override
  String get vpnAddManual => 'Manuell erstellen';

  @override
  String get vpnAddManualHint => 'Mit eigenen Schlüsseln';

  @override
  String get vpnAddPeer => 'Weiteren Peer hinzufügen';

  @override
  String get vpnAddQr => 'QR-Code scannen';

  @override
  String get vpnAddQrHint => 'Zum Beispiel von deiner FRITZ!Box';

  @override
  String get vpnAddresses => 'Adressen';

  @override
  String get vpnAddressesHint => 'Adresse dieses Geräts im VPN. Mehrere mit Komma trennen.';

  @override
  String get vpnAdvanced => 'Erweitert';

  @override
  String get vpnAllTraffic => 'Der gesamte Datenverkehr von GATGET Node läuft durch diesen VPN.';

  @override
  String get vpnAllow => 'Fortfahren';

  @override
  String get vpnAllowedIps => 'Netze dahinter';

  @override
  String get vpnAllowedIpsHint => 'Nur diese laufen durch den VPN, zum Beispiel 192.168.178.0/24.';

  @override
  String get vpnAssignFirst => 'Ordne zuerst einen Server zu.';

  @override
  String get vpnAuto => 'Automatik';

  @override
  String vpnAutoFor(String name) {
    return 'Automatik für $name';
  }

  @override
  String get vpnAutoHint => 'Verbindet nur, wenn dein Server anders nicht erreichbar ist, und trennt zuhause wieder.';

  @override
  String get vpnAutomaticValue => 'Automatisch';

  @override
  String get vpnByHandHint =>
      'Ohne Proxmox-Server verbindest du von Hand. Dann laufen alle Verbindungen der App durch den VPN.';

  @override
  String get vpnChoose => 'Welche Verbindung?';

  @override
  String get vpnConnect => 'Verbinden';

  @override
  String get vpnConsentNote =>
      'Android fragt einmal, ob GATGET Node eine VPN-Verbindung einrichten darf. Sie dient nur dem Weg zu deinen Servern.';

  @override
  String get vpnDeleteBody =>
      'Das Profil und seine Schlüssel werden von diesem Gerät entfernt. Die Verbindung in deinem Router bleibt; lösche sie auch dort, wenn du sie nicht mehr brauchst.';

  @override
  String vpnDeleteTitle(String name) {
    return '$name löschen?';
  }

  @override
  String get vpnDenied =>
      'Android hat den VPN nicht erlaubt. Ist bei einer anderen App „Durchgehend aktives VPN“ eingeschaltet, schalte das zuerst in den VPN-Einstellungen aus.';

  @override
  String get vpnDisconnect => 'Trennen';

  @override
  String get vpnDns => 'DNS-Server';

  @override
  String get vpnEditTitle => 'VPN-Profil bearbeiten';

  @override
  String get vpnEmptyText =>
      'Füge die WireGuard-Verbindung deines Routers hinzu. Ist dein Server nicht direkt erreichbar, verbindet sich GATGET Node dann von selbst.';

  @override
  String get vpnEmptyTitle => 'Dein Heimnetz für unterwegs';

  @override
  String get vpnEndpoint => 'VPN-Server';

  @override
  String get vpnEndpointField => 'Adresse und Port';

  @override
  String get vpnErAddress => 'Die Adresse dieses Geräts fehlt oder ist ungültig.';

  @override
  String get vpnErAllowedIps => 'Gib Netze wie 192.168.178.0/24 an.';

  @override
  String get vpnErCameraDenied =>
      'GATGET Node darf die Kamera nicht nutzen. Erlaube es in den App-Einstellungen oder importiere eine Datei.';

  @override
  String get vpnErDamaged => 'Das Archiv ist beschädigt.';

  @override
  String get vpnErDns => 'Ein DNS-Server ist ungültig.';

  @override
  String get vpnErDuplicate => 'Derselbe öffentliche Schlüssel kommt doppelt vor.';

  @override
  String get vpnErEmpty => 'In diesem Archiv ist keine WireGuard-Konfiguration.';

  @override
  String get vpnErEndpoint => 'Gib eine Adresse mit Port an, zum Beispiel home.example.net:51820.';

  @override
  String vpnErLine(String message, int line) {
    return '$message (Zeile $line)';
  }

  @override
  String get vpnErNoCamera => 'Dieses Gerät hat keine nutzbare Kamera.';

  @override
  String get vpnErNoPeer => 'Der VPN-Server mit Adresse und Netzen fehlt.';

  @override
  String get vpnErNotConfig => 'Das ist keine WireGuard-Konfiguration.';

  @override
  String get vpnErNumber => 'Eine Zahl liegt außerhalb des erlaubten Bereichs.';

  @override
  String get vpnErOwnKey =>
      'Der Schlüssel des VPN-Servers ist der dieses Geräts. Trage den öffentlichen Schlüssel des Routers ein.';

  @override
  String get vpnErPrivateKey => 'Der private Schlüssel fehlt oder ist ungültig.';

  @override
  String get vpnErPsk => 'Der Pre-Shared Key ist ungültig.';

  @override
  String get vpnErPublicKey => 'Der öffentliche Schlüssel fehlt oder ist ungültig.';

  @override
  String get vpnErSyntax => 'Eine Zeile ist nicht verständlich.';

  @override
  String get vpnErTooLarge => 'Die Datei ist zu groß.';

  @override
  String get vpnErUnreadable => 'Die Datei konnte nicht gelesen werden.';

  @override
  String get vpnErUnsupported => 'Dieses Archiv ist verschlüsselt oder von unbekannter Art.';

  @override
  String get vpnForServers => 'Für diese Server';

  @override
  String get vpnForServersHint => 'Jeder Server nutzt genau ein VPN-Profil.';

  @override
  String get vpnGenerate => 'Neuen Schlüssel erzeugen';

  @override
  String get vpnGuide => 'Anleitung für FRITZ!Box';

  @override
  String get vpnGuide1 =>
      'Öffne am Computer fritz.box und prüfe unter „Internet > MyFRITZ!-Konto“, dass die FRITZ!Box aus dem Internet erreichbar ist.';

  @override
  String get vpnGuide2 => 'Öffne „Internet > Freigaben > VPN (WireGuard)“ und wähle „Verbindung hinzufügen“.';

  @override
  String get vpnGuide3 => 'Wähle „Einzelgerät verbinden“, gib einen Namen wie „GATGET Node“ ein und bestätige.';

  @override
  String get vpnGuide4 =>
      'Die FRITZ!Box zeigt einen QR-Code. Scanne ihn hier. Nutze diese Verbindung nur auf diesem Gerät.';

  @override
  String get vpnHandshake => 'Letzter Handshake';

  @override
  String get vpnHomeOnly => 'Nur das Heimnetz';

  @override
  String get vpnHomeOnlyHint => 'Alles andere bleibt außerhalb des VPN. Empfohlen.';

  @override
  String get vpnHowKeys => 'Deine Schlüssel bleiben verschlüsselt auf diesem Gerät.';

  @override
  String get vpnHowOne =>
      'Android erlaubt nur einen VPN gleichzeitig. GATGET Node trennt einen anderen nie ungefragt. Solange er aktiv ist, wartet der integrierte VPN.';

  @override
  String get vpnHowOnlyApp => 'Nur GATGET Node nutzt diesen VPN. Browser und andere Apps sind nicht betroffen.';

  @override
  String get vpnHowTitle => 'Gut zu wissen';

  @override
  String vpnIgnored(String names) {
    return 'Hier nicht verwendet: $names';
  }

  @override
  String get vpnImportTitle => 'VPN einrichten';

  @override
  String get vpnKeepSecret => 'Gespeichert. Leer lassen, um ihn zu behalten.';

  @override
  String get vpnKeepalive => 'Persistent Keepalive (Sekunden)';

  @override
  String get vpnListenPort => 'Lauschport';

  @override
  String get vpnMtu => 'MTU';

  @override
  String get vpnName => 'Name';

  @override
  String get vpnNetworks => 'Netze';

  @override
  String get vpnNoServer => 'Kein Server zugeordnet';

  @override
  String get vpnNoServersYet => 'Du hast noch keinen Server. Ordne den VPN zu, wenn du einen hinzufügst.';

  @override
  String vpnNotCovered(String address) {
    return '$address liegt nicht in den Netzen dieses VPN. Der Server ist so nicht erreichbar.';
  }

  @override
  String get vpnOpenSettings => 'VPN-Einstellungen';

  @override
  String get vpnPeer => 'VPN-Server (Peer)';

  @override
  String get vpnPrAutoOff => 'VPN ist nicht verbunden';

  @override
  String get vpnPrAutoOffHint => 'Der Server ist nicht direkt erreichbar, und die Automatik ist aus.';

  @override
  String get vpnPrBehind => 'VPN steht, Server antwortet nicht';

  @override
  String get vpnPrBehindHint => 'Prüfe, ob der Server läuft und ob seine Adresse zu den Netzen des VPN-Profils gehört.';

  @override
  String get vpnPrConfig => 'VPN-Profil ist ungültig';

  @override
  String get vpnPrConfigHint => 'Prüfe die WireGuard-Einstellungen des Profils.';

  @override
  String get vpnPrConsent => 'Android braucht deine Zustimmung';

  @override
  String get vpnPrConsentHint =>
      'GATGET Node darf gerade keinen VPN aufbauen. Android fragt erneut, wenn zwischendurch eine andere VPN-App aktiv war.';

  @override
  String get vpnPrDisplaced => 'Ein anderer VPN hat übernommen';

  @override
  String get vpnPrDns => 'VPN-Server nicht gefunden';

  @override
  String get vpnPrDnsHint =>
      'Die Adresse deines Routers lässt sich nicht auflösen. Prüfe dort den dynamischen DNS, zum Beispiel MyFRITZ!.';

  @override
  String get vpnPrForeign => 'Ein anderes Gerät hat diese Adresse';

  @override
  String get vpnPrForeignHint =>
      'Was hier antwortet, hat nicht das Zertifikat deines Servers. Es wurde nichts dorthin gesendet.';

  @override
  String get vpnPrHandshake => 'VPN-Server antwortet nicht';

  @override
  String get vpnPrHandshakeHint =>
      'Dein Router ist vielleicht offline, oder dieses Netz blockiert WireGuard. Prüfe auch, ob es die Verbindung im Router noch gibt.';

  @override
  String get vpnPrKeys => 'VPN-Schlüssel fehlen';

  @override
  String get vpnPrKeysHint =>
      'Android hat die Schlüssel dieses Profils nicht mehr. Importiere es erneut oder trage sie im Profil ein.';

  @override
  String get vpnPrOffline => 'Kein Netz';

  @override
  String get vpnPrOfflineHint =>
      'Dieses Gerät ist offline. GATGET Node verbindet sich wieder, sobald es ein Netz gibt.';

  @override
  String get vpnPrOther => 'Ein anderer VPN ist aktiv';

  @override
  String get vpnPrOtherHint =>
      'Dein Proxmox-Server ist über diese Verbindung nicht erreichbar. Deaktiviere den anderen VPN, damit GATGET Node eine Verbindung zu deinem Heimnetz herstellen kann.';

  @override
  String get vpnPrOtherPlainHint =>
      'Dein Proxmox-Server ist über diese Verbindung nicht erreichbar. Prüfe den anderen VPN oder deaktiviere ihn.';

  @override
  String get vpnPrPaused => 'VPN ist getrennt';

  @override
  String get vpnPrPausedHint => 'Du hast ihn getrennt. Er bleibt aus, bis du wieder verbindest.';

  @override
  String get vpnPrService => 'VPN konnte nicht starten';

  @override
  String get vpnPrServiceHint => 'Android hat den VPN-Dienst nicht gestartet. Versuche es noch einmal.';

  @override
  String get vpnPrUnreachable => 'Server nicht erreichbar';

  @override
  String get vpnPrUnreachableHint => 'Der Server antwortet im Heimnetz nicht. Prüfe, ob er läuft.';

  @override
  String get vpnPrivateKey => 'Privater Schlüssel';

  @override
  String get vpnProfile => 'VPN-Profil';

  @override
  String get vpnPsk => 'Pre-Shared Key';

  @override
  String get vpnPublicKey => 'Öffentlicher Schlüssel';

  @override
  String get vpnPublicKeyHint => 'Diesen trägst du in deinem Router ein.';

  @override
  String get vpnQrPrompt => 'Halte die Kamera auf den QR-Code der WireGuard-Verbindung';

  @override
  String get vpnRemoteAccess => 'Fernzugriff';

  @override
  String get vpnRemoteNone => 'Nicht eingerichtet';

  @override
  String get vpnRemovePeer => 'Peer entfernen';

  @override
  String get vpnRemovePsk => 'Gespeicherten Schlüssel entfernen';

  @override
  String get vpnReplaceBody =>
      'Android erlaubt nur einen VPN gleichzeitig. Wenn du jetzt verbindest, endet der VPN der anderen App, und zwar für alle Apps.';

  @override
  String get vpnReplaceDo => 'Trennen und verbinden';

  @override
  String get vpnReplaceTitle => 'Anderen VPN trennen?';

  @override
  String get vpnSaveTest => 'Speichern und testen';

  @override
  String get vpnSaved => 'VPN-Profil gespeichert';

  @override
  String vpnServerUses(String name) {
    return 'Nutzt bisher $name';
  }

  @override
  String get vpnSetUp => 'Fernzugriff einrichten';

  @override
  String get vpnShareKeyNote =>
      'Bewahre Datei und QR-Code sicher auf: Sie enthalten den Schlüssel zu deinem Netz. Nutze sie nicht auf einem zweiten Gerät.';

  @override
  String get vpnStBlocked => 'Durch anderen VPN eingeschränkt';

  @override
  String get vpnStDirect => 'Direkt verbunden';

  @override
  String get vpnStLocal => 'Lokal verbunden';

  @override
  String get vpnStOff => 'Nicht verbunden';

  @override
  String get vpnStOther => 'Über vorhandenen VPN verbunden';

  @override
  String get vpnStReady => 'Bereit';

  @override
  String get vpnStStarting => 'VPN wird aufgebaut';

  @override
  String get vpnStTunnel => 'VPN verbunden';

  @override
  String get vpnStUnreachable => 'Nicht erreichbar';

  @override
  String vpnStrayDns(String address) {
    return 'Der DNS-Server $address liegt nicht in den Netzen dieses VPN. Namen werden vielleicht nicht gefunden.';
  }

  @override
  String get vpnSubtitle => 'Dein Heimnetz von unterwegs erreichen';

  @override
  String vpnSwitches(String name) {
    return 'Wechselt zu $name';
  }

  @override
  String get vpnTest => 'Verbindung testen';

  @override
  String get vpnTestAtHome =>
      'Zuhause kann dieser Test scheitern, obwohl alles stimmt: Manche Router antworten nicht von innen. Schalte WLAN aus und teste über Mobilfunk.';

  @override
  String get vpnTestOk => 'Es funktioniert';

  @override
  String vpnTestOkHint(String name) {
    return '$name wurde über den VPN erreicht und an seinem Zertifikat erkannt.';
  }

  @override
  String get vpnTesting => 'Verbindung wird getestet …';

  @override
  String get vpnThisDevice => 'Dieses Gerät';

  @override
  String get vpnTitle => 'Fernzugriff & VPN';

  @override
  String get vpnTraffic => 'Empfangen / gesendet';

  @override
  String get vpnUnsupported => 'Der integrierte VPN ist nur unter Android verfügbar.';

  @override
  String get vpnUpHint =>
      'Alle Verbindungen der App laufen durch den VPN, bis du ihn trennst oder die App länger verlässt.';

  @override
  String vpnViaProfile(String name) {
    return 'Über $name verbinden';
  }

  @override
  String get vpnWay => 'Weg zum Server';

  @override
  String get vpnWayDirect => 'Direkt';

  @override
  String get vpnWayHint => 'Unterwegs ist der Server über ein VPN-Profil erreichbar.';

  @override
  String get vpnWgSettings => 'WireGuard-Einstellungen';

  @override
  String wearout(String value) {
    return 'Verschleiß $value';
  }

  @override
  String get welcomeAlone => 'Ohne Proxmox starten';

  @override
  String get welcomeAloneHint => 'Proxmox VE kannst du jederzeit ergänzen.';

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
  String get welcomeFiles =>
      'Server, NAS, Nextcloud und Ordner dieses Handys an einem Ort: bearbeiten, kopieren und synchron halten.';

  @override
  String get welcomeFilesTitle => 'Alle deine Dateien';

  @override
  String get welcomeProxmox => 'Proxmox VE verbinden';

  @override
  String get welcomeSubtitle => 'Proxmox VE, Dateien und Terminal für deinen Homeserver. Quelloffen.';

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
