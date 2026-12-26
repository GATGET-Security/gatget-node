import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/maintenance/target.dart';
import '../data/settings/app_settings.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/dashboard/tasks_page.dart';
import '../features/docker/docker_area.dart';
import '../features/files/data_area.dart';
import '../features/files/files_page.dart';
import '../features/files/tabs_page.dart';
import '../features/instances/instance_detail_page.dart';
import '../features/instances/instance_sections.dart';
import '../features/instances/instances_page.dart';
import '../features/maintenance/areas.dart';
import '../features/maintenance/maintenance_area.dart';
import '../features/maintenance/system_page.dart';
import '../features/manage/config_page.dart';
import '../features/manage/snapshots_page.dart';
import '../features/nodes/node_page.dart';
import '../features/onboarding/welcome_page.dart';
import '../features/servers/add_server_page.dart';
import '../features/servers/certificates_page.dart';
import '../features/servers/servers_page.dart';
import '../features/settings/diagnostics_page.dart';
import '../features/settings/settings_page.dart';
import '../features/settings/updates_page.dart';
import '../features/terminal/terminal_page.dart';
import '../features/vpn/vpn_page.dart';
import '../features/vpn/vpn_profile_page.dart';
import '../ui/widgets/area_page.dart';
import 'container_files.dart';
import 'providers.dart';
import 'shell.dart';

abstract final class Routes {
  static const welcome = '/welcome';
  static const addServer = '/add-server';
  static const dashboard = '/dashboard';
  static const tasks = '/dashboard/tasks';
  static String tasksFor({String? node, int? vmid}) => node == null && vmid == null
      ? tasks
      : Uri(path: tasks, queryParameters: {'node': ?node, if (vmid != null) 'vmid': '$vmid'}).toString();
  static String node(String name) => '$instances/node/${Uri.encodeComponent(name)}';
  static String nodeUpdates(String name) => '${node(name)}/updates';

  /// The half of it that was open last. [updatesArea] and [backups] name one;
  /// open those with [AreaNavigation.openArea].
  static const maintenance = '/maintenance';
  static const updatesArea = '$maintenance?tab=updates';
  static const backups = '$maintenance?tab=backups';
  static const upgrades = '/maintenance/upgrades';
  static const nodeCertificates = '/maintenance/certificates';
  static const templates = '/maintenance/templates';
  static const updateHistory = '/maintenance/history';
  static const docker = '/maintenance/docker';

  /// [key] as in `MaintenanceTarget.key`, e.g. `guest/100`.
  static String maintenanceOf(String key) => '$maintenance/${key.split('/').map(Uri.encodeComponent).join('/')}';

  /// The main view "Systems": nodes, and the instances on them.
  static const instances = '/instances';
  static String instance(int vmid) => '/instances/$vmid';
  static String instanceUpdates(int vmid) => '${instance(vmid)}/updates';
  static const terminal = '/terminal';
  static String sshTerminal(String hostId, {String? directory}) =>
      Uri(path: terminal, queryParameters: {'target': 'ssh:$hostId${directory ?? ''}'}).toString();

  /// The console of a guest, through Proxmox.
  static String guestConsole(int vmid) => Uri(path: terminal, queryParameters: {'target': 'guest:$vmid'}).toString();

  /// The main view "Data", with the half of it that was open last.
  static const files = '/files';
  static const filesArea = '$files?tab=files';
  static const sync = '$files?tab=sync';
  static const storage = '$files?tab=storage';

  /// The files of an SSH host in the tab "Files": the home directory, or
  /// [path], with [file] opened in it.
  static String filesOf(String hostId, {String? path, String? file}) => Uri(
    path: '$files/${Uri.encodeComponent(hostId)}',
    queryParameters: path == null && file == null ? null : {'path': ?path, 'file': ?file},
  ).toString();

  /// Pages above the tabs. Open them with `push`, never `go`, so that going
  /// back leads to where the user was.
  static const settings = '/settings';
  static const servers = '/settings/servers';
  static const certificates = '/settings/certificates';
  static const diagnostics = '/settings/diagnostics';
  static const updates = '/settings/updates';
  static const vpn = '/settings/vpn';

  /// Files of an SSH host above the tabs, opened from a system or the
  /// terminal.
  static String filesAbove(String hostId, {String? path, String? file}) => Uri(
    path: '/host-files/${Uri.encodeComponent(hostId)}',
    queryParameters: path == null && file == null ? null : {'path': ?path, 'file': ?file},
  ).toString();
  static String vpnProfile(String id) => '$vpn/$id';

  /// A system reached over SSH, for those without a Proxmox server.
  static String sshSystem(String id) => '$instances/ssh/${Uri.encodeComponent(id)}';
  static String editServer(String id) => '/settings/servers/$id';
}

/// Leads into a main view with parts next to each other. The number makes it a new wish each
/// time, also when the address is the same as before.
extension AreaNavigation on BuildContext {
  void openArea(String location) => go(location, extra: DateTime.now().microsecondsSinceEpoch);
}

/// Which half of a main view an address asks for; `null` if it does not say.
/// A page below the view belongs to the first one.
AreaRequest? _areaOf<T extends Enum>(GoRouterState s, List<T> tabs) {
  if (s.uri.pathSegments.length > 1) return (tab: 0, stamp: null);
  final tab = tabs.asNameMap()[s.uri.queryParameters['tab']];
  return tab == null ? null : (tab: tab.index, stamp: s.extra);
}

/// Addresses of versions before 0.12.
String? _moved(Uri uri) {
  final path = uri.path;
  if (path == '/dashboard/storage') return Routes.storage;
  if (path == '/dashboard/storage/backups') return Routes.backups;
  if (path.startsWith('/dashboard/node/')) {
    return uri.replace(path: path.replaceFirst('/dashboard', '/instances')).toString();
  }
  return null;
}

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Whether there is something to show: a server, or the wish to do without
/// one. Whoever has connections is not sent back to the beginning when the
/// last server goes.
final _startedProvider = Provider<bool>(
  (ref) =>
      ref.watch(serversProvider.select((s) => s.profiles.isNotEmpty)) ||
      ref.watch(settingsProvider.select((s) => s.standalone)) ||
      ref.watch(fileHostsProvider.select((h) => h.isNotEmpty)),
);

/// Bridges Riverpod → go_router refresh without rebuilding the router.
class _ServersListenable extends ChangeNotifier {
  _ServersListenable(Ref ref) {
    ref.listen(_startedProvider, (_, _) => notifyListeners());
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _ServersListenable(ref);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: Routes.dashboard,
    refreshListenable: refresh,
    redirect: (context, state) {
      final started = ref.read(_startedProvider);
      final loc = state.matchedLocation;
      final onboarding = loc == Routes.welcome || loc == Routes.addServer;
      if (!started && !onboarding) return Routes.welcome;
      if (started && loc == Routes.welcome) return Routes.dashboard;
      return _moved(state.uri);
    },
    routes: [
      GoRoute(path: Routes.welcome, builder: (_, _) => const WelcomePage()),
      GoRoute(path: Routes.addServer, parentNavigatorKey: _rootKey, builder: (_, _) => const AddServerPage()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.dashboard,
                builder: (_, _) => const DashboardPage(),
                routes: [
                  GoRoute(
                    path: 'tasks',
                    builder: (_, state) => TasksPage(
                      node: state.uri.queryParameters['node'],
                      vmid: int.tryParse(state.uri.queryParameters['vmid'] ?? ''),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.instances,
                builder: (_, _) => const InstancesPage(),
                routes: [
                  GoRoute(
                    path: 'ssh/:id',
                    builder: (_, state) => SystemMaintenancePage(targetKey: 'ssh/${state.pathParameters['id']}'),
                  ),
                  GoRoute(
                    path: 'node/:node',
                    builder: (_, state) => NodePage(node: state.pathParameters['node'] ?? ''),
                    routes: [
                      GoRoute(
                        path: 'updates',
                        builder: (_, state) => SystemMaintenancePage(
                          targetKey: MaintenanceTarget.nodeKey(state.pathParameters['node'] ?? ''),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: ':vmid',
                    builder: (_, state) => InstanceDetailPage(vmid: _vmid(state)),
                    routes: [
                      GoRoute(
                        path: 'hardware',
                        builder: (_, s) => HardwarePage(vmid: _vmid(s)),
                      ),
                      GoRoute(
                        path: 'network',
                        builder: (_, s) => NetworkPage(vmid: _vmid(s)),
                      ),
                      GoRoute(
                        path: 'backups',
                        builder: (_, s) => BackupsPage(vmid: _vmid(s)),
                      ),
                      GoRoute(
                        path: 'updates',
                        builder: (_, s) => SystemMaintenancePage(targetKey: 'guest/${_vmid(s)}'),
                      ),
                      GoRoute(
                        path: 'log',
                        builder: (_, s) => GuestTasksPage(vmid: _vmid(s)),
                      ),
                      GoRoute(
                        path: 'config',
                        builder: (_, s) => ConfigPage(vmid: _vmid(s)),
                      ),
                      GoRoute(
                        path: 'snapshots',
                        builder: (_, s) => SnapshotsPage(vmid: _vmid(s)),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.maintenance,
                builder: (_, s) => MaintenanceArea(request: _areaOf(s, MaintenanceTab.values)),
                routes: [
                  GoRoute(path: 'upgrades', builder: (_, _) => const UpgradesPage()),
                  GoRoute(path: 'certificates', builder: (_, _) => const NodeCertificatesPage()),
                  GoRoute(path: 'templates', builder: (_, _) => const TemplatesPage()),
                  GoRoute(path: 'docker', builder: (_, _) => const DockerAreaPage()),
                  GoRoute(path: 'history', builder: (_, _) => const UpdateHistoryPage()),
                  GoRoute(
                    path: ':kind/:id',
                    builder: (_, state) => SystemMaintenancePage(
                      targetKey: '${state.pathParameters['kind']}/${state.pathParameters['id']}',
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.terminal,
                builder: (_, state) => TerminalPage(target: state.uri.queryParameters['target']),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.files,
                builder: (_, s) =>
                    DataArea(request: _areaOf(s, DataTab.values), browsing: s.uri.pathSegments.length > 1),
                routes: [
                  GoRoute(
                    path: ':host',
                    builder: (_, s) => FileTabsPage(
                      hostId: s.pathParameters['host'] ?? '',
                      path: s.uri.queryParameters['path'],
                      file: s.uri.queryParameters['file'],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/host-files/:host',
        parentNavigatorKey: _rootKey,
        builder: (_, s) => FilesPage(
          hostId: s.pathParameters['host'] ?? '',
          path: s.uri.queryParameters['path'],
          file: s.uri.queryParameters['file'],
        ),
      ),
      GoRoute(
        path: Routes.settings,
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const SettingsPage(),
        routes: [
          GoRoute(
            path: 'servers',
            parentNavigatorKey: _rootKey,
            builder: (_, _) => const ServersPage(),
            routes: [
              GoRoute(
                path: ':id',
                parentNavigatorKey: _rootKey,
                builder: (_, s) => AddServerPage(editId: s.pathParameters['id']),
              ),
            ],
          ),
          GoRoute(path: 'certificates', parentNavigatorKey: _rootKey, builder: (_, _) => const CertificatesPage()),
          GoRoute(path: 'diagnostics', parentNavigatorKey: _rootKey, builder: (_, _) => const DiagnosticsPage()),
          GoRoute(path: 'updates', parentNavigatorKey: _rootKey, builder: (_, _) => const UpdatesPage()),
          GoRoute(
            path: 'vpn',
            parentNavigatorKey: _rootKey,
            builder: (_, _) => const VpnPage(),
            routes: [
              GoRoute(
                path: ':id',
                parentNavigatorKey: _rootKey,
                builder: (_, s) => VpnProfilePage(id: s.pathParameters['id'] ?? ''),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

int _vmid(GoRouterState s) => int.tryParse(s.pathParameters['vmid'] ?? '') ?? 0;
