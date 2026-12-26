import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/files/file_host.dart';
import '../../data/ssh/ssh_host.dart';
import '../terminal/ssh_delete.dart';
import '../terminal/ssh_diagnosis_page.dart';
import '../terminal/ssh_host_page.dart';
import 'share_page.dart';

/// The pages about a connection, whatever way it goes. A container has none
/// of its own.
Future<FileHost?> editFileHost(BuildContext context, FileHost host) async => switch (host) {
  final SshHost h when h.container == null => openSshHostPage(context, host: h),
  final ShareHost h => openSharePage(context, kind: h.kind, host: h),
  _ => null,
};

Future<void> diagnoseFileHost(BuildContext context, FileHost host) async => switch (host) {
  final SshHost h => openSshDiagnosis(context, h),
  final ShareHost h => openShareDiagnosis(context, h),
  _ => null,
};

Future<bool> deleteFileHost(BuildContext context, WidgetRef ref, FileHost host) async => switch (host) {
  final SshHost h => deleteSshHost(context, ref, h),
  final ShareHost h => deleteShare(context, ref, h),
  _ => false,
};
