/// Files a Linux system, its sign-in or its data depend on. Changing them is
/// allowed, as it is for any administrator, but never in passing: the app
/// asks once more and says where. What must never go at all is refused
/// elsewhere (`FileOperations.checkRemovable`).
abstract final class CriticalPath {
  /// [real] is a path without links. The list is a help against slips and
  /// not complete: not being on it says nothing about a file.
  static bool matches(String real) {
    final parts = real.split('/');
    if (parts.contains('.ssh')) return true;
    if (_files.contains(real)) return true;
    var at = '';
    for (final p in parts.skip(1)) {
      at = '$at/$p';
      if (_trees.contains(at)) return true;
    }
    return false;
  }

  /// Whether something from the list lies below [real].
  static bool contains(String real) {
    final below = real == '/' ? real : '$real/';
    return _files.any((f) => f.startsWith(below)) || _trees.any((t) => t.startsWith(below));
  }

  static const _files = {
    // Who may sign in, and as whom.
    ...['/etc/passwd', '/etc/shadow', '/etc/group', '/etc/gshadow', '/etc/sudoers', '/etc/doas.conf', '/etc/subuid'],
    ...['/etc/subgid', '/etc/login.defs', '/etc/nsswitch.conf', '/etc/nologin', '/etc/shells'],
    // What it takes to start.
    ...['/etc/fstab', '/etc/crypttab', '/etc/inittab', '/etc/default/grub', '/etc/ld.so.conf', '/etc/ld.so.preload'],
    ...['/etc/modules', '/etc/environment', '/etc/profile', '/etc/crontab', '/etc/exports', '/etc/machine-id'],
    // What root starts by itself.
    ...['/etc/anacrontab', '/etc/bash.bashrc', '/etc/docker/daemon.json', '/etc/rc.local'],
    // The network, and with it this connection.
    ...['/etc/hosts', '/etc/hostname', '/etc/resolv.conf'],
  };

  /// These with everything in them.
  static const _trees = {
    ...['/bin', '/boot', '/dev', '/lib', '/lib32', '/lib64', '/libx32', '/proc', '/sbin', '/sys'],
    ...['/usr/bin', '/usr/lib', '/usr/lib32', '/usr/lib64', '/usr/libexec', '/usr/libx32', '/usr/sbin'],
    ...['/etc/init.d', '/etc/initramfs-tools', '/etc/kernel', '/etc/ld.so.conf.d', '/etc/lvm', '/etc/modprobe.d'],
    ...['/etc/netplan', '/etc/network', '/etc/NetworkManager', '/etc/pam.d', '/etc/pve', '/etc/security', '/etc/ssh'],
    ...['/etc/sudoers.d', '/etc/systemd', '/etc/udev', '/etc/zfs'],
    // What root starts by itself.
    ...['/etc/cron.d', '/etc/cron.daily', '/etc/cron.hourly', '/etc/cron.monthly', '/etc/cron.weekly'],
    ...['/etc/profile.d', '/var/spool/cron'],
    // Data that belongs to a running service.
    ...['/lib/apk', '/var/lib/containerd', '/var/lib/docker', '/var/lib/dpkg', '/var/lib/lxc', '/var/lib/mysql'],
    ...['/var/lib/pacman', '/var/lib/postgresql', '/var/lib/pve-cluster', '/var/lib/rpm', '/var/lib/systemd'],
    ...['/var/lib/vz/images', '/var/lib/vz/private'],
  };
}
