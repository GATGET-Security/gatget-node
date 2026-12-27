import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_id.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('de'),
    Locale('es'),
    Locale('fr'),
    Locale('id'),
    Locale('pt'),
    Locale('ru'),
    Locale('zh'),
  ];

  /// No description provided for @aboutTagline.
  ///
  /// In en, this message translates to:
  /// **'Free & open-source Proxmox VE client'**
  String get aboutTagline;

  /// No description provided for @accChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get accChange;

  /// No description provided for @accConsole.
  ///
  /// In en, this message translates to:
  /// **'Do it yourself in the Proxmox console'**
  String get accConsole;

  /// No description provided for @accConsoleHint.
  ///
  /// In en, this message translates to:
  /// **'Guided alternative: Proxmox’s own upgrade starts there, and you answer its questions. The app does not follow the result.'**
  String get accConsoleHint;

  /// No description provided for @accFirstTime.
  ///
  /// In en, this message translates to:
  /// **'The first time, the app asks for access to the node {node}. That covers all of its containers.'**
  String accFirstTime(String node);

  /// No description provided for @accMatches.
  ///
  /// In en, this message translates to:
  /// **'seems to be this system'**
  String get accMatches;

  /// No description provided for @accNewSsh.
  ///
  /// In en, this message translates to:
  /// **'New SSH connection'**
  String get accNewSsh;

  /// No description provided for @accNewSshHint.
  ///
  /// In en, this message translates to:
  /// **'Address and name are filled in already'**
  String get accNewSshHint;

  /// No description provided for @accNoShell.
  ///
  /// In en, this message translates to:
  /// **'You are signed in as root, but the Proxmox console of this node gave no usable shell just now. Try again in a few minutes, or use SSH.'**
  String get accNoShell;

  /// No description provided for @accNodeHint.
  ///
  /// In en, this message translates to:
  /// **'To install updates, the app needs root rights on this node once. That also covers all containers on it.'**
  String get accNodeHint;

  /// No description provided for @accNodeRow.
  ///
  /// In en, this message translates to:
  /// **'Set up access to {node}'**
  String accNodeRow(String node);

  /// No description provided for @accNodeRowHint.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Once, for 1 container} other{Once, for {count} containers}}'**
  String accNodeRowHint(int count);

  /// No description provided for @accOrSsh.
  ///
  /// In en, this message translates to:
  /// **'Or permanently through SSH'**
  String get accOrSsh;

  /// No description provided for @accOtherHosts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 other SSH host} other{{count} other SSH hosts}}'**
  String accOtherHosts(int count);

  /// No description provided for @accRootHint.
  ///
  /// In en, this message translates to:
  /// **'Sent only to your Proxmox server and not stored. Applies until the session ends; no SSH needed.'**
  String get accRootHint;

  /// No description provided for @accRootPassword.
  ///
  /// In en, this message translates to:
  /// **'Password of root@pam'**
  String get accRootPassword;

  /// No description provided for @accSetUp.
  ///
  /// In en, this message translates to:
  /// **'Set up access'**
  String get accSetUp;

  /// No description provided for @accTitle.
  ///
  /// In en, this message translates to:
  /// **'Access to {name}'**
  String accTitle(String name);

  /// No description provided for @accVia.
  ///
  /// In en, this message translates to:
  /// **'Access'**
  String get accVia;

  /// No description provided for @accViaAgent.
  ///
  /// In en, this message translates to:
  /// **'QEMU guest agent'**
  String get accViaAgent;

  /// No description provided for @accViaApi.
  ///
  /// In en, this message translates to:
  /// **'Proxmox API (list of updates only)'**
  String get accViaApi;

  /// No description provided for @accViaHost.
  ///
  /// In en, this message translates to:
  /// **'SSH: {name} ({address})'**
  String accViaHost(String name, String address);

  /// No description provided for @accViaRoot.
  ///
  /// In en, this message translates to:
  /// **'Root session of Proxmox, without SSH'**
  String get accViaRoot;

  /// No description provided for @accViaSsh.
  ///
  /// In en, this message translates to:
  /// **'SSH'**
  String get accViaSsh;

  /// No description provided for @accVmHint.
  ///
  /// In en, this message translates to:
  /// **'Choose the SSH connection to this VM. Before using it, the app compares its network addresses (MAC) with the VM configuration.'**
  String get accVmHint;

  /// No description provided for @accessHint.
  ///
  /// In en, this message translates to:
  /// **'Set a root password, an SSH key, or both.'**
  String get accessHint;

  /// No description provided for @actionDone.
  ///
  /// In en, this message translates to:
  /// **'{name}: {action} completed'**
  String actionDone(String action, String name);

  /// No description provided for @actionFailed.
  ///
  /// In en, this message translates to:
  /// **'{action} failed'**
  String actionFailed(String action);

  /// No description provided for @actionReboot.
  ///
  /// In en, this message translates to:
  /// **'Reboot'**
  String get actionReboot;

  /// No description provided for @actionResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get actionResume;

  /// No description provided for @actionShutdown.
  ///
  /// In en, this message translates to:
  /// **'Shut down'**
  String get actionShutdown;

  /// No description provided for @actionStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get actionStart;

  /// No description provided for @actionStop.
  ///
  /// In en, this message translates to:
  /// **'Force stop'**
  String get actionStop;

  /// No description provided for @actionStopHint.
  ///
  /// In en, this message translates to:
  /// **'Like pulling the power plug – unsaved data may be lost.'**
  String get actionStopHint;

  /// No description provided for @actionSuspend.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get actionSuspend;

  /// No description provided for @actions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get actions;

  /// No description provided for @activeServer.
  ///
  /// In en, this message translates to:
  /// **'Active: {name}'**
  String activeServer(String name);

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @addCommandTitle.
  ///
  /// In en, this message translates to:
  /// **'Save command'**
  String get addCommandTitle;

  /// No description provided for @addDemoServer.
  ///
  /// In en, this message translates to:
  /// **'Add demo server'**
  String get addDemoServer;

  /// No description provided for @addDemoServerHint.
  ///
  /// In en, this message translates to:
  /// **'Simulated homelab with sample data'**
  String get addDemoServerHint;

  /// No description provided for @addFavorite.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get addFavorite;

  /// No description provided for @addGib.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addGib;

  /// No description provided for @addInterface.
  ///
  /// In en, this message translates to:
  /// **'Add interface'**
  String get addInterface;

  /// No description provided for @addServer.
  ///
  /// In en, this message translates to:
  /// **'Add server'**
  String get addServer;

  /// No description provided for @addServerIntro.
  ///
  /// In en, this message translates to:
  /// **'Connect directly to your Proxmox VE server. No cloud, no account – your data stays between this device and your server.'**
  String get addServerIntro;

  /// No description provided for @addressHelper.
  ///
  /// In en, this message translates to:
  /// **'IP address or hostname, optionally with port (default 8006)'**
  String get addressHelper;

  /// No description provided for @addressInsecure.
  ///
  /// In en, this message translates to:
  /// **'Unencrypted HTTP is not supported. Proxmox always uses HTTPS.'**
  String get addressInsecure;

  /// No description provided for @addressInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid address'**
  String get addressInvalid;

  /// No description provided for @addressLabel.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get addressLabel;

  /// No description provided for @addressRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter the server address'**
  String get addressRequired;

  /// No description provided for @addresses.
  ///
  /// In en, this message translates to:
  /// **'IP addresses'**
  String get addresses;

  /// No description provided for @addressesNoAgent.
  ///
  /// In en, this message translates to:
  /// **'No addresses reported. Install and enable the QEMU guest agent to see VM addresses.'**
  String get addressesNoAgent;

  /// No description provided for @addressesNone.
  ///
  /// In en, this message translates to:
  /// **'No IP addresses reported'**
  String get addressesNone;

  /// No description provided for @addressesStopped.
  ///
  /// In en, this message translates to:
  /// **'Start the instance to see its addresses'**
  String get addressesStopped;

  /// No description provided for @alertBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup of {name} failed'**
  String alertBackupFailed(String name);

  /// No description provided for @alertBackupJobFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup job on {node} failed'**
  String alertBackupJobFailed(String node);

  /// No description provided for @alertBackupOverdue.
  ///
  /// In en, this message translates to:
  /// **'Backup of {name} is overdue'**
  String alertBackupOverdue(String name);

  /// No description provided for @alertConnection.
  ///
  /// In en, this message translates to:
  /// **'Server not reachable'**
  String get alertConnection;

  /// No description provided for @alertDiskFailed.
  ///
  /// In en, this message translates to:
  /// **'{disk}: SMART check failed'**
  String alertDiskFailed(String disk);

  /// No description provided for @alertDiskTemperature.
  ///
  /// In en, this message translates to:
  /// **'{disk} is running hot'**
  String alertDiskTemperature(String disk);

  /// No description provided for @alertDiskWear.
  ///
  /// In en, this message translates to:
  /// **'{disk}: {used} % of rated life used'**
  String alertDiskWear(String disk, int used);

  /// No description provided for @alertNodeOffline.
  ///
  /// In en, this message translates to:
  /// **'Node {node} is offline'**
  String alertNodeOffline(String node);

  /// No description provided for @alertNodeOfflineHint.
  ///
  /// In en, this message translates to:
  /// **'Its instances are not reachable through this cluster'**
  String get alertNodeOfflineHint;

  /// No description provided for @alertStorageFull.
  ///
  /// In en, this message translates to:
  /// **'{storage} is {percent} full'**
  String alertStorageFull(String storage, String percent);

  /// No description provided for @alertZfs.
  ///
  /// In en, this message translates to:
  /// **'ZFS pool {pool} is {health}'**
  String alertZfs(String pool, String health);

  /// No description provided for @alertsCollapse.
  ///
  /// In en, this message translates to:
  /// **'Hide alerts'**
  String get alertsCollapse;

  /// No description provided for @alertsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 notice} other{{count} notices}}'**
  String alertsCount(int count);

  /// No description provided for @alertsCritical.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 alert} other{{count} alerts}}'**
  String alertsCritical(int count);

  /// No description provided for @alertsExpand.
  ///
  /// In en, this message translates to:
  /// **'Show alerts'**
  String get alertsExpand;

  /// No description provided for @alertsSummaryCritical.
  ///
  /// In en, this message translates to:
  /// **'{count} critical'**
  String alertsSummaryCritical(int count);

  /// No description provided for @alertsSummaryInfo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 notice} other{{count} notices}}'**
  String alertsSummaryInfo(int count);

  /// No description provided for @alertsSummaryWarning.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 warning} other{{count} warnings}}'**
  String alertsSummaryWarning(int count);

  /// No description provided for @allocated.
  ///
  /// In en, this message translates to:
  /// **'{size} allocated'**
  String allocated(String size);

  /// No description provided for @alreadyDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Already on this storage'**
  String get alreadyDownloaded;

  /// No description provided for @andMore.
  ///
  /// In en, this message translates to:
  /// **'… and {count} more'**
  String andMore(int count);

  /// No description provided for @appLockHint.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint, face or device PIN when opening the app'**
  String get appLockHint;

  /// No description provided for @appLockTitle.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get appLockTitle;

  /// No description provided for @appLockUnsupported.
  ///
  /// In en, this message translates to:
  /// **'No screen lock is set up on this device.'**
  String get appLockUnsupported;

  /// No description provided for @architecture.
  ///
  /// In en, this message translates to:
  /// **'Architecture'**
  String get architecture;

  /// No description provided for @archiveCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no archives} =1{1 archive} other{{count} archives}}'**
  String archiveCount(int count);

  /// No description provided for @archiveDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete archive'**
  String get archiveDelete;

  /// No description provided for @archiveDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The archive is deleted permanently. It cannot be restored afterwards.'**
  String get archiveDeleteBody;

  /// No description provided for @archiveDeleteHint.
  ///
  /// In en, this message translates to:
  /// **'Removes this archive permanently.'**
  String get archiveDeleteHint;

  /// No description provided for @archiveDeleteProtected.
  ///
  /// In en, this message translates to:
  /// **'Protected archives cannot be deleted. Remove the protection first.'**
  String get archiveDeleteProtected;

  /// No description provided for @archiveDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete backup of {name}?'**
  String archiveDeleteTitle(String name);

  /// No description provided for @archiveDeleted.
  ///
  /// In en, this message translates to:
  /// **'Archive deleted'**
  String get archiveDeleted;

  /// No description provided for @archiveEncrypted.
  ///
  /// In en, this message translates to:
  /// **'encrypted'**
  String get archiveEncrypted;

  /// No description provided for @archiveProtect.
  ///
  /// In en, this message translates to:
  /// **'Protect'**
  String get archiveProtect;

  /// No description provided for @archiveProtectHint.
  ///
  /// In en, this message translates to:
  /// **'Never removed by retention rules or clean-ups.'**
  String get archiveProtectHint;

  /// No description provided for @archiveProtected.
  ///
  /// In en, this message translates to:
  /// **'Protected'**
  String get archiveProtected;

  /// No description provided for @archiveProtectedDone.
  ///
  /// In en, this message translates to:
  /// **'Archive protected'**
  String get archiveProtectedDone;

  /// No description provided for @archiveUnprotect.
  ///
  /// In en, this message translates to:
  /// **'Remove protection'**
  String get archiveUnprotect;

  /// No description provided for @archiveUnprotectBody.
  ///
  /// In en, this message translates to:
  /// **'Without protection, the next backup run or clean-up may delete this archive according to the retention rules.'**
  String get archiveUnprotectBody;

  /// No description provided for @archiveUnprotectHint.
  ///
  /// In en, this message translates to:
  /// **'Retention rules may remove it afterwards.'**
  String get archiveUnprotectHint;

  /// No description provided for @archiveUnprotectedDone.
  ///
  /// In en, this message translates to:
  /// **'Protection removed'**
  String get archiveUnprotectedDone;

  /// No description provided for @archivesSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 archive} other{{count} archives}} · {size}'**
  String archivesSummary(int count, String size);

  /// No description provided for @authApiToken.
  ///
  /// In en, this message translates to:
  /// **'API token'**
  String get authApiToken;

  /// No description provided for @authMethodLabel.
  ///
  /// In en, this message translates to:
  /// **'Sign in with'**
  String get authMethodLabel;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @backupAllExcept.
  ///
  /// In en, this message translates to:
  /// **'All except {ids}'**
  String backupAllExcept(String ids);

  /// No description provided for @backupAllGuests.
  ///
  /// In en, this message translates to:
  /// **'All instances'**
  String get backupAllGuests;

  /// No description provided for @backupAllNodes.
  ///
  /// In en, this message translates to:
  /// **'All nodes'**
  String get backupAllNodes;

  /// No description provided for @backupComment.
  ///
  /// In en, this message translates to:
  /// **'Comment'**
  String get backupComment;

  /// No description provided for @backupCoverageUnknown.
  ///
  /// In en, this message translates to:
  /// **'job assignment unknown'**
  String get backupCoverageUnknown;

  /// No description provided for @backupDone.
  ///
  /// In en, this message translates to:
  /// **'Backup of {name} completed'**
  String backupDone(String name);

  /// No description provided for @backupExcludeHint.
  ///
  /// In en, this message translates to:
  /// **'Exclude (optional):'**
  String get backupExcludeHint;

  /// No description provided for @backupHealthFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get backupHealthFailed;

  /// No description provided for @backupHealthNoArchive.
  ///
  /// In en, this message translates to:
  /// **'No archive'**
  String get backupHealthNoArchive;

  /// No description provided for @backupHealthNotCovered.
  ///
  /// In en, this message translates to:
  /// **'No job'**
  String get backupHealthNotCovered;

  /// No description provided for @backupHealthOk.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get backupHealthOk;

  /// No description provided for @backupHealthOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get backupHealthOverdue;

  /// No description provided for @backupHint.
  ///
  /// In en, this message translates to:
  /// **'Snapshot mode with zstd compression. The instance keeps running.'**
  String get backupHint;

  /// No description provided for @backupIncludeHint.
  ///
  /// In en, this message translates to:
  /// **'Back up these instances:'**
  String get backupIncludeHint;

  /// No description provided for @backupIncompleteNote.
  ///
  /// In en, this message translates to:
  /// **'Some backup data could not be read (missing permissions or an unavailable storage). Those parts are shown as unknown – not as missing.'**
  String get backupIncompleteNote;

  /// No description provided for @backupJobDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable {id}'**
  String backupJobDisable(String id);

  /// No description provided for @backupJobDisabled.
  ///
  /// In en, this message translates to:
  /// **'disabled'**
  String get backupJobDisabled;

  /// No description provided for @backupJobDisabledDone.
  ///
  /// In en, this message translates to:
  /// **'{id} disabled'**
  String backupJobDisabledDone(String id);

  /// No description provided for @backupJobEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit job'**
  String get backupJobEdit;

  /// No description provided for @backupJobEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable {id}'**
  String backupJobEnable(String id);

  /// No description provided for @backupJobEnabled.
  ///
  /// In en, this message translates to:
  /// **'{id} enabled'**
  String backupJobEnabled(String id);

  /// No description provided for @backupJobNew.
  ///
  /// In en, this message translates to:
  /// **'New job'**
  String get backupJobNew;

  /// No description provided for @backupJobOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get backupJobOptions;

  /// No description provided for @backupJobSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup job saved'**
  String get backupJobSaved;

  /// No description provided for @backupJobStartedOn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Backup started on 1 node} other{Backup started on {count} nodes}} – follow it in the task list.'**
  String backupJobStartedOn(int count);

  /// No description provided for @backupJobs.
  ///
  /// In en, this message translates to:
  /// **'Backup jobs'**
  String get backupJobs;

  /// No description provided for @backupJobsUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Backup jobs could not be read. Reading them needs Sys.Audit on /.'**
  String get backupJobsUnreadable;

  /// No description provided for @backupLastRun.
  ///
  /// In en, this message translates to:
  /// **'Last run'**
  String get backupLastRun;

  /// No description provided for @backupLastTaskFailed.
  ///
  /// In en, this message translates to:
  /// **'backup failed {when}'**
  String backupLastTaskFailed(String when);

  /// No description provided for @backupLatestArchive.
  ///
  /// In en, this message translates to:
  /// **'Latest {when} on {storage}'**
  String backupLatestArchive(String when, String storage);

  /// No description provided for @backupModeSnapshot.
  ///
  /// In en, this message translates to:
  /// **'Snapshot'**
  String get backupModeSnapshot;

  /// No description provided for @backupModeStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get backupModeStop;

  /// No description provided for @backupModeSuspend.
  ///
  /// In en, this message translates to:
  /// **'Suspend'**
  String get backupModeSuspend;

  /// No description provided for @backupNextRun.
  ///
  /// In en, this message translates to:
  /// **'Next run'**
  String get backupNextRun;

  /// No description provided for @backupNextRuns.
  ///
  /// In en, this message translates to:
  /// **'Next: {times}'**
  String backupNextRuns(String times);

  /// No description provided for @backupNoArchiveFound.
  ///
  /// In en, this message translates to:
  /// **'No archive found'**
  String get backupNoArchiveFound;

  /// No description provided for @backupNoJobs.
  ///
  /// In en, this message translates to:
  /// **'No backup jobs yet. Without a job, Proxmox backs up nothing automatically.'**
  String get backupNoJobs;

  /// No description provided for @backupNoProblems.
  ///
  /// In en, this message translates to:
  /// **'No backup problems found.'**
  String get backupNoProblems;

  /// No description provided for @backupNoStorage.
  ///
  /// In en, this message translates to:
  /// **'No backup storage is available on this node.'**
  String get backupNoStorage;

  /// No description provided for @backupNoTargets.
  ///
  /// In en, this message translates to:
  /// **'No storage for backups found.'**
  String get backupNoTargets;

  /// No description provided for @backupOnNode.
  ///
  /// In en, this message translates to:
  /// **'only on {node}'**
  String backupOnNode(String node);

  /// No description provided for @backupPickAtLeastOne.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one instance.'**
  String get backupPickAtLeastOne;

  /// No description provided for @backupPickGuest.
  ///
  /// In en, this message translates to:
  /// **'Back up which instance?'**
  String get backupPickGuest;

  /// No description provided for @backupPool.
  ///
  /// In en, this message translates to:
  /// **'Pool {pool}'**
  String backupPool(String pool);

  /// No description provided for @backupPoolName.
  ///
  /// In en, this message translates to:
  /// **'Pool name'**
  String get backupPoolName;

  /// No description provided for @backupProblemsOnly.
  ///
  /// In en, this message translates to:
  /// **'Problems'**
  String get backupProblemsOnly;

  /// No description provided for @backupRecentRuns.
  ///
  /// In en, this message translates to:
  /// **'Recent backup tasks'**
  String get backupRecentRuns;

  /// No description provided for @backupRunNodes.
  ///
  /// In en, this message translates to:
  /// **'Nodes: {nodes}'**
  String backupRunNodes(String nodes);

  /// No description provided for @backupRunNow.
  ///
  /// In en, this message translates to:
  /// **'Run now'**
  String get backupRunNow;

  /// No description provided for @backupRunNowBody.
  ///
  /// In en, this message translates to:
  /// **'Starts the job once with its saved settings. The schedule stays unchanged.'**
  String get backupRunNowBody;

  /// No description provided for @backupRunNowTitle.
  ///
  /// In en, this message translates to:
  /// **'Run „{name}“ now?'**
  String backupRunNowTitle(String name);

  /// No description provided for @backupScheduleCustom.
  ///
  /// In en, this message translates to:
  /// **'Schedule (Proxmox format)'**
  String get backupScheduleCustom;

  /// No description provided for @backupScheduleHelp.
  ///
  /// In en, this message translates to:
  /// **'e.g. 03:00 · mon..fri 22:30 · sat,sun 04:00'**
  String get backupScheduleHelp;

  /// No description provided for @backupScheduleLabel.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get backupScheduleLabel;

  /// No description provided for @backupSchedulePreviewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No preview for this schedule – Proxmox checks it when saving.'**
  String get backupSchedulePreviewUnavailable;

  /// No description provided for @backupScheduleZone.
  ///
  /// In en, this message translates to:
  /// **'Proxmox runs it in the server time zone ({zone}); times above are shown in your device time.'**
  String backupScheduleZone(String zone);

  /// No description provided for @backupSelectAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get backupSelectAll;

  /// No description provided for @backupSelectInclude.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get backupSelectInclude;

  /// No description provided for @backupSelectPool.
  ///
  /// In en, this message translates to:
  /// **'Pool'**
  String get backupSelectPool;

  /// No description provided for @backupSelection.
  ///
  /// In en, this message translates to:
  /// **'Instances'**
  String get backupSelection;

  /// No description provided for @backupStatusExplained.
  ///
  /// In en, this message translates to:
  /// **'“Current” means a recent archive exists. Whether it can be restored is only confirmed for archives Proxmox Backup Server verified. Failures are only assigned to an instance when the task belongs to it alone.'**
  String get backupStatusExplained;

  /// No description provided for @backupTabArchives.
  ///
  /// In en, this message translates to:
  /// **'Archives'**
  String get backupTabArchives;

  /// No description provided for @backupTabGuests.
  ///
  /// In en, this message translates to:
  /// **'Instances'**
  String get backupTabGuests;

  /// No description provided for @backupTabJobs.
  ///
  /// In en, this message translates to:
  /// **'Jobs'**
  String get backupTabJobs;

  /// No description provided for @backupTarget.
  ///
  /// In en, this message translates to:
  /// **'Target storage'**
  String get backupTarget;

  /// No description provided for @backupTargets.
  ///
  /// In en, this message translates to:
  /// **'Backup targets'**
  String get backupTargets;

  /// No description provided for @backupTimezone.
  ///
  /// In en, this message translates to:
  /// **'Time zone'**
  String get backupTimezone;

  /// No description provided for @backupTitle.
  ///
  /// In en, this message translates to:
  /// **'Back up {name}'**
  String backupTitle(String name);

  /// No description provided for @backups.
  ///
  /// In en, this message translates to:
  /// **'Backups'**
  String get backups;

  /// No description provided for @balloonAboveMemory.
  ///
  /// In en, this message translates to:
  /// **'The minimum memory (ballooning, {balloon} MiB) is larger than the new memory size. Lower it in the web interface first.'**
  String balloonAboveMemory(int balloon);

  /// No description provided for @bootCdFirst.
  ///
  /// In en, this message translates to:
  /// **'CD/ISO first'**
  String get bootCdFirst;

  /// No description provided for @bootCdFirstHint.
  ///
  /// In en, this message translates to:
  /// **'Always boots the ISO; change it after installing'**
  String get bootCdFirstHint;

  /// No description provided for @bootDiskFirst.
  ///
  /// In en, this message translates to:
  /// **'Disk first'**
  String get bootDiskFirst;

  /// No description provided for @bootDiskFirstHint.
  ///
  /// In en, this message translates to:
  /// **'Boots the installer only while the disk is empty'**
  String get bootDiskFirstHint;

  /// No description provided for @bootOrder.
  ///
  /// In en, this message translates to:
  /// **'Boot order'**
  String get bootOrder;

  /// No description provided for @bridge.
  ///
  /// In en, this message translates to:
  /// **'Bridge {bridge}'**
  String bridge(String bridge);

  /// No description provided for @bridgeLabel.
  ///
  /// In en, this message translates to:
  /// **'Bridge'**
  String get bridgeLabel;

  /// No description provided for @browserVpnAnyway.
  ///
  /// In en, this message translates to:
  /// **'Open browser anyway'**
  String get browserVpnAnyway;

  /// No description provided for @browserVpnBody.
  ///
  /// In en, this message translates to:
  /// **'The VPN belongs to GATGET Node only. The browser reaches the server just at home or through another VPN. The console in the app works here as well.'**
  String get browserVpnBody;

  /// No description provided for @browserVpnConsole.
  ///
  /// In en, this message translates to:
  /// **'Open console in the app'**
  String get browserVpnConsole;

  /// No description provided for @browserVpnTitle.
  ///
  /// In en, this message translates to:
  /// **'The browser cannot use this VPN'**
  String get browserVpnTitle;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @certChangedBody.
  ///
  /// In en, this message translates to:
  /// **'The certificate of {host} differs from the one you trusted before. This happens after a certificate renewal – or during an attack. Only continue if you changed the certificate yourself.'**
  String certChangedBody(String host);

  /// No description provided for @certChangedTitle.
  ///
  /// In en, this message translates to:
  /// **'Certificate changed'**
  String get certChangedTitle;

  /// No description provided for @certCompareHint.
  ///
  /// In en, this message translates to:
  /// **'Compare the fingerprint with the Proxmox web interface: Node → System → Certificates.'**
  String get certCompareHint;

  /// No description provided for @certExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get certExpired;

  /// No description provided for @certFingerprint.
  ///
  /// In en, this message translates to:
  /// **'SHA-256 fingerprint'**
  String get certFingerprint;

  /// No description provided for @certIssuer.
  ///
  /// In en, this message translates to:
  /// **'Issuer'**
  String get certIssuer;

  /// No description provided for @certReviewAction.
  ///
  /// In en, this message translates to:
  /// **'Review certificate'**
  String get certReviewAction;

  /// No description provided for @certReviewBody.
  ///
  /// In en, this message translates to:
  /// **'{host} uses a certificate that is not signed by a known authority. That is normal for Proxmox, which creates a self-signed certificate during installation.'**
  String certReviewBody(String host);

  /// No description provided for @certReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Trust this certificate?'**
  String get certReviewTitle;

  /// No description provided for @certSelfSigned.
  ///
  /// In en, this message translates to:
  /// **'Self-signed'**
  String get certSelfSigned;

  /// No description provided for @certSubject.
  ///
  /// In en, this message translates to:
  /// **'Issued to'**
  String get certSubject;

  /// No description provided for @certTrust.
  ///
  /// In en, this message translates to:
  /// **'Trust and connect'**
  String get certTrust;

  /// No description provided for @certTrustNew.
  ///
  /// In en, this message translates to:
  /// **'Trust new certificate'**
  String get certTrustNew;

  /// No description provided for @certType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get certType;

  /// No description provided for @certUnconfirmedBody.
  ///
  /// In en, this message translates to:
  /// **'{host} is already saved, but nobody has confirmed this certificate yet, and no known authority signed it. If the server had a trusted certificate until now, someone may be intercepting the connection. Compare the fingerprint before you continue.'**
  String certUnconfirmedBody(String host);

  /// No description provided for @certValidUntil.
  ///
  /// In en, this message translates to:
  /// **'Valid until'**
  String get certValidUntil;

  /// No description provided for @certificatePinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned – only exactly this certificate is accepted:'**
  String get certificatePinned;

  /// No description provided for @certificateSystemTrusted.
  ///
  /// In en, this message translates to:
  /// **'Uses a certificate trusted by the system (e.g. Let\'s Encrypt). Nothing pinned.'**
  String get certificateSystemTrusted;

  /// No description provided for @certificatesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No servers added yet'**
  String get certificatesEmpty;

  /// No description provided for @certificatesIntro.
  ///
  /// In en, this message translates to:
  /// **'Self-signed certificates are trusted on first use and pinned afterwards. If a server later presents a different certificate, GATGET Node refuses the connection and asks you.'**
  String get certificatesIntro;

  /// No description provided for @certificatesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Trusted server certificates'**
  String get certificatesSubtitle;

  /// No description provided for @certificatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Certificates'**
  String get certificatesTitle;

  /// No description provided for @checksum.
  ///
  /// In en, this message translates to:
  /// **'Checksum'**
  String get checksum;

  /// No description provided for @checksumHint.
  ///
  /// In en, this message translates to:
  /// **'Proxmox verifies the file after the download and deletes it if the checksum does not match.'**
  String get checksumHint;

  /// No description provided for @checksumOptional.
  ///
  /// In en, this message translates to:
  /// **'Checksum (recommended)'**
  String get checksumOptional;

  /// No description provided for @chooseTemplate.
  ///
  /// In en, this message translates to:
  /// **'Choose a template'**
  String get chooseTemplate;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @clone.
  ///
  /// In en, this message translates to:
  /// **'Clone'**
  String get clone;

  /// No description provided for @cloneDone.
  ///
  /// In en, this message translates to:
  /// **'{name} ({vmid}) created'**
  String cloneDone(String name, int vmid);

  /// No description provided for @cloneHint.
  ///
  /// In en, this message translates to:
  /// **'Create a full copy'**
  String get cloneHint;

  /// No description provided for @cloneMode.
  ///
  /// In en, this message translates to:
  /// **'Clone type'**
  String get cloneMode;

  /// No description provided for @cloneOf.
  ///
  /// In en, this message translates to:
  /// **'Clone {name}'**
  String cloneOf(String name);

  /// No description provided for @cloneRunningHint.
  ///
  /// In en, this message translates to:
  /// **'The instance is running. Containers can only be cloned while running if their storage supports snapshots.'**
  String get cloneRunningHint;

  /// No description provided for @cloneTemplateHint.
  ///
  /// In en, this message translates to:
  /// **'Create an instance from this template'**
  String get cloneTemplateHint;

  /// No description provided for @cloneTitle.
  ///
  /// In en, this message translates to:
  /// **'Clone {name} to {vmid}'**
  String cloneTitle(String name, int vmid);

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @commandInserted.
  ///
  /// In en, this message translates to:
  /// **'Inserted. Press Enter to run it.'**
  String get commandInserted;

  /// No description provided for @commandLabel.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get commandLabel;

  /// No description provided for @commandNoSecrets.
  ///
  /// In en, this message translates to:
  /// **'One line. Do not store passwords or tokens here; saved commands are not encrypted.'**
  String get commandNoSecrets;

  /// No description provided for @commandText.
  ///
  /// In en, this message translates to:
  /// **'Command'**
  String get commandText;

  /// No description provided for @configSaved.
  ///
  /// In en, this message translates to:
  /// **'Configuration saved'**
  String get configSaved;

  /// No description provided for @configSavedRunning.
  ///
  /// In en, this message translates to:
  /// **'Saved. Some changes may only apply after a restart.'**
  String get configSavedRunning;

  /// No description provided for @configuration.
  ///
  /// In en, this message translates to:
  /// **'Configuration'**
  String get configuration;

  /// No description provided for @configurationHint.
  ///
  /// In en, this message translates to:
  /// **'CPU, memory, disks, network'**
  String get configurationHint;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @confirmActionTitle.
  ///
  /// In en, this message translates to:
  /// **'{action} {name}?'**
  String confirmActionTitle(String action, String name);

  /// No description provided for @confirmShutdownBody.
  ///
  /// In en, this message translates to:
  /// **'The guest system is asked to shut down cleanly. Its services will be unavailable.'**
  String get confirmShutdownBody;

  /// No description provided for @confirmStopBody.
  ///
  /// In en, this message translates to:
  /// **'The instance is switched off immediately, like pulling the plug. Unsaved data may be lost.'**
  String get confirmStopBody;

  /// No description provided for @confirmSuspendBody.
  ///
  /// In en, this message translates to:
  /// **'The VM is paused and keeps its memory. Services are unavailable until it is resumed.'**
  String get confirmSuspendBody;

  /// No description provided for @confirmTarget.
  ///
  /// In en, this message translates to:
  /// **'Server: {server} · Node: {node}'**
  String confirmTarget(String server, String node);

  /// No description provided for @connect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connect;

  /// No description provided for @console.
  ///
  /// In en, this message translates to:
  /// **'Console'**
  String get console;

  /// No description provided for @containerCreated.
  ///
  /// In en, this message translates to:
  /// **'Container {name} created'**
  String containerCreated(String name);

  /// No description provided for @containerTemplate.
  ///
  /// In en, this message translates to:
  /// **'CT template'**
  String get containerTemplate;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @copiedValue.
  ///
  /// In en, this message translates to:
  /// **'Copied {value}'**
  String copiedValue(String value);

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @cores.
  ///
  /// In en, this message translates to:
  /// **'CPU cores'**
  String get cores;

  /// No description provided for @coresCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 core} other{{count} cores}}'**
  String coresCount(int count);

  /// No description provided for @cpu.
  ///
  /// In en, this message translates to:
  /// **'CPU'**
  String get cpu;

  /// No description provided for @cpuAndMemory.
  ///
  /// In en, this message translates to:
  /// **'CPU & memory'**
  String get cpuAndMemory;

  /// No description provided for @cpuLastHour.
  ///
  /// In en, this message translates to:
  /// **'CPU · last hour'**
  String get cpuLastHour;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @createBackup.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get createBackup;

  /// No description provided for @createContainerTitle.
  ///
  /// In en, this message translates to:
  /// **'Create CT {vmid} ({name})'**
  String createContainerTitle(int vmid, String name);

  /// No description provided for @createInstance.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get createInstance;

  /// No description provided for @createTaskHint.
  ///
  /// In en, this message translates to:
  /// **'Proxmox runs the creation as a task. You can follow its progress and log; nothing is reported as done before Proxmox confirms it.'**
  String get createTaskHint;

  /// No description provided for @createVmTitle.
  ///
  /// In en, this message translates to:
  /// **'Create VM {vmid} ({name})'**
  String createVmTitle(int vmid, String name);

  /// No description provided for @created.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get created;

  /// No description provided for @credentialsIdentityChanged.
  ///
  /// In en, this message translates to:
  /// **'Address, port, user or sign-in method changed: enter the credentials again. Saved credentials are only ever used for the target they were entered for.'**
  String get credentialsIdentityChanged;

  /// No description provided for @ctAccessBody.
  ///
  /// In en, this message translates to:
  /// **'With the SSH connection to a Proxmox host you can manage the files of its containers, without setting up SSH in each of them. Reading and writing.'**
  String get ctAccessBody;

  /// No description provided for @ctAccessSafe.
  ///
  /// In en, this message translates to:
  /// **'Nothing is installed or changed in the containers, and no port is opened. The app stays inside the container you opened.'**
  String get ctAccessSafe;

  /// No description provided for @ctAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Container files via Proxmox'**
  String get ctAccessTitle;

  /// No description provided for @ctConsole.
  ///
  /// In en, this message translates to:
  /// **'Container console'**
  String get ctConsole;

  /// No description provided for @ctErrChanged.
  ///
  /// In en, this message translates to:
  /// **'This is a different container'**
  String get ctErrChanged;

  /// No description provided for @ctErrChangedHint.
  ///
  /// In en, this message translates to:
  /// **'The one with this number does not look like the one you opened before. Nothing was opened.'**
  String get ctErrChangedHint;

  /// No description provided for @ctErrFailed.
  ///
  /// In en, this message translates to:
  /// **'The container could not be opened'**
  String get ctErrFailed;

  /// No description provided for @ctErrFailedHint.
  ///
  /// In en, this message translates to:
  /// **'The host did not say why. Try again; the console of the container may show more.'**
  String get ctErrFailedHint;

  /// No description provided for @ctErrNoServer.
  ///
  /// In en, this message translates to:
  /// **'File access is missing in the container'**
  String get ctErrNoServer;

  /// No description provided for @ctErrNoServerHint.
  ///
  /// In en, this message translates to:
  /// **'The program for it (sftp-server) is not installed there. It belongs to OpenSSH, for example in the package openssh-sftp-server on Debian, Ubuntu and Alpine. No SSH service has to run. The app installs nothing by itself.'**
  String get ctErrNoServerHint;

  /// No description provided for @ctErrNotHere.
  ///
  /// In en, this message translates to:
  /// **'The container is not on this host'**
  String get ctErrNotHere;

  /// No description provided for @ctErrNotHereHint.
  ///
  /// In en, this message translates to:
  /// **'It may have moved to another node, or been removed. Nothing was opened.'**
  String get ctErrNotHereHint;

  /// No description provided for @ctErrStopped.
  ///
  /// In en, this message translates to:
  /// **'The container is not running'**
  String get ctErrStopped;

  /// No description provided for @ctGone.
  ///
  /// In en, this message translates to:
  /// **'This container is no longer listed on the server.'**
  String get ctGone;

  /// No description provided for @ctLookAgain.
  ///
  /// In en, this message translates to:
  /// **'Look again'**
  String get ctLookAgain;

  /// No description provided for @ctNoConfig.
  ///
  /// In en, this message translates to:
  /// **'The container could not be checked'**
  String get ctNoConfig;

  /// No description provided for @ctNoMarks.
  ///
  /// In en, this message translates to:
  /// **'Nothing tells this container apart from others. It is not opened, so that nothing happens in the wrong one.'**
  String get ctNoMarks;

  /// No description provided for @ctNoNodeBody.
  ///
  /// In en, this message translates to:
  /// **'To open the files of {name} via Proxmox, the app needs an SSH connection to its host {node}.'**
  String ctNoNodeBody(String node, String name);

  /// No description provided for @ctNoNodeTitle.
  ///
  /// In en, this message translates to:
  /// **'SSH to {node} is missing'**
  String ctNoNodeTitle(String node);

  /// No description provided for @ctOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get ctOff;

  /// No description provided for @ctOffHint.
  ///
  /// In en, this message translates to:
  /// **'Turned off, the containers open only over SSH connections of their own. Nothing changes in them.'**
  String get ctOffHint;

  /// No description provided for @ctOffer.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 container could open via Proxmox} other{{count} containers could open via Proxmox}}'**
  String ctOffer(int count);

  /// No description provided for @ctOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get ctOn;

  /// No description provided for @ctOpenVia.
  ///
  /// In en, this message translates to:
  /// **'Open files via Proxmox'**
  String get ctOpenVia;

  /// No description provided for @ctOwnSsh.
  ///
  /// In en, this message translates to:
  /// **'Use SSH of its own'**
  String get ctOwnSsh;

  /// No description provided for @ctReplaced.
  ///
  /// In en, this message translates to:
  /// **'CT {vmid} is a different container than last time. Its history and favorites start anew.'**
  String ctReplaced(int vmid);

  /// No description provided for @ctRiskBackup.
  ///
  /// In en, this message translates to:
  /// **'Trash and earlier versions help with many slips, but replace no backup.'**
  String get ctRiskBackup;

  /// No description provided for @ctRiskLoss.
  ///
  /// In en, this message translates to:
  /// **'What is deleted or overwritten can be lost for good.'**
  String get ctRiskLoss;

  /// No description provided for @ctRiskOutage.
  ///
  /// In en, this message translates to:
  /// **'Wrong changes can break services or keep a container from starting.'**
  String get ctRiskOutage;

  /// No description provided for @ctRiskRoot.
  ///
  /// In en, this message translates to:
  /// **'You work as root: the container puts nothing in your way, not even with system files.'**
  String get ctRiskRoot;

  /// No description provided for @ctRiskTitle.
  ///
  /// In en, this message translates to:
  /// **'What you should know'**
  String get ctRiskTitle;

  /// No description provided for @ctStoppedBody.
  ///
  /// In en, this message translates to:
  /// **'The files of a container can only be opened while it is running. The app does not start it by itself.'**
  String get ctStoppedBody;

  /// No description provided for @ctStoppedTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} is stopped'**
  String ctStoppedTitle(String name);

  /// No description provided for @ctToContainer.
  ///
  /// In en, this message translates to:
  /// **'Go to container'**
  String get ctToContainer;

  /// No description provided for @ctTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get ctTurnOff;

  /// No description provided for @ctTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get ctTurnOn;

  /// No description provided for @ctUnderstood.
  ///
  /// In en, this message translates to:
  /// **'I understand and am responsible for my changes'**
  String get ctUnderstood;

  /// No description provided for @ctVia.
  ///
  /// In en, this message translates to:
  /// **'Via Proxmox'**
  String get ctVia;

  /// No description provided for @ctViaHint.
  ///
  /// In en, this message translates to:
  /// **'Through the SSH connection to {node}, without signing in to the container'**
  String ctViaHint(String node);

  /// No description provided for @ctWeakBody.
  ///
  /// In en, this message translates to:
  /// **'It has no network card by which the app could recognise it. If its number is given to another container later, the app may not notice.'**
  String get ctWeakBody;

  /// No description provided for @ctWeakTitle.
  ///
  /// In en, this message translates to:
  /// **'Is this the right container: {name}?'**
  String ctWeakTitle(String name);

  /// No description provided for @ctWhere.
  ///
  /// In en, this message translates to:
  /// **'CT {vmid} on {node}'**
  String ctWhere(int vmid, String node);

  /// No description provided for @dashAllHidden.
  ///
  /// In en, this message translates to:
  /// **'All cards are hidden.'**
  String get dashAllHidden;

  /// No description provided for @dashCustomize.
  ///
  /// In en, this message translates to:
  /// **'Customize overview'**
  String get dashCustomize;

  /// No description provided for @dashCustomizeHint.
  ///
  /// In en, this message translates to:
  /// **'Drag the cards into your order and hide what you do not need. On the overview itself, press and hold a card to move it. Problems always stay at the top.'**
  String get dashCustomizeHint;

  /// No description provided for @dashReset.
  ///
  /// In en, this message translates to:
  /// **'Restore default layout'**
  String get dashReset;

  /// No description provided for @dashShowCard.
  ///
  /// In en, this message translates to:
  /// **'Show {card}'**
  String dashShowCard(String card);

  /// No description provided for @dataAsOf.
  ///
  /// In en, this message translates to:
  /// **'data from {time}'**
  String dataAsOf(String time);

  /// No description provided for @dateAt.
  ///
  /// In en, this message translates to:
  /// **'{date}, {time}'**
  String dateAt(String date, String time);

  /// No description provided for @decrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get decrease;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteCommandTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this command?'**
  String get deleteCommandTitle;

  /// No description provided for @deleteGuest.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteGuest;

  /// No description provided for @deleteGuestBackupsKept.
  ///
  /// In en, this message translates to:
  /// **'Existing backups are kept.'**
  String get deleteGuestBackupsKept;

  /// No description provided for @deleteGuestBody.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get deleteGuestBody;

  /// No description provided for @deleteGuestDisks.
  ///
  /// In en, this message translates to:
  /// **'All disks of this instance are deleted, including unreferenced ones.'**
  String get deleteGuestDisks;

  /// No description provided for @deleteGuestHint.
  ///
  /// In en, this message translates to:
  /// **'Removes the instance and its disks'**
  String get deleteGuestHint;

  /// No description provided for @deleteGuestJobs.
  ///
  /// In en, this message translates to:
  /// **'It is removed from backup jobs, replication and HA.'**
  String get deleteGuestJobs;

  /// No description provided for @deleteGuestTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deleteGuestTitle(String name);

  /// No description provided for @deleteNeedsStop.
  ///
  /// In en, this message translates to:
  /// **'Only stopped instances can be deleted. Shut it down first.'**
  String get deleteNeedsStop;

  /// No description provided for @deleteNeedsStopShort.
  ///
  /// In en, this message translates to:
  /// **'Stop the instance first'**
  String get deleteNeedsStopShort;

  /// No description provided for @deletePermanently.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get deletePermanently;

  /// No description provided for @deleteServerBody.
  ///
  /// In en, this message translates to:
  /// **'The connection and its saved credentials are removed from this device. Nothing changes on the server.'**
  String get deleteServerBody;

  /// No description provided for @deleteServerTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String deleteServerTitle(String name);

  /// No description provided for @deleteSnapshot.
  ///
  /// In en, this message translates to:
  /// **'Delete snapshot'**
  String get deleteSnapshot;

  /// No description provided for @deleteSnapshotBody.
  ///
  /// In en, this message translates to:
  /// **'You can no longer return to this state.'**
  String get deleteSnapshotBody;

  /// No description provided for @deleteSnapshotHint.
  ///
  /// In en, this message translates to:
  /// **'The current state is not affected'**
  String get deleteSnapshotHint;

  /// No description provided for @deleteSnapshotTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete snapshot {snapshot}?'**
  String deleteSnapshotTitle(String snapshot);

  /// No description provided for @demoBadge.
  ///
  /// In en, this message translates to:
  /// **'Demo'**
  String get demoBadge;

  /// No description provided for @demoServerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Demo · simulated homelab'**
  String get demoServerSubtitle;

  /// No description provided for @descriptionOptional.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get descriptionOptional;

  /// No description provided for @dgAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get dgAgain;

  /// No description provided for @dgAllGood.
  ///
  /// In en, this message translates to:
  /// **'Everything works: the connection, the sign-in and the access to files.'**
  String get dgAllGood;

  /// No description provided for @dgCancelled.
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get dgCancelled;

  /// No description provided for @dgCancelledHint.
  ///
  /// In en, this message translates to:
  /// **'Without the password the check ends here. Up to this point everything works.'**
  String get dgCancelledHint;

  /// No description provided for @dgDisabled.
  ///
  /// In en, this message translates to:
  /// **'The SSH service is turned off: it is not running and does not start with the system.'**
  String get dgDisabled;

  /// No description provided for @dgFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get dgFailed;

  /// No description provided for @dgInside.
  ///
  /// In en, this message translates to:
  /// **'Look inside the system'**
  String get dgInside;

  /// No description provided for @dgInsideFailed.
  ///
  /// In en, this message translates to:
  /// **'The look inside did not work.'**
  String get dgInsideFailed;

  /// No description provided for @dgInsideNoChange.
  ///
  /// In en, this message translates to:
  /// **'The app only looked and changed nothing.'**
  String get dgInsideNoChange;

  /// No description provided for @dgInsideNothing.
  ///
  /// In en, this message translates to:
  /// **'SSH is running there, and nothing in its settings stands in the way. The network, a firewall or the sign-in details may be the reason.'**
  String get dgInsideNothing;

  /// No description provided for @dgInsideTitle.
  ///
  /// In en, this message translates to:
  /// **'Seen in {name}'**
  String dgInsideTitle(String name);

  /// No description provided for @dgInsideUnknown.
  ///
  /// In en, this message translates to:
  /// **'An SSH server is there. The app could not tell whether it is running.'**
  String get dgInsideUnknown;

  /// No description provided for @dgNoKeys.
  ///
  /// In en, this message translates to:
  /// **'The server offers no sign-in with a key'**
  String get dgNoKeys;

  /// No description provided for @dgNoKeysHint.
  ///
  /// In en, this message translates to:
  /// **'It names only other ways, such as a password. Some servers ask for several steps one after the other.'**
  String get dgNoKeysHint;

  /// No description provided for @dgNoPasswords.
  ///
  /// In en, this message translates to:
  /// **'The server offers no sign-in with a password'**
  String get dgNoPasswords;

  /// No description provided for @dgNoPasswordsHint.
  ///
  /// In en, this message translates to:
  /// **'It names only other ways, such as a private key. Some servers ask for several steps one after the other.'**
  String get dgNoPasswordsHint;

  /// No description provided for @dgNoSftp.
  ///
  /// In en, this message translates to:
  /// **'File access over SFTP is not set up in the SSH server.'**
  String get dgNoSftp;

  /// No description provided for @dgNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'No SSH server is installed.'**
  String get dgNotInstalled;

  /// No description provided for @dgNotRunning.
  ///
  /// In en, this message translates to:
  /// **'The SSH service is not running.'**
  String get dgNotRunning;

  /// No description provided for @dgOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get dgOk;

  /// No description provided for @dgOtherAddress.
  ///
  /// In en, this message translates to:
  /// **'{name} has another address'**
  String dgOtherAddress(String name);

  /// No description provided for @dgOtherAddressHint.
  ///
  /// In en, this message translates to:
  /// **'This connection leads to {saved}, but Proxmox reports {found} for the system. The address may have changed. After the change you confirm the host key again.'**
  String dgOtherAddressHint(String saved, String found);

  /// No description provided for @dgOtherPort.
  ///
  /// In en, this message translates to:
  /// **'SSH is set to port {ports} there. The connection uses port {port}.'**
  String dgOtherPort(String ports, int port);

  /// No description provided for @dgRefused.
  ///
  /// In en, this message translates to:
  /// **'The server refuses the sign-in'**
  String get dgRefused;

  /// No description provided for @dgRefusedKey.
  ///
  /// In en, this message translates to:
  /// **'It takes keys, but not this one for this user.'**
  String get dgRefusedKey;

  /// No description provided for @dgRefusedPassword.
  ///
  /// In en, this message translates to:
  /// **'It takes passwords, but not this user name with this password.'**
  String get dgRefusedPassword;

  /// No description provided for @dgRefusedRoot.
  ///
  /// In en, this message translates to:
  /// **'Many systems let root sign in only with a key. Whether that is so here, the server does not say.'**
  String get dgRefusedRoot;

  /// No description provided for @dgRootKeysOnly.
  ///
  /// In en, this message translates to:
  /// **'Root may sign in only with a key, not with a password.'**
  String get dgRootKeysOnly;

  /// No description provided for @dgRootNever.
  ///
  /// In en, this message translates to:
  /// **'Root may not sign in over SSH.'**
  String get dgRootNever;

  /// No description provided for @dgStepFiles.
  ///
  /// In en, this message translates to:
  /// **'File access (SFTP)'**
  String get dgStepFiles;

  /// No description provided for @dgStepGreeting.
  ///
  /// In en, this message translates to:
  /// **'SSH answers'**
  String get dgStepGreeting;

  /// No description provided for @dgStepName.
  ///
  /// In en, this message translates to:
  /// **'Address found'**
  String get dgStepName;

  /// No description provided for @dgStepPort.
  ///
  /// In en, this message translates to:
  /// **'Port {port} reachable'**
  String dgStepPort(int port);

  /// No description provided for @dgStepSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign-in as {user}'**
  String dgStepSignIn(String user);

  /// No description provided for @dgTitle.
  ///
  /// In en, this message translates to:
  /// **'Check SSH connection'**
  String get dgTitle;

  /// No description provided for @dgUseAddress.
  ///
  /// In en, this message translates to:
  /// **'Use {address}'**
  String dgUseAddress(String address);

  /// No description provided for @dgViaHint.
  ///
  /// In en, this message translates to:
  /// **'Needs no SSH in the container.'**
  String get dgViaHint;

  /// No description provided for @diagnosticsClear.
  ///
  /// In en, this message translates to:
  /// **'Clear log'**
  String get diagnosticsClear;

  /// No description provided for @diagnosticsClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete all diagnostic entries on this device?'**
  String get diagnosticsClearConfirm;

  /// No description provided for @diagnosticsCleared.
  ///
  /// In en, this message translates to:
  /// **'Log cleared'**
  String get diagnosticsCleared;

  /// No description provided for @diagnosticsCopied.
  ///
  /// In en, this message translates to:
  /// **'Report copied to the clipboard'**
  String get diagnosticsCopied;

  /// No description provided for @diagnosticsCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy report'**
  String get diagnosticsCopy;

  /// No description provided for @diagnosticsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No entries yet.'**
  String get diagnosticsEmpty;

  /// No description provided for @diagnosticsErrors.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no errors} =1{1 error} other{{count} errors}}'**
  String diagnosticsErrors(int count);

  /// No description provided for @diagnosticsEvents.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry} other{{count} entries}}'**
  String diagnosticsEvents(int count);

  /// No description provided for @diagnosticsIntro.
  ///
  /// In en, this message translates to:
  /// **'The app keeps a small log of connection, network and terminal events and of errors, on this device only. Nothing is sent automatically: you decide whether to share the report.'**
  String get diagnosticsIntro;

  /// No description provided for @diagnosticsPreview.
  ///
  /// In en, this message translates to:
  /// **'Newest entries'**
  String get diagnosticsPreview;

  /// No description provided for @diagnosticsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Sanitized before saving: no passwords, tokens, addresses, server, node or guest names, and no terminal input or output.'**
  String get diagnosticsPrivacy;

  /// No description provided for @diagnosticsReportSubject.
  ///
  /// In en, this message translates to:
  /// **'GATGET Node diagnostics'**
  String get diagnosticsReportSubject;

  /// No description provided for @diagnosticsShare.
  ///
  /// In en, this message translates to:
  /// **'Share report'**
  String get diagnosticsShare;

  /// No description provided for @diagnosticsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Local error log for bug reports'**
  String get diagnosticsSubtitle;

  /// No description provided for @diagnosticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get diagnosticsTitle;

  /// No description provided for @disabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get disabled;

  /// No description provided for @disk.
  ///
  /// In en, this message translates to:
  /// **'Disk'**
  String get disk;

  /// No description provided for @diskCapacity.
  ///
  /// In en, this message translates to:
  /// **'Capacity'**
  String get diskCapacity;

  /// No description provided for @diskDevice.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get diskDevice;

  /// No description provided for @diskResized.
  ///
  /// In en, this message translates to:
  /// **'{disk} enlarged'**
  String diskResized(String disk);

  /// No description provided for @diskSerial.
  ///
  /// In en, this message translates to:
  /// **'Serial number'**
  String get diskSerial;

  /// No description provided for @diskSize.
  ///
  /// In en, this message translates to:
  /// **'Disk size (GiB)'**
  String get diskSize;

  /// No description provided for @diskTemperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get diskTemperature;

  /// No description provided for @diskUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get diskUnknown;

  /// No description provided for @diskUsedAs.
  ///
  /// In en, this message translates to:
  /// **'Used for'**
  String get diskUsedAs;

  /// No description provided for @diskWear.
  ///
  /// In en, this message translates to:
  /// **'Wear'**
  String get diskWear;

  /// No description provided for @disks.
  ///
  /// In en, this message translates to:
  /// **'Disks'**
  String get disks;

  /// No description provided for @dkActionBusy.
  ///
  /// In en, this message translates to:
  /// **'Something is already being changed on this system. Wait until it is done.'**
  String get dkActionBusy;

  /// No description provided for @dkActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Docker could not do that'**
  String get dkActionFailed;

  /// No description provided for @dkActionUnknown.
  ///
  /// In en, this message translates to:
  /// **'No answer'**
  String get dkActionUnknown;

  /// No description provided for @dkActionUnknownHint.
  ///
  /// In en, this message translates to:
  /// **'It is unclear whether the action was carried out. The list shows the current state as soon as the system answers. Nothing is sent again.'**
  String get dkActionUnknownHint;

  /// No description provided for @dkActionsFor.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String dkActionsFor(String name);

  /// No description provided for @dkAllCurrent.
  ///
  /// In en, this message translates to:
  /// **'Images are up to date'**
  String get dkAllCurrent;

  /// No description provided for @dkAnonymous.
  ///
  /// In en, this message translates to:
  /// **'Unnamed'**
  String get dkAnonymous;

  /// No description provided for @dkAreaHint.
  ///
  /// In en, this message translates to:
  /// **'Containers and Compose projects'**
  String get dkAreaHint;

  /// No description provided for @dkAreaNone.
  ///
  /// In en, this message translates to:
  /// **'No system with Docker known yet'**
  String get dkAreaNone;

  /// No description provided for @dkAskAuth.
  ///
  /// In en, this message translates to:
  /// **'The registry requires a sign-in, or the image no longer exists there'**
  String get dkAskAuth;

  /// No description provided for @dkAskLimit.
  ///
  /// In en, this message translates to:
  /// **'The registry is limiting requests. Try again later.'**
  String get dkAskLimit;

  /// No description provided for @dkAskMissing.
  ///
  /// In en, this message translates to:
  /// **'The registry no longer offers this tag'**
  String get dkAskMissing;

  /// No description provided for @dkAskNetwork.
  ///
  /// In en, this message translates to:
  /// **'The registry did not answer'**
  String get dkAskNetwork;

  /// No description provided for @dkAskSkipped.
  ///
  /// In en, this message translates to:
  /// **'Not checked: it would have taken too long. Check again.'**
  String get dkAskSkipped;

  /// No description provided for @dkAskTool.
  ///
  /// In en, this message translates to:
  /// **'Checking needs curl or docker buildx on the system'**
  String get dkAskTool;

  /// No description provided for @dkAsking.
  ///
  /// In en, this message translates to:
  /// **'Asking the registries …'**
  String get dkAsking;

  /// No description provided for @dkBlockAutoRemove.
  ///
  /// In en, this message translates to:
  /// **'This container deletes itself when it stops (--rm). It cannot be kept for going back.'**
  String get dkBlockAutoRemove;

  /// No description provided for @dkBlockCompose.
  ///
  /// In en, this message translates to:
  /// **'This container belongs to a Compose project. Update the project.'**
  String get dkBlockCompose;

  /// No description provided for @dkBlockConfig.
  ///
  /// In en, this message translates to:
  /// **'Docker Compose cannot read the files of this project. Check them on the system.'**
  String get dkBlockConfig;

  /// No description provided for @dkBlockFilesDiffer.
  ///
  /// In en, this message translates to:
  /// **'The containers of this project were started with different Compose files. Start it once with one set of files.'**
  String get dkBlockFilesDiffer;

  /// No description provided for @dkBlockFilesMissing.
  ///
  /// In en, this message translates to:
  /// **'The Compose files are not where the project was started from. A management tool may keep them; then update the project there.'**
  String get dkBlockFilesMissing;

  /// No description provided for @dkBlockGone.
  ///
  /// In en, this message translates to:
  /// **'This container or project no longer exists.'**
  String get dkBlockGone;

  /// No description provided for @dkBlockKept.
  ///
  /// In en, this message translates to:
  /// **'The version before the last update is still kept. Remove it first if everything works.'**
  String get dkBlockKept;

  /// No description provided for @dkBlockLeftover.
  ///
  /// In en, this message translates to:
  /// **'An earlier change was cut off, for example by a power failure, and left a second container behind: its name ends in .gatget-new or .gatget-swap, or begins with 12 characters and _ (Compose). Look at it on the system first and remove it.'**
  String get dkBlockLeftover;

  /// No description provided for @dkBlockManaged.
  ///
  /// In en, this message translates to:
  /// **'Another program looks after this container. Update it there.'**
  String get dkBlockManaged;

  /// No description provided for @dkBlockName.
  ///
  /// In en, this message translates to:
  /// **'The app cannot work with the name of this container or service.'**
  String get dkBlockName;

  /// No description provided for @dkBlockNetwork.
  ///
  /// In en, this message translates to:
  /// **'This container shares its network or processes with others. Replacing it alone could cut them off.'**
  String get dkBlockNetwork;

  /// No description provided for @dkBlockNoCompose.
  ///
  /// In en, this message translates to:
  /// **'Docker Compose is missing on this system or too old.'**
  String get dkBlockNoCompose;

  /// No description provided for @dkBlockNoCurl.
  ///
  /// In en, this message translates to:
  /// **'This needs curl on the system. The app installs nothing on its own.'**
  String get dkBlockNoCurl;

  /// No description provided for @dkBlockNoPrevious.
  ///
  /// In en, this message translates to:
  /// **'There is no previous version to go back to.'**
  String get dkBlockNoPrevious;

  /// No description provided for @dkBlockNothing.
  ///
  /// In en, this message translates to:
  /// **'Everything is up to date.'**
  String get dkBlockNothing;

  /// No description provided for @dkBlockPreview.
  ///
  /// In en, this message translates to:
  /// **'Compose cannot say beforehand what this update would change. Update this project on the system itself.'**
  String get dkBlockPreview;

  /// No description provided for @dkBlockResources.
  ///
  /// In en, this message translates to:
  /// **'A network or volume of this project is defined differently in the Compose files than when it was started. Compose would delete and recreate it. Look at this on the system first.'**
  String get dkBlockResources;

  /// No description provided for @dkBlockSameImage.
  ///
  /// In en, this message translates to:
  /// **'Several services use the same image, but not in the same version. Going back would also give the others an older one.'**
  String get dkBlockSameImage;

  /// No description provided for @dkBlockServiceGone.
  ///
  /// In en, this message translates to:
  /// **'A running service is no longer in the Compose files. Clean this up on the system first.'**
  String get dkBlockServiceGone;

  /// No description provided for @dkBlockSideEffects.
  ///
  /// In en, this message translates to:
  /// **'The update would also start or replace containers that are not running now. Look at this project on the system first.'**
  String get dkBlockSideEffects;

  /// No description provided for @dkBlockStopped.
  ///
  /// In en, this message translates to:
  /// **'It is not running. Start it first, so the app can tell whether the new version works.'**
  String get dkBlockStopped;

  /// No description provided for @dkBlockUntrusted.
  ///
  /// In en, this message translates to:
  /// **'The app cannot be sure where the Compose files of this project come from: a container could have changed them. It does not run them.'**
  String get dkBlockUntrusted;

  /// No description provided for @dkBlockVolumes.
  ///
  /// In en, this message translates to:
  /// **'This container uses an unnamed volume that cannot be carried over safely.'**
  String get dkBlockVolumes;

  /// No description provided for @dkCheckUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for image updates'**
  String get dkCheckUpdates;

  /// No description provided for @dkContainerId.
  ///
  /// In en, this message translates to:
  /// **'Container ID'**
  String get dkContainerId;

  /// No description provided for @dkContainers.
  ///
  /// In en, this message translates to:
  /// **'Containers'**
  String get dkContainers;

  /// No description provided for @dkContainersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 container} other{{count} containers}}'**
  String dkContainersCount(int count);

  /// No description provided for @dkCpuLimit.
  ///
  /// In en, this message translates to:
  /// **'CPU limit'**
  String get dkCpuLimit;

  /// No description provided for @dkDenied.
  ///
  /// In en, this message translates to:
  /// **'The account used may not access Docker on this system. It needs root.'**
  String get dkDenied;

  /// No description provided for @dkDown.
  ///
  /// In en, this message translates to:
  /// **'Docker is installed, but its service does not answer.'**
  String get dkDown;

  /// No description provided for @dkEmpty.
  ///
  /// In en, this message translates to:
  /// **'No containers'**
  String get dkEmpty;

  /// No description provided for @dkExited.
  ///
  /// In en, this message translates to:
  /// **'Ended with error {code}'**
  String dkExited(int code);

  /// No description provided for @dkFailDaemon.
  ///
  /// In en, this message translates to:
  /// **'Docker did not answer. Nothing was changed.'**
  String get dkFailDaemon;

  /// No description provided for @dkFailPull.
  ///
  /// In en, this message translates to:
  /// **'The new image could not be downloaded. The containers keep running unchanged.'**
  String get dkFailPull;

  /// No description provided for @dkFailRecreate.
  ///
  /// In en, this message translates to:
  /// **'Docker could not replace a container. The output shows why. Check which containers are running.'**
  String get dkFailRecreate;

  /// No description provided for @dkFailUndone.
  ///
  /// In en, this message translates to:
  /// **'The new container did not start. The previous one is in use again.'**
  String get dkFailUndone;

  /// No description provided for @dkFailUnhealthy.
  ///
  /// In en, this message translates to:
  /// **'The containers were replaced, but at least one does not run properly. Look at its logs, or go back to the previous version.'**
  String get dkFailUnhealthy;

  /// No description provided for @dkFiles.
  ///
  /// In en, this message translates to:
  /// **'Compose files'**
  String get dkFiles;

  /// No description provided for @dkImageId.
  ///
  /// In en, this message translates to:
  /// **'Image ID'**
  String get dkImageId;

  /// No description provided for @dkImageUpdates.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 image update} other{{count} image updates}}'**
  String dkImageUpdates(int count);

  /// No description provided for @dkImages.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get dkImages;

  /// No description provided for @dkImgLocal.
  ///
  /// In en, this message translates to:
  /// **'Built or loaded on this system'**
  String get dkImgLocal;

  /// No description provided for @dkImgPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned to one exact image'**
  String get dkImgPinned;

  /// No description provided for @dkImgPulled.
  ///
  /// In en, this message translates to:
  /// **'Newer image already downloaded'**
  String get dkImgPulled;

  /// No description provided for @dkInternal.
  ///
  /// In en, this message translates to:
  /// **'Internal only'**
  String get dkInternal;

  /// No description provided for @dkJobGoBackHint.
  ///
  /// In en, this message translates to:
  /// **'Look at the logs, or go back to the previous version'**
  String get dkJobGoBackHint;

  /// No description provided for @dkJobPlanChanged.
  ///
  /// In en, this message translates to:
  /// **'Something changed in the meantime'**
  String get dkJobPlanChanged;

  /// No description provided for @dkJobPlanChangedHint.
  ///
  /// In en, this message translates to:
  /// **'The images, containers or Compose files are no longer the ones you confirmed. The running containers were not touched. Start again to see the current state.'**
  String get dkJobPlanChangedHint;

  /// No description provided for @dkJobRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Going back failed'**
  String get dkJobRestoreFailed;

  /// No description provided for @dkJobRestored.
  ///
  /// In en, this message translates to:
  /// **'Previous version is running again'**
  String get dkJobRestored;

  /// No description provided for @dkJobRestoredHint.
  ///
  /// In en, this message translates to:
  /// **'The version you left is kept, so you can return to it.'**
  String get dkJobRestoredHint;

  /// No description provided for @dkJobRestoring.
  ///
  /// In en, this message translates to:
  /// **'Going back to the previous version'**
  String get dkJobRestoring;

  /// No description provided for @dkJobStillStarting.
  ///
  /// In en, this message translates to:
  /// **'A health check had not finished when the app stopped waiting. Look again in a few minutes.'**
  String get dkJobStillStarting;

  /// No description provided for @dkJobUpdated.
  ///
  /// In en, this message translates to:
  /// **'Containers updated'**
  String get dkJobUpdated;

  /// No description provided for @dkJobUpdatedHint.
  ///
  /// In en, this message translates to:
  /// **'The new containers are running. The previous version is kept.'**
  String get dkJobUpdatedHint;

  /// No description provided for @dkKept.
  ///
  /// In en, this message translates to:
  /// **'Previous version'**
  String get dkKept;

  /// No description provided for @dkKeptHint.
  ///
  /// In en, this message translates to:
  /// **'Kept, stopped, from before the last update'**
  String get dkKeptHint;

  /// No description provided for @dkKeptImage.
  ///
  /// In en, this message translates to:
  /// **'kept for going back'**
  String get dkKeptImage;

  /// No description provided for @dkLoading.
  ///
  /// In en, this message translates to:
  /// **'Looking at Docker …'**
  String get dkLoading;

  /// No description provided for @dkLogs.
  ///
  /// In en, this message translates to:
  /// **'Logs'**
  String get dkLogs;

  /// No description provided for @dkLogsEmpty.
  ///
  /// In en, this message translates to:
  /// **'This container has not written anything'**
  String get dkLogsEmpty;

  /// No description provided for @dkLogsFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get dkLogsFollow;

  /// No description provided for @dkLogsMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get dkLogsMore;

  /// No description provided for @dkLook.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Look for Docker on 1 system} other{Look for Docker on {count} systems}}'**
  String dkLook(int count);

  /// No description provided for @dkLookHint.
  ///
  /// In en, this message translates to:
  /// **'Looks on the systems that were not asked about Docker yet. Nothing is installed or changed.'**
  String get dkLookHint;

  /// No description provided for @dkManaged.
  ///
  /// In en, this message translates to:
  /// **'Managed by {name}'**
  String dkManaged(String name);

  /// No description provided for @dkMemoryLimit.
  ///
  /// In en, this message translates to:
  /// **'Memory limit'**
  String get dkMemoryLimit;

  /// No description provided for @dkMounts.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get dkMounts;

  /// No description provided for @dkNetworks.
  ///
  /// In en, this message translates to:
  /// **'Networks'**
  String get dkNetworks;

  /// No description provided for @dkNeverStarted.
  ///
  /// In en, this message translates to:
  /// **'Never started'**
  String get dkNeverStarted;

  /// No description provided for @dkNoCli.
  ///
  /// In en, this message translates to:
  /// **'Docker is running here, but the “docker” command is missing. The app needs it.'**
  String get dkNoCli;

  /// No description provided for @dkNone.
  ///
  /// In en, this message translates to:
  /// **'There is no Docker on this system. The app does not install it.'**
  String get dkNone;

  /// No description provided for @dkNotAsked.
  ///
  /// In en, this message translates to:
  /// **'Image updates not checked yet'**
  String get dkNotAsked;

  /// No description provided for @dkNoteAlso.
  ///
  /// In en, this message translates to:
  /// **'Compose also replaces or restarts: {names}'**
  String dkNoteAlso(String names);

  /// No description provided for @dkNoteData.
  ///
  /// In en, this message translates to:
  /// **'Volumes and data are left alone. Nothing is deleted.'**
  String get dkNoteData;

  /// No description provided for @dkNoteDowntime.
  ///
  /// In en, this message translates to:
  /// **'These containers are replaced and are briefly unavailable.'**
  String get dkNoteDowntime;

  /// No description provided for @dkNoteDrift.
  ///
  /// In en, this message translates to:
  /// **'Changed in the Compose files since the last start, and applied along with it: {names}'**
  String dkNoteDrift(String names);

  /// No description provided for @dkNoteKeepContainer.
  ///
  /// In en, this message translates to:
  /// **'The current container is kept, stopped, so you can go back.'**
  String get dkNoteKeepContainer;

  /// No description provided for @dkNoteKeepImage.
  ///
  /// In en, this message translates to:
  /// **'The current images are kept, so you can go back.'**
  String get dkNoteKeepImage;

  /// No description provided for @dkNoteRelease.
  ///
  /// In en, this message translates to:
  /// **'The app cannot know whether a new version needs manual steps. When in doubt, read its release notes first.'**
  String get dkNoteRelease;

  /// No description provided for @dkNoteRestoreData.
  ///
  /// In en, this message translates to:
  /// **'Data does not go back with it. If the newer version converted its database, the older one may not start. Then a backup is the way back.'**
  String get dkNoteRestoreData;

  /// No description provided for @dkNoteRestoreSwap.
  ///
  /// In en, this message translates to:
  /// **'The version running now is kept, so you can return to it.'**
  String get dkNoteRestoreSwap;

  /// No description provided for @dkNoteSpace.
  ///
  /// In en, this message translates to:
  /// **'Only {free} free where Docker keeps its images'**
  String dkNoteSpace(String free);

  /// No description provided for @dkNothingDeleted.
  ///
  /// In en, this message translates to:
  /// **'The app never deletes images, volumes or networks'**
  String get dkNothingDeleted;

  /// No description provided for @dkNothingHere.
  ///
  /// In en, this message translates to:
  /// **'Nothing here'**
  String get dkNothingHere;

  /// No description provided for @dkPhaseReplacing.
  ///
  /// In en, this message translates to:
  /// **'Replacing containers'**
  String get dkPhaseReplacing;

  /// No description provided for @dkPlanLoading.
  ///
  /// In en, this message translates to:
  /// **'Checking what would change …'**
  String get dkPlanLoading;

  /// No description provided for @dkPodman.
  ///
  /// In en, this message translates to:
  /// **'Podman answers here instead of Docker. The app does not manage it.'**
  String get dkPodman;

  /// No description provided for @dkPortInside.
  ///
  /// In en, this message translates to:
  /// **'Only between containers'**
  String get dkPortInside;

  /// No description provided for @dkPortLocal.
  ///
  /// In en, this message translates to:
  /// **'Only on the system itself'**
  String get dkPortLocal;

  /// No description provided for @dkPortPublic.
  ///
  /// In en, this message translates to:
  /// **'Open to the network'**
  String get dkPortPublic;

  /// No description provided for @dkPorts.
  ///
  /// In en, this message translates to:
  /// **'Ports'**
  String get dkPorts;

  /// No description provided for @dkPrivileged.
  ///
  /// In en, this message translates to:
  /// **'This container runs with full rights over the system.'**
  String get dkPrivileged;

  /// No description provided for @dkProblems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 with a problem} other{{count} with problems}}'**
  String dkProblems(int count);

  /// No description provided for @dkProject.
  ///
  /// In en, this message translates to:
  /// **'Compose project'**
  String get dkProject;

  /// No description provided for @dkProjectAsWhole.
  ///
  /// In en, this message translates to:
  /// **'A Compose project is updated as a whole.'**
  String get dkProjectAsWhole;

  /// No description provided for @dkReadOnly.
  ///
  /// In en, this message translates to:
  /// **'read-only'**
  String get dkReadOnly;

  /// No description provided for @dkRemoveKept.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get dkRemoveKept;

  /// No description provided for @dkRemoveKeptHint.
  ///
  /// In en, this message translates to:
  /// **'You can no longer go back to it from here. Its image and volumes stay on the system.'**
  String get dkRemoveKeptHint;

  /// No description provided for @dkRemoveKeptTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove the previous version?'**
  String get dkRemoveKeptTitle;

  /// No description provided for @dkRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get dkRestart;

  /// No description provided for @dkRestartHint.
  ///
  /// In en, this message translates to:
  /// **'It is briefly unavailable.'**
  String get dkRestartHint;

  /// No description provided for @dkRestartPolicy.
  ///
  /// In en, this message translates to:
  /// **'Restart policy'**
  String get dkRestartPolicy;

  /// No description provided for @dkRestartTitle.
  ///
  /// In en, this message translates to:
  /// **'Restart {name}?'**
  String dkRestartTitle(String name);

  /// No description provided for @dkRestarting.
  ///
  /// In en, this message translates to:
  /// **'Keeps restarting'**
  String get dkRestarting;

  /// No description provided for @dkRestarts.
  ///
  /// In en, this message translates to:
  /// **'Automatic restarts'**
  String get dkRestarts;

  /// No description provided for @dkRestore.
  ///
  /// In en, this message translates to:
  /// **'Previous version …'**
  String get dkRestore;

  /// No description provided for @dkRestoreNow.
  ///
  /// In en, this message translates to:
  /// **'Go back now'**
  String get dkRestoreNow;

  /// No description provided for @dkRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Go back to the previous version of {name}?'**
  String dkRestoreTitle(String name);

  /// No description provided for @dkRootless.
  ///
  /// In en, this message translates to:
  /// **'Docker runs here without root, for a single user. The app does not manage it.'**
  String get dkRootless;

  /// No description provided for @dkRunningOf.
  ///
  /// In en, this message translates to:
  /// **'{running} of {total} running'**
  String dkRunningOf(int running, int total);

  /// No description provided for @dkSingle.
  ///
  /// In en, this message translates to:
  /// **'Standalone containers'**
  String get dkSingle;

  /// No description provided for @dkSocket.
  ///
  /// In en, this message translates to:
  /// **'This container can control Docker, and with it the whole system.'**
  String get dkSocket;

  /// No description provided for @dkStartedAt.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get dkStartedAt;

  /// No description provided for @dkStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting'**
  String get dkStarting;

  /// No description provided for @dkStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get dkStop;

  /// No description provided for @dkStopHint.
  ///
  /// In en, this message translates to:
  /// **'It stays off until you start it again. Data is kept.'**
  String get dkStopHint;

  /// No description provided for @dkStopTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop {name}?'**
  String dkStopTitle(String name);

  /// No description provided for @dkStoppedAt.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get dkStoppedAt;

  /// No description provided for @dkSystems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 system with Docker} other{{count} systems with Docker}}'**
  String dkSystems(int count);

  /// No description provided for @dkUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Docker is not available'**
  String get dkUnavailable;

  /// No description provided for @dkUnchecked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 could not be checked} other{{count} could not be checked}}'**
  String dkUnchecked(int count);

  /// No description provided for @dkUnhealthy.
  ///
  /// In en, this message translates to:
  /// **'Unhealthy'**
  String get dkUnhealthy;

  /// No description provided for @dkUnused.
  ///
  /// In en, this message translates to:
  /// **'Not in use'**
  String get dkUnused;

  /// No description provided for @dkUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update …'**
  String get dkUpdate;

  /// No description provided for @dkUpdateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get dkUpdateAvailable;

  /// No description provided for @dkUpdateNamed.
  ///
  /// In en, this message translates to:
  /// **'Update {name} …'**
  String dkUpdateNamed(String name);

  /// No description provided for @dkUpdateNow.
  ///
  /// In en, this message translates to:
  /// **'Update now'**
  String get dkUpdateNow;

  /// No description provided for @dkUpdateShort.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get dkUpdateShort;

  /// No description provided for @dkUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Update {name}?'**
  String dkUpdateTitle(String name);

  /// No description provided for @dkVolumes.
  ///
  /// In en, this message translates to:
  /// **'Volumes'**
  String get dkVolumes;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @downloadDone.
  ///
  /// In en, this message translates to:
  /// **'{file} downloaded'**
  String downloadDone(String file);

  /// No description provided for @downloadHint.
  ///
  /// In en, this message translates to:
  /// **'The node downloads the file directly onto a storage'**
  String get downloadHint;

  /// No description provided for @downloadIso.
  ///
  /// In en, this message translates to:
  /// **'Download ISO'**
  String get downloadIso;

  /// No description provided for @downloadSecurityHint.
  ///
  /// In en, this message translates to:
  /// **'Only HTTPS with certificate verification is used. Take URLs and checksums from the publisher\'s official site.'**
  String get downloadSecurityHint;

  /// No description provided for @downloadTemplates.
  ///
  /// In en, this message translates to:
  /// **'Download templates'**
  String get downloadTemplates;

  /// No description provided for @downloadTitle.
  ///
  /// In en, this message translates to:
  /// **'Download ISO / template'**
  String get downloadTitle;

  /// No description provided for @downloadUrl.
  ///
  /// In en, this message translates to:
  /// **'HTTPS URL'**
  String get downloadUrl;

  /// No description provided for @downloadingFile.
  ///
  /// In en, this message translates to:
  /// **'Download {file}'**
  String downloadingFile(String file);

  /// No description provided for @durationDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day} other{{days} days}}'**
  String durationDays(int days);

  /// No description provided for @durationDaysHours.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day {hours} h} other{{days} days {hours} h}}'**
  String durationDaysHours(int days, int hours);

  /// No description provided for @durationHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String durationHours(int hours);

  /// No description provided for @durationHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String durationHoursMinutes(int hours, int minutes);

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String durationMinutes(int minutes);

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @editCommandTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit command'**
  String get editCommandTitle;

  /// No description provided for @editConfiguration.
  ///
  /// In en, this message translates to:
  /// **'Edit configuration'**
  String get editConfiguration;

  /// No description provided for @editServer.
  ///
  /// In en, this message translates to:
  /// **'Edit server'**
  String get editServer;

  /// No description provided for @enabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get enabled;

  /// No description provided for @errorApiTitle.
  ///
  /// In en, this message translates to:
  /// **'Proxmox reported an error'**
  String get errorApiTitle;

  /// No description provided for @errorAuthHint.
  ///
  /// In en, this message translates to:
  /// **'Check the user name, token or password and the user\'s permissions.'**
  String get errorAuthHint;

  /// No description provided for @errorAuthTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed'**
  String get errorAuthTitle;

  /// No description provided for @errorCertificateChangedHint.
  ///
  /// In en, this message translates to:
  /// **'The server presents a different certificate than the pinned one. If you renewed it, review and trust the new certificate.'**
  String get errorCertificateChangedHint;

  /// No description provided for @errorCertificateChangedTitle.
  ///
  /// In en, this message translates to:
  /// **'Certificate has changed'**
  String get errorCertificateChangedTitle;

  /// No description provided for @errorCertificateHint.
  ///
  /// In en, this message translates to:
  /// **'The server certificate is not trusted yet. Review its fingerprint to continue.'**
  String get errorCertificateHint;

  /// No description provided for @errorCertificateTitle.
  ///
  /// In en, this message translates to:
  /// **'Untrusted certificate'**
  String get errorCertificateTitle;

  /// No description provided for @errorConnectionHint.
  ///
  /// In en, this message translates to:
  /// **'Check the address and whether this device is in the same network or VPN as the server.'**
  String get errorConnectionHint;

  /// No description provided for @errorConnectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Server not reachable'**
  String get errorConnectionTitle;

  /// No description provided for @errorMissingSecretHint.
  ///
  /// In en, this message translates to:
  /// **'The saved credentials are missing on this device. Edit the server and enter them again.'**
  String get errorMissingSecretHint;

  /// No description provided for @errorMissingSecretTitle.
  ///
  /// In en, this message translates to:
  /// **'Credentials missing'**
  String get errorMissingSecretTitle;

  /// No description provided for @errorPermissionHint.
  ///
  /// In en, this message translates to:
  /// **'The user or token lacks the Proxmox permissions required for this action.'**
  String get errorPermissionHint;

  /// No description provided for @errorPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Permission denied'**
  String get errorPermissionTitle;

  /// No description provided for @errorProtocolHint.
  ///
  /// In en, this message translates to:
  /// **'The server sent an unexpected response. Is this a Proxmox VE server?'**
  String get errorProtocolHint;

  /// No description provided for @errorProtocolTitle.
  ///
  /// In en, this message translates to:
  /// **'Unexpected response'**
  String get errorProtocolTitle;

  /// No description provided for @errorTimeoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Connection timed out'**
  String get errorTimeoutTitle;

  /// No description provided for @errorUnknownTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errorUnknownTitle;

  /// No description provided for @favoriteMissing.
  ///
  /// In en, this message translates to:
  /// **'Not found on this server'**
  String get favoriteMissing;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @favoritesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Mark instances with the star to see them here.'**
  String get favoritesEmpty;

  /// No description provided for @fileName.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get fileName;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get filterRunning;

  /// No description provided for @filterStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get filterStopped;

  /// No description provided for @firewall.
  ///
  /// In en, this message translates to:
  /// **'Firewall'**
  String get firewall;

  /// No description provided for @firewallHint.
  ///
  /// In en, this message translates to:
  /// **'Apply the Proxmox firewall rules to this interface'**
  String get firewallHint;

  /// No description provided for @firmware.
  ///
  /// In en, this message translates to:
  /// **'Firmware'**
  String get firmware;

  /// No description provided for @fmAccessChange.
  ///
  /// In en, this message translates to:
  /// **'Change SSH connection'**
  String get fmAccessChange;

  /// No description provided for @fmAccessChanged.
  ///
  /// In en, this message translates to:
  /// **'{name} has changed since this connection was chosen. It may be another system with the same number or name.'**
  String fmAccessChanged(String name);

  /// No description provided for @fmAccessDemo.
  ///
  /// In en, this message translates to:
  /// **'The demo has no SSH connection for this system'**
  String get fmAccessDemo;

  /// No description provided for @fmAccessHint.
  ///
  /// In en, this message translates to:
  /// **'Choose the SSH connection that leads to this system. The app checks whether it really does. You see and change what the signed-in user may, no more.'**
  String get fmAccessHint;

  /// No description provided for @fmAccessNone.
  ///
  /// In en, this message translates to:
  /// **'Choose or set up an SSH connection'**
  String get fmAccessNone;

  /// No description provided for @fmAccessUnprovenBody.
  ///
  /// In en, this message translates to:
  /// **'The connection works, but this user cannot show the app which machine it is. If {address} is not {name}, you would later change files on the wrong system.'**
  String fmAccessUnprovenBody(String address, String name);

  /// No description provided for @fmAccessUnprovenDo.
  ///
  /// In en, this message translates to:
  /// **'Yes, use it'**
  String get fmAccessUnprovenDo;

  /// No description provided for @fmAccessUnprovenTitle.
  ///
  /// In en, this message translates to:
  /// **'Does this lead to {name}?'**
  String fmAccessUnprovenTitle(String name);

  /// No description provided for @fmActionsFor.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String fmActionsFor(String name);

  /// No description provided for @fmAdd.
  ///
  /// In en, this message translates to:
  /// **'Upload or create'**
  String get fmAdd;

  /// No description provided for @fmArchiveDamaged.
  ///
  /// In en, this message translates to:
  /// **'Archive is damaged'**
  String get fmArchiveDamaged;

  /// No description provided for @fmArchiveDamagedHint.
  ///
  /// In en, this message translates to:
  /// **'Its content does not match its checksums or its structure. Nothing was unpacked.'**
  String get fmArchiveDamagedHint;

  /// No description provided for @fmArchiveDuplicate.
  ///
  /// In en, this message translates to:
  /// **'appears twice'**
  String get fmArchiveDuplicate;

  /// No description provided for @fmArchiveHolds.
  ///
  /// In en, this message translates to:
  /// **'{files}, {size} unpacked'**
  String fmArchiveHolds(String files, String size);

  /// No description provided for @fmArchiveHostile.
  ///
  /// In en, this message translates to:
  /// **'Archive looks dangerous'**
  String get fmArchiveHostile;

  /// No description provided for @fmArchiveHostileHint.
  ///
  /// In en, this message translates to:
  /// **'It is built to swell to an enormous size. The app does not unpack it.'**
  String get fmArchiveHostileHint;

  /// No description provided for @fmArchiveIncompleteHint.
  ///
  /// In en, this message translates to:
  /// **'Its end is missing. Nothing was unpacked.'**
  String get fmArchiveIncompleteHint;

  /// No description provided for @fmArchiveLeftOut.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} entry will be left out because it is unsafe or unsupported} other{{count} entries will be left out because they are unsafe or unsupported}}'**
  String fmArchiveLeftOut(int count);

  /// No description provided for @fmArchiveReading.
  ///
  /// In en, this message translates to:
  /// **'Reading the archive …'**
  String get fmArchiveReading;

  /// No description provided for @fmArchiveUnsafeLink.
  ///
  /// In en, this message translates to:
  /// **'link to the outside'**
  String get fmArchiveUnsafeLink;

  /// No description provided for @fmArchiveUnsafePath.
  ///
  /// In en, this message translates to:
  /// **'leads out of the folder'**
  String get fmArchiveUnsafePath;

  /// No description provided for @fmArchiveUnsupported.
  ///
  /// In en, this message translates to:
  /// **'encrypted or unknown method'**
  String get fmArchiveUnsupported;

  /// No description provided for @fmAscending.
  ///
  /// In en, this message translates to:
  /// **'Ascending'**
  String get fmAscending;

  /// No description provided for @fmBroken.
  ///
  /// In en, this message translates to:
  /// **'target missing'**
  String get fmBroken;

  /// No description provided for @fmCancelTransfer.
  ///
  /// In en, this message translates to:
  /// **'Cancel {name}'**
  String fmCancelTransfer(String name);

  /// No description provided for @fmCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get fmCancelled;

  /// No description provided for @fmChangedBody.
  ///
  /// In en, this message translates to:
  /// **'Someone or something changed this file after you opened it. Overwriting replaces those changes; the version on the system is kept as a backup. Loading it discards your changes.'**
  String get fmChangedBody;

  /// No description provided for @fmChangedDeleted.
  ///
  /// In en, this message translates to:
  /// **'This file no longer exists on the system. Saving creates it again. Then only its owner may open it.'**
  String get fmChangedDeleted;

  /// No description provided for @fmChangedLoad.
  ///
  /// In en, this message translates to:
  /// **'Load again'**
  String get fmChangedLoad;

  /// No description provided for @fmChangedOutside.
  ///
  /// In en, this message translates to:
  /// **'This file was changed on the system while it was open here.'**
  String get fmChangedOutside;

  /// No description provided for @fmChangedOverwrite.
  ///
  /// In en, this message translates to:
  /// **'Save anyway'**
  String get fmChangedOverwrite;

  /// No description provided for @fmClearTransfers.
  ///
  /// In en, this message translates to:
  /// **'Clear finished'**
  String get fmClearTransfers;

  /// No description provided for @fmClipCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy {what} from {host}'**
  String fmClipCopy(String host, String what);

  /// No description provided for @fmClipMove.
  ///
  /// In en, this message translates to:
  /// **'Move {what} on {host}'**
  String fmClipMove(String host, String what);

  /// No description provided for @fmClipWhere.
  ///
  /// In en, this message translates to:
  /// **'Open the destination folder, on any system.'**
  String get fmClipWhere;

  /// No description provided for @fmCloseTab.
  ///
  /// In en, this message translates to:
  /// **'Close tab {name}'**
  String fmCloseTab(String name);

  /// No description provided for @fmCompareTitle.
  ///
  /// In en, this message translates to:
  /// **'From this version to your text'**
  String get fmCompareTitle;

  /// No description provided for @fmCompress.
  ///
  /// In en, this message translates to:
  /// **'Pack as archive'**
  String get fmCompress;

  /// No description provided for @fmCompressDo.
  ///
  /// In en, this message translates to:
  /// **'Pack'**
  String get fmCompressDo;

  /// No description provided for @fmCompressHint.
  ///
  /// In en, this message translates to:
  /// **'Only the signed-in user may open the archive, whatever is in it. The content runs through this phone.'**
  String get fmCompressHint;

  /// No description provided for @fmCompressTarHint.
  ///
  /// In en, this message translates to:
  /// **'keeps Linux permissions and links'**
  String get fmCompressTarHint;

  /// No description provided for @fmCompressZipHint.
  ///
  /// In en, this message translates to:
  /// **'opens everywhere, also in Windows'**
  String get fmCompressZipHint;

  /// No description provided for @fmConfigFiles.
  ///
  /// In en, this message translates to:
  /// **'Configuration files'**
  String get fmConfigFiles;

  /// No description provided for @fmConflictFolderHint.
  ///
  /// In en, this message translates to:
  /// **'Folders are never merged or overwritten.'**
  String get fmConflictFolderHint;

  /// No description provided for @fmConflictHint.
  ///
  /// In en, this message translates to:
  /// **'Overwriting writes the new content into the existing files for good. Their owner, permissions and access lists stay.'**
  String get fmConflictHint;

  /// No description provided for @fmConflictLargeHint.
  ///
  /// In en, this message translates to:
  /// **'The app does not overwrite files over {mib} MiB: a lost connection could leave half of one. Keep both, or delete the old one first.'**
  String fmConflictLargeHint(int mib);

  /// No description provided for @fmConflictMoveHint.
  ///
  /// In en, this message translates to:
  /// **'Moving never replaces anything. Keep both, or delete what is there first.'**
  String get fmConflictMoveHint;

  /// No description provided for @fmConflictTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} name already exists} other{{count} names already exist}}'**
  String fmConflictTitle(int count);

  /// No description provided for @fmCopyAccessBody.
  ///
  /// In en, this message translates to:
  /// **'The app cannot tell whether an original is protected by an access list (ACL). With the same permissions, more users might then be able to read the copy than the original.'**
  String get fmCopyAccessBody;

  /// No description provided for @fmCopyAccessPrivate.
  ///
  /// In en, this message translates to:
  /// **'Only the owner'**
  String get fmCopyAccessPrivate;

  /// No description provided for @fmCopyAccessSame.
  ///
  /// In en, this message translates to:
  /// **'Same permissions as the original'**
  String get fmCopyAccessSame;

  /// No description provided for @fmCopyAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Who may open the copies?'**
  String get fmCopyAccessTitle;

  /// No description provided for @fmCopyHere.
  ///
  /// In en, this message translates to:
  /// **'Copy here'**
  String get fmCopyHere;

  /// No description provided for @fmCopyHereTo.
  ///
  /// In en, this message translates to:
  /// **'Copy to {host}'**
  String fmCopyHereTo(String host);

  /// No description provided for @fmCopyPath.
  ///
  /// In en, this message translates to:
  /// **'Copy path'**
  String get fmCopyPath;

  /// No description provided for @fmCopyTo.
  ///
  /// In en, this message translates to:
  /// **'Copy to …'**
  String get fmCopyTo;

  /// No description provided for @fmCounting.
  ///
  /// In en, this message translates to:
  /// **'Looking at what is inside …'**
  String get fmCounting;

  /// No description provided for @fmCriticalAdd.
  ///
  /// In en, this message translates to:
  /// **'Put this into a system folder?'**
  String get fmCriticalAdd;

  /// No description provided for @fmCriticalBody.
  ///
  /// In en, this message translates to:
  /// **'The system or the sign-in depends on this. A mistake can stop services, lock you out or keep the system from starting.'**
  String get fmCriticalBody;

  /// No description provided for @fmCriticalDelete.
  ///
  /// In en, this message translates to:
  /// **'The system or the sign-in depends on this.'**
  String get fmCriticalDelete;

  /// No description provided for @fmCriticalSave.
  ///
  /// In en, this message translates to:
  /// **'Save system file {name}?'**
  String fmCriticalSave(String name);

  /// No description provided for @fmCrossFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get fmCrossFrom;

  /// No description provided for @fmCrossHint.
  ///
  /// In en, this message translates to:
  /// **'Everything runs encrypted through this phone, without being stored on it. This uses data for download and upload. Owners, access lists and special permissions are not carried over.'**
  String get fmCrossHint;

  /// No description provided for @fmCrossMoveHint.
  ///
  /// In en, this message translates to:
  /// **'The original stays. The app does not move between systems; you can delete it afterwards once you have looked at the copy.'**
  String get fmCrossMoveHint;

  /// No description provided for @fmCrossPrivate.
  ///
  /// In en, this message translates to:
  /// **'Only the signed-in user may open them'**
  String get fmCrossPrivate;

  /// No description provided for @fmCrossPrivateHint.
  ///
  /// In en, this message translates to:
  /// **'Otherwise the copies get the permissions of the originals, without knowing about access lists there.'**
  String get fmCrossPrivateHint;

  /// No description provided for @fmCrossTitle.
  ///
  /// In en, this message translates to:
  /// **'Copy to another system'**
  String get fmCrossTitle;

  /// No description provided for @fmCrossTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get fmCrossTo;

  /// No description provided for @fmCrossVerify.
  ///
  /// In en, this message translates to:
  /// **'Read back and compare'**
  String get fmCrossVerify;

  /// No description provided for @fmCrossVerifyHint.
  ///
  /// In en, this message translates to:
  /// **'Proves that every file arrived unchanged. Uses about twice as much data.'**
  String get fmCrossVerifyHint;

  /// No description provided for @fmDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get fmDeleteBody;

  /// No description provided for @fmDeleteFolderBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes {files} in {folders} for good. This cannot be undone.'**
  String fmDeleteFolderBody(String files, String folders);

  /// No description provided for @fmDeleteMany.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete {count} entry?} other{Delete {count} entries?}}'**
  String fmDeleteMany(int count);

  /// No description provided for @fmDeleteSize.
  ///
  /// In en, this message translates to:
  /// **'Size: {size}'**
  String fmDeleteSize(String size);

  /// No description provided for @fmDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String fmDeleteTitle(String name);

  /// No description provided for @fmDeleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} entry deleted} other{{count} entries deleted}}'**
  String fmDeleted(int count);

  /// No description provided for @fmDeleting.
  ///
  /// In en, this message translates to:
  /// **'Deleting …'**
  String get fmDeleting;

  /// No description provided for @fmDescending.
  ///
  /// In en, this message translates to:
  /// **'Descending'**
  String get fmDescending;

  /// No description provided for @fmDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get fmDiscard;

  /// No description provided for @fmDone.
  ///
  /// In en, this message translates to:
  /// **'Done, {size}'**
  String fmDone(String size);

  /// No description provided for @fmDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get fmDownload;

  /// No description provided for @fmEmpty.
  ///
  /// In en, this message translates to:
  /// **'This folder is empty'**
  String get fmEmpty;

  /// No description provided for @fmEnter.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get fmEnter;

  /// No description provided for @fmEntries.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} entry} other{{count} entries}}'**
  String fmEntries(int count);

  /// No description provided for @fmErrAttributes.
  ///
  /// In en, this message translates to:
  /// **'Owner or permissions cannot be kept'**
  String get fmErrAttributes;

  /// No description provided for @fmErrAttributesCopied.
  ///
  /// In en, this message translates to:
  /// **'Everything was copied, but only their owner may open some of the folders.'**
  String get fmErrAttributesCopied;

  /// No description provided for @fmErrAttributesHint.
  ///
  /// In en, this message translates to:
  /// **'The signed-in user may not set them. Nothing was changed.'**
  String get fmErrAttributesHint;

  /// No description provided for @fmErrChanged.
  ///
  /// In en, this message translates to:
  /// **'Changed in the meantime'**
  String get fmErrChanged;

  /// No description provided for @fmErrChangedHint.
  ///
  /// In en, this message translates to:
  /// **'{path} is no longer what you looked at. Nothing more was changed.'**
  String fmErrChangedHint(String path);

  /// No description provided for @fmErrCrossDevice.
  ///
  /// In en, this message translates to:
  /// **'On another file system'**
  String get fmErrCrossDevice;

  /// No description provided for @fmErrCrossDeviceHint.
  ///
  /// In en, this message translates to:
  /// **'It cannot simply be moved there.'**
  String get fmErrCrossDeviceHint;

  /// No description provided for @fmErrDevice.
  ///
  /// In en, this message translates to:
  /// **'The phone cannot open this'**
  String get fmErrDevice;

  /// No description provided for @fmErrDeviceFull.
  ///
  /// In en, this message translates to:
  /// **'No space left on the phone'**
  String get fmErrDeviceFull;

  /// No description provided for @fmErrDeviceHint.
  ///
  /// In en, this message translates to:
  /// **'Choose another place or file.'**
  String get fmErrDeviceHint;

  /// No description provided for @fmErrExists.
  ///
  /// In en, this message translates to:
  /// **'Already exists'**
  String get fmErrExists;

  /// No description provided for @fmErrExistsHint.
  ///
  /// In en, this message translates to:
  /// **'{name} already exists there. Nothing was overwritten.'**
  String fmErrExistsHint(String name);

  /// No description provided for @fmErrFailed.
  ///
  /// In en, this message translates to:
  /// **'The server refused this'**
  String get fmErrFailed;

  /// No description provided for @fmErrIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Not transferred completely'**
  String get fmErrIncomplete;

  /// No description provided for @fmErrIncompleteHint.
  ///
  /// In en, this message translates to:
  /// **'What arrived does not match the original. The target was not replaced.'**
  String get fmErrIncompleteHint;

  /// No description provided for @fmErrIntoItself.
  ///
  /// In en, this message translates to:
  /// **'A folder cannot be put into itself'**
  String get fmErrIntoItself;

  /// No description provided for @fmErrLost.
  ///
  /// In en, this message translates to:
  /// **'Connection lost'**
  String get fmErrLost;

  /// No description provided for @fmErrLostHint.
  ///
  /// In en, this message translates to:
  /// **'It is not certain whether the last change took effect. Look at the folder again before you repeat it.'**
  String get fmErrLostHint;

  /// No description provided for @fmErrMount.
  ///
  /// In en, this message translates to:
  /// **'Something is mounted here'**
  String get fmErrMount;

  /// No description provided for @fmErrMountHint.
  ///
  /// In en, this message translates to:
  /// **'{path} is another file system, perhaps a disk or a share. It is not deleted from here.'**
  String fmErrMountHint(String path);

  /// No description provided for @fmErrNoSftp.
  ///
  /// In en, this message translates to:
  /// **'No file access'**
  String get fmErrNoSftp;

  /// No description provided for @fmErrNoSftpHint.
  ///
  /// In en, this message translates to:
  /// **'The SSH server does not offer SFTP. The app changes nothing about that; the terminal still works.'**
  String get fmErrNoSftpHint;

  /// No description provided for @fmErrNoSpace.
  ///
  /// In en, this message translates to:
  /// **'No space left'**
  String get fmErrNoSpace;

  /// No description provided for @fmErrNoSpaceHint.
  ///
  /// In en, this message translates to:
  /// **'The file system of the server is full.'**
  String get fmErrNoSpaceHint;

  /// No description provided for @fmErrNotFound.
  ///
  /// In en, this message translates to:
  /// **'Not there any more'**
  String get fmErrNotFound;

  /// No description provided for @fmErrNotFoundHint.
  ///
  /// In en, this message translates to:
  /// **'{path} does not exist.'**
  String fmErrNotFoundHint(String path);

  /// No description provided for @fmErrPermission.
  ///
  /// In en, this message translates to:
  /// **'No permission'**
  String get fmErrPermission;

  /// No description provided for @fmErrPermissionHint.
  ///
  /// In en, this message translates to:
  /// **'The signed-in user may not do this with {path}.'**
  String fmErrPermissionHint(String path);

  /// No description provided for @fmErrProtected.
  ///
  /// In en, this message translates to:
  /// **'Part of the system'**
  String get fmErrProtected;

  /// No description provided for @fmErrProtectedHint.
  ///
  /// In en, this message translates to:
  /// **'Without {path} the system would not work. The app does not delete or move it.'**
  String fmErrProtectedHint(String path);

  /// No description provided for @fmErrReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Read-only file system'**
  String get fmErrReadOnly;

  /// No description provided for @fmErrTooMany.
  ///
  /// In en, this message translates to:
  /// **'Too large for here'**
  String get fmErrTooMany;

  /// No description provided for @fmErrTooManyHint.
  ///
  /// In en, this message translates to:
  /// **'The app handles at most {count} entries at once. Use the terminal for this.'**
  String fmErrTooManyHint(int count);

  /// No description provided for @fmErrUnsafe.
  ///
  /// In en, this message translates to:
  /// **'Cannot be overwritten safely'**
  String get fmErrUnsafe;

  /// No description provided for @fmErrUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Not possible with this'**
  String get fmErrUnsupported;

  /// No description provided for @fmExecute.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get fmExecute;

  /// No description provided for @fmExternal.
  ///
  /// In en, this message translates to:
  /// **'Other SSH servers'**
  String get fmExternal;

  /// No description provided for @fmExtract.
  ///
  /// In en, this message translates to:
  /// **'Unpack'**
  String get fmExtract;

  /// No description provided for @fmExtractFolder.
  ///
  /// In en, this message translates to:
  /// **'Name of the new folder'**
  String get fmExtractFolder;

  /// No description provided for @fmExtractHint.
  ///
  /// In en, this message translates to:
  /// **'Unpacking always makes a new folder and never overwrites anything. The content runs through this phone, because SFTP cannot unpack on the server.'**
  String get fmExtractHint;

  /// No description provided for @fmExtractInto.
  ///
  /// In en, this message translates to:
  /// **'Destination folder'**
  String get fmExtractInto;

  /// No description provided for @fmExtractKeep.
  ///
  /// In en, this message translates to:
  /// **'Permissions from the archive'**
  String get fmExtractKeep;

  /// No description provided for @fmExtractKeepHint.
  ///
  /// In en, this message translates to:
  /// **'Otherwise only the signed-in user may open the files. Others may never write.'**
  String get fmExtractKeepHint;

  /// No description provided for @fmFiles.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} file} other{{count} files}}'**
  String fmFiles(int count);

  /// No description provided for @fmFilesOf.
  ///
  /// In en, this message translates to:
  /// **'Files of {name}'**
  String fmFilesOf(String name);

  /// No description provided for @fmFind.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get fmFind;

  /// No description provided for @fmFindSpace.
  ///
  /// In en, this message translates to:
  /// **'What takes the space?'**
  String get fmFindSpace;

  /// No description provided for @fmFirst.
  ///
  /// In en, this message translates to:
  /// **'{name} next'**
  String fmFirst(String name);

  /// No description provided for @fmFolders.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} folder} other{{count} folders}}'**
  String fmFolders(int count);

  /// No description provided for @fmForeverHint.
  ///
  /// In en, this message translates to:
  /// **'Frees the space. Cannot be undone.'**
  String get fmForeverHint;

  /// No description provided for @fmFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} result below this folder} other{{count} results below this folder}}'**
  String fmFound(int count);

  /// No description provided for @fmFoundMany.
  ///
  /// In en, this message translates to:
  /// **'The first {count} results. Type more to narrow it down.'**
  String fmFoundMany(int count);

  /// No description provided for @fmFree.
  ///
  /// In en, this message translates to:
  /// **'{free} of {size} free'**
  String fmFree(String free, String size);

  /// No description provided for @fmGoTo.
  ///
  /// In en, this message translates to:
  /// **'Go to path'**
  String get fmGoTo;

  /// No description provided for @fmGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get fmGroup;

  /// No description provided for @fmGroupAclHint.
  ///
  /// In en, this message translates to:
  /// **'If this entry has an access list (ACL), group permissions also apply to the users and groups in it.'**
  String get fmGroupAclHint;

  /// No description provided for @fmHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden files'**
  String get fmHidden;

  /// No description provided for @fmHiddenHint.
  ///
  /// In en, this message translates to:
  /// **'Names that start with a dot, also the backups of this app'**
  String get fmHiddenHint;

  /// No description provided for @fmHomeFolder.
  ///
  /// In en, this message translates to:
  /// **'Personal folder'**
  String get fmHomeFolder;

  /// No description provided for @fmHomeSearch.
  ///
  /// In en, this message translates to:
  /// **'Search systems'**
  String get fmHomeSearch;

  /// No description provided for @fmInPlaceDo.
  ///
  /// In en, this message translates to:
  /// **'Write directly'**
  String get fmInPlaceDo;

  /// No description provided for @fmInPlaceNoBackup.
  ///
  /// In en, this message translates to:
  /// **'You may not create files in this folder, so there is no backup. If the connection breaks while writing, the file may stay incomplete.'**
  String get fmInPlaceNoBackup;

  /// No description provided for @fmInPlaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Write into the file directly?'**
  String get fmInPlaceTitle;

  /// No description provided for @fmInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Interrupted at {amount}'**
  String fmInterrupted(String amount);

  /// No description provided for @fmKeepBoth.
  ///
  /// In en, this message translates to:
  /// **'Keep both'**
  String get fmKeepBoth;

  /// No description provided for @fmKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get fmKeepEditing;

  /// No description provided for @fmKindFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get fmKindFile;

  /// No description provided for @fmKindFolder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get fmKindFolder;

  /// No description provided for @fmKindLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get fmKindLink;

  /// No description provided for @fmKindSpecial.
  ///
  /// In en, this message translates to:
  /// **'Device or socket'**
  String get fmKindSpecial;

  /// No description provided for @fmLineNumbers.
  ///
  /// In en, this message translates to:
  /// **'Line numbers'**
  String get fmLineNumbers;

  /// No description provided for @fmLinksOut.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} link left out because it leads elsewhere} other{{count} links left out because they lead elsewhere}}'**
  String fmLinksOut(int count);

  /// No description provided for @fmLogs.
  ///
  /// In en, this message translates to:
  /// **'Look at the logs'**
  String get fmLogs;

  /// No description provided for @fmMatchCase.
  ///
  /// In en, this message translates to:
  /// **'Match case'**
  String get fmMatchCase;

  /// No description provided for @fmMatchOf.
  ///
  /// In en, this message translates to:
  /// **'{at} of {count}'**
  String fmMatchOf(int at, int count);

  /// No description provided for @fmModified.
  ///
  /// In en, this message translates to:
  /// **'Modified'**
  String get fmModified;

  /// No description provided for @fmMorePlaces.
  ///
  /// In en, this message translates to:
  /// **'More places ({count})'**
  String fmMorePlaces(int count);

  /// No description provided for @fmMountsUnknown.
  ///
  /// In en, this message translates to:
  /// **'The server does not say whether a disk or share is mounted inside. If so, its content would be deleted too.'**
  String get fmMountsUnknown;

  /// No description provided for @fmMove.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get fmMove;

  /// No description provided for @fmMoveByCopy.
  ///
  /// In en, this message translates to:
  /// **'The app can only copy it there, over the phone and using data. Access lists and special attributes are not copied. So the original stays. Delete it yourself once you have checked the copy.'**
  String get fmMoveByCopy;

  /// No description provided for @fmMoveByCopyDo.
  ///
  /// In en, this message translates to:
  /// **'Copy instead'**
  String get fmMoveByCopyDo;

  /// No description provided for @fmMoveHere.
  ///
  /// In en, this message translates to:
  /// **'Move here'**
  String get fmMoveHere;

  /// No description provided for @fmMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to …'**
  String get fmMoveTo;

  /// No description provided for @fmMoving.
  ///
  /// In en, this message translates to:
  /// **'Moving …'**
  String get fmMoving;

  /// No description provided for @fmNameInvalid.
  ///
  /// In en, this message translates to:
  /// **'This name is not possible'**
  String get fmNameInvalid;

  /// No description provided for @fmNameTaken.
  ///
  /// In en, this message translates to:
  /// **'This name already exists here'**
  String get fmNameTaken;

  /// No description provided for @fmNewFile.
  ///
  /// In en, this message translates to:
  /// **'New text file'**
  String get fmNewFile;

  /// No description provided for @fmNewFolder.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get fmNewFolder;

  /// No description provided for @fmNewTab.
  ///
  /// In en, this message translates to:
  /// **'New tab'**
  String get fmNewTab;

  /// No description provided for @fmNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get fmNext;

  /// No description provided for @fmNoHost.
  ///
  /// In en, this message translates to:
  /// **'This SSH host no longer exists.'**
  String get fmNoHost;

  /// No description provided for @fmNoTransfers.
  ///
  /// In en, this message translates to:
  /// **'No transfers'**
  String get fmNoTransfers;

  /// No description provided for @fmNoVersions.
  ///
  /// In en, this message translates to:
  /// **'The app keeps the former version each time you save. There is none yet.'**
  String get fmNoVersions;

  /// No description provided for @fmNotSetUp.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} system without SSH connection} other{{count} systems without SSH connection}}'**
  String fmNotSetUp(int count);

  /// No description provided for @fmNotText.
  ///
  /// In en, this message translates to:
  /// **'This is not a text file. You can download it.'**
  String get fmNotText;

  /// No description provided for @fmNothingFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get fmNothingFound;

  /// No description provided for @fmOnePane.
  ///
  /// In en, this message translates to:
  /// **'One window'**
  String get fmOnePane;

  /// No description provided for @fmOnlyHidden.
  ///
  /// In en, this message translates to:
  /// **'There are only hidden files here. You can show them under “View”.'**
  String get fmOnlyHidden;

  /// No description provided for @fmOpenFolder.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get fmOpenFolder;

  /// No description provided for @fmOpenInTab.
  ///
  /// In en, this message translates to:
  /// **'Open in a new tab'**
  String get fmOpenInTab;

  /// No description provided for @fmOpenText.
  ///
  /// In en, this message translates to:
  /// **'Open as text'**
  String get fmOpenText;

  /// No description provided for @fmOtherServerOpen.
  ///
  /// In en, this message translates to:
  /// **'Yes, open'**
  String get fmOtherServerOpen;

  /// No description provided for @fmOtherServerUnproven.
  ///
  /// In en, this message translates to:
  /// **'The app is not connected to {server} right now, so nobody can check it. Is {address} still {name}? Otherwise you would change files on the wrong system.'**
  String fmOtherServerUnproven(String server, String address, String name);

  /// No description provided for @fmOthers.
  ///
  /// In en, this message translates to:
  /// **'Others'**
  String get fmOthers;

  /// No description provided for @fmOverwrite.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Overwrite {count} file} other{Overwrite {count} files}}'**
  String fmOverwrite(int count);

  /// No description provided for @fmOverwriteTitle.
  ///
  /// In en, this message translates to:
  /// **'Overwrite {name}?'**
  String fmOverwriteTitle(String name);

  /// No description provided for @fmOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get fmOwner;

  /// No description provided for @fmOwnerChange.
  ///
  /// In en, this message translates to:
  /// **'Change owner'**
  String get fmOwnerChange;

  /// No description provided for @fmOwnerFolder.
  ///
  /// In en, this message translates to:
  /// **'Only the folder itself changes, not what is in it.'**
  String get fmOwnerFolder;

  /// No description provided for @fmOwnerOf.
  ///
  /// In en, this message translates to:
  /// **'Owner of {name}'**
  String fmOwnerOf(String name);

  /// No description provided for @fmOwnerSpecialBits.
  ///
  /// In en, this message translates to:
  /// **'A program that runs with special rights (setuid, capabilities) loses them.'**
  String get fmOwnerSpecialBits;

  /// No description provided for @fmOwnerUnknown.
  ///
  /// In en, this message translates to:
  /// **'No such name here. A number works too.'**
  String get fmOwnerUnknown;

  /// No description provided for @fmPartEnd.
  ///
  /// In en, this message translates to:
  /// **'End of the file'**
  String get fmPartEnd;

  /// No description provided for @fmPartHint.
  ///
  /// In en, this message translates to:
  /// **'Files over {size} are shown in parts and cannot be edited here.'**
  String fmPartHint(String size);

  /// No description provided for @fmPartOf.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to} of {size}'**
  String fmPartOf(String from, String to, String size);

  /// No description provided for @fmPartStart.
  ///
  /// In en, this message translates to:
  /// **'Start of the file'**
  String get fmPartStart;

  /// No description provided for @fmPath.
  ///
  /// In en, this message translates to:
  /// **'Path'**
  String get fmPath;

  /// No description provided for @fmPathInvalid.
  ///
  /// In en, this message translates to:
  /// **'A path starts with /'**
  String get fmPathInvalid;

  /// No description provided for @fmPause.
  ///
  /// In en, this message translates to:
  /// **'Pause {name}'**
  String fmPause(String name);

  /// No description provided for @fmPauseAll.
  ///
  /// In en, this message translates to:
  /// **'Pause all'**
  String get fmPauseAll;

  /// No description provided for @fmPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused at {amount}'**
  String fmPaused(String amount);

  /// No description provided for @fmPermissions.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get fmPermissions;

  /// No description provided for @fmPermissionsChange.
  ///
  /// In en, this message translates to:
  /// **'Change permissions'**
  String get fmPermissionsChange;

  /// No description provided for @fmPermissionsOf.
  ///
  /// In en, this message translates to:
  /// **'Permissions of {name}'**
  String fmPermissionsOf(String name);

  /// No description provided for @fmPictureFailed.
  ///
  /// In en, this message translates to:
  /// **'This picture cannot be shown. You can download it.'**
  String get fmPictureFailed;

  /// No description provided for @fmPictureTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Pictures over {size} are not shown here. You can download it.'**
  String fmPictureTooLarge(String size);

  /// No description provided for @fmPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get fmPin;

  /// No description provided for @fmPlaceAdd.
  ///
  /// In en, this message translates to:
  /// **'Add folder'**
  String get fmPlaceAdd;

  /// No description provided for @fmPlaceDocker.
  ///
  /// In en, this message translates to:
  /// **'Docker data'**
  String get fmPlaceDocker;

  /// No description provided for @fmPlaceEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String fmPlaceEdit(String name);

  /// No description provided for @fmPlaceEtc.
  ///
  /// In en, this message translates to:
  /// **'System configuration'**
  String get fmPlaceEtc;

  /// No description provided for @fmPlaceLog.
  ///
  /// In en, this message translates to:
  /// **'System logs'**
  String get fmPlaceLog;

  /// No description provided for @fmPlaceMnt.
  ///
  /// In en, this message translates to:
  /// **'Mounted storage'**
  String get fmPlaceMnt;

  /// No description provided for @fmPlaceName.
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get fmPlaceName;

  /// No description provided for @fmPlaceNas.
  ///
  /// In en, this message translates to:
  /// **'Shares of the NAS'**
  String get fmPlaceNas;

  /// No description provided for @fmPlaceOpt.
  ///
  /// In en, this message translates to:
  /// **'Additional software'**
  String get fmPlaceOpt;

  /// No description provided for @fmPlacePve.
  ///
  /// In en, this message translates to:
  /// **'Proxmox configuration'**
  String get fmPlacePve;

  /// No description provided for @fmPlaceRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String fmPlaceRemove(String name);

  /// No description provided for @fmPlaceRoot.
  ///
  /// In en, this message translates to:
  /// **'Entire file system'**
  String get fmPlaceRoot;

  /// No description provided for @fmPlaceSrv.
  ///
  /// In en, this message translates to:
  /// **'Data of services'**
  String get fmPlaceSrv;

  /// No description provided for @fmPlaceUsers.
  ///
  /// In en, this message translates to:
  /// **'User folders'**
  String get fmPlaceUsers;

  /// No description provided for @fmPlaceVz.
  ///
  /// In en, this message translates to:
  /// **'Local Proxmox storage'**
  String get fmPlaceVz;

  /// No description provided for @fmPlaces.
  ///
  /// In en, this message translates to:
  /// **'Quick access'**
  String get fmPlaces;

  /// No description provided for @fmPlacesEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit quick access'**
  String get fmPlacesEdit;

  /// No description provided for @fmPlacesHint.
  ///
  /// In en, this message translates to:
  /// **'Other important folders appear here once the app was connected and found them.'**
  String get fmPlacesHint;

  /// No description provided for @fmPlacesOn.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get fmPlacesOn;

  /// No description provided for @fmPlacesOwn.
  ///
  /// In en, this message translates to:
  /// **'Your folders on {host}'**
  String fmPlacesOwn(String host);

  /// No description provided for @fmPlacesOwnEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add folders you need often. The star in a folder does the same.'**
  String get fmPlacesOwnEmpty;

  /// No description provided for @fmPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get fmPrevious;

  /// No description provided for @fmProgressOf.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String fmProgressOf(int done, int total);

  /// No description provided for @fmRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get fmRead;

  /// No description provided for @fmRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently opened'**
  String get fmRecent;

  /// No description provided for @fmRecentClear.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get fmRecentClear;

  /// No description provided for @fmRecentCleared.
  ///
  /// In en, this message translates to:
  /// **'History cleared'**
  String get fmRecentCleared;

  /// No description provided for @fmRecentEmpty.
  ///
  /// In en, this message translates to:
  /// **'Text files you open appear here. Only their place and the time are kept, only on this phone.'**
  String get fmRecentEmpty;

  /// No description provided for @fmRecentKeep.
  ///
  /// In en, this message translates to:
  /// **'Remember opened files'**
  String get fmRecentKeep;

  /// No description provided for @fmRecentOff.
  ///
  /// In en, this message translates to:
  /// **'The history is off. The app does not remember which files you open.'**
  String get fmRecentOff;

  /// No description provided for @fmRecentOptions.
  ///
  /// In en, this message translates to:
  /// **'History options'**
  String get fmRecentOptions;

  /// No description provided for @fmRecentRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from history'**
  String get fmRecentRemove;

  /// No description provided for @fmReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Connection lost, trying again …'**
  String get fmReconnecting;

  /// No description provided for @fmRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get fmRedo;

  /// No description provided for @fmRefused.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} unsafe entry left out} other{{count} unsafe entries left out}}'**
  String fmRefused(int count);

  /// No description provided for @fmRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get fmRename;

  /// No description provided for @fmRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename {name}'**
  String fmRenameTitle(String name);

  /// No description provided for @fmReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get fmReplace;

  /// No description provided for @fmReplaceAll.
  ///
  /// In en, this message translates to:
  /// **'Replace all'**
  String get fmReplaceAll;

  /// No description provided for @fmReplaceWith.
  ///
  /// In en, this message translates to:
  /// **'Replace with'**
  String get fmReplaceWith;

  /// No description provided for @fmResumeAll.
  ///
  /// In en, this message translates to:
  /// **'Resume all'**
  String get fmResumeAll;

  /// No description provided for @fmRetryTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer {name} again'**
  String fmRetryTransfer(String name);

  /// No description provided for @fmReview.
  ///
  /// In en, this message translates to:
  /// **'Your changes'**
  String get fmReview;

  /// No description provided for @fmReviewCount.
  ///
  /// In en, this message translates to:
  /// **'Lines added: {added}, removed: {removed}'**
  String fmReviewCount(int added, int removed);

  /// No description provided for @fmReviewFirst.
  ///
  /// In en, this message translates to:
  /// **'Show changes before saving'**
  String get fmReviewFirst;

  /// No description provided for @fmReviewNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing is different'**
  String get fmReviewNone;

  /// No description provided for @fmReviewRough.
  ///
  /// In en, this message translates to:
  /// **'The files differ too much to compare them line by line.'**
  String get fmReviewRough;

  /// No description provided for @fmReviewShow.
  ///
  /// In en, this message translates to:
  /// **'Show changes'**
  String get fmReviewShow;

  /// No description provided for @fmRootHint.
  ///
  /// In en, this message translates to:
  /// **'You work here with the rights of root'**
  String get fmRootHint;

  /// No description provided for @fmSaveUnknown.
  ///
  /// In en, this message translates to:
  /// **'Connection lost. It is not certain whether the file was saved. Your text is still here; save again to find out.'**
  String get fmSaveUnknown;

  /// No description provided for @fmSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved. The former version was kept.'**
  String get fmSaved;

  /// No description provided for @fmSavedNoBackup.
  ///
  /// In en, this message translates to:
  /// **'Saved, without a backup'**
  String get fmSavedNoBackup;

  /// No description provided for @fmSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get fmSearch;

  /// No description provided for @fmSearchBelow.
  ///
  /// In en, this message translates to:
  /// **'Search subfolders too'**
  String get fmSearchBelow;

  /// No description provided for @fmSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get fmSearchHint;

  /// No description provided for @fmSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get fmSelectAll;

  /// No description provided for @fmSelected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} selected} other{{count} selected}}'**
  String fmSelected(int count);

  /// No description provided for @fmSetUp.
  ///
  /// In en, this message translates to:
  /// **'Set up'**
  String get fmSetUp;

  /// No description provided for @fmShowFolder.
  ///
  /// In en, this message translates to:
  /// **'Open folder'**
  String get fmShowFolder;

  /// No description provided for @fmShowPicture.
  ///
  /// In en, this message translates to:
  /// **'Show picture'**
  String get fmShowPicture;

  /// No description provided for @fmShowRights.
  ///
  /// In en, this message translates to:
  /// **'Show permissions and owner'**
  String get fmShowRights;

  /// No description provided for @fmSkip.
  ///
  /// In en, this message translates to:
  /// **'Leave out'**
  String get fmSkip;

  /// No description provided for @fmSkipDenied.
  ///
  /// In en, this message translates to:
  /// **'no permission'**
  String get fmSkipDenied;

  /// No description provided for @fmSkipMount.
  ///
  /// In en, this message translates to:
  /// **'another disk'**
  String get fmSkipMount;

  /// No description provided for @fmSkipNetwork.
  ///
  /// In en, this message translates to:
  /// **'network share'**
  String get fmSkipNetwork;

  /// No description provided for @fmSkipVirtual.
  ///
  /// In en, this message translates to:
  /// **'virtual, takes no space'**
  String get fmSkipVirtual;

  /// No description provided for @fmSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} special file left out} other{{count} special files left out}}'**
  String fmSkipped(int count);

  /// No description provided for @fmSourceChanged.
  ///
  /// In en, this message translates to:
  /// **'the original changed meanwhile'**
  String get fmSourceChanged;

  /// No description provided for @fmSpace.
  ///
  /// In en, this message translates to:
  /// **'Storage analysis'**
  String get fmSpace;

  /// No description provided for @fmSpaceCut.
  ///
  /// In en, this message translates to:
  /// **'Too many entries: only a part was counted. Start in a subfolder.'**
  String get fmSpaceCut;

  /// No description provided for @fmSpaceDirect.
  ///
  /// In en, this message translates to:
  /// **'Files directly in here'**
  String get fmSpaceDirect;

  /// No description provided for @fmSpaceFolders.
  ///
  /// In en, this message translates to:
  /// **'Folders by size'**
  String get fmSpaceFolders;

  /// No description provided for @fmSpaceLargestFiles.
  ///
  /// In en, this message translates to:
  /// **'Largest files'**
  String get fmSpaceLargestFiles;

  /// No description provided for @fmSpaceLargestFolders.
  ///
  /// In en, this message translates to:
  /// **'Largest folders'**
  String get fmSpaceLargestFolders;

  /// No description provided for @fmSpaceMountsUnknown.
  ///
  /// In en, this message translates to:
  /// **'The server does not say what is mounted where. Shares and other disks may be included.'**
  String get fmSpaceMountsUnknown;

  /// No description provided for @fmSpaceNote.
  ///
  /// In en, this message translates to:
  /// **'The sizes of the files count, as SFTP reports them. Files with holes, such as disk images of VMs, look larger than the space they take, and hard links count each time. Nothing is changed or deleted.'**
  String get fmSpaceNote;

  /// No description provided for @fmSpacePartly.
  ///
  /// In en, this message translates to:
  /// **'partly'**
  String get fmSpacePartly;

  /// No description provided for @fmSpaceSkipped.
  ///
  /// In en, this message translates to:
  /// **'Not counted'**
  String get fmSpaceSkipped;

  /// No description provided for @fmSpaceSoFar.
  ///
  /// In en, this message translates to:
  /// **'{files} so far, {size}'**
  String fmSpaceSoFar(String files, String size);

  /// No description provided for @fmSpaceUpTo.
  ///
  /// In en, this message translates to:
  /// **'One level up'**
  String get fmSpaceUpTo;

  /// No description provided for @fmSpaceUsedBy.
  ///
  /// In en, this message translates to:
  /// **'{size} in {path}'**
  String fmSpaceUsedBy(String path, String size);

  /// No description provided for @fmSpaceVirtual.
  ///
  /// In en, this message translates to:
  /// **'This folder comes from the kernel and takes no space.'**
  String get fmSpaceVirtual;

  /// No description provided for @fmStateConnected.
  ///
  /// In en, this message translates to:
  /// **'connected'**
  String get fmStateConnected;

  /// No description provided for @fmStateOff.
  ///
  /// In en, this message translates to:
  /// **'switched off'**
  String get fmStateOff;

  /// No description provided for @fmStorageMounted.
  ///
  /// In en, this message translates to:
  /// **'Lies on the mounted storage {path}. Other systems may use it too.'**
  String fmStorageMounted(String path);

  /// No description provided for @fmStorageShared.
  ///
  /// In en, this message translates to:
  /// **'Lies on the network storage {path}. A change is seen by everyone who uses it.'**
  String fmStorageShared(String path);

  /// No description provided for @fmSwitchServer.
  ///
  /// In en, this message translates to:
  /// **'Switch to {name}'**
  String fmSwitchServer(String name);

  /// No description provided for @fmSwitchServerBody.
  ///
  /// In en, this message translates to:
  /// **'This system belongs to another Proxmox server. Switching ends open folders, transfers and terminal sessions.'**
  String get fmSwitchServerBody;

  /// No description provided for @fmSwitchServerTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch to {name}?'**
  String fmSwitchServerTitle(String name);

  /// No description provided for @fmSystemsUnknown.
  ///
  /// In en, this message translates to:
  /// **'The systems appear here once the app was connected to this server.'**
  String get fmSystemsUnknown;

  /// No description provided for @fmTabCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} tab} other{{count} tabs}}'**
  String fmTabCount(int count);

  /// No description provided for @fmTabOf.
  ///
  /// In en, this message translates to:
  /// **'{folder} on {host}'**
  String fmTabOf(String folder, String host);

  /// No description provided for @fmTabs.
  ///
  /// In en, this message translates to:
  /// **'Open folders'**
  String get fmTabs;

  /// No description provided for @fmTarget.
  ///
  /// In en, this message translates to:
  /// **'Points to'**
  String get fmTarget;

  /// No description provided for @fmTerminalHere.
  ///
  /// In en, this message translates to:
  /// **'Terminal in this folder'**
  String get fmTerminalHere;

  /// No description provided for @fmTerminalHereNot.
  ///
  /// In en, this message translates to:
  /// **'The name of this folder is not safe for a command. Open the terminal and go there by hand.'**
  String get fmTerminalHereNot;

  /// No description provided for @fmTerminalOf.
  ///
  /// In en, this message translates to:
  /// **'Terminal of {name}'**
  String fmTerminalOf(String name);

  /// No description provided for @fmTimeLeft.
  ///
  /// In en, this message translates to:
  /// **'{time} left'**
  String fmTimeLeft(String time);

  /// No description provided for @fmTitle.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get fmTitle;

  /// No description provided for @fmToTrash.
  ///
  /// In en, this message translates to:
  /// **'Move to trash'**
  String get fmToTrash;

  /// No description provided for @fmToTrashHint.
  ///
  /// In en, this message translates to:
  /// **'Can be restored. Still takes the same space until you empty the trash.'**
  String get fmToTrashHint;

  /// No description provided for @fmTooLargeToSave.
  ///
  /// In en, this message translates to:
  /// **'Only files up to {size} can be edited here'**
  String fmTooLargeToSave(String size);

  /// No description provided for @fmTransfers.
  ///
  /// In en, this message translates to:
  /// **'Transfers'**
  String get fmTransfers;

  /// No description provided for @fmTransfersDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} transfer finished} other{{count} transfers finished}}'**
  String fmTransfersDone(int count);

  /// No description provided for @fmTransfersFailed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} failed} other{{count} failed}}'**
  String fmTransfersFailed(int count);

  /// No description provided for @fmTransfersHint.
  ///
  /// In en, this message translates to:
  /// **'Keep the app open while something is transferred. What breaks off can go on later, also after a restart.'**
  String get fmTransfersHint;

  /// No description provided for @fmTransfersOk.
  ///
  /// In en, this message translates to:
  /// **'Without errors'**
  String get fmTransfersOk;

  /// No description provided for @fmTransfersOpen.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} open transfer} other{{count} open transfers}}'**
  String fmTransfersOpen(int count);

  /// No description provided for @fmTrash.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get fmTrash;

  /// No description provided for @fmTrashAbout.
  ///
  /// In en, this message translates to:
  /// **'Trash of the signed-in user on {host}, shared with the desktop if there is one. Nothing in it is ever deleted on its own.'**
  String fmTrashAbout(String host);

  /// No description provided for @fmTrashEmpty.
  ///
  /// In en, this message translates to:
  /// **'The trash is empty'**
  String get fmTrashEmpty;

  /// No description provided for @fmTrashEmptyDo.
  ///
  /// In en, this message translates to:
  /// **'Empty trash'**
  String get fmTrashEmptyDo;

  /// No description provided for @fmTrashEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Empty the trash?'**
  String get fmTrashEmptyTitle;

  /// No description provided for @fmTrashFrom.
  ///
  /// In en, this message translates to:
  /// **'from {folder}'**
  String fmTrashFrom(String folder);

  /// No description provided for @fmTrashNoTitle.
  ///
  /// In en, this message translates to:
  /// **'No trash possible here'**
  String get fmTrashNoTitle;

  /// No description provided for @fmTrashNotPrivate.
  ///
  /// In en, this message translates to:
  /// **'The app cannot keep a trash there that is safe from other users of the system. You can only delete permanently.'**
  String get fmTrashNotPrivate;

  /// No description provided for @fmTrashOtherDisk.
  ///
  /// In en, this message translates to:
  /// **'This lies on a network share or another file system without a trash of its own. Moving it away would mean copying everything. You can only delete permanently.'**
  String get fmTrashOtherDisk;

  /// No description provided for @fmTrashPurgeBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes for good and cannot be undone.'**
  String get fmTrashPurgeBody;

  /// No description provided for @fmTrashRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get fmTrashRestore;

  /// No description provided for @fmTrashRestored.
  ///
  /// In en, this message translates to:
  /// **'{name} is back in {folder}'**
  String fmTrashRestored(String folder, String name);

  /// No description provided for @fmTrashStays.
  ///
  /// In en, this message translates to:
  /// **'Stays, cannot be deleted from here: {count}'**
  String fmTrashStays(int count);

  /// No description provided for @fmTrashed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} entry moved to the trash} other{{count} entries moved to the trash}}'**
  String fmTrashed(int count);

  /// No description provided for @fmTwoPanes.
  ///
  /// In en, this message translates to:
  /// **'Two windows'**
  String get fmTwoPanes;

  /// No description provided for @fmType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get fmType;

  /// No description provided for @fmUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get fmUndo;

  /// No description provided for @fmUnfit.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 name is not possible there and was left out} other{{n} names are not possible there and were left out}}'**
  String fmUnfit(int n);

  /// No description provided for @fmUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get fmUnpin;

  /// No description provided for @fmUnreadableName.
  ///
  /// In en, this message translates to:
  /// **'The app cannot represent this name exactly. To be safe, it changes nothing here; use the terminal.'**
  String get fmUnreadableName;

  /// No description provided for @fmUnsaved.
  ///
  /// In en, this message translates to:
  /// **'Not saved'**
  String get fmUnsaved;

  /// No description provided for @fmUnsavedBody.
  ///
  /// In en, this message translates to:
  /// **'Your changes to this file are not saved.'**
  String get fmUnsavedBody;

  /// No description provided for @fmUnsavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get fmUnsavedTitle;

  /// No description provided for @fmUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload from the phone'**
  String get fmUpload;

  /// No description provided for @fmVerified.
  ///
  /// In en, this message translates to:
  /// **'checked'**
  String get fmVerified;

  /// No description provided for @fmVerifyUploads.
  ///
  /// In en, this message translates to:
  /// **'Read uploads back'**
  String get fmVerifyUploads;

  /// No description provided for @fmVerifyUploadsHint.
  ///
  /// In en, this message translates to:
  /// **'Compares what arrived with the file. Takes the same amount of data again.'**
  String get fmVerifyUploadsHint;

  /// No description provided for @fmVerifying.
  ///
  /// In en, this message translates to:
  /// **'Checking {amount}'**
  String fmVerifying(String amount);

  /// No description provided for @fmVersionLoad.
  ///
  /// In en, this message translates to:
  /// **'Load into the editor'**
  String get fmVersionLoad;

  /// No description provided for @fmVersionLoaded.
  ///
  /// In en, this message translates to:
  /// **'Loaded into the editor. Save to use it.'**
  String get fmVersionLoaded;

  /// No description provided for @fmVersions.
  ///
  /// In en, this message translates to:
  /// **'Former versions'**
  String get fmVersions;

  /// No description provided for @fmVersionsHint.
  ///
  /// In en, this message translates to:
  /// **'They lie as hidden files next to the original, and only its owner can read them. The app never deletes them on its own.'**
  String get fmVersionsHint;

  /// No description provided for @fmVersionsOf.
  ///
  /// In en, this message translates to:
  /// **'Former versions of {name}'**
  String fmVersionsOf(String name);

  /// No description provided for @fmView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get fmView;

  /// No description provided for @fmWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get fmWaiting;

  /// No description provided for @fmWaitingAt.
  ///
  /// In en, this message translates to:
  /// **'Waiting, place {n}'**
  String fmWaitingAt(int n);

  /// No description provided for @fmWorldWritable.
  ///
  /// In en, this message translates to:
  /// **'Every user of the system could change this.'**
  String get fmWorldWritable;

  /// No description provided for @fmWrapLines.
  ///
  /// In en, this message translates to:
  /// **'Wrap long lines'**
  String get fmWrapLines;

  /// No description provided for @fmWrite.
  ///
  /// In en, this message translates to:
  /// **'Write'**
  String get fmWrite;

  /// No description provided for @forget.
  ///
  /// In en, this message translates to:
  /// **'Forget'**
  String get forget;

  /// No description provided for @forgetCertificateBody.
  ///
  /// In en, this message translates to:
  /// **'On the next connection you will be asked to review the certificate again.'**
  String get forgetCertificateBody;

  /// No description provided for @forgetCertificateTitle.
  ///
  /// In en, this message translates to:
  /// **'Forget certificate?'**
  String get forgetCertificateTitle;

  /// No description provided for @fragmentation.
  ///
  /// In en, this message translates to:
  /// **'Fragmentation {value}'**
  String fragmentation(String value);

  /// No description provided for @freeOf.
  ///
  /// In en, this message translates to:
  /// **'{free} free of {total}'**
  String freeOf(String free, String total);

  /// No description provided for @freeRam.
  ///
  /// In en, this message translates to:
  /// **'{free} RAM free'**
  String freeRam(String free);

  /// No description provided for @fromUrlTab.
  ///
  /// In en, this message translates to:
  /// **'From URL'**
  String get fromUrlTab;

  /// No description provided for @fullClone.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get fullClone;

  /// No description provided for @fullCloneHint.
  ///
  /// In en, this message translates to:
  /// **'Independent copy of all disks; needs the full disk space.'**
  String get fullCloneHint;

  /// No description provided for @gatewayOptional.
  ///
  /// In en, this message translates to:
  /// **'Gateway (optional)'**
  String get gatewayOptional;

  /// No description provided for @general.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get general;

  /// No description provided for @growDisk.
  ///
  /// In en, this message translates to:
  /// **'Grow {disk}'**
  String growDisk(String disk);

  /// No description provided for @growDiskAction.
  ///
  /// In en, this message translates to:
  /// **'Grow disk'**
  String get growDiskAction;

  /// No description provided for @guestAgent.
  ///
  /// In en, this message translates to:
  /// **'QEMU guest agent'**
  String get guestAgent;

  /// No description provided for @guestAgentHint.
  ///
  /// In en, this message translates to:
  /// **'Enable if you install qemu-guest-agent in the VM'**
  String get guestAgentHint;

  /// No description provided for @guestDeleted.
  ///
  /// In en, this message translates to:
  /// **'{name} deleted'**
  String guestDeleted(String name);

  /// No description provided for @guideHint.
  ///
  /// In en, this message translates to:
  /// **'The app only types the command. You send it with Enter and answer any questions yourself.'**
  String get guideHint;

  /// No description provided for @guideInsert.
  ///
  /// In en, this message translates to:
  /// **'Insert'**
  String get guideInsert;

  /// No description provided for @guideNext.
  ///
  /// In en, this message translates to:
  /// **'Next step'**
  String get guideNext;

  /// No description provided for @guidePrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous step'**
  String get guidePrevious;

  /// No description provided for @hapticsHint.
  ///
  /// In en, this message translates to:
  /// **'Short vibrations on actions and confirmations'**
  String get hapticsHint;

  /// No description provided for @hapticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Haptic feedback'**
  String get hapticsTitle;

  /// No description provided for @hardware.
  ///
  /// In en, this message translates to:
  /// **'Hardware'**
  String get hardware;

  /// No description provided for @healthCritical.
  ///
  /// In en, this message translates to:
  /// **'Critical'**
  String get healthCritical;

  /// No description provided for @healthGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get healthGood;

  /// No description provided for @healthUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get healthUnknown;

  /// No description provided for @healthWarning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get healthWarning;

  /// No description provided for @healthy.
  ///
  /// In en, this message translates to:
  /// **'Healthy'**
  String get healthy;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get hidePassword;

  /// No description provided for @historyAverage.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get historyAverage;

  /// No description provided for @historyClusterSource.
  ///
  /// In en, this message translates to:
  /// **'Proxmox RRD data of all online nodes, averaged per {step}.'**
  String historyClusterSource(String step);

  /// No description provided for @historyCpu.
  ///
  /// In en, this message translates to:
  /// **'CPU usage'**
  String get historyCpu;

  /// No description provided for @historyDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get historyDay;

  /// No description provided for @historyHour.
  ///
  /// In en, this message translates to:
  /// **'Hour'**
  String get historyHour;

  /// No description provided for @historyIn.
  ///
  /// In en, this message translates to:
  /// **'In'**
  String get historyIn;

  /// No description provided for @historyLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest'**
  String get historyLatest;

  /// No description provided for @historyMemory.
  ///
  /// In en, this message translates to:
  /// **'Memory usage'**
  String get historyMemory;

  /// No description provided for @historyMemoryOf.
  ///
  /// In en, this message translates to:
  /// **'{used} of {total}'**
  String historyMemoryOf(String used, String total);

  /// No description provided for @historyMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get historyMonth;

  /// No description provided for @historyNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network traffic'**
  String get historyNetwork;

  /// No description provided for @historyNoData.
  ///
  /// In en, this message translates to:
  /// **'Proxmox has no data for this period yet.'**
  String get historyNoData;

  /// No description provided for @historyOpen.
  ///
  /// In en, this message translates to:
  /// **'Open history'**
  String get historyOpen;

  /// No description provided for @historyOut.
  ///
  /// In en, this message translates to:
  /// **'Out'**
  String get historyOut;

  /// No description provided for @historyPeak.
  ///
  /// In en, this message translates to:
  /// **'Peak'**
  String get historyPeak;

  /// No description provided for @historySource.
  ///
  /// In en, this message translates to:
  /// **'Proxmox RRD data of {node}, averaged per {step}.'**
  String historySource(String node, String step);

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// No description provided for @historyWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get historyWeek;

  /// No description provided for @historyYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get historyYear;

  /// No description provided for @hostname.
  ///
  /// In en, this message translates to:
  /// **'Hostname'**
  String get hostname;

  /// No description provided for @hostnameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. web-01'**
  String get hostnameHint;

  /// No description provided for @ifaceBond.
  ///
  /// In en, this message translates to:
  /// **'Bond'**
  String get ifaceBond;

  /// No description provided for @ifaceBridge.
  ///
  /// In en, this message translates to:
  /// **'Bridge'**
  String get ifaceBridge;

  /// No description provided for @ifaceBridgeVlanAware.
  ///
  /// In en, this message translates to:
  /// **'Bridge, VLAN-aware'**
  String get ifaceBridgeVlanAware;

  /// No description provided for @ifaceGateway.
  ///
  /// In en, this message translates to:
  /// **'gateway {address}'**
  String ifaceGateway(String address);

  /// No description provided for @ifaceInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get ifaceInactive;

  /// No description provided for @ifaceOn.
  ///
  /// In en, this message translates to:
  /// **'on {device}'**
  String ifaceOn(String device);

  /// No description provided for @ifacePending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get ifacePending;

  /// No description provided for @ifacePort.
  ///
  /// In en, this message translates to:
  /// **'Network port'**
  String get ifacePort;

  /// No description provided for @ifacePorts.
  ///
  /// In en, this message translates to:
  /// **'ports {ports}'**
  String ifacePorts(String ports);

  /// No description provided for @ifaceThisApp.
  ///
  /// In en, this message translates to:
  /// **'This app'**
  String get ifaceThisApp;

  /// No description provided for @ifaceVlan.
  ///
  /// In en, this message translates to:
  /// **'VLAN {id}'**
  String ifaceVlan(String id);

  /// No description provided for @inactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get inactive;

  /// No description provided for @includeRam.
  ///
  /// In en, this message translates to:
  /// **'Include RAM'**
  String get includeRam;

  /// No description provided for @includeRamHint.
  ///
  /// In en, this message translates to:
  /// **'Saves the running state; takes longer and needs space for the RAM'**
  String get includeRamHint;

  /// No description provided for @increase.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get increase;

  /// No description provided for @instance.
  ///
  /// In en, this message translates to:
  /// **'Instance'**
  String get instance;

  /// No description provided for @instanceNotFound.
  ///
  /// In en, this message translates to:
  /// **'Instance {vmid} not found'**
  String instanceNotFound(int vmid);

  /// No description provided for @instances.
  ///
  /// In en, this message translates to:
  /// **'Instances'**
  String get instances;

  /// No description provided for @interfaceRemoved.
  ///
  /// In en, this message translates to:
  /// **'{key} removed'**
  String interfaceRemoved(String key);

  /// No description provided for @interfaceSaved.
  ///
  /// In en, this message translates to:
  /// **'{key} saved'**
  String interfaceSaved(String key);

  /// No description provided for @invalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Invalid number'**
  String get invalidNumber;

  /// No description provided for @ioWait.
  ///
  /// In en, this message translates to:
  /// **'IO wait {value}'**
  String ioWait(String value);

  /// No description provided for @ipAddressCidr.
  ///
  /// In en, this message translates to:
  /// **'Address/prefix'**
  String get ipAddressCidr;

  /// No description provided for @ipNone.
  ///
  /// In en, this message translates to:
  /// **'no {family}'**
  String ipNone(String family);

  /// No description provided for @ipOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get ipOff;

  /// No description provided for @ipStatic.
  ///
  /// In en, this message translates to:
  /// **'Static'**
  String get ipStatic;

  /// No description provided for @isoImage.
  ///
  /// In en, this message translates to:
  /// **'ISO image'**
  String get isoImage;

  /// No description provided for @jobRunNotFound.
  ///
  /// In en, this message translates to:
  /// **'No run found'**
  String get jobRunNotFound;

  /// No description provided for @jobRunUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not assignable'**
  String get jobRunUnknown;

  /// No description provided for @jobRunUnknownHint.
  ///
  /// In en, this message translates to:
  /// **'The last run is only shown when it can be assigned to this job without doubt (daily or weekly schedules).'**
  String get jobRunUnknownHint;

  /// No description provided for @keepDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get keepDaily;

  /// No description provided for @keepHourly.
  ///
  /// In en, this message translates to:
  /// **'Hourly'**
  String get keepHourly;

  /// No description provided for @keepLast.
  ///
  /// In en, this message translates to:
  /// **'Last'**
  String get keepLast;

  /// No description provided for @keepMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get keepMonthly;

  /// No description provided for @keepSecretHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to keep the saved value'**
  String get keepSecretHint;

  /// No description provided for @keepWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get keepWeekly;

  /// No description provided for @keepYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get keepYearly;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System language'**
  String get languageSystem;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @lastBackupAt.
  ///
  /// In en, this message translates to:
  /// **'Last backup: {time}'**
  String lastBackupAt(String time);

  /// No description provided for @legalese.
  ///
  /// In en, this message translates to:
  /// **'© GATGET contributors · Apache License 2.0'**
  String get legalese;

  /// No description provided for @licenses.
  ///
  /// In en, this message translates to:
  /// **'Open-source licenses'**
  String get licenses;

  /// No description provided for @linkedClone.
  ///
  /// In en, this message translates to:
  /// **'Linked'**
  String get linkedClone;

  /// No description provided for @linkedCloneHint.
  ///
  /// In en, this message translates to:
  /// **'Shares the template disks; fast and small, but the template must stay.'**
  String get linkedCloneHint;

  /// No description provided for @linkedCloneOnlyTemplates.
  ///
  /// In en, this message translates to:
  /// **'Linked clones are only possible from templates.'**
  String get linkedCloneOnlyTemplates;

  /// No description provided for @load.
  ///
  /// In en, this message translates to:
  /// **'Load'**
  String get load;

  /// No description provided for @loadAverage.
  ///
  /// In en, this message translates to:
  /// **'Load {values}'**
  String loadAverage(String values);

  /// No description provided for @loadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load data from the server.'**
  String get loadFailed;

  /// No description provided for @lockAfterTitle.
  ///
  /// In en, this message translates to:
  /// **'Lock after'**
  String get lockAfterTitle;

  /// No description provided for @lockFailed.
  ///
  /// In en, this message translates to:
  /// **'Not unlocked. Please try again.'**
  String get lockFailed;

  /// No description provided for @lockImmediately.
  ///
  /// In en, this message translates to:
  /// **'Immediately'**
  String get lockImmediately;

  /// No description provided for @lockReason.
  ///
  /// In en, this message translates to:
  /// **'Unlock GATGET Node'**
  String get lockReason;

  /// No description provided for @lockReasonDisable.
  ///
  /// In en, this message translates to:
  /// **'Confirm to turn off the app lock'**
  String get lockReasonDisable;

  /// No description provided for @lockReasonEnable.
  ///
  /// In en, this message translates to:
  /// **'Confirm to turn on the app lock'**
  String get lockReasonEnable;

  /// No description provided for @lockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock with fingerprint, face or device PIN.'**
  String get lockSubtitle;

  /// No description provided for @lockTitle.
  ///
  /// In en, this message translates to:
  /// **'GATGET Node is locked'**
  String get lockTitle;

  /// No description provided for @lockUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get lockUnlock;

  /// No description provided for @locked.
  ///
  /// In en, this message translates to:
  /// **'Locked: {lock}'**
  String locked(String lock);

  /// No description provided for @lockedAs.
  ///
  /// In en, this message translates to:
  /// **'locked: {lock}'**
  String lockedAs(String lock);

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get login;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to {name}'**
  String loginTitle(String name);

  /// No description provided for @lxcNetLiveHint.
  ///
  /// In en, this message translates to:
  /// **'Network changes of running containers apply immediately.'**
  String get lxcNetLiveHint;

  /// No description provided for @lxcSnapshotHint.
  ///
  /// In en, this message translates to:
  /// **'Container snapshots need storage with snapshot support (e.g. ZFS, LVM-thin, Ceph). Snapshots do not replace backups.'**
  String get lxcSnapshotHint;

  /// No description provided for @machine.
  ///
  /// In en, this message translates to:
  /// **'Machine type'**
  String get machine;

  /// No description provided for @manageServers.
  ///
  /// In en, this message translates to:
  /// **'Manage servers'**
  String get manageServers;

  /// No description provided for @memory.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get memory;

  /// No description provided for @minutesLong.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute} other{{count} minutes}}'**
  String minutesLong(int count);

  /// No description provided for @missingPrivilege.
  ///
  /// In en, this message translates to:
  /// **'Your account lacks the permission {privilege}.'**
  String missingPrivilege(String privilege);

  /// No description provided for @mntAttention.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 system needs maintenance} other{{count} systems need maintenance}}'**
  String mntAttention(int count);

  /// No description provided for @mntAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available updates'**
  String get mntAvailable;

  /// No description provided for @mntBackupChecking.
  ///
  /// In en, this message translates to:
  /// **'Looking for the last backup …'**
  String get mntBackupChecking;

  /// No description provided for @mntBackupFirst.
  ///
  /// In en, this message translates to:
  /// **'Back up first'**
  String get mntBackupFirst;

  /// No description provided for @mntBackupLastFailed.
  ///
  /// In en, this message translates to:
  /// **'The last backup failed.'**
  String get mntBackupLastFailed;

  /// No description provided for @mntBackupNone.
  ///
  /// In en, this message translates to:
  /// **'No backup found.'**
  String get mntBackupNone;

  /// No description provided for @mntBackupOld.
  ///
  /// In en, this message translates to:
  /// **'Last backup: {when} – not very recent'**
  String mntBackupOld(String when);

  /// No description provided for @mntBackupRecent.
  ///
  /// In en, this message translates to:
  /// **'Last backup: {when}'**
  String mntBackupRecent(String when);

  /// No description provided for @mntBackupSpace.
  ///
  /// In en, this message translates to:
  /// **'The backup storage is getting full. Another backup may not fit.'**
  String get mntBackupSpace;

  /// No description provided for @mntBackupUnknown.
  ///
  /// In en, this message translates to:
  /// **'The backup status could not be read.'**
  String get mntBackupUnknown;

  /// No description provided for @mntBrokenBlock.
  ///
  /// In en, this message translates to:
  /// **'An earlier installation was not completed. Finish it first.'**
  String get mntBrokenBlock;

  /// No description provided for @mntBrokenPackages.
  ///
  /// In en, this message translates to:
  /// **'Packages not completely installed'**
  String get mntBrokenPackages;

  /// No description provided for @mntBrokenPackagesHint.
  ///
  /// In en, this message translates to:
  /// **'Some packages are only half installed or not configured. This has to be fixed before further updates.'**
  String get mntBrokenPackagesHint;

  /// No description provided for @mntBusy.
  ///
  /// In en, this message translates to:
  /// **'The package manager is in use ({program}). The app waits for it and never removes its lock.'**
  String mntBusy(String program);

  /// No description provided for @mntCertAutoHint.
  ///
  /// In en, this message translates to:
  /// **'Proxmox normally renews this certificate by itself. Check the task list of the node if that does not happen.'**
  String get mntCertAutoHint;

  /// No description provided for @mntCertCustomHint.
  ///
  /// In en, this message translates to:
  /// **'This is your own certificate. Renew it the way you installed it (for example ACME); this app then asks you to confirm the new one.'**
  String get mntCertCustomHint;

  /// No description provided for @mntCertExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired on {date}'**
  String mntCertExpired(String date);

  /// No description provided for @mntCertUnknown.
  ///
  /// In en, this message translates to:
  /// **'Validity unknown'**
  String get mntCertUnknown;

  /// No description provided for @mntCertValid.
  ///
  /// In en, this message translates to:
  /// **'Valid until {date}'**
  String mntCertValid(String date);

  /// No description provided for @mntCertificate.
  ///
  /// In en, this message translates to:
  /// **'Web interface certificate'**
  String get mntCertificate;

  /// No description provided for @mntCertificates.
  ///
  /// In en, this message translates to:
  /// **'Node certificates'**
  String get mntCertificates;

  /// No description provided for @mntCertificatesHint.
  ///
  /// In en, this message translates to:
  /// **'See how long they are valid'**
  String get mntCertificatesHint;

  /// No description provided for @mntCertificatesIntro.
  ///
  /// In en, this message translates to:
  /// **'Proxmox renews its own certificates in time. You only have to act if one is about to expire.'**
  String get mntCertificatesIntro;

  /// No description provided for @mntCertificatesTrusted.
  ///
  /// In en, this message translates to:
  /// **'Fingerprints this app accepts'**
  String get mntCertificatesTrusted;

  /// No description provided for @mntChangelog.
  ///
  /// In en, this message translates to:
  /// **'Show changelog'**
  String get mntChangelog;

  /// No description provided for @mntChangelogUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No changelog available for this package.'**
  String get mntChangelogUnavailable;

  /// No description provided for @mntCheck.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get mntCheck;

  /// No description provided for @mntCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get mntCheckAgain;

  /// No description provided for @mntCheckAll.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Check 1 system} other{Check {count} systems}}'**
  String mntCheckAll(int count);

  /// No description provided for @mntCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'The last check failed'**
  String get mntCheckFailed;

  /// No description provided for @mntCheckFailedHint.
  ///
  /// In en, this message translates to:
  /// **'Check again to see the reason.'**
  String get mntCheckFailedHint;

  /// No description provided for @mntCheckedAt.
  ///
  /// In en, this message translates to:
  /// **'Checked: {when}'**
  String mntCheckedAt(String when);

  /// No description provided for @mntChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates …'**
  String get mntChecking;

  /// No description provided for @mntCheckingAll.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} checked'**
  String mntCheckingAll(int done, int total);

  /// No description provided for @mntChecksBlocked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 point prevents the upgrade} other{{count} points prevent the upgrade}}'**
  String mntChecksBlocked(int count);

  /// No description provided for @mntChecksOk.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 check passed} other{{count} checks passed}}'**
  String mntChecksOk(int count);

  /// No description provided for @mntChecksPassed.
  ///
  /// In en, this message translates to:
  /// **'All checks passed'**
  String get mntChecksPassed;

  /// No description provided for @mntChecksWarnings.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 point to note} other{{count} points to note}}'**
  String mntChecksWarnings(int count);

  /// No description provided for @mntCkBackports.
  ///
  /// In en, this message translates to:
  /// **'Backports are active'**
  String get mntCkBackports;

  /// No description provided for @mntCkBackportsHint.
  ///
  /// In en, this message translates to:
  /// **'Packages from backports can get in the way. Disable the source for the upgrade.'**
  String get mntCkBackportsHint;

  /// No description provided for @mntCkBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup from the last 24 hours'**
  String get mntCkBackup;

  /// No description provided for @mntCkBackupHint.
  ///
  /// In en, this message translates to:
  /// **'Without a recent successful backup there is no way back.'**
  String get mntCkBackupHint;

  /// No description provided for @mntCkBootSpace.
  ///
  /// In en, this message translates to:
  /// **'Free space on /boot'**
  String get mntCkBootSpace;

  /// No description provided for @mntCkBusy.
  ///
  /// In en, this message translates to:
  /// **'Package manager in use'**
  String get mntCkBusy;

  /// No description provided for @mntCkContainer.
  ///
  /// In en, this message translates to:
  /// **'Proxmox can run the new release as a container'**
  String get mntCkContainer;

  /// No description provided for @mntCkContainerBad.
  ///
  /// In en, this message translates to:
  /// **'Your node’s pve-container {version} does not know this release yet. The container might not start afterwards. Update the node first.'**
  String mntCkContainerBad(String version);

  /// No description provided for @mntCkContainerUnknown.
  ///
  /// In en, this message translates to:
  /// **'The version of pve-container could not be read. Make sure the node is up to date.'**
  String get mntCkContainerUnknown;

  /// No description provided for @mntCkExcluded.
  ///
  /// In en, this message translates to:
  /// **'Data outside the backup'**
  String get mntCkExcluded;

  /// No description provided for @mntCkExcludedHint.
  ///
  /// In en, this message translates to:
  /// **'These volumes are in no backup. Save important data from them separately.'**
  String get mntCkExcludedHint;

  /// No description provided for @mntCkFailedUnits.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 failed service} other{{count} failed services}}'**
  String mntCkFailedUnits(int count);

  /// No description provided for @mntCkForeign.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 package without a source} other{{count} packages without a source}}'**
  String mntCkForeign(int count);

  /// No description provided for @mntCkForeignHint.
  ///
  /// In en, this message translates to:
  /// **'Installed by hand or left over. They are not upgraded.'**
  String get mntCkForeignHint;

  /// No description provided for @mntCkHeld.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 held package} other{{count} held packages}}'**
  String mntCkHeld(int count);

  /// No description provided for @mntCkHeldHint.
  ///
  /// In en, this message translates to:
  /// **'Held packages stay on the old version and can block the upgrade.'**
  String get mntCkHeldHint;

  /// No description provided for @mntCkNesting.
  ///
  /// In en, this message translates to:
  /// **'Container option “Nesting”'**
  String get mntCkNesting;

  /// No description provided for @mntCkNestingHint.
  ///
  /// In en, this message translates to:
  /// **'Newer releases need “Nesting” in unprivileged containers, otherwise some services do not start. Enable it in the container options.'**
  String get mntCkNestingHint;

  /// No description provided for @mntCkNoBroken.
  ///
  /// In en, this message translates to:
  /// **'No incomplete packages'**
  String get mntCkNoBroken;

  /// No description provided for @mntCkNoHeld.
  ///
  /// In en, this message translates to:
  /// **'No held packages'**
  String get mntCkNoHeld;

  /// No description provided for @mntCkNoThirdParty.
  ///
  /// In en, this message translates to:
  /// **'No third-party sources'**
  String get mntCkNoThirdParty;

  /// No description provided for @mntCkNotVerified.
  ///
  /// In en, this message translates to:
  /// **'Backup not verified'**
  String get mntCkNotVerified;

  /// No description provided for @mntCkNotVerifiedHint.
  ///
  /// In en, this message translates to:
  /// **'Only Proxmox Backup Server can verify archives. A test restore gives certainty.'**
  String get mntCkNotVerifiedHint;

  /// No description provided for @mntCkPending.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 regular update pending} other{{count} regular updates pending}}'**
  String mntCkPending(int count);

  /// No description provided for @mntCkPendingHint.
  ///
  /// In en, this message translates to:
  /// **'Install the normal updates first.'**
  String get mntCkPendingHint;

  /// No description provided for @mntCkRebootHint.
  ///
  /// In en, this message translates to:
  /// **'Restart the system before the upgrade.'**
  String get mntCkRebootHint;

  /// No description provided for @mntCkRoot.
  ///
  /// In en, this message translates to:
  /// **'Root rights'**
  String get mntCkRoot;

  /// No description provided for @mntCkServices.
  ///
  /// In en, this message translates to:
  /// **'Programs with their own upgrade steps'**
  String get mntCkServices;

  /// No description provided for @mntCkServicesHint.
  ///
  /// In en, this message translates to:
  /// **'Databases and runtimes often change their major version. Read their upgrade notes first.'**
  String get mntCkServicesHint;

  /// No description provided for @mntCkSources.
  ///
  /// In en, this message translates to:
  /// **'Package sources of the distribution'**
  String get mntCkSources;

  /// No description provided for @mntCkSourcesMixed.
  ///
  /// In en, this message translates to:
  /// **'Sources of another release are active: {names}'**
  String mntCkSourcesMixed(String names);

  /// No description provided for @mntCkSourcesNone.
  ///
  /// In en, this message translates to:
  /// **'No package source of the distribution is active.'**
  String get mntCkSourcesNone;

  /// No description provided for @mntCkSpace.
  ///
  /// In en, this message translates to:
  /// **'Free disk space'**
  String get mntCkSpace;

  /// No description provided for @mntCkSpaceUnknown.
  ///
  /// In en, this message translates to:
  /// **'Could not be determined.'**
  String get mntCkSpaceUnknown;

  /// No description provided for @mntCkSpaceValue.
  ///
  /// In en, this message translates to:
  /// **'{free} free, {needed} recommended'**
  String mntCkSpaceValue(String free, String needed);

  /// No description provided for @mntCkSystem.
  ///
  /// In en, this message translates to:
  /// **'Supported starting point'**
  String get mntCkSystem;

  /// No description provided for @mntCkSystemBad.
  ///
  /// In en, this message translates to:
  /// **'The system no longer runs the release this upgrade starts from.'**
  String get mntCkSystemBad;

  /// No description provided for @mntCkThirdParty.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 third-party source} other{{count} third-party sources}}'**
  String mntCkThirdParty(int count);

  /// No description provided for @mntCkThirdPartyHint.
  ///
  /// In en, this message translates to:
  /// **'Find out whether they already offer packages for the new release. If not, disable them before the upgrade.'**
  String get mntCkThirdPartyHint;

  /// No description provided for @mntCkUpToDate.
  ///
  /// In en, this message translates to:
  /// **'All regular updates installed'**
  String get mntCkUpToDate;

  /// No description provided for @mntCkVerified.
  ///
  /// In en, this message translates to:
  /// **'Backup verified'**
  String get mntCkVerified;

  /// No description provided for @mntCkVerifyFailed.
  ///
  /// In en, this message translates to:
  /// **'The backup failed its verification'**
  String get mntCkVerifyFailed;

  /// No description provided for @mntConsoleOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'On this system, only the package manager itself shows everything that will change, including removed packages and new signing keys. You confirm it in the console:'**
  String get mntConsoleOnlyHint;

  /// No description provided for @mntConsoleOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Install in the console'**
  String get mntConsoleOnlyTitle;

  /// No description provided for @mntConsoleTab.
  ///
  /// In en, this message translates to:
  /// **'Upgrade {name}'**
  String mntConsoleTab(String name);

  /// No description provided for @mntDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get mntDetails;

  /// No description provided for @mntDownloadSize.
  ///
  /// In en, this message translates to:
  /// **'{size} download'**
  String mntDownloadSize(String size);

  /// No description provided for @mntDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration: {duration}'**
  String mntDuration(String duration);

  /// No description provided for @mntFailInterruptedBefore.
  ///
  /// In en, this message translates to:
  /// **'An earlier installation was interrupted and has to be finished first.'**
  String get mntFailInterruptedBefore;

  /// No description provided for @mntFailLocked.
  ///
  /// In en, this message translates to:
  /// **'Another program was using the package manager. Try again when it is done.'**
  String get mntFailLocked;

  /// No description provided for @mntFailNetwork.
  ///
  /// In en, this message translates to:
  /// **'Packages could not be downloaded. Check the network and the package sources of the system.'**
  String get mntFailNetwork;

  /// No description provided for @mntFailNoSpace.
  ///
  /// In en, this message translates to:
  /// **'The disk is full. Free some space, then check again.'**
  String get mntFailNoSpace;

  /// No description provided for @mntFailPackage.
  ///
  /// In en, this message translates to:
  /// **'A package could not be installed. The output shows which one.'**
  String get mntFailPackage;

  /// No description provided for @mntFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get mntFilterAll;

  /// No description provided for @mntFilterEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matching systems.'**
  String get mntFilterEmpty;

  /// No description provided for @mntFilterKind.
  ///
  /// In en, this message translates to:
  /// **'Filter by type'**
  String get mntFilterKind;

  /// No description provided for @mntFilterOutdated.
  ///
  /// In en, this message translates to:
  /// **'Old release'**
  String get mntFilterOutdated;

  /// No description provided for @mntFilterProblems.
  ///
  /// In en, this message translates to:
  /// **'Problems'**
  String get mntFilterProblems;

  /// No description provided for @mntFilterRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get mntFilterRestart;

  /// No description provided for @mntFilterUpdates.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get mntFilterUpdates;

  /// No description provided for @mntFreeSpaceOn.
  ///
  /// In en, this message translates to:
  /// **'Free on {mount}'**
  String mntFreeSpaceOn(String mount);

  /// No description provided for @mntGiveUp.
  ///
  /// In en, this message translates to:
  /// **'Stop looking'**
  String get mntGiveUp;

  /// No description provided for @mntGiveUpHint.
  ///
  /// In en, this message translates to:
  /// **'This changes nothing on the system: an installation that is still running continues. Use it when the system was restored, replaced or removed.'**
  String get mntGiveUpHint;

  /// No description provided for @mntGiveUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop looking for the outcome?'**
  String get mntGiveUpTitle;

  /// No description provided for @mntGuided.
  ///
  /// In en, this message translates to:
  /// **'Update several in a row'**
  String get mntGuided;

  /// No description provided for @mntGuidedContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue anyway'**
  String get mntGuidedContinue;

  /// No description provided for @mntGuidedDone.
  ///
  /// In en, this message translates to:
  /// **'All systems done'**
  String get mntGuidedDone;

  /// No description provided for @mntGuidedDoneHint.
  ///
  /// In en, this message translates to:
  /// **'Restarts are never done automatically. The overview shows which systems need one.'**
  String get mntGuidedDoneHint;

  /// No description provided for @mntGuidedFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get mntGuidedFinish;

  /// No description provided for @mntGuidedHint.
  ///
  /// In en, this message translates to:
  /// **'The app goes through the systems one by one. You confirm each installation; if one fails, the app stops there.'**
  String get mntGuidedHint;

  /// No description provided for @mntGuidedInstall.
  ///
  /// In en, this message translates to:
  /// **'Check and update {name}'**
  String mntGuidedInstall(String name);

  /// No description provided for @mntGuidedNext.
  ///
  /// In en, this message translates to:
  /// **'Continue with {name}'**
  String mntGuidedNext(String name);

  /// No description provided for @mntGuidedSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get mntGuidedSkip;

  /// No description provided for @mntGuidedSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get mntGuidedSkipped;

  /// No description provided for @mntGuidedStart.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Start with 1 system} other{Start with {count} systems}}'**
  String mntGuidedStart(int count);

  /// No description provided for @mntGuidedStopped.
  ///
  /// In en, this message translates to:
  /// **'This update did not succeed. Look into it before you go on with the next system.'**
  String get mntGuidedStopped;

  /// No description provided for @mntGuidedTitle.
  ///
  /// In en, this message translates to:
  /// **'Guided maintenance'**
  String get mntGuidedTitle;

  /// No description provided for @mntGuidedWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the result …'**
  String get mntGuidedWaiting;

  /// No description provided for @mntHeld.
  ///
  /// In en, this message translates to:
  /// **'Held back by you'**
  String get mntHeld;

  /// No description provided for @mntHistory.
  ///
  /// In en, this message translates to:
  /// **'Update history'**
  String get mntHistory;

  /// No description provided for @mntHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No updates installed with the app yet.'**
  String get mntHistoryEmpty;

  /// No description provided for @mntHistoryNote.
  ///
  /// In en, this message translates to:
  /// **'Shows updates started with this app on this device.'**
  String get mntHistoryNote;

  /// No description provided for @mntImpact.
  ///
  /// In en, this message translates to:
  /// **'What to expect'**
  String get mntImpact;

  /// No description provided for @mntImpactDuration.
  ///
  /// In en, this message translates to:
  /// **'Usually 15 to 60 minutes, longer on slow disks.'**
  String get mntImpactDuration;

  /// No description provided for @mntImpactLxc.
  ///
  /// In en, this message translates to:
  /// **'The container shares the kernel of the node; no kernel is replaced.'**
  String get mntImpactLxc;

  /// No description provided for @mntImpactNoWayBack.
  ///
  /// In en, this message translates to:
  /// **'Going back is only possible by restoring the backup.'**
  String get mntImpactNoWayBack;

  /// No description provided for @mntImpactQuestions.
  ///
  /// In en, this message translates to:
  /// **'The package manager asks questions, for example about changed configuration files. You decide in the console.'**
  String get mntImpactQuestions;

  /// No description provided for @mntImpactServices.
  ///
  /// In en, this message translates to:
  /// **'Services stop and restart during the upgrade.'**
  String get mntImpactServices;

  /// No description provided for @mntImpactVm.
  ///
  /// In en, this message translates to:
  /// **'A new kernel is installed and needs a restart at the end.'**
  String get mntImpactVm;

  /// No description provided for @mntIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Incomplete answer'**
  String get mntIncomplete;

  /// No description provided for @mntIncompleteHint.
  ///
  /// In en, this message translates to:
  /// **'The answer of the system was cut off. Nothing is shown as up to date because of that. Try again.'**
  String get mntIncompleteHint;

  /// No description provided for @mntIndexAge.
  ///
  /// In en, this message translates to:
  /// **'Package lists from'**
  String get mntIndexAge;

  /// No description provided for @mntInstall.
  ///
  /// In en, this message translates to:
  /// **'Install updates …'**
  String get mntInstall;

  /// No description provided for @mntInstallConfigNote.
  ///
  /// In en, this message translates to:
  /// **'Configuration files you changed stay as they are.'**
  String get mntInstallConfigNote;

  /// No description provided for @mntInstallNodeNote.
  ///
  /// In en, this message translates to:
  /// **'Your instances keep running. The node is not restarted automatically.'**
  String get mntInstallNodeNote;

  /// No description provided for @mntInstallNow.
  ///
  /// In en, this message translates to:
  /// **'Install now'**
  String get mntInstallNow;

  /// No description provided for @mntInstallServicesNote.
  ///
  /// In en, this message translates to:
  /// **'Services may restart briefly. The system itself is not restarted.'**
  String get mntInstallServicesNote;

  /// No description provided for @mntInstallTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Install 1 update?} other{Install {count} updates?}}'**
  String mntInstallTitle(int count);

  /// No description provided for @mntInstalledVersion.
  ///
  /// In en, this message translates to:
  /// **'Installed version'**
  String get mntInstalledVersion;

  /// No description provided for @mntJobFailed.
  ///
  /// In en, this message translates to:
  /// **'Installation failed'**
  String get mntJobFailed;

  /// No description provided for @mntJobInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Installation interrupted'**
  String get mntJobInterrupted;

  /// No description provided for @mntJobInterruptedHint.
  ///
  /// In en, this message translates to:
  /// **'The system restarted or the installation was stopped before it finished. Check the system.'**
  String get mntJobInterruptedHint;

  /// No description provided for @mntJobLost.
  ///
  /// In en, this message translates to:
  /// **'Outcome could not be determined'**
  String get mntJobLost;

  /// No description provided for @mntJobLostHint.
  ///
  /// In en, this message translates to:
  /// **'The installation may have run completely, partly or not at all. Check the system before you install again.'**
  String get mntJobLostHint;

  /// No description provided for @mntJobNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Installation did not start'**
  String get mntJobNotStarted;

  /// No description provided for @mntJobNotStartedHint.
  ///
  /// In en, this message translates to:
  /// **'The request never reached the system. Nothing was installed.'**
  String get mntJobNotStartedHint;

  /// No description provided for @mntJobOtherServer.
  ///
  /// In en, this message translates to:
  /// **'This belongs to a different server than the active one.'**
  String get mntJobOtherServer;

  /// No description provided for @mntJobPlanChanged.
  ///
  /// In en, this message translates to:
  /// **'The updates have changed'**
  String get mntJobPlanChanged;

  /// No description provided for @mntJobPlanChangedHint.
  ///
  /// In en, this message translates to:
  /// **'New package versions appeared after you confirmed. Nothing was installed. Check again.'**
  String get mntJobPlanChangedHint;

  /// No description provided for @mntJobRunning.
  ///
  /// In en, this message translates to:
  /// **'Updates are being installed'**
  String get mntJobRunning;

  /// No description provided for @mntJobRunningHint.
  ///
  /// In en, this message translates to:
  /// **'The installation runs on the system itself. It continues when you close the app or lose the connection.'**
  String get mntJobRunningHint;

  /// No description provided for @mntJobSucceeded.
  ///
  /// In en, this message translates to:
  /// **'Updates installed'**
  String get mntJobSucceeded;

  /// No description provided for @mntJobSucceededHint.
  ///
  /// In en, this message translates to:
  /// **'The package manager finished without errors.'**
  String get mntJobSucceededHint;

  /// No description provided for @mntJobUnknown.
  ///
  /// In en, this message translates to:
  /// **'Outcome not known yet'**
  String get mntJobUnknown;

  /// No description provided for @mntJobUnknownHint.
  ///
  /// In en, this message translates to:
  /// **'It is unclear whether the installation started. The app looks it up as soon as the system answers and does not start it again.'**
  String get mntJobUnknownHint;

  /// No description provided for @mntJobWrongSystem.
  ///
  /// In en, this message translates to:
  /// **'Wrong system'**
  String get mntJobWrongSystem;

  /// No description provided for @mntJobWrongSystemHint.
  ///
  /// In en, this message translates to:
  /// **'The system is not the one you checked. Nothing was installed.'**
  String get mntJobWrongSystemHint;

  /// No description provided for @mntKeptBack.
  ///
  /// In en, this message translates to:
  /// **'Not installed for now'**
  String get mntKeptBack;

  /// No description provided for @mntKeptConfigs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 configuration file kept} other{{count} configuration files kept}}'**
  String mntKeptConfigs(int count);

  /// No description provided for @mntKeptConfigsHint.
  ///
  /// In en, this message translates to:
  /// **'The packages brought new versions, but yours were changed and stay active. The new ones are next to them:'**
  String get mntKeptConfigsHint;

  /// No description provided for @mntKindNode.
  ///
  /// In en, this message translates to:
  /// **'Proxmox node'**
  String get mntKindNode;

  /// No description provided for @mntKindSsh.
  ///
  /// In en, this message translates to:
  /// **'SSH host'**
  String get mntKindSsh;

  /// No description provided for @mntLastContact.
  ///
  /// In en, this message translates to:
  /// **'last contact {time}'**
  String mntLastContact(String time);

  /// No description provided for @mntLinkFailed.
  ///
  /// In en, this message translates to:
  /// **'Not assigned'**
  String get mntLinkFailed;

  /// No description provided for @mntLinkVerifying.
  ///
  /// In en, this message translates to:
  /// **'Checking whether it is the right machine …'**
  String get mntLinkVerifying;

  /// No description provided for @mntLinked.
  ///
  /// In en, this message translates to:
  /// **'{host} assigned to {name}'**
  String mntLinked(String host, String name);

  /// No description provided for @mntMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String mntMinutes(int count);

  /// No description provided for @mntMore.
  ///
  /// In en, this message translates to:
  /// **'More maintenance'**
  String get mntMore;

  /// No description provided for @mntNewVersion.
  ///
  /// In en, this message translates to:
  /// **'New version'**
  String get mntNewVersion;

  /// No description provided for @mntNoConsole.
  ///
  /// In en, this message translates to:
  /// **'The app has no console for this system. Run the steps in another terminal.'**
  String get mntNoConsole;

  /// No description provided for @mntNoContact.
  ///
  /// In en, this message translates to:
  /// **'No connection to the system'**
  String get mntNoContact;

  /// No description provided for @mntNoContactHint.
  ///
  /// In en, this message translates to:
  /// **'That says nothing about the update: it keeps running on the system. The display continues as soon as the connection is back.'**
  String get mntNoContactHint;

  /// No description provided for @mntNoSpaceBlock.
  ///
  /// In en, this message translates to:
  /// **'Not enough free disk space for these updates.'**
  String get mntNoSpaceBlock;

  /// No description provided for @mntNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Nothing was installed'**
  String get mntNotStarted;

  /// No description provided for @mntNotStartedCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'The list of updates is outdated. Check again first.'**
  String get mntNotStartedCheckAgain;

  /// No description provided for @mntNotStartedInProgress.
  ///
  /// In en, this message translates to:
  /// **'Another update or check of this system is still running.'**
  String get mntNotStartedInProgress;

  /// No description provided for @mntNotStartedRefused.
  ///
  /// In en, this message translates to:
  /// **'The system could not start the installation, for example because its disk is full or read-only.'**
  String get mntNotStartedRefused;

  /// No description provided for @mntNotStartedWrongSystem.
  ///
  /// In en, this message translates to:
  /// **'The system that answered is not the one you checked. Check again before installing.'**
  String get mntNotStartedWrongSystem;

  /// No description provided for @mntNothingToInstall.
  ///
  /// In en, this message translates to:
  /// **'Everything is up to date.'**
  String get mntNothingToInstall;

  /// No description provided for @mntOpenConsole.
  ///
  /// In en, this message translates to:
  /// **'Open console'**
  String get mntOpenConsole;

  /// No description provided for @mntOrigin.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get mntOrigin;

  /// No description provided for @mntOutput.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get mntOutput;

  /// No description provided for @mntPackageManager.
  ///
  /// In en, this message translates to:
  /// **'Package manager'**
  String get mntPackageManager;

  /// No description provided for @mntPackageNew.
  ///
  /// In en, this message translates to:
  /// **'New: {version}'**
  String mntPackageNew(String version);

  /// No description provided for @mntPackageRemoved.
  ///
  /// In en, this message translates to:
  /// **'Will be removed'**
  String get mntPackageRemoved;

  /// No description provided for @mntPackages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 package} other{{count} packages}}'**
  String mntPackages(int count);

  /// No description provided for @mntPhaseChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the result'**
  String get mntPhaseChecking;

  /// No description provided for @mntPhaseDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading'**
  String get mntPhaseDownloading;

  /// No description provided for @mntPhaseInstalling.
  ///
  /// In en, this message translates to:
  /// **'Installing'**
  String get mntPhaseInstalling;

  /// No description provided for @mntPhaseStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting'**
  String get mntPhaseStarting;

  /// No description provided for @mntPhaseVerifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying system and updates'**
  String get mntPhaseVerifying;

  /// No description provided for @mntPlanFailed.
  ///
  /// In en, this message translates to:
  /// **'The package manager could not work out the updates, so nothing can be installed here.'**
  String get mntPlanFailed;

  /// No description provided for @mntProblemAgentDisabled.
  ///
  /// In en, this message translates to:
  /// **'Guest agent switched off'**
  String get mntProblemAgentDisabled;

  /// No description provided for @mntProblemAgentDisabledHint.
  ///
  /// In en, this message translates to:
  /// **'The app reaches a VM through the QEMU guest agent. Install it in the VM, enable it in the VM options and restart the VM – or assign an SSH host.'**
  String get mntProblemAgentDisabledHint;

  /// No description provided for @mntProblemAgentExec.
  ///
  /// In en, this message translates to:
  /// **'Guest agent does not allow commands'**
  String get mntProblemAgentExec;

  /// No description provided for @mntProblemAgentExecHint.
  ///
  /// In en, this message translates to:
  /// **'The guest agent in the VM is configured to refuse commands. Change that in the VM, or assign an SSH host.'**
  String get mntProblemAgentExecHint;

  /// No description provided for @mntProblemAgentForbidden.
  ///
  /// In en, this message translates to:
  /// **'Permission for the guest agent missing'**
  String get mntProblemAgentForbidden;

  /// No description provided for @mntProblemAgentForbiddenHint.
  ///
  /// In en, this message translates to:
  /// **'Your sign-in may not run commands through the guest agent. Proxmox VE 9 needs VM.GuestAgent.Unrestricted, version 8 VM.Monitor. Alternatively, assign an SSH host.'**
  String get mntProblemAgentForbiddenHint;

  /// No description provided for @mntProblemAgentNotRunning.
  ///
  /// In en, this message translates to:
  /// **'Guest agent does not answer'**
  String get mntProblemAgentNotRunning;

  /// No description provided for @mntProblemAgentNotRunningHint.
  ///
  /// In en, this message translates to:
  /// **'The guest agent is enabled but not running in the VM. Install or start it there (package qemu-guest-agent) – or assign an SSH host.'**
  String get mntProblemAgentNotRunningHint;

  /// No description provided for @mntProblemMissing.
  ///
  /// In en, this message translates to:
  /// **'Instance not found'**
  String get mntProblemMissing;

  /// No description provided for @mntProblemMissingHint.
  ///
  /// In en, this message translates to:
  /// **'The node does not know this instance. It may have been moved or deleted.'**
  String get mntProblemMissingHint;

  /// No description provided for @mntProblemNoShell.
  ///
  /// In en, this message translates to:
  /// **'No usable shell'**
  String get mntProblemNoShell;

  /// No description provided for @mntProblemNoShellHint.
  ///
  /// In en, this message translates to:
  /// **'The system has no Linux shell the app could use. This is normal for Windows and closed appliances.'**
  String get mntProblemNoShellHint;

  /// No description provided for @mntProblemNotLinked.
  ///
  /// In en, this message translates to:
  /// **'Access to the node is missing'**
  String get mntProblemNotLinked;

  /// No description provided for @mntProblemNotLinkedHint.
  ///
  /// In en, this message translates to:
  /// **'Containers are updated through their node. Set up the access once; it covers all of them.'**
  String get mntProblemNotLinkedHint;

  /// No description provided for @mntProblemNotRoot.
  ///
  /// In en, this message translates to:
  /// **'Root rights missing'**
  String get mntProblemNotRoot;

  /// No description provided for @mntProblemNotRootHint.
  ///
  /// In en, this message translates to:
  /// **'Updates need root rights. Sign in as root, or allow the user sudo without a password on the system.'**
  String get mntProblemNotRootHint;

  /// No description provided for @mntProblemSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign-in needed'**
  String get mntProblemSignIn;

  /// No description provided for @mntProblemSignInHint.
  ///
  /// In en, this message translates to:
  /// **'The password or passphrase for the SSH host is not stored. Sign in to continue.'**
  String get mntProblemSignInHint;

  /// No description provided for @mntProblemStopped.
  ///
  /// In en, this message translates to:
  /// **'Not running'**
  String get mntProblemStopped;

  /// No description provided for @mntProblemStoppedHint.
  ///
  /// In en, this message translates to:
  /// **'Updates can only be checked while the instance is running. The app does not start it on its own.'**
  String get mntProblemStoppedHint;

  /// No description provided for @mntProblemWindows.
  ///
  /// In en, this message translates to:
  /// **'Windows is not supported'**
  String get mntProblemWindows;

  /// No description provided for @mntProblemWindowsHint.
  ///
  /// In en, this message translates to:
  /// **'Windows has no dependable official way to install updates through the guest agent. Use Windows Update in the VM.'**
  String get mntProblemWindowsHint;

  /// No description provided for @mntProblemWrongMachine.
  ///
  /// In en, this message translates to:
  /// **'This is a different machine'**
  String get mntProblemWrongMachine;

  /// No description provided for @mntProblemWrongMachineHint.
  ///
  /// In en, this message translates to:
  /// **'The SSH host does not prove to be this system, so nothing is done there. Choose the right host.'**
  String get mntProblemWrongMachineHint;

  /// No description provided for @mntPveAllBackedUp.
  ///
  /// In en, this message translates to:
  /// **'Every instance has a backup'**
  String get mntPveAllBackedUp;

  /// No description provided for @mntPveChecking.
  ///
  /// In en, this message translates to:
  /// **'The node runs the official checklist …'**
  String get mntPveChecking;

  /// No description provided for @mntPveGuide.
  ///
  /// In en, this message translates to:
  /// **'Official guide'**
  String get mntPveGuide;

  /// No description provided for @mntPveIncomplete.
  ///
  /// In en, this message translates to:
  /// **'The checklist did not run to its end. Missing problems prove nothing.'**
  String get mntPveIncomplete;

  /// No description provided for @mntPveNoBackup.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 instance without a backup} other{{count} instances without a backup}}'**
  String mntPveNoBackup(int count);

  /// No description provided for @mntPveNoTool.
  ///
  /// In en, this message translates to:
  /// **'Your Proxmox version comes without a checklist for a next major version. So there is nothing to prepare right now.'**
  String get mntPveNoTool;

  /// No description provided for @mntPveNotAutomated.
  ///
  /// In en, this message translates to:
  /// **'The app deliberately does not run this upgrade: if it breaks, every instance is offline. Follow the official guide, best with direct access to the machine.'**
  String get mntPveNotAutomated;

  /// No description provided for @mntPveReadiness.
  ///
  /// In en, this message translates to:
  /// **'Next Proxmox version'**
  String get mntPveReadiness;

  /// No description provided for @mntPveReadinessHint.
  ///
  /// In en, this message translates to:
  /// **'Runs the official checklist, changes nothing'**
  String get mntPveReadinessHint;

  /// No description provided for @mntPveResult.
  ///
  /// In en, this message translates to:
  /// **'Result of {tool}'**
  String mntPveResult(String tool);

  /// No description provided for @mntRecovery.
  ///
  /// In en, this message translates to:
  /// **'If something goes wrong'**
  String get mntRecovery;

  /// No description provided for @mntRecoveryGuest.
  ///
  /// In en, this message translates to:
  /// **'If the upgrade stops, sign in to the console again and repeat the last step. If the system no longer works, restore the backup from the instance’s backup page.'**
  String get mntRecoveryGuest;

  /// No description provided for @mntRecoverySsh.
  ///
  /// In en, this message translates to:
  /// **'If the upgrade stops, connect again and repeat the last step. This system is not backed up by Proxmox: use your own backup if it no longer works.'**
  String get mntRecoverySsh;

  /// No description provided for @mntRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'The package lists could not be refreshed completely. The updates shown may be outdated.'**
  String get mntRefreshFailed;

  /// No description provided for @mntRemaining.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 update is still pending} other{{count} updates are still pending}}'**
  String mntRemaining(int count);

  /// No description provided for @mntRemovals.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 package is removed: {names}} other{{count} packages are removed: {names}}}'**
  String mntRemovals(int count, String names);

  /// No description provided for @mntRepairConfigure.
  ///
  /// In en, this message translates to:
  /// **'Set up pending packages'**
  String get mntRepairConfigure;

  /// No description provided for @mntRepairFix.
  ///
  /// In en, this message translates to:
  /// **'Install missing dependencies'**
  String get mntRepairFix;

  /// No description provided for @mntRepairOpen.
  ///
  /// In en, this message translates to:
  /// **'Fix in the console'**
  String get mntRepairOpen;

  /// No description provided for @mntRepairTitle.
  ///
  /// In en, this message translates to:
  /// **'Finish the installation'**
  String get mntRepairTitle;

  /// No description provided for @mntRestartBecause.
  ///
  /// In en, this message translates to:
  /// **'Restart because of'**
  String get mntRestartBecause;

  /// No description provided for @mntRestartFlagged.
  ///
  /// In en, this message translates to:
  /// **'Some updates only take effect after a restart.'**
  String get mntRestartFlagged;

  /// No description provided for @mntRestartKernel.
  ///
  /// In en, this message translates to:
  /// **'A new kernel only becomes active after a restart.'**
  String get mntRestartKernel;

  /// No description provided for @mntRestartKernelListed.
  ///
  /// In en, this message translates to:
  /// **'A newer kernel is installed. It is normally used after the next restart.'**
  String get mntRestartKernelListed;

  /// No description provided for @mntRestartNeeded.
  ///
  /// In en, this message translates to:
  /// **'Restart needed'**
  String get mntRestartNeeded;

  /// No description provided for @mntRestartNotNeeded.
  ///
  /// In en, this message translates to:
  /// **'No restart needed'**
  String get mntRestartNotNeeded;

  /// No description provided for @mntRestartRecommended.
  ///
  /// In en, this message translates to:
  /// **'Restart recommended'**
  String get mntRestartRecommended;

  /// No description provided for @mntRestartServices.
  ///
  /// In en, this message translates to:
  /// **'Some programs still use replaced files. A restart renews all of them at once.'**
  String get mntRestartServices;

  /// No description provided for @mntRestartUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not known whether a restart is needed'**
  String get mntRestartUnknown;

  /// No description provided for @mntSafety.
  ///
  /// In en, this message translates to:
  /// **'Safety net'**
  String get mntSafety;

  /// No description provided for @mntSeconds.
  ///
  /// In en, this message translates to:
  /// **'{count} s'**
  String mntSeconds(int count);

  /// No description provided for @mntSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get mntSecurity;

  /// No description provided for @mntSecurityCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 security update} other{{count} security updates}}'**
  String mntSecurityCount(int count);

  /// No description provided for @mntSecurityNone.
  ///
  /// In en, this message translates to:
  /// **'No security updates among them'**
  String get mntSecurityNone;

  /// No description provided for @mntSecurityUnknown.
  ///
  /// In en, this message translates to:
  /// **'Security updates: not known'**
  String get mntSecurityUnknown;

  /// No description provided for @mntShowAllPackages.
  ///
  /// In en, this message translates to:
  /// **'Show all {count}'**
  String mntShowAllPackages(int count);

  /// No description provided for @mntSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get mntSignIn;

  /// No description provided for @mntSnapshotNote.
  ///
  /// In en, this message translates to:
  /// **'A snapshot is a quick extra way back, but no replacement for a backup: it is on the same storage and lost with it.'**
  String get mntSnapshotNote;

  /// No description provided for @mntSources.
  ///
  /// In en, this message translates to:
  /// **'Package sources'**
  String get mntSources;

  /// No description provided for @mntSourcesEnterprise.
  ///
  /// In en, this message translates to:
  /// **'The enterprise source is active without a subscription. Its updates cannot be loaded.'**
  String get mntSourcesEnterprise;

  /// No description provided for @mntSourcesNoProxmox.
  ///
  /// In en, this message translates to:
  /// **'No Proxmox source is active: this node gets no Proxmox updates.'**
  String get mntSourcesNoProxmox;

  /// No description provided for @mntSourcesOk.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 active source} other{{count} active sources}}'**
  String mntSourcesOk(int count);

  /// No description provided for @mntSpaceFreed.
  ///
  /// In en, this message translates to:
  /// **'{size} freed'**
  String mntSpaceFreed(String size);

  /// No description provided for @mntSpaceUsed.
  ///
  /// In en, this message translates to:
  /// **'{size} more disk space'**
  String mntSpaceUsed(String size);

  /// No description provided for @mntStale.
  ///
  /// In en, this message translates to:
  /// **'Checked more than a week ago'**
  String get mntStale;

  /// No description provided for @mntStaleServices.
  ///
  /// In en, this message translates to:
  /// **'Services with old files'**
  String get mntStaleServices;

  /// No description provided for @mntStaleServicesHint.
  ///
  /// In en, this message translates to:
  /// **'These programs still use replaced files until they are restarted: {names}'**
  String mntStaleServicesHint(String names);

  /// No description provided for @mntStartedAt.
  ///
  /// In en, this message translates to:
  /// **'Started: {when}'**
  String mntStartedAt(String when);

  /// No description provided for @mntStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting …'**
  String get mntStarting;

  /// No description provided for @mntStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Update failed'**
  String get mntStatusFailed;

  /// No description provided for @mntStatusNotChecked.
  ///
  /// In en, this message translates to:
  /// **'Not checked'**
  String get mntStatusNotChecked;

  /// No description provided for @mntStatusProblem.
  ///
  /// In en, this message translates to:
  /// **'Check failed'**
  String get mntStatusProblem;

  /// No description provided for @mntStatusRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart needed'**
  String get mntStatusRestart;

  /// No description provided for @mntStatusRunning.
  ///
  /// In en, this message translates to:
  /// **'Installing'**
  String get mntStatusRunning;

  /// No description provided for @mntStatusUnknownJob.
  ///
  /// In en, this message translates to:
  /// **'Outcome open'**
  String get mntStatusUnknownJob;

  /// No description provided for @mntStatusUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Not supported'**
  String get mntStatusUnsupported;

  /// No description provided for @mntStatusUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get mntStatusUpToDate;

  /// No description provided for @mntStepFull.
  ///
  /// In en, this message translates to:
  /// **'Full upgrade'**
  String get mntStepFull;

  /// No description provided for @mntStepHold.
  ///
  /// In en, this message translates to:
  /// **'Protect the session'**
  String get mntStepHold;

  /// No description provided for @mntStepHoldHint.
  ///
  /// In en, this message translates to:
  /// **'Run this command again after a lost connection to return to the same session.'**
  String get mntStepHoldHint;

  /// No description provided for @mntStepInstallUpgrader.
  ///
  /// In en, this message translates to:
  /// **'Install Ubuntu’s upgrade tool'**
  String get mntStepInstallUpgrader;

  /// No description provided for @mntStepMinimal.
  ///
  /// In en, this message translates to:
  /// **'Minimal upgrade first'**
  String get mntStepMinimal;

  /// No description provided for @mntStepRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh the package lists'**
  String get mntStepRefresh;

  /// No description provided for @mntStepRelease.
  ///
  /// In en, this message translates to:
  /// **'Start the release upgrade'**
  String get mntStepRelease;

  /// No description provided for @mntStepSaveSources.
  ///
  /// In en, this message translates to:
  /// **'Save the package sources'**
  String get mntStepSaveSources;

  /// No description provided for @mntStepSwitchSources.
  ///
  /// In en, this message translates to:
  /// **'Switch the sources to the new release'**
  String get mntStepSwitchSources;

  /// No description provided for @mntSteps.
  ///
  /// In en, this message translates to:
  /// **'Upgrade steps'**
  String get mntSteps;

  /// No description provided for @mntStepsConsoleHint.
  ///
  /// In en, this message translates to:
  /// **'Sign in as root in the container console. The console keeps running on the node when your phone loses the connection.'**
  String get mntStepsConsoleHint;

  /// No description provided for @mntStepsSshHint.
  ///
  /// In en, this message translates to:
  /// **'Without the first step an SSH session ends together with your connection – in the middle of the upgrade.'**
  String get mntStepsSshHint;

  /// No description provided for @mntSumChecked.
  ///
  /// In en, this message translates to:
  /// **'{checked} of {total} systems checked'**
  String mntSumChecked(int checked, int total);

  /// No description provided for @mntSumFailed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 failed update} other{{count} failed updates}}'**
  String mntSumFailed(int count);

  /// No description provided for @mntSumNone.
  ///
  /// In en, this message translates to:
  /// **'No system checked yet'**
  String get mntSumNone;

  /// No description provided for @mntSumOk.
  ///
  /// In en, this message translates to:
  /// **'All checked systems are up to date'**
  String get mntSumOk;

  /// No description provided for @mntSumRestart.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 restart needed} other{{count} restarts needed}}'**
  String mntSumRestart(int count);

  /// No description provided for @mntSumRunning.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 update in progress} other{{count} updates in progress}}'**
  String mntSumRunning(int count);

  /// No description provided for @mntSumSecurity.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 with security updates} other{{count} with security updates}}'**
  String mntSumSecurity(int count);

  /// No description provided for @mntSumUpdates.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 system with updates} other{{count} systems with updates}}'**
  String mntSumUpdates(int count);

  /// No description provided for @mntSupportEnded.
  ///
  /// In en, this message translates to:
  /// **'No security updates since {date}'**
  String mntSupportEnded(String date);

  /// No description provided for @mntSupportEndedShort.
  ///
  /// In en, this message translates to:
  /// **'Release no longer supported'**
  String get mntSupportEndedShort;

  /// No description provided for @mntSupportEnding.
  ///
  /// In en, this message translates to:
  /// **'Support ends {date}'**
  String mntSupportEnding(String date);

  /// No description provided for @mntSupportEndingShort.
  ///
  /// In en, this message translates to:
  /// **'Support ends soon'**
  String get mntSupportEndingShort;

  /// No description provided for @mntSupportLts.
  ///
  /// In en, this message translates to:
  /// **'Long-term support until {date}'**
  String mntSupportLts(String date);

  /// No description provided for @mntSupportUnknown.
  ///
  /// In en, this message translates to:
  /// **'No support dates known'**
  String get mntSupportUnknown;

  /// No description provided for @mntSupportedUntil.
  ///
  /// In en, this message translates to:
  /// **'Supported until {date}'**
  String mntSupportedUntil(String date);

  /// No description provided for @mntSystemGone.
  ///
  /// In en, this message translates to:
  /// **'This system no longer exists on the active server.'**
  String get mntSystemGone;

  /// No description provided for @mntSystems.
  ///
  /// In en, this message translates to:
  /// **'Systems'**
  String get mntSystems;

  /// No description provided for @mntTechnicalDetails.
  ///
  /// In en, this message translates to:
  /// **'Technical details'**
  String get mntTechnicalDetails;

  /// No description provided for @mntTemplateDownload.
  ///
  /// In en, this message translates to:
  /// **'Download the new version'**
  String get mntTemplateDownload;

  /// No description provided for @mntTemplateNewer.
  ///
  /// In en, this message translates to:
  /// **'Version {version} available'**
  String mntTemplateNewer(String version);

  /// No description provided for @mntTemplates.
  ///
  /// In en, this message translates to:
  /// **'Container templates'**
  String get mntTemplates;

  /// No description provided for @mntTemplatesCurrent.
  ///
  /// In en, this message translates to:
  /// **'Your templates are up to date'**
  String get mntTemplatesCurrent;

  /// No description provided for @mntTemplatesHint.
  ///
  /// In en, this message translates to:
  /// **'Look for newer versions'**
  String get mntTemplatesHint;

  /// No description provided for @mntTemplatesIntro.
  ///
  /// In en, this message translates to:
  /// **'Compares your downloaded templates with the Proxmox catalog. Existing containers are not changed.'**
  String get mntTemplatesIntro;

  /// No description provided for @mntUnlink.
  ///
  /// In en, this message translates to:
  /// **'Remove assignment'**
  String get mntUnlink;

  /// No description provided for @mntUnmanagedConsoleHint.
  ///
  /// In en, this message translates to:
  /// **'The app cannot show or install these packages itself. You can update in the console with the usual command:'**
  String get mntUnmanagedConsoleHint;

  /// No description provided for @mntUnmanagedHint.
  ///
  /// In en, this message translates to:
  /// **'This system updates itself or has no package manager the app knows.'**
  String get mntUnmanagedHint;

  /// No description provided for @mntUnmanagedTitle.
  ///
  /// In en, this message translates to:
  /// **'{os}: no direct updates'**
  String mntUnmanagedTitle(String os);

  /// No description provided for @mntUpdates.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get mntUpdates;

  /// No description provided for @mntUpdatesOf.
  ///
  /// In en, this message translates to:
  /// **'Updates · {name}'**
  String mntUpdatesOf(String name);

  /// No description provided for @mntUpgradeBlocked.
  ///
  /// In en, this message translates to:
  /// **'Fix the points marked in red first.'**
  String get mntUpgradeBlocked;

  /// No description provided for @mntUpgradeChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the system …'**
  String get mntUpgradeChecking;

  /// No description provided for @mntUpgradeConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'There is no way back except restoring the backup. Services on this system will be interrupted.'**
  String get mntUpgradeConfirmBody;

  /// No description provided for @mntUpgradeConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Upgrade {name} to {os} {version}?'**
  String mntUpgradeConfirmTitle(String name, String os, String version);

  /// No description provided for @mntUpgradeDone.
  ///
  /// In en, this message translates to:
  /// **'Now running {os}'**
  String mntUpgradeDone(String os);

  /// No description provided for @mntUpgradeDoneHint.
  ///
  /// In en, this message translates to:
  /// **'All packages are installed. Restart the system and check your services. Keep the backup until everything works.'**
  String get mntUpgradeDoneHint;

  /// No description provided for @mntUpgradeIntro.
  ///
  /// In en, this message translates to:
  /// **'This is not a normal update: the whole system moves to a new release. The app checks and prepares it; you run the upgrade itself in the console.'**
  String get mntUpgradeIntro;

  /// No description provided for @mntUpgradeNone.
  ///
  /// In en, this message translates to:
  /// **'No newer release the app knows a safe way to.'**
  String get mntUpgradeNone;

  /// No description provided for @mntUpgradeStart.
  ///
  /// In en, this message translates to:
  /// **'Start guided upgrade'**
  String get mntUpgradeStart;

  /// No description provided for @mntUpgradeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'New release with checks and step-by-step guide'**
  String get mntUpgradeSubtitle;

  /// No description provided for @mntUpgradeTo.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to {os} {version}'**
  String mntUpgradeTo(String os, String version);

  /// No description provided for @mntUpgradeUnfinished.
  ///
  /// In en, this message translates to:
  /// **'The upgrade has begun but is not finished. Continue with the steps in the console; repeating a step does no harm.'**
  String get mntUpgradeUnfinished;

  /// No description provided for @mntUpgradeVerify.
  ///
  /// In en, this message translates to:
  /// **'Check the result'**
  String get mntUpgradeVerify;

  /// No description provided for @mntUpgrades.
  ///
  /// In en, this message translates to:
  /// **'System upgrades'**
  String get mntUpgrades;

  /// No description provided for @mntUpgradesEnded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 system without support} other{{count} systems without support}}'**
  String mntUpgradesEnded(int count);

  /// No description provided for @mntUpgradesHint.
  ///
  /// In en, this message translates to:
  /// **'New main versions of Proxmox and your systems'**
  String get mntUpgradesHint;

  /// No description provided for @mntUpgradesNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing due. Checked systems run a supported version, and the app knows no upgrade for them.'**
  String get mntUpgradesNone;

  /// No description provided for @mntUpgradesReady.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Newer version for 1 system} other{Newer version for {count} systems}}'**
  String mntUpgradesReady(int count);

  /// No description provided for @mntUpgradesSystems.
  ///
  /// In en, this message translates to:
  /// **'Operating systems'**
  String get mntUpgradesSystems;

  /// No description provided for @mntUpgradesUnchecked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 system was not checked yet and is missing here.} other{{count} systems were not checked yet and are missing here.}}'**
  String mntUpgradesUnchecked(int count);

  /// No description provided for @mode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get mode;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @moveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get moveUp;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @navData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get navData;

  /// No description provided for @navMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get navMaintenance;

  /// No description provided for @navOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get navOverview;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navSystems.
  ///
  /// In en, this message translates to:
  /// **'Systems'**
  String get navSystems;

  /// No description provided for @navTerminal.
  ///
  /// In en, this message translates to:
  /// **'Terminal'**
  String get navTerminal;

  /// No description provided for @nesting.
  ///
  /// In en, this message translates to:
  /// **'Nesting'**
  String get nesting;

  /// No description provided for @nestingHint.
  ///
  /// In en, this message translates to:
  /// **'Needed by current systemd distributions and for Docker inside the container'**
  String get nestingHint;

  /// No description provided for @netChangeRunningHint.
  ///
  /// In en, this message translates to:
  /// **'The guest is running. Changing the network can interrupt your connection to it.'**
  String get netChangeRunningHint;

  /// No description provided for @network.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get network;

  /// No description provided for @networkDevices.
  ///
  /// In en, this message translates to:
  /// **'Network devices'**
  String get networkDevices;

  /// No description provided for @networkSemantics.
  ///
  /// In en, this message translates to:
  /// **'Network: download {down}, upload {up}'**
  String networkSemantics(String down, String up);

  /// No description provided for @newContainer.
  ///
  /// In en, this message translates to:
  /// **'New container'**
  String get newContainer;

  /// No description provided for @newContainerHint.
  ///
  /// In en, this message translates to:
  /// **'Lightweight Linux container (LXC)'**
  String get newContainerHint;

  /// No description provided for @newSize.
  ///
  /// In en, this message translates to:
  /// **'New size: {size}'**
  String newSize(String size);

  /// No description provided for @newVm.
  ///
  /// In en, this message translates to:
  /// **'New virtual machine'**
  String get newVm;

  /// No description provided for @newVmHint.
  ///
  /// In en, this message translates to:
  /// **'Full VM (QEMU/KVM) from an ISO image'**
  String get newVmHint;

  /// No description provided for @newVmid.
  ///
  /// In en, this message translates to:
  /// **'New ID (VMID)'**
  String get newVmid;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @noAlerts.
  ///
  /// In en, this message translates to:
  /// **'No problems detected'**
  String get noAlerts;

  /// No description provided for @noBackups.
  ///
  /// In en, this message translates to:
  /// **'No backups of this instance yet'**
  String get noBackups;

  /// No description provided for @noBackupsYet.
  ///
  /// In en, this message translates to:
  /// **'No backups found'**
  String get noBackupsYet;

  /// No description provided for @noBridges.
  ///
  /// In en, this message translates to:
  /// **'No network bridge found on this node.'**
  String get noBridges;

  /// No description provided for @noDisks.
  ///
  /// In en, this message translates to:
  /// **'No resizable disks'**
  String get noDisks;

  /// No description provided for @noInstances.
  ///
  /// In en, this message translates to:
  /// **'No instances on this server yet'**
  String get noInstances;

  /// No description provided for @noMatches.
  ///
  /// In en, this message translates to:
  /// **'No instances match the filter'**
  String get noMatches;

  /// No description provided for @noMedium.
  ///
  /// In en, this message translates to:
  /// **'No medium'**
  String get noMedium;

  /// No description provided for @noMediumHint.
  ///
  /// In en, this message translates to:
  /// **'Attach an ISO later or boot from the network'**
  String get noMediumHint;

  /// No description provided for @noNetworkDevices.
  ///
  /// In en, this message translates to:
  /// **'No network devices'**
  String get noNetworkDevices;

  /// No description provided for @noOnlineNode.
  ///
  /// In en, this message translates to:
  /// **'No node is online.'**
  String get noOnlineNode;

  /// No description provided for @noOnlineNodes.
  ///
  /// In en, this message translates to:
  /// **'No node is online'**
  String get noOnlineNodes;

  /// No description provided for @noServer.
  ///
  /// In en, this message translates to:
  /// **'No server'**
  String get noServer;

  /// No description provided for @noServerHint.
  ///
  /// In en, this message translates to:
  /// **'This part belongs to Proxmox VE. Connect your server to use it.'**
  String get noServerHint;

  /// No description provided for @noSnapshots.
  ///
  /// In en, this message translates to:
  /// **'No snapshots yet.'**
  String get noSnapshots;

  /// No description provided for @noStorageFor.
  ///
  /// In en, this message translates to:
  /// **'No active storage accepts \"{content}\" on this node.'**
  String noStorageFor(String content);

  /// No description provided for @noStorages.
  ///
  /// In en, this message translates to:
  /// **'No storage found'**
  String get noStorages;

  /// No description provided for @noTasks.
  ///
  /// In en, this message translates to:
  /// **'No recent tasks'**
  String get noTasks;

  /// No description provided for @noTemplates.
  ///
  /// In en, this message translates to:
  /// **'No container templates on this node yet.'**
  String get noTemplates;

  /// No description provided for @node.
  ///
  /// In en, this message translates to:
  /// **'Node'**
  String get node;

  /// No description provided for @nodeActions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get nodeActions;

  /// No description provided for @nodeConnectionLost.
  ///
  /// In en, this message translates to:
  /// **'This app loses its connection until the node is back.'**
  String get nodeConnectionLost;

  /// No description provided for @nodeCpuModel.
  ///
  /// In en, this message translates to:
  /// **'Processor'**
  String get nodeCpuModel;

  /// No description provided for @nodeDisks.
  ///
  /// In en, this message translates to:
  /// **'Disks and ZFS'**
  String get nodeDisks;

  /// No description provided for @nodeFailedTasks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 failed task in 7 days} other{{count} failed tasks in 7 days}}'**
  String nodeFailedTasks(int count);

  /// No description provided for @nodeKernel.
  ///
  /// In en, this message translates to:
  /// **'Kernel'**
  String get nodeKernel;

  /// No description provided for @nodeNeedsPowerOn.
  ///
  /// In en, this message translates to:
  /// **'The node does not start again on its own (only via power button, Wake-on-LAN or IPMI).'**
  String get nodeNeedsPowerOn;

  /// No description provided for @nodeNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network interfaces'**
  String get nodeNetwork;

  /// No description provided for @nodeNetworkReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Read-only. Changes to the network – especially the interface this app connects through – can cut the connection to the server; make them in the Proxmox web interface with console access at hand.'**
  String get nodeNetworkReadOnly;

  /// No description provided for @nodeNoDiskData.
  ///
  /// In en, this message translates to:
  /// **'No disk data reported.'**
  String get nodeNoDiskData;

  /// No description provided for @nodeNoInterfaces.
  ///
  /// In en, this message translates to:
  /// **'No interfaces reported.'**
  String get nodeNoInterfaces;

  /// No description provided for @nodeOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get nodeOffline;

  /// No description provided for @nodePveVersion.
  ///
  /// In en, this message translates to:
  /// **'Proxmox VE'**
  String get nodePveVersion;

  /// No description provided for @nodeReboot.
  ///
  /// In en, this message translates to:
  /// **'Reboot node'**
  String get nodeReboot;

  /// No description provided for @nodeRebootHint.
  ///
  /// In en, this message translates to:
  /// **'Restarts the host and every running instance on it.'**
  String get nodeRebootHint;

  /// No description provided for @nodeRootFs.
  ///
  /// In en, this message translates to:
  /// **'Root disk'**
  String get nodeRootFs;

  /// No description provided for @nodeRunningGuests.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No running instances} =1{1 running instance is shut down} other{{count} running instances are shut down}}'**
  String nodeRunningGuests(int count);

  /// No description provided for @nodeSectionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not available right now.'**
  String get nodeSectionUnavailable;

  /// No description provided for @nodeShell.
  ///
  /// In en, this message translates to:
  /// **'Node shell'**
  String get nodeShell;

  /// No description provided for @nodeShutdown.
  ///
  /// In en, this message translates to:
  /// **'Shut down node'**
  String get nodeShutdown;

  /// No description provided for @nodeShutdownBody.
  ///
  /// In en, this message translates to:
  /// **'Proxmox shuts down the running instances and powers the host off. Instances that do not shut down in time (usually 3 minutes) are switched off by Proxmox. Type the node name to confirm.'**
  String get nodeShutdownBody;

  /// No description provided for @nodeShutdownHint.
  ///
  /// In en, this message translates to:
  /// **'Powers the host off. Someone has to switch it on again.'**
  String get nodeShutdownHint;

  /// No description provided for @nodeShutdownRequested.
  ///
  /// In en, this message translates to:
  /// **'Shutdown of {node} requested'**
  String nodeShutdownRequested(String node);

  /// No description provided for @nodeShutdownTitle.
  ///
  /// In en, this message translates to:
  /// **'Shut down {node}?'**
  String nodeShutdownTitle(String node);

  /// No description provided for @nodeSockets.
  ///
  /// In en, this message translates to:
  /// **'{count} sockets'**
  String nodeSockets(int count);

  /// No description provided for @nodeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get nodeSystem;

  /// No description provided for @nodeTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks on this node'**
  String get nodeTasks;

  /// No description provided for @nodeUpdates.
  ///
  /// In en, this message translates to:
  /// **'System updates'**
  String get nodeUpdates;

  /// No description provided for @nodeUpdatesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 update available} other{{count} updates available}}'**
  String nodeUpdatesCount(int count);

  /// No description provided for @nodes.
  ///
  /// In en, this message translates to:
  /// **'Nodes'**
  String get nodes;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @notesEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit notes'**
  String get notesEdit;

  /// No description provided for @notesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notes yet.'**
  String get notesEmpty;

  /// No description provided for @notesHint.
  ///
  /// In en, this message translates to:
  /// **'What runs here, how to reach it, what to watch out for …'**
  String get notesHint;

  /// No description provided for @notesSaved.
  ///
  /// In en, this message translates to:
  /// **'Notes saved'**
  String get notesSaved;

  /// No description provided for @online.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get online;

  /// No description provided for @openInBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get openInBrowser;

  /// No description provided for @openInBrowserHint.
  ///
  /// In en, this message translates to:
  /// **'Proxmox web interface'**
  String get openInBrowserHint;

  /// No description provided for @openInBrowserVmHint.
  ///
  /// In en, this message translates to:
  /// **'Graphical console (noVNC) in the Proxmox web interface'**
  String get openInBrowserVmHint;

  /// No description provided for @operatingSystem.
  ///
  /// In en, this message translates to:
  /// **'Operating system'**
  String get operatingSystem;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// No description provided for @os.
  ///
  /// In en, this message translates to:
  /// **'Operating system'**
  String get os;

  /// No description provided for @osOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get osOther;

  /// No description provided for @osUnmanaged.
  ///
  /// In en, this message translates to:
  /// **'Unmanaged'**
  String get osUnmanaged;

  /// No description provided for @outcomeFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get outcomeFailed;

  /// No description provided for @outcomeOk.
  ///
  /// In en, this message translates to:
  /// **'Successful'**
  String get outcomeOk;

  /// No description provided for @outcomeRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get outcomeRunning;

  /// No description provided for @outcomeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get outcomeUnknown;

  /// No description provided for @outcomeWarning.
  ///
  /// In en, this message translates to:
  /// **'With warnings'**
  String get outcomeWarning;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @passwordOrKeyRequired.
  ///
  /// In en, this message translates to:
  /// **'Set a password or at least one SSH key.'**
  String get passwordOrKeyRequired;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter the password'**
  String get passwordRequired;

  /// No description provided for @paste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get paste;

  /// No description provided for @pasteMultilineBody.
  ///
  /// In en, this message translates to:
  /// **'Each line break can run a command right away. Check the text before you paste it.'**
  String get pasteMultilineBody;

  /// No description provided for @pasteMultilineTitle.
  ///
  /// In en, this message translates to:
  /// **'Paste {count} lines?'**
  String pasteMultilineTitle(int count);

  /// No description provided for @pendingBackup.
  ///
  /// In en, this message translates to:
  /// **'Backing up …'**
  String get pendingBackup;

  /// No description provided for @pendingClone.
  ///
  /// In en, this message translates to:
  /// **'Cloning…'**
  String get pendingClone;

  /// No description provided for @pendingDelete.
  ///
  /// In en, this message translates to:
  /// **'Deleting…'**
  String get pendingDelete;

  /// No description provided for @pendingGeneric.
  ///
  /// In en, this message translates to:
  /// **'Working …'**
  String get pendingGeneric;

  /// No description provided for @pendingReboot.
  ///
  /// In en, this message translates to:
  /// **'Rebooting …'**
  String get pendingReboot;

  /// No description provided for @pendingRestart.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a restart to apply: {keys}'**
  String pendingRestart(String keys);

  /// No description provided for @pendingRestore.
  ///
  /// In en, this message translates to:
  /// **'Restoring…'**
  String get pendingRestore;

  /// No description provided for @pendingResume.
  ///
  /// In en, this message translates to:
  /// **'Resuming …'**
  String get pendingResume;

  /// No description provided for @pendingShutdown.
  ///
  /// In en, this message translates to:
  /// **'Shutting down …'**
  String get pendingShutdown;

  /// No description provided for @pendingStart.
  ///
  /// In en, this message translates to:
  /// **'Starting …'**
  String get pendingStart;

  /// No description provided for @pendingStop.
  ///
  /// In en, this message translates to:
  /// **'Stopping …'**
  String get pendingStop;

  /// No description provided for @pendingSuspend.
  ///
  /// In en, this message translates to:
  /// **'Pausing …'**
  String get pendingSuspend;

  /// No description provided for @period24Hours.
  ///
  /// In en, this message translates to:
  /// **'24 hours'**
  String get period24Hours;

  /// No description provided for @period30Days.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get period30Days;

  /// No description provided for @period7Days.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get period7Days;

  /// No description provided for @permissionUnknownNote.
  ///
  /// In en, this message translates to:
  /// **'Your permissions could not be checked. Proxmox decides when the action runs.'**
  String get permissionUnknownNote;

  /// No description provided for @physicalDisks.
  ///
  /// In en, this message translates to:
  /// **'Physical disks'**
  String get physicalDisks;

  /// No description provided for @pressBackAgainToExit.
  ///
  /// In en, this message translates to:
  /// **'Press back again to exit'**
  String get pressBackAgainToExit;

  /// No description provided for @privacyPoint1.
  ///
  /// In en, this message translates to:
  /// **'No telemetry, no analytics, no ads, no trackers.'**
  String get privacyPoint1;

  /// No description provided for @privacyPoint2.
  ///
  /// In en, this message translates to:
  /// **'The app only talks to the Proxmox servers you add and, if you set one up, to your own VPN server. There is no GATGET cloud and no account.'**
  String get privacyPoint2;

  /// No description provided for @privacyPoint3.
  ///
  /// In en, this message translates to:
  /// **'Token secrets, passwords and VPN keys are stored encrypted in the Android Keystore or iOS Keychain and are excluded from backups.'**
  String get privacyPoint3;

  /// No description provided for @privacyPoint4.
  ///
  /// In en, this message translates to:
  /// **'The complete source code is public and can be audited by anyone.'**
  String get privacyPoint4;

  /// No description provided for @privacyPoint5.
  ///
  /// In en, this message translates to:
  /// **'Only if you turn it on, the update check asks GitHub for the latest release, without an account. The diagnostics log stays on the device until you share it.'**
  String get privacyPoint5;

  /// No description provided for @privacySubtitle.
  ///
  /// In en, this message translates to:
  /// **'No telemetry, no cloud'**
  String get privacySubtitle;

  /// No description provided for @privacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacyTitle;

  /// No description provided for @privileged.
  ///
  /// In en, this message translates to:
  /// **'Privileged'**
  String get privileged;

  /// No description provided for @privilegedNeedsSysModify.
  ///
  /// In en, this message translates to:
  /// **'Privileged containers need the permission Sys.Modify on /.'**
  String get privilegedNeedsSysModify;

  /// No description provided for @privilegedWarning.
  ///
  /// In en, this message translates to:
  /// **'Privileged containers can endanger the host if compromised. Only use them when you need to.'**
  String get privilegedWarning;

  /// No description provided for @pruneChanged.
  ///
  /// In en, this message translates to:
  /// **'The archive list changed since the preview. Nothing was deleted – check the preview again.'**
  String get pruneChanged;

  /// No description provided for @pruneConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Exactly the archives from the preview are deleted permanently. If the list changed in the meantime, nothing is deleted. Type the number of archives to confirm.'**
  String get pruneConfirmBody;

  /// No description provided for @pruneConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Remove 1 archive?} other{Remove {count} archives?}}'**
  String pruneConfirmTitle(int count);

  /// No description provided for @pruneDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 archive removed} other{{count} archives removed}}'**
  String pruneDone(int count);

  /// No description provided for @pruneExplained.
  ///
  /// In en, this message translates to:
  /// **'Preview only: nothing is deleted until you confirm. Protected archives are never removed.'**
  String get pruneExplained;

  /// No description provided for @pruneKeep.
  ///
  /// In en, this message translates to:
  /// **'Kept'**
  String get pruneKeep;

  /// No description provided for @prunePickStorage.
  ///
  /// In en, this message translates to:
  /// **'Pick a storage to preview a clean-up.'**
  String get prunePickStorage;

  /// No description provided for @prunePreview.
  ///
  /// In en, this message translates to:
  /// **'Clean up'**
  String get prunePreview;

  /// No description provided for @pruneRemove.
  ///
  /// In en, this message translates to:
  /// **'Would be removed'**
  String get pruneRemove;

  /// No description provided for @pruneRun.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing to remove} =1{Remove 1 archive} other{Remove {count} archives}}'**
  String pruneRun(int count);

  /// No description provided for @pruneSummary.
  ///
  /// In en, this message translates to:
  /// **'Would remove {remove} · keep {keep}'**
  String pruneSummary(int remove, int keep);

  /// No description provided for @pruneUntouched.
  ///
  /// In en, this message translates to:
  /// **'Not touched (name not in vzdump format)'**
  String get pruneUntouched;

  /// No description provided for @quietCauseConsoleGetty.
  ///
  /// In en, this message translates to:
  /// **'If Enter does not help: console mode “console” needs a login service (getty) on /dev/console inside the container.'**
  String get quietCauseConsoleGetty;

  /// No description provided for @quietCauseConsoleOff.
  ///
  /// In en, this message translates to:
  /// **'The console device of the container is disabled (console: 0).'**
  String get quietCauseConsoleOff;

  /// No description provided for @quietCauseLoginPrompt.
  ///
  /// In en, this message translates to:
  /// **'A login prompt printed before you connected is not shown again. Press Enter to display it.'**
  String get quietCauseLoginPrompt;

  /// No description provided for @quietCauseNoTty.
  ///
  /// In en, this message translates to:
  /// **'The container has no terminals (tty: 0). Set tty to at least 1 or use console mode “shell”.'**
  String get quietCauseNoTty;

  /// No description provided for @quietCauseNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'The server has not confirmed the console login yet. This points to the connection, not the container. Try reconnecting.'**
  String get quietCauseNotConfirmed;

  /// No description provided for @quietCauseShell.
  ///
  /// In en, this message translates to:
  /// **'Console mode “shell” normally shows a prompt right away. The shell may be busy or waiting for input.'**
  String get quietCauseShell;

  /// No description provided for @quietCauseTtyGetty.
  ///
  /// In en, this message translates to:
  /// **'If Enter does not help: console mode “tty” needs a login service (getty) on tty1 inside the container. Some minimal templates have none.'**
  String get quietCauseTtyGetty;

  /// No description provided for @quietConsoleSettings.
  ///
  /// In en, this message translates to:
  /// **'Console mode: {mode} · tty: {tty} · console: {console}'**
  String quietConsoleSettings(String mode, int tty, int console);

  /// No description provided for @ram.
  ///
  /// In en, this message translates to:
  /// **'RAM'**
  String get ram;

  /// No description provided for @ramLastHour.
  ///
  /// In en, this message translates to:
  /// **'RAM · last hour'**
  String get ramLastHour;

  /// No description provided for @recentActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get recentActivity;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @refreshHint.
  ///
  /// In en, this message translates to:
  /// **'How often open screens update'**
  String get refreshHint;

  /// No description provided for @refreshOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get refreshOff;

  /// No description provided for @refreshTitle.
  ///
  /// In en, this message translates to:
  /// **'Auto refresh'**
  String get refreshTitle;

  /// No description provided for @rememberPassword.
  ///
  /// In en, this message translates to:
  /// **'Remember password'**
  String get rememberPassword;

  /// No description provided for @rememberPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Stored encrypted on this device. Tip: API tokens are the safer choice.'**
  String get rememberPasswordHint;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @removeFavorite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get removeFavorite;

  /// No description provided for @removeInterfaceBody.
  ///
  /// In en, this message translates to:
  /// **'The guest loses this network connection immediately or after the next restart.'**
  String get removeInterfaceBody;

  /// No description provided for @removeInterfaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {key}?'**
  String removeInterfaceTitle(String key);

  /// No description provided for @repeatPassword.
  ///
  /// In en, this message translates to:
  /// **'Repeat password'**
  String get repeatPassword;

  /// No description provided for @required.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get required;

  /// No description provided for @resizeDiskTitle.
  ///
  /// In en, this message translates to:
  /// **'Grow {disk} of {name}'**
  String resizeDiskTitle(String disk, String name);

  /// No description provided for @resizeLxcHint.
  ///
  /// In en, this message translates to:
  /// **'Disks can only grow, never shrink. Proxmox enlarges the container file system automatically.'**
  String get resizeLxcHint;

  /// No description provided for @resizeVmHint.
  ///
  /// In en, this message translates to:
  /// **'Disks can only grow, never shrink. Afterwards, enlarge the partition and file system inside the VM.'**
  String get resizeVmHint;

  /// No description provided for @resources.
  ///
  /// In en, this message translates to:
  /// **'Resources'**
  String get resources;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @restoreAsNew.
  ///
  /// In en, this message translates to:
  /// **'New instance'**
  String get restoreAsNew;

  /// No description provided for @restoreBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore backup'**
  String get restoreBackup;

  /// No description provided for @restoreDone.
  ///
  /// In en, this message translates to:
  /// **'Backup restored to {vmid}'**
  String restoreDone(int vmid);

  /// No description provided for @restoreFromArchiveHint.
  ///
  /// In en, this message translates to:
  /// **'Choose target and options on the next page.'**
  String get restoreFromArchiveHint;

  /// No description provided for @restoreNeedsGuest.
  ///
  /// In en, this message translates to:
  /// **'The instance no longer exists. Restore it from the Proxmox web interface.'**
  String get restoreNeedsGuest;

  /// No description provided for @restoreNeedsStop.
  ///
  /// In en, this message translates to:
  /// **'The instance must be stopped before it can be replaced.'**
  String get restoreNeedsStop;

  /// No description provided for @restoreOverwriteAction.
  ///
  /// In en, this message translates to:
  /// **'Replace with backup'**
  String get restoreOverwriteAction;

  /// No description provided for @restoreOverwriteBody.
  ///
  /// In en, this message translates to:
  /// **'The current state is replaced by the backup from {date}. This cannot be undone.'**
  String restoreOverwriteBody(String date);

  /// No description provided for @restoreOverwriteTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace {name}?'**
  String restoreOverwriteTitle(String name);

  /// No description provided for @restoreReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get restoreReplace;

  /// No description provided for @restoreReplaceHint.
  ///
  /// In en, this message translates to:
  /// **'{code} is overwritten with the backup. Its current disks are deleted.'**
  String restoreReplaceHint(String code);

  /// No description provided for @restoreTarget.
  ///
  /// In en, this message translates to:
  /// **'Restore as'**
  String get restoreTarget;

  /// No description provided for @restoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore backup to {vmid}'**
  String restoreTitle(int vmid);

  /// No description provided for @retention.
  ///
  /// In en, this message translates to:
  /// **'Retention'**
  String get retention;

  /// No description provided for @retentionEmpty.
  ///
  /// In en, this message translates to:
  /// **'Set at least one value or choose “Keep all”.'**
  String get retentionEmpty;

  /// No description provided for @retentionFromStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage settings'**
  String get retentionFromStorage;

  /// No description provided for @retentionHint.
  ///
  /// In en, this message translates to:
  /// **'Retention rules decide which older archives Proxmox removes after each run.'**
  String get retentionHint;

  /// No description provided for @retentionKeepAll.
  ///
  /// In en, this message translates to:
  /// **'Keep all'**
  String get retentionKeepAll;

  /// No description provided for @retentionOwn.
  ///
  /// In en, this message translates to:
  /// **'Own retention for this job'**
  String get retentionOwn;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @rollback.
  ///
  /// In en, this message translates to:
  /// **'Roll back'**
  String get rollback;

  /// No description provided for @rollbackBody.
  ///
  /// In en, this message translates to:
  /// **'All changes made since this snapshot are lost. A running guest is stopped for the rollback.'**
  String get rollbackBody;

  /// No description provided for @rollbackDone.
  ///
  /// In en, this message translates to:
  /// **'Rolled back to {snapshot}'**
  String rollbackDone(String snapshot);

  /// No description provided for @rollbackHint.
  ///
  /// In en, this message translates to:
  /// **'Return to this state'**
  String get rollbackHint;

  /// No description provided for @rollbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Roll back {name} to {snapshot}?'**
  String rollbackTitle(String name, String snapshot);

  /// No description provided for @rootDisk.
  ///
  /// In en, this message translates to:
  /// **'Root disk storage'**
  String get rootDisk;

  /// No description provided for @rootPassword.
  ///
  /// In en, this message translates to:
  /// **'Root password'**
  String get rootPassword;

  /// No description provided for @rstActive.
  ///
  /// In en, this message translates to:
  /// **'Restarting …'**
  String get rstActive;

  /// No description provided for @rstBlockAccess.
  ///
  /// In en, this message translates to:
  /// **'This sign-in may not restart it. An administrator can grant the privilege {privilege} for {path} in Proxmox under Datacenter → Permissions.'**
  String rstBlockAccess(String privilege, String path);

  /// No description provided for @rstBlockBusy.
  ///
  /// In en, this message translates to:
  /// **'Packages are being installed on it, or a program asks not to shut down. A restart now could damage the system.'**
  String get rstBlockBusy;

  /// No description provided for @rstBlockLock.
  ///
  /// In en, this message translates to:
  /// **'Locked by Proxmox ({lock}). Wait until that operation is finished.'**
  String rstBlockLock(String lock);

  /// No description provided for @rstBlockOther.
  ///
  /// In en, this message translates to:
  /// **'A restart is already under way here.'**
  String get rstBlockOther;

  /// No description provided for @rstBlockStopped.
  ///
  /// In en, this message translates to:
  /// **'It is not running, so there is nothing to restart.'**
  String get rstBlockStopped;

  /// No description provided for @rstBlockUpdate.
  ///
  /// In en, this message translates to:
  /// **'Updates are being installed: {names}. Wait until that is finished.'**
  String rstBlockUpdate(String names);

  /// No description provided for @rstBody.
  ///
  /// In en, this message translates to:
  /// **'The system shuts down in an orderly way and starts again. Services on it are unavailable for a moment. Nothing is forced.'**
  String get rstBody;

  /// No description provided for @rstBodyCt.
  ///
  /// In en, this message translates to:
  /// **'The container shuts down in an orderly way and starts again. Services on it are unavailable for a moment. Nothing is forced: if it does not shut down, you decide what happens.'**
  String get rstBodyCt;

  /// No description provided for @rstCanClose.
  ///
  /// In en, this message translates to:
  /// **'You can close this. The state stays visible on the page of the system.'**
  String get rstCanClose;

  /// No description provided for @rstCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get rstCheckAgain;

  /// No description provided for @rstChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking what is running …'**
  String get rstChecking;

  /// No description provided for @rstConsent.
  ///
  /// In en, this message translates to:
  /// **'Restart anyway and interrupt this'**
  String get rstConsent;

  /// No description provided for @rstDone.
  ///
  /// In en, this message translates to:
  /// **'Restarted'**
  String get rstDone;

  /// No description provided for @rstDoneHint.
  ///
  /// In en, this message translates to:
  /// **'{name} is back. The restart is confirmed.'**
  String rstDoneHint(String name);

  /// No description provided for @rstFailed.
  ///
  /// In en, this message translates to:
  /// **'Not restarted'**
  String get rstFailed;

  /// No description provided for @rstFailedHint.
  ///
  /// In en, this message translates to:
  /// **'The restart did not work.'**
  String get rstFailedHint;

  /// No description provided for @rstForce.
  ///
  /// In en, this message translates to:
  /// **'Switch off and restart …'**
  String get rstForce;

  /// No description provided for @rstForceBody.
  ///
  /// In en, this message translates to:
  /// **'This is like pulling the plug: whatever {name} has not saved is lost, and databases can be damaged. Then Proxmox starts it again.'**
  String rstForceBody(String name);

  /// No description provided for @rstForceNow.
  ///
  /// In en, this message translates to:
  /// **'Switch off and restart now'**
  String get rstForceNow;

  /// No description provided for @rstGuestsBusy.
  ///
  /// In en, this message translates to:
  /// **'Software is being installed in a container on it. A restart would interrupt that.'**
  String get rstGuestsBusy;

  /// No description provided for @rstHangs.
  ///
  /// In en, this message translates to:
  /// **'The container does not shut down'**
  String get rstHangs;

  /// No description provided for @rstHangsHint.
  ///
  /// In en, this message translates to:
  /// **'{name} was still running at the last look; nothing was forced. While the restart waits, Proxmox locks the container for other operations such as backups.'**
  String rstHangsHint(String name);

  /// No description provided for @rstInhibited.
  ///
  /// In en, this message translates to:
  /// **'“{name}” asks not to shut down right now.'**
  String rstInhibited(String name);

  /// No description provided for @rstKeepWaiting.
  ///
  /// In en, this message translates to:
  /// **'Keep waiting'**
  String get rstKeepWaiting;

  /// No description provided for @rstManaged.
  ///
  /// In en, this message translates to:
  /// **'Under high availability. The cluster decides whether they move or restart: {names}'**
  String rstManaged(String names);

  /// No description provided for @rstNodeBody.
  ///
  /// In en, this message translates to:
  /// **'Proxmox shuts down the running instances and restarts the host. Instances that do not shut down in time (usually 3 minutes) are switched off by Proxmox. Afterwards it starts the instances marked “start at boot”. Until then, everything on it is unavailable.'**
  String get rstNodeBody;

  /// No description provided for @rstNotRestarted.
  ///
  /// In en, this message translates to:
  /// **'Probably not restarted'**
  String get rstNotRestarted;

  /// No description provided for @rstNotRestartedHint.
  ///
  /// In en, this message translates to:
  /// **'There was no clear answer, and the system simply kept running. The request was not sent again.'**
  String get rstNotRestartedHint;

  /// No description provided for @rstNow.
  ///
  /// In en, this message translates to:
  /// **'Restart now'**
  String get rstNow;

  /// No description provided for @rstOffline.
  ///
  /// In en, this message translates to:
  /// **'Restarting …'**
  String get rstOffline;

  /// No description provided for @rstOfflineHint.
  ///
  /// In en, this message translates to:
  /// **'The connection is gone. That is normal during a restart. The app keeps looking and tells you when the system is back.'**
  String get rstOfflineHint;

  /// No description provided for @rstOverdue.
  ///
  /// In en, this message translates to:
  /// **'This takes longer than usual. The app keeps looking. If nothing happens, check the machine itself: screen, power, network.'**
  String get rstOverdue;

  /// No description provided for @rstQuorum.
  ///
  /// In en, this message translates to:
  /// **'Without this node the cluster probably loses its majority. Until it is back, the other nodes cannot start or change anything.'**
  String get rstQuorum;

  /// No description provided for @rstRecheck.
  ///
  /// In en, this message translates to:
  /// **'The situation changed since the check. Please look at it again.'**
  String get rstRecheck;

  /// No description provided for @rstRequesting.
  ///
  /// In en, this message translates to:
  /// **'Requesting the restart …'**
  String get rstRequesting;

  /// No description provided for @rstSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see the result'**
  String get rstSignIn;

  /// No description provided for @rstSignInHint.
  ///
  /// In en, this message translates to:
  /// **'The password of this SSH host is not stored, so the app cannot look on its own.'**
  String get rstSignInHint;

  /// No description provided for @rstStayedOff.
  ///
  /// In en, this message translates to:
  /// **'Shut down, but not started again'**
  String get rstStayedOff;

  /// No description provided for @rstStayedOffHint.
  ///
  /// In en, this message translates to:
  /// **'{name} is off. Its last tasks in Proxmox show why. You can start it on its page.'**
  String rstStayedOffHint(String name);

  /// No description provided for @rstStaysOff.
  ///
  /// In en, this message translates to:
  /// **'These do not start again on their own: {names}'**
  String rstStaysOff(String names);

  /// No description provided for @rstStaysOffUnknown.
  ///
  /// In en, this message translates to:
  /// **'Could not check whether these start again: {names}'**
  String rstStaysOffUnknown(String names);

  /// No description provided for @rstStopping.
  ///
  /// In en, this message translates to:
  /// **'Shutting down …'**
  String get rstStopping;

  /// No description provided for @rstStoppingHint.
  ///
  /// In en, this message translates to:
  /// **'Services are stopped in an orderly way, then it starts again.'**
  String get rstStoppingHint;

  /// No description provided for @rstStoppingNodeHint.
  ///
  /// In en, this message translates to:
  /// **'The instances are shut down first. That can take several minutes.'**
  String get rstStoppingNodeHint;

  /// No description provided for @rstTarget.
  ///
  /// In en, this message translates to:
  /// **'{name} is asked to restart.'**
  String rstTarget(String name);

  /// No description provided for @rstTasks.
  ///
  /// In en, this message translates to:
  /// **'Running right now: {tasks}'**
  String rstTasks(String tasks);

  /// No description provided for @rstTasksPartly.
  ///
  /// In en, this message translates to:
  /// **'This sign-in may not see every running task. Make sure no backup or migration is running.'**
  String get rstTasksPartly;

  /// No description provided for @rstTitle.
  ///
  /// In en, this message translates to:
  /// **'Restart {name}?'**
  String rstTitle(String name);

  /// No description provided for @rstUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Not reachable again yet'**
  String get rstUnreachable;

  /// No description provided for @rstUnreachableHint.
  ///
  /// In en, this message translates to:
  /// **'The system went away and did not come back while the app was looking. Check the machine itself: screen, power, network.'**
  String get rstUnreachableHint;

  /// No description provided for @rstWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Cancel the restart'**
  String get rstWithdraw;

  /// No description provided for @rstWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Restart cancelled'**
  String get rstWithdrawn;

  /// No description provided for @rstWithdrawnHint.
  ///
  /// In en, this message translates to:
  /// **'{name} was asked to shut down before that, so it may still switch off later. The app would not start it again by itself.'**
  String rstWithdrawnHint(String name);

  /// No description provided for @runningCount.
  ///
  /// In en, this message translates to:
  /// **'{count} running'**
  String runningCount(int count);

  /// No description provided for @saConnections.
  ///
  /// In en, this message translates to:
  /// **'Connections'**
  String get saConnections;

  /// No description provided for @saEmpty.
  ///
  /// In en, this message translates to:
  /// **'Set up your first connection: to a server, a NAS, a cloud or a folder of this phone.'**
  String get saEmpty;

  /// No description provided for @saProxmoxHint.
  ///
  /// In en, this message translates to:
  /// **'Adds nodes, containers, VMs, load and backups'**
  String get saProxmoxHint;

  /// No description provided for @saSystemsEmpty.
  ///
  /// In en, this message translates to:
  /// **'The systems you reach over SSH appear here.'**
  String get saSystemsEmpty;

  /// No description provided for @sameStorage.
  ///
  /// In en, this message translates to:
  /// **'Same storage as the source'**
  String get sameStorage;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saveAndTest.
  ///
  /// In en, this message translates to:
  /// **'Test & save'**
  String get saveAndTest;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @saveConfigTitle.
  ///
  /// In en, this message translates to:
  /// **'Save configuration of {name}'**
  String saveConfigTitle(String name);

  /// No description provided for @saveInterfaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Save {key} of {name}'**
  String saveInterfaceTitle(String key, String name);

  /// No description provided for @savedCommands.
  ///
  /// In en, this message translates to:
  /// **'Saved commands'**
  String get savedCommands;

  /// No description provided for @savedCommandsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved commands yet.'**
  String get savedCommandsEmpty;

  /// No description provided for @savedCommandsHint.
  ///
  /// In en, this message translates to:
  /// **'A command is only typed in, never run. Check it and press Enter yourself.'**
  String get savedCommandsHint;

  /// No description provided for @schedulePresetDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily 03:00'**
  String get schedulePresetDaily;

  /// No description provided for @schedulePresetSixHours.
  ///
  /// In en, this message translates to:
  /// **'Every 6 h'**
  String get schedulePresetSixHours;

  /// No description provided for @schedulePresetWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Mon–Fri 03:00'**
  String get schedulePresetWeekdays;

  /// No description provided for @schedulePresetWeekly.
  ///
  /// In en, this message translates to:
  /// **'Sundays 03:00'**
  String get schedulePresetWeekly;

  /// No description provided for @seabiosHint.
  ///
  /// In en, this message translates to:
  /// **'Classic BIOS; works with almost every OS'**
  String get seabiosHint;

  /// No description provided for @searchTemplates.
  ///
  /// In en, this message translates to:
  /// **'Search templates'**
  String get searchTemplates;

  /// No description provided for @secondsShort.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String secondsShort(int seconds);

  /// No description provided for @secretRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter the token secret'**
  String get secretRequired;

  /// No description provided for @secretsStoredLocally.
  ///
  /// In en, this message translates to:
  /// **'Credentials are stored encrypted on this device only and are sent exclusively to this server.'**
  String get secretsStoredLocally;

  /// No description provided for @serverAdded.
  ///
  /// In en, this message translates to:
  /// **'{name} added'**
  String serverAdded(String name);

  /// No description provided for @serverChangedAbort.
  ///
  /// In en, this message translates to:
  /// **'The active server changed. Nothing was done.'**
  String get serverChangedAbort;

  /// No description provided for @serverNameHelper.
  ///
  /// In en, this message translates to:
  /// **'Optional – defaults to the cluster or node name'**
  String get serverNameHelper;

  /// No description provided for @serverNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get serverNameLabel;

  /// No description provided for @serverSaved.
  ///
  /// In en, this message translates to:
  /// **'Server saved'**
  String get serverSaved;

  /// No description provided for @serversTitle.
  ///
  /// In en, this message translates to:
  /// **'Servers'**
  String get serversTitle;

  /// No description provided for @sessionConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting …'**
  String get sessionConnecting;

  /// No description provided for @sessionConnectingTo.
  ///
  /// In en, this message translates to:
  /// **'Connecting to {name} …'**
  String sessionConnectingTo(String name);

  /// No description provided for @sessionLoginRequired.
  ///
  /// In en, this message translates to:
  /// **'Sign-in required'**
  String get sessionLoginRequired;

  /// No description provided for @sessionOffline.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get sessionOffline;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @settingsAppUpdates.
  ///
  /// In en, this message translates to:
  /// **'App updates'**
  String get settingsAppUpdates;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get settingsData;

  /// No description provided for @settingsGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsGeneral;

  /// No description provided for @settingsSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get settingsSecurity;

  /// No description provided for @shAdd.
  ///
  /// In en, this message translates to:
  /// **'Add connection'**
  String get shAdd;

  /// No description provided for @shAddressInvalid.
  ///
  /// In en, this message translates to:
  /// **'This is no valid address'**
  String get shAddressInvalid;

  /// No description provided for @shAllGood.
  ///
  /// In en, this message translates to:
  /// **'Everything works: the connection, the sign-in and the files.'**
  String get shAllGood;

  /// No description provided for @shAppPassword.
  ///
  /// In en, this message translates to:
  /// **'App password'**
  String get shAppPassword;

  /// No description provided for @shAppPasswordHelp.
  ///
  /// In en, this message translates to:
  /// **'In Nextcloud under Settings › Security. You can withdraw it there at any time.'**
  String get shAppPasswordHelp;

  /// No description provided for @shBrowser.
  ///
  /// In en, this message translates to:
  /// **'Sign in in the browser'**
  String get shBrowser;

  /// No description provided for @shBrowserHint.
  ///
  /// In en, this message translates to:
  /// **'Nextcloud then makes an app password just for this app, also with two-factor sign-in. The app never sees your real password.'**
  String get shBrowserHint;

  /// No description provided for @shBrowserPinned.
  ///
  /// In en, this message translates to:
  /// **'Your browser does not know this certificate and will warn you. Compare it there with the fingerprint you confirmed before you enter your password. Or make an app password in Nextcloud yourself and type it in here.'**
  String get shBrowserPinned;

  /// No description provided for @shBrowserWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for you to allow access in the browser …'**
  String get shBrowserWaiting;

  /// No description provided for @shByHand.
  ///
  /// In en, this message translates to:
  /// **'Enter an app password yourself'**
  String get shByHand;

  /// No description provided for @shCertConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Certificate you confirmed'**
  String get shCertConfirmed;

  /// No description provided for @shCertForget.
  ///
  /// In en, this message translates to:
  /// **'Forget certificate'**
  String get shCertForget;

  /// No description provided for @shConnectSave.
  ///
  /// In en, this message translates to:
  /// **'Connect and save'**
  String get shConnectSave;

  /// No description provided for @shDavAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get shDavAddress;

  /// No description provided for @shDavAddressHelp.
  ///
  /// In en, this message translates to:
  /// **'For Nextcloud the address you open in the browser is enough.'**
  String get shDavAddressHelp;

  /// No description provided for @shDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete connection'**
  String get shDelete;

  /// No description provided for @shDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Only the connection saved in this app goes, with its password. Not a single file is deleted.'**
  String get shDeleteBody;

  /// No description provided for @shDeleteDevice.
  ///
  /// In en, this message translates to:
  /// **'Remove folder'**
  String get shDeleteDevice;

  /// No description provided for @shDeleteDeviceBody.
  ///
  /// In en, this message translates to:
  /// **'The app gives back its access to this folder. The files stay where they are.'**
  String get shDeleteDeviceBody;

  /// No description provided for @shDiagnose.
  ///
  /// In en, this message translates to:
  /// **'Check connection'**
  String get shDiagnose;

  /// No description provided for @shDomain.
  ///
  /// In en, this message translates to:
  /// **'Domain'**
  String get shDomain;

  /// No description provided for @shDomainHelp.
  ///
  /// In en, this message translates to:
  /// **'Only for accounts of a Windows domain'**
  String get shDomainHelp;

  /// No description provided for @shEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit connection'**
  String get shEdit;

  /// No description provided for @shEncrypted.
  ///
  /// In en, this message translates to:
  /// **'Only with encryption'**
  String get shEncrypted;

  /// No description provided for @shEncryptedHint.
  ///
  /// In en, this message translates to:
  /// **'Refuses servers without SMB 3 encryption. Without this, content is always protected against changes, and encrypted if the server can.'**
  String get shEncryptedHint;

  /// No description provided for @shErrAccount.
  ///
  /// In en, this message translates to:
  /// **'The account may not sign in'**
  String get shErrAccount;

  /// No description provided for @shErrAccountHint.
  ///
  /// In en, this message translates to:
  /// **'It is locked, switched off, or its password has to be changed first. That can only be solved on the server.'**
  String get shErrAccountHint;

  /// No description provided for @shErrBusy.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts'**
  String get shErrBusy;

  /// No description provided for @shErrBusyHint.
  ///
  /// In en, this message translates to:
  /// **'The server asks to wait. Try again in a few minutes.'**
  String get shErrBusyHint;

  /// No description provided for @shErrCert.
  ///
  /// In en, this message translates to:
  /// **'Certificate not trusted'**
  String get shErrCert;

  /// No description provided for @shErrCertHint.
  ///
  /// In en, this message translates to:
  /// **'It is not the one you confirmed, or nobody vouches for it. If you did not change it yourself, do not connect. You can look at it in the settings of the connection.'**
  String get shErrCertHint;

  /// No description provided for @shErrFolder.
  ///
  /// In en, this message translates to:
  /// **'The folder cannot be reached'**
  String get shErrFolder;

  /// No description provided for @shErrFolderHint.
  ///
  /// In en, this message translates to:
  /// **'It was moved or deleted, the memory card is out, or Android took back the permission. Choose the folder again.'**
  String get shErrFolderHint;

  /// No description provided for @shErrForbidden.
  ///
  /// In en, this message translates to:
  /// **'No access'**
  String get shErrForbidden;

  /// No description provided for @shErrForbiddenHint.
  ///
  /// In en, this message translates to:
  /// **'The sign-in worked, but this user may not open it.'**
  String get shErrForbiddenHint;

  /// No description provided for @shErrGuest.
  ///
  /// In en, this message translates to:
  /// **'Only signed in as a guest'**
  String get shErrGuest;

  /// No description provided for @shErrGuestHint.
  ///
  /// In en, this message translates to:
  /// **'The server does not know this user and would let you in as a guest, without protection. Check the user name.'**
  String get shErrGuestHint;

  /// No description provided for @shErrLostHint.
  ///
  /// In en, this message translates to:
  /// **'The connection broke. Try again.'**
  String get shErrLostHint;

  /// No description provided for @shErrMaintenance.
  ///
  /// In en, this message translates to:
  /// **'The server is in maintenance'**
  String get shErrMaintenance;

  /// No description provided for @shErrMaintenanceHint.
  ///
  /// In en, this message translates to:
  /// **'Try again when it is done.'**
  String get shErrMaintenanceHint;

  /// No description provided for @shErrMissing.
  ///
  /// In en, this message translates to:
  /// **'Not found on the server'**
  String get shErrMissing;

  /// No description provided for @shErrMissingHint.
  ///
  /// In en, this message translates to:
  /// **'The share or the address on the server does not exist. Check how it is written.'**
  String get shErrMissingHint;

  /// No description provided for @shErrMoved.
  ///
  /// In en, this message translates to:
  /// **'The server sends the app elsewhere'**
  String get shErrMoved;

  /// No description provided for @shErrMovedHint.
  ///
  /// In en, this message translates to:
  /// **'The app does not follow, so that your password reaches only the address you entered. Enter the final address.'**
  String get shErrMovedHint;

  /// No description provided for @shErrOld.
  ///
  /// In en, this message translates to:
  /// **'Only SMB 1'**
  String get shErrOld;

  /// No description provided for @shErrOldHint.
  ///
  /// In en, this message translates to:
  /// **'This server only offers the outdated SMB 1, which is not safe. Turn on SMB 2 or 3 on the server.'**
  String get shErrOldHint;

  /// No description provided for @shErrPassword.
  ///
  /// In en, this message translates to:
  /// **'Password needed'**
  String get shErrPassword;

  /// No description provided for @shErrPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'There is no saved password for this connection.'**
  String get shErrPasswordHint;

  /// No description provided for @shErrPlain.
  ///
  /// In en, this message translates to:
  /// **'The server does not encrypt'**
  String get shErrPlain;

  /// No description provided for @shErrPlainHint.
  ///
  /// In en, this message translates to:
  /// **'You asked for encryption, but this server offers none. Turn it on there, or change it in this connection.'**
  String get shErrPlainHint;

  /// No description provided for @shErrService.
  ///
  /// In en, this message translates to:
  /// **'Something else answers there'**
  String get shErrService;

  /// No description provided for @shErrServiceHint.
  ///
  /// In en, this message translates to:
  /// **'The server can be reached but does not speak this protocol. Check the address and port.'**
  String get shErrServiceHint;

  /// No description provided for @shErrSignInHint.
  ///
  /// In en, this message translates to:
  /// **'The server refuses this user name with this password.'**
  String get shErrSignInHint;

  /// No description provided for @shErrTampered.
  ///
  /// In en, this message translates to:
  /// **'Something was changed on the way'**
  String get shErrTampered;

  /// No description provided for @shErrTamperedHint.
  ///
  /// In en, this message translates to:
  /// **'An answer did not carry the right signature. The app ended the connection. If that happens again, someone may be interfering.'**
  String get shErrTamperedHint;

  /// No description provided for @shErrUnsafe.
  ///
  /// In en, this message translates to:
  /// **'No safe connection possible'**
  String get shErrUnsafe;

  /// No description provided for @shErrUnsafeHint.
  ///
  /// In en, this message translates to:
  /// **'The app and the server did not agree on a safe method. The app does not go below that.'**
  String get shErrUnsafeHint;

  /// No description provided for @shExists.
  ///
  /// In en, this message translates to:
  /// **'{name} is set up already'**
  String shExists(String name);

  /// No description provided for @shFactEncrypted.
  ///
  /// In en, this message translates to:
  /// **'{dialect}, encrypted'**
  String shFactEncrypted(String dialect);

  /// No description provided for @shFactOpen.
  ///
  /// In en, this message translates to:
  /// **'{dialect}, without any protection (guest)'**
  String shFactOpen(String dialect);

  /// No description provided for @shFactSigned.
  ///
  /// In en, this message translates to:
  /// **'{dialect}, protected against changes, but not encrypted'**
  String shFactSigned(String dialect);

  /// No description provided for @shFindAgain.
  ///
  /// In en, this message translates to:
  /// **'Search again'**
  String get shFindAgain;

  /// No description provided for @shFindAway.
  ///
  /// In en, this message translates to:
  /// **'The app searches your Proxmox systems only if it reaches Proxmox at a private address, at home or through a VPN.'**
  String get shFindAway;

  /// No description provided for @shFindCount.
  ///
  /// In en, this message translates to:
  /// **'{count} found in Proxmox'**
  String shFindCount(int count);

  /// No description provided for @shFindKnown.
  ///
  /// In en, this message translates to:
  /// **'already set up'**
  String get shFindKnown;

  /// No description provided for @shFindNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing found in Proxmox. Enter the address yourself.'**
  String get shFindNone;

  /// No description provided for @shFindNoneCloud.
  ///
  /// In en, this message translates to:
  /// **'Nothing found in Proxmox. Enter the address you open in the browser.'**
  String get shFindNoneCloud;

  /// No description provided for @shFindRunning.
  ///
  /// In en, this message translates to:
  /// **'Checking your running Proxmox systems …'**
  String get shFindRunning;

  /// No description provided for @shFindUnsure.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed: check the certificate first'**
  String get shFindUnsure;

  /// No description provided for @shFolderAgain.
  ///
  /// In en, this message translates to:
  /// **'Choose the folder again'**
  String get shFolderAgain;

  /// No description provided for @shFolderOther.
  ///
  /// In en, this message translates to:
  /// **'This folder belongs to another app. Choose one of the internal storage, a memory card or a USB drive.'**
  String get shFolderOther;

  /// No description provided for @shGroup.
  ///
  /// In en, this message translates to:
  /// **'Shares and clouds'**
  String get shGroup;

  /// No description provided for @shGroupDevice.
  ///
  /// In en, this message translates to:
  /// **'This phone'**
  String get shGroupDevice;

  /// No description provided for @shGuest.
  ///
  /// In en, this message translates to:
  /// **'Without a user (guest)'**
  String get shGuest;

  /// No description provided for @shGuestHint.
  ///
  /// In en, this message translates to:
  /// **'Guests have no protection: anyone in the same network could read or change what is sent. Only for files that are public anyway.'**
  String get shGuestHint;

  /// No description provided for @shHomeEmpty.
  ///
  /// In en, this message translates to:
  /// **'Manage the files of your servers, NAS and cloud here, and of folders on this phone: over SSH, SMB, WebDAV or through Proxmox.'**
  String get shHomeEmpty;

  /// No description provided for @shHttpsOnly.
  ///
  /// In en, this message translates to:
  /// **'Only https:// – otherwise anyone on the way could read your password.'**
  String get shHttpsOnly;

  /// No description provided for @shKindDav.
  ///
  /// In en, this message translates to:
  /// **'Nextcloud or WebDAV'**
  String get shKindDav;

  /// No description provided for @shKindDavHint.
  ///
  /// In en, this message translates to:
  /// **'Cloud storage over HTTPS'**
  String get shKindDavHint;

  /// No description provided for @shKindDevice.
  ///
  /// In en, this message translates to:
  /// **'Folder on this phone'**
  String get shKindDevice;

  /// No description provided for @shKindDeviceHint.
  ///
  /// In en, this message translates to:
  /// **'You choose it in Android. The app sees nothing else.'**
  String get shKindDeviceHint;

  /// No description provided for @shKindProxmox.
  ///
  /// In en, this message translates to:
  /// **'Proxmox system (SSH)'**
  String get shKindProxmox;

  /// No description provided for @shKindProxmoxHint.
  ///
  /// In en, this message translates to:
  /// **'Node, virtual machine or container'**
  String get shKindProxmoxHint;

  /// No description provided for @shKindSmb.
  ///
  /// In en, this message translates to:
  /// **'Network share (SMB)'**
  String get shKindSmb;

  /// No description provided for @shKindSmbHint.
  ///
  /// In en, this message translates to:
  /// **'NAS, Samba or Windows'**
  String get shKindSmbHint;

  /// No description provided for @shKindSsh.
  ///
  /// In en, this message translates to:
  /// **'SSH server (manual)'**
  String get shKindSsh;

  /// No description provided for @shKindSshHint.
  ///
  /// In en, this message translates to:
  /// **'Files and terminal of a Linux server, NAS or VPS'**
  String get shKindSshHint;

  /// No description provided for @shMore.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get shMore;

  /// No description provided for @shNameNotHere.
  ///
  /// In en, this message translates to:
  /// **'Not possible on this system: {chars} and names such as CON, or a dot or space at the end'**
  String shNameNotHere(String chars);

  /// No description provided for @shNeedsPassword.
  ///
  /// In en, this message translates to:
  /// **'Without a saved password, folder synchronisation in the background is not possible.'**
  String get shNeedsPassword;

  /// No description provided for @shNoTrash.
  ///
  /// In en, this message translates to:
  /// **'There is no trash here that this app could use. What is deleted is gone.'**
  String get shNoTrash;

  /// No description provided for @shNoTrashCloud.
  ///
  /// In en, this message translates to:
  /// **'Whether the server keeps deleted files in a trash of its own, the app cannot tell. Do not count on it.'**
  String get shNoTrashCloud;

  /// No description provided for @shPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get shPassword;

  /// No description provided for @shPlaceRoot.
  ///
  /// In en, this message translates to:
  /// **'All files'**
  String get shPlaceRoot;

  /// No description provided for @shPlaceShares.
  ///
  /// In en, this message translates to:
  /// **'All shares'**
  String get shPlaceShares;

  /// No description provided for @shSaveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Save without a connection'**
  String get shSaveAnyway;

  /// No description provided for @shSaved.
  ///
  /// In en, this message translates to:
  /// **'Connection saved'**
  String get shSaved;

  /// No description provided for @shServer.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get shServer;

  /// No description provided for @shShares.
  ///
  /// In en, this message translates to:
  /// **'Other shares'**
  String get shShares;

  /// No description provided for @shSharesHelp.
  ///
  /// In en, this message translates to:
  /// **'Names with commas between them, if the server does not list them itself'**
  String get shSharesHelp;

  /// No description provided for @shSmbAddressHelp.
  ///
  /// In en, this message translates to:
  /// **'Name or address, also as \\\\nas\\share. After signing in you see all its shares.'**
  String get shSmbAddressHelp;

  /// No description provided for @shStepCertificate.
  ///
  /// In en, this message translates to:
  /// **'Certificate'**
  String get shStepCertificate;

  /// No description provided for @shStepFiles.
  ///
  /// In en, this message translates to:
  /// **'Files are listed'**
  String get shStepFiles;

  /// No description provided for @shStepSafe.
  ///
  /// In en, this message translates to:
  /// **'Safe connection agreed'**
  String get shStepSafe;

  /// No description provided for @shStepService.
  ///
  /// In en, this message translates to:
  /// **'WebDAV answers'**
  String get shStepService;

  /// No description provided for @shUser.
  ///
  /// In en, this message translates to:
  /// **'User name'**
  String get shUser;

  /// No description provided for @shWhat.
  ///
  /// In en, this message translates to:
  /// **'What do you want to add?'**
  String get shWhat;

  /// No description provided for @sharedStorage.
  ///
  /// In en, this message translates to:
  /// **'Shared storage'**
  String get sharedStorage;

  /// No description provided for @showAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get showAll;

  /// No description provided for @showInstances.
  ///
  /// In en, this message translates to:
  /// **'Show instances'**
  String get showInstances;

  /// No description provided for @showMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get showMore;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get showPassword;

  /// No description provided for @size.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get size;

  /// No description provided for @smartFailing.
  ///
  /// In en, this message translates to:
  /// **'Below limit'**
  String get smartFailing;

  /// No description provided for @smartNone.
  ///
  /// In en, this message translates to:
  /// **'This drive reports no SMART values, or the account may not read them.'**
  String get smartNone;

  /// No description provided for @smartRow.
  ///
  /// In en, this message translates to:
  /// **'Value {value} · worst {worst} · limit {limit}'**
  String smartRow(String value, String worst, String limit);

  /// No description provided for @smartTitle.
  ///
  /// In en, this message translates to:
  /// **'SMART values'**
  String get smartTitle;

  /// No description provided for @snapshotBase.
  ///
  /// In en, this message translates to:
  /// **'current base'**
  String get snapshotBase;

  /// No description provided for @snapshotCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Snapshot {snapshot} of {name}'**
  String snapshotCreateTitle(String snapshot, String name);

  /// No description provided for @snapshotCreated.
  ///
  /// In en, this message translates to:
  /// **'Snapshot {snapshot} created'**
  String snapshotCreated(String snapshot);

  /// No description provided for @snapshotDeleted.
  ///
  /// In en, this message translates to:
  /// **'Snapshot {snapshot} deleted'**
  String snapshotDeleted(String snapshot);

  /// No description provided for @snapshots.
  ///
  /// In en, this message translates to:
  /// **'Snapshots'**
  String get snapshots;

  /// No description provided for @sockets.
  ///
  /// In en, this message translates to:
  /// **'CPU sockets'**
  String get sockets;

  /// No description provided for @socketsHint.
  ///
  /// In en, this message translates to:
  /// **'Usually 1'**
  String get socketsHint;

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sortBy;

  /// No description provided for @sortCpu.
  ///
  /// In en, this message translates to:
  /// **'CPU usage'**
  String get sortCpu;

  /// No description provided for @sortFavorites.
  ///
  /// In en, this message translates to:
  /// **'Sort favorites'**
  String get sortFavorites;

  /// No description provided for @sortFavoritesHint.
  ///
  /// In en, this message translates to:
  /// **'Drag the handle or use the arrow to move an entry.'**
  String get sortFavoritesHint;

  /// No description provided for @sortId.
  ///
  /// In en, this message translates to:
  /// **'ID'**
  String get sortId;

  /// No description provided for @sortMemory.
  ///
  /// In en, this message translates to:
  /// **'Memory usage'**
  String get sortMemory;

  /// No description provided for @sortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get sortName;

  /// No description provided for @sourceCode.
  ///
  /// In en, this message translates to:
  /// **'Source code'**
  String get sourceCode;

  /// No description provided for @sourceCodeHint.
  ///
  /// In en, this message translates to:
  /// **'GitHub · Apache-2.0'**
  String get sourceCodeHint;

  /// No description provided for @spaceFull.
  ///
  /// In en, this message translates to:
  /// **'Almost full'**
  String get spaceFull;

  /// No description provided for @spaceMayNotFit.
  ///
  /// In en, this message translates to:
  /// **'Next run may not fit'**
  String get spaceMayNotFit;

  /// No description provided for @spaceNearlyFull.
  ///
  /// In en, this message translates to:
  /// **'Getting full'**
  String get spaceNearlyFull;

  /// No description provided for @sshAddHost.
  ///
  /// In en, this message translates to:
  /// **'Add SSH host'**
  String get sshAddHost;

  /// No description provided for @sshAddHostHint.
  ///
  /// In en, this message translates to:
  /// **'Direct SSH with password or key'**
  String get sshAddHostHint;

  /// No description provided for @sshAddressManual.
  ///
  /// In en, this message translates to:
  /// **'Enter another address'**
  String get sshAddressManual;

  /// No description provided for @sshAuthFailedHint.
  ///
  /// In en, this message translates to:
  /// **'The server rejected the user name, password or key. Many systems let “root” in only with a key: use a key or another user then.'**
  String get sshAuthFailedHint;

  /// No description provided for @sshAuthentication.
  ///
  /// In en, this message translates to:
  /// **'Sign-in'**
  String get sshAuthentication;

  /// No description provided for @sshConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get sshConnect;

  /// No description provided for @sshConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get sshConnection;

  /// No description provided for @sshConnectionHint.
  ///
  /// In en, this message translates to:
  /// **'Check host name, port and network. SSH must be reachable from this phone (e.g. via VPN).'**
  String get sshConnectionHint;

  /// No description provided for @sshDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete SSH connection'**
  String get sshDelete;

  /// No description provided for @sshDeleteContainers.
  ///
  /// In en, this message translates to:
  /// **'These containers open through it and lose this way: {names}.'**
  String sshDeleteContainers(String names);

  /// No description provided for @sshDeleteHostTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String sshDeleteHostTitle(String name);

  /// No description provided for @sshDeleteOnly.
  ///
  /// In en, this message translates to:
  /// **'Only the connection saved in this app is removed. Nothing is deleted on the server: no files and no containers or virtual machines.'**
  String get sshDeleteOnly;

  /// No description provided for @sshDeleteSecrets.
  ///
  /// In en, this message translates to:
  /// **'Password, key and the remembered host key go from this device.'**
  String get sshDeleteSecrets;

  /// No description provided for @sshDeleteSessions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 terminal session ends.} other{{count} terminal sessions end.}}'**
  String sshDeleteSessions(int count);

  /// No description provided for @sshDeleteSystems.
  ///
  /// In en, this message translates to:
  /// **'Used for: {systems}. You choose a new connection there next time.'**
  String sshDeleteSystems(String systems);

  /// No description provided for @sshDeleteTabs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 open tab in the file manager closes.} other{{count} open tabs in the file manager close.}}'**
  String sshDeleteTabs(int count);

  /// No description provided for @sshDeleteTransfers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 transfer is not finished and stops.} other{{count} transfers are not finished and stop.}}'**
  String sshDeleteTransfers(int count);

  /// No description provided for @sshDeleted.
  ///
  /// In en, this message translates to:
  /// **'Connection {name} removed'**
  String sshDeleted(String name);

  /// No description provided for @sshDemoOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Your own SSH hosts are available once you switch to a real server.'**
  String get sshDemoOnlyHint;

  /// No description provided for @sshDemoOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Demo mode: simulated host only'**
  String get sshDemoOnlyTitle;

  /// No description provided for @sshDisplayName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get sshDisplayName;

  /// No description provided for @sshEditHost.
  ///
  /// In en, this message translates to:
  /// **'Edit SSH host'**
  String get sshEditHost;

  /// No description provided for @sshForgetHostKey.
  ///
  /// In en, this message translates to:
  /// **'Forget host key'**
  String get sshForgetHostKey;

  /// No description provided for @sshForgetHostKeyBody.
  ///
  /// In en, this message translates to:
  /// **'Only do this if you know why the key changed, e.g. after reinstalling the server. You will confirm the new key on the next connection.'**
  String get sshForgetHostKeyBody;

  /// No description provided for @sshForgetHostKeyTitle.
  ///
  /// In en, this message translates to:
  /// **'Forget the host key?'**
  String get sshForgetHostKeyTitle;

  /// No description provided for @sshHostAddress.
  ///
  /// In en, this message translates to:
  /// **'Host name or IP address'**
  String get sshHostAddress;

  /// No description provided for @sshHostExists.
  ///
  /// In en, this message translates to:
  /// **'This connection already exists: {name}'**
  String sshHostExists(String name);

  /// No description provided for @sshHostKey.
  ///
  /// In en, this message translates to:
  /// **'Host key'**
  String get sshHostKey;

  /// No description provided for @sshHostKeyMismatchHint.
  ///
  /// In en, this message translates to:
  /// **'The server presented a different key ({fingerprint}) than the one you confirmed. This can mean an attack. The connection was blocked. If you reinstalled the server, forget the old key in the host settings.'**
  String sshHostKeyMismatchHint(String fingerprint);

  /// No description provided for @sshHostKeyMismatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Host key has changed'**
  String get sshHostKeyMismatchTitle;

  /// No description provided for @sshHostKeyNotPinned.
  ///
  /// In en, this message translates to:
  /// **'Not known yet. You confirm it on the first connection.'**
  String get sshHostKeyNotPinned;

  /// No description provided for @sshHostKeyRejectedHint.
  ///
  /// In en, this message translates to:
  /// **'The connection was not opened.'**
  String get sshHostKeyRejectedHint;

  /// No description provided for @sshHostKeyRejectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Host key not confirmed'**
  String get sshHostKeyRejectedTitle;

  /// No description provided for @sshHostKeyUnknown.
  ///
  /// In en, this message translates to:
  /// **'host key not confirmed yet'**
  String get sshHostKeyUnknown;

  /// No description provided for @sshHostSaved.
  ///
  /// In en, this message translates to:
  /// **'SSH host saved'**
  String get sshHostSaved;

  /// No description provided for @sshKeyInvalid.
  ///
  /// In en, this message translates to:
  /// **'Key cannot be read'**
  String get sshKeyInvalid;

  /// No description provided for @sshKeyInvalidHint.
  ///
  /// In en, this message translates to:
  /// **'Check the private key and its passphrase in the host settings.'**
  String get sshKeyInvalidHint;

  /// No description provided for @sshKindNode.
  ///
  /// In en, this message translates to:
  /// **'Proxmox host'**
  String get sshKindNode;

  /// No description provided for @sshNewHostKeyBody.
  ///
  /// In en, this message translates to:
  /// **'This is the first connection to {address}. The server presents this key:'**
  String sshNewHostKeyBody(String address);

  /// No description provided for @sshNewHostKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Compare it with the output of \"ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub\" on the server. It is remembered and checked on every connection.'**
  String get sshNewHostKeyHint;

  /// No description provided for @sshNewHostKeyTitle.
  ///
  /// In en, this message translates to:
  /// **'Unknown host key'**
  String get sshNewHostKeyTitle;

  /// No description provided for @sshNoRouteHint.
  ///
  /// In en, this message translates to:
  /// **'This phone is not in the same network as {host}. At home use the Wi-Fi, on the road the VPN, and check whether the VPN covers this address.'**
  String sshNoRouteHint(String host);

  /// No description provided for @sshNoRouteTitle.
  ///
  /// In en, this message translates to:
  /// **'No way to this address'**
  String get sshNoRouteTitle;

  /// No description provided for @sshNotSshHint.
  ///
  /// In en, this message translates to:
  /// **'Something answers at {host}, but not as SSH. Check the port: SSH usually uses 22, the Proxmox web interface 8006.'**
  String sshNotSshHint(String host);

  /// No description provided for @sshNotSshTitle.
  ///
  /// In en, this message translates to:
  /// **'This is not an SSH server'**
  String get sshNotSshTitle;

  /// No description provided for @sshPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Passphrase'**
  String get sshPassphrase;

  /// No description provided for @sshPassphraseFor.
  ///
  /// In en, this message translates to:
  /// **'Passphrase for the key of {name}'**
  String sshPassphraseFor(String name);

  /// No description provided for @sshPassphraseHint.
  ///
  /// In en, this message translates to:
  /// **'Only for encrypted keys. Leave empty to be asked when connecting.'**
  String get sshPassphraseHint;

  /// No description provided for @sshPassphraseNeeded.
  ///
  /// In en, this message translates to:
  /// **'This key needs its passphrase'**
  String get sshPassphraseNeeded;

  /// No description provided for @sshPasswordFor.
  ///
  /// In en, this message translates to:
  /// **'Password for {address}'**
  String sshPasswordFor(String address);

  /// No description provided for @sshPort.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get sshPort;

  /// No description provided for @sshPrivateKey.
  ///
  /// In en, this message translates to:
  /// **'Private key'**
  String get sshPrivateKey;

  /// No description provided for @sshPrivateKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the key in OpenSSH or PEM format (Ed25519, ECDSA or RSA).'**
  String get sshPrivateKeyHint;

  /// No description provided for @sshPublicKeys.
  ///
  /// In en, this message translates to:
  /// **'SSH public keys (optional)'**
  String get sshPublicKeys;

  /// No description provided for @sshPublicKeysHint.
  ///
  /// In en, this message translates to:
  /// **'One key per line, e.g. ssh-ed25519 AAAA…'**
  String get sshPublicKeysHint;

  /// No description provided for @sshRefusedHint.
  ///
  /// In en, this message translates to:
  /// **'The system is reachable, but nothing listens on this port. Check the port, and on the system itself whether the SSH server is installed and running (“systemctl status ssh”). The app does not switch it on for you.'**
  String get sshRefusedHint;

  /// No description provided for @sshRefusedTitle.
  ///
  /// In en, this message translates to:
  /// **'No SSH service answers'**
  String get sshRefusedTitle;

  /// No description provided for @sshRememberPassword.
  ///
  /// In en, this message translates to:
  /// **'Remember password'**
  String get sshRememberPassword;

  /// No description provided for @sshRememberPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Otherwise you are asked on every connection.'**
  String get sshRememberPasswordHint;

  /// No description provided for @sshSecretKeep.
  ///
  /// In en, this message translates to:
  /// **'Stored. Leave empty to keep it.'**
  String get sshSecretKeep;

  /// No description provided for @sshSecretsStored.
  ///
  /// In en, this message translates to:
  /// **'Passwords and keys are kept only in the encrypted device keystore.'**
  String get sshSecretsStored;

  /// No description provided for @sshTimeoutHint.
  ///
  /// In en, this message translates to:
  /// **'{host} does not answer. It may be switched off, a firewall may block it, or the VPN is missing.'**
  String sshTimeoutHint(String host);

  /// No description provided for @sshTrustAndConnect.
  ///
  /// In en, this message translates to:
  /// **'Trust and connect'**
  String get sshTrustAndConnect;

  /// No description provided for @sshUnknownNameHint.
  ///
  /// In en, this message translates to:
  /// **'No address was found for {host}. Check the spelling, or enter the IP address. Some names are only known at home or in the VPN.'**
  String sshUnknownNameHint(String host);

  /// No description provided for @sshUnknownNameTitle.
  ///
  /// In en, this message translates to:
  /// **'This name is unknown'**
  String get sshUnknownNameTitle;

  /// No description provided for @sshWhichAddress.
  ///
  /// In en, this message translates to:
  /// **'Which address of {name}?'**
  String sshWhichAddress(String name);

  /// No description provided for @sshWhichAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Choose the one that this phone can reach, for example through the VPN.'**
  String get sshWhichAddressHint;

  /// No description provided for @stageCertificate.
  ///
  /// In en, this message translates to:
  /// **'Checking certificate …'**
  String get stageCertificate;

  /// No description provided for @stageFinishing.
  ///
  /// In en, this message translates to:
  /// **'Finishing …'**
  String get stageFinishing;

  /// No description provided for @stageLogin.
  ///
  /// In en, this message translates to:
  /// **'Signing in …'**
  String get stageLogin;

  /// No description provided for @staleData.
  ///
  /// In en, this message translates to:
  /// **'Showing the last known data; it may be outdated.'**
  String get staleData;

  /// No description provided for @staleDataSince.
  ///
  /// In en, this message translates to:
  /// **'Last known data from {time}; it may be outdated.'**
  String staleDataSince(String time);

  /// No description provided for @startAfterCreate.
  ///
  /// In en, this message translates to:
  /// **'Start after creation'**
  String get startAfterCreate;

  /// No description provided for @startAfterRestore.
  ///
  /// In en, this message translates to:
  /// **'Start after restore'**
  String get startAfterRestore;

  /// No description provided for @startBackup.
  ///
  /// In en, this message translates to:
  /// **'Start backup'**
  String get startBackup;

  /// No description provided for @startDownload.
  ///
  /// In en, this message translates to:
  /// **'Start download'**
  String get startDownload;

  /// No description provided for @startOnBoot.
  ///
  /// In en, this message translates to:
  /// **'Start at boot'**
  String get startOnBoot;

  /// No description provided for @startOnBootHint.
  ///
  /// In en, this message translates to:
  /// **'Start automatically when the node boots'**
  String get startOnBootHint;

  /// No description provided for @statePaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get statePaused;

  /// No description provided for @stateRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get stateRunning;

  /// No description provided for @stateStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get stateStopped;

  /// No description provided for @stateUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get stateUnknown;

  /// No description provided for @stepAccess.
  ///
  /// In en, this message translates to:
  /// **'Access'**
  String get stepAccess;

  /// No description provided for @stepConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get stepConfirm;

  /// No description provided for @stepGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get stepGeneral;

  /// No description provided for @stepMedium.
  ///
  /// In en, this message translates to:
  /// **'Installation medium'**
  String get stepMedium;

  /// No description provided for @stepNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get stepNetwork;

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String stepOf(int current, int total);

  /// No description provided for @stepResources.
  ///
  /// In en, this message translates to:
  /// **'Resources'**
  String get stepResources;

  /// No description provided for @stepSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get stepSystem;

  /// No description provided for @stepTemplate.
  ///
  /// In en, this message translates to:
  /// **'Template'**
  String get stepTemplate;

  /// No description provided for @stoppedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} stopped'**
  String stoppedCount(int count);

  /// No description provided for @storage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get storage;

  /// No description provided for @storageFree.
  ///
  /// In en, this message translates to:
  /// **'{free} free of {total}'**
  String storageFree(String free, String total);

  /// No description provided for @storageFromBackup.
  ///
  /// In en, this message translates to:
  /// **'Storage as in the backup'**
  String get storageFromBackup;

  /// No description provided for @storageLocalKind.
  ///
  /// In en, this message translates to:
  /// **'Storage ({type})'**
  String storageLocalKind(String type);

  /// No description provided for @storageLocations.
  ///
  /// In en, this message translates to:
  /// **'Storage locations'**
  String get storageLocations;

  /// No description provided for @storageOpen.
  ///
  /// In en, this message translates to:
  /// **'Open storage'**
  String get storageOpen;

  /// No description provided for @storagePbs.
  ///
  /// In en, this message translates to:
  /// **'Proxmox Backup Server'**
  String get storagePbs;

  /// No description provided for @storageShared.
  ///
  /// In en, this message translates to:
  /// **'shared'**
  String get storageShared;

  /// No description provided for @storageTypeDir.
  ///
  /// In en, this message translates to:
  /// **'Directory'**
  String get storageTypeDir;

  /// No description provided for @swap.
  ///
  /// In en, this message translates to:
  /// **'Swap'**
  String get swap;

  /// No description provided for @switchServer.
  ///
  /// In en, this message translates to:
  /// **'Switch server'**
  String get switchServer;

  /// No description provided for @syAccess.
  ///
  /// In en, this message translates to:
  /// **'Carry over permissions'**
  String get syAccess;

  /// No description provided for @syAccessHint.
  ///
  /// In en, this message translates to:
  /// **'Otherwise only your user there can read new files.'**
  String get syAccessHint;

  /// No description provided for @syAdd.
  ///
  /// In en, this message translates to:
  /// **'New sync'**
  String get syAdd;

  /// No description provided for @syAlarmEmpty.
  ///
  /// In en, this message translates to:
  /// **'{name} has no files any more. Is the disk connected?'**
  String syAlarmEmpty(String name);

  /// No description provided for @syAlarmMany.
  ///
  /// In en, this message translates to:
  /// **'Unusually many files would be deleted. Please look at the list first.'**
  String get syAlarmMany;

  /// No description provided for @syBoth.
  ///
  /// In en, this message translates to:
  /// **'Both'**
  String get syBoth;

  /// No description provided for @syBothWays.
  ///
  /// In en, this message translates to:
  /// **'Both ways'**
  String get syBothWays;

  /// No description provided for @syBothWaysHint.
  ///
  /// In en, this message translates to:
  /// **'Changes on either side go to the other one.'**
  String get syBothWaysHint;

  /// No description provided for @syBusy.
  ///
  /// In en, this message translates to:
  /// **'Another synchronisation is running. Try again in a moment.'**
  String get syBusy;

  /// No description provided for @syCharging.
  ///
  /// In en, this message translates to:
  /// **'Only while charging'**
  String get syCharging;

  /// No description provided for @syComparing.
  ///
  /// In en, this message translates to:
  /// **'Comparing: {a} and {b} entries so far'**
  String syComparing(String a, String b);

  /// No description provided for @syConfAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask me'**
  String get syConfAsk;

  /// No description provided for @syConfBoth.
  ///
  /// In en, this message translates to:
  /// **'Keep both'**
  String get syConfBoth;

  /// No description provided for @syConfFrom.
  ///
  /// In en, this message translates to:
  /// **'The one from {name} stays'**
  String syConfFrom(String name);

  /// No description provided for @syConfKept.
  ///
  /// In en, this message translates to:
  /// **'The version that loses is kept in the folder “.gatget-removed”, unless you delete for good.'**
  String get syConfKept;

  /// No description provided for @syConfNewer.
  ///
  /// In en, this message translates to:
  /// **'The newer one stays'**
  String get syConfNewer;

  /// No description provided for @syConfirm.
  ///
  /// In en, this message translates to:
  /// **'Really synchronise?'**
  String get syConfirm;

  /// No description provided for @syConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This goes beyond copying new and changed files:'**
  String get syConfirmBody;

  /// No description provided for @syConflict.
  ///
  /// In en, this message translates to:
  /// **'If a file changed on both sides'**
  String get syConflict;

  /// No description provided for @syConflictBody.
  ///
  /// In en, this message translates to:
  /// **'These differ on both sides. Which version stays?'**
  String get syConflictBody;

  /// No description provided for @syConflicts.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 conflict} other{{n} conflicts}}'**
  String syConflicts(int n);

  /// No description provided for @syDaily.
  ///
  /// In en, this message translates to:
  /// **'Once a day'**
  String get syDaily;

  /// No description provided for @syDelForever.
  ///
  /// In en, this message translates to:
  /// **'Delete it there for good'**
  String get syDelForever;

  /// No description provided for @syDelKeep.
  ///
  /// In en, this message translates to:
  /// **'Move it to “.gatget-removed” there'**
  String get syDelKeep;

  /// No description provided for @syDelNever.
  ///
  /// In en, this message translates to:
  /// **'Leave it on the other side'**
  String get syDelNever;

  /// No description provided for @syDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete sync'**
  String get syDelete;

  /// No description provided for @syDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The files on both sides stay as they are. Only the settings and the history go.'**
  String get syDeleteBody;

  /// No description provided for @syDeletion.
  ///
  /// In en, this message translates to:
  /// **'If a file was deleted on one side'**
  String get syDeletion;

  /// No description provided for @syDirection.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get syDirection;

  /// No description provided for @syDoneDeleted.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 deleted} other{{n} deleted}}'**
  String syDoneDeleted(int n);

  /// No description provided for @syDoneNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do'**
  String get syDoneNothing;

  /// No description provided for @syDoneTo.
  ///
  /// In en, this message translates to:
  /// **'{n} to {name}'**
  String syDoneTo(int n, String name);

  /// No description provided for @syEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit sync'**
  String get syEdit;

  /// No description provided for @syEmpty.
  ///
  /// In en, this message translates to:
  /// **'Keep two folders the same: on this phone, a NAS, in a cloud or on a server. Nothing is deleted unless you choose that.'**
  String get syEmpty;

  /// No description provided for @syEveryHours.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Every hour} other{Every {n} hours}}'**
  String syEveryHours(int n);

  /// No description provided for @syEveryMinutes.
  ///
  /// In en, this message translates to:
  /// **'Every {n} minutes'**
  String syEveryMinutes(int n);

  /// No description provided for @syExchange.
  ///
  /// In en, this message translates to:
  /// **'Exchange large changed files'**
  String get syExchange;

  /// No description provided for @syExchangeHint.
  ///
  /// In en, this message translates to:
  /// **'Over 8 MiB a file cannot be overwritten safely. A new one takes its place: owner and permissions stay, access lists (ACL) do not.'**
  String get syExchangeHint;

  /// No description provided for @syExclude.
  ///
  /// In en, this message translates to:
  /// **'Leave out'**
  String get syExclude;

  /// No description provided for @syExcludeHelp.
  ///
  /// In en, this message translates to:
  /// **'One per line, such as *.tmp, cache/ or photos/raw/*'**
  String get syExcludeHelp;

  /// No description provided for @syFilter.
  ///
  /// In en, this message translates to:
  /// **'What takes part'**
  String get syFilter;

  /// No description provided for @syFolderA.
  ///
  /// In en, this message translates to:
  /// **'First folder'**
  String get syFolderA;

  /// No description provided for @syFolderB.
  ///
  /// In en, this message translates to:
  /// **'Second folder'**
  String get syFolderB;

  /// No description provided for @syForAll.
  ///
  /// In en, this message translates to:
  /// **'For all'**
  String get syForAll;

  /// No description provided for @syHidden.
  ///
  /// In en, this message translates to:
  /// **'Include hidden files'**
  String get syHidden;

  /// No description provided for @syHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get syHistory;

  /// No description provided for @syLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get syLater;

  /// No description provided for @syMaxSize.
  ///
  /// In en, this message translates to:
  /// **'Largest file (MiB)'**
  String get syMaxSize;

  /// No description provided for @syNested.
  ///
  /// In en, this message translates to:
  /// **'One folder lies inside the other. Choose two separate ones.'**
  String get syNested;

  /// No description provided for @syNever.
  ///
  /// In en, this message translates to:
  /// **'Only when I tap'**
  String get syNever;

  /// No description provided for @syNeverRan.
  ///
  /// In en, this message translates to:
  /// **'Not synchronised yet'**
  String get syNeverRan;

  /// No description provided for @syNoFolders.
  ///
  /// In en, this message translates to:
  /// **'No folders in here'**
  String get syNoFolders;

  /// No description provided for @syNoLimit.
  ///
  /// In en, this message translates to:
  /// **'Empty means no limit'**
  String get syNoLimit;

  /// No description provided for @syNotWhole.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder, not everything there is.'**
  String get syNotWhole;

  /// No description provided for @syNothing.
  ///
  /// In en, this message translates to:
  /// **'There is nothing to do.'**
  String get syNothing;

  /// No description provided for @syNow.
  ///
  /// In en, this message translates to:
  /// **'Synchronise'**
  String get syNow;

  /// No description provided for @syNowOf.
  ///
  /// In en, this message translates to:
  /// **'Synchronise {name}'**
  String syNowOf(String name);

  /// No description provided for @syOneWay.
  ///
  /// In en, this message translates to:
  /// **'One way'**
  String get syOneWay;

  /// No description provided for @syOneWayHint.
  ///
  /// In en, this message translates to:
  /// **'The first folder is the original and is never changed.'**
  String get syOneWayHint;

  /// No description provided for @syOnlyOpen.
  ///
  /// In en, this message translates to:
  /// **'{name} is reached through its Proxmox server. That works only while the app is open and this server is active.'**
  String syOnlyOpen(String name);

  /// No description provided for @syPairs.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 pair of folders} other{{n} pairs of folders}}'**
  String syPairs(int n);

  /// No description provided for @syPlanBoth.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 file is kept in both versions} other{{n} files are kept in both versions}}'**
  String syPlanBoth(int n);

  /// No description provided for @syPlanChanged.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 changed file to {name}} other{{n} changed files to {name}}}'**
  String syPlanChanged(int n, String name);

  /// No description provided for @syPlanCompare.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 file of the same size is compared} other{{n} files of the same size are compared}}'**
  String syPlanCompare(int n);

  /// No description provided for @syPlanDeleted.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 file will be deleted on {name}} other{{n} files will be deleted on {name}}}'**
  String syPlanDeleted(int n, String name);

  /// No description provided for @syPlanMoved.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 file goes to “.gatget-removed” on {name}} other{{n} files go to “.gatget-removed” on {name}}}'**
  String syPlanMoved(int n, String name);

  /// No description provided for @syPlanNew.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 new file to {name}} other{{n} new files to {name}}}'**
  String syPlanNew(int n, String name);

  /// No description provided for @syPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get syPreview;

  /// No description provided for @syProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String syProgress(String done, String total);

  /// No description provided for @sySchedule.
  ///
  /// In en, this message translates to:
  /// **'By itself'**
  String get sySchedule;

  /// No description provided for @syScheduleHint.
  ///
  /// In en, this message translates to:
  /// **'Android decides when exactly. A run may take ten minutes; the next one goes on from there. Nothing alarming, no conflicts and no passwords are decided without you.'**
  String get syScheduleHint;

  /// No description provided for @syScheduled.
  ///
  /// In en, this message translates to:
  /// **'scheduled'**
  String get syScheduled;

  /// No description provided for @syStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get syStop;

  /// No description provided for @syStopAlarm.
  ///
  /// In en, this message translates to:
  /// **'Waiting for you: something looks wrong'**
  String get syStopAlarm;

  /// No description provided for @syStopCancelled.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get syStopCancelled;

  /// No description provided for @syStopGone.
  ///
  /// In en, this message translates to:
  /// **'A folder is not there'**
  String get syStopGone;

  /// No description provided for @syStopLost.
  ///
  /// In en, this message translates to:
  /// **'The connection broke; the next run goes on'**
  String get syStopLost;

  /// No description provided for @syStopNoHost.
  ///
  /// In en, this message translates to:
  /// **'The connection is missing, or its server is not active'**
  String get syStopNoHost;

  /// No description provided for @syStopOffline.
  ///
  /// In en, this message translates to:
  /// **'Not reachable'**
  String get syStopOffline;

  /// No description provided for @syStopSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign-in needed'**
  String get syStopSignIn;

  /// No description provided for @syStopTooMany.
  ///
  /// In en, this message translates to:
  /// **'More than 200,000 files; choose a smaller folder'**
  String get syStopTooMany;

  /// No description provided for @syStopTrust.
  ///
  /// In en, this message translates to:
  /// **'The server proves itself differently than before'**
  String get syStopTrust;

  /// No description provided for @sySwap.
  ///
  /// In en, this message translates to:
  /// **'Swap folders'**
  String get sySwap;

  /// No description provided for @syTBroken.
  ///
  /// In en, this message translates to:
  /// **'Only partly overwritten when a run broke off, and cannot be repaired right now. It is left alone on both sides.'**
  String get syTBroken;

  /// No description provided for @syTChanged.
  ///
  /// In en, this message translates to:
  /// **'Changed meanwhile; next time'**
  String get syTChanged;

  /// No description provided for @syTDamaged.
  ///
  /// In en, this message translates to:
  /// **'Did not arrive intact and was discarded'**
  String get syTDamaged;

  /// No description provided for @syTFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get syTFailed;

  /// No description provided for @syTKind.
  ///
  /// In en, this message translates to:
  /// **'A file here, a folder there'**
  String get syTKind;

  /// No description provided for @syTLarge.
  ///
  /// In en, this message translates to:
  /// **'Changed and over 8 MiB; see “Exchange large changed files”'**
  String get syTLarge;

  /// No description provided for @syTLink.
  ///
  /// In en, this message translates to:
  /// **'A link; those are neither followed nor copied'**
  String get syTLink;

  /// No description provided for @syTName.
  ///
  /// In en, this message translates to:
  /// **'The other side does not allow this name'**
  String get syTName;

  /// No description provided for @syTPermission.
  ///
  /// In en, this message translates to:
  /// **'Not permitted'**
  String get syTPermission;

  /// No description provided for @syTSameName.
  ///
  /// In en, this message translates to:
  /// **'Another name differs only in upper and lower case'**
  String get syTSameName;

  /// No description provided for @syTUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Cannot be looked into'**
  String get syTUnreadable;

  /// No description provided for @syTab.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get syTab;

  /// No description provided for @syTrouble.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 left out} other{{n} left out}}'**
  String syTrouble(int n);

  /// No description provided for @syUnmetered.
  ///
  /// In en, this message translates to:
  /// **'Not over mobile data'**
  String get syUnmetered;

  /// No description provided for @syUseFolder.
  ///
  /// In en, this message translates to:
  /// **'Use this folder'**
  String get syUseFolder;

  /// No description provided for @syUsedBy.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 synchronisation will no longer work} other{{n} synchronisations will no longer work}}'**
  String syUsedBy(int n);

  /// No description provided for @syVerify.
  ///
  /// In en, this message translates to:
  /// **'Check every file after copying'**
  String get syVerify;

  /// No description provided for @syVerifyHint.
  ///
  /// In en, this message translates to:
  /// **'Reads back what arrived. That takes the same amount of data again.'**
  String get syVerifyHint;

  /// No description provided for @syVpnHint.
  ///
  /// In en, this message translates to:
  /// **'What is only reachable through the VPN of this app is synchronised while the app is open.'**
  String get syVpnHint;

  /// No description provided for @syWeekly.
  ///
  /// In en, this message translates to:
  /// **'Once a week'**
  String get syWeekly;

  /// No description provided for @syWhere.
  ///
  /// In en, this message translates to:
  /// **'Where is the folder?'**
  String get syWhere;

  /// No description provided for @systemsHint.
  ///
  /// In en, this message translates to:
  /// **'Search name, ID, tag or node'**
  String get systemsHint;

  /// No description provided for @takeSnapshot.
  ///
  /// In en, this message translates to:
  /// **'Take snapshot'**
  String get takeSnapshot;

  /// No description provided for @takeSnapshotOf.
  ///
  /// In en, this message translates to:
  /// **'Snapshot of {name}'**
  String takeSnapshotOf(String name);

  /// No description provided for @tapBackupToRestore.
  ///
  /// In en, this message translates to:
  /// **'Tap a backup to restore it.'**
  String get tapBackupToRestore;

  /// No description provided for @targetStorage.
  ///
  /// In en, this message translates to:
  /// **'Target storage'**
  String get targetStorage;

  /// No description provided for @taskAptUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update package lists'**
  String get taskAptUpdate;

  /// No description provided for @taskBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get taskBackup;

  /// No description provided for @taskClone.
  ///
  /// In en, this message translates to:
  /// **'Clone'**
  String get taskClone;

  /// No description provided for @taskConsole.
  ///
  /// In en, this message translates to:
  /// **'Console'**
  String get taskConsole;

  /// No description provided for @taskContinuesInBackground.
  ///
  /// In en, this message translates to:
  /// **'The task keeps running on the server if you close this.'**
  String get taskContinuesInBackground;

  /// No description provided for @taskCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get taskCreate;

  /// No description provided for @taskDestroy.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get taskDestroy;

  /// No description provided for @taskEndedUnknown.
  ///
  /// In en, this message translates to:
  /// **'Ended without a result – check the log'**
  String get taskEndedUnknown;

  /// No description provided for @taskFailed.
  ///
  /// In en, this message translates to:
  /// **'{title} failed: {exit}'**
  String taskFailed(String title, String exit);

  /// No description provided for @taskFailedStatus.
  ///
  /// In en, this message translates to:
  /// **'Failed: {status}'**
  String taskFailedStatus(String status);

  /// No description provided for @taskFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'{title} failed'**
  String taskFailedTitle(String title);

  /// No description provided for @taskLog.
  ///
  /// In en, this message translates to:
  /// **'Task log'**
  String get taskLog;

  /// No description provided for @taskLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No log output yet.'**
  String get taskLogEmpty;

  /// No description provided for @taskMigrate.
  ///
  /// In en, this message translates to:
  /// **'Migrate'**
  String get taskMigrate;

  /// No description provided for @taskOk.
  ///
  /// In en, this message translates to:
  /// **'Completed successfully'**
  String get taskOk;

  /// No description provided for @taskReboot.
  ///
  /// In en, this message translates to:
  /// **'Reboot'**
  String get taskReboot;

  /// No description provided for @taskRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get taskRestore;

  /// No description provided for @taskResult.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get taskResult;

  /// No description provided for @taskResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get taskResume;

  /// No description provided for @taskRollback.
  ///
  /// In en, this message translates to:
  /// **'Snapshot rollback'**
  String get taskRollback;

  /// No description provided for @taskRunning.
  ///
  /// In en, this message translates to:
  /// **'Running…'**
  String get taskRunning;

  /// No description provided for @taskShutdown.
  ///
  /// In en, this message translates to:
  /// **'Shutdown'**
  String get taskShutdown;

  /// No description provided for @taskSnapshot.
  ///
  /// In en, this message translates to:
  /// **'Snapshot'**
  String get taskSnapshot;

  /// No description provided for @taskStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get taskStart;

  /// No description provided for @taskStartAll.
  ///
  /// In en, this message translates to:
  /// **'Start all'**
  String get taskStartAll;

  /// No description provided for @taskStillRunning.
  ///
  /// In en, this message translates to:
  /// **'{title} is still running on the server'**
  String taskStillRunning(String title);

  /// No description provided for @taskStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get taskStop;

  /// No description provided for @taskStopAll.
  ///
  /// In en, this message translates to:
  /// **'Stop all'**
  String get taskStopAll;

  /// No description provided for @taskSucceeded.
  ///
  /// In en, this message translates to:
  /// **'{title}: done'**
  String taskSucceeded(String title);

  /// No description provided for @taskSucceededWithWarnings.
  ///
  /// In en, this message translates to:
  /// **'{title}: done, with warnings – check the task log'**
  String taskSucceededWithWarnings(String title);

  /// No description provided for @taskSuspend.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get taskSuspend;

  /// No description provided for @taskType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get taskType;

  /// No description provided for @taskUnknown.
  ///
  /// In en, this message translates to:
  /// **'{title}: result unknown, check the task log'**
  String taskUnknown(String title);

  /// No description provided for @taskWarnings.
  ///
  /// In en, this message translates to:
  /// **'Completed with warnings: {status}'**
  String taskWarnings(String status);

  /// No description provided for @tasksHistoryNote.
  ///
  /// In en, this message translates to:
  /// **'Shows the tasks Proxmox keeps in its recent task list (and, with a node filter, that node’s task history).'**
  String get tasksHistoryNote;

  /// No description provided for @tasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tasksTitle;

  /// No description provided for @template.
  ///
  /// In en, this message translates to:
  /// **'Template'**
  String get template;

  /// No description provided for @templatesTab.
  ///
  /// In en, this message translates to:
  /// **'Container templates'**
  String get templatesTab;

  /// No description provided for @terminalCloseSession.
  ///
  /// In en, this message translates to:
  /// **'Close session'**
  String get terminalCloseSession;

  /// No description provided for @terminalClosed.
  ///
  /// In en, this message translates to:
  /// **'Session ended'**
  String get terminalClosed;

  /// No description provided for @terminalConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting to {name} …'**
  String terminalConnecting(String name);

  /// No description provided for @terminalCtrlHint.
  ///
  /// In en, this message translates to:
  /// **'Ctrl applies to the next key'**
  String get terminalCtrlHint;

  /// No description provided for @terminalDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Open second session'**
  String get terminalDuplicate;

  /// No description provided for @terminalExitFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Exit full screen'**
  String get terminalExitFullscreen;

  /// No description provided for @terminalFontBigger.
  ///
  /// In en, this message translates to:
  /// **'Larger text'**
  String get terminalFontBigger;

  /// No description provided for @terminalFontSize.
  ///
  /// In en, this message translates to:
  /// **'Font size'**
  String get terminalFontSize;

  /// No description provided for @terminalFontSmaller.
  ///
  /// In en, this message translates to:
  /// **'Smaller text'**
  String get terminalFontSmaller;

  /// No description provided for @terminalFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get terminalFullscreen;

  /// No description provided for @terminalGaveUp.
  ///
  /// In en, this message translates to:
  /// **'Connection lost. Reconnects when the network is back.'**
  String get terminalGaveUp;

  /// No description provided for @terminalGraphical.
  ///
  /// In en, this message translates to:
  /// **'Graphical console'**
  String get terminalGraphical;

  /// No description provided for @terminalHelp.
  ///
  /// In en, this message translates to:
  /// **'About the terminal'**
  String get terminalHelp;

  /// No description provided for @terminalHideHint.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get terminalHideHint;

  /// No description provided for @terminalInterrupt.
  ///
  /// In en, this message translates to:
  /// **'Interrupt (Ctrl+C)'**
  String get terminalInterrupt;

  /// No description provided for @terminalIntro.
  ///
  /// In en, this message translates to:
  /// **'Open a shell on a node or the console of a running container. VMs open their graphical console.'**
  String get terminalIntro;

  /// No description provided for @terminalIntroSessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions stay open while you use other views. The file manager uses the same SSH connections.'**
  String get terminalIntroSessions;

  /// No description provided for @terminalKeyDown.
  ///
  /// In en, this message translates to:
  /// **'Arrow down'**
  String get terminalKeyDown;

  /// No description provided for @terminalKeyLeft.
  ///
  /// In en, this message translates to:
  /// **'Arrow left'**
  String get terminalKeyLeft;

  /// No description provided for @terminalKeyRight.
  ///
  /// In en, this message translates to:
  /// **'Arrow right'**
  String get terminalKeyRight;

  /// No description provided for @terminalKeyUp.
  ///
  /// In en, this message translates to:
  /// **'Arrow up'**
  String get terminalKeyUp;

  /// No description provided for @terminalKeyboard.
  ///
  /// In en, this message translates to:
  /// **'Show or hide keyboard'**
  String get terminalKeyboard;

  /// No description provided for @terminalNewSession.
  ///
  /// In en, this message translates to:
  /// **'New session'**
  String get terminalNewSession;

  /// No description provided for @terminalNewSessionNotice.
  ///
  /// In en, this message translates to:
  /// **'Reconnected. This is a new session; programs from before were not resumed.'**
  String get terminalNewSessionNotice;

  /// No description provided for @terminalNoTargets.
  ///
  /// In en, this message translates to:
  /// **'No node or running container available'**
  String get terminalNoTargets;

  /// No description provided for @terminalNodeShell.
  ///
  /// In en, this message translates to:
  /// **'Shell on {node}'**
  String terminalNodeShell(String node);

  /// No description provided for @terminalNodeShellHint.
  ///
  /// In en, this message translates to:
  /// **'Node shell'**
  String get terminalNodeShellHint;

  /// No description provided for @terminalQuietConfirmed.
  ///
  /// In en, this message translates to:
  /// **'The connection works. The console just has not sent anything yet.'**
  String get terminalQuietConfirmed;

  /// No description provided for @terminalQuietGeneric.
  ///
  /// In en, this message translates to:
  /// **'Some systems only print their prompt after you press Enter.'**
  String get terminalQuietGeneric;

  /// No description provided for @terminalQuietTitle.
  ///
  /// In en, this message translates to:
  /// **'Connected – no output yet'**
  String get terminalQuietTitle;

  /// No description provided for @terminalReconnect.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get terminalReconnect;

  /// No description provided for @terminalReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Connection lost. Reconnecting (attempt {attempt}, new session)…'**
  String terminalReconnecting(int attempt);

  /// No description provided for @terminalRetryNow.
  ///
  /// In en, this message translates to:
  /// **'Retry now'**
  String get terminalRetryNow;

  /// No description provided for @terminalSendEnter.
  ///
  /// In en, this message translates to:
  /// **'Send Enter'**
  String get terminalSendEnter;

  /// No description provided for @terminalSessionCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 session} other{{count} sessions}}'**
  String terminalSessionCount(int count);

  /// No description provided for @terminalTitle.
  ///
  /// In en, this message translates to:
  /// **'Terminal'**
  String get terminalTitle;

  /// No description provided for @terminalWaitingForNetwork.
  ///
  /// In en, this message translates to:
  /// **'Connection interrupted, reconnecting…'**
  String get terminalWaitingForNetwork;

  /// No description provided for @tfaInvalid.
  ///
  /// In en, this message translates to:
  /// **'Code not accepted'**
  String get tfaInvalid;

  /// No description provided for @tfaRecoveryHint.
  ///
  /// In en, this message translates to:
  /// **'Enter one of your recovery keys.'**
  String get tfaRecoveryHint;

  /// No description provided for @tfaTitle.
  ///
  /// In en, this message translates to:
  /// **'Two-factor authentication'**
  String get tfaTitle;

  /// No description provided for @tfaTotpHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the code from your authenticator app.'**
  String get tfaTotpHint;

  /// No description provided for @tfaUseRecovery.
  ///
  /// In en, this message translates to:
  /// **'Use a recovery key'**
  String get tfaUseRecovery;

  /// No description provided for @tfaUseTotp.
  ///
  /// In en, this message translates to:
  /// **'Use authenticator code'**
  String get tfaUseTotp;

  /// No description provided for @tfaWebauthnUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This account only uses WebAuthn/passkeys as second factor, which the app does not support yet. Set up TOTP in the Proxmox web interface or use an API token.'**
  String get tfaWebauthnUnsupported;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeTitle.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeTitle;

  /// No description provided for @todayAt.
  ///
  /// In en, this message translates to:
  /// **'Today, {time}'**
  String todayAt(String time);

  /// No description provided for @tokenHelpBody.
  ///
  /// In en, this message translates to:
  /// **'1. In the Proxmox web interface, open Datacenter → Permissions → API Tokens → Add.\n2. Pick a user (e.g. root@pam) and a token ID (e.g. gatget).\n3. Copy the secret – it is shown only once.\n4. With privilege separation enabled, give the token a role under Datacenter → Permissions, e.g. PVEAuditor (read-only) or PVEVMUser (power actions and console).\n\nThe token ID has the form user@realm!tokenid.'**
  String get tokenHelpBody;

  /// No description provided for @tokenHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'How do I create an API token?'**
  String get tokenHelpTitle;

  /// No description provided for @tokenIdInvalid.
  ///
  /// In en, this message translates to:
  /// **'Format: user@realm!tokenid'**
  String get tokenIdInvalid;

  /// No description provided for @tokenIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Token ID'**
  String get tokenIdLabel;

  /// No description provided for @tokenSecretLabel.
  ///
  /// In en, this message translates to:
  /// **'Secret'**
  String get tokenSecretLabel;

  /// No description provided for @trademarkNote.
  ///
  /// In en, this message translates to:
  /// **'Proxmox® is a registered trademark of Proxmox Server Solutions GmbH. GATGET Node is an independent open-source project and not affiliated with it.'**
  String get trademarkNote;

  /// No description provided for @tryDemo.
  ///
  /// In en, this message translates to:
  /// **'Try the demo'**
  String get tryDemo;

  /// No description provided for @type.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get type;

  /// No description provided for @typeContainer.
  ///
  /// In en, this message translates to:
  /// **'Container (LXC)'**
  String get typeContainer;

  /// No description provided for @typeToConfirm.
  ///
  /// In en, this message translates to:
  /// **'Type {value} to confirm'**
  String typeToConfirm(String value);

  /// No description provided for @typeVm.
  ///
  /// In en, this message translates to:
  /// **'Virtual machine (QEMU)'**
  String get typeVm;

  /// No description provided for @uefiHint.
  ///
  /// In en, this message translates to:
  /// **'Modern firmware; adds an EFI disk'**
  String get uefiHint;

  /// No description provided for @uniqueMac.
  ///
  /// In en, this message translates to:
  /// **'New MAC addresses'**
  String get uniqueMac;

  /// No description provided for @uniqueMacHint.
  ///
  /// In en, this message translates to:
  /// **'Avoids conflicts if the original keeps running'**
  String get uniqueMacHint;

  /// No description provided for @unprivileged.
  ///
  /// In en, this message translates to:
  /// **'Unprivileged'**
  String get unprivileged;

  /// No description provided for @unprivilegedContainer.
  ///
  /// In en, this message translates to:
  /// **'Unprivileged container'**
  String get unprivilegedContainer;

  /// No description provided for @unprivilegedHint.
  ///
  /// In en, this message translates to:
  /// **'Recommended: root in the container is not root on the host'**
  String get unprivilegedHint;

  /// No description provided for @updatedMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'Updated {minutes} min ago'**
  String updatedMinutesAgo(int minutes);

  /// No description provided for @updatedSecondsAgo.
  ///
  /// In en, this message translates to:
  /// **'Updated {seconds} s ago'**
  String updatedSecondsAgo(int seconds);

  /// No description provided for @updatesAndroidOnly.
  ///
  /// In en, this message translates to:
  /// **'Updates can only be installed in the Android app.'**
  String get updatesAndroidOnly;

  /// No description provided for @updatesAutoHint.
  ///
  /// In en, this message translates to:
  /// **'At most once a day when the app starts. Off by default.'**
  String get updatesAutoHint;

  /// No description provided for @updatesAutoTitle.
  ///
  /// In en, this message translates to:
  /// **'Check automatically'**
  String get updatesAutoTitle;

  /// No description provided for @updatesAvailable.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is available'**
  String updatesAvailable(String version);

  /// No description provided for @updatesAvailableShort.
  ///
  /// In en, this message translates to:
  /// **'{version} available'**
  String updatesAvailableShort(String version);

  /// No description provided for @updatesBuild.
  ///
  /// In en, this message translates to:
  /// **'Build {code}'**
  String updatesBuild(String code);

  /// No description provided for @updatesCertificate.
  ///
  /// In en, this message translates to:
  /// **'Signing certificate'**
  String get updatesCertificate;

  /// No description provided for @updatesCheckNow.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get updatesCheckNow;

  /// No description provided for @updatesCheckPackage.
  ///
  /// In en, this message translates to:
  /// **'Same app ID'**
  String get updatesCheckPackage;

  /// No description provided for @updatesCheckSha.
  ///
  /// In en, this message translates to:
  /// **'SHA-256 matches the published checksum'**
  String get updatesCheckSha;

  /// No description provided for @updatesCheckSignature.
  ///
  /// In en, this message translates to:
  /// **'Signed with the installed certificate'**
  String get updatesCheckSignature;

  /// No description provided for @updatesCheckVersion.
  ///
  /// In en, this message translates to:
  /// **'Newer build (versionCode)'**
  String get updatesCheckVersion;

  /// No description provided for @updatesChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get updatesChecking;

  /// No description provided for @updatesChecksTitle.
  ///
  /// In en, this message translates to:
  /// **'Checks before installing'**
  String get updatesChecksTitle;

  /// No description provided for @updatesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 update} other{{count} updates}}'**
  String updatesCount(int count);

  /// No description provided for @updatesDownload.
  ///
  /// In en, this message translates to:
  /// **'Download and verify ({size})'**
  String updatesDownload(String size);

  /// No description provided for @updatesDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'The download failed. Try again.'**
  String get updatesDownloadFailed;

  /// No description provided for @updatesDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading…'**
  String get updatesDownloading;

  /// No description provided for @updatesFailed.
  ///
  /// In en, this message translates to:
  /// **'The update check failed. Check the connection and try again.'**
  String get updatesFailed;

  /// No description provided for @updatesInstall.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get updatesInstall;

  /// No description provided for @updatesInstallFailed.
  ///
  /// In en, this message translates to:
  /// **'The system installer could not be opened.'**
  String get updatesInstallFailed;

  /// No description provided for @updatesInstallHint.
  ///
  /// In en, this message translates to:
  /// **'Android asks for confirmation. Servers and settings stay.'**
  String get updatesInstallHint;

  /// No description provided for @updatesInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get updatesInstalled;

  /// No description provided for @updatesIntro.
  ///
  /// In en, this message translates to:
  /// **'The update check asks GitHub for the latest release, without an account or token. GitHub sees your IP address, as with any website; nothing else is sent.'**
  String get updatesIntro;

  /// No description provided for @updatesLastChecked.
  ///
  /// In en, this message translates to:
  /// **'Last checked: {time}'**
  String updatesLastChecked(String time);

  /// No description provided for @updatesNeedsPermission.
  ///
  /// In en, this message translates to:
  /// **'Allow GATGET Node to install apps in the Android settings, then tap Install again.'**
  String get updatesNeedsPermission;

  /// No description provided for @updatesNoApk.
  ///
  /// In en, this message translates to:
  /// **'This release contains no APK.'**
  String get updatesNoApk;

  /// No description provided for @updatesNoPublicRelease.
  ///
  /// In en, this message translates to:
  /// **'No public release found. While the repository is private, the app cannot see releases without credentials, and it never stores any. Install test builds manually for now.'**
  String get updatesNoPublicRelease;

  /// No description provided for @updatesOpenRelease.
  ///
  /// In en, this message translates to:
  /// **'Open release page'**
  String get updatesOpenRelease;

  /// No description provided for @updatesRateLimited.
  ///
  /// In en, this message translates to:
  /// **'GitHub\'s limit for anonymous requests is reached. Try again in an hour.'**
  String get updatesRateLimited;

  /// No description provided for @updatesRejected.
  ///
  /// In en, this message translates to:
  /// **'This APK is not offered for installation.'**
  String get updatesRejected;

  /// No description provided for @updatesSignatureMismatch.
  ///
  /// In en, this message translates to:
  /// **'The APK is signed with a different certificate than the installed app. Android would only install it after uninstalling the app, which deletes your servers and settings.'**
  String get updatesSignatureMismatch;

  /// No description provided for @updatesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Look for a new version on GitHub'**
  String get updatesSubtitle;

  /// No description provided for @updatesUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Android cannot read the APK or its signature.'**
  String get updatesUnreadable;

  /// No description provided for @updatesUpToDate.
  ///
  /// In en, this message translates to:
  /// **'GATGET Node is up to date.'**
  String get updatesUpToDate;

  /// No description provided for @updatesVerified.
  ///
  /// In en, this message translates to:
  /// **'All checks passed.'**
  String get updatesVerified;

  /// No description provided for @updatesVerifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying…'**
  String get updatesVerifying;

  /// No description provided for @uptime.
  ///
  /// In en, this message translates to:
  /// **'Uptime'**
  String get uptime;

  /// No description provided for @uptimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Uptime {uptime}'**
  String uptimeLabel(String uptime);

  /// No description provided for @usedOf.
  ///
  /// In en, this message translates to:
  /// **'{used} of {total} used'**
  String usedOf(String used, String total);

  /// No description provided for @usernameHelper.
  ///
  /// In en, this message translates to:
  /// **'Including realm, e.g. root@pam or admin@pve'**
  String get usernameHelper;

  /// No description provided for @usernameLabel.
  ///
  /// In en, this message translates to:
  /// **'User name'**
  String get usernameLabel;

  /// No description provided for @usernameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter the user name'**
  String get usernameRequired;

  /// No description provided for @vChecksum.
  ///
  /// In en, this message translates to:
  /// **'Checksum does not match the selected algorithm'**
  String get vChecksum;

  /// No description provided for @vCidr.
  ///
  /// In en, this message translates to:
  /// **'Use address/prefix, e.g. 192.168.1.20/24'**
  String get vCidr;

  /// No description provided for @vFileName.
  ///
  /// In en, this message translates to:
  /// **'Invalid file name or extension'**
  String get vFileName;

  /// No description provided for @vHostname.
  ///
  /// In en, this message translates to:
  /// **'Letters, digits and hyphens only; no hyphen at the start or end'**
  String get vHostname;

  /// No description provided for @vHttpsOnly.
  ///
  /// In en, this message translates to:
  /// **'Only HTTPS URLs are allowed'**
  String get vHttpsOnly;

  /// No description provided for @vIp.
  ///
  /// In en, this message translates to:
  /// **'Not a valid IP address'**
  String get vIp;

  /// No description provided for @vNewline.
  ///
  /// In en, this message translates to:
  /// **'Line breaks are not allowed'**
  String get vNewline;

  /// No description provided for @vOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Value out of range'**
  String get vOutOfRange;

  /// No description provided for @vPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get vPasswordMismatch;

  /// No description provided for @vPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'At least {min} characters'**
  String vPasswordShort(int min);

  /// No description provided for @vRange.
  ///
  /// In en, this message translates to:
  /// **'Allowed: {min} – {max}'**
  String vRange(int min, int max);

  /// No description provided for @vRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get vRequired;

  /// No description provided for @vSnapshotName.
  ///
  /// In en, this message translates to:
  /// **'Start with a letter; letters, digits, - and _ only'**
  String get vSnapshotName;

  /// No description provided for @vSshKey.
  ///
  /// In en, this message translates to:
  /// **'Not a valid SSH public key (one per line)'**
  String get vSshKey;

  /// No description provided for @vTooLong.
  ///
  /// In en, this message translates to:
  /// **'Too long'**
  String get vTooLong;

  /// No description provided for @vUrl.
  ///
  /// In en, this message translates to:
  /// **'Not a valid URL'**
  String get vUrl;

  /// No description provided for @vUserName.
  ///
  /// In en, this message translates to:
  /// **'No spaces, control characters or @'**
  String get vUserName;

  /// No description provided for @vVmidTaken.
  ///
  /// In en, this message translates to:
  /// **'This ID is already in use'**
  String get vVmidTaken;

  /// No description provided for @verified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get verified;

  /// No description provided for @verifyFailed.
  ///
  /// In en, this message translates to:
  /// **'Verification failed'**
  String get verifyFailed;

  /// No description provided for @verifyNone.
  ///
  /// In en, this message translates to:
  /// **'Not verified'**
  String get verifyNone;

  /// No description provided for @verifyNotSupported.
  ///
  /// In en, this message translates to:
  /// **'Archive present'**
  String get verifyNotSupported;

  /// No description provided for @vlanAware.
  ///
  /// In en, this message translates to:
  /// **'VLAN aware'**
  String get vlanAware;

  /// No description provided for @vlanTag.
  ///
  /// In en, this message translates to:
  /// **'VLAN tag (optional)'**
  String get vlanTag;

  /// No description provided for @vlanTagHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty for untagged traffic'**
  String get vlanTagHint;

  /// No description provided for @vmConsoleDemo.
  ///
  /// In en, this message translates to:
  /// **'The graphical VM console is not available in the demo.'**
  String get vmConsoleDemo;

  /// No description provided for @vmCreated.
  ///
  /// In en, this message translates to:
  /// **'VM {name} created'**
  String vmCreated(String name);

  /// No description provided for @vmDefaultsHint.
  ///
  /// In en, this message translates to:
  /// **'CPU type x86-64-v2-AES and VirtIO SCSI single are used, as in the Proxmox web interface.'**
  String get vmDefaultsHint;

  /// No description provided for @vmDiskHint.
  ///
  /// In en, this message translates to:
  /// **'Bus: {bus}'**
  String vmDiskHint(String bus);

  /// No description provided for @vmHotplugHint.
  ///
  /// In en, this message translates to:
  /// **'For running VMs, CPU and memory changes need hotplug support; otherwise they apply after the next restart.'**
  String get vmHotplugHint;

  /// No description provided for @vmNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. win11-test'**
  String get vmNameHint;

  /// No description provided for @vmNetworkHint.
  ///
  /// In en, this message translates to:
  /// **'The VM configures its IP address itself (DHCP or inside the guest).'**
  String get vmNetworkHint;

  /// No description provided for @vmSnapshotHint.
  ///
  /// In en, this message translates to:
  /// **'Snapshots need qcow2 disks or storage with snapshot support. Snapshots do not replace backups.'**
  String get vmSnapshotHint;

  /// No description provided for @vmid.
  ///
  /// In en, this message translates to:
  /// **'ID (VMID)'**
  String get vmid;

  /// No description provided for @vmidHint.
  ///
  /// In en, this message translates to:
  /// **'Suggested by the server; must be unique in the cluster'**
  String get vmidHint;

  /// No description provided for @vncConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting to {name} …'**
  String vncConnecting(String name);

  /// No description provided for @vncCtrlAltDel.
  ///
  /// In en, this message translates to:
  /// **'Send Ctrl+Alt+Del'**
  String get vncCtrlAltDel;

  /// No description provided for @vncEnded.
  ///
  /// In en, this message translates to:
  /// **'The console was closed'**
  String get vncEnded;

  /// No description provided for @vncHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap to click, hold for a right click, hold and move to drag. Use two fingers to zoom.'**
  String get vncHelp;

  /// No description provided for @vncKeyboard.
  ///
  /// In en, this message translates to:
  /// **'Keyboard'**
  String get vncKeyboard;

  /// No description provided for @vncLayout.
  ///
  /// In en, this message translates to:
  /// **'Keyboard layout in the VM'**
  String get vncLayout;

  /// No description provided for @vncLayoutDe.
  ///
  /// In en, this message translates to:
  /// **'German'**
  String get vncLayoutDe;

  /// No description provided for @vncLayoutFr.
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get vncLayoutFr;

  /// No description provided for @vncLayoutUs.
  ///
  /// In en, this message translates to:
  /// **'English (US)'**
  String get vncLayoutUs;

  /// No description provided for @vncPaste.
  ///
  /// In en, this message translates to:
  /// **'Type clipboard'**
  String get vncPaste;

  /// No description provided for @vncPasteDo.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get vncPasteDo;

  /// No description provided for @vncPasteEmpty.
  ///
  /// In en, this message translates to:
  /// **'The clipboard contains no text.'**
  String get vncPasteEmpty;

  /// No description provided for @vncPasteEnters.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Enter (⏎) is pressed once. In a console this runs commands.} other{Enter (⏎) is pressed {count} times. In a console this runs commands.}}'**
  String vncPasteEnters(int count);

  /// No description provided for @vncPasteMissing.
  ///
  /// In en, this message translates to:
  /// **'Not on the chosen keyboard, will be left out: {chars}'**
  String vncPasteMissing(String chars);

  /// No description provided for @vncPasteTitle.
  ///
  /// In en, this message translates to:
  /// **'Type this into the VM?'**
  String get vncPasteTitle;

  /// No description provided for @vncPasteTooLong.
  ///
  /// In en, this message translates to:
  /// **'The text is too long. At most {max} characters can be typed.'**
  String vncPasteTooLong(int max);

  /// No description provided for @vncScreen.
  ///
  /// In en, this message translates to:
  /// **'Screen of {name}'**
  String vncScreen(String name);

  /// No description provided for @vncSkipped.
  ///
  /// In en, this message translates to:
  /// **'Some characters do not exist on the chosen keyboard and were left out.'**
  String get vncSkipped;

  /// No description provided for @vpnAdd.
  ///
  /// In en, this message translates to:
  /// **'Add VPN profile'**
  String get vpnAdd;

  /// No description provided for @vpnAddFile.
  ///
  /// In en, this message translates to:
  /// **'Import from file or archive'**
  String get vpnAddFile;

  /// No description provided for @vpnAddFileHint.
  ///
  /// In en, this message translates to:
  /// **'Configuration (.conf) or ZIP'**
  String get vpnAddFileHint;

  /// No description provided for @vpnAddManual.
  ///
  /// In en, this message translates to:
  /// **'Create manually'**
  String get vpnAddManual;

  /// No description provided for @vpnAddManualHint.
  ///
  /// In en, this message translates to:
  /// **'With your own keys'**
  String get vpnAddManualHint;

  /// No description provided for @vpnAddPeer.
  ///
  /// In en, this message translates to:
  /// **'Add another peer'**
  String get vpnAddPeer;

  /// No description provided for @vpnAddQr.
  ///
  /// In en, this message translates to:
  /// **'Scan QR code'**
  String get vpnAddQr;

  /// No description provided for @vpnAddQrHint.
  ///
  /// In en, this message translates to:
  /// **'For example from your FRITZ!Box'**
  String get vpnAddQrHint;

  /// No description provided for @vpnAddresses.
  ///
  /// In en, this message translates to:
  /// **'Addresses'**
  String get vpnAddresses;

  /// No description provided for @vpnAddressesHint.
  ///
  /// In en, this message translates to:
  /// **'Address of this device in the VPN. Separate several with commas.'**
  String get vpnAddressesHint;

  /// No description provided for @vpnAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get vpnAdvanced;

  /// No description provided for @vpnAllTraffic.
  ///
  /// In en, this message translates to:
  /// **'All traffic of GATGET Node goes through this VPN.'**
  String get vpnAllTraffic;

  /// No description provided for @vpnAllow.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get vpnAllow;

  /// No description provided for @vpnAllowedIps.
  ///
  /// In en, this message translates to:
  /// **'Networks behind it'**
  String get vpnAllowedIps;

  /// No description provided for @vpnAllowedIpsHint.
  ///
  /// In en, this message translates to:
  /// **'Only these go through the VPN, for example 192.168.178.0/24.'**
  String get vpnAllowedIpsHint;

  /// No description provided for @vpnAssignFirst.
  ///
  /// In en, this message translates to:
  /// **'Assign a server first.'**
  String get vpnAssignFirst;

  /// No description provided for @vpnAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get vpnAuto;

  /// No description provided for @vpnAutoFor.
  ///
  /// In en, this message translates to:
  /// **'Automatic for {name}'**
  String vpnAutoFor(String name);

  /// No description provided for @vpnAutoHint.
  ///
  /// In en, this message translates to:
  /// **'Connects only when your server cannot be reached otherwise, and disconnects at home.'**
  String get vpnAutoHint;

  /// No description provided for @vpnAutomaticValue.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get vpnAutomaticValue;

  /// No description provided for @vpnByHandHint.
  ///
  /// In en, this message translates to:
  /// **'Without a Proxmox server you connect by hand. All connections of the app then go through the VPN.'**
  String get vpnByHandHint;

  /// No description provided for @vpnChoose.
  ///
  /// In en, this message translates to:
  /// **'Which connection?'**
  String get vpnChoose;

  /// No description provided for @vpnConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get vpnConnect;

  /// No description provided for @vpnConsentNote.
  ///
  /// In en, this message translates to:
  /// **'Android asks once whether GATGET Node may set up a VPN connection. It is used only for the way to your servers.'**
  String get vpnConsentNote;

  /// No description provided for @vpnDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The profile and its keys are removed from this device. The connection in your router stays; remove it there as well if you no longer need it.'**
  String get vpnDeleteBody;

  /// No description provided for @vpnDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String vpnDeleteTitle(String name);

  /// No description provided for @vpnDenied.
  ///
  /// In en, this message translates to:
  /// **'Android did not allow the VPN. If another app is set to “Always-on VPN”, turn that off in the VPN settings first.'**
  String get vpnDenied;

  /// No description provided for @vpnDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get vpnDisconnect;

  /// No description provided for @vpnDns.
  ///
  /// In en, this message translates to:
  /// **'DNS servers'**
  String get vpnDns;

  /// No description provided for @vpnEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit VPN profile'**
  String get vpnEditTitle;

  /// No description provided for @vpnEmptyText.
  ///
  /// In en, this message translates to:
  /// **'Add the WireGuard connection of your router. When your server cannot be reached directly, GATGET Node then connects on its own.'**
  String get vpnEmptyText;

  /// No description provided for @vpnEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your home network, on the go'**
  String get vpnEmptyTitle;

  /// No description provided for @vpnEndpoint.
  ///
  /// In en, this message translates to:
  /// **'VPN server'**
  String get vpnEndpoint;

  /// No description provided for @vpnEndpointField.
  ///
  /// In en, this message translates to:
  /// **'Address and port'**
  String get vpnEndpointField;

  /// No description provided for @vpnErAddress.
  ///
  /// In en, this message translates to:
  /// **'The address of this device is missing or not valid.'**
  String get vpnErAddress;

  /// No description provided for @vpnErAllowedIps.
  ///
  /// In en, this message translates to:
  /// **'Enter networks such as 192.168.178.0/24.'**
  String get vpnErAllowedIps;

  /// No description provided for @vpnErCameraDenied.
  ///
  /// In en, this message translates to:
  /// **'GATGET Node may not use the camera. Allow it in the app settings, or import a file.'**
  String get vpnErCameraDenied;

  /// No description provided for @vpnErDamaged.
  ///
  /// In en, this message translates to:
  /// **'The archive is damaged.'**
  String get vpnErDamaged;

  /// No description provided for @vpnErDns.
  ///
  /// In en, this message translates to:
  /// **'A DNS server is not valid.'**
  String get vpnErDns;

  /// No description provided for @vpnErDuplicate.
  ///
  /// In en, this message translates to:
  /// **'The same public key occurs twice.'**
  String get vpnErDuplicate;

  /// No description provided for @vpnErEmpty.
  ///
  /// In en, this message translates to:
  /// **'There is no WireGuard configuration in this archive.'**
  String get vpnErEmpty;

  /// No description provided for @vpnErEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Enter an address with port, for example home.example.net:51820.'**
  String get vpnErEndpoint;

  /// No description provided for @vpnErLine.
  ///
  /// In en, this message translates to:
  /// **'{message} (line {line})'**
  String vpnErLine(String message, int line);

  /// No description provided for @vpnErNoCamera.
  ///
  /// In en, this message translates to:
  /// **'This device has no usable camera.'**
  String get vpnErNoCamera;

  /// No description provided for @vpnErNoPeer.
  ///
  /// In en, this message translates to:
  /// **'The VPN server with address and networks is missing.'**
  String get vpnErNoPeer;

  /// No description provided for @vpnErNotConfig.
  ///
  /// In en, this message translates to:
  /// **'This is not a WireGuard configuration.'**
  String get vpnErNotConfig;

  /// No description provided for @vpnErNumber.
  ///
  /// In en, this message translates to:
  /// **'A number is out of range.'**
  String get vpnErNumber;

  /// No description provided for @vpnErOwnKey.
  ///
  /// In en, this message translates to:
  /// **'The key of the VPN server is the one of this device. Enter the public key of the router.'**
  String get vpnErOwnKey;

  /// No description provided for @vpnErPrivateKey.
  ///
  /// In en, this message translates to:
  /// **'The private key is missing or not valid.'**
  String get vpnErPrivateKey;

  /// No description provided for @vpnErPsk.
  ///
  /// In en, this message translates to:
  /// **'The preshared key is not valid.'**
  String get vpnErPsk;

  /// No description provided for @vpnErPublicKey.
  ///
  /// In en, this message translates to:
  /// **'The public key is missing or not valid.'**
  String get vpnErPublicKey;

  /// No description provided for @vpnErSyntax.
  ///
  /// In en, this message translates to:
  /// **'A line is not understood.'**
  String get vpnErSyntax;

  /// No description provided for @vpnErTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The file is too large.'**
  String get vpnErTooLarge;

  /// No description provided for @vpnErUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The file could not be read.'**
  String get vpnErUnreadable;

  /// No description provided for @vpnErUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This archive is encrypted or of an unknown type.'**
  String get vpnErUnsupported;

  /// No description provided for @vpnForServers.
  ///
  /// In en, this message translates to:
  /// **'For these servers'**
  String get vpnForServers;

  /// No description provided for @vpnForServersHint.
  ///
  /// In en, this message translates to:
  /// **'Each server uses one VPN profile.'**
  String get vpnForServersHint;

  /// No description provided for @vpnGenerate.
  ///
  /// In en, this message translates to:
  /// **'Generate new key'**
  String get vpnGenerate;

  /// No description provided for @vpnGuide.
  ///
  /// In en, this message translates to:
  /// **'FRITZ!Box guide'**
  String get vpnGuide;

  /// No description provided for @vpnGuide1.
  ///
  /// In en, this message translates to:
  /// **'On a computer, open fritz.box and check under Internet > MyFRITZ! Account that the FRITZ!Box can be reached from the internet.'**
  String get vpnGuide1;

  /// No description provided for @vpnGuide2.
  ///
  /// In en, this message translates to:
  /// **'Open Internet > Permit Access > VPN (WireGuard) and choose Add Connection.'**
  String get vpnGuide2;

  /// No description provided for @vpnGuide3.
  ///
  /// In en, this message translates to:
  /// **'Choose Connect a single device, enter a name such as “GATGET Node”, and confirm.'**
  String get vpnGuide3;

  /// No description provided for @vpnGuide4.
  ///
  /// In en, this message translates to:
  /// **'The FRITZ!Box shows a QR code. Scan it here. Use this connection on this device only.'**
  String get vpnGuide4;

  /// No description provided for @vpnHandshake.
  ///
  /// In en, this message translates to:
  /// **'Last handshake'**
  String get vpnHandshake;

  /// No description provided for @vpnHomeOnly.
  ///
  /// In en, this message translates to:
  /// **'Only the home network'**
  String get vpnHomeOnly;

  /// No description provided for @vpnHomeOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Everything else stays outside the VPN. Recommended.'**
  String get vpnHomeOnlyHint;

  /// No description provided for @vpnHowKeys.
  ///
  /// In en, this message translates to:
  /// **'Your keys stay encrypted on this device.'**
  String get vpnHowKeys;

  /// No description provided for @vpnHowOne.
  ///
  /// In en, this message translates to:
  /// **'Android runs one VPN at a time. GATGET Node never disconnects another one unasked. While it is active, the built-in VPN waits.'**
  String get vpnHowOne;

  /// No description provided for @vpnHowOnlyApp.
  ///
  /// In en, this message translates to:
  /// **'Only GATGET Node uses this VPN. Browser and other apps are not affected.'**
  String get vpnHowOnlyApp;

  /// No description provided for @vpnHowTitle.
  ///
  /// In en, this message translates to:
  /// **'Good to know'**
  String get vpnHowTitle;

  /// No description provided for @vpnIgnored.
  ///
  /// In en, this message translates to:
  /// **'Not used here: {names}'**
  String vpnIgnored(String names);

  /// No description provided for @vpnImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up VPN'**
  String get vpnImportTitle;

  /// No description provided for @vpnKeepSecret.
  ///
  /// In en, this message translates to:
  /// **'Stored. Leave empty to keep it.'**
  String get vpnKeepSecret;

  /// No description provided for @vpnKeepalive.
  ///
  /// In en, this message translates to:
  /// **'Persistent keepalive (seconds)'**
  String get vpnKeepalive;

  /// No description provided for @vpnListenPort.
  ///
  /// In en, this message translates to:
  /// **'Listen port'**
  String get vpnListenPort;

  /// No description provided for @vpnMtu.
  ///
  /// In en, this message translates to:
  /// **'MTU'**
  String get vpnMtu;

  /// No description provided for @vpnName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get vpnName;

  /// No description provided for @vpnNetworks.
  ///
  /// In en, this message translates to:
  /// **'Networks'**
  String get vpnNetworks;

  /// No description provided for @vpnNoServer.
  ///
  /// In en, this message translates to:
  /// **'No server assigned'**
  String get vpnNoServer;

  /// No description provided for @vpnNoServersYet.
  ///
  /// In en, this message translates to:
  /// **'You have no server yet. Assign the VPN when you add one.'**
  String get vpnNoServersYet;

  /// No description provided for @vpnNotCovered.
  ///
  /// In en, this message translates to:
  /// **'{address} is not in the networks of this VPN. The server cannot be reached this way.'**
  String vpnNotCovered(String address);

  /// No description provided for @vpnOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'VPN settings'**
  String get vpnOpenSettings;

  /// No description provided for @vpnPeer.
  ///
  /// In en, this message translates to:
  /// **'VPN server (peer)'**
  String get vpnPeer;

  /// No description provided for @vpnPrAutoOff.
  ///
  /// In en, this message translates to:
  /// **'VPN is not connected'**
  String get vpnPrAutoOff;

  /// No description provided for @vpnPrAutoOffHint.
  ///
  /// In en, this message translates to:
  /// **'The server cannot be reached directly, and the automatic connection is off.'**
  String get vpnPrAutoOffHint;

  /// No description provided for @vpnPrBehind.
  ///
  /// In en, this message translates to:
  /// **'VPN is up, server does not answer'**
  String get vpnPrBehind;

  /// No description provided for @vpnPrBehindHint.
  ///
  /// In en, this message translates to:
  /// **'Check that the server is running, and that its address belongs to the networks of the VPN profile.'**
  String get vpnPrBehindHint;

  /// No description provided for @vpnPrConfig.
  ///
  /// In en, this message translates to:
  /// **'VPN profile is not valid'**
  String get vpnPrConfig;

  /// No description provided for @vpnPrConfigHint.
  ///
  /// In en, this message translates to:
  /// **'Check the WireGuard settings of the profile.'**
  String get vpnPrConfigHint;

  /// No description provided for @vpnPrConsent.
  ///
  /// In en, this message translates to:
  /// **'Android needs your approval'**
  String get vpnPrConsent;

  /// No description provided for @vpnPrConsentHint.
  ///
  /// In en, this message translates to:
  /// **'GATGET Node may not set up a VPN at the moment. Android asks again after another VPN app was in use.'**
  String get vpnPrConsentHint;

  /// No description provided for @vpnPrDisplaced.
  ///
  /// In en, this message translates to:
  /// **'Another VPN took over'**
  String get vpnPrDisplaced;

  /// No description provided for @vpnPrDns.
  ///
  /// In en, this message translates to:
  /// **'VPN server not found'**
  String get vpnPrDns;

  /// No description provided for @vpnPrDnsHint.
  ///
  /// In en, this message translates to:
  /// **'The address of your router does not resolve. Check its dynamic DNS, for example MyFRITZ!.'**
  String get vpnPrDnsHint;

  /// No description provided for @vpnPrForeign.
  ///
  /// In en, this message translates to:
  /// **'Another device has this address'**
  String get vpnPrForeign;

  /// No description provided for @vpnPrForeignHint.
  ///
  /// In en, this message translates to:
  /// **'What answers here does not have the certificate of your server. Nothing was sent to it.'**
  String get vpnPrForeignHint;

  /// No description provided for @vpnPrHandshake.
  ///
  /// In en, this message translates to:
  /// **'VPN server does not answer'**
  String get vpnPrHandshake;

  /// No description provided for @vpnPrHandshakeHint.
  ///
  /// In en, this message translates to:
  /// **'Your router may be offline, or this network blocks WireGuard. Also check that the connection still exists in the router.'**
  String get vpnPrHandshakeHint;

  /// No description provided for @vpnPrKeys.
  ///
  /// In en, this message translates to:
  /// **'VPN keys are missing'**
  String get vpnPrKeys;

  /// No description provided for @vpnPrKeysHint.
  ///
  /// In en, this message translates to:
  /// **'Android no longer has the keys of this profile. Import it again or enter them in the profile.'**
  String get vpnPrKeysHint;

  /// No description provided for @vpnPrOffline.
  ///
  /// In en, this message translates to:
  /// **'No network'**
  String get vpnPrOffline;

  /// No description provided for @vpnPrOfflineHint.
  ///
  /// In en, this message translates to:
  /// **'This device is offline. GATGET Node connects again as soon as there is a network.'**
  String get vpnPrOfflineHint;

  /// No description provided for @vpnPrOther.
  ///
  /// In en, this message translates to:
  /// **'Another VPN is active'**
  String get vpnPrOther;

  /// No description provided for @vpnPrOtherHint.
  ///
  /// In en, this message translates to:
  /// **'Your Proxmox server cannot be reached through that connection. Turn off the other VPN so that GATGET Node can connect to your home network.'**
  String get vpnPrOtherHint;

  /// No description provided for @vpnPrOtherPlainHint.
  ///
  /// In en, this message translates to:
  /// **'Your Proxmox server cannot be reached through that connection. Check the other VPN or turn it off.'**
  String get vpnPrOtherPlainHint;

  /// No description provided for @vpnPrPaused.
  ///
  /// In en, this message translates to:
  /// **'VPN is disconnected'**
  String get vpnPrPaused;

  /// No description provided for @vpnPrPausedHint.
  ///
  /// In en, this message translates to:
  /// **'You disconnected it. It stays off until you connect again.'**
  String get vpnPrPausedHint;

  /// No description provided for @vpnPrService.
  ///
  /// In en, this message translates to:
  /// **'VPN could not start'**
  String get vpnPrService;

  /// No description provided for @vpnPrServiceHint.
  ///
  /// In en, this message translates to:
  /// **'Android did not start the VPN service. Try again.'**
  String get vpnPrServiceHint;

  /// No description provided for @vpnPrUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Server not reachable'**
  String get vpnPrUnreachable;

  /// No description provided for @vpnPrUnreachableHint.
  ///
  /// In en, this message translates to:
  /// **'The server does not answer in your home network. Check that it is running.'**
  String get vpnPrUnreachableHint;

  /// No description provided for @vpnPrivateKey.
  ///
  /// In en, this message translates to:
  /// **'Private key'**
  String get vpnPrivateKey;

  /// No description provided for @vpnProfile.
  ///
  /// In en, this message translates to:
  /// **'VPN profile'**
  String get vpnProfile;

  /// No description provided for @vpnPsk.
  ///
  /// In en, this message translates to:
  /// **'Preshared key'**
  String get vpnPsk;

  /// No description provided for @vpnPublicKey.
  ///
  /// In en, this message translates to:
  /// **'Public key'**
  String get vpnPublicKey;

  /// No description provided for @vpnPublicKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Enter this one in your router.'**
  String get vpnPublicKeyHint;

  /// No description provided for @vpnQrPrompt.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the QR code of the WireGuard connection'**
  String get vpnQrPrompt;

  /// No description provided for @vpnRemoteAccess.
  ///
  /// In en, this message translates to:
  /// **'Remote access'**
  String get vpnRemoteAccess;

  /// No description provided for @vpnRemoteNone.
  ///
  /// In en, this message translates to:
  /// **'Not set up'**
  String get vpnRemoteNone;

  /// No description provided for @vpnRemovePeer.
  ///
  /// In en, this message translates to:
  /// **'Remove peer'**
  String get vpnRemovePeer;

  /// No description provided for @vpnRemovePsk.
  ///
  /// In en, this message translates to:
  /// **'Remove the stored key'**
  String get vpnRemovePsk;

  /// No description provided for @vpnReplaceBody.
  ///
  /// In en, this message translates to:
  /// **'Android runs one VPN at a time. If you connect now, the VPN of the other app ends, and all apps lose it.'**
  String get vpnReplaceBody;

  /// No description provided for @vpnReplaceDo.
  ///
  /// In en, this message translates to:
  /// **'Disconnect it and connect'**
  String get vpnReplaceDo;

  /// No description provided for @vpnReplaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Disconnect the other VPN?'**
  String get vpnReplaceTitle;

  /// No description provided for @vpnSaveTest.
  ///
  /// In en, this message translates to:
  /// **'Save and test'**
  String get vpnSaveTest;

  /// No description provided for @vpnSaved.
  ///
  /// In en, this message translates to:
  /// **'VPN profile saved'**
  String get vpnSaved;

  /// No description provided for @vpnServerUses.
  ///
  /// In en, this message translates to:
  /// **'Currently uses {name}'**
  String vpnServerUses(String name);

  /// No description provided for @vpnSetUp.
  ///
  /// In en, this message translates to:
  /// **'Set up remote access'**
  String get vpnSetUp;

  /// No description provided for @vpnShareKeyNote.
  ///
  /// In en, this message translates to:
  /// **'Keep the file or QR code safe: it contains the key to your network. Do not use it on a second device.'**
  String get vpnShareKeyNote;

  /// No description provided for @vpnStBlocked.
  ///
  /// In en, this message translates to:
  /// **'Limited by another VPN'**
  String get vpnStBlocked;

  /// No description provided for @vpnStDirect.
  ///
  /// In en, this message translates to:
  /// **'Connected directly'**
  String get vpnStDirect;

  /// No description provided for @vpnStLocal.
  ///
  /// In en, this message translates to:
  /// **'Connected locally'**
  String get vpnStLocal;

  /// No description provided for @vpnStOff.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get vpnStOff;

  /// No description provided for @vpnStOther.
  ///
  /// In en, this message translates to:
  /// **'Connected via existing VPN'**
  String get vpnStOther;

  /// No description provided for @vpnStReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get vpnStReady;

  /// No description provided for @vpnStStarting.
  ///
  /// In en, this message translates to:
  /// **'VPN is connecting'**
  String get vpnStStarting;

  /// No description provided for @vpnStTunnel.
  ///
  /// In en, this message translates to:
  /// **'VPN connected'**
  String get vpnStTunnel;

  /// No description provided for @vpnStUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Not reachable'**
  String get vpnStUnreachable;

  /// No description provided for @vpnStrayDns.
  ///
  /// In en, this message translates to:
  /// **'The DNS server {address} is not in the networks of this VPN. Names may not be found.'**
  String vpnStrayDns(String address);

  /// No description provided for @vpnSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reach your home network from anywhere'**
  String get vpnSubtitle;

  /// No description provided for @vpnSwitches.
  ///
  /// In en, this message translates to:
  /// **'Switches to {name}'**
  String vpnSwitches(String name);

  /// No description provided for @vpnTest.
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get vpnTest;

  /// No description provided for @vpnTestAtHome.
  ///
  /// In en, this message translates to:
  /// **'At home this test can fail although all is well: some routers do not answer from the inside. Turn off Wi-Fi and test over mobile data.'**
  String get vpnTestAtHome;

  /// No description provided for @vpnTestOk.
  ///
  /// In en, this message translates to:
  /// **'It works'**
  String get vpnTestOk;

  /// No description provided for @vpnTestOkHint.
  ///
  /// In en, this message translates to:
  /// **'{name} was reached through the VPN and identified by its certificate.'**
  String vpnTestOkHint(String name);

  /// No description provided for @vpnTesting.
  ///
  /// In en, this message translates to:
  /// **'Testing the connection …'**
  String get vpnTesting;

  /// No description provided for @vpnThisDevice.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get vpnThisDevice;

  /// No description provided for @vpnTitle.
  ///
  /// In en, this message translates to:
  /// **'Remote access & VPN'**
  String get vpnTitle;

  /// No description provided for @vpnTraffic.
  ///
  /// In en, this message translates to:
  /// **'Received / sent'**
  String get vpnTraffic;

  /// No description provided for @vpnUnsupported.
  ///
  /// In en, this message translates to:
  /// **'The built-in VPN is available on Android only.'**
  String get vpnUnsupported;

  /// No description provided for @vpnUpHint.
  ///
  /// In en, this message translates to:
  /// **'All connections of the app go through the VPN until you disconnect or leave the app for longer.'**
  String get vpnUpHint;

  /// No description provided for @vpnViaProfile.
  ///
  /// In en, this message translates to:
  /// **'Connect via {name}'**
  String vpnViaProfile(String name);

  /// No description provided for @vpnWay.
  ///
  /// In en, this message translates to:
  /// **'Way to the server'**
  String get vpnWay;

  /// No description provided for @vpnWayDirect.
  ///
  /// In en, this message translates to:
  /// **'Direct'**
  String get vpnWayDirect;

  /// No description provided for @vpnWayHint.
  ///
  /// In en, this message translates to:
  /// **'Away from home, the server is reached through a VPN profile.'**
  String get vpnWayHint;

  /// No description provided for @vpnWgSettings.
  ///
  /// In en, this message translates to:
  /// **'WireGuard settings'**
  String get vpnWgSettings;

  /// No description provided for @wearout.
  ///
  /// In en, this message translates to:
  /// **'Wear {value}'**
  String wearout(String value);

  /// No description provided for @welcomeAlone.
  ///
  /// In en, this message translates to:
  /// **'Start without Proxmox'**
  String get welcomeAlone;

  /// No description provided for @welcomeAloneHint.
  ///
  /// In en, this message translates to:
  /// **'You can add Proxmox VE at any time.'**
  String get welcomeAloneHint;

  /// No description provided for @welcomeFeature1.
  ///
  /// In en, this message translates to:
  /// **'Load, instances and backups at a glance – start, stop or open a console with one tap.'**
  String get welcomeFeature1;

  /// No description provided for @welcomeFeature1Title.
  ///
  /// In en, this message translates to:
  /// **'Your homelab in your pocket'**
  String get welcomeFeature1Title;

  /// No description provided for @welcomeFeature2.
  ///
  /// In en, this message translates to:
  /// **'Direct HTTPS connection with certificate pinning. Secrets stay in the secure storage of your device.'**
  String get welcomeFeature2;

  /// No description provided for @welcomeFeature2Title.
  ///
  /// In en, this message translates to:
  /// **'Secure by design'**
  String get welcomeFeature2Title;

  /// No description provided for @welcomeFeature3.
  ///
  /// In en, this message translates to:
  /// **'Free and open source. No account, no cloud, no telemetry, no ads.'**
  String get welcomeFeature3;

  /// No description provided for @welcomeFeature3Title.
  ///
  /// In en, this message translates to:
  /// **'Free & private'**
  String get welcomeFeature3Title;

  /// No description provided for @welcomeFiles.
  ///
  /// In en, this message translates to:
  /// **'Servers, NAS, Nextcloud and folders of this phone in one place: edit, copy and keep in sync.'**
  String get welcomeFiles;

  /// No description provided for @welcomeFilesTitle.
  ///
  /// In en, this message translates to:
  /// **'All your files'**
  String get welcomeFilesTitle;

  /// No description provided for @welcomeProxmox.
  ///
  /// In en, this message translates to:
  /// **'Connect Proxmox VE'**
  String get welcomeProxmox;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Proxmox VE, files and terminal for your home server. Open source.'**
  String get welcomeSubtitle;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to GATGET Node'**
  String get welcomeTitle;

  /// No description provided for @win11NeedsUefi.
  ///
  /// In en, this message translates to:
  /// **'Windows 11 needs UEFI and a TPM; both are added automatically.'**
  String get win11NeedsUefi;

  /// No description provided for @windowsHint.
  ///
  /// In en, this message translates to:
  /// **'Windows needs VirtIO drivers for the default disk and network devices. Proxmox defaults for Windows use emulated devices instead.'**
  String get windowsHint;

  /// No description provided for @withRam.
  ///
  /// In en, this message translates to:
  /// **'with RAM'**
  String get withRam;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @yesterdayAt.
  ///
  /// In en, this message translates to:
  /// **'Yesterday, {time}'**
  String yesterdayAt(String time);

  /// No description provided for @zfsPool.
  ///
  /// In en, this message translates to:
  /// **'ZFS pool'**
  String get zfsPool;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en', 'es', 'fr', 'id', 'pt', 'ru', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'id':
      return AppLocalizationsId();
    case 'pt':
      return AppLocalizationsPt();
    case 'ru':
      return AppLocalizationsRu();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
