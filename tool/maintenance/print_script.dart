// Prints a maintenance script, for trying it out in a disposable container:
//
//   dart run tool/maintenance/print_script.dart check-refresh | docker exec -i test /bin/sh -s
//
// See tool/maintenance/README.md. Never point this at a production system.
import 'dart:io';

import 'package:gatget_node/core/maintenance/maintenance.dart';

void main(List<String> args) {
  UpdateMode mode(int i) => args.length > i && args[i] == 'system' ? UpdateMode.system : UpdateMode.regular;
  stdout.write(switch (args.firstOrNull) {
    'check' => buildCheckScript(refresh: false, mode: mode(1)),
    'check-refresh' => buildCheckScript(refresh: true, mode: mode(1)),
    'start' => buildStartScript(jobId: args[1], ident: args[2], planDigest: args[3], mode: mode(4)),
    'status' => buildStatusScript(args[1]),
    'identity' => buildIdentityScript(),
    'boot' => buildBootScript(),
    'ssh-server' => buildSshServerScript(),
    'restart' => buildRestartScript(ident: args[1], boot: args[2]),
    'readiness' => buildReadinessScript(),
    'checklist' => buildProxmoxChecklistScript(),
    'changelog' => buildChangelogScript(args[1]),
    _ => throw ArgumentError('see tool/maintenance/README.md'),
  });
}
