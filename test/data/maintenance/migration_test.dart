import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';
import 'package:gatget_node/data/maintenance/records.dart';

/// What version 0.4.0 stored: an own check of a container, an API check of
/// the node, a finished and an open installation, and an SSH assignment.
const _stored = '''
{"reports":{
  "guest/100":{"at":1766300000000,"ident":"aa","os":{"id":"debian","version":"12"},"pm":"apt","ct":true,
    "updates":[{"n":"openssl","f":"1","t":"2","s":true}],"reboot":"none"},
  "guest/101":{"at":1766300000000,"ident":"bb","os":{"id":"debian","version":"12"},"pm":"apt","updates":[],"reboot":"flagged"},
  "node/pve":{"at":1766300000000,"ident":"","os":{"id":"proxmox","version":"9.1.2"},"pm":"apt","api":true,
    "updates":[],"reboot":"newerKernel"},
  "broken":{"at":"?"}},
 "jobs":[
  {"id":"0123456789abcdef","key":"guest/100","name":"web","at":1766300000000,"ident":"aa","n":3,"result":"succeeded",
    "end":1766300060000,"left":0,"reboot":true},
  {"id":"fedcba9876543210","key":"node/pve","name":"pve","at":1766300000000,"ident":"cc","n":4,"result":"unknown"}],
 "links":{"node/pve":"host-1"}}''';

void main() {
  test('data of 0.4.0 is kept; what it could not know becomes unknown', () {
    for (final r in [
      MaintenanceRecords.decode(_stored),
      // Written and read again by this version.
      MaintenanceRecords.decode(MaintenanceRecords.decode(_stored).encode()),
    ]) {
      expect(r.reports.keys, unorderedEquals(['guest/100', 'guest/101', 'node/pve']));
      expect(r.reports['guest/100']!.updateCount, 1);
      // 0.4 also stored "none" when nothing could be determined.
      expect(r.reports['guest/100']!.reboot, RebootNeed.unknown);
      expect(r.reports['guest/101']!.reboot.advice, RestartAdvice.required);
      // The API only shows that a newer kernel is installed.
      expect(r.reports['node/pve']!.reboot, RebootNeed.kernelListed);
      expect(r.reports['node/pve']!.reboot.advice, RestartAdvice.recommended);
      expect(r.links, {'node/pve': 'host-1'});
      expect(r.jobs.first.reboot, RebootNeed.flagged);
      expect(r.jobs.first.result, JobResult.succeeded);
      // Still looked up on the system, never sent again.
      expect(r.jobs.last.isOpen, isTrue);
      expect(r.openJobOf('node/pve')?.id, 'fedcba9876543210');
    }
  });
}
