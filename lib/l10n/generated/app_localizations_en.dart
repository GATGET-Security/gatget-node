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
  String get accChange => 'Change';

  @override
  String get accConsole => 'Do it yourself in the Proxmox console';

  @override
  String get accConsoleHint =>
      'Guided alternative: Proxmox’s own upgrade starts there, and you answer its questions. The app does not follow the result.';

  @override
  String accFirstTime(String node) {
    return 'The first time, the app asks for access to the node $node. That covers all of its containers.';
  }

  @override
  String get accMatches => 'seems to be this system';

  @override
  String get accNewSsh => 'New SSH connection';

  @override
  String get accNewSshHint => 'Address and name are filled in already';

  @override
  String get accNoShell =>
      'You are signed in as root, but the Proxmox console of this node gave no usable shell just now. Try again in a few minutes, or use SSH.';

  @override
  String get accNodeHint =>
      'To install updates, the app needs root rights on this node once. That also covers all containers on it.';

  @override
  String accNodeRow(String node) {
    return 'Set up access to $node';
  }

  @override
  String accNodeRowHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Once, for $count containers',
      one: 'Once, for 1 container',
    );
    return '$_temp0';
  }

  @override
  String get accOrSsh => 'Or permanently through SSH';

  @override
  String accOtherHosts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count other SSH hosts',
      one: '1 other SSH host',
    );
    return '$_temp0';
  }

  @override
  String get accRootHint =>
      'Sent only to your Proxmox server and not stored. Applies until the session ends; no SSH needed.';

  @override
  String get accRootPassword => 'Password of root@pam';

  @override
  String get accSetUp => 'Set up access';

  @override
  String accTitle(String name) {
    return 'Access to $name';
  }

  @override
  String get accVia => 'Access';

  @override
  String get accViaAgent => 'QEMU guest agent';

  @override
  String get accViaApi => 'Proxmox API (list of updates only)';

  @override
  String accViaHost(String name, String address) {
    return 'SSH: $name ($address)';
  }

  @override
  String get accViaRoot => 'Root session of Proxmox, without SSH';

  @override
  String get accViaSsh => 'SSH';

  @override
  String get accVmHint =>
      'Choose the SSH connection to this VM. Before using it, the app compares its network addresses (MAC) with the VM configuration.';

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
  String get browserVpnAnyway => 'Open browser anyway';

  @override
  String get browserVpnBody =>
      'The VPN belongs to GATGET Node only. The browser reaches the server just at home or through another VPN. The console in the app works here as well.';

  @override
  String get browserVpnConsole => 'Open console in the app';

  @override
  String get browserVpnTitle => 'The browser cannot use this VPN';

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
  String certUnconfirmedBody(String host) {
    return '$host is already saved, but nobody has confirmed this certificate yet, and no known authority signed it. If the server had a trusted certificate until now, someone may be intercepting the connection. Compare the fingerprint before you continue.';
  }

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
  String get ctAccessBody =>
      'With the SSH connection to a Proxmox host you can manage the files of its containers, without setting up SSH in each of them. Reading and writing.';

  @override
  String get ctAccessSafe =>
      'Nothing is installed or changed in the containers, and no port is opened. The app stays inside the container you opened.';

  @override
  String get ctAccessTitle => 'Container files via Proxmox';

  @override
  String get ctConsole => 'Container console';

  @override
  String get ctErrChanged => 'This is a different container';

  @override
  String get ctErrChangedHint =>
      'The one with this number does not look like the one you opened before. Nothing was opened.';

  @override
  String get ctErrFailed => 'The container could not be opened';

  @override
  String get ctErrFailedHint => 'The host did not say why. Try again; the console of the container may show more.';

  @override
  String get ctErrNoServer => 'File access is missing in the container';

  @override
  String get ctErrNoServerHint =>
      'The program for it (sftp-server) is not installed there. It belongs to OpenSSH, for example in the package openssh-sftp-server on Debian, Ubuntu and Alpine. No SSH service has to run. The app installs nothing by itself.';

  @override
  String get ctErrNotHere => 'The container is not on this host';

  @override
  String get ctErrNotHereHint => 'It may have moved to another node, or been removed. Nothing was opened.';

  @override
  String get ctErrStopped => 'The container is not running';

  @override
  String get ctGone => 'This container is no longer listed on the server.';

  @override
  String get ctLookAgain => 'Look again';

  @override
  String get ctNoConfig => 'The container could not be checked';

  @override
  String get ctNoMarks =>
      'Nothing tells this container apart from others. It is not opened, so that nothing happens in the wrong one.';

  @override
  String ctNoNodeBody(String node, String name) {
    return 'To open the files of $name via Proxmox, the app needs an SSH connection to its host $node.';
  }

  @override
  String ctNoNodeTitle(String node) {
    return 'SSH to $node is missing';
  }

  @override
  String get ctOff => 'Off';

  @override
  String get ctOffHint =>
      'Turned off, the containers open only over SSH connections of their own. Nothing changes in them.';

  @override
  String ctOffer(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count containers could open via Proxmox',
      one: '1 container could open via Proxmox',
    );
    return '$_temp0';
  }

  @override
  String get ctOn => 'On';

  @override
  String get ctOpenVia => 'Open files via Proxmox';

  @override
  String get ctOwnSsh => 'Use SSH of its own';

  @override
  String ctReplaced(int vmid) {
    return 'CT $vmid is a different container than last time. Its history and favorites start anew.';
  }

  @override
  String get ctRiskBackup => 'Trash and earlier versions help with many slips, but replace no backup.';

  @override
  String get ctRiskLoss => 'What is deleted or overwritten can be lost for good.';

  @override
  String get ctRiskOutage => 'Wrong changes can break services or keep a container from starting.';

  @override
  String get ctRiskRoot => 'You work as root: the container puts nothing in your way, not even with system files.';

  @override
  String get ctRiskTitle => 'What you should know';

  @override
  String get ctStoppedBody =>
      'The files of a container can only be opened while it is running. The app does not start it by itself.';

  @override
  String ctStoppedTitle(String name) {
    return '$name is stopped';
  }

  @override
  String get ctToContainer => 'Go to container';

  @override
  String get ctTurnOff => 'Turn off';

  @override
  String get ctTurnOn => 'Turn on';

  @override
  String get ctUnderstood => 'I understand and am responsible for my changes';

  @override
  String get ctVia => 'Via Proxmox';

  @override
  String ctViaHint(String node) {
    return 'Through the SSH connection to $node, without signing in to the container';
  }

  @override
  String get ctWeakBody =>
      'It has no network card by which the app could recognise it. If its number is given to another container later, the app may not notice.';

  @override
  String ctWeakTitle(String name) {
    return 'Is this the right container: $name?';
  }

  @override
  String ctWhere(int vmid, String node) {
    return 'CT $vmid on $node';
  }

  @override
  String get dashAllHidden => 'All cards are hidden.';

  @override
  String get dashCustomize => 'Customize overview';

  @override
  String get dashCustomizeHint =>
      'Drag the cards into your order and hide what you do not need. On the overview itself, press and hold a card to move it. Problems always stay at the top.';

  @override
  String get dashReset => 'Restore default layout';

  @override
  String dashShowCard(String card) {
    return 'Show $card';
  }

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
  String get dgAgain => 'Check again';

  @override
  String get dgAllGood => 'Everything works: the connection, the sign-in and the access to files.';

  @override
  String get dgCancelled => 'Not signed in';

  @override
  String get dgCancelledHint => 'Without the password the check ends here. Up to this point everything works.';

  @override
  String get dgDisabled => 'The SSH service is turned off: it is not running and does not start with the system.';

  @override
  String get dgFailed => 'Failed';

  @override
  String get dgInside => 'Look inside the system';

  @override
  String get dgInsideFailed => 'The look inside did not work.';

  @override
  String get dgInsideNoChange => 'The app only looked and changed nothing.';

  @override
  String get dgInsideNothing =>
      'SSH is running there, and nothing in its settings stands in the way. The network, a firewall or the sign-in details may be the reason.';

  @override
  String dgInsideTitle(String name) {
    return 'Seen in $name';
  }

  @override
  String get dgInsideUnknown => 'An SSH server is there. The app could not tell whether it is running.';

  @override
  String get dgNoKeys => 'The server offers no sign-in with a key';

  @override
  String get dgNoKeysHint =>
      'It names only other ways, such as a password. Some servers ask for several steps one after the other.';

  @override
  String get dgNoPasswords => 'The server offers no sign-in with a password';

  @override
  String get dgNoPasswordsHint =>
      'It names only other ways, such as a private key. Some servers ask for several steps one after the other.';

  @override
  String get dgNoSftp => 'File access over SFTP is not set up in the SSH server.';

  @override
  String get dgNotInstalled => 'No SSH server is installed.';

  @override
  String get dgNotRunning => 'The SSH service is not running.';

  @override
  String get dgOk => 'OK';

  @override
  String dgOtherAddress(String name) {
    return '$name has another address';
  }

  @override
  String dgOtherAddressHint(String saved, String found) {
    return 'This connection leads to $saved, but Proxmox reports $found for the system. The address may have changed. After the change you confirm the host key again.';
  }

  @override
  String dgOtherPort(String ports, int port) {
    return 'SSH is set to port $ports there. The connection uses port $port.';
  }

  @override
  String get dgRefused => 'The server refuses the sign-in';

  @override
  String get dgRefusedKey => 'It takes keys, but not this one for this user.';

  @override
  String get dgRefusedPassword => 'It takes passwords, but not this user name with this password.';

  @override
  String get dgRefusedRoot =>
      'Many systems let root sign in only with a key. Whether that is so here, the server does not say.';

  @override
  String get dgRootKeysOnly => 'Root may sign in only with a key, not with a password.';

  @override
  String get dgRootNever => 'Root may not sign in over SSH.';

  @override
  String get dgStepFiles => 'File access (SFTP)';

  @override
  String get dgStepGreeting => 'SSH answers';

  @override
  String get dgStepName => 'Address found';

  @override
  String dgStepPort(int port) {
    return 'Port $port reachable';
  }

  @override
  String dgStepSignIn(String user) {
    return 'Sign-in as $user';
  }

  @override
  String get dgTitle => 'Check SSH connection';

  @override
  String dgUseAddress(String address) {
    return 'Use $address';
  }

  @override
  String get dgViaHint => 'Needs no SSH in the container.';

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
  String get diskCapacity => 'Capacity';

  @override
  String get diskDevice => 'Device';

  @override
  String diskResized(String disk) {
    return '$disk enlarged';
  }

  @override
  String get diskSerial => 'Serial number';

  @override
  String get diskSize => 'Disk size (GiB)';

  @override
  String get diskTemperature => 'Temperature';

  @override
  String get diskUnknown => 'Unknown';

  @override
  String get diskUsedAs => 'Used for';

  @override
  String get diskWear => 'Wear';

  @override
  String get disks => 'Disks';

  @override
  String get dkActionBusy => 'Something is already being changed on this system. Wait until it is done.';

  @override
  String get dkActionFailed => 'Docker could not do that';

  @override
  String get dkActionUnknown => 'No answer';

  @override
  String get dkActionUnknownHint =>
      'It is unclear whether the action was carried out. The list shows the current state as soon as the system answers. Nothing is sent again.';

  @override
  String dkActionsFor(String name) {
    return 'Actions for $name';
  }

  @override
  String get dkAllCurrent => 'Images are up to date';

  @override
  String get dkAnonymous => 'Unnamed';

  @override
  String get dkAreaHint => 'Containers and Compose projects';

  @override
  String get dkAreaNone => 'No system with Docker known yet';

  @override
  String get dkAskAuth => 'The registry requires a sign-in, or the image no longer exists there';

  @override
  String get dkAskLimit => 'The registry is limiting requests. Try again later.';

  @override
  String get dkAskMissing => 'The registry no longer offers this tag';

  @override
  String get dkAskNetwork => 'The registry did not answer';

  @override
  String get dkAskSkipped => 'Not checked: it would have taken too long. Check again.';

  @override
  String get dkAskTool => 'Checking needs curl or docker buildx on the system';

  @override
  String get dkAsking => 'Asking the registries …';

  @override
  String get dkBlockAutoRemove =>
      'This container deletes itself when it stops (--rm). It cannot be kept for going back.';

  @override
  String get dkBlockCompose => 'This container belongs to a Compose project. Update the project.';

  @override
  String get dkBlockConfig => 'Docker Compose cannot read the files of this project. Check them on the system.';

  @override
  String get dkBlockFilesDiffer =>
      'The containers of this project were started with different Compose files. Start it once with one set of files.';

  @override
  String get dkBlockFilesMissing =>
      'The Compose files are not where the project was started from. A management tool may keep them; then update the project there.';

  @override
  String get dkBlockGone => 'This container or project no longer exists.';

  @override
  String get dkBlockKept => 'The version before the last update is still kept. Remove it first if everything works.';

  @override
  String get dkBlockLeftover =>
      'An earlier change was cut off, for example by a power failure, and left a second container behind: its name ends in .gatget-new or .gatget-swap, or begins with 12 characters and _ (Compose). Look at it on the system first and remove it.';

  @override
  String get dkBlockManaged => 'Another program looks after this container. Update it there.';

  @override
  String get dkBlockName => 'The app cannot work with the name of this container or service.';

  @override
  String get dkBlockNetwork =>
      'This container shares its network or processes with others. Replacing it alone could cut them off.';

  @override
  String get dkBlockNoCompose => 'Docker Compose is missing on this system or too old.';

  @override
  String get dkBlockNoCurl => 'This needs curl on the system. The app installs nothing on its own.';

  @override
  String get dkBlockNoPrevious => 'There is no previous version to go back to.';

  @override
  String get dkBlockNothing => 'Everything is up to date.';

  @override
  String get dkBlockPreview =>
      'Compose cannot say beforehand what this update would change. Update this project on the system itself.';

  @override
  String get dkBlockResources =>
      'A network or volume of this project is defined differently in the Compose files than when it was started. Compose would delete and recreate it. Look at this on the system first.';

  @override
  String get dkBlockSameImage =>
      'Several services use the same image, but not in the same version. Going back would also give the others an older one.';

  @override
  String get dkBlockServiceGone =>
      'A running service is no longer in the Compose files. Clean this up on the system first.';

  @override
  String get dkBlockSideEffects =>
      'The update would also start or replace containers that are not running now. Look at this project on the system first.';

  @override
  String get dkBlockStopped => 'It is not running. Start it first, so the app can tell whether the new version works.';

  @override
  String get dkBlockUntrusted =>
      'The app cannot be sure where the Compose files of this project come from: a container could have changed them. It does not run them.';

  @override
  String get dkBlockVolumes => 'This container uses an unnamed volume that cannot be carried over safely.';

  @override
  String get dkCheckUpdates => 'Check for image updates';

  @override
  String get dkContainerId => 'Container ID';

  @override
  String get dkContainers => 'Containers';

  @override
  String dkContainersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count containers', one: '1 container');
    return '$_temp0';
  }

  @override
  String get dkCpuLimit => 'CPU limit';

  @override
  String get dkDenied => 'The account used may not access Docker on this system. It needs root.';

  @override
  String get dkDown => 'Docker is installed, but its service does not answer.';

  @override
  String get dkEmpty => 'No containers';

  @override
  String dkExited(int code) {
    return 'Ended with error $code';
  }

  @override
  String get dkFailDaemon => 'Docker did not answer. Nothing was changed.';

  @override
  String get dkFailPull => 'The new image could not be downloaded. The containers keep running unchanged.';

  @override
  String get dkFailRecreate =>
      'Docker could not replace a container. The output shows why. Check which containers are running.';

  @override
  String get dkFailUndone => 'The new container did not start. The previous one is in use again.';

  @override
  String get dkFailUnhealthy =>
      'The containers were replaced, but at least one does not run properly. Look at its logs, or go back to the previous version.';

  @override
  String get dkFiles => 'Compose files';

  @override
  String get dkImageId => 'Image ID';

  @override
  String dkImageUpdates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count image updates',
      one: '1 image update',
    );
    return '$_temp0';
  }

  @override
  String get dkImages => 'Images';

  @override
  String get dkImgLocal => 'Built or loaded on this system';

  @override
  String get dkImgPinned => 'Pinned to one exact image';

  @override
  String get dkImgPulled => 'Newer image already downloaded';

  @override
  String get dkInternal => 'Internal only';

  @override
  String get dkJobGoBackHint => 'Look at the logs, or go back to the previous version';

  @override
  String get dkJobPlanChanged => 'Something changed in the meantime';

  @override
  String get dkJobPlanChangedHint =>
      'The images, containers or Compose files are no longer the ones you confirmed. The running containers were not touched. Start again to see the current state.';

  @override
  String get dkJobRestoreFailed => 'Going back failed';

  @override
  String get dkJobRestored => 'Previous version is running again';

  @override
  String get dkJobRestoredHint => 'The version you left is kept, so you can return to it.';

  @override
  String get dkJobRestoring => 'Going back to the previous version';

  @override
  String get dkJobStillStarting =>
      'A health check had not finished when the app stopped waiting. Look again in a few minutes.';

  @override
  String get dkJobUpdated => 'Containers updated';

  @override
  String get dkJobUpdatedHint => 'The new containers are running. The previous version is kept.';

  @override
  String get dkKept => 'Previous version';

  @override
  String get dkKeptHint => 'Kept, stopped, from before the last update';

  @override
  String get dkKeptImage => 'kept for going back';

  @override
  String get dkLoading => 'Looking at Docker …';

  @override
  String get dkLogs => 'Logs';

  @override
  String get dkLogsEmpty => 'This container has not written anything';

  @override
  String get dkLogsFollow => 'Follow';

  @override
  String get dkLogsMore => 'Show more';

  @override
  String dkLook(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Look for Docker on $count systems',
      one: 'Look for Docker on 1 system',
    );
    return '$_temp0';
  }

  @override
  String get dkLookHint =>
      'Looks on the systems that were not asked about Docker yet. Nothing is installed or changed.';

  @override
  String dkManaged(String name) {
    return 'Managed by $name';
  }

  @override
  String get dkMemoryLimit => 'Memory limit';

  @override
  String get dkMounts => 'Data';

  @override
  String get dkNetworks => 'Networks';

  @override
  String get dkNeverStarted => 'Never started';

  @override
  String get dkNoCli => 'Docker is running here, but the “docker” command is missing. The app needs it.';

  @override
  String get dkNone => 'There is no Docker on this system. The app does not install it.';

  @override
  String get dkNotAsked => 'Image updates not checked yet';

  @override
  String dkNoteAlso(String names) {
    return 'Compose also replaces or restarts: $names';
  }

  @override
  String get dkNoteData => 'Volumes and data are left alone. Nothing is deleted.';

  @override
  String get dkNoteDowntime => 'These containers are replaced and are briefly unavailable.';

  @override
  String dkNoteDrift(String names) {
    return 'Changed in the Compose files since the last start, and applied along with it: $names';
  }

  @override
  String get dkNoteKeepContainer => 'The current container is kept, stopped, so you can go back.';

  @override
  String get dkNoteKeepImage => 'The current images are kept, so you can go back.';

  @override
  String get dkNoteRelease =>
      'The app cannot know whether a new version needs manual steps. When in doubt, read its release notes first.';

  @override
  String get dkNoteRestoreData =>
      'Data does not go back with it. If the newer version converted its database, the older one may not start. Then a backup is the way back.';

  @override
  String get dkNoteRestoreSwap => 'The version running now is kept, so you can return to it.';

  @override
  String dkNoteSpace(String free) {
    return 'Only $free free where Docker keeps its images';
  }

  @override
  String get dkNothingDeleted => 'The app never deletes images, volumes or networks';

  @override
  String get dkNothingHere => 'Nothing here';

  @override
  String get dkPhaseReplacing => 'Replacing containers';

  @override
  String get dkPlanLoading => 'Checking what would change …';

  @override
  String get dkPodman => 'Podman answers here instead of Docker. The app does not manage it.';

  @override
  String get dkPortInside => 'Only between containers';

  @override
  String get dkPortLocal => 'Only on the system itself';

  @override
  String get dkPortPublic => 'Open to the network';

  @override
  String get dkPorts => 'Ports';

  @override
  String get dkPrivileged => 'This container runs with full rights over the system.';

  @override
  String dkProblems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count with problems',
      one: '1 with a problem',
    );
    return '$_temp0';
  }

  @override
  String get dkProject => 'Compose project';

  @override
  String get dkProjectAsWhole => 'A Compose project is updated as a whole.';

  @override
  String get dkReadOnly => 'read-only';

  @override
  String get dkRemoveKept => 'Remove';

  @override
  String get dkRemoveKeptHint => 'You can no longer go back to it from here. Its image and volumes stay on the system.';

  @override
  String get dkRemoveKeptTitle => 'Remove the previous version?';

  @override
  String get dkRestart => 'Restart';

  @override
  String get dkRestartHint => 'It is briefly unavailable.';

  @override
  String get dkRestartPolicy => 'Restart policy';

  @override
  String dkRestartTitle(String name) {
    return 'Restart $name?';
  }

  @override
  String get dkRestarting => 'Keeps restarting';

  @override
  String get dkRestarts => 'Automatic restarts';

  @override
  String get dkRestore => 'Previous version …';

  @override
  String get dkRestoreNow => 'Go back now';

  @override
  String dkRestoreTitle(String name) {
    return 'Go back to the previous version of $name?';
  }

  @override
  String get dkRootless => 'Docker runs here without root, for a single user. The app does not manage it.';

  @override
  String dkRunningOf(int running, int total) {
    return '$running of $total running';
  }

  @override
  String get dkSingle => 'Standalone containers';

  @override
  String get dkSocket => 'This container can control Docker, and with it the whole system.';

  @override
  String get dkStartedAt => 'Started';

  @override
  String get dkStarting => 'Starting';

  @override
  String get dkStop => 'Stop';

  @override
  String get dkStopHint => 'It stays off until you start it again. Data is kept.';

  @override
  String dkStopTitle(String name) {
    return 'Stop $name?';
  }

  @override
  String get dkStoppedAt => 'Stopped';

  @override
  String dkSystems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count systems with Docker',
      one: '1 system with Docker',
    );
    return '$_temp0';
  }

  @override
  String get dkUnavailable => 'Docker is not available';

  @override
  String dkUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count could not be checked',
      one: '1 could not be checked',
    );
    return '$_temp0';
  }

  @override
  String get dkUnhealthy => 'Unhealthy';

  @override
  String get dkUnused => 'Not in use';

  @override
  String get dkUpdate => 'Update …';

  @override
  String get dkUpdateAvailable => 'Update available';

  @override
  String dkUpdateNamed(String name) {
    return 'Update $name …';
  }

  @override
  String get dkUpdateNow => 'Update now';

  @override
  String get dkUpdateShort => 'Update';

  @override
  String dkUpdateTitle(String name) {
    return 'Update $name?';
  }

  @override
  String get dkVolumes => 'Volumes';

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
  String get fmAccessChange => 'Change SSH connection';

  @override
  String fmAccessChanged(String name) {
    return '$name has changed since this connection was chosen. It may be another system with the same number or name.';
  }

  @override
  String get fmAccessDemo => 'The demo has no SSH connection for this system';

  @override
  String get fmAccessHint =>
      'Choose the SSH connection that leads to this system. The app checks whether it really does. You see and change what the signed-in user may, no more.';

  @override
  String get fmAccessNone => 'Choose or set up an SSH connection';

  @override
  String fmAccessUnprovenBody(String address, String name) {
    return 'The connection works, but this user cannot show the app which machine it is. If $address is not $name, you would later change files on the wrong system.';
  }

  @override
  String get fmAccessUnprovenDo => 'Yes, use it';

  @override
  String fmAccessUnprovenTitle(String name) {
    return 'Does this lead to $name?';
  }

  @override
  String fmActionsFor(String name) {
    return 'Actions for $name';
  }

  @override
  String get fmAdd => 'Upload or create';

  @override
  String get fmArchiveDamaged => 'Archive is damaged';

  @override
  String get fmArchiveDamagedHint => 'Its content does not match its checksums or its structure. Nothing was unpacked.';

  @override
  String get fmArchiveDuplicate => 'appears twice';

  @override
  String fmArchiveHolds(String files, String size) {
    return '$files, $size unpacked';
  }

  @override
  String get fmArchiveHostile => 'Archive looks dangerous';

  @override
  String get fmArchiveHostileHint => 'It is built to swell to an enormous size. The app does not unpack it.';

  @override
  String get fmArchiveIncompleteHint => 'Its end is missing. Nothing was unpacked.';

  @override
  String fmArchiveLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries will be left out because they are unsafe or unsupported',
      one: '$count entry will be left out because it is unsafe or unsupported',
    );
    return '$_temp0';
  }

  @override
  String get fmArchiveReading => 'Reading the archive …';

  @override
  String get fmArchiveUnsafeLink => 'link to the outside';

  @override
  String get fmArchiveUnsafePath => 'leads out of the folder';

  @override
  String get fmArchiveUnsupported => 'encrypted or unknown method';

  @override
  String get fmAscending => 'Ascending';

  @override
  String get fmBroken => 'target missing';

  @override
  String fmCancelTransfer(String name) {
    return 'Cancel $name';
  }

  @override
  String get fmCancelled => 'Cancelled';

  @override
  String get fmChangedBody =>
      'Someone or something changed this file after you opened it. Overwriting replaces those changes; the version on the system is kept as a backup. Loading it discards your changes.';

  @override
  String get fmChangedDeleted =>
      'This file no longer exists on the system. Saving creates it again. Then only its owner may open it.';

  @override
  String get fmChangedLoad => 'Load again';

  @override
  String get fmChangedOutside => 'This file was changed on the system while it was open here.';

  @override
  String get fmChangedOverwrite => 'Save anyway';

  @override
  String get fmClearTransfers => 'Clear finished';

  @override
  String fmClipCopy(String host, String what) {
    return 'Copy $what from $host';
  }

  @override
  String fmClipMove(String host, String what) {
    return 'Move $what on $host';
  }

  @override
  String get fmClipWhere => 'Open the destination folder, on any system.';

  @override
  String fmCloseTab(String name) {
    return 'Close tab $name';
  }

  @override
  String get fmCompareTitle => 'From this version to your text';

  @override
  String get fmCompress => 'Pack as archive';

  @override
  String get fmCompressDo => 'Pack';

  @override
  String get fmCompressHint =>
      'Only the signed-in user may open the archive, whatever is in it. The content runs through this phone.';

  @override
  String get fmCompressTarHint => 'keeps Linux permissions and links';

  @override
  String get fmCompressZipHint => 'opens everywhere, also in Windows';

  @override
  String get fmConfigFiles => 'Configuration files';

  @override
  String get fmConflictFolderHint => 'Folders are never merged or overwritten.';

  @override
  String get fmConflictHint =>
      'Overwriting writes the new content into the existing files for good. Their owner, permissions and access lists stay.';

  @override
  String fmConflictLargeHint(int mib) {
    return 'The app does not overwrite files over $mib MiB: a lost connection could leave half of one. Keep both, or delete the old one first.';
  }

  @override
  String get fmConflictMoveHint => 'Moving never replaces anything. Keep both, or delete what is there first.';

  @override
  String fmConflictTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count names already exist',
      one: '$count name already exists',
    );
    return '$_temp0';
  }

  @override
  String get fmCopyAccessBody =>
      'The app cannot tell whether an original is protected by an access list (ACL). With the same permissions, more users might then be able to read the copy than the original.';

  @override
  String get fmCopyAccessPrivate => 'Only the owner';

  @override
  String get fmCopyAccessSame => 'Same permissions as the original';

  @override
  String get fmCopyAccessTitle => 'Who may open the copies?';

  @override
  String get fmCopyHere => 'Copy here';

  @override
  String fmCopyHereTo(String host) {
    return 'Copy to $host';
  }

  @override
  String get fmCopyPath => 'Copy path';

  @override
  String get fmCopyTo => 'Copy to …';

  @override
  String get fmCounting => 'Looking at what is inside …';

  @override
  String get fmCriticalAdd => 'Put this into a system folder?';

  @override
  String get fmCriticalBody =>
      'The system or the sign-in depends on this. A mistake can stop services, lock you out or keep the system from starting.';

  @override
  String get fmCriticalDelete => 'The system or the sign-in depends on this.';

  @override
  String fmCriticalSave(String name) {
    return 'Save system file $name?';
  }

  @override
  String get fmCrossFrom => 'From';

  @override
  String get fmCrossHint =>
      'Everything runs encrypted through this phone, without being stored on it. This uses data for download and upload. Owners, access lists and special permissions are not carried over.';

  @override
  String get fmCrossMoveHint =>
      'The original stays. The app does not move between systems; you can delete it afterwards once you have looked at the copy.';

  @override
  String get fmCrossPrivate => 'Only the signed-in user may open them';

  @override
  String get fmCrossPrivateHint =>
      'Otherwise the copies get the permissions of the originals, without knowing about access lists there.';

  @override
  String get fmCrossTitle => 'Copy to another system';

  @override
  String get fmCrossTo => 'To';

  @override
  String get fmCrossVerify => 'Read back and compare';

  @override
  String get fmCrossVerifyHint => 'Proves that every file arrived unchanged. Uses about twice as much data.';

  @override
  String get fmDeleteBody => 'This cannot be undone.';

  @override
  String fmDeleteFolderBody(String files, String folders) {
    return 'This deletes $files in $folders for good. This cannot be undone.';
  }

  @override
  String fmDeleteMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count entries?',
      one: 'Delete $count entry?',
    );
    return '$_temp0';
  }

  @override
  String fmDeleteSize(String size) {
    return 'Size: $size';
  }

  @override
  String fmDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String fmDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries deleted',
      one: '$count entry deleted',
    );
    return '$_temp0';
  }

  @override
  String get fmDeleting => 'Deleting …';

  @override
  String get fmDescending => 'Descending';

  @override
  String get fmDiscard => 'Discard';

  @override
  String fmDone(String size) {
    return 'Done, $size';
  }

  @override
  String get fmDownload => 'Download';

  @override
  String get fmEmpty => 'This folder is empty';

  @override
  String get fmEnter => 'Open';

  @override
  String fmEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count entries', one: '$count entry');
    return '$_temp0';
  }

  @override
  String get fmErrAttributes => 'Owner or permissions cannot be kept';

  @override
  String get fmErrAttributesCopied => 'Everything was copied, but only their owner may open some of the folders.';

  @override
  String get fmErrAttributesHint => 'The signed-in user may not set them. Nothing was changed.';

  @override
  String get fmErrChanged => 'Changed in the meantime';

  @override
  String fmErrChangedHint(String path) {
    return '$path is no longer what you looked at. Nothing more was changed.';
  }

  @override
  String get fmErrCrossDevice => 'On another file system';

  @override
  String get fmErrCrossDeviceHint => 'It cannot simply be moved there.';

  @override
  String get fmErrDevice => 'The phone cannot open this';

  @override
  String get fmErrDeviceFull => 'No space left on the phone';

  @override
  String get fmErrDeviceHint => 'Choose another place or file.';

  @override
  String get fmErrExists => 'Already exists';

  @override
  String fmErrExistsHint(String name) {
    return '$name already exists there. Nothing was overwritten.';
  }

  @override
  String get fmErrFailed => 'The server refused this';

  @override
  String get fmErrIncomplete => 'Not transferred completely';

  @override
  String get fmErrIncompleteHint => 'What arrived does not match the original. The target was not replaced.';

  @override
  String get fmErrIntoItself => 'A folder cannot be put into itself';

  @override
  String get fmErrLost => 'Connection lost';

  @override
  String get fmErrLostHint =>
      'It is not certain whether the last change took effect. Look at the folder again before you repeat it.';

  @override
  String get fmErrMount => 'Something is mounted here';

  @override
  String fmErrMountHint(String path) {
    return '$path is another file system, perhaps a disk or a share. It is not deleted from here.';
  }

  @override
  String get fmErrNoSftp => 'No file access';

  @override
  String get fmErrNoSftpHint =>
      'The SSH server does not offer SFTP. The app changes nothing about that; the terminal still works.';

  @override
  String get fmErrNoSpace => 'No space left';

  @override
  String get fmErrNoSpaceHint => 'The file system of the server is full.';

  @override
  String get fmErrNotFound => 'Not there any more';

  @override
  String fmErrNotFoundHint(String path) {
    return '$path does not exist.';
  }

  @override
  String get fmErrPermission => 'No permission';

  @override
  String fmErrPermissionHint(String path) {
    return 'The signed-in user may not do this with $path.';
  }

  @override
  String get fmErrProtected => 'Part of the system';

  @override
  String fmErrProtectedHint(String path) {
    return 'Without $path the system would not work. The app does not delete or move it.';
  }

  @override
  String get fmErrReadOnly => 'Read-only file system';

  @override
  String get fmErrTooMany => 'Too large for here';

  @override
  String fmErrTooManyHint(int count) {
    return 'The app handles at most $count entries at once. Use the terminal for this.';
  }

  @override
  String get fmErrUnsafe => 'Cannot be overwritten safely';

  @override
  String get fmErrUnsupported => 'Not possible with this';

  @override
  String get fmExecute => 'Run';

  @override
  String get fmExternal => 'Other SSH servers';

  @override
  String get fmExtract => 'Unpack';

  @override
  String get fmExtractFolder => 'Name of the new folder';

  @override
  String get fmExtractHint =>
      'Unpacking always makes a new folder and never overwrites anything. The content runs through this phone, because SFTP cannot unpack on the server.';

  @override
  String get fmExtractInto => 'Destination folder';

  @override
  String get fmExtractKeep => 'Permissions from the archive';

  @override
  String get fmExtractKeepHint => 'Otherwise only the signed-in user may open the files. Others may never write.';

  @override
  String fmFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count files', one: '$count file');
    return '$_temp0';
  }

  @override
  String fmFilesOf(String name) {
    return 'Files of $name';
  }

  @override
  String get fmFind => 'Find';

  @override
  String get fmFindSpace => 'What takes the space?';

  @override
  String fmFirst(String name) {
    return '$name next';
  }

  @override
  String fmFolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count folders', one: '$count folder');
    return '$_temp0';
  }

  @override
  String get fmForeverHint => 'Frees the space. Cannot be undone.';

  @override
  String fmFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results below this folder',
      one: '$count result below this folder',
    );
    return '$_temp0';
  }

  @override
  String fmFoundMany(int count) {
    return 'The first $count results. Type more to narrow it down.';
  }

  @override
  String fmFree(String free, String size) {
    return '$free of $size free';
  }

  @override
  String get fmGoTo => 'Go to path';

  @override
  String get fmGroup => 'Group';

  @override
  String get fmGroupAclHint =>
      'If this entry has an access list (ACL), group permissions also apply to the users and groups in it.';

  @override
  String get fmHidden => 'Hidden files';

  @override
  String get fmHiddenHint => 'Names that start with a dot, also the backups of this app';

  @override
  String get fmHomeFolder => 'Personal folder';

  @override
  String get fmHomeSearch => 'Search systems';

  @override
  String get fmInPlaceDo => 'Write directly';

  @override
  String get fmInPlaceNoBackup =>
      'You may not create files in this folder, so there is no backup. If the connection breaks while writing, the file may stay incomplete.';

  @override
  String get fmInPlaceTitle => 'Write into the file directly?';

  @override
  String fmInterrupted(String amount) {
    return 'Interrupted at $amount';
  }

  @override
  String get fmKeepBoth => 'Keep both';

  @override
  String get fmKeepEditing => 'Keep editing';

  @override
  String get fmKindFile => 'File';

  @override
  String get fmKindFolder => 'Folder';

  @override
  String get fmKindLink => 'Link';

  @override
  String get fmKindSpecial => 'Device or socket';

  @override
  String get fmLineNumbers => 'Line numbers';

  @override
  String fmLinksOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count links left out because they lead elsewhere',
      one: '$count link left out because it leads elsewhere',
    );
    return '$_temp0';
  }

  @override
  String get fmLogs => 'Look at the logs';

  @override
  String get fmMatchCase => 'Match case';

  @override
  String fmMatchOf(int at, int count) {
    return '$at of $count';
  }

  @override
  String get fmModified => 'Modified';

  @override
  String fmMorePlaces(int count) {
    return 'More places ($count)';
  }

  @override
  String get fmMountsUnknown =>
      'The server does not say whether a disk or share is mounted inside. If so, its content would be deleted too.';

  @override
  String get fmMove => 'Move';

  @override
  String get fmMoveByCopy =>
      'The app can only copy it there, over the phone and using data. Access lists and special attributes are not copied. So the original stays. Delete it yourself once you have checked the copy.';

  @override
  String get fmMoveByCopyDo => 'Copy instead';

  @override
  String get fmMoveHere => 'Move here';

  @override
  String get fmMoveTo => 'Move to …';

  @override
  String get fmMoving => 'Moving …';

  @override
  String get fmNameInvalid => 'This name is not possible';

  @override
  String get fmNameTaken => 'This name already exists here';

  @override
  String get fmNewFile => 'New text file';

  @override
  String get fmNewFolder => 'New folder';

  @override
  String get fmNewTab => 'New tab';

  @override
  String get fmNext => 'Next';

  @override
  String get fmNoHost => 'This SSH host no longer exists.';

  @override
  String get fmNoTransfers => 'No transfers';

  @override
  String get fmNoVersions => 'The app keeps the former version each time you save. There is none yet.';

  @override
  String fmNotSetUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count systems without SSH connection',
      one: '$count system without SSH connection',
    );
    return '$_temp0';
  }

  @override
  String get fmNotText => 'This is not a text file. You can download it.';

  @override
  String get fmNothingFound => 'Nothing found';

  @override
  String get fmOnePane => 'One window';

  @override
  String get fmOnlyHidden => 'There are only hidden files here. You can show them under “View”.';

  @override
  String get fmOpenFolder => 'Open';

  @override
  String get fmOpenInTab => 'Open in a new tab';

  @override
  String get fmOpenText => 'Open as text';

  @override
  String get fmOtherServerOpen => 'Yes, open';

  @override
  String fmOtherServerUnproven(String server, String address, String name) {
    return 'The app is not connected to $server right now, so nobody can check it. Is $address still $name? Otherwise you would change files on the wrong system.';
  }

  @override
  String get fmOthers => 'Others';

  @override
  String fmOverwrite(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Overwrite $count files',
      one: 'Overwrite $count file',
    );
    return '$_temp0';
  }

  @override
  String fmOverwriteTitle(String name) {
    return 'Overwrite $name?';
  }

  @override
  String get fmOwner => 'Owner';

  @override
  String get fmOwnerChange => 'Change owner';

  @override
  String get fmOwnerFolder => 'Only the folder itself changes, not what is in it.';

  @override
  String fmOwnerOf(String name) {
    return 'Owner of $name';
  }

  @override
  String get fmOwnerSpecialBits => 'A program that runs with special rights (setuid, capabilities) loses them.';

  @override
  String get fmOwnerUnknown => 'No such name here. A number works too.';

  @override
  String get fmPartEnd => 'End of the file';

  @override
  String fmPartHint(String size) {
    return 'Files over $size are shown in parts and cannot be edited here.';
  }

  @override
  String fmPartOf(String from, String to, String size) {
    return '$from to $to of $size';
  }

  @override
  String get fmPartStart => 'Start of the file';

  @override
  String get fmPath => 'Path';

  @override
  String get fmPathInvalid => 'A path starts with /';

  @override
  String fmPause(String name) {
    return 'Pause $name';
  }

  @override
  String get fmPauseAll => 'Pause all';

  @override
  String fmPaused(String amount) {
    return 'Paused at $amount';
  }

  @override
  String get fmPermissions => 'Permissions';

  @override
  String get fmPermissionsChange => 'Change permissions';

  @override
  String fmPermissionsOf(String name) {
    return 'Permissions of $name';
  }

  @override
  String get fmPictureFailed => 'This picture cannot be shown. You can download it.';

  @override
  String fmPictureTooLarge(String size) {
    return 'Pictures over $size are not shown here. You can download it.';
  }

  @override
  String get fmPin => 'Pin';

  @override
  String get fmPlaceAdd => 'Add folder';

  @override
  String get fmPlaceDocker => 'Docker data';

  @override
  String fmPlaceEdit(String name) {
    return 'Edit $name';
  }

  @override
  String get fmPlaceEtc => 'System configuration';

  @override
  String get fmPlaceLog => 'System logs';

  @override
  String get fmPlaceMnt => 'Mounted storage';

  @override
  String get fmPlaceName => 'Name (optional)';

  @override
  String get fmPlaceNas => 'Shares of the NAS';

  @override
  String get fmPlaceOpt => 'Additional software';

  @override
  String get fmPlacePve => 'Proxmox configuration';

  @override
  String fmPlaceRemove(String name) {
    return 'Remove $name';
  }

  @override
  String get fmPlaceRoot => 'Entire file system';

  @override
  String get fmPlaceSrv => 'Data of services';

  @override
  String get fmPlaceUsers => 'User folders';

  @override
  String get fmPlaceVz => 'Local Proxmox storage';

  @override
  String get fmPlaces => 'Quick access';

  @override
  String get fmPlacesEdit => 'Edit quick access';

  @override
  String get fmPlacesHint => 'Other important folders appear here once the app was connected and found them.';

  @override
  String get fmPlacesOn => 'System';

  @override
  String fmPlacesOwn(String host) {
    return 'Your folders on $host';
  }

  @override
  String get fmPlacesOwnEmpty => 'Add folders you need often. The star in a folder does the same.';

  @override
  String get fmPrevious => 'Previous';

  @override
  String fmProgressOf(int done, int total) {
    return '$done of $total';
  }

  @override
  String get fmRead => 'Read';

  @override
  String get fmRecent => 'Recently opened';

  @override
  String get fmRecentClear => 'Clear history';

  @override
  String get fmRecentCleared => 'History cleared';

  @override
  String get fmRecentEmpty =>
      'Text files you open appear here. Only their place and the time are kept, only on this phone.';

  @override
  String get fmRecentKeep => 'Remember opened files';

  @override
  String get fmRecentOff => 'The history is off. The app does not remember which files you open.';

  @override
  String get fmRecentOptions => 'History options';

  @override
  String get fmRecentRemove => 'Remove from history';

  @override
  String get fmReconnecting => 'Connection lost, trying again …';

  @override
  String get fmRedo => 'Redo';

  @override
  String fmRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unsafe entries left out',
      one: '$count unsafe entry left out',
    );
    return '$_temp0';
  }

  @override
  String get fmRename => 'Rename';

  @override
  String fmRenameTitle(String name) {
    return 'Rename $name';
  }

  @override
  String get fmReplace => 'Replace';

  @override
  String get fmReplaceAll => 'Replace all';

  @override
  String get fmReplaceWith => 'Replace with';

  @override
  String get fmResumeAll => 'Resume all';

  @override
  String fmRetryTransfer(String name) {
    return 'Transfer $name again';
  }

  @override
  String get fmReview => 'Your changes';

  @override
  String fmReviewCount(int added, int removed) {
    return 'Lines added: $added, removed: $removed';
  }

  @override
  String get fmReviewFirst => 'Show changes before saving';

  @override
  String get fmReviewNone => 'Nothing is different';

  @override
  String get fmReviewRough => 'The files differ too much to compare them line by line.';

  @override
  String get fmReviewShow => 'Show changes';

  @override
  String get fmRootHint => 'You work here with the rights of root';

  @override
  String get fmSaveUnknown =>
      'Connection lost. It is not certain whether the file was saved. Your text is still here; save again to find out.';

  @override
  String get fmSaved => 'Saved. The former version was kept.';

  @override
  String get fmSavedNoBackup => 'Saved, without a backup';

  @override
  String get fmSearch => 'Search';

  @override
  String get fmSearchBelow => 'Search subfolders too';

  @override
  String get fmSearchHint => 'Name';

  @override
  String get fmSelectAll => 'Select all';

  @override
  String fmSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count selected', one: '$count selected');
    return '$_temp0';
  }

  @override
  String get fmSetUp => 'Set up';

  @override
  String get fmShowFolder => 'Open folder';

  @override
  String get fmShowPicture => 'Show picture';

  @override
  String get fmShowRights => 'Show permissions and owner';

  @override
  String get fmSkip => 'Leave out';

  @override
  String get fmSkipDenied => 'no permission';

  @override
  String get fmSkipMount => 'another disk';

  @override
  String get fmSkipNetwork => 'network share';

  @override
  String get fmSkipVirtual => 'virtual, takes no space';

  @override
  String fmSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count special files left out',
      one: '$count special file left out',
    );
    return '$_temp0';
  }

  @override
  String get fmSourceChanged => 'the original changed meanwhile';

  @override
  String get fmSpace => 'Storage analysis';

  @override
  String get fmSpaceCut => 'Too many entries: only a part was counted. Start in a subfolder.';

  @override
  String get fmSpaceDirect => 'Files directly in here';

  @override
  String get fmSpaceFolders => 'Folders by size';

  @override
  String get fmSpaceLargestFiles => 'Largest files';

  @override
  String get fmSpaceLargestFolders => 'Largest folders';

  @override
  String get fmSpaceMountsUnknown =>
      'The server does not say what is mounted where. Shares and other disks may be included.';

  @override
  String get fmSpaceNote =>
      'The sizes of the files count, as SFTP reports them. Files with holes, such as disk images of VMs, look larger than the space they take, and hard links count each time. Nothing is changed or deleted.';

  @override
  String get fmSpacePartly => 'partly';

  @override
  String get fmSpaceSkipped => 'Not counted';

  @override
  String fmSpaceSoFar(String files, String size) {
    return '$files so far, $size';
  }

  @override
  String get fmSpaceUpTo => 'One level up';

  @override
  String fmSpaceUsedBy(String path, String size) {
    return '$size in $path';
  }

  @override
  String get fmSpaceVirtual => 'This folder comes from the kernel and takes no space.';

  @override
  String get fmStateConnected => 'connected';

  @override
  String get fmStateOff => 'switched off';

  @override
  String fmStorageMounted(String path) {
    return 'Lies on the mounted storage $path. Other systems may use it too.';
  }

  @override
  String fmStorageShared(String path) {
    return 'Lies on the network storage $path. A change is seen by everyone who uses it.';
  }

  @override
  String fmSwitchServer(String name) {
    return 'Switch to $name';
  }

  @override
  String get fmSwitchServerBody =>
      'This system belongs to another Proxmox server. Switching ends open folders, transfers and terminal sessions.';

  @override
  String fmSwitchServerTitle(String name) {
    return 'Switch to $name?';
  }

  @override
  String get fmSystemsUnknown => 'The systems appear here once the app was connected to this server.';

  @override
  String fmTabCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count tabs', one: '$count tab');
    return '$_temp0';
  }

  @override
  String fmTabOf(String folder, String host) {
    return '$folder on $host';
  }

  @override
  String get fmTabs => 'Open folders';

  @override
  String get fmTarget => 'Points to';

  @override
  String get fmTerminalHere => 'Terminal in this folder';

  @override
  String get fmTerminalHereNot =>
      'The name of this folder is not safe for a command. Open the terminal and go there by hand.';

  @override
  String fmTerminalOf(String name) {
    return 'Terminal of $name';
  }

  @override
  String fmTimeLeft(String time) {
    return '$time left';
  }

  @override
  String get fmTitle => 'Files';

  @override
  String get fmToTrash => 'Move to trash';

  @override
  String get fmToTrashHint => 'Can be restored. Still takes the same space until you empty the trash.';

  @override
  String fmTooLargeToSave(String size) {
    return 'Only files up to $size can be edited here';
  }

  @override
  String get fmTransfers => 'Transfers';

  @override
  String fmTransfersDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transfers finished',
      one: '$count transfer finished',
    );
    return '$_temp0';
  }

  @override
  String fmTransfersFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count failed', one: '$count failed');
    return '$_temp0';
  }

  @override
  String get fmTransfersHint =>
      'Keep the app open while something is transferred. What breaks off can go on later, also after a restart.';

  @override
  String get fmTransfersOk => 'Without errors';

  @override
  String fmTransfersOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open transfers',
      one: '$count open transfer',
    );
    return '$_temp0';
  }

  @override
  String get fmTrash => 'Trash';

  @override
  String fmTrashAbout(String host) {
    return 'Trash of the signed-in user on $host, shared with the desktop if there is one. Nothing in it is ever deleted on its own.';
  }

  @override
  String get fmTrashEmpty => 'The trash is empty';

  @override
  String get fmTrashEmptyDo => 'Empty trash';

  @override
  String get fmTrashEmptyTitle => 'Empty the trash?';

  @override
  String fmTrashFrom(String folder) {
    return 'from $folder';
  }

  @override
  String get fmTrashNoTitle => 'No trash possible here';

  @override
  String get fmTrashNotPrivate =>
      'The app cannot keep a trash there that is safe from other users of the system. You can only delete permanently.';

  @override
  String get fmTrashOtherDisk =>
      'This lies on a network share or another file system without a trash of its own. Moving it away would mean copying everything. You can only delete permanently.';

  @override
  String get fmTrashPurgeBody => 'This deletes for good and cannot be undone.';

  @override
  String get fmTrashRestore => 'Restore';

  @override
  String fmTrashRestored(String folder, String name) {
    return '$name is back in $folder';
  }

  @override
  String fmTrashStays(int count) {
    return 'Stays, cannot be deleted from here: $count';
  }

  @override
  String fmTrashed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries moved to the trash',
      one: '$count entry moved to the trash',
    );
    return '$_temp0';
  }

  @override
  String get fmTwoPanes => 'Two windows';

  @override
  String get fmType => 'Type';

  @override
  String get fmUndo => 'Undo';

  @override
  String fmUnfit(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n names are not possible there and were left out',
      one: '1 name is not possible there and was left out',
    );
    return '$_temp0';
  }

  @override
  String get fmUnpin => 'Unpin';

  @override
  String get fmUnreadableName =>
      'The app cannot represent this name exactly. To be safe, it changes nothing here; use the terminal.';

  @override
  String get fmUnsaved => 'Not saved';

  @override
  String get fmUnsavedBody => 'Your changes to this file are not saved.';

  @override
  String get fmUnsavedTitle => 'Discard changes?';

  @override
  String get fmUpload => 'Upload from the phone';

  @override
  String get fmVerified => 'checked';

  @override
  String get fmVerifyUploads => 'Read uploads back';

  @override
  String get fmVerifyUploadsHint => 'Compares what arrived with the file. Takes the same amount of data again.';

  @override
  String fmVerifying(String amount) {
    return 'Checking $amount';
  }

  @override
  String get fmVersionLoad => 'Load into the editor';

  @override
  String get fmVersionLoaded => 'Loaded into the editor. Save to use it.';

  @override
  String get fmVersions => 'Former versions';

  @override
  String get fmVersionsHint =>
      'They lie as hidden files next to the original, and only its owner can read them. The app never deletes them on its own.';

  @override
  String fmVersionsOf(String name) {
    return 'Former versions of $name';
  }

  @override
  String get fmView => 'View';

  @override
  String get fmWaiting => 'Waiting';

  @override
  String fmWaitingAt(int n) {
    return 'Waiting, place $n';
  }

  @override
  String get fmWorldWritable => 'Every user of the system could change this.';

  @override
  String get fmWrapLines => 'Wrap long lines';

  @override
  String get fmWrite => 'Write';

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
  String get guideHint => 'The app only types the command. You send it with Enter and answer any questions yourself.';

  @override
  String get guideInsert => 'Insert';

  @override
  String get guideNext => 'Next step';

  @override
  String get guidePrevious => 'Previous step';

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
  String mntAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count systems need maintenance',
      one: '1 system needs maintenance',
    );
    return '$_temp0';
  }

  @override
  String get mntAvailable => 'Available updates';

  @override
  String get mntBackupChecking => 'Looking for the last backup …';

  @override
  String get mntBackupFirst => 'Back up first';

  @override
  String get mntBackupLastFailed => 'The last backup failed.';

  @override
  String get mntBackupNone => 'No backup found.';

  @override
  String mntBackupOld(String when) {
    return 'Last backup: $when – not very recent';
  }

  @override
  String mntBackupRecent(String when) {
    return 'Last backup: $when';
  }

  @override
  String get mntBackupSpace => 'The backup storage is getting full. Another backup may not fit.';

  @override
  String get mntBackupUnknown => 'The backup status could not be read.';

  @override
  String get mntBrokenBlock => 'An earlier installation was not completed. Finish it first.';

  @override
  String get mntBrokenPackages => 'Packages not completely installed';

  @override
  String get mntBrokenPackagesHint =>
      'Some packages are only half installed or not configured. This has to be fixed before further updates.';

  @override
  String mntBusy(String program) {
    return 'The package manager is in use ($program). The app waits for it and never removes its lock.';
  }

  @override
  String get mntCertAutoHint =>
      'Proxmox normally renews this certificate by itself. Check the task list of the node if that does not happen.';

  @override
  String get mntCertCustomHint =>
      'This is your own certificate. Renew it the way you installed it (for example ACME); this app then asks you to confirm the new one.';

  @override
  String mntCertExpired(String date) {
    return 'Expired on $date';
  }

  @override
  String get mntCertUnknown => 'Validity unknown';

  @override
  String mntCertValid(String date) {
    return 'Valid until $date';
  }

  @override
  String get mntCertificate => 'Web interface certificate';

  @override
  String get mntCertificates => 'Node certificates';

  @override
  String get mntCertificatesHint => 'See how long they are valid';

  @override
  String get mntCertificatesIntro =>
      'Proxmox renews its own certificates in time. You only have to act if one is about to expire.';

  @override
  String get mntCertificatesTrusted => 'Fingerprints this app accepts';

  @override
  String get mntChangelog => 'Show changelog';

  @override
  String get mntChangelogUnavailable => 'No changelog available for this package.';

  @override
  String get mntCheck => 'Check for updates';

  @override
  String get mntCheckAgain => 'Check again';

  @override
  String mntCheckAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Check $count systems',
      one: 'Check 1 system',
    );
    return '$_temp0';
  }

  @override
  String get mntCheckFailed => 'The last check failed';

  @override
  String get mntCheckFailedHint => 'Check again to see the reason.';

  @override
  String mntCheckedAt(String when) {
    return 'Checked: $when';
  }

  @override
  String get mntChecking => 'Checking for updates …';

  @override
  String mntCheckingAll(int done, int total) {
    return '$done of $total checked';
  }

  @override
  String mntChecksBlocked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count points prevent the upgrade',
      one: '1 point prevents the upgrade',
    );
    return '$_temp0';
  }

  @override
  String mntChecksOk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count checks passed',
      one: '1 check passed',
    );
    return '$_temp0';
  }

  @override
  String get mntChecksPassed => 'All checks passed';

  @override
  String mntChecksWarnings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count points to note',
      one: '1 point to note',
    );
    return '$_temp0';
  }

  @override
  String get mntCkBackports => 'Backports are active';

  @override
  String get mntCkBackportsHint => 'Packages from backports can get in the way. Disable the source for the upgrade.';

  @override
  String get mntCkBackup => 'Backup from the last 24 hours';

  @override
  String get mntCkBackupHint => 'Without a recent successful backup there is no way back.';

  @override
  String get mntCkBootSpace => 'Free space on /boot';

  @override
  String get mntCkBusy => 'Package manager in use';

  @override
  String get mntCkContainer => 'Proxmox can run the new release as a container';

  @override
  String mntCkContainerBad(String version) {
    return 'Your node’s pve-container $version does not know this release yet. The container might not start afterwards. Update the node first.';
  }

  @override
  String get mntCkContainerUnknown =>
      'The version of pve-container could not be read. Make sure the node is up to date.';

  @override
  String get mntCkExcluded => 'Data outside the backup';

  @override
  String get mntCkExcludedHint => 'These volumes are in no backup. Save important data from them separately.';

  @override
  String mntCkFailedUnits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count failed services',
      one: '1 failed service',
    );
    return '$_temp0';
  }

  @override
  String mntCkForeign(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count packages without a source',
      one: '1 package without a source',
    );
    return '$_temp0';
  }

  @override
  String get mntCkForeignHint => 'Installed by hand or left over. They are not upgraded.';

  @override
  String mntCkHeld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count held packages',
      one: '1 held package',
    );
    return '$_temp0';
  }

  @override
  String get mntCkHeldHint => 'Held packages stay on the old version and can block the upgrade.';

  @override
  String get mntCkNesting => 'Container option “Nesting”';

  @override
  String get mntCkNestingHint =>
      'Newer releases need “Nesting” in unprivileged containers, otherwise some services do not start. Enable it in the container options.';

  @override
  String get mntCkNoBroken => 'No incomplete packages';

  @override
  String get mntCkNoHeld => 'No held packages';

  @override
  String get mntCkNoThirdParty => 'No third-party sources';

  @override
  String get mntCkNotVerified => 'Backup not verified';

  @override
  String get mntCkNotVerifiedHint => 'Only Proxmox Backup Server can verify archives. A test restore gives certainty.';

  @override
  String mntCkPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count regular updates pending',
      one: '1 regular update pending',
    );
    return '$_temp0';
  }

  @override
  String get mntCkPendingHint => 'Install the normal updates first.';

  @override
  String get mntCkRebootHint => 'Restart the system before the upgrade.';

  @override
  String get mntCkRoot => 'Root rights';

  @override
  String get mntCkServices => 'Programs with their own upgrade steps';

  @override
  String get mntCkServicesHint =>
      'Databases and runtimes often change their major version. Read their upgrade notes first.';

  @override
  String get mntCkSources => 'Package sources of the distribution';

  @override
  String mntCkSourcesMixed(String names) {
    return 'Sources of another release are active: $names';
  }

  @override
  String get mntCkSourcesNone => 'No package source of the distribution is active.';

  @override
  String get mntCkSpace => 'Free disk space';

  @override
  String get mntCkSpaceUnknown => 'Could not be determined.';

  @override
  String mntCkSpaceValue(String free, String needed) {
    return '$free free, $needed recommended';
  }

  @override
  String get mntCkSystem => 'Supported starting point';

  @override
  String get mntCkSystemBad => 'The system no longer runs the release this upgrade starts from.';

  @override
  String mntCkThirdParty(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count third-party sources',
      one: '1 third-party source',
    );
    return '$_temp0';
  }

  @override
  String get mntCkThirdPartyHint =>
      'Find out whether they already offer packages for the new release. If not, disable them before the upgrade.';

  @override
  String get mntCkUpToDate => 'All regular updates installed';

  @override
  String get mntCkVerified => 'Backup verified';

  @override
  String get mntCkVerifyFailed => 'The backup failed its verification';

  @override
  String get mntConsoleOnlyHint =>
      'On this system, only the package manager itself shows everything that will change, including removed packages and new signing keys. You confirm it in the console:';

  @override
  String get mntConsoleOnlyTitle => 'Install in the console';

  @override
  String mntConsoleTab(String name) {
    return 'Upgrade $name';
  }

  @override
  String get mntDetails => 'Details';

  @override
  String mntDownloadSize(String size) {
    return '$size download';
  }

  @override
  String mntDuration(String duration) {
    return 'Duration: $duration';
  }

  @override
  String get mntFailInterruptedBefore => 'An earlier installation was interrupted and has to be finished first.';

  @override
  String get mntFailLocked => 'Another program was using the package manager. Try again when it is done.';

  @override
  String get mntFailNetwork =>
      'Packages could not be downloaded. Check the network and the package sources of the system.';

  @override
  String get mntFailNoSpace => 'The disk is full. Free some space, then check again.';

  @override
  String get mntFailPackage => 'A package could not be installed. The output shows which one.';

  @override
  String get mntFilterAll => 'All';

  @override
  String get mntFilterEmpty => 'No matching systems.';

  @override
  String get mntFilterKind => 'Filter by type';

  @override
  String get mntFilterOutdated => 'Old release';

  @override
  String get mntFilterProblems => 'Problems';

  @override
  String get mntFilterRestart => 'Restart';

  @override
  String get mntFilterUpdates => 'Updates';

  @override
  String mntFreeSpaceOn(String mount) {
    return 'Free on $mount';
  }

  @override
  String get mntGiveUp => 'Stop looking';

  @override
  String get mntGiveUpHint =>
      'This changes nothing on the system: an installation that is still running continues. Use it when the system was restored, replaced or removed.';

  @override
  String get mntGiveUpTitle => 'Stop looking for the outcome?';

  @override
  String get mntGuided => 'Update several in a row';

  @override
  String get mntGuidedContinue => 'Continue anyway';

  @override
  String get mntGuidedDone => 'All systems done';

  @override
  String get mntGuidedDoneHint => 'Restarts are never done automatically. The overview shows which systems need one.';

  @override
  String get mntGuidedFinish => 'Finish';

  @override
  String get mntGuidedHint =>
      'The app goes through the systems one by one. You confirm each installation; if one fails, the app stops there.';

  @override
  String mntGuidedInstall(String name) {
    return 'Check and update $name';
  }

  @override
  String mntGuidedNext(String name) {
    return 'Continue with $name';
  }

  @override
  String get mntGuidedSkip => 'Skip';

  @override
  String get mntGuidedSkipped => 'Skipped';

  @override
  String mntGuidedStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Start with $count systems',
      one: 'Start with 1 system',
    );
    return '$_temp0';
  }

  @override
  String get mntGuidedStopped => 'This update did not succeed. Look into it before you go on with the next system.';

  @override
  String get mntGuidedTitle => 'Guided maintenance';

  @override
  String get mntGuidedWaiting => 'Waiting for the result …';

  @override
  String get mntHeld => 'Held back by you';

  @override
  String get mntHistory => 'Update history';

  @override
  String get mntHistoryEmpty => 'No updates installed with the app yet.';

  @override
  String get mntHistoryNote => 'Shows updates started with this app on this device.';

  @override
  String get mntImpact => 'What to expect';

  @override
  String get mntImpactDuration => 'Usually 15 to 60 minutes, longer on slow disks.';

  @override
  String get mntImpactLxc => 'The container shares the kernel of the node; no kernel is replaced.';

  @override
  String get mntImpactNoWayBack => 'Going back is only possible by restoring the backup.';

  @override
  String get mntImpactQuestions =>
      'The package manager asks questions, for example about changed configuration files. You decide in the console.';

  @override
  String get mntImpactServices => 'Services stop and restart during the upgrade.';

  @override
  String get mntImpactVm => 'A new kernel is installed and needs a restart at the end.';

  @override
  String get mntIncomplete => 'Incomplete answer';

  @override
  String get mntIncompleteHint =>
      'The answer of the system was cut off. Nothing is shown as up to date because of that. Try again.';

  @override
  String get mntIndexAge => 'Package lists from';

  @override
  String get mntInstall => 'Install updates …';

  @override
  String get mntInstallConfigNote => 'Configuration files you changed stay as they are.';

  @override
  String get mntInstallNodeNote => 'Your instances keep running. The node is not restarted automatically.';

  @override
  String get mntInstallNow => 'Install now';

  @override
  String get mntInstallServicesNote => 'Services may restart briefly. The system itself is not restarted.';

  @override
  String mntInstallTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Install $count updates?',
      one: 'Install 1 update?',
    );
    return '$_temp0';
  }

  @override
  String get mntInstalledVersion => 'Installed version';

  @override
  String get mntJobFailed => 'Installation failed';

  @override
  String get mntJobInterrupted => 'Installation interrupted';

  @override
  String get mntJobInterruptedHint =>
      'The system restarted or the installation was stopped before it finished. Check the system.';

  @override
  String get mntJobLost => 'Outcome could not be determined';

  @override
  String get mntJobLostHint =>
      'The installation may have run completely, partly or not at all. Check the system before you install again.';

  @override
  String get mntJobNotStarted => 'Installation did not start';

  @override
  String get mntJobNotStartedHint => 'The request never reached the system. Nothing was installed.';

  @override
  String get mntJobOtherServer => 'This belongs to a different server than the active one.';

  @override
  String get mntJobPlanChanged => 'The updates have changed';

  @override
  String get mntJobPlanChangedHint =>
      'New package versions appeared after you confirmed. Nothing was installed. Check again.';

  @override
  String get mntJobRunning => 'Updates are being installed';

  @override
  String get mntJobRunningHint =>
      'The installation runs on the system itself. It continues when you close the app or lose the connection.';

  @override
  String get mntJobSucceeded => 'Updates installed';

  @override
  String get mntJobSucceededHint => 'The package manager finished without errors.';

  @override
  String get mntJobUnknown => 'Outcome not known yet';

  @override
  String get mntJobUnknownHint =>
      'It is unclear whether the installation started. The app looks it up as soon as the system answers and does not start it again.';

  @override
  String get mntJobWrongSystem => 'Wrong system';

  @override
  String get mntJobWrongSystemHint => 'The system is not the one you checked. Nothing was installed.';

  @override
  String get mntKeptBack => 'Not installed for now';

  @override
  String mntKeptConfigs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count configuration files kept',
      one: '1 configuration file kept',
    );
    return '$_temp0';
  }

  @override
  String get mntKeptConfigsHint =>
      'The packages brought new versions, but yours were changed and stay active. The new ones are next to them:';

  @override
  String get mntKindNode => 'Proxmox node';

  @override
  String get mntKindSsh => 'SSH host';

  @override
  String mntLastContact(String time) {
    return 'last contact $time';
  }

  @override
  String get mntLinkFailed => 'Not assigned';

  @override
  String get mntLinkVerifying => 'Checking whether it is the right machine …';

  @override
  String mntLinked(String host, String name) {
    return '$host assigned to $name';
  }

  @override
  String mntMinutes(int count) {
    return '$count min';
  }

  @override
  String get mntMore => 'More maintenance';

  @override
  String get mntNewVersion => 'New version';

  @override
  String get mntNoConsole => 'The app has no console for this system. Run the steps in another terminal.';

  @override
  String get mntNoContact => 'No connection to the system';

  @override
  String get mntNoContactHint =>
      'That says nothing about the update: it keeps running on the system. The display continues as soon as the connection is back.';

  @override
  String get mntNoSpaceBlock => 'Not enough free disk space for these updates.';

  @override
  String get mntNotStarted => 'Nothing was installed';

  @override
  String get mntNotStartedCheckAgain => 'The list of updates is outdated. Check again first.';

  @override
  String get mntNotStartedInProgress => 'Another update or check of this system is still running.';

  @override
  String get mntNotStartedRefused =>
      'The system could not start the installation, for example because its disk is full or read-only.';

  @override
  String get mntNotStartedWrongSystem =>
      'The system that answered is not the one you checked. Check again before installing.';

  @override
  String get mntNothingToInstall => 'Everything is up to date.';

  @override
  String get mntOpenConsole => 'Open console';

  @override
  String get mntOrigin => 'Source';

  @override
  String get mntOutput => 'Output';

  @override
  String get mntPackageManager => 'Package manager';

  @override
  String mntPackageNew(String version) {
    return 'New: $version';
  }

  @override
  String get mntPackageRemoved => 'Will be removed';

  @override
  String mntPackages(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count packages', one: '1 package');
    return '$_temp0';
  }

  @override
  String get mntPhaseChecking => 'Checking the result';

  @override
  String get mntPhaseDownloading => 'Downloading';

  @override
  String get mntPhaseInstalling => 'Installing';

  @override
  String get mntPhaseStarting => 'Starting';

  @override
  String get mntPhaseVerifying => 'Verifying system and updates';

  @override
  String get mntPlanFailed => 'The package manager could not work out the updates, so nothing can be installed here.';

  @override
  String get mntProblemAgentDisabled => 'Guest agent switched off';

  @override
  String get mntProblemAgentDisabledHint =>
      'The app reaches a VM through the QEMU guest agent. Install it in the VM, enable it in the VM options and restart the VM – or assign an SSH host.';

  @override
  String get mntProblemAgentExec => 'Guest agent does not allow commands';

  @override
  String get mntProblemAgentExecHint =>
      'The guest agent in the VM is configured to refuse commands. Change that in the VM, or assign an SSH host.';

  @override
  String get mntProblemAgentForbidden => 'Permission for the guest agent missing';

  @override
  String get mntProblemAgentForbiddenHint =>
      'Your sign-in may not run commands through the guest agent. Proxmox VE 9 needs VM.GuestAgent.Unrestricted, version 8 VM.Monitor. Alternatively, assign an SSH host.';

  @override
  String get mntProblemAgentNotRunning => 'Guest agent does not answer';

  @override
  String get mntProblemAgentNotRunningHint =>
      'The guest agent is enabled but not running in the VM. Install or start it there (package qemu-guest-agent) – or assign an SSH host.';

  @override
  String get mntProblemMissing => 'Instance not found';

  @override
  String get mntProblemMissingHint => 'The node does not know this instance. It may have been moved or deleted.';

  @override
  String get mntProblemNoShell => 'No usable shell';

  @override
  String get mntProblemNoShellHint =>
      'The system has no Linux shell the app could use. This is normal for Windows and closed appliances.';

  @override
  String get mntProblemNotLinked => 'Access to the node is missing';

  @override
  String get mntProblemNotLinkedHint =>
      'Containers are updated through their node. Set up the access once; it covers all of them.';

  @override
  String get mntProblemNotRoot => 'Root rights missing';

  @override
  String get mntProblemNotRootHint =>
      'Updates need root rights. Sign in as root, or allow the user sudo without a password on the system.';

  @override
  String get mntProblemSignIn => 'Sign-in needed';

  @override
  String get mntProblemSignInHint => 'The password or passphrase for the SSH host is not stored. Sign in to continue.';

  @override
  String get mntProblemStopped => 'Not running';

  @override
  String get mntProblemStoppedHint =>
      'Updates can only be checked while the instance is running. The app does not start it on its own.';

  @override
  String get mntProblemWindows => 'Windows is not supported';

  @override
  String get mntProblemWindowsHint =>
      'Windows has no dependable official way to install updates through the guest agent. Use Windows Update in the VM.';

  @override
  String get mntProblemWrongMachine => 'This is a different machine';

  @override
  String get mntProblemWrongMachineHint =>
      'The SSH host does not prove to be this system, so nothing is done there. Choose the right host.';

  @override
  String get mntPveAllBackedUp => 'Every instance has a backup';

  @override
  String get mntPveChecking => 'The node runs the official checklist …';

  @override
  String get mntPveGuide => 'Official guide';

  @override
  String get mntPveIncomplete => 'The checklist did not run to its end. Missing problems prove nothing.';

  @override
  String mntPveNoBackup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instances without a backup',
      one: '1 instance without a backup',
    );
    return '$_temp0';
  }

  @override
  String get mntPveNoTool =>
      'Your Proxmox version comes without a checklist for a next major version. So there is nothing to prepare right now.';

  @override
  String get mntPveNotAutomated =>
      'The app deliberately does not run this upgrade: if it breaks, every instance is offline. Follow the official guide, best with direct access to the machine.';

  @override
  String get mntPveReadiness => 'Next Proxmox version';

  @override
  String get mntPveReadinessHint => 'Runs the official checklist, changes nothing';

  @override
  String mntPveResult(String tool) {
    return 'Result of $tool';
  }

  @override
  String get mntRecovery => 'If something goes wrong';

  @override
  String get mntRecoveryGuest =>
      'If the upgrade stops, sign in to the console again and repeat the last step. If the system no longer works, restore the backup from the instance’s backup page.';

  @override
  String get mntRecoverySsh =>
      'If the upgrade stops, connect again and repeat the last step. This system is not backed up by Proxmox: use your own backup if it no longer works.';

  @override
  String get mntRefreshFailed =>
      'The package lists could not be refreshed completely. The updates shown may be outdated.';

  @override
  String mntRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count updates are still pending',
      one: '1 update is still pending',
    );
    return '$_temp0';
  }

  @override
  String mntRemovals(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count packages are removed: $names',
      one: '1 package is removed: $names',
    );
    return '$_temp0';
  }

  @override
  String get mntRepairConfigure => 'Set up pending packages';

  @override
  String get mntRepairFix => 'Install missing dependencies';

  @override
  String get mntRepairOpen => 'Fix in the console';

  @override
  String get mntRepairTitle => 'Finish the installation';

  @override
  String get mntRestartBecause => 'Restart because of';

  @override
  String get mntRestartFlagged => 'Some updates only take effect after a restart.';

  @override
  String get mntRestartKernel => 'A new kernel only becomes active after a restart.';

  @override
  String get mntRestartKernelListed => 'A newer kernel is installed. It is normally used after the next restart.';

  @override
  String get mntRestartNeeded => 'Restart needed';

  @override
  String get mntRestartNotNeeded => 'No restart needed';

  @override
  String get mntRestartRecommended => 'Restart recommended';

  @override
  String get mntRestartServices => 'Some programs still use replaced files. A restart renews all of them at once.';

  @override
  String get mntRestartUnknown => 'Not known whether a restart is needed';

  @override
  String get mntSafety => 'Safety net';

  @override
  String mntSeconds(int count) {
    return '$count s';
  }

  @override
  String get mntSecurity => 'Security';

  @override
  String mntSecurityCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count security updates',
      one: '1 security update',
    );
    return '$_temp0';
  }

  @override
  String get mntSecurityNone => 'No security updates among them';

  @override
  String get mntSecurityUnknown => 'Security updates: not known';

  @override
  String mntShowAllPackages(int count) {
    return 'Show all $count';
  }

  @override
  String get mntSignIn => 'Sign in';

  @override
  String get mntSnapshotNote =>
      'A snapshot is a quick extra way back, but no replacement for a backup: it is on the same storage and lost with it.';

  @override
  String get mntSources => 'Package sources';

  @override
  String get mntSourcesEnterprise =>
      'The enterprise source is active without a subscription. Its updates cannot be loaded.';

  @override
  String get mntSourcesNoProxmox => 'No Proxmox source is active: this node gets no Proxmox updates.';

  @override
  String mntSourcesOk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active sources',
      one: '1 active source',
    );
    return '$_temp0';
  }

  @override
  String mntSpaceFreed(String size) {
    return '$size freed';
  }

  @override
  String mntSpaceUsed(String size) {
    return '$size more disk space';
  }

  @override
  String get mntStale => 'Checked more than a week ago';

  @override
  String get mntStaleServices => 'Services with old files';

  @override
  String mntStaleServicesHint(String names) {
    return 'These programs still use replaced files until they are restarted: $names';
  }

  @override
  String mntStartedAt(String when) {
    return 'Started: $when';
  }

  @override
  String get mntStarting => 'Starting …';

  @override
  String get mntStatusFailed => 'Update failed';

  @override
  String get mntStatusNotChecked => 'Not checked';

  @override
  String get mntStatusProblem => 'Check failed';

  @override
  String get mntStatusRestart => 'Restart needed';

  @override
  String get mntStatusRunning => 'Installing';

  @override
  String get mntStatusUnknownJob => 'Outcome open';

  @override
  String get mntStatusUnsupported => 'Not supported';

  @override
  String get mntStatusUpToDate => 'Up to date';

  @override
  String get mntStepFull => 'Full upgrade';

  @override
  String get mntStepHold => 'Protect the session';

  @override
  String get mntStepHoldHint => 'Run this command again after a lost connection to return to the same session.';

  @override
  String get mntStepInstallUpgrader => 'Install Ubuntu’s upgrade tool';

  @override
  String get mntStepMinimal => 'Minimal upgrade first';

  @override
  String get mntStepRefresh => 'Refresh the package lists';

  @override
  String get mntStepRelease => 'Start the release upgrade';

  @override
  String get mntStepSaveSources => 'Save the package sources';

  @override
  String get mntStepSwitchSources => 'Switch the sources to the new release';

  @override
  String get mntSteps => 'Upgrade steps';

  @override
  String get mntStepsConsoleHint =>
      'Sign in as root in the container console. The console keeps running on the node when your phone loses the connection.';

  @override
  String get mntStepsSshHint =>
      'Without the first step an SSH session ends together with your connection – in the middle of the upgrade.';

  @override
  String mntSumChecked(int checked, int total) {
    return '$checked of $total systems checked';
  }

  @override
  String mntSumFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count failed updates',
      one: '1 failed update',
    );
    return '$_temp0';
  }

  @override
  String get mntSumNone => 'No system checked yet';

  @override
  String get mntSumOk => 'All checked systems are up to date';

  @override
  String mntSumRestart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count restarts needed',
      one: '1 restart needed',
    );
    return '$_temp0';
  }

  @override
  String mntSumRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count updates in progress',
      one: '1 update in progress',
    );
    return '$_temp0';
  }

  @override
  String mntSumSecurity(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count with security updates',
      one: '1 with security updates',
    );
    return '$_temp0';
  }

  @override
  String mntSumUpdates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count systems with updates',
      one: '1 system with updates',
    );
    return '$_temp0';
  }

  @override
  String mntSupportEnded(String date) {
    return 'No security updates since $date';
  }

  @override
  String get mntSupportEndedShort => 'Release no longer supported';

  @override
  String mntSupportEnding(String date) {
    return 'Support ends $date';
  }

  @override
  String get mntSupportEndingShort => 'Support ends soon';

  @override
  String mntSupportLts(String date) {
    return 'Long-term support until $date';
  }

  @override
  String get mntSupportUnknown => 'No support dates known';

  @override
  String mntSupportedUntil(String date) {
    return 'Supported until $date';
  }

  @override
  String get mntSystemGone => 'This system no longer exists on the active server.';

  @override
  String get mntSystems => 'Systems';

  @override
  String get mntTechnicalDetails => 'Technical details';

  @override
  String get mntTemplateDownload => 'Download the new version';

  @override
  String mntTemplateNewer(String version) {
    return 'Version $version available';
  }

  @override
  String get mntTemplates => 'Container templates';

  @override
  String get mntTemplatesCurrent => 'Your templates are up to date';

  @override
  String get mntTemplatesHint => 'Look for newer versions';

  @override
  String get mntTemplatesIntro =>
      'Compares your downloaded templates with the Proxmox catalog. Existing containers are not changed.';

  @override
  String get mntUnlink => 'Remove assignment';

  @override
  String get mntUnmanagedConsoleHint =>
      'The app cannot show or install these packages itself. You can update in the console with the usual command:';

  @override
  String get mntUnmanagedHint => 'This system updates itself or has no package manager the app knows.';

  @override
  String mntUnmanagedTitle(String os) {
    return '$os: no direct updates';
  }

  @override
  String get mntUpdates => 'Updates';

  @override
  String mntUpdatesOf(String name) {
    return 'Updates · $name';
  }

  @override
  String get mntUpgradeBlocked => 'Fix the points marked in red first.';

  @override
  String get mntUpgradeChecking => 'Checking the system …';

  @override
  String get mntUpgradeConfirmBody =>
      'There is no way back except restoring the backup. Services on this system will be interrupted.';

  @override
  String mntUpgradeConfirmTitle(String name, String os, String version) {
    return 'Upgrade $name to $os $version?';
  }

  @override
  String mntUpgradeDone(String os) {
    return 'Now running $os';
  }

  @override
  String get mntUpgradeDoneHint =>
      'All packages are installed. Restart the system and check your services. Keep the backup until everything works.';

  @override
  String get mntUpgradeIntro =>
      'This is not a normal update: the whole system moves to a new release. The app checks and prepares it; you run the upgrade itself in the console.';

  @override
  String get mntUpgradeNone => 'No newer release the app knows a safe way to.';

  @override
  String get mntUpgradeStart => 'Start guided upgrade';

  @override
  String get mntUpgradeSubtitle => 'New release with checks and step-by-step guide';

  @override
  String mntUpgradeTo(String os, String version) {
    return 'Upgrade to $os $version';
  }

  @override
  String get mntUpgradeUnfinished =>
      'The upgrade has begun but is not finished. Continue with the steps in the console; repeating a step does no harm.';

  @override
  String get mntUpgradeVerify => 'Check the result';

  @override
  String get mntUpgrades => 'System upgrades';

  @override
  String mntUpgradesEnded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count systems without support',
      one: '1 system without support',
    );
    return '$_temp0';
  }

  @override
  String get mntUpgradesHint => 'New main versions of Proxmox and your systems';

  @override
  String get mntUpgradesNone =>
      'Nothing due. Checked systems run a supported version, and the app knows no upgrade for them.';

  @override
  String mntUpgradesReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Newer version for $count systems',
      one: 'Newer version for 1 system',
    );
    return '$_temp0';
  }

  @override
  String get mntUpgradesSystems => 'Operating systems';

  @override
  String mntUpgradesUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count systems were not checked yet and are missing here.',
      one: '1 system was not checked yet and is missing here.',
    );
    return '$_temp0';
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
  String get navData => 'Data';

  @override
  String get navMaintenance => 'Maintenance';

  @override
  String get navOverview => 'Overview';

  @override
  String get navSettings => 'Settings';

  @override
  String get navSystems => 'Systems';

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
  String get noServerHint => 'This part belongs to Proxmox VE. Connect your server to use it.';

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
  String get nodeOffline => 'Offline';

  @override
  String get nodePveVersion => 'Proxmox VE';

  @override
  String get nodeReboot => 'Reboot node';

  @override
  String get nodeRebootHint => 'Restarts the host and every running instance on it.';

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
      'Proxmox shuts down the running instances and powers the host off. Instances that do not shut down in time (usually 3 minutes) are switched off by Proxmox. Type the node name to confirm.';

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
      'The app only talks to the Proxmox servers you add and, if you set one up, to your own VPN server. There is no GATGET cloud and no account.';

  @override
  String get privacyPoint3 =>
      'Token secrets, passwords and VPN keys are stored encrypted in the Android Keystore or iOS Keychain and are excluded from backups.';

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
  String get rstActive => 'Restarting …';

  @override
  String rstBlockAccess(String privilege, String path) {
    return 'This sign-in may not restart it. An administrator can grant the privilege $privilege for $path in Proxmox under Datacenter → Permissions.';
  }

  @override
  String get rstBlockBusy =>
      'Packages are being installed on it, or a program asks not to shut down. A restart now could damage the system.';

  @override
  String rstBlockLock(String lock) {
    return 'Locked by Proxmox ($lock). Wait until that operation is finished.';
  }

  @override
  String get rstBlockOther => 'A restart is already under way here.';

  @override
  String get rstBlockStopped => 'It is not running, so there is nothing to restart.';

  @override
  String rstBlockUpdate(String names) {
    return 'Updates are being installed: $names. Wait until that is finished.';
  }

  @override
  String get rstBody =>
      'The system shuts down in an orderly way and starts again. Services on it are unavailable for a moment. Nothing is forced.';

  @override
  String get rstBodyCt =>
      'The container shuts down in an orderly way and starts again. Services on it are unavailable for a moment. Nothing is forced: if it does not shut down, you decide what happens.';

  @override
  String get rstCanClose => 'You can close this. The state stays visible on the page of the system.';

  @override
  String get rstCheckAgain => 'Check again';

  @override
  String get rstChecking => 'Checking what is running …';

  @override
  String get rstConsent => 'Restart anyway and interrupt this';

  @override
  String get rstDone => 'Restarted';

  @override
  String rstDoneHint(String name) {
    return '$name is back. The restart is confirmed.';
  }

  @override
  String get rstFailed => 'Not restarted';

  @override
  String get rstFailedHint => 'The restart did not work.';

  @override
  String get rstForce => 'Switch off and restart …';

  @override
  String rstForceBody(String name) {
    return 'This is like pulling the plug: whatever $name has not saved is lost, and databases can be damaged. Then Proxmox starts it again.';
  }

  @override
  String get rstForceNow => 'Switch off and restart now';

  @override
  String get rstGuestsBusy => 'Software is being installed in a container on it. A restart would interrupt that.';

  @override
  String get rstHangs => 'The container does not shut down';

  @override
  String rstHangsHint(String name) {
    return '$name was still running at the last look; nothing was forced. While the restart waits, Proxmox locks the container for other operations such as backups.';
  }

  @override
  String rstInhibited(String name) {
    return '“$name” asks not to shut down right now.';
  }

  @override
  String get rstKeepWaiting => 'Keep waiting';

  @override
  String rstManaged(String names) {
    return 'Under high availability. The cluster decides whether they move or restart: $names';
  }

  @override
  String get rstNodeBody =>
      'Proxmox shuts down the running instances and restarts the host. Instances that do not shut down in time (usually 3 minutes) are switched off by Proxmox. Afterwards it starts the instances marked “start at boot”. Until then, everything on it is unavailable.';

  @override
  String get rstNotRestarted => 'Probably not restarted';

  @override
  String get rstNotRestartedHint =>
      'There was no clear answer, and the system simply kept running. The request was not sent again.';

  @override
  String get rstNow => 'Restart now';

  @override
  String get rstOffline => 'Restarting …';

  @override
  String get rstOfflineHint =>
      'The connection is gone. That is normal during a restart. The app keeps looking and tells you when the system is back.';

  @override
  String get rstOverdue =>
      'This takes longer than usual. The app keeps looking. If nothing happens, check the machine itself: screen, power, network.';

  @override
  String get rstQuorum =>
      'Without this node the cluster probably loses its majority. Until it is back, the other nodes cannot start or change anything.';

  @override
  String get rstRecheck => 'The situation changed since the check. Please look at it again.';

  @override
  String get rstRequesting => 'Requesting the restart …';

  @override
  String get rstSignIn => 'Sign in to see the result';

  @override
  String get rstSignInHint => 'The password of this SSH host is not stored, so the app cannot look on its own.';

  @override
  String get rstStayedOff => 'Shut down, but not started again';

  @override
  String rstStayedOffHint(String name) {
    return '$name is off. Its last tasks in Proxmox show why. You can start it on its page.';
  }

  @override
  String rstStaysOff(String names) {
    return 'These do not start again on their own: $names';
  }

  @override
  String rstStaysOffUnknown(String names) {
    return 'Could not check whether these start again: $names';
  }

  @override
  String get rstStopping => 'Shutting down …';

  @override
  String get rstStoppingHint => 'Services are stopped in an orderly way, then it starts again.';

  @override
  String get rstStoppingNodeHint => 'The instances are shut down first. That can take several minutes.';

  @override
  String rstTarget(String name) {
    return '$name is asked to restart.';
  }

  @override
  String rstTasks(String tasks) {
    return 'Running right now: $tasks';
  }

  @override
  String get rstTasksPartly =>
      'This sign-in may not see every running task. Make sure no backup or migration is running.';

  @override
  String rstTitle(String name) {
    return 'Restart $name?';
  }

  @override
  String get rstUnreachable => 'Not reachable again yet';

  @override
  String get rstUnreachableHint =>
      'The system went away and did not come back while the app was looking. Check the machine itself: screen, power, network.';

  @override
  String get rstWithdraw => 'Cancel the restart';

  @override
  String get rstWithdrawn => 'Restart cancelled';

  @override
  String rstWithdrawnHint(String name) {
    return '$name was asked to shut down before that, so it may still switch off later. The app would not start it again by itself.';
  }

  @override
  String runningCount(int count) {
    return '$count running';
  }

  @override
  String get saConnections => 'Connections';

  @override
  String get saEmpty => 'Set up your first connection: to a server, a NAS, a cloud or a folder of this phone.';

  @override
  String get saProxmoxHint => 'Adds nodes, containers, VMs, load and backups';

  @override
  String get saSystemsEmpty => 'The systems you reach over SSH appear here.';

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
  String get settingsAppUpdates => 'App updates';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsData => 'Data';

  @override
  String get settingsGeneral => 'General';

  @override
  String get settingsSecurity => 'Security';

  @override
  String get shAdd => 'Add connection';

  @override
  String get shAddressInvalid => 'This is no valid address';

  @override
  String get shAllGood => 'Everything works: the connection, the sign-in and the files.';

  @override
  String get shAppPassword => 'App password';

  @override
  String get shAppPasswordHelp => 'In Nextcloud under Settings › Security. You can withdraw it there at any time.';

  @override
  String get shBrowser => 'Sign in in the browser';

  @override
  String get shBrowserHint =>
      'Nextcloud then makes an app password just for this app, also with two-factor sign-in. The app never sees your real password.';

  @override
  String get shBrowserPinned =>
      'Your browser does not know this certificate and will warn you. Compare it there with the fingerprint you confirmed before you enter your password. Or make an app password in Nextcloud yourself and type it in here.';

  @override
  String get shBrowserWaiting => 'Waiting for you to allow access in the browser …';

  @override
  String get shByHand => 'Enter an app password yourself';

  @override
  String get shCertConfirmed => 'Certificate you confirmed';

  @override
  String get shCertForget => 'Forget certificate';

  @override
  String get shConnectSave => 'Connect and save';

  @override
  String get shDavAddress => 'Address';

  @override
  String get shDavAddressHelp => 'For Nextcloud the address you open in the browser is enough.';

  @override
  String get shDelete => 'Delete connection';

  @override
  String get shDeleteBody =>
      'Only the connection saved in this app goes, with its password. Not a single file is deleted.';

  @override
  String get shDeleteDevice => 'Remove folder';

  @override
  String get shDeleteDeviceBody => 'The app gives back its access to this folder. The files stay where they are.';

  @override
  String get shDiagnose => 'Check connection';

  @override
  String get shDomain => 'Domain';

  @override
  String get shDomainHelp => 'Only for accounts of a Windows domain';

  @override
  String get shEdit => 'Edit connection';

  @override
  String get shEncrypted => 'Only with encryption';

  @override
  String get shEncryptedHint =>
      'Refuses servers without SMB 3 encryption. Without this, content is always protected against changes, and encrypted if the server can.';

  @override
  String get shErrAccount => 'The account may not sign in';

  @override
  String get shErrAccountHint =>
      'It is locked, switched off, or its password has to be changed first. That can only be solved on the server.';

  @override
  String get shErrBusy => 'Too many attempts';

  @override
  String get shErrBusyHint => 'The server asks to wait. Try again in a few minutes.';

  @override
  String get shErrCert => 'Certificate not trusted';

  @override
  String get shErrCertHint =>
      'It is not the one you confirmed, or nobody vouches for it. If you did not change it yourself, do not connect. You can look at it in the settings of the connection.';

  @override
  String get shErrFolder => 'The folder cannot be reached';

  @override
  String get shErrFolderHint =>
      'It was moved or deleted, the memory card is out, or Android took back the permission. Choose the folder again.';

  @override
  String get shErrForbidden => 'No access';

  @override
  String get shErrForbiddenHint => 'The sign-in worked, but this user may not open it.';

  @override
  String get shErrGuest => 'Only signed in as a guest';

  @override
  String get shErrGuestHint =>
      'The server does not know this user and would let you in as a guest, without protection. Check the user name.';

  @override
  String get shErrLostHint => 'The connection broke. Try again.';

  @override
  String get shErrMaintenance => 'The server is in maintenance';

  @override
  String get shErrMaintenanceHint => 'Try again when it is done.';

  @override
  String get shErrMissing => 'Not found on the server';

  @override
  String get shErrMissingHint => 'The share or the address on the server does not exist. Check how it is written.';

  @override
  String get shErrMoved => 'The server sends the app elsewhere';

  @override
  String get shErrMovedHint =>
      'The app does not follow, so that your password reaches only the address you entered. Enter the final address.';

  @override
  String get shErrOld => 'Only SMB 1';

  @override
  String get shErrOldHint =>
      'This server only offers the outdated SMB 1, which is not safe. Turn on SMB 2 or 3 on the server.';

  @override
  String get shErrPassword => 'Password needed';

  @override
  String get shErrPasswordHint => 'There is no saved password for this connection.';

  @override
  String get shErrPlain => 'The server does not encrypt';

  @override
  String get shErrPlainHint =>
      'You asked for encryption, but this server offers none. Turn it on there, or change it in this connection.';

  @override
  String get shErrService => 'Something else answers there';

  @override
  String get shErrServiceHint =>
      'The server can be reached but does not speak this protocol. Check the address and port.';

  @override
  String get shErrSignInHint => 'The server refuses this user name with this password.';

  @override
  String get shErrTampered => 'Something was changed on the way';

  @override
  String get shErrTamperedHint =>
      'An answer did not carry the right signature. The app ended the connection. If that happens again, someone may be interfering.';

  @override
  String get shErrUnsafe => 'No safe connection possible';

  @override
  String get shErrUnsafeHint =>
      'The app and the server did not agree on a safe method. The app does not go below that.';

  @override
  String shExists(String name) {
    return '$name is set up already';
  }

  @override
  String shFactEncrypted(String dialect) {
    return '$dialect, encrypted';
  }

  @override
  String shFactOpen(String dialect) {
    return '$dialect, without any protection (guest)';
  }

  @override
  String shFactSigned(String dialect) {
    return '$dialect, protected against changes, but not encrypted';
  }

  @override
  String get shFindAgain => 'Search again';

  @override
  String get shFindAway =>
      'The app searches your Proxmox systems only if it reaches Proxmox at a private address, at home or through a VPN.';

  @override
  String shFindCount(int count) {
    return '$count found in Proxmox';
  }

  @override
  String get shFindKnown => 'already set up';

  @override
  String get shFindNone => 'Nothing found in Proxmox. Enter the address yourself.';

  @override
  String get shFindNoneCloud => 'Nothing found in Proxmox. Enter the address you open in the browser.';

  @override
  String get shFindRunning => 'Checking your running Proxmox systems …';

  @override
  String get shFindUnsure => 'Not confirmed: check the certificate first';

  @override
  String get shFolderAgain => 'Choose the folder again';

  @override
  String get shFolderOther =>
      'This folder belongs to another app. Choose one of the internal storage, a memory card or a USB drive.';

  @override
  String get shGroup => 'Shares and clouds';

  @override
  String get shGroupDevice => 'This phone';

  @override
  String get shGuest => 'Without a user (guest)';

  @override
  String get shGuestHint =>
      'Guests have no protection: anyone in the same network could read or change what is sent. Only for files that are public anyway.';

  @override
  String get shHomeEmpty =>
      'Manage the files of your servers, NAS and cloud here, and of folders on this phone: over SSH, SMB, WebDAV or through Proxmox.';

  @override
  String get shHttpsOnly => 'Only https:// – otherwise anyone on the way could read your password.';

  @override
  String get shKindDav => 'Nextcloud or WebDAV';

  @override
  String get shKindDavHint => 'Cloud storage over HTTPS';

  @override
  String get shKindDevice => 'Folder on this phone';

  @override
  String get shKindDeviceHint => 'You choose it in Android. The app sees nothing else.';

  @override
  String get shKindProxmox => 'Proxmox system (SSH)';

  @override
  String get shKindProxmoxHint => 'Node, virtual machine or container';

  @override
  String get shKindSmb => 'Network share (SMB)';

  @override
  String get shKindSmbHint => 'NAS, Samba or Windows';

  @override
  String get shKindSsh => 'SSH server (manual)';

  @override
  String get shKindSshHint => 'Files and terminal of a Linux server, NAS or VPS';

  @override
  String get shMore => 'More options';

  @override
  String shNameNotHere(String chars) {
    return 'Not possible on this system: $chars and names such as CON, or a dot or space at the end';
  }

  @override
  String get shNeedsPassword => 'Without a saved password, folder synchronisation in the background is not possible.';

  @override
  String get shNoTrash => 'There is no trash here that this app could use. What is deleted is gone.';

  @override
  String get shNoTrashCloud =>
      'Whether the server keeps deleted files in a trash of its own, the app cannot tell. Do not count on it.';

  @override
  String get shPassword => 'Password';

  @override
  String get shPlaceRoot => 'All files';

  @override
  String get shPlaceShares => 'All shares';

  @override
  String get shSaveAnyway => 'Save without a connection';

  @override
  String get shSaved => 'Connection saved';

  @override
  String get shServer => 'Server';

  @override
  String get shShares => 'Other shares';

  @override
  String get shSharesHelp => 'Names with commas between them, if the server does not list them itself';

  @override
  String get shSmbAddressHelp => 'Name or address, also as \\\\nas\\share. After signing in you see all its shares.';

  @override
  String get shStepCertificate => 'Certificate';

  @override
  String get shStepFiles => 'Files are listed';

  @override
  String get shStepSafe => 'Safe connection agreed';

  @override
  String get shStepService => 'WebDAV answers';

  @override
  String get shUser => 'User name';

  @override
  String get shWhat => 'What do you want to add?';

  @override
  String get sharedStorage => 'Shared storage';

  @override
  String get showAll => 'Show all';

  @override
  String get showInstances => 'Show instances';

  @override
  String get showMore => 'Show more';

  @override
  String get showPassword => 'Show';

  @override
  String get size => 'Size';

  @override
  String get smartFailing => 'Below limit';

  @override
  String get smartNone => 'This drive reports no SMART values, or the account may not read them.';

  @override
  String smartRow(String value, String worst, String limit) {
    return 'Value $value · worst $worst · limit $limit';
  }

  @override
  String get smartTitle => 'SMART values';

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
  String get sshAddressManual => 'Enter another address';

  @override
  String get sshAuthFailedHint =>
      'The server rejected the user name, password or key. Many systems let “root” in only with a key: use a key or another user then.';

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
  String get sshDelete => 'Delete SSH connection';

  @override
  String sshDeleteContainers(String names) {
    return 'These containers open through it and lose this way: $names.';
  }

  @override
  String sshDeleteHostTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get sshDeleteOnly =>
      'Only the connection saved in this app is removed. Nothing is deleted on the server: no files and no containers or virtual machines.';

  @override
  String get sshDeleteSecrets => 'Password, key and the remembered host key go from this device.';

  @override
  String sshDeleteSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count terminal sessions end.',
      one: '1 terminal session ends.',
    );
    return '$_temp0';
  }

  @override
  String sshDeleteSystems(String systems) {
    return 'Used for: $systems. You choose a new connection there next time.';
  }

  @override
  String sshDeleteTabs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open tabs in the file manager close.',
      one: '1 open tab in the file manager closes.',
    );
    return '$_temp0';
  }

  @override
  String sshDeleteTransfers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transfers are not finished and stop.',
      one: '1 transfer is not finished and stops.',
    );
    return '$_temp0';
  }

  @override
  String sshDeleted(String name) {
    return 'Connection $name removed';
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
  String sshHostExists(String name) {
    return 'This connection already exists: $name';
  }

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
  String get sshKindNode => 'Proxmox host';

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
  String sshNoRouteHint(String host) {
    return 'This phone is not in the same network as $host. At home use the Wi-Fi, on the road the VPN, and check whether the VPN covers this address.';
  }

  @override
  String get sshNoRouteTitle => 'No way to this address';

  @override
  String sshNotSshHint(String host) {
    return 'Something answers at $host, but not as SSH. Check the port: SSH usually uses 22, the Proxmox web interface 8006.';
  }

  @override
  String get sshNotSshTitle => 'This is not an SSH server';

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
  String get sshRefusedHint =>
      'The system is reachable, but nothing listens on this port. Check the port, and on the system itself whether the SSH server is installed and running (“systemctl status ssh”). The app does not switch it on for you.';

  @override
  String get sshRefusedTitle => 'No SSH service answers';

  @override
  String get sshRememberPassword => 'Remember password';

  @override
  String get sshRememberPasswordHint => 'Otherwise you are asked on every connection.';

  @override
  String get sshSecretKeep => 'Stored. Leave empty to keep it.';

  @override
  String get sshSecretsStored => 'Passwords and keys are kept only in the encrypted device keystore.';

  @override
  String sshTimeoutHint(String host) {
    return '$host does not answer. It may be switched off, a firewall may block it, or the VPN is missing.';
  }

  @override
  String get sshTrustAndConnect => 'Trust and connect';

  @override
  String sshUnknownNameHint(String host) {
    return 'No address was found for $host. Check the spelling, or enter the IP address. Some names are only known at home or in the VPN.';
  }

  @override
  String get sshUnknownNameTitle => 'This name is unknown';

  @override
  String sshWhichAddress(String name) {
    return 'Which address of $name?';
  }

  @override
  String get sshWhichAddressHint => 'Choose the one that this phone can reach, for example through the VPN.';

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
  String get storageOpen => 'Open storage';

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
  String get syAccess => 'Carry over permissions';

  @override
  String get syAccessHint => 'Otherwise only your user there can read new files.';

  @override
  String get syAdd => 'New sync';

  @override
  String syAlarmEmpty(String name) {
    return '$name has no files any more. Is the disk connected?';
  }

  @override
  String get syAlarmMany => 'Unusually many files would be deleted. Please look at the list first.';

  @override
  String get syBoth => 'Both';

  @override
  String get syBothWays => 'Both ways';

  @override
  String get syBothWaysHint => 'Changes on either side go to the other one.';

  @override
  String get syBusy => 'Another synchronisation is running. Try again in a moment.';

  @override
  String get syCharging => 'Only while charging';

  @override
  String syComparing(String a, String b) {
    return 'Comparing: $a and $b entries so far';
  }

  @override
  String get syConfAsk => 'Ask me';

  @override
  String get syConfBoth => 'Keep both';

  @override
  String syConfFrom(String name) {
    return 'The one from $name stays';
  }

  @override
  String get syConfKept =>
      'The version that loses is kept in the folder “.gatget-removed”, unless you delete for good.';

  @override
  String get syConfNewer => 'The newer one stays';

  @override
  String get syConfirm => 'Really synchronise?';

  @override
  String get syConfirmBody => 'This goes beyond copying new and changed files:';

  @override
  String get syConflict => 'If a file changed on both sides';

  @override
  String get syConflictBody => 'These differ on both sides. Which version stays?';

  @override
  String syConflicts(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n conflicts', one: '1 conflict');
    return '$_temp0';
  }

  @override
  String get syDaily => 'Once a day';

  @override
  String get syDelForever => 'Delete it there for good';

  @override
  String get syDelKeep => 'Move it to “.gatget-removed” there';

  @override
  String get syDelNever => 'Leave it on the other side';

  @override
  String get syDelete => 'Delete sync';

  @override
  String get syDeleteBody => 'The files on both sides stay as they are. Only the settings and the history go.';

  @override
  String get syDeletion => 'If a file was deleted on one side';

  @override
  String get syDirection => 'Direction';

  @override
  String syDoneDeleted(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n deleted', one: '1 deleted');
    return '$_temp0';
  }

  @override
  String get syDoneNothing => 'Nothing to do';

  @override
  String syDoneTo(int n, String name) {
    return '$n to $name';
  }

  @override
  String get syEdit => 'Edit sync';

  @override
  String get syEmpty =>
      'Keep two folders the same: on this phone, a NAS, in a cloud or on a server. Nothing is deleted unless you choose that.';

  @override
  String syEveryHours(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: 'Every $n hours', one: 'Every hour');
    return '$_temp0';
  }

  @override
  String syEveryMinutes(int n) {
    return 'Every $n minutes';
  }

  @override
  String get syExchange => 'Exchange large changed files';

  @override
  String get syExchangeHint =>
      'Over 8 MiB a file cannot be overwritten safely. A new one takes its place: owner and permissions stay, access lists (ACL) do not.';

  @override
  String get syExclude => 'Leave out';

  @override
  String get syExcludeHelp => 'One per line, such as *.tmp, cache/ or photos/raw/*';

  @override
  String get syFilter => 'What takes part';

  @override
  String get syFolderA => 'First folder';

  @override
  String get syFolderB => 'Second folder';

  @override
  String get syForAll => 'For all';

  @override
  String get syHidden => 'Include hidden files';

  @override
  String get syHistory => 'History';

  @override
  String get syLater => 'Later';

  @override
  String get syMaxSize => 'Largest file (MiB)';

  @override
  String get syNested => 'One folder lies inside the other. Choose two separate ones.';

  @override
  String get syNever => 'Only when I tap';

  @override
  String get syNeverRan => 'Not synchronised yet';

  @override
  String get syNoFolders => 'No folders in here';

  @override
  String get syNoLimit => 'Empty means no limit';

  @override
  String get syNotWhole => 'Choose a folder, not everything there is.';

  @override
  String get syNothing => 'There is nothing to do.';

  @override
  String get syNow => 'Synchronise';

  @override
  String syNowOf(String name) {
    return 'Synchronise $name';
  }

  @override
  String get syOneWay => 'One way';

  @override
  String get syOneWayHint => 'The first folder is the original and is never changed.';

  @override
  String syOnlyOpen(String name) {
    return '$name is reached through its Proxmox server. That works only while the app is open and this server is active.';
  }

  @override
  String syPairs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n pairs of folders',
      one: '1 pair of folders',
    );
    return '$_temp0';
  }

  @override
  String syPlanBoth(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n files are kept in both versions',
      one: '1 file is kept in both versions',
    );
    return '$_temp0';
  }

  @override
  String syPlanChanged(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n changed files to $name',
      one: '1 changed file to $name',
    );
    return '$_temp0';
  }

  @override
  String syPlanCompare(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n files of the same size are compared',
      one: '1 file of the same size is compared',
    );
    return '$_temp0';
  }

  @override
  String syPlanDeleted(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n files will be deleted on $name',
      one: '1 file will be deleted on $name',
    );
    return '$_temp0';
  }

  @override
  String syPlanMoved(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n files go to “.gatget-removed” on $name',
      one: '1 file goes to “.gatget-removed” on $name',
    );
    return '$_temp0';
  }

  @override
  String syPlanNew(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n new files to $name',
      one: '1 new file to $name',
    );
    return '$_temp0';
  }

  @override
  String get syPreview => 'Preview';

  @override
  String syProgress(String done, String total) {
    return '$done of $total';
  }

  @override
  String get sySchedule => 'By itself';

  @override
  String get syScheduleHint =>
      'Android decides when exactly. A run may take ten minutes; the next one goes on from there. Nothing alarming, no conflicts and no passwords are decided without you.';

  @override
  String get syScheduled => 'scheduled';

  @override
  String get syStop => 'Stop';

  @override
  String get syStopAlarm => 'Waiting for you: something looks wrong';

  @override
  String get syStopCancelled => 'Stopped';

  @override
  String get syStopGone => 'A folder is not there';

  @override
  String get syStopLost => 'The connection broke; the next run goes on';

  @override
  String get syStopNoHost => 'The connection is missing, or its server is not active';

  @override
  String get syStopOffline => 'Not reachable';

  @override
  String get syStopSignIn => 'Sign-in needed';

  @override
  String get syStopTooMany => 'More than 200,000 files; choose a smaller folder';

  @override
  String get syStopTrust => 'The server proves itself differently than before';

  @override
  String get sySwap => 'Swap folders';

  @override
  String get syTBroken =>
      'Only partly overwritten when a run broke off, and cannot be repaired right now. It is left alone on both sides.';

  @override
  String get syTChanged => 'Changed meanwhile; next time';

  @override
  String get syTDamaged => 'Did not arrive intact and was discarded';

  @override
  String get syTFailed => 'Failed';

  @override
  String get syTKind => 'A file here, a folder there';

  @override
  String get syTLarge => 'Changed and over 8 MiB; see “Exchange large changed files”';

  @override
  String get syTLink => 'A link; those are neither followed nor copied';

  @override
  String get syTName => 'The other side does not allow this name';

  @override
  String get syTPermission => 'Not permitted';

  @override
  String get syTSameName => 'Another name differs only in upper and lower case';

  @override
  String get syTUnreadable => 'Cannot be looked into';

  @override
  String get syTab => 'Sync';

  @override
  String syTrouble(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n left out', one: '1 left out');
    return '$_temp0';
  }

  @override
  String get syUnmetered => 'Not over mobile data';

  @override
  String get syUseFolder => 'Use this folder';

  @override
  String syUsedBy(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n synchronisations will no longer work',
      one: '1 synchronisation will no longer work',
    );
    return '$_temp0';
  }

  @override
  String get syVerify => 'Check every file after copying';

  @override
  String get syVerifyHint => 'Reads back what arrived. That takes the same amount of data again.';

  @override
  String get syVpnHint => 'What is only reachable through the VPN of this app is synchronised while the app is open.';

  @override
  String get syWeekly => 'Once a week';

  @override
  String get syWhere => 'Where is the folder?';

  @override
  String get systemsHint => 'Search name, ID, tag or node';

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
  String get terminalGraphical => 'Graphical console';

  @override
  String get terminalHelp => 'About the terminal';

  @override
  String get terminalHideHint => 'Hide';

  @override
  String get terminalInterrupt => 'Interrupt (Ctrl+C)';

  @override
  String get terminalIntro =>
      'Open a shell on a node or the console of a running container. VMs open their graphical console.';

  @override
  String get terminalIntroSessions =>
      'Sessions stay open while you use other views. The file manager uses the same SSH connections.';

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
  String get vmConsoleDemo => 'The graphical VM console is not available in the demo.';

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
  String vncConnecting(String name) {
    return 'Connecting to $name …';
  }

  @override
  String get vncCtrlAltDel => 'Send Ctrl+Alt+Del';

  @override
  String get vncEnded => 'The console was closed';

  @override
  String get vncHelp => 'Tap to click, hold for a right click, hold and move to drag. Use two fingers to zoom.';

  @override
  String get vncKeyboard => 'Keyboard';

  @override
  String get vncLayout => 'Keyboard layout in the VM';

  @override
  String get vncLayoutDe => 'German';

  @override
  String get vncLayoutFr => 'French';

  @override
  String get vncLayoutUs => 'English (US)';

  @override
  String get vncPaste => 'Type clipboard';

  @override
  String get vncPasteDo => 'Type';

  @override
  String get vncPasteEmpty => 'The clipboard contains no text.';

  @override
  String vncPasteEnters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Enter (⏎) is pressed $count times. In a console this runs commands.',
      one: 'Enter (⏎) is pressed once. In a console this runs commands.',
    );
    return '$_temp0';
  }

  @override
  String vncPasteMissing(String chars) {
    return 'Not on the chosen keyboard, will be left out: $chars';
  }

  @override
  String get vncPasteTitle => 'Type this into the VM?';

  @override
  String vncPasteTooLong(int max) {
    return 'The text is too long. At most $max characters can be typed.';
  }

  @override
  String vncScreen(String name) {
    return 'Screen of $name';
  }

  @override
  String get vncSkipped => 'Some characters do not exist on the chosen keyboard and were left out.';

  @override
  String get vpnAdd => 'Add VPN profile';

  @override
  String get vpnAddFile => 'Import from file or archive';

  @override
  String get vpnAddFileHint => 'Configuration (.conf) or ZIP';

  @override
  String get vpnAddManual => 'Create manually';

  @override
  String get vpnAddManualHint => 'With your own keys';

  @override
  String get vpnAddPeer => 'Add another peer';

  @override
  String get vpnAddQr => 'Scan QR code';

  @override
  String get vpnAddQrHint => 'For example from your FRITZ!Box';

  @override
  String get vpnAddresses => 'Addresses';

  @override
  String get vpnAddressesHint => 'Address of this device in the VPN. Separate several with commas.';

  @override
  String get vpnAdvanced => 'Advanced';

  @override
  String get vpnAllTraffic => 'All traffic of GATGET Node goes through this VPN.';

  @override
  String get vpnAllow => 'Continue';

  @override
  String get vpnAllowedIps => 'Networks behind it';

  @override
  String get vpnAllowedIpsHint => 'Only these go through the VPN, for example 192.168.178.0/24.';

  @override
  String get vpnAssignFirst => 'Assign a server first.';

  @override
  String get vpnAuto => 'Automatic';

  @override
  String vpnAutoFor(String name) {
    return 'Automatic for $name';
  }

  @override
  String get vpnAutoHint => 'Connects only when your server cannot be reached otherwise, and disconnects at home.';

  @override
  String get vpnAutomaticValue => 'Automatic';

  @override
  String get vpnByHandHint =>
      'Without a Proxmox server you connect by hand. All connections of the app then go through the VPN.';

  @override
  String get vpnChoose => 'Which connection?';

  @override
  String get vpnConnect => 'Connect';

  @override
  String get vpnConsentNote =>
      'Android asks once whether GATGET Node may set up a VPN connection. It is used only for the way to your servers.';

  @override
  String get vpnDeleteBody =>
      'The profile and its keys are removed from this device. The connection in your router stays; remove it there as well if you no longer need it.';

  @override
  String vpnDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get vpnDenied =>
      'Android did not allow the VPN. If another app is set to “Always-on VPN”, turn that off in the VPN settings first.';

  @override
  String get vpnDisconnect => 'Disconnect';

  @override
  String get vpnDns => 'DNS servers';

  @override
  String get vpnEditTitle => 'Edit VPN profile';

  @override
  String get vpnEmptyText =>
      'Add the WireGuard connection of your router. When your server cannot be reached directly, GATGET Node then connects on its own.';

  @override
  String get vpnEmptyTitle => 'Your home network, on the go';

  @override
  String get vpnEndpoint => 'VPN server';

  @override
  String get vpnEndpointField => 'Address and port';

  @override
  String get vpnErAddress => 'The address of this device is missing or not valid.';

  @override
  String get vpnErAllowedIps => 'Enter networks such as 192.168.178.0/24.';

  @override
  String get vpnErCameraDenied => 'GATGET Node may not use the camera. Allow it in the app settings, or import a file.';

  @override
  String get vpnErDamaged => 'The archive is damaged.';

  @override
  String get vpnErDns => 'A DNS server is not valid.';

  @override
  String get vpnErDuplicate => 'The same public key occurs twice.';

  @override
  String get vpnErEmpty => 'There is no WireGuard configuration in this archive.';

  @override
  String get vpnErEndpoint => 'Enter an address with port, for example home.example.net:51820.';

  @override
  String vpnErLine(String message, int line) {
    return '$message (line $line)';
  }

  @override
  String get vpnErNoCamera => 'This device has no usable camera.';

  @override
  String get vpnErNoPeer => 'The VPN server with address and networks is missing.';

  @override
  String get vpnErNotConfig => 'This is not a WireGuard configuration.';

  @override
  String get vpnErNumber => 'A number is out of range.';

  @override
  String get vpnErOwnKey => 'The key of the VPN server is the one of this device. Enter the public key of the router.';

  @override
  String get vpnErPrivateKey => 'The private key is missing or not valid.';

  @override
  String get vpnErPsk => 'The preshared key is not valid.';

  @override
  String get vpnErPublicKey => 'The public key is missing or not valid.';

  @override
  String get vpnErSyntax => 'A line is not understood.';

  @override
  String get vpnErTooLarge => 'The file is too large.';

  @override
  String get vpnErUnreadable => 'The file could not be read.';

  @override
  String get vpnErUnsupported => 'This archive is encrypted or of an unknown type.';

  @override
  String get vpnForServers => 'For these servers';

  @override
  String get vpnForServersHint => 'Each server uses one VPN profile.';

  @override
  String get vpnGenerate => 'Generate new key';

  @override
  String get vpnGuide => 'FRITZ!Box guide';

  @override
  String get vpnGuide1 =>
      'On a computer, open fritz.box and check under Internet > MyFRITZ! Account that the FRITZ!Box can be reached from the internet.';

  @override
  String get vpnGuide2 => 'Open Internet > Permit Access > VPN (WireGuard) and choose Add Connection.';

  @override
  String get vpnGuide3 => 'Choose Connect a single device, enter a name such as “GATGET Node”, and confirm.';

  @override
  String get vpnGuide4 => 'The FRITZ!Box shows a QR code. Scan it here. Use this connection on this device only.';

  @override
  String get vpnHandshake => 'Last handshake';

  @override
  String get vpnHomeOnly => 'Only the home network';

  @override
  String get vpnHomeOnlyHint => 'Everything else stays outside the VPN. Recommended.';

  @override
  String get vpnHowKeys => 'Your keys stay encrypted on this device.';

  @override
  String get vpnHowOne =>
      'Android runs one VPN at a time. GATGET Node never disconnects another one unasked. While it is active, the built-in VPN waits.';

  @override
  String get vpnHowOnlyApp => 'Only GATGET Node uses this VPN. Browser and other apps are not affected.';

  @override
  String get vpnHowTitle => 'Good to know';

  @override
  String vpnIgnored(String names) {
    return 'Not used here: $names';
  }

  @override
  String get vpnImportTitle => 'Set up VPN';

  @override
  String get vpnKeepSecret => 'Stored. Leave empty to keep it.';

  @override
  String get vpnKeepalive => 'Persistent keepalive (seconds)';

  @override
  String get vpnListenPort => 'Listen port';

  @override
  String get vpnMtu => 'MTU';

  @override
  String get vpnName => 'Name';

  @override
  String get vpnNetworks => 'Networks';

  @override
  String get vpnNoServer => 'No server assigned';

  @override
  String get vpnNoServersYet => 'You have no server yet. Assign the VPN when you add one.';

  @override
  String vpnNotCovered(String address) {
    return '$address is not in the networks of this VPN. The server cannot be reached this way.';
  }

  @override
  String get vpnOpenSettings => 'VPN settings';

  @override
  String get vpnPeer => 'VPN server (peer)';

  @override
  String get vpnPrAutoOff => 'VPN is not connected';

  @override
  String get vpnPrAutoOffHint => 'The server cannot be reached directly, and the automatic connection is off.';

  @override
  String get vpnPrBehind => 'VPN is up, server does not answer';

  @override
  String get vpnPrBehindHint =>
      'Check that the server is running, and that its address belongs to the networks of the VPN profile.';

  @override
  String get vpnPrConfig => 'VPN profile is not valid';

  @override
  String get vpnPrConfigHint => 'Check the WireGuard settings of the profile.';

  @override
  String get vpnPrConsent => 'Android needs your approval';

  @override
  String get vpnPrConsentHint =>
      'GATGET Node may not set up a VPN at the moment. Android asks again after another VPN app was in use.';

  @override
  String get vpnPrDisplaced => 'Another VPN took over';

  @override
  String get vpnPrDns => 'VPN server not found';

  @override
  String get vpnPrDnsHint =>
      'The address of your router does not resolve. Check its dynamic DNS, for example MyFRITZ!.';

  @override
  String get vpnPrForeign => 'Another device has this address';

  @override
  String get vpnPrForeignHint =>
      'What answers here does not have the certificate of your server. Nothing was sent to it.';

  @override
  String get vpnPrHandshake => 'VPN server does not answer';

  @override
  String get vpnPrHandshakeHint =>
      'Your router may be offline, or this network blocks WireGuard. Also check that the connection still exists in the router.';

  @override
  String get vpnPrKeys => 'VPN keys are missing';

  @override
  String get vpnPrKeysHint =>
      'Android no longer has the keys of this profile. Import it again or enter them in the profile.';

  @override
  String get vpnPrOffline => 'No network';

  @override
  String get vpnPrOfflineHint => 'This device is offline. GATGET Node connects again as soon as there is a network.';

  @override
  String get vpnPrOther => 'Another VPN is active';

  @override
  String get vpnPrOtherHint =>
      'Your Proxmox server cannot be reached through that connection. Turn off the other VPN so that GATGET Node can connect to your home network.';

  @override
  String get vpnPrOtherPlainHint =>
      'Your Proxmox server cannot be reached through that connection. Check the other VPN or turn it off.';

  @override
  String get vpnPrPaused => 'VPN is disconnected';

  @override
  String get vpnPrPausedHint => 'You disconnected it. It stays off until you connect again.';

  @override
  String get vpnPrService => 'VPN could not start';

  @override
  String get vpnPrServiceHint => 'Android did not start the VPN service. Try again.';

  @override
  String get vpnPrUnreachable => 'Server not reachable';

  @override
  String get vpnPrUnreachableHint => 'The server does not answer in your home network. Check that it is running.';

  @override
  String get vpnPrivateKey => 'Private key';

  @override
  String get vpnProfile => 'VPN profile';

  @override
  String get vpnPsk => 'Preshared key';

  @override
  String get vpnPublicKey => 'Public key';

  @override
  String get vpnPublicKeyHint => 'Enter this one in your router.';

  @override
  String get vpnQrPrompt => 'Point the camera at the QR code of the WireGuard connection';

  @override
  String get vpnRemoteAccess => 'Remote access';

  @override
  String get vpnRemoteNone => 'Not set up';

  @override
  String get vpnRemovePeer => 'Remove peer';

  @override
  String get vpnRemovePsk => 'Remove the stored key';

  @override
  String get vpnReplaceBody =>
      'Android runs one VPN at a time. If you connect now, the VPN of the other app ends, and all apps lose it.';

  @override
  String get vpnReplaceDo => 'Disconnect it and connect';

  @override
  String get vpnReplaceTitle => 'Disconnect the other VPN?';

  @override
  String get vpnSaveTest => 'Save and test';

  @override
  String get vpnSaved => 'VPN profile saved';

  @override
  String vpnServerUses(String name) {
    return 'Currently uses $name';
  }

  @override
  String get vpnSetUp => 'Set up remote access';

  @override
  String get vpnShareKeyNote =>
      'Keep the file or QR code safe: it contains the key to your network. Do not use it on a second device.';

  @override
  String get vpnStBlocked => 'Limited by another VPN';

  @override
  String get vpnStDirect => 'Connected directly';

  @override
  String get vpnStLocal => 'Connected locally';

  @override
  String get vpnStOff => 'Not connected';

  @override
  String get vpnStOther => 'Connected via existing VPN';

  @override
  String get vpnStReady => 'Ready';

  @override
  String get vpnStStarting => 'VPN is connecting';

  @override
  String get vpnStTunnel => 'VPN connected';

  @override
  String get vpnStUnreachable => 'Not reachable';

  @override
  String vpnStrayDns(String address) {
    return 'The DNS server $address is not in the networks of this VPN. Names may not be found.';
  }

  @override
  String get vpnSubtitle => 'Reach your home network from anywhere';

  @override
  String vpnSwitches(String name) {
    return 'Switches to $name';
  }

  @override
  String get vpnTest => 'Test connection';

  @override
  String get vpnTestAtHome =>
      'At home this test can fail although all is well: some routers do not answer from the inside. Turn off Wi-Fi and test over mobile data.';

  @override
  String get vpnTestOk => 'It works';

  @override
  String vpnTestOkHint(String name) {
    return '$name was reached through the VPN and identified by its certificate.';
  }

  @override
  String get vpnTesting => 'Testing the connection …';

  @override
  String get vpnThisDevice => 'This device';

  @override
  String get vpnTitle => 'Remote access & VPN';

  @override
  String get vpnTraffic => 'Received / sent';

  @override
  String get vpnUnsupported => 'The built-in VPN is available on Android only.';

  @override
  String get vpnUpHint =>
      'All connections of the app go through the VPN until you disconnect or leave the app for longer.';

  @override
  String vpnViaProfile(String name) {
    return 'Connect via $name';
  }

  @override
  String get vpnWay => 'Way to the server';

  @override
  String get vpnWayDirect => 'Direct';

  @override
  String get vpnWayHint => 'Away from home, the server is reached through a VPN profile.';

  @override
  String get vpnWgSettings => 'WireGuard settings';

  @override
  String wearout(String value) {
    return 'Wear $value';
  }

  @override
  String get welcomeAlone => 'Start without Proxmox';

  @override
  String get welcomeAloneHint => 'You can add Proxmox VE at any time.';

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
  String get welcomeFiles =>
      'Servers, NAS, Nextcloud and folders of this phone in one place: edit, copy and keep in sync.';

  @override
  String get welcomeFilesTitle => 'All your files';

  @override
  String get welcomeProxmox => 'Connect Proxmox VE';

  @override
  String get welcomeSubtitle => 'Proxmox VE, files and terminal for your home server. Open source.';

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
