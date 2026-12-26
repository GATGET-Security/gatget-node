import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/files/file_host.dart';

Future<ShareHost?> openSharePage(BuildContext context, {required FileHostKind kind, ShareHost? host}) async => null;
Future<void> openShareDiagnosis(BuildContext context, ShareHost host) async {}
Future<bool> deleteShare(BuildContext context, WidgetRef ref, ShareHost host) async => false;
