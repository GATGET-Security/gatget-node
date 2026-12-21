import 'package:material_ui/material_ui.dart';

import '../core/proxmox/proxmox.dart';
import 'context_ext.dart';

/// Localized message for an [InputProblem].
String? problemText(BuildContext context, InputProblem? problem) {
  final l = context.l10n;
  return switch (problem) {
    null => null,
    InputProblem.required => l.vRequired,
    InputProblem.tooLong => l.vTooLong,
    InputProblem.outOfRange => l.vOutOfRange,
    InputProblem.invalidHostname => l.vHostname,
    InputProblem.invalidIp => l.vIp,
    InputProblem.invalidCidr => l.vCidr,
    InputProblem.invalidSshKey => l.vSshKey,
    InputProblem.passwordTooShort => l.vPasswordShort(minPasswordLength),
    InputProblem.passwordMismatch => l.vPasswordMismatch,
    InputProblem.httpsOnly => l.vHttpsOnly,
    InputProblem.invalidUrl => l.vUrl,
    InputProblem.invalidFileName => l.vFileName,
    InputProblem.invalidChecksum => l.vChecksum,
    InputProblem.invalidSnapshotName => l.vSnapshotName,
    InputProblem.newlineNotAllowed => l.vNewline,
    InputProblem.vmidTaken => l.vVmidTaken,
    InputProblem.invalidUserName => l.vUserName,
  };
}

/// Adapts a pure validation function to a [FormField] validator.
FormFieldValidator<String> validatorFor(BuildContext context, InputProblem? Function(String value) check) =>
    (value) => problemText(context, check(value ?? ''));

/// Range check with a localized message that names the limits.
FormFieldValidator<String> rangeValidator(BuildContext context, int min, int max) => (value) {
  final p = validateIntRange(value ?? '', min, max);
  if (p == InputProblem.outOfRange) return context.l10n.vRange(min, max);
  return problemText(context, p);
};
