// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get aboutTagline => 'Free & open-source Proxmox VE client';

  @override
  String get accessHint => 'Set a root password, an SSH key, or both.';

  @override
  String actionDone(String action, String name) {
    return '$name: $action completed';
  }

  @override
  String actionFailed(String action) {
    return '$action failed';
  }

  @override
  String get actionReboot => 'Reboot';

  @override
  String get actionResume => 'Resume';

  @override
  String get actionShutdown => 'Shut down';

  @override
  String get actionStart => 'Start';

  @override
  String get actionStop => 'Force stop';

  @override
  String get actionStopHint => 'Like pulling the power plug – unsaved data may be lost.';

  @override
  String get actionSuspend => 'Pause';

  @override
  String get actions => 'Actions';

  @override
  String activeServer(String name) {
    return 'Active: $name';
  }

  @override
  String get add => 'Add';

  @override
  String get addCommandTitle => 'Save command';

  @override
  String get addDemoServer => 'Add demo server';

  @override
  String get addDemoServerHint => 'Simulated homelab with sample data';

  @override
  String get addFavorite => 'Add to favorites';

  @override
  String get addGib => 'Add';

  @override
  String get addInterface => 'Add interface';

  @override
  String get addServer => 'Add server';

  @override
  String get addServerIntro =>
      'Connect directly to your Proxmox VE server. No cloud, no account – your data stays between this device and your server.';

  @override
  String get addressHelper => 'IP address or hostname, optionally with port (default 8006)';

  @override
  String get addressInsecure => 'Unencrypted HTTP is not supported. Proxmox always uses HTTPS.';

  @override
  String get addressInvalid => 'Invalid address';

  @override
  String get addressLabel => 'Server address';

  @override
  String get addressRequired => 'Please enter the server address';

  @override
  String get addresses => 'IP addresses';

  @override
  String get addressesNoAgent => 'No addresses reported. Install and enable the QEMU guest agent to see VM addresses.';

  @override
  String get addressesNone => 'No IP addresses reported';

  @override
  String get addressesStopped => 'Start the instance to see its addresses';

  @override
  String alertBackupFailed(String name) {
    return 'Backup of $name failed';
  }

  @override
  String alertBackupJobFailed(String node) {
    return 'Backup job on $node failed';
  }

  @override
  String alertBackupOverdue(String name) {
    return 'Backup of $name is overdue';
  }

  @override
  String get alertConnection => 'Server not reachable';

  @override
  String alertDiskFailed(String disk) {
    return '$disk: SMART check failed';
  }

  @override
  String alertDiskTemperature(String disk) {
    return '$disk is running hot';
  }

  @override
  String alertDiskWear(String disk, int used) {
    return '$disk: $used % of rated life used';
  }

  @override
  String alertNodeOffline(String node) {
    return 'Node $node is offline';
  }

  @override
  String get alertNodeOfflineHint => 'Its instances are not reachable through this cluster';

  @override
  String alertStorageFull(String storage, String percent) {
    return '$storage is $percent full';
  }

  @override
  String alertZfs(String pool, String health) {
    return 'ZFS pool $pool is $health';
  }

  @override
  String get alertsCollapse => 'Hide alerts';

  @override
  String alertsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count notices', one: '1 notice');
    return '$_temp0';
  }

  @override
  String alertsCritical(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count alerts', one: '1 alert');
    return '$_temp0';
  }

  @override
  String get alertsExpand => 'Show alerts';

  @override
  String alertsSummaryCritical(int count) {
    return '$count critical';
  }

  @override
  String alertsSummaryInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count notices', one: '1 notice');
    return '$_temp0';
  }

  @override
  String alertsSummaryWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count warnings', one: '1 warning');
    return '$_temp0';
  }

  @override
  String allocated(String size) {
    return '$size allocated';
  }

  @override
  String get alreadyDownloaded => 'Already on this storage';

  @override
  String andMore(int count) {
    return '… and $count more';
  }

  @override
  String get appLockHint => 'Fingerprint, face or device PIN when opening the app';

  @override
  String get appLockTitle => 'App lock';

  @override
  String get appLockUnsupported => 'No screen lock is set up on this device.';

  @override
  String get appTitle => 'GATGET Node';

  @override
  String get architecture => 'Architecture';

  @override
  String archiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archives',
      one: '1 archive',
      zero: 'no archives',
    );
    return '$_temp0';
  }

  @override
  String get archiveDelete => 'Delete archive';

  @override
  String get archiveDeleteBody => 'The archive is deleted permanently. It cannot be restored afterwards.';

  @override
  String get archiveDeleteHint => 'Removes this archive permanently.';

  @override
  String get archiveDeleteProtected => 'Protected archives cannot be deleted. Remove the protection first.';

  @override
  String archiveDeleteTitle(String name) {
    return 'Delete backup of $name?';
  }

  @override
  String get archiveDeleted => 'Archive deleted';

  @override
  String get archiveEncrypted => 'encrypted';

  @override
  String get archiveProtect => 'Protect';

  @override
  String get archiveProtectHint => 'Never removed by retention rules or clean-ups.';

  @override
  String get archiveProtected => 'Protected';

  @override
  String get archiveProtectedDone => 'Archive protected';

  @override
  String get archiveUnprotect => 'Remove protection';

  @override
  String get archiveUnprotectBody =>
      'Without protection, the next backup run or clean-up may delete this archive according to the retention rules.';

  @override
  String get archiveUnprotectHint => 'Retention rules may remove it afterwards.';

  @override
  String get archiveUnprotectedDone => 'Protection removed';

  @override
  String archivesSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count archives', one: '1 archive');
    return '$_temp0 · $size';
  }

  @override
  String get authApiToken => 'API token';

  @override
  String get authMethodLabel => 'Sign in with';

  @override
  String get authPassword => 'Password';

  @override
  String get back => 'Back';

  @override
  String backupAllExcept(String ids) {
    return 'All except $ids';
  }

  @override
  String get backupAllGuests => 'All instances';

  @override
  String get backupAllNodes => 'All nodes';

  @override
  String get backupComment => 'Comment';

  @override
  String get backupCoverageUnknown => 'job assignment unknown';

  @override
  String backupDone(String name) {
    return 'Backup of $name completed';
  }

  @override
  String get backupExcludeHint => 'Exclude (optional):';

  @override
  String get backupFailed => 'Backup failed';

  @override
  String get backupHealthFailed => 'Failed';

  @override
  String get backupHealthNoArchive => 'No archive';

  @override
  String get backupHealthNotCovered => 'No job';

  @override
  String get backupHealthOk => 'Current';

  @override
  String get backupHealthOverdue => 'Overdue';

  @override
  String get backupHint => 'Snapshot mode with zstd compression. The instance keeps running.';

  @override
  String get backupIncludeHint => 'Back up these instances:';

  @override
  String get backupIncompleteNote =>
      'Some backup data could not be read (missing permissions or an unavailable storage). Those parts are shown as unknown – not as missing.';

  @override
  String backupJobDisable(String id) {
    return 'Disable $id';
  }

  @override
  String get backupJobDisabled => 'disabled';

  @override
  String backupJobDisabledDone(String id) {
    return '$id disabled';
  }

  @override
  String get backupJobEdit => 'Edit job';

  @override
  String backupJobEnable(String id) {
    return 'Enable $id';
  }

  @override
  String backupJobEnabled(String id) {
    return '$id enabled';
  }

  @override
  String get backupJobNew => 'New job';

  @override
  String get backupJobOptions => 'Options';

  @override
  String get backupJobSaved => 'Backup job saved';

  @override
  String backupJobStartedOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Backup started on $count nodes',
      one: 'Backup started on 1 node',
    );
    return '$_temp0 – follow it in the task list.';
  }

  @override
  String get backupJobs => 'Backup jobs';

  @override
  String get backupJobsUnreadable => 'Backup jobs could not be read. Reading them needs Sys.Audit on /.';

  @override
  String get backupLastRun => 'Last run';

  @override
  String backupLastTaskFailed(String when) {
    return 'backup failed $when';
  }

  @override
  String backupLatestArchive(String when, String storage) {
    return 'Latest $when on $storage';
  }

  @override
  String get backupManagement => 'Backup management';

  @override
  String get backupManagementHint => 'Jobs, schedules, retention, archives';

  @override
  String get backupModeSnapshot => 'Snapshot';

  @override
  String get backupModeStop => 'Stop';

  @override
  String get backupModeSuspend => 'Suspend';

  @override
  String get backupNextRun => 'Next run';

  @override
  String backupNextRuns(String times) {
    return 'Next: $times';
  }

  @override
  String get backupNoArchiveFound => 'No archive found';

  @override
  String get backupNoJobs => 'No backup jobs yet. Without a job, Proxmox backs up nothing automatically.';

  @override
  String get backupNoProblems => 'No backup problems found.';

  @override
  String get backupNoStorage => 'No backup storage is available on this node.';

  @override
  String get backupNoTargets => 'No storage for backups found.';

  @override
  String backupOnNode(String node) {
    return 'only on $node';
  }

  @override
  String get backupPickAtLeastOne => 'Pick at least one instance.';

  @override
  String get backupPickGuest => 'Back up which instance?';

  @override
  String backupPool(String pool) {
    return 'Pool $pool';
  }

  @override
  String get backupPoolName => 'Pool name';

  @override
  String get backupProblemsOnly => 'Problems';

  @override
  String get backupRecentRuns => 'Recent backup tasks';

  @override
  String backupRunNodes(String nodes) {
    return 'Nodes: $nodes';
  }

  @override
  String get backupRunNow => 'Run now';

  @override
  String get backupRunNowBody => 'Starts the job once with its saved settings. The schedule stays unchanged.';

  @override
  String backupRunNowTitle(String name) {
    return 'Run „$name“ now?';
  }

  @override
  String backupSchedule(String schedule, String storage) {
    return 'Schedule $schedule · to $storage';
  }

  @override
  String get backupScheduleCustom => 'Schedule (Proxmox format)';

  @override
  String get backupScheduleHelp => 'e.g. 03:00 · mon..fri 22:30 · sat,sun 04:00';

  @override
  String get backupScheduleLabel => 'Schedule';

  @override
  String get backupSchedulePreviewUnavailable => 'No preview for this schedule – Proxmox checks it when saving.';

  @override
  String backupScheduleZone(String zone) {
    return 'Proxmox runs it in the server time zone ($zone); times above are shown in your device time.';
  }

  @override
  String get backupSelectAll => 'All';

  @override
  String get backupSelectInclude => 'Selected';

  @override
  String get backupSelectPool => 'Pool';

  @override
  String get backupSelection => 'Instances';

  @override
  String backupStarted(String name) {
    return 'Backup of $name started';
  }

  @override
  String get backupStatusExplained =>
      '“Current” means a recent archive exists. Whether it can be restored is only confirmed for archives Proxmox Backup Server verified. Failures are only assigned to an instance when the task belongs to it alone.';

  @override
  String get backupTabArchives => 'Archives';

  @override
  String get backupTabGuests => 'Instances';

  @override
  String get backupTabJobs => 'Jobs';

  @override
  String get backupTarget => 'Target storage';

  @override
  String get backupTargets => 'Backup targets';

  @override
  String get backupTimezone => 'Time zone';

  @override
  String backupTitle(String name) {
    return 'Back up $name';
  }

  @override
  String get backups => 'Backups';

  @override
  String balloonAboveMemory(int balloon) {
    return 'The minimum memory (ballooning, $balloon MiB) is larger than the new memory size. Lower it in the web interface first.';
  }

  @override
  String get bootCdFirst => 'CD/ISO first';

  @override
  String get bootCdFirstHint => 'Always boots the ISO; change it after installing';

  @override
  String get bootDiskFirst => 'Disk first';

  @override
  String get bootDiskFirstHint => 'Boots the installer only while the disk is empty';

  @override
  String get bootOrder => 'Boot order';

  @override
  String bridge(String bridge) {
    return 'Bridge $bridge';
  }

  @override
  String get bridgeLabel => 'Bridge';

  @override
  String get cancel => 'Cancel';

  @override
  String certChangedBody(String host) {
    return 'The certificate of $host differs from the one you trusted before. This happens after a certificate renewal – or during an attack. Only continue if you changed the certificate yourself.';
  }

  @override
  String get certChangedTitle => 'Certificate changed';

  @override
  String get certCompareHint => 'Compare the fingerprint with the Proxmox web interface: Node → System → Certificates.';

  @override
  String get certExpired => 'Expired';

  @override
  String get certFingerprint => 'SHA-256 fingerprint';

  @override
  String get certIssuer => 'Issuer';

  @override
  String get certReviewAction => 'Review certificate';

  @override
  String certReviewBody(String host) {
    return '$host uses a certificate that is not signed by a known authority. That is normal for Proxmox, which creates a self-signed certificate during installation.';
  }

  @override
  String get certReviewTitle => 'Trust this certificate?';

  @override
  String get certSelfSigned => 'Self-signed';

  @override
  String get certSubject => 'Issued to';

  @override
  String get certTrust => 'Trust and connect';

  @override
  String get certTrustNew => 'Trust new certificate';

  @override
  String get certType => 'Type';

  @override
  String get certValidUntil => 'Valid until';

  @override
  String get certificatePinned => 'Pinned – only exactly this certificate is accepted:';

  @override
  String get certificateSystemTrusted =>
      'Uses a certificate trusted by the system (e.g. Let\'s Encrypt). Nothing pinned.';

  @override
  String get certificatesEmpty => 'No servers added yet';

  @override
  String get certificatesIntro =>
      'Self-signed certificates are trusted on first use and pinned afterwards. If a server later presents a different certificate, GATGET Node refuses the connection and asks you.';

  @override
  String get certificatesSubtitle => 'Trusted server certificates';

  @override
  String get certificatesTitle => 'Certificates';

  @override
  String get checksum => 'Checksum';

  @override
  String get checksumHint =>
      'Proxmox verifies the file after the download and deletes it if the checksum does not match.';

  @override
  String get checksumOptional => 'Checksum (recommended)';

  @override
  String get chooseTemplate => 'Choose a template';

  @override
  String get clear => 'Clear';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get clone => 'Clone';

  @override
  String cloneDone(String name, int vmid) {
    return '$name ($vmid) created';
  }

  @override
  String get cloneHint => 'Create a full copy';

  @override
  String get cloneMode => 'Clone type';

  @override
  String cloneOf(String name) {
    return 'Clone $name';
  }

  @override
  String get cloneRunningHint =>
      'The instance is running. Containers can only be cloned while running if their storage supports snapshots.';

  @override
  String get cloneTemplateHint => 'Create an instance from this template';

  @override
  String cloneTitle(String name, int vmid) {
    return 'Clone $name to $vmid';
  }

  @override
  String get close => 'Close';

  @override
  String get commandInserted => 'Inserted. Press Enter to run it.';

  @override
  String get commandLabel => 'Label';

  @override
  String get commandNoSecrets => 'One line. Do not store passwords or tokens here; saved commands are not encrypted.';

  @override
  String get commandText => 'Command';

  @override
  String get configSaved => 'Configuration saved';

  @override
  String get configSavedRunning => 'Saved. Some changes may only apply after a restart.';

  @override
  String get configuration => 'Configuration';

  @override
  String get configurationHint => 'CPU, memory, disks, network';

  @override
  String get confirm => 'Confirm';

  @override
  String confirmActionTitle(String action, String name) {
    return '$action $name?';
  }

  @override
  String get confirmRebootBody => 'Services running on it will be briefly unavailable.';

  @override
  String get confirmShutdownBody => 'The guest system is asked to shut down cleanly. Its services will be unavailable.';

  @override
  String get confirmStopBody =>
      'The instance is switched off immediately, like pulling the plug. Unsaved data may be lost.';

  @override
  String get confirmSuspendBody =>
      'The VM is paused and keeps its memory. Services are unavailable until it is resumed.';

  @override
  String confirmTarget(String server, String node) {
    return 'Server: $server · Node: $node';
  }

  @override
  String get connect => 'Connect';

  @override
  String get console => 'Console';

  @override
  String containerCreated(String name) {
    return 'Container $name created';
  }

  @override
  String get containerTemplate => 'CT template';

  @override
  String get copied => 'Copied';

  @override
  String copiedValue(String value) {
    return 'Copied $value';
  }

  @override
  String get copy => 'Copy';

  @override
  String get cores => 'CPU cores';

  @override
  String coresCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count cores', one: '1 core');
    return '$_temp0';
  }

  @override
  String get cpu => 'CPU';

  @override
  String get cpuAndMemory => 'CPU & memory';

  @override
  String get cpuLastHour => 'CPU · last hour';

  @override
  String get create => 'Create';

  @override
  String get createBackup => 'Back up now';

  @override
  String createContainerTitle(int vmid, String name) {
    return 'Create CT $vmid ($name)';
  }

  @override
  String get createInstance => 'Create';

  @override
  String get createTaskHint =>
      'Proxmox runs the creation as a task. You can follow its progress and log; nothing is reported as done before Proxmox confirms it.';

  @override
  String createVmTitle(int vmid, String name) {
    return 'Create VM $vmid ($name)';
  }

  @override
  String get created => 'Created';

  @override
  String get credentialsIdentityChanged =>
      'Address, port, user or sign-in method changed: enter the credentials again. Saved credentials are only ever used for the target they were entered for.';

  @override
  String dataAsOf(String time) {
    return 'data from $time';
  }

  @override
  String dateAt(String date, String time) {
    return '$date, $time';
  }

  @override
  String get decrease => 'Decrease';

  @override
  String get delete => 'Delete';

  @override
  String get deleteCommandTitle => 'Delete this command?';

  @override
  String get deleteGuest => 'Delete';

  @override
  String get deleteGuestBackupsKept => 'Existing backups are kept.';

  @override
  String get deleteGuestBody => 'This cannot be undone.';

  @override
  String get deleteGuestDisks => 'All disks of this instance are deleted, including unreferenced ones.';

  @override
  String get deleteGuestHint => 'Removes the instance and its disks';

  @override
  String get deleteGuestJobs => 'It is removed from backup jobs, replication and HA.';

  @override
  String deleteGuestTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get deleteNeedsStop => 'Only stopped instances can be deleted. Shut it down first.';

  @override
  String get deleteNeedsStopShort => 'Stop the instance first';

  @override
  String get deletePermanently => 'Delete permanently';

  @override
  String get deleteServerBody =>
      'The connection and its saved credentials are removed from this device. Nothing changes on the server.';

  @override
  String deleteServerTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get deleteSnapshot => 'Delete snapshot';

  @override
  String get deleteSnapshotBody => 'You can no longer return to this state.';

  @override
  String get deleteSnapshotHint => 'The current state is not affected';

  @override
  String deleteSnapshotTitle(String snapshot) {
    return 'Delete snapshot $snapshot?';
  }

  @override
  String get demoBadge => 'Demo';

  @override
  String get demoServerSubtitle => 'Demo · simulated homelab';

  @override
  String get descriptionOptional => 'Description (optional)';

  @override
  String get diagnosticsClear => 'Clear log';

  @override
  String get diagnosticsClearConfirm => 'Delete all diagnostic entries on this device?';

  @override
  String get diagnosticsCleared => 'Log cleared';

  @override
  String get diagnosticsCopied => 'Report copied to the clipboard';

  @override
  String get diagnosticsCopy => 'Copy report';

  @override
  String get diagnosticsEmpty => 'No entries yet.';

  @override
  String diagnosticsErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errors',
      one: '1 error',
      zero: 'no errors',
    );
    return '$_temp0';
  }

  @override
  String diagnosticsEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count entries', one: '1 entry');
    return '$_temp0';
  }

  @override
  String get diagnosticsIntro =>
      'The app keeps a small log of connection, network and terminal events and of errors, on this device only. Nothing is sent automatically: you decide whether to share the report.';

  @override
  String get diagnosticsPreview => 'Newest entries';

  @override
  String get diagnosticsPrivacy =>
      'Sanitized before saving: no passwords, tokens, addresses, server, node or guest names, and no terminal input or output.';

  @override
  String get diagnosticsReportSubject => 'GATGET Node diagnostics';

  @override
  String get diagnosticsShare => 'Share report';

  @override
  String get diagnosticsSubtitle => 'Local error log for bug reports';

  @override
  String get diagnosticsTitle => 'Diagnostics';

  @override
  String get disabled => 'Disabled';

  @override
  String get disk => 'Disk';

  @override
  String diskResized(String disk) {
    return '$disk enlarged';
  }

  @override
  String get diskSize => 'Disk size (GiB)';

  @override
  String get diskUnknown => 'Unknown';

  @override
  String get disks => 'Disks';

  @override
  String get download => 'Download';

  @override
  String downloadDone(String file) {
    return '$file downloaded';
  }

  @override
  String get downloadHint => 'The node downloads the file directly onto a storage';

  @override
  String get downloadIso => 'Download ISO';

  @override
  String get downloadSecurityHint =>
      'Only HTTPS with certificate verification is used. Take URLs and checksums from the publisher\'s official site.';

  @override
  String get downloadTemplates => 'Download templates';

  @override
  String get downloadTitle => 'Download ISO / template';

  @override
  String get downloadUrl => 'HTTPS URL';

  @override
  String downloadingFile(String file) {
    return 'Download $file';
  }

  @override
  String durationDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(days, locale: localeName, other: '$days days', one: '1 day');
    return '$_temp0';
  }

  @override
  String durationDaysHours(int days, int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days $hours h',
      one: '1 day $hours h',
    );
    return '$_temp0';
  }

  @override
  String durationHours(int hours) {
    return '$hours h';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get edit => 'Edit';

  @override
  String get editCommandTitle => 'Edit command';

  @override
  String get editConfiguration => 'Edit configuration';

  @override
  String get editServer => 'Edit server';

  @override
  String get enabled => 'Enabled';

  @override
  String get errorApiTitle => 'Proxmox reported an error';

  @override
  String get errorAuthHint => 'Check the user name, token or password and the user\'s permissions.';

  @override
  String get errorAuthTitle => 'Sign-in failed';

  @override
  String get errorCertificateChangedHint =>
      'The server presents a different certificate than the pinned one. If you renewed it, review and trust the new certificate.';

  @override
  String get errorCertificateChangedTitle => 'Certificate has changed';

  @override
  String get errorCertificateHint => 'The server certificate is not trusted yet. Review its fingerprint to continue.';

  @override
  String get errorCertificateTitle => 'Untrusted certificate';

  @override
  String get errorConnectionHint =>
      'Check the address and whether this device is in the same network or VPN as the server.';

  @override
  String get errorConnectionTitle => 'Server not reachable';

  @override
  String get errorMissingSecretHint =>
      'The saved credentials are missing on this device. Edit the server and enter them again.';

  @override
  String get errorMissingSecretTitle => 'Credentials missing';

  @override
  String get errorPermissionHint => 'The user or token lacks the Proxmox permissions required for this action.';

  @override
  String get errorPermissionTitle => 'Permission denied';

  @override
  String get errorProtocolHint => 'The server sent an unexpected response. Is this a Proxmox VE server?';

  @override
  String get errorProtocolTitle => 'Unexpected response';

  @override
  String get errorTimeoutTitle => 'Connection timed out';

  @override
  String get errorUnknownTitle => 'Something went wrong';

  @override
  String get favoriteMissing => 'Not found on this server';

  @override
  String get favorites => 'Favorites';

  @override
  String get favoritesEmpty => 'Mark instances with the star to see them here.';

  @override
  String get fileName => 'File name';

  @override
  String get filterAll => 'All';

  @override
  String get filterRunning => 'Running';

  @override
  String get filterStopped => 'Stopped';

  @override
  String get firewall => 'Firewall';

  @override
  String get firewallHint => 'Apply the Proxmox firewall rules to this interface';

  @override
  String get firmware => 'Firmware';

  @override
  String get forget => 'Forget';

  @override
  String get forgetCertificateBody => 'On the next connection you will be asked to review the certificate again.';

  @override
  String get forgetCertificateTitle => 'Forget certificate?';

  @override
  String fragmentation(String value) {
    return 'Fragmentation $value';
  }

  @override
  String freeOf(String free, String total) {
    return '$free free of $total';
  }

  @override
  String freeRam(String free) {
    return '$free RAM free';
  }

  @override
  String get fromUrlTab => 'From URL';

  @override
  String get fullClone => 'Full';

  @override
  String get fullCloneHint => 'Independent copy of all disks; needs the full disk space.';

  @override
  String get gatewayOptional => 'Gateway (optional)';

  @override
  String get general => 'General';

  @override
  String growDisk(String disk) {
    return 'Grow $disk';
  }

  @override
  String get growDiskAction => 'Grow disk';

  @override
  String get guestAgent => 'QEMU guest agent';

  @override
  String get guestAgentHint => 'Enable if you install qemu-guest-agent in the VM';

  @override
  String guestDeleted(String name) {
    return '$name deleted';
  }

  @override
  String get hapticsHint => 'Short vibrations on actions and confirmations';

  @override
  String get hapticsTitle => 'Haptic feedback';

  @override
  String get hardware => 'Hardware';

  @override
  String get healthCritical => 'Critical';

  @override
  String get healthGood => 'Good';

  @override
  String get healthUnknown => 'Unknown';

  @override
  String get healthWarning => 'Warning';

  @override
  String get healthy => 'Healthy';

  @override
  String get hidePassword => 'Hide';

  @override
  String get historyAverage => 'Average';

  @override
  String historyClusterSource(String step) {
    return 'Proxmox RRD data of all online nodes, averaged per $step.';
  }

  @override
  String get historyCpu => 'CPU usage';

  @override
  String get historyDay => 'Day';

  @override
  String get historyHour => 'Hour';

  @override
  String get historyIn => 'In';

  @override
  String get historyLatest => 'Latest';

  @override
  String get historyMemory => 'Memory usage';

  @override
  String historyMemoryOf(String used, String total) {
    return '$used of $total';
  }

  @override
  String get historyMonth => 'Month';

  @override
  String get historyNetwork => 'Network traffic';

  @override
  String get historyNoData => 'Proxmox has no data for this period yet.';

  @override
  String get historyOpen => 'Open history';

  @override
  String get historyOut => 'Out';

  @override
  String get historyPeak => 'Peak';

  @override
  String historySource(String node, String step) {
    return 'Proxmox RRD data of $node, averaged per $step.';
  }

  @override
  String get historyTitle => 'History';

  @override
  String get historyWeek => 'Week';

  @override
  String get historyYear => 'Year';

  @override
  String get hostname => 'Hostname';

  @override
  String get hostnameHint => 'e.g. web-01';

  @override
  String get ifaceBond => 'Bond';

  @override
  String get ifaceBridge => 'Bridge';

  @override
  String get ifaceBridgeVlanAware => 'Bridge, VLAN-aware';

  @override
  String ifaceGateway(String address) {
    return 'gateway $address';
  }

  @override
  String get ifaceInactive => 'Inactive';

  @override
  String ifaceOn(String device) {
    return 'on $device';
  }

  @override
  String get ifacePending => 'Pending';

  @override
  String get ifacePort => 'Network port';

  @override
  String ifacePorts(String ports) {
    return 'ports $ports';
  }

  @override
  String get ifaceThisApp => 'This app';

  @override
  String ifaceVlan(String id) {
    return 'VLAN $id';
  }

  @override
  String get inactive => 'Inactive';

  @override
  String get includeRam => 'Include RAM';

  @override
  String get includeRamHint => 'Saves the running state; takes longer and needs space for the RAM';

  @override
  String get increase => 'Increase';

  @override
  String get instance => 'Instance';

  @override
  String instanceNotFound(int vmid) {
    return 'Instance $vmid not found';
  }

  @override
  String get instances => 'Instances';

  @override
  String interfaceRemoved(String key) {
    return '$key removed';
  }

  @override
  String interfaceSaved(String key) {
    return '$key saved';
  }

  @override
  String get invalidNumber => 'Invalid number';

  @override
  String ioWait(String value) {
    return 'IO wait $value';
  }

  @override
  String get ipAddressCidr => 'Address/prefix';

  @override
  String ipNone(String family) {
    return 'no $family';
  }

  @override
  String get ipOff => 'Off';

  @override
  String get ipStatic => 'Static';

  @override
  String get isoImage => 'ISO image';

  @override
  String get jobRunNotFound => 'No run found';

  @override
  String get jobRunUnknown => 'Not assignable';

  @override
  String get jobRunUnknownHint =>
      'The last run is only shown when it can be assigned to this job without doubt (daily or weekly schedules).';

  @override
  String get keepDaily => 'Daily';

  @override
  String get keepHourly => 'Hourly';

  @override
  String get keepLast => 'Last';

  @override
  String get keepMonthly => 'Monthly';

  @override
  String get keepSecretHint => 'Leave empty to keep the saved value';

  @override
  String get keepWeekly => 'Weekly';

  @override
  String get keepYearly => 'Yearly';

  @override
  String get languageSystem => 'System language';

  @override
  String get languageTitle => 'Language';

  @override
  String lastBackupAt(String time) {
    return 'Last backup: $time';
  }

  @override
  String get legalese => '© GATGET contributors · Apache License 2.0';

  @override
  String get licenses => 'Open-source licenses';

  @override
  String get linkedClone => 'Linked';

  @override
  String get linkedCloneHint => 'Shares the template disks; fast and small, but the template must stay.';

  @override
  String get linkedCloneOnlyTemplates => 'Linked clones are only possible from templates.';

  @override
  String get load => 'Load';

  @override
  String loadAverage(String values) {
    return 'Load $values';
  }

  @override
  String get loadFailed => 'Could not load data from the server.';

  @override
  String get lockAfterTitle => 'Lock after';

  @override
  String get lockFailed => 'Not unlocked. Please try again.';

  @override
  String get lockImmediately => 'Immediately';

  @override
  String get lockReason => 'Unlock GATGET Node';

  @override
  String get lockReasonDisable => 'Confirm to turn off the app lock';

  @override
  String get lockReasonEnable => 'Confirm to turn on the app lock';

  @override
  String get lockSubtitle => 'Unlock with fingerprint, face or device PIN.';

  @override
  String get lockTitle => 'GATGET Node is locked';

  @override
  String get lockUnlock => 'Unlock';

  @override
  String locked(String lock) {
    return 'Locked: $lock';
  }

  @override
  String lockedAs(String lock) {
    return 'locked: $lock';
  }

  @override
  String get login => 'Sign in';

  @override
  String loginTitle(String name) {
    return 'Sign in to $name';
  }

  @override
  String get lxcNetLiveHint => 'Network changes of running containers apply immediately.';

  @override
  String get lxcSnapshotHint =>
      'Container snapshots need storage with snapshot support (e.g. ZFS, LVM-thin, Ceph). Snapshots do not replace backups.';

  @override
  String get machine => 'Machine type';

  @override
  String get manageServers => 'Manage servers';

  @override
  String get memory => 'Memory';

  @override
  String minutesLong(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count minutes', one: '1 minute');
    return '$_temp0';
  }

  @override
  String missingPrivilege(String privilege) {
    return 'Your account lacks the permission $privilege.';
  }

  @override
  String get mode => 'Mode';

  @override
  String get more => 'More';

  @override
  String get moveUp => 'Move up';

  @override
  String get name => 'Name';

  @override
  String get navInstances => 'Instances';

  @override
  String get navOverview => 'Overview';

  @override
  String get navSettings => 'Settings';

  @override
  String get navStorage => 'Storage';

  @override
  String get navTerminal => 'Terminal';

  @override
  String get nesting => 'Nesting';

  @override
  String get nestingHint => 'Needed by current systemd distributions and for Docker inside the container';

  @override
  String get netChangeRunningHint => 'The guest is running. Changing the network can interrupt your connection to it.';

  @override
  String get network => 'Network';

  @override
  String get networkDevices => 'Network devices';

  @override
  String networkSemantics(String down, String up) {
    return 'Network: download $down, upload $up';
  }

  @override
  String get newContainer => 'New container';

  @override
  String get newContainerHint => 'Lightweight Linux container (LXC)';

  @override
  String newSize(String size) {
    return 'New size: $size';
  }

  @override
  String get newVm => 'New virtual machine';

  @override
  String get newVmHint => 'Full VM (QEMU/KVM) from an ISO image';

  @override
  String get newVmid => 'New ID (VMID)';

  @override
  String get next => 'Next';

  @override
  String get no => 'No';

  @override
  String get noAlerts => 'No problems detected';

  @override
  String get noBackups => 'No backups of this instance yet';

  @override
  String get noBackupsYet => 'No backups found';

  @override
  String get noBridges => 'No network bridge found on this node.';

  @override
  String get noDisks => 'No resizable disks';

  @override
  String get noInstances => 'No instances on this server yet';

  @override
  String get noMatches => 'No instances match the filter';

  @override
  String get noMedium => 'No medium';

  @override
  String get noMediumHint => 'Attach an ISO later or boot from the network';

  @override
  String get noNetworkDevices => 'No network devices';

  @override
  String get noOnlineNode => 'No node is online.';

  @override
  String get noOnlineNodes => 'No node is online';

  @override
  String get noServer => 'No server';

  @override
  String get noServerHint => 'Add your Proxmox VE server or try the demo.';

  @override
  String get noSnapshots => 'No snapshots yet.';

  @override
  String noStorageFor(String content) {
    return 'No active storage accepts \"$content\" on this node.';
  }

  @override
  String get noStorages => 'No storage found';

  @override
  String get noTasks => 'No recent tasks';

  @override
  String get noTemplates => 'No container templates on this node yet.';

  @override
  String get node => 'Node';

  @override
  String get nodeActions => 'Actions';

  @override
  String get nodeConnectionLost => 'This app loses its connection until the node is back.';

  @override
  String get nodeCpuModel => 'Processor';

  @override
  String get nodeDisks => 'Disks and ZFS';

  @override
  String nodeFailedTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count failed tasks in 7 days',
      one: '1 failed task in 7 days',
    );
    return '$_temp0';
  }

  @override
  String get nodeKernel => 'Kernel';

  @override
  String get nodeNeedsPowerOn =>
      'The node does not start again on its own (only via power button, Wake-on-LAN or IPMI).';

  @override
  String get nodeNetwork => 'Network interfaces';

  @override
  String get nodeNetworkReadOnly =>
      'Read-only. Changes to the network – especially the interface this app connects through – can cut the connection to the server; make them in the Proxmox web interface with console access at hand.';

  @override
  String get nodeNoDiskData => 'No disk data reported.';

  @override
  String get nodeNoInterfaces => 'No interfaces reported.';

  @override
  String get nodeNoUpdates => 'No updates available.';

  @override
  String get nodeOffline => 'Offline';

  @override
  String get nodePveVersion => 'Proxmox VE';

  @override
  String get nodeReboot => 'Reboot node';

  @override
  String get nodeRebootBody =>
      'Proxmox shuts down the running instances (as configured), restarts the host and starts instances marked “start at boot”. Type the node name to confirm.';

  @override
  String get nodeRebootHint => 'Restarts the host and every running instance on it.';

  @override
  String nodeRebootRequested(String node) {
    return 'Reboot of $node requested';
  }

  @override
  String nodeRebootTitle(String node) {
    return 'Reboot $node?';
  }

  @override
  String get nodeRootFs => 'Root disk';

  @override
  String nodeRunningGuests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count running instances are shut down',
      one: '1 running instance is shut down',
      zero: 'No running instances',
    );
    return '$_temp0';
  }

  @override
  String get nodeSectionUnavailable => 'Not available right now.';

  @override
  String get nodeShell => 'Node shell';

  @override
  String get nodeShutdown => 'Shut down node';

  @override
  String get nodeShutdownBody =>
      'Proxmox shuts down the running instances and powers the host off. Type the node name to confirm.';

  @override
  String get nodeShutdownHint => 'Powers the host off. Someone has to switch it on again.';

  @override
  String nodeShutdownRequested(String node) {
    return 'Shutdown of $node requested';
  }

  @override
  String nodeShutdownTitle(String node) {
    return 'Shut down $node?';
  }

  @override
  String nodeSockets(int count) {
    return '$count sockets';
  }

  @override
  String get nodeSystem => 'System';

  @override
  String get nodeTasks => 'Tasks on this node';

  @override
  String get nodeUpdates => 'System updates';

  @override
  String nodeUpdatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count updates available',
      one: '1 update available',
    );
    return '$_temp0';
  }

  @override
  String get nodeUpdatesReadOnly =>
      'From the node’s last package list refresh. Installing updates is left to the web interface or the shell.';

  @override
  String get nodes => 'Nodes';

  @override
  String get notes => 'Notes';

  @override
  String get notesEdit => 'Edit notes';

  @override
  String get notesEmpty => 'No notes yet.';

  @override
  String get notesHint => 'What runs here, how to reach it, what to watch out for …';

  @override
  String get notesSaved => 'Notes saved';

  @override
  String get online => 'Online';

  @override
  String get openInBrowser => 'Open in browser';

  @override
  String get openInBrowserHint => 'Proxmox web interface';

  @override
  String get openInBrowserVmHint => 'Graphical console (noVNC) in the Proxmox web interface';

  @override
  String get operatingSystem => 'Operating system';

  @override
  String get optional => 'Optional';

  @override
  String get os => 'Operating system';

  @override
  String get osOther => 'Other';

  @override
  String get osUnmanaged => 'Unmanaged';

  @override
  String get outcomeFailed => 'Failed';

  @override
  String get outcomeOk => 'Successful';

  @override
  String get outcomeRunning => 'Running';

  @override
  String get outcomeUnknown => 'Unknown';

  @override
  String get outcomeWarning => 'With warnings';

  @override
  String get password => 'Password';

  @override
  String get passwordOrKeyRequired => 'Set a password or at least one SSH key.';

  @override
  String get passwordRequired => 'Please enter the password';

  @override
  String get paste => 'Paste';

  @override
  String get pasteMultilineBody => 'Each line break can run a command right away. Check the text before you paste it.';

  @override
  String pasteMultilineTitle(int count) {
    return 'Paste $count lines?';
  }

  @override
  String get pendingBackup => 'Backing up …';

  @override
  String get pendingClone => 'Cloning…';

  @override
  String get pendingDelete => 'Deleting…';

  @override
  String get pendingGeneric => 'Working …';

  @override
  String get pendingReboot => 'Rebooting …';

  @override
  String pendingRestart(String keys) {
    return 'Waiting for a restart to apply: $keys';
  }

  @override
  String get pendingRestore => 'Restoring…';

  @override
  String get pendingResume => 'Resuming …';

  @override
  String get pendingShutdown => 'Shutting down …';

  @override
  String get pendingStart => 'Starting …';

  @override
  String get pendingStop => 'Stopping …';

  @override
  String get pendingSuspend => 'Pausing …';

  @override
  String get period24Hours => '24 hours';

  @override
  String get period30Days => '30 days';

  @override
  String get period7Days => '7 days';

  @override
  String get permissionUnknownNote => 'Your permissions could not be checked. Proxmox decides when the action runs.';

  @override
  String get physicalDisks => 'Physical disks';

  @override
  String get pressBackAgainToExit => 'Press back again to exit';

  @override
  String get privacyPoint1 => 'No telemetry, no analytics, no ads, no trackers.';

  @override
  String get privacyPoint2 =>
      'The app only talks to the Proxmox servers you add. There is no GATGET cloud and no account.';

  @override
  String get privacyPoint3 =>
      'Token secrets and passwords are stored encrypted in the Android Keystore or iOS Keychain and are excluded from backups.';

  @override
  String get privacyPoint4 => 'The complete source code is public and can be audited by anyone.';

  @override
  String get privacyPoint5 =>
      'Only if you turn it on, the update check asks GitHub for the latest release, without an account. The diagnostics log stays on the device until you share it.';

  @override
  String get privacySubtitle => 'No telemetry, no cloud';

  @override
  String get privacyTitle => 'Privacy';

  @override
  String get privileged => 'Privileged';

  @override
  String get privilegedNeedsSysModify => 'Privileged containers need the permission Sys.Modify on /.';

  @override
  String get privilegedWarning =>
      'Privileged containers can endanger the host if compromised. Only use them when you need to.';

  @override
  String get pruneChanged =>
      'The archive list changed since the preview. Nothing was deleted – check the preview again.';

  @override
  String get pruneConfirmBody =>
      'Exactly the archives from the preview are deleted permanently. If the list changed in the meantime, nothing is deleted. Type the number of archives to confirm.';

  @override
  String pruneConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remove $count archives?',
      one: 'Remove 1 archive?',
    );
    return '$_temp0';
  }

  @override
  String pruneDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archives removed',
      one: '1 archive removed',
    );
    return '$_temp0';
  }

  @override
  String get pruneExplained =>
      'Preview only: nothing is deleted until you confirm. Protected archives are never removed.';

  @override
  String get pruneKeep => 'Kept';

  @override
  String get prunePickStorage => 'Pick a storage to preview a clean-up.';

  @override
  String get prunePreview => 'Clean up';

  @override
  String get pruneRemove => 'Would be removed';

  @override
  String pruneRun(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remove $count archives',
      one: 'Remove 1 archive',
      zero: 'Nothing to remove',
    );
    return '$_temp0';
  }

  @override
  String pruneSummary(int remove, int keep) {
    return 'Would remove $remove · keep $keep';
  }

  @override
  String get pruneUntouched => 'Not touched (name not in vzdump format)';

  @override
  String get quietCauseConsoleGetty =>
      'If Enter does not help: console mode “console” needs a login service (getty) on /dev/console inside the container.';

  @override
  String get quietCauseConsoleOff => 'The console device of the container is disabled (console: 0).';

  @override
  String get quietCauseLoginPrompt =>
      'A login prompt printed before you connected is not shown again. Press Enter to display it.';

  @override
  String get quietCauseNoTty =>
      'The container has no terminals (tty: 0). Set tty to at least 1 or use console mode “shell”.';

  @override
  String get quietCauseNotConfirmed =>
      'The server has not confirmed the console login yet. This points to the connection, not the container. Try reconnecting.';

  @override
  String get quietCauseShell =>
      'Console mode “shell” normally shows a prompt right away. The shell may be busy or waiting for input.';

  @override
  String get quietCauseTtyGetty =>
      'If Enter does not help: console mode “tty” needs a login service (getty) on tty1 inside the container. Some minimal templates have none.';

  @override
  String quietConsoleSettings(String mode, int tty, int console) {
    return 'Console mode: $mode · tty: $tty · console: $console';
  }

  @override
  String get ram => 'RAM';

  @override
  String get ramLastHour => 'RAM · last hour';

  @override
  String get recentActivity => 'Recent activity';

  @override
  String get refresh => 'Refresh';

  @override
  String get refreshHint => 'How often open screens update';

  @override
  String get refreshOff => 'Off';

  @override
  String get refreshTitle => 'Auto refresh';

  @override
  String get rememberPassword => 'Remember password';

  @override
  String get rememberPasswordHint => 'Stored encrypted on this device. Tip: API tokens are the safer choice.';

  @override
  String get remove => 'Remove';

  @override
  String get removeFavorite => 'Remove from favorites';

  @override
  String get removeInterfaceBody => 'The guest loses this network connection immediately or after the next restart.';

  @override
  String removeInterfaceTitle(String key) {
    return 'Remove $key?';
  }

  @override
  String get repeatPassword => 'Repeat password';

  @override
  String get required => 'Required';

  @override
  String resizeDiskTitle(String disk, String name) {
    return 'Grow $disk of $name';
  }

  @override
  String get resizeLxcHint =>
      'Disks can only grow, never shrink. Proxmox enlarges the container file system automatically.';

  @override
  String get resizeVmHint =>
      'Disks can only grow, never shrink. Afterwards, enlarge the partition and file system inside the VM.';

  @override
  String get resources => 'Resources';

  @override
  String get restore => 'Restore';

  @override
  String get restoreAsNew => 'New instance';

  @override
  String get restoreBackup => 'Restore backup';

  @override
  String restoreDone(int vmid) {
    return 'Backup restored to $vmid';
  }

  @override
  String get restoreFromArchiveHint => 'Choose target and options on the next page.';

  @override
  String get restoreNeedsGuest => 'The instance no longer exists. Restore it from the Proxmox web interface.';

  @override
  String get restoreNeedsStop => 'The instance must be stopped before it can be replaced.';

  @override
  String get restoreOverwriteAction => 'Replace with backup';

  @override
  String restoreOverwriteBody(String date) {
    return 'The current state is replaced by the backup from $date. This cannot be undone.';
  }

  @override
  String restoreOverwriteTitle(String name) {
    return 'Replace $name?';
  }

  @override
  String get restoreReplace => 'Replace';

  @override
  String restoreReplaceHint(String code) {
    return '$code is overwritten with the backup. Its current disks are deleted.';
  }

  @override
  String get restoreTarget => 'Restore as';

  @override
  String restoreTitle(int vmid) {
    return 'Restore backup to $vmid';
  }

  @override
  String get retention => 'Retention';

  @override
  String get retentionEmpty => 'Set at least one value or choose “Keep all”.';

  @override
  String get retentionFromStorage => 'Storage settings';

  @override
  String get retentionHint => 'Retention rules decide which older archives Proxmox removes after each run.';

  @override
  String get retentionKeepAll => 'Keep all';

  @override
  String get retentionOwn => 'Own retention for this job';

  @override
  String get retry => 'Try again';

  @override
  String get rollback => 'Roll back';

  @override
  String get rollbackBody =>
      'All changes made since this snapshot are lost. A running guest is stopped for the rollback.';

  @override
  String rollbackDone(String snapshot) {
    return 'Rolled back to $snapshot';
  }

  @override
  String get rollbackHint => 'Return to this state';

  @override
  String rollbackTitle(String name, String snapshot) {
    return 'Roll back $name to $snapshot?';
  }

  @override
  String get rootDisk => 'Root disk storage';

  @override
  String get rootPassword => 'Root password';

  @override
  String runningCount(int count) {
    return '$count running';
  }

  @override
  String get sameStorage => 'Same storage as the source';

  @override
  String get save => 'Save';

  @override
  String get saveAndTest => 'Test & save';

  @override
  String get saveChanges => 'Save changes';

  @override
  String saveConfigTitle(String name) {
    return 'Save configuration of $name';
  }

  @override
  String saveInterfaceTitle(String key, String name) {
    return 'Save $key of $name';
  }

  @override
  String get savedCommands => 'Saved commands';

  @override
  String get savedCommandsEmpty => 'No saved commands yet.';

  @override
  String get savedCommandsHint => 'A command is only typed in, never run. Check it and press Enter yourself.';

  @override
  String get schedulePresetDaily => 'Daily 03:00';

  @override
  String get schedulePresetSixHours => 'Every 6 h';

  @override
  String get schedulePresetWeekdays => 'Mon–Fri 03:00';

  @override
  String get schedulePresetWeekly => 'Sundays 03:00';

  @override
  String get seabiosHint => 'Classic BIOS; works with almost every OS';

  @override
  String get searchInstances => 'Search name, ID or tag';

  @override
  String get searchTemplates => 'Search templates';

  @override
  String secondsShort(int seconds) {
    return '$seconds s';
  }

  @override
  String get secretRequired => 'Please enter the token secret';

  @override
  String get secretsStoredLocally =>
      'Credentials are stored encrypted on this device only and are sent exclusively to this server.';

  @override
  String serverAdded(String name) {
    return '$name added';
  }

  @override
  String get serverChangedAbort => 'The active server changed. Nothing was done.';

  @override
  String get serverNameHelper => 'Optional – defaults to the cluster or node name';

  @override
  String get serverNameLabel => 'Display name';

  @override
  String get serverSaved => 'Server saved';

  @override
  String get serversTitle => 'Servers';

  @override
  String get sessionConnecting => 'Connecting …';

  @override
  String sessionConnectingTo(String name) {
    return 'Connecting to $name …';
  }

  @override
  String get sessionLoginRequired => 'Sign-in required';

  @override
  String get sessionOffline => 'Not connected';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsData => 'Data';

  @override
  String get settingsSecurity => 'Security';

  @override
  String get settingsServers => 'Servers';

  @override
  String get sharedStorage => 'Shared storage';

  @override
  String get showAll => 'Show all';

  @override
  String get showInstances => 'Show instances';

  @override
  String get showLess => 'Show less';

  @override
  String get showMore => 'Show more';

  @override
  String get showPassword => 'Show';

  @override
  String get size => 'Size';

  @override
  String get snapshotBase => 'current base';

  @override
  String snapshotCreateTitle(String snapshot, String name) {
    return 'Snapshot $snapshot of $name';
  }

  @override
  String snapshotCreated(String snapshot) {
    return 'Snapshot $snapshot created';
  }

  @override
  String snapshotDeleted(String snapshot) {
    return 'Snapshot $snapshot deleted';
  }

  @override
  String get snapshots => 'Snapshots';

  @override
  String get sockets => 'CPU sockets';

  @override
  String get socketsHint => 'Usually 1';

  @override
  String get sortBy => 'Sort';

  @override
  String get sortCpu => 'CPU usage';

  @override
  String get sortFavorites => 'Sort favorites';

  @override
  String get sortFavoritesHint => 'Drag the handle or use the arrow to move an entry.';

  @override
  String get sortId => 'ID';

  @override
  String get sortMemory => 'Memory usage';

  @override
  String get sortName => 'Name';

  @override
  String get sourceCode => 'Source code';

  @override
  String get sourceCodeHint => 'GitHub · Apache-2.0';

  @override
  String get spaceFull => 'Almost full';

  @override
  String get spaceMayNotFit => 'Next run may not fit';

  @override
  String get spaceNearlyFull => 'Getting full';

  @override
  String get sshAddHost => 'Add SSH host';

  @override
  String get sshAddHostHint => 'Direct SSH with password or key';

  @override
  String get sshAuthFailedHint => 'The server rejected the user name, password or key.';

  @override
  String get sshAuthentication => 'Sign-in';

  @override
  String get sshConnect => 'Connect';

  @override
  String get sshConnection => 'Connection';

  @override
  String get sshConnectionHint =>
      'Check host name, port and network. SSH must be reachable from this phone (e.g. via VPN).';

  @override
  String get sshDeleteHostBody => 'The stored password, key and pinned host key are removed from this device.';

  @override
  String sshDeleteHostTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get sshDemoOnlyHint => 'Your own SSH hosts are available once you switch to a real server.';

  @override
  String get sshDemoOnlyTitle => 'Demo mode: simulated host only';

  @override
  String get sshDisplayName => 'Display name';

  @override
  String get sshEditHost => 'Edit SSH host';

  @override
  String get sshForgetHostKey => 'Forget host key';

  @override
  String get sshForgetHostKeyBody =>
      'Only do this if you know why the key changed, e.g. after reinstalling the server. You will confirm the new key on the next connection.';

  @override
  String get sshForgetHostKeyTitle => 'Forget the host key?';

  @override
  String get sshHostAddress => 'Host name or IP address';

  @override
  String get sshHostKey => 'Host key';

  @override
  String sshHostKeyMismatchHint(String fingerprint) {
    return 'The server presented a different key ($fingerprint) than the one you confirmed. This can mean an attack. The connection was blocked. If you reinstalled the server, forget the old key in the host settings.';
  }

  @override
  String get sshHostKeyMismatchTitle => 'Host key has changed';

  @override
  String get sshHostKeyNotPinned => 'Not known yet. You confirm it on the first connection.';

  @override
  String get sshHostKeyRejectedHint => 'The connection was not opened.';

  @override
  String get sshHostKeyRejectedTitle => 'Host key not confirmed';

  @override
  String get sshHostKeyUnknown => 'host key not confirmed yet';

  @override
  String get sshHostSaved => 'SSH host saved';

  @override
  String get sshKeyInvalid => 'Key cannot be read';

  @override
  String get sshKeyInvalidHint => 'Check the private key and its passphrase in the host settings.';

  @override
  String sshNewHostKeyBody(String address) {
    return 'This is the first connection to $address. The server presents this key:';
  }

  @override
  String get sshNewHostKeyHint =>
      'Compare it with the output of \"ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub\" on the server. It is remembered and checked on every connection.';

  @override
  String get sshNewHostKeyTitle => 'Unknown host key';

  @override
  String get sshPassphrase => 'Passphrase';

  @override
  String sshPassphraseFor(String name) {
    return 'Passphrase for the key of $name';
  }

  @override
  String get sshPassphraseHint => 'Only for encrypted keys. Leave empty to be asked when connecting.';

  @override
  String get sshPassphraseNeeded => 'This key needs its passphrase';

  @override
  String sshPasswordFor(String address) {
    return 'Password for $address';
  }

  @override
  String get sshPort => 'Port';

  @override
  String get sshPrivateKey => 'Private key';

  @override
  String get sshPrivateKeyHint => 'Paste the key in OpenSSH or PEM format (Ed25519, ECDSA or RSA).';

  @override
  String get sshPublicKeys => 'SSH public keys (optional)';

  @override
  String get sshPublicKeysHint => 'One key per line, e.g. ssh-ed25519 AAAA…';

  @override
  String get sshRememberPassword => 'Remember password';

  @override
  String get sshRememberPasswordHint => 'Otherwise you are asked on every connection.';

  @override
  String get sshSecretKeep => 'Stored. Leave empty to keep it.';

  @override
  String get sshSecretsStored => 'Passwords and keys are kept only in the encrypted device keystore.';

  @override
  String get sshTrustAndConnect => 'Trust and connect';

  @override
  String get stageCertificate => 'Checking certificate …';

  @override
  String get stageFinishing => 'Finishing …';

  @override
  String get stageLogin => 'Signing in …';

  @override
  String get staleData => 'Showing the last known data; it may be outdated.';

  @override
  String staleDataSince(String time) {
    return 'Last known data from $time; it may be outdated.';
  }

  @override
  String get startAfterCreate => 'Start after creation';

  @override
  String get startAfterRestore => 'Start after restore';

  @override
  String get startBackup => 'Start backup';

  @override
  String get startDownload => 'Start download';

  @override
  String get startOnBoot => 'Start at boot';

  @override
  String get startOnBootHint => 'Start automatically when the node boots';

  @override
  String get statePaused => 'Paused';

  @override
  String get stateRunning => 'Running';

  @override
  String get stateStopped => 'Stopped';

  @override
  String get stateUnknown => 'Unknown';

  @override
  String get stepAccess => 'Access';

  @override
  String get stepConfirm => 'Confirm';

  @override
  String get stepGeneral => 'General';

  @override
  String get stepMedium => 'Installation medium';

  @override
  String get stepNetwork => 'Network';

  @override
  String stepOf(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get stepResources => 'Resources';

  @override
  String get stepSystem => 'System';

  @override
  String get stepTemplate => 'Template';

  @override
  String stoppedCount(int count) {
    return '$count stopped';
  }

  @override
  String get storage => 'Storage';

  @override
  String storageFree(String free, String total) {
    return '$free free of $total';
  }

  @override
  String get storageFromBackup => 'Storage as in the backup';

  @override
  String storageLocalKind(String type) {
    return 'Storage ($type)';
  }

  @override
  String get storageLocations => 'Storage locations';

  @override
  String get storagePbs => 'Proxmox Backup Server';

  @override
  String get storageShared => 'shared';

  @override
  String get storageTypeDir => 'Directory';

  @override
  String get swap => 'Swap';

  @override
  String get switchServer => 'Switch server';

  @override
  String get takeSnapshot => 'Take snapshot';

  @override
  String takeSnapshotOf(String name) {
    return 'Snapshot of $name';
  }

  @override
  String get tapBackupToRestore => 'Tap a backup to restore it.';

  @override
  String get targetStorage => 'Target storage';

  @override
  String get taskAptUpdate => 'Update package lists';

  @override
  String get taskBackup => 'Backup';

  @override
  String get taskClone => 'Clone';

  @override
  String get taskConsole => 'Console';

  @override
  String get taskContinuesInBackground => 'The task keeps running on the server if you close this.';

  @override
  String get taskCreate => 'Create';

  @override
  String get taskDestroy => 'Delete';

  @override
  String get taskEndedUnknown => 'Ended without a result – check the log';

  @override
  String taskFailed(String title, String exit) {
    return '$title failed: $exit';
  }

  @override
  String taskFailedStatus(String status) {
    return 'Failed: $status';
  }

  @override
  String taskFailedTitle(String title) {
    return '$title failed';
  }

  @override
  String get taskLog => 'Task log';

  @override
  String get taskLogEmpty => 'No log output yet.';

  @override
  String get taskMigrate => 'Migrate';

  @override
  String get taskOk => 'Completed successfully';

  @override
  String get taskReboot => 'Reboot';

  @override
  String get taskRestore => 'Restore';

  @override
  String get taskResult => 'Result';

  @override
  String get taskResume => 'Resume';

  @override
  String get taskRollback => 'Snapshot rollback';

  @override
  String get taskRunning => 'Running…';

  @override
  String get taskShutdown => 'Shutdown';

  @override
  String get taskSnapshot => 'Snapshot';

  @override
  String get taskStart => 'Start';

  @override
  String get taskStartAll => 'Start all';

  @override
  String taskStillRunning(String title) {
    return '$title is still running on the server';
  }

  @override
  String get taskStop => 'Stop';

  @override
  String get taskStopAll => 'Stop all';

  @override
  String taskSucceeded(String title) {
    return '$title: done';
  }

  @override
  String taskSucceededWithWarnings(String title) {
    return '$title: done, with warnings – check the task log';
  }

  @override
  String get taskSuspend => 'Pause';

  @override
  String get taskType => 'Type';

  @override
  String taskUnknown(String title) {
    return '$title: result unknown, check the task log';
  }

  @override
  String taskWarnings(String status) {
    return 'Completed with warnings: $status';
  }

  @override
  String get tasksHistoryNote =>
      'Shows the tasks Proxmox keeps in its recent task list (and, with a node filter, that node’s task history).';

  @override
  String get tasksTitle => 'Tasks';

  @override
  String get template => 'Template';

  @override
  String get templatesTab => 'Container templates';

  @override
  String get terminalCloseSession => 'Close session';

  @override
  String get terminalClosed => 'Session ended';

  @override
  String terminalConnecting(String name) {
    return 'Connecting to $name …';
  }

  @override
  String get terminalCtrlHint => 'Ctrl applies to the next key';

  @override
  String get terminalDuplicate => 'Open second session';

  @override
  String get terminalExitFullscreen => 'Exit full screen';

  @override
  String get terminalFontBigger => 'Larger text';

  @override
  String get terminalFontSize => 'Font size';

  @override
  String get terminalFontSmaller => 'Smaller text';

  @override
  String get terminalFullscreen => 'Full screen';

  @override
  String get terminalGaveUp => 'Connection lost. Reconnects when the network is back.';

  @override
  String get terminalHideHint => 'Hide';

  @override
  String get terminalInterrupt => 'Interrupt (Ctrl+C)';

  @override
  String get terminalIntro =>
      'Open a shell on a node or the console of a running container. VMs use the graphical console in the browser.';

  @override
  String get terminalKeyDown => 'Arrow down';

  @override
  String get terminalKeyLeft => 'Arrow left';

  @override
  String get terminalKeyRight => 'Arrow right';

  @override
  String get terminalKeyUp => 'Arrow up';

  @override
  String get terminalKeyboard => 'Show or hide keyboard';

  @override
  String get terminalNewSession => 'New session';

  @override
  String get terminalNewSessionNotice => 'Reconnected. This is a new session; programs from before were not resumed.';

  @override
  String get terminalNoTargets => 'No node or running container available';

  @override
  String terminalNodeShell(String node) {
    return 'Shell on $node';
  }

  @override
  String get terminalNodeShellHint => 'Node shell';

  @override
  String get terminalQuietConfirmed => 'The connection works. The console just has not sent anything yet.';

  @override
  String get terminalQuietGeneric => 'Some systems only print their prompt after you press Enter.';

  @override
  String get terminalQuietTitle => 'Connected – no output yet';

  @override
  String get terminalReconnect => 'Reconnect';

  @override
  String terminalReconnecting(int attempt) {
    return 'Connection lost. Reconnecting (attempt $attempt, new session)…';
  }

  @override
  String get terminalRetryNow => 'Retry now';

  @override
  String get terminalSendEnter => 'Send Enter';

  @override
  String terminalSessionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count sessions', one: '1 session');
    return '$_temp0';
  }

  @override
  String get terminalTitle => 'Terminal';

  @override
  String get terminalVmHint => 'VM · graphical console in the browser';

  @override
  String get terminalWaitingForNetwork => 'Connection interrupted, reconnecting…';

  @override
  String get tfaInvalid => 'Code not accepted';

  @override
  String get tfaRecoveryHint => 'Enter one of your recovery keys.';

  @override
  String get tfaTitle => 'Two-factor authentication';

  @override
  String get tfaTotpHint => 'Enter the code from your authenticator app.';

  @override
  String get tfaUseRecovery => 'Use a recovery key';

  @override
  String get tfaUseTotp => 'Use authenticator code';

  @override
  String get tfaWebauthnUnsupported =>
      'This account only uses WebAuthn/passkeys as second factor, which the app does not support yet. Set up TOTP in the Proxmox web interface or use an API token.';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeLight => 'Light';

  @override
  String get themeSystem => 'System';

  @override
  String get themeTitle => 'Theme';

  @override
  String todayAt(String time) {
    return 'Today, $time';
  }

  @override
  String get tokenHelpBody =>
      '1. In the Proxmox web interface, open Datacenter → Permissions → API Tokens → Add.\n2. Pick a user (e.g. root@pam) and a token ID (e.g. gatget).\n3. Copy the secret – it is shown only once.\n4. With privilege separation enabled, give the token a role under Datacenter → Permissions, e.g. PVEAuditor (read-only) or PVEVMUser (power actions and console).\n\nThe token ID has the form user@realm!tokenid.';

  @override
  String get tokenHelpTitle => 'How do I create an API token?';

  @override
  String get tokenIdInvalid => 'Format: user@realm!tokenid';

  @override
  String get tokenIdLabel => 'Token ID';

  @override
  String get tokenSecretLabel => 'Secret';

  @override
  String get trademarkNote =>
      'Proxmox® is a registered trademark of Proxmox Server Solutions GmbH. GATGET Node is an independent open-source project and not affiliated with it.';

  @override
  String get tryDemo => 'Try the demo';

  @override
  String get type => 'Type';

  @override
  String get typeContainer => 'Container (LXC)';

  @override
  String typeToConfirm(String value) {
    return 'Type $value to confirm';
  }

  @override
  String get typeVm => 'Virtual machine (QEMU)';

  @override
  String get uefiHint => 'Modern firmware; adds an EFI disk';

  @override
  String get uniqueMac => 'New MAC addresses';

  @override
  String get uniqueMacHint => 'Avoids conflicts if the original keeps running';

  @override
  String get unprivileged => 'Unprivileged';

  @override
  String get unprivilegedContainer => 'Unprivileged container';

  @override
  String get unprivilegedHint => 'Recommended: root in the container is not root on the host';

  @override
  String updatedMinutesAgo(int minutes) {
    return 'Updated $minutes min ago';
  }

  @override
  String updatedSecondsAgo(int seconds) {
    return 'Updated $seconds s ago';
  }

  @override
  String get updatesAndroidOnly => 'Updates can only be installed in the Android app.';

  @override
  String get updatesAutoHint => 'At most once a day when the app starts. Off by default.';

  @override
  String get updatesAutoTitle => 'Check automatically';

  @override
  String updatesAvailable(String version) {
    return 'Version $version is available';
  }

  @override
  String updatesAvailableShort(String version) {
    return '$version available';
  }

  @override
  String updatesBuild(String code) {
    return 'Build $code';
  }

  @override
  String get updatesCertificate => 'Signing certificate';

  @override
  String get updatesCheckNow => 'Check now';

  @override
  String get updatesCheckPackage => 'Same app ID';

  @override
  String get updatesCheckSha => 'SHA-256 matches the published checksum';

  @override
  String get updatesCheckSignature => 'Signed with the installed certificate';

  @override
  String get updatesCheckVersion => 'Newer build (versionCode)';

  @override
  String get updatesChecking => 'Checking…';

  @override
  String get updatesChecksTitle => 'Checks before installing';

  @override
  String updatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count updates', one: '1 update');
    return '$_temp0';
  }

  @override
  String updatesDownload(String size) {
    return 'Download and verify ($size)';
  }

  @override
  String get updatesDownloadFailed => 'The download failed. Try again.';

  @override
  String get updatesDownloading => 'Downloading…';

  @override
  String get updatesFailed => 'The update check failed. Check the connection and try again.';

  @override
  String get updatesInstall => 'Install';

  @override
  String get updatesInstallFailed => 'The system installer could not be opened.';

  @override
  String get updatesInstallHint => 'Android asks for confirmation. Servers and settings stay.';

  @override
  String get updatesInstalled => 'Installed';

  @override
  String get updatesIntro =>
      'The update check asks GitHub for the latest release, without an account or token. GitHub sees your IP address, as with any website; nothing else is sent.';

  @override
  String updatesLastChecked(String time) {
    return 'Last checked: $time';
  }

  @override
  String get updatesNeedsPermission =>
      'Allow GATGET Node to install apps in the Android settings, then tap Install again.';

  @override
  String get updatesNoApk => 'This release contains no APK.';

  @override
  String get updatesNoPublicRelease =>
      'No public release found. While the repository is private, the app cannot see releases without credentials, and it never stores any. Install test builds manually for now.';

  @override
  String get updatesOpenRelease => 'Open release page';

  @override
  String get updatesRateLimited => 'GitHub\'s limit for anonymous requests is reached. Try again in an hour.';

  @override
  String get updatesRejected => 'This APK is not offered for installation.';

  @override
  String get updatesSignatureMismatch =>
      'The APK is signed with a different certificate than the installed app. Android would only install it after uninstalling the app, which deletes your servers and settings.';

  @override
  String get updatesSubtitle => 'Look for a new version on GitHub';

  @override
  String get updatesTitle => 'Updates';

  @override
  String get updatesUnreadable => 'Android cannot read the APK or its signature.';

  @override
  String get updatesUpToDate => 'GATGET Node is up to date.';

  @override
  String get updatesVerified => 'All checks passed.';

  @override
  String get updatesVerifying => 'Verifying…';

  @override
  String get uptime => 'Uptime';

  @override
  String uptimeLabel(String uptime) {
    return 'Uptime $uptime';
  }

  @override
  String usedOf(String used, String total) {
    return '$used of $total used';
  }

  @override
  String get usernameHelper => 'Including realm, e.g. root@pam or admin@pve';

  @override
  String get usernameLabel => 'User name';

  @override
  String get usernameRequired => 'Please enter the user name';

  @override
  String get vChecksum => 'Checksum does not match the selected algorithm';

  @override
  String get vCidr => 'Use address/prefix, e.g. 192.168.1.20/24';

  @override
  String get vFileName => 'Invalid file name or extension';

  @override
  String get vHostname => 'Letters, digits and hyphens only; no hyphen at the start or end';

  @override
  String get vHttpsOnly => 'Only HTTPS URLs are allowed';

  @override
  String get vIp => 'Not a valid IP address';

  @override
  String get vNewline => 'Line breaks are not allowed';

  @override
  String get vOutOfRange => 'Value out of range';

  @override
  String get vPasswordMismatch => 'Passwords do not match';

  @override
  String vPasswordShort(int min) {
    return 'At least $min characters';
  }

  @override
  String vRange(int min, int max) {
    return 'Allowed: $min – $max';
  }

  @override
  String get vRequired => 'Required';

  @override
  String get vSnapshotName => 'Start with a letter; letters, digits, - and _ only';

  @override
  String get vSshKey => 'Not a valid SSH public key (one per line)';

  @override
  String get vTooLong => 'Too long';

  @override
  String get vUrl => 'Not a valid URL';

  @override
  String get vUserName => 'No spaces, control characters or @';

  @override
  String get vVmidTaken => 'This ID is already in use';

  @override
  String get verified => 'Verified';

  @override
  String get verifyFailed => 'Verification failed';

  @override
  String get verifyNone => 'Not verified';

  @override
  String get verifyNotSupported => 'Archive present';

  @override
  String get vlanAware => 'VLAN aware';

  @override
  String get vlanTag => 'VLAN tag (optional)';

  @override
  String get vlanTagHint => 'Leave empty for untagged traffic';

  @override
  String get vmConsoleDemo =>
      'The graphical VM console opens in the Proxmox web interface – not available in the demo.';

  @override
  String vmCreated(String name) {
    return 'VM $name created';
  }

  @override
  String get vmDefaultsHint =>
      'CPU type x86-64-v2-AES and VirtIO SCSI single are used, as in the Proxmox web interface.';

  @override
  String vmDiskHint(String bus) {
    return 'Bus: $bus';
  }

  @override
  String get vmHotplugHint =>
      'For running VMs, CPU and memory changes need hotplug support; otherwise they apply after the next restart.';

  @override
  String get vmNameHint => 'e.g. win11-test';

  @override
  String get vmNetworkHint => 'The VM configures its IP address itself (DHCP or inside the guest).';

  @override
  String get vmSnapshotHint =>
      'Snapshots need qcow2 disks or storage with snapshot support. Snapshots do not replace backups.';

  @override
  String get vmid => 'ID (VMID)';

  @override
  String get vmidHint => 'Suggested by the server; must be unique in the cluster';

  @override
  String wearout(String value) {
    return 'Wear $value';
  }

  @override
  String get welcomeDemoHint => 'The demo uses realistic sample data and needs no server.';

  @override
  String get welcomeFeature1 => 'Load, instances and backups at a glance – start, stop or open a console with one tap.';

  @override
  String get welcomeFeature1Title => 'Your homelab in your pocket';

  @override
  String get welcomeFeature2 =>
      'Direct HTTPS connection with certificate pinning. Secrets stay in the secure storage of your device.';

  @override
  String get welcomeFeature2Title => 'Secure by design';

  @override
  String get welcomeFeature3 => 'Free and open source. No account, no cloud, no telemetry, no ads.';

  @override
  String get welcomeFeature3Title => 'Free & private';

  @override
  String get welcomeSubtitle => 'The modern, open-source companion for Proxmox VE.';

  @override
  String get welcomeTitle => 'Welcome to GATGET Node';

  @override
  String get win11NeedsUefi => 'Windows 11 needs UEFI and a TPM; both are added automatically.';

  @override
  String get windowsHint =>
      'Windows needs VirtIO drivers for the default disk and network devices. Proxmox defaults for Windows use emulated devices instead.';

  @override
  String get withRam => 'with RAM';

  @override
  String get yes => 'Yes';

  @override
  String yesterdayAt(String time) {
    return 'Yesterday, $time';
  }

  @override
  String get zfsPool => 'ZFS pool';
}
