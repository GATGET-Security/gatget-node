import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../core/files/files.dart';
import '../data/files/container_command.dart';
import '../data/files/file_host.dart';
import '../data/files/sftp_fs.dart';
import '../data/files/share_exception.dart';
import '../l10n/generated/app_localizations.dart';
import 'context_ext.dart';

/// What went wrong with files, and what the user can do. `null` if [error]
/// is none of the file manager.
({String title, String hint})? describeFileError(AppLocalizations l, Object error) {
  if (error is ArchiveException) {
    return switch (error.problem) {
      ArchiveFault.damaged => (title: l.fmArchiveDamaged, hint: l.fmArchiveDamagedHint),
      ArchiveFault.incomplete => (title: l.fmArchiveDamaged, hint: l.fmArchiveIncompleteHint),
      ArchiveFault.hostile => (title: l.fmArchiveHostile, hint: l.fmArchiveHostileHint),
    };
  }
  if (error is TrashException) {
    return (
      title: l.fmTrashNoTitle,
      hint: switch (error.why) {
        NoTrash.notPrivate => l.fmTrashNotPrivate,
        NoTrash.otherDisk => l.fmTrashOtherDisk,
      },
    );
  }
  if (error is ShareException) return describeShareFailure(l, error.kind);
  if (error is! RemoteFsException) return null;
  final path = shown(error.path ?? '');
  return switch (error.kind) {
    FileFailure.notFound => (title: l.fmErrNotFound, hint: l.fmErrNotFoundHint(path)),
    FileFailure.permission => (title: l.fmErrPermission, hint: l.fmErrPermissionHint(path)),
    FileFailure.exists => (title: l.fmErrExists, hint: l.fmErrExistsHint(RemotePath.name(path))),
    FileFailure.noSpace => (title: l.fmErrNoSpace, hint: l.fmErrNoSpaceHint),
    FileFailure.readOnly => (title: l.fmErrReadOnly, hint: path),
    FileFailure.unsupported when error.detail == SftpConnection.noSftp => (
      title: l.fmErrNoSftp,
      hint: l.fmErrNoSftpHint,
    ),
    FileFailure.unsupported when error.detail == 'virtual' => (title: l.fmErrUnsupported, hint: l.fmSpaceVirtual),
    FileFailure.unsupported => (title: l.fmErrUnsupported, hint: path),
    FileFailure.lost => (title: l.fmErrLost, hint: l.fmErrLostHint),
    FileFailure.changed => (title: l.fmErrChanged, hint: l.fmErrChangedHint(path)),
    FileFailure.crossDevice => (title: l.fmErrCrossDevice, hint: l.fmErrCrossDeviceHint),
    FileFailure.mountPoint => (title: l.fmErrMount, hint: l.fmErrMountHint(path)),
    FileFailure.protected => (title: l.fmErrProtected, hint: l.fmErrProtectedHint(path)),
    FileFailure.intoItself => (title: l.fmErrIntoItself, hint: path),
    FileFailure.attributes => (
      title: l.fmErrAttributes,
      hint: error.detail == 'copied' ? l.fmErrAttributesCopied : l.fmErrAttributesHint,
    ),
    FileFailure.unsafe => (title: l.fmErrUnsafe, hint: l.fmConflictLargeHint(FileOperations.maxOverwrite ~/ (1 << 20))),
    FileFailure.incomplete => (title: l.fmErrIncomplete, hint: l.fmErrIncompleteHint),
    FileFailure.tooMany => (title: l.fmErrTooMany, hint: l.fmErrTooManyHint(FileOperations.maxEntries)),
    FileFailure.device => (title: l.fmErrDevice, hint: l.fmErrDeviceHint),
    FileFailure.deviceFull => (title: l.fmErrDeviceFull, hint: l.fmErrDeviceHint),
    FileFailure.cancelled => (title: l.fmCancelled, hint: ''),
    FileFailure.failed => (title: l.fmErrFailed, hint: path),
  };
}

({String title, String hint}) describeShareFailure(AppLocalizations l, ShareFailure kind) => switch (kind) {
  ShareFailure.unreachable => (title: l.errorConnectionTitle, hint: l.errorConnectionHint),
  ShareFailure.timeout => (title: l.errorTimeoutTitle, hint: l.errorConnectionHint),
  ShareFailure.wrongService => (title: l.shErrService, hint: l.shErrServiceHint),
  ShareFailure.outdated => (title: l.shErrOld, hint: l.shErrOldHint),
  ShareFailure.unsafe => (title: l.shErrUnsafe, hint: l.shErrUnsafeHint),
  ShareFailure.notEncrypted => (title: l.shErrPlain, hint: l.shErrPlainHint),
  ShareFailure.tampered => (title: l.shErrTampered, hint: l.shErrTamperedHint),
  ShareFailure.signIn => (title: l.errorAuthTitle, hint: l.shErrSignInHint),
  ShareFailure.passwordRequired => (title: l.shErrPassword, hint: l.shErrPasswordHint),
  ShareFailure.account => (title: l.shErrAccount, hint: l.shErrAccountHint),
  ShareFailure.guest => (title: l.shErrGuest, hint: l.shErrGuestHint),
  ShareFailure.forbidden => (title: l.shErrForbidden, hint: l.shErrForbiddenHint),
  ShareFailure.notFound => (title: l.shErrMissing, hint: l.shErrMissingHint),
  ShareFailure.certificate => (title: l.shErrCert, hint: l.shErrCertHint),
  ShareFailure.redirected => (title: l.shErrMoved, hint: l.shErrMovedHint),
  ShareFailure.tooManyRequests => (title: l.shErrBusy, hint: l.shErrBusyHint),
  ShareFailure.maintenance => (title: l.shErrMaintenance, hint: l.shErrMaintenanceHint),
  ShareFailure.folderGone => (title: l.shErrFolder, hint: l.shErrFolderHint),
  ShareFailure.lost => (title: l.fmErrLost, hint: l.shErrLostHint),
  ShareFailure.other => (title: l.errorConnectionTitle, hint: l.errorConnectionHint),
};

IconData shareErrorIcon(ShareFailure kind) => switch (kind) {
  ShareFailure.unreachable || ShareFailure.timeout || ShareFailure.lost => LucideIcons.wifiOff,
  ShareFailure.certificate ||
  ShareFailure.unsafe ||
  ShareFailure.outdated ||
  ShareFailure.notEncrypted ||
  ShareFailure.tampered => LucideIcons.shieldAlert,
  ShareFailure.signIn ||
  ShareFailure.passwordRequired ||
  ShareFailure.account ||
  ShareFailure.guest => LucideIcons.keyRound,
  ShareFailure.forbidden => LucideIcons.lock,
  _ => LucideIcons.circleAlert,
};

/// What stands for a connection where the letter of its name does not say
/// what it is.
IconData? hostIcon(FileHostKind kind) => switch (kind) {
  FileHostKind.smb => LucideIcons.hardDrive,
  FileHostKind.webdav => LucideIcons.cloud,
  FileHostKind.device => LucideIcons.smartphone,
  FileHostKind.container => LucideIcons.box,
  FileHostKind.ssh => null,
};

/// Why a container could not be opened through its node.
({String title, String hint}) describeContainerProblem(AppLocalizations l, ContainerProblem problem) =>
    switch (problem) {
      ContainerProblem.notHere => (title: l.ctErrNotHere, hint: l.ctErrNotHereHint),
      ContainerProblem.changed => (title: l.ctErrChanged, hint: l.ctErrChangedHint),
      ContainerProblem.stopped => (title: l.ctErrStopped, hint: l.ctStoppedBody),
      ContainerProblem.noServer => (title: l.ctErrNoServer, hint: l.ctErrNoServerHint),
      ContainerProblem.failed => (title: l.ctErrFailed, hint: l.ctErrFailedHint),
    };

IconData fileErrorIcon(FileFailure kind) => switch (kind) {
  FileFailure.lost => LucideIcons.wifiOff,
  FileFailure.permission || FileFailure.protected || FileFailure.readOnly => LucideIcons.lock,
  FileFailure.notFound => LucideIcons.fileQuestionMark,
  _ => LucideIcons.circleAlert,
};

const _config = {'conf', 'cfg', 'ini', 'yaml', 'yml', 'json', 'toml', 'env', 'list', 'sources', 'service', 'xml'};
const _text = {'txt', 'md', 'log', 'sh', 'py', 'pl', 'js', 'ts', 'css', 'html', 'csv', 'sql', 'php', 'bak'};
const _archive = {'zip', 'gz', 'tgz', 'xz', 'zst', 'bz2', 'tar', '7z', 'rar', 'deb', 'lzo', 'vma'};
const _picture = {'jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp', 'svg', 'heic', 'ico'};
const _disk = {'iso', 'img', 'qcow2', 'raw', 'vmdk'};

IconData fileIcon(RemoteFile f) {
  if (f.isDirectory) return f.type == RemoteFileType.link ? LucideIcons.folderSymlink : LucideIcons.folder;
  if (f.type == RemoteFileType.special) return LucideIcons.plug;
  if (!f.isFile) return LucideIcons.fileQuestionMark;
  if (f.type == RemoteFileType.link) return LucideIcons.fileSymlink;
  final ending = f.name.contains('.') ? f.name.split('.').last.toLowerCase() : '';
  if (_config.contains(ending)) return LucideIcons.fileCog;
  if (_text.contains(ending)) return LucideIcons.fileText;
  if (_archive.contains(ending)) return LucideIcons.fileArchive;
  if (_picture.contains(ending)) return LucideIcons.fileImage;
  if (_disk.contains(ending)) return LucideIcons.disc3;
  return LucideIcons.file;
}

/// Worth trying to open as text: everything except what surely is not.
bool mayBeText(RemoteFile f) {
  final ending = f.name.contains('.') ? f.name.split('.').last.toLowerCase() : '';
  return f.isFile &&
      !_archive.contains(ending) &&
      !_disk.contains(ending) &&
      (!_picture.contains(ending) || ending == 'svg');
}

/// Pictures the app can show itself.
bool isPicture(RemoteFile f) =>
    f.isFile && const {'jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp'}.contains(f.name.split('.').last.toLowerCase());

String fileKind(AppLocalizations l, RemoteFile f) => switch (f.type) {
  RemoteFileType.directory => l.fmKindFolder,
  RemoteFileType.file => l.fmKindFile,
  RemoteFileType.link => l.fmKindLink,
  RemoteFileType.special => l.fmKindSpecial,
};

String sortLabel(AppLocalizations l, FileSort s) => switch (s) {
  FileSort.name => l.name,
  FileSort.size => l.size,
  FileSort.modified => l.fmModified,
  FileSort.type => l.fmType,
};

/// Paths and permissions, in the letters of a terminal.
TextStyle monoStyle(BuildContext context) =>
    (context.text.bodySmall ?? const TextStyle()).copyWith(fontFamily: 'monospace', color: context.colors.textMuted);

/// What a directory of `importantPlaces` is for. `null` for others.
String? placeLabel(AppLocalizations l, String path) => switch (path) {
  '/' => l.fmPlaceRoot,
  '/etc' => l.fmPlaceEtc,
  '/etc/pve' => l.fmPlacePve,
  '/var/log' => l.fmPlaceLog,
  '/mnt' => l.fmPlaceMnt,
  '/opt' => l.fmPlaceOpt,
  '/srv' => l.fmPlaceSrv,
  '/home' => l.fmPlaceUsers,
  '/var/lib/vz' => l.fmPlaceVz,
  '/var/lib/docker/volumes' => l.fmPlaceDocker,
  '/volume1' || '/share' => l.fmPlaceNas,
  _ => null,
};

IconData placeIcon(String path) => switch (path) {
  '/' => LucideIcons.hardDrive,
  '/opt' => LucideIcons.package,
  '/srv' => LucideIcons.server,
  '/var/lib/docker/volumes' => LucideIcons.container,
  '/etc' || '/etc/pve' => LucideIcons.folderCog,
  '/var/log' => LucideIcons.scrollText,
  '/home' => LucideIcons.users,
  '/mnt' || '/volume1' || '/share' || '/var/lib/vz' => LucideIcons.database,
  _ => LucideIcons.folder,
};
