import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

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
  static const List<Locale> supportedLocales = <Locale>[Locale('de'), Locale('en')];

  /// No description provided for @aboutTagline.
  ///
  /// In en, this message translates to:
  /// **'Free & open-source Proxmox VE client'**
  String get aboutTagline;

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

  /// No description provided for @allocated.
  ///
  /// In en, this message translates to:
  /// **'{size} allocated'**
  String allocated(String size);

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

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'GATGET Node'**
  String get appTitle;

  /// No description provided for @architecture.
  ///
  /// In en, this message translates to:
  /// **'Architecture'**
  String get architecture;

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

  /// No description provided for @backupDone.
  ///
  /// In en, this message translates to:
  /// **'Backup of {name} completed'**
  String backupDone(String name);

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup failed'**
  String get backupFailed;

  /// No description provided for @backupHint.
  ///
  /// In en, this message translates to:
  /// **'Snapshot mode with zstd compression. The instance keeps running.'**
  String get backupHint;

  /// No description provided for @backupNoStorage.
  ///
  /// In en, this message translates to:
  /// **'No backup storage is available on this node.'**
  String get backupNoStorage;

  /// No description provided for @backupPickGuest.
  ///
  /// In en, this message translates to:
  /// **'Back up which instance?'**
  String get backupPickGuest;

  /// No description provided for @backupSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule {schedule} · to {storage}'**
  String backupSchedule(String schedule, String storage);

  /// No description provided for @backupStarted.
  ///
  /// In en, this message translates to:
  /// **'Backup of {name} started'**
  String backupStarted(String name);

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

  /// No description provided for @bridge.
  ///
  /// In en, this message translates to:
  /// **'Bridge {bridge}'**
  String bridge(String bridge);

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

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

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

  /// No description provided for @confirmRebootBody.
  ///
  /// In en, this message translates to:
  /// **'Services running on it will be briefly unavailable.'**
  String get confirmRebootBody;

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

  /// No description provided for @cpuLastHour.
  ///
  /// In en, this message translates to:
  /// **'CPU · last hour'**
  String get cpuLastHour;

  /// No description provided for @createBackup.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get createBackup;

  /// No description provided for @dateAt.
  ///
  /// In en, this message translates to:
  /// **'{date}, {time}'**
  String dateAt(String date, String time);

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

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

  /// No description provided for @diskUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get diskUnknown;

  /// No description provided for @disks.
  ///
  /// In en, this message translates to:
  /// **'Disks'**
  String get disks;

  /// No description provided for @durationDaysHours.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day {hours} h} other{{days} days {hours} h}}'**
  String durationDaysHours(int days, int hours);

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

  /// No description provided for @general.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get general;

  /// No description provided for @guestAgent.
  ///
  /// In en, this message translates to:
  /// **'QEMU guest agent'**
  String get guestAgent;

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

  /// No description provided for @hostname.
  ///
  /// In en, this message translates to:
  /// **'Hostname'**
  String get hostname;

  /// No description provided for @inactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get inactive;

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

  /// No description provided for @keepSecretHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to keep the saved value'**
  String get keepSecretHint;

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

  /// No description provided for @load.
  ///
  /// In en, this message translates to:
  /// **'Load'**
  String get load;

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

  /// No description provided for @minutesLong.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute} other{{count} minutes}}'**
  String minutesLong(int count);

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @navInstances.
  ///
  /// In en, this message translates to:
  /// **'Instances'**
  String get navInstances;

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

  /// No description provided for @navStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get navStorage;

  /// No description provided for @navTerminal.
  ///
  /// In en, this message translates to:
  /// **'Terminal'**
  String get navTerminal;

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

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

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

  /// No description provided for @noNetworkDevices.
  ///
  /// In en, this message translates to:
  /// **'No network devices'**
  String get noNetworkDevices;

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
  /// **'Add your Proxmox VE server or try the demo.'**
  String get noServerHint;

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

  /// No description provided for @nodeOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get nodeOffline;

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

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter the password'**
  String get passwordRequired;

  /// No description provided for @pendingBackup.
  ///
  /// In en, this message translates to:
  /// **'Backing up …'**
  String get pendingBackup;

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

  /// No description provided for @physicalDisks.
  ///
  /// In en, this message translates to:
  /// **'Physical disks'**
  String get physicalDisks;

  /// No description provided for @privacyPoint1.
  ///
  /// In en, this message translates to:
  /// **'No telemetry, no analytics, no ads, no trackers.'**
  String get privacyPoint1;

  /// No description provided for @privacyPoint2.
  ///
  /// In en, this message translates to:
  /// **'The app only talks to the Proxmox servers you add. There is no GATGET cloud and no account.'**
  String get privacyPoint2;

  /// No description provided for @privacyPoint3.
  ///
  /// In en, this message translates to:
  /// **'Token secrets and passwords are stored encrypted in the Android Keystore or iOS Keychain and are excluded from backups.'**
  String get privacyPoint3;

  /// No description provided for @privacyPoint4.
  ///
  /// In en, this message translates to:
  /// **'The complete source code is public and can be audited by anyone.'**
  String get privacyPoint4;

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

  /// No description provided for @removeFavorite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get removeFavorite;

  /// No description provided for @resources.
  ///
  /// In en, this message translates to:
  /// **'Resources'**
  String get resources;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @runningCount.
  ///
  /// In en, this message translates to:
  /// **'{count} running'**
  String runningCount(int count);

  /// No description provided for @saveAndTest.
  ///
  /// In en, this message translates to:
  /// **'Test & save'**
  String get saveAndTest;

  /// No description provided for @searchInstances.
  ///
  /// In en, this message translates to:
  /// **'Search name, ID or tag'**
  String get searchInstances;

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

  /// No description provided for @settingsSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get settingsSecurity;

  /// No description provided for @settingsServers.
  ///
  /// In en, this message translates to:
  /// **'Servers'**
  String get settingsServers;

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

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get showPassword;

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

  /// No description provided for @startBackup.
  ///
  /// In en, this message translates to:
  /// **'Start backup'**
  String get startBackup;

  /// No description provided for @startOnBoot.
  ///
  /// In en, this message translates to:
  /// **'Start at boot'**
  String get startOnBoot;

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

  /// No description provided for @storageLocations.
  ///
  /// In en, this message translates to:
  /// **'Storage locations'**
  String get storageLocations;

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

  /// No description provided for @taskLog.
  ///
  /// In en, this message translates to:
  /// **'Task log'**
  String get taskLog;

  /// No description provided for @taskMigrate.
  ///
  /// In en, this message translates to:
  /// **'Migrate'**
  String get taskMigrate;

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

  /// No description provided for @taskSuspend.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get taskSuspend;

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

  /// No description provided for @terminalFontBigger.
  ///
  /// In en, this message translates to:
  /// **'Larger text'**
  String get terminalFontBigger;

  /// No description provided for @terminalFontSmaller.
  ///
  /// In en, this message translates to:
  /// **'Smaller text'**
  String get terminalFontSmaller;

  /// No description provided for @terminalInterrupt.
  ///
  /// In en, this message translates to:
  /// **'Interrupt (Ctrl+C)'**
  String get terminalInterrupt;

  /// No description provided for @terminalIntro.
  ///
  /// In en, this message translates to:
  /// **'Open a shell on a node or the console of a running container. VMs use the graphical console in the browser.'**
  String get terminalIntro;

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

  /// No description provided for @terminalReconnect.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get terminalReconnect;

  /// No description provided for @terminalTitle.
  ///
  /// In en, this message translates to:
  /// **'Terminal'**
  String get terminalTitle;

  /// No description provided for @terminalVmHint.
  ///
  /// In en, this message translates to:
  /// **'VM · graphical console in the browser'**
  String get terminalVmHint;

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

  /// No description provided for @typeVm.
  ///
  /// In en, this message translates to:
  /// **'Virtual machine (QEMU)'**
  String get typeVm;

  /// No description provided for @unprivileged.
  ///
  /// In en, this message translates to:
  /// **'Unprivileged'**
  String get unprivileged;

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

  /// No description provided for @verified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get verified;

  /// No description provided for @vmConsoleDemo.
  ///
  /// In en, this message translates to:
  /// **'The graphical VM console opens in the Proxmox web interface – not available in the demo.'**
  String get vmConsoleDemo;

  /// No description provided for @wearout.
  ///
  /// In en, this message translates to:
  /// **'Wear {value}'**
  String wearout(String value);

  /// No description provided for @welcomeDemoHint.
  ///
  /// In en, this message translates to:
  /// **'The demo uses realistic sample data and needs no server.'**
  String get welcomeDemoHint;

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

  /// No description provided for @welcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The modern, open-source companion for Proxmox VE.'**
  String get welcomeSubtitle;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to GATGET Node'**
  String get welcomeTitle;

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
  bool isSupported(Locale locale) => <String>['de', 'en'].contains(locale.languageCode);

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
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
