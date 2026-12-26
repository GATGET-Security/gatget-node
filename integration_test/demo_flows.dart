import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/data_providers.dart';
import 'package:gatget_node/app/docker_providers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/settings/app_settings.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/features/files/files_page.dart';
import 'package:gatget_node/features/settings/settings_button.dart';
import 'package:gatget_node/features/terminal/terminal_sessions.dart';
import 'package:gatget_node/ui/widgets/area_page.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

/// Everything a user does with the simulated home server, through the
/// screens only. Runs on a device (app_test.dart) and, quicker but without
/// Android, in the widget tests.
void demoFlows(Boot boot) {
  Future<void> openGuest(Robot r, String name) async {
    await r.tab(r.l.navSystems);
    await r.tap(name);
    await r.until('details of $name', () => find.byTooltip(r.l.actions).evaluate().isNotEmpty);
  }

  Future<void> action(Robot r, String label) async {
    await r.tap(find.byTooltip(r.l.actions));
    await r.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text(label)));
  }

  flow('navigation and settings', boot, (r) async {
    final l = r.l;
    for (final label in [l.navSystems, l.navMaintenance, l.navTerminal, l.navData, l.navOverview]) {
      await r.tab(label);
      expect(find.byType(SettingsButton).hitTestable(), findsOneWidget, reason: label);
    }
    await r.tap(find.byType(SettingsButton));
    await r.tap(l.themeDark);
    expect(r.app.read(settingsProvider).themeMode, AppThemeMode.dark);
    // Another language, and back.
    await r.tap(l.languageTitle);
    final other = l.localeName.startsWith('fr') ? 'Español' : 'Français';
    await r.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text(other)));
    expect(r.l.navSettings, isNot(l.navSettings));
    await r.tap(r.l.languageTitle);
    await r.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text(r.l.languageSystem)));
    expect(r.l.navSettings, l.navSettings);
    for (final entry in [l.manageServers, l.settingsAppUpdates, l.certificatesTitle, l.diagnosticsTitle]) {
      if (entry == l.diagnosticsTitle) await r.tap(l.settingsAbout);
      await r.tap(entry);
      await r.back();
      await r.see(entry);
    }
    await r.back();
    expect(find.byType(NavigationBar), findsOneWidget);

    // With one thumb: the main view that is open leads to its other half.
    for (final view in [l.navMaintenance, l.navData]) {
      await r.tab(view);
      final before = r.app.read(settingsProvider);
      await r.tab(view);
      final after = r.app.read(settingsProvider);
      expect((after.maintenanceTab, after.dataTab), isNot((before.maintenanceTab, before.dataTab)), reason: view);
    }
  });

  flow('container: create, snapshot, roll back, clone, delete', boot, (r) async {
    final l = r.l;
    await r.tab(l.navSystems);
    await r.tap(find.byType(FloatingActionButton));
    await r.tap(l.newContainer);
    await r.type(l.hostname, 'wiki');
    await r.press(l.next);
    await r.press(l.next);
    // Refused without any way to sign in.
    await r.press(l.next);
    await r.type(l.rootPassword, 'correct-horse');
    await r.type(l.repeatPassword, 'correct-horse');
    for (var i = 0; i < 3; i++) {
      await r.press(l.next);
    }
    await r.press(l.create);
    await r.done(l.containerCreated('wiki'));

    await openGuest(r, 'wiki');
    final id = (await r.ask((s) => s.overview())).guests.firstWhere((g) => g.name == 'wiki').vmid;
    await action(r, l.snapshots);
    await r.press(l.takeSnapshot);
    await r.type(l.name, 'fresh');
    await r.press(l.takeSnapshot);
    await r.done(l.snapshotCreated('fresh'));
    await r.tap('fresh');
    await r.tap(l.rollback);
    await r.press(l.rollback);
    await r.done(l.rollbackDone('fresh'));
    await r.back();

    await action(r, l.clone);
    final copy = (await r.ask((s) => s.nextVmid()));
    await r.press(l.clone);
    await r.done(l.cloneDone('wiki-clone', copy));

    await openGuest(r, 'wiki');
    if ((await r.ask((s) => s.overview())).guestById(id)!.isRunning) {
      await action(r, l.actionShutdown);
      await r.press(l.actionShutdown);
      await r.settle(4000);
    }
    await action(r, l.deleteGuest);
    expect(r.enabled(l.deletePermanently), isFalse);
    await r.type(find.byType(TextField), '${id + 1}');
    expect(r.enabled(l.deletePermanently), isFalse, reason: 'another id');
    await r.type(find.byType(TextField), '$id');
    await r.press(l.deletePermanently);
    await r.done(l.guestDeleted('wiki'));
    expect((await r.ask((s) => s.overview())).guestById(id), isNull);
  });

  flow('virtual machine: create, change, start, stop', boot, (r) async {
    final l = r.l;
    await r.tab(l.navSystems);
    await r.tap(find.byType(FloatingActionButton));
    await r.tap(l.newVm);
    await r.type(l.name, 'build');
    await r.press(l.next);
    await r.tap(l.noMedium);
    for (var i = 0; i < 4; i++) {
      await r.press(l.next);
    }
    await r.press(l.create);
    await r.done(l.vmCreated('build'));

    Future<Guest> vm() async => (await r.ask((s) => s.overview())).guests.firstWhere((g) => g.name == 'build');
    Future<EditableConfig> config() async {
      final ref = (await vm()).ref;
      return r.ask((s) => s.editableConfig(ref));
    }

    await openGuest(r, 'build');
    final cores = (await config()).resources.cores;
    await action(r, l.editConfiguration);
    await r.tap(find.byTooltip(l.increase));
    await r.press(l.saveChanges);
    await r.until('saved', () => find.text(l.configSaved).evaluate().isNotEmpty);
    expect((await config()).resources.cores, cores + 1);
    await r.back();

    if (!(await vm()).isRunning) {
      await action(r, l.actionStart);
      await r.until('started', () => find.text(l.actionDone(l.actionStart, 'build')).evaluate().isNotEmpty);
      // The page asks for the new state now.
      await r.settle(2500);
    }
    await action(r, l.actionStop);
    // Cancelling changes nothing.
    await r.press(l.cancel);
    expect((await vm()).isRunning, isTrue);
    // Deleting a running system is refused.
    await action(r, l.deleteGuest);
    expect(r.shows(l.deleteNeedsStop), isTrue);
    await r.press(l.close);
    await action(r, l.actionStop);
    await r.press(l.actionStop);
    await r.settle(5000);
    expect((await vm()).isRunning, isFalse);
  });

  flow('backups: restore as new and over the original, protection, clean-up', boot, (r) async {
    final l = r.l;
    await r.tab(l.navMaintenance);
    await r.tap(find.descendant(of: find.byType(AreaTabBar), matching: find.text(l.backups)));
    Finder archives() => find.text(l.backupTabArchives);
    await r.tap(archives(), last: true);
    final before = (await r.ask((s) => s.overview())).guests.length;
    final own = (await r.ask((s) => s.backupOverview())).archives.firstWhere((a) => a.vmid == 100 && !a.protected);
    Future<void> open() async {
      await r.tap(find.textContaining('Fileserver'));
      await r.see(find.text(l.archiveDelete));
    }

    await open();
    await r.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text(l.restore)));
    final fresh = await r.ask((s) => s.nextVmid());
    await r.press(l.restoreBackup);
    await r.done(l.restoreDone(fresh));
    expect((await r.ask((s) => s.overview())).guests, hasLength(before + 1));

    // Over the original: only stopped, and only after typing its id.
    final original = (await r.ask((s) => s.overview())).guestById(100)!;
    await r.ask((s) => s.powerAction(original.ref, PowerAction.shutdown));
    await r.settle(6000);
    r.app.invalidate(overviewProvider);
    await r.settle(1500);
    await open();
    await r.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text(l.restore)));
    await r.tap(l.restoreReplace);
    await r.press(l.restoreBackup);
    await r.until('confirmation', () => find.text(l.restoreOverwriteTitle('Fileserver')).evaluate().isNotEmpty);
    expect(r.enabled(l.restoreOverwriteAction), isFalse);
    await r.type(find.descendant(of: find.byType(BottomSheet), matching: find.byType(TextField)), '100');
    await r.press(l.restoreOverwriteAction);
    await r.done(l.restoreDone(100));
    expect((await r.ask((s) => s.overview())).guests, hasLength(before + 1));

    // A protected archive cannot be deleted.
    await open();
    await r.tap(l.archiveProtect);
    await r.settle(2500);
    expect((await r.ask((s) => s.backupOverview())).archives.where((a) => a.vmid == 100 && a.protected), isNotEmpty);
    await r.tap(find.byIcon(LucideIcons.lock));
    final delete = find.widgetWithText(ListTile, l.archiveDelete);
    await r.see(delete);
    expect(r.tester.widget<ListTile>(delete).enabled, isFalse);
    await r.back();
    expect((await r.ask((s) => s.backupOverview())).archives.any((a) => a.volid == own.volid), isTrue);
  });

  flow('terminal and SSH', boot, (r) async {
    final l = r.l;
    await r.tab(l.navTerminal);
    await r.tap(l.terminalNodeShell('pve'));
    TerminalTab tab() => r.app.read(terminalSessionsProvider).active!;
    String screen() => tab().terminal.buffer.getText();
    await r.until('prompt', () => screen().contains('#'));
    tab().terminal.textInput('uptime');
    tab().terminal.textInput('\r');
    await r.until('output', () => screen().contains('load average'));

    // Typed, not run.
    await r.tap(find.byTooltip(l.savedCommands));
    await r.tap('df -h');
    // The note about it lies over the keys below for a moment.
    await r.settle(5000);
    expect(screen(), contains('df -h'));
    expect(screen(), isNot(contains('Filesystem')));

    // The clipboard of the device: a look at every line first.
    await Clipboard.setData(const ClipboardData(text: 'echo one\necho two\n'));
    await r.tap(find.byTooltip(l.paste));
    await r.until('paste warning', () => find.text(l.pasteMultilineTitle(2)).evaluate().isNotEmpty);
    await r.see('echo two');
    await r.press(l.cancel);
    expect(screen(), isNot(contains('echo two')));

    await r.tap(find.byTooltip(l.terminalFullscreen));
    expect(find.byType(AppBar), findsNothing);
    await r.back();
    expect(find.byType(AppBar), findsOneWidget);

    // A second session, over SSH: the host key has to be confirmed once.
    await r.tap(find.byTooltip(l.terminalNewSession));
    await r.tap('Demo SSH');
    await r.until('host key', () => find.text(l.sshNewHostKeyTitle).evaluate().isNotEmpty);
    await r.press(l.sshTrustAndConnect);
    await r.until('two sessions', () => r.app.read(terminalSessionsProvider).tabs.length == 2);
    await r.until('connected', () => tab().session != null);
    // Sessions stay while looking elsewhere.
    await r.tab(l.navOverview);
    await r.tab(l.navTerminal);
    expect(r.app.read(terminalSessionsProvider).tabs, hasLength(2));
  });

  flow('maintenance: check, update, failure, restart, upgrade', boot, (r) async {
    final l = r.l;
    Future<void> open(String name) async {
      // From another view: a tap on the open one would lead to the backups. A
      // page that is still open there closes with a second one.
      await r.tab(l.navOverview);
      await r.tab(l.navMaintenance);
      if (find.byType(AreaTabBar).hitTestable().evaluate().isEmpty) await r.tab(l.navMaintenance);
      await r.tap(name);
      await r.see(l.mntUpdatesOf(name));
    }

    Future<void> install(String name, String result) async {
      await r.press(l.mntCheck);
      await r.settle(2500);
      await r.press(l.mntInstall);
      await r.press(l.mntInstallNow);
      await r.until('$name: $result', () => find.text(result).evaluate().isNotEmpty, seconds: 60);
    }

    await open('Fileserver');
    await install('Fileserver', l.mntJobSucceeded);
    // Nothing restarts by itself.
    expect((await r.ask((s) => s.overview())).guestById(100)!.isRunning, isTrue);
    await r.press(l.rstNow);
    await r.press(l.rstNow);
    await r.until('restarted', () => find.text(l.rstDone).evaluate().isNotEmpty, seconds: 60);
    await r.back();
    await r.back();

    // A package that cannot be configured: said so, repaired by hand only.
    await open('Jellyfin-App');
    await install('Jellyfin-App', l.mntJobFailed);
    await r.see(l.mntBrokenPackages);
    await r.back();
    await r.back();

    // Upgrades stay closed until everything before them is done.
    await open('Jellyfin');
    await r.tap(find.textContaining('24.04'));
    await r.see(l.mntUpgradeStart, seconds: 40);
    expect(r.enabled(l.mntUpgradeStart), isFalse);
  });

  flow('Docker: look, stop, update a project, a failure, go back', boot, (r) async {
    final l = r.l;
    await r.tab(l.navMaintenance);
    await r.tap(find.textContaining(l.dkSystems(2)));
    await r.tap('Fileserver');
    await r.see('immich');
    await r.see(l.dkImageUpdates(4), seconds: 30);

    await r.tap('syncthing');
    await r.press(l.dkStop);
    await r.press(l.dkStop);
    await r.see(l.stateStopped, seconds: 20);
    await r.press(l.actionStart);
    await r.see(l.stateRunning, seconds: 20);
    await r.tap(l.dkLogs);
    await r.see(find.textContaining('request finished'));
    await r.back();
    await r.back();

    // The first project is updated and runs.
    await r.press(l.dkUpdateNamed('immich'));
    await r.see(l.dkUpdateTitle('immich'));
    await r.press(l.dkUpdateNow);
    await r.until('updated', () => find.text(l.dkJobUpdated).evaluate().isNotEmpty, seconds: 60);
    await r.back();
    await r.see(l.dkImageUpdates(2), seconds: 30);

    // The next one does not run properly: said so, and the way back is there.
    await r.press(l.dkUpdateNamed('paperless'));
    await r.see(l.dkUpdateTitle('paperless'));
    await r.press(l.dkUpdateNow);
    await r.until('failure', () => find.text(l.dkFailUnhealthy).evaluate().isNotEmpty, seconds: 60);
    await r.back();
    // The list is read again after the job; an open menu would not change.
    await r.until('the former version is known', () {
      final docker = r.app.read(dockerProvider).values.map((v) => v.inventory).nonNulls;
      return docker.any((i) => i.project('paperless') != null && i.restorable(i.project('paperless')!).isNotEmpty);
    });
    await r.tap(find.byTooltip(l.dkActionsFor('paperless')));
    await r.tap(l.dkRestore);
    await r.press(l.dkRestoreNow);
    await r.until('back', () => find.text(l.dkJobRestored).evaluate().isNotEmpty, seconds: 60);
    await r.back();
    await r.settle(2500);
  });

  flow('files: look, edit, copy, upload, delete', boot, (r) async {
    final l = r.l;
    await r.tab(l.navTerminal);
    await r.tap(find.byTooltip(l.fmFilesOf(SshHost.demoHost.displayName)));
    await r.until('host key', () => find.byType(AlertDialog).evaluate().isNotEmpty);
    await r.tap(find.descendant(of: find.byType(AlertDialog), matching: find.byType(FilledButton)));
    await r.see('notes.md', seconds: 20);

    await r.tap('notes.md');
    await r.until('editor', () => find.byTooltip(l.save).evaluate().isNotEmpty);
    await r.settle(1000);
    await r.tester.enterText(find.byType(TextField), 'changed on the phone');
    await r.settle(500);
    await r.tap(find.byTooltip(l.save));
    await r.see(l.fmReview);
    await r.press(l.save);
    await r.see(l.fmSaved);
    await r.back();

    await r.tap(find.byTooltip(l.fmActionsFor('notes.md')));
    await r.tap(l.fmCopyTo);
    await r.press(l.fmCopyHere);
    await r.tap(l.fmKeepBoth);
    await r.press(l.fmCopyAccessPrivate);
    await r.see(l.fmTransfersDone(1), seconds: 30);

    await r.tap(find.byTooltip(l.fmAdd));
    await r.tap(l.fmUpload);
    await r.see(l.fmTransfersDone(3), seconds: 60);
    await r.see('whoami.yaml');

    await r.tap(find.byTooltip(l.fmActionsFor('whoami.yaml')));
    await r.tap(l.delete);
    await r.see(l.fmDeleteTitle('whoami.yaml'));
    await r.tap(l.deletePermanently);
    await r.see(l.fmDeleteBody);
    await r.press(l.deletePermanently);
    await r.until('gone', () => find.text('whoami.yaml').evaluate().isEmpty);
    await r.back();
  });

  flow('files: to another system, analysis, archive, trash', boot, (r) async {
    final l = r.l;
    Future<void> trust() async {
      await r.until('host key', () => find.byType(AlertDialog).evaluate().isNotEmpty);
      await r.tap(find.descendant(of: find.byType(AlertDialog), matching: find.byType(FilledButton)));
    }

    // What to copy, on the node.
    await r.tab(l.navData);
    await r.tap(l.fmPlaceRoot);
    await trust();
    await r.tap('opt');
    await r.tap(find.byTooltip(l.fmActionsFor('homepage')));
    await r.tap(l.fmCopyTo);

    // To the container, in a tab of its own.
    await r.tap(find.byTooltip(l.more));
    await r.tap(l.fmNewTab);
    await r.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text(SshHost.demoGuestHost.displayName)));
    await trust();
    await r.press(l.fmCopyHereTo(SshHost.demoGuestHost.displayName));
    await r.see(l.fmCrossTitle);
    await r.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(l.fmCopyHereTo(SshHost.demoGuestHost.displayName)),
      ),
    );
    await r.see(l.fmTransfersDone(1), seconds: 40);
    await r.see(find.byTooltip(l.fmActionsFor('homepage')));

    // Back on the node: what takes the space.
    await r.tap(find.byTooltip(l.fmTabOf('opt', SshHost.demoHost.displayName)));
    await r.tap(find.byTooltip(l.more));
    await r.tap(l.fmFindSpace);
    await r.see(l.fmSpaceLargestFiles, seconds: 30);
    await r.back();

    // Unpack next to it, and away with it again.
    await r.tap(find.byTooltip(l.fmActionsFor('homepage-before-update.tar.gz')));
    await r.tap(l.fmExtract);
    await r.see(l.fmExtractInto, seconds: 30);
    await r.press(l.fmExtract);
    await r.see(find.byTooltip(l.fmActionsFor('homepage-before-update')), seconds: 40);
    await r.tap(find.byTooltip(l.fmActionsFor('homepage-before-update')));
    await r.tap(l.delete);
    await r.tap(l.fmToTrash);
    await r.until(
      'in the trash',
      () => find.byTooltip(l.fmActionsFor('homepage-before-update')).evaluate().isEmpty,
      seconds: 20,
    );
    await r.tap(find.byTooltip(l.more));
    await r.tap(l.fmTrash);
    await r.tap(find.byTooltip(l.fmActionsFor('homepage-before-update')));
    await r.tap(l.fmTrashRestore);
    await r.see(l.fmTrashEmpty, seconds: 20);
    await r.back();
    await r.see(find.byTooltip(l.fmActionsFor('homepage-before-update')), seconds: 20);
  });

  flow('files: the tab, a recent file, from a container', boot, (r) async {
    final l = r.l;
    Future<void> trust() async {
      await r.until('host key', () => find.byType(AlertDialog).evaluate().isNotEmpty);
      await r.tap(find.descendant(of: find.byType(AlertDialog), matching: find.byType(FilledButton)));
    }

    await r.tab(l.navData);
    // The history is folded up at first.
    await r.tap(find.textContaining('${l.fmRecent} ('));
    await r.tap('interfaces');
    await trust();
    await r.until('editor', () => find.byTooltip(l.save).evaluate().isNotEmpty, seconds: 20);
    await r.back();
    await r.see(find.byTooltip(l.fmActionsFor('interfaces')));
    await r.back();
    await r.see(find.textContaining('${l.fmRecent} ('));

    await r.tab(l.navSystems);
    await r.tap('Fileserver');
    await r.tap('SSH · ${SshHost.demoGuestHost.displayName}');
    await trust();
    await r.until('files of the container', () => find.byType(FilesPage).evaluate().isNotEmpty);
    await r.settle(1500);
    await r.back();
    await r.see('SSH · ${SshHost.demoGuestHost.displayName}');
  });

  flow('restart of the node', boot, (r) async {
    final l = r.l;
    await r.tab(l.navSystems);
    await r.tap('pve');
    await r.tap(l.nodeReboot);
    await r.until('confirmation', () => find.text(l.rstTitle('pve')).evaluate().isNotEmpty);
    await r.see(find.byType(TextField));
    expect(r.enabled(l.rstNow), isFalse);
    await r.type(find.byType(TextField), 'pv');
    expect(r.enabled(l.rstNow), isFalse);
    await r.type(find.byType(TextField), 'pve');
    await r.press(l.rstNow);
    await r.until('back again', () => find.text(l.rstDone).evaluate().isNotEmpty, seconds: 90);
    await r.settle(8000);
  });
}
