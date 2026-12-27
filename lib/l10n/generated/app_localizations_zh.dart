// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get aboutTagline => '免费开源的 Proxmox VE 客户端';

  @override
  String get accChange => '更改';

  @override
  String get accConsole => '在 Proxmox 控制台中自行操作';

  @override
  String get accConsoleHint => '引导式替代方案：在那里启动 Proxmox 自带的升级，由你回答其提问。应用不会跟踪结果。';

  @override
  String accFirstTime(String node) {
    return '首次使用时，应用会请求访问节点 $node，该访问适用于其所有容器。';
  }

  @override
  String get accMatches => '似乎是此系统';

  @override
  String get accNewSsh => '新建 SSH 连接';

  @override
  String get accNewSshHint => '地址和名称已预先填写';

  @override
  String get accNoShell => '你已以 root 登录，但此节点的 Proxmox 控制台刚才未能打开可用的 shell。请几分钟后重试，或使用 SSH。';

  @override
  String get accNodeHint => '要安装更新，应用需要一次此节点的 root 权限，同时也涵盖其上的所有容器。';

  @override
  String accNodeRow(String node) {
    return '设置对 $node 的访问';
  }

  @override
  String accNodeRowHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '只需一次，适用于 $count 个容器');
    return '$_temp0';
  }

  @override
  String get accOrSsh => '或通过 SSH 长期使用';

  @override
  String accOtherHosts(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '其他 $count 个 SSH 主机');
    return '$_temp0';
  }

  @override
  String get accRootHint => '仅发送到你的 Proxmox 服务器，不会保存。在会话结束前有效，无需 SSH。';

  @override
  String get accRootPassword => 'root@pam 的密码';

  @override
  String get accSetUp => '设置访问';

  @override
  String accTitle(String name) {
    return '访问 $name';
  }

  @override
  String get accVia => '访问方式';

  @override
  String get accViaAgent => 'QEMU 客户机代理';

  @override
  String get accViaApi => 'Proxmox API（仅更新列表）';

  @override
  String accViaHost(String name, String address) {
    return 'SSH：$name（$address）';
  }

  @override
  String get accViaRoot => 'Proxmox 的 root 会话，无需 SSH';

  @override
  String get accViaSsh => 'SSH';

  @override
  String get accVmHint => '选择到此虚拟机的 SSH 连接。使用前，应用会将其网络地址 (MAC) 与虚拟机配置进行比对。';

  @override
  String get accessHint => '设置 root 密码、SSH 密钥，或两者都设置。';

  @override
  String actionDone(String action, String name) {
    return '$name：$action已完成';
  }

  @override
  String actionFailed(String action) {
    return '$action失败';
  }

  @override
  String get actionReboot => '重启';

  @override
  String get actionResume => '恢复';

  @override
  String get actionShutdown => '关机';

  @override
  String get actionStart => '启动';

  @override
  String get actionStop => '强制停止';

  @override
  String get actionStopHint => '相当于直接拔掉电源 – 未保存的数据可能会丢失。';

  @override
  String get actionSuspend => '暂停';

  @override
  String get actions => '操作';

  @override
  String activeServer(String name) {
    return '当前：$name';
  }

  @override
  String get add => '添加';

  @override
  String get addCommandTitle => '保存命令';

  @override
  String get addDemoServer => '添加演示服务器';

  @override
  String get addDemoServerHint => '模拟的 Homelab 环境，内含示例数据';

  @override
  String get addFavorite => '添加到收藏';

  @override
  String get addGib => '增加';

  @override
  String get addInterface => '添加网络接口';

  @override
  String get addServer => '添加服务器';

  @override
  String get addServerIntro => '直接连接到你的 Proxmox VE 服务器。没有云端，无需账号 – 数据只在此设备与你的服务器之间传输。';

  @override
  String get addressHelper => 'IP 地址或主机名，可附带端口（默认 8006）';

  @override
  String get addressInsecure => '不支持未加密的 HTTP。Proxmox 始终使用 HTTPS。';

  @override
  String get addressInvalid => '地址无效';

  @override
  String get addressLabel => '服务器地址';

  @override
  String get addressRequired => '请输入服务器地址';

  @override
  String get addresses => 'IP 地址';

  @override
  String get addressesNoAgent => '未报告任何地址。安装并启用 QEMU 客户机代理后，即可查看虚拟机的地址。';

  @override
  String get addressesNone => '未报告 IP 地址';

  @override
  String get addressesStopped => '启动实例后可查看其地址';

  @override
  String alertBackupFailed(String name) {
    return '$name 备份失败';
  }

  @override
  String alertBackupJobFailed(String node) {
    return '$node 上的备份作业失败';
  }

  @override
  String alertBackupOverdue(String name) {
    return '$name 的备份已逾期';
  }

  @override
  String get alertConnection => '无法连接服务器';

  @override
  String alertDiskFailed(String disk) {
    return '$disk：SMART 检查未通过';
  }

  @override
  String alertDiskTemperature(String disk) {
    return '$disk 温度过高';
  }

  @override
  String alertDiskWear(String disk, int used) {
    return '$disk：额定寿命已消耗 $used%';
  }

  @override
  String alertNodeOffline(String node) {
    return '节点 $node 已离线';
  }

  @override
  String get alertNodeOfflineHint => '无法通过此集群访问该节点上的实例';

  @override
  String alertStorageFull(String storage, String percent) {
    return '$storage 已使用 $percent';
  }

  @override
  String alertZfs(String pool, String health) {
    return 'ZFS 池 $pool 状态：$health';
  }

  @override
  String get alertsCollapse => '隐藏告警';

  @override
  String alertsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 条提示');
    return '$_temp0';
  }

  @override
  String alertsCritical(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 条告警');
    return '$_temp0';
  }

  @override
  String get alertsExpand => '显示告警';

  @override
  String alertsSummaryCritical(int count) {
    return '$count 条严重';
  }

  @override
  String alertsSummaryInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 条提示');
    return '$_temp0';
  }

  @override
  String alertsSummaryWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 条警告');
    return '$_temp0';
  }

  @override
  String allocated(String size) {
    return '已分配 $size';
  }

  @override
  String get alreadyDownloaded => '此存储中已有';

  @override
  String andMore(int count) {
    return '… 还有 $count 个';
  }

  @override
  String get appLockHint => '打开应用时需验证指纹、面容或设备 PIN';

  @override
  String get appLockTitle => '应用锁';

  @override
  String get appLockUnsupported => '此设备未设置屏幕锁定。';

  @override
  String get architecture => '架构';

  @override
  String archiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个归档', zero: '无归档');
    return '$_temp0';
  }

  @override
  String get archiveDelete => '删除归档';

  @override
  String get archiveDeleteBody => '该归档将被永久删除，之后无法恢复。';

  @override
  String get archiveDeleteHint => '永久删除此归档。';

  @override
  String get archiveDeleteProtected => '受保护的归档无法删除，请先取消保护。';

  @override
  String archiveDeleteTitle(String name) {
    return '删除 $name 的备份？';
  }

  @override
  String get archiveDeleted => '归档已删除';

  @override
  String get archiveEncrypted => '已加密';

  @override
  String get archiveProtect => '保护';

  @override
  String get archiveProtectHint => '绝不会被保留规则或清理操作删除。';

  @override
  String get archiveProtected => '受保护';

  @override
  String get archiveProtectedDone => '归档已设为受保护';

  @override
  String get archiveUnprotect => '取消保护';

  @override
  String get archiveUnprotectBody => '取消保护后，下一次备份运行或清理可能会按保留规则删除此归档。';

  @override
  String get archiveUnprotectHint => '之后保留规则可能会将其删除。';

  @override
  String get archiveUnprotectedDone => '已取消保护';

  @override
  String archivesSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个归档');
    return '$_temp0 · $size';
  }

  @override
  String get authApiToken => 'API 令牌';

  @override
  String get authMethodLabel => '登录方式';

  @override
  String get authPassword => '密码';

  @override
  String get back => '返回';

  @override
  String backupAllExcept(String ids) {
    return '除 $ids 外的全部';
  }

  @override
  String get backupAllGuests => '所有实例';

  @override
  String get backupAllNodes => '所有节点';

  @override
  String get backupComment => '备注';

  @override
  String get backupCoverageUnknown => '作业归属未知';

  @override
  String backupDone(String name) {
    return '$name 备份完成';
  }

  @override
  String get backupExcludeHint => '排除（可选）：';

  @override
  String get backupHealthFailed => '失败';

  @override
  String get backupHealthNoArchive => '无归档';

  @override
  String get backupHealthNotCovered => '无作业';

  @override
  String get backupHealthOk => '最新';

  @override
  String get backupHealthOverdue => '已逾期';

  @override
  String get backupHint => '快照模式，使用 zstd 压缩。实例会继续运行。';

  @override
  String get backupIncludeHint => '备份以下实例：';

  @override
  String get backupIncompleteNote => '部分备份数据无法读取（缺少权限或存储不可用）。这些部分会显示为未知 – 而不是缺失。';

  @override
  String backupJobDisable(String id) {
    return '禁用 $id';
  }

  @override
  String get backupJobDisabled => '已禁用';

  @override
  String backupJobDisabledDone(String id) {
    return '$id 已禁用';
  }

  @override
  String get backupJobEdit => '编辑作业';

  @override
  String backupJobEnable(String id) {
    return '启用 $id';
  }

  @override
  String backupJobEnabled(String id) {
    return '$id 已启用';
  }

  @override
  String get backupJobNew => '新建作业';

  @override
  String get backupJobOptions => '选项';

  @override
  String get backupJobSaved => '备份作业已保存';

  @override
  String backupJobStartedOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '已在 $count 个节点上启动备份');
    return '$_temp0 – 可在任务列表中查看进度。';
  }

  @override
  String get backupJobs => '备份作业';

  @override
  String get backupJobsUnreadable => '无法读取备份作业。读取需要 / 上的 Sys.Audit 权限。';

  @override
  String get backupLastRun => '上次运行';

  @override
  String backupLastTaskFailed(String when) {
    return '$when 备份失败';
  }

  @override
  String backupLatestArchive(String when, String storage) {
    return '最新：$when（$storage）';
  }

  @override
  String get backupModeSnapshot => '快照';

  @override
  String get backupModeStop => '停止';

  @override
  String get backupModeSuspend => '挂起';

  @override
  String get backupNextRun => '下次运行';

  @override
  String backupNextRuns(String times) {
    return '接下来：$times';
  }

  @override
  String get backupNoArchiveFound => '未找到归档';

  @override
  String get backupNoJobs => '尚无备份作业。没有作业，Proxmox 不会自动备份任何内容。';

  @override
  String get backupNoProblems => '未发现备份问题。';

  @override
  String get backupNoStorage => '此节点上没有可用的备份存储。';

  @override
  String get backupNoTargets => '未找到可用于备份的存储。';

  @override
  String backupOnNode(String node) {
    return '仅在 $node 上';
  }

  @override
  String get backupPickAtLeastOne => '请至少选择一个实例。';

  @override
  String get backupPickGuest => '要备份哪个实例？';

  @override
  String backupPool(String pool) {
    return '资源池 $pool';
  }

  @override
  String get backupPoolName => '资源池名称';

  @override
  String get backupProblemsOnly => '有问题';

  @override
  String get backupRecentRuns => '最近的备份任务';

  @override
  String backupRunNodes(String nodes) {
    return '节点：$nodes';
  }

  @override
  String get backupRunNow => '立即运行';

  @override
  String get backupRunNowBody => '按已保存的设置运行该作业一次。计划保持不变。';

  @override
  String backupRunNowTitle(String name) {
    return '立即运行“$name”？';
  }

  @override
  String get backupScheduleCustom => '计划（Proxmox 格式）';

  @override
  String get backupScheduleHelp => '例如 03:00 · mon..fri 22:30 · sat,sun 04:00';

  @override
  String get backupScheduleLabel => '计划';

  @override
  String get backupSchedulePreviewUnavailable => '无法预览此计划 – Proxmox 会在保存时进行检查。';

  @override
  String backupScheduleZone(String zone) {
    return 'Proxmox 按服务器时区（$zone）运行该计划；上方显示的是本设备的时间。';
  }

  @override
  String get backupSelectAll => '全部';

  @override
  String get backupSelectInclude => '所选';

  @override
  String get backupSelectPool => '资源池';

  @override
  String get backupSelection => '实例';

  @override
  String get backupStatusExplained => '“最新”表示存在近期的归档。能否还原，只有经 Proxmox Backup Server 验证的归档才能确认。只有当任务仅涉及单个实例时，失败才会归到该实例。';

  @override
  String get backupTabArchives => '归档';

  @override
  String get backupTabGuests => '实例';

  @override
  String get backupTabJobs => '作业';

  @override
  String get backupTarget => '目标存储';

  @override
  String get backupTargets => '备份目标';

  @override
  String get backupTimezone => '时区';

  @override
  String backupTitle(String name) {
    return '备份 $name';
  }

  @override
  String get backups => '备份';

  @override
  String balloonAboveMemory(int balloon) {
    return '最小内存（Ballooning，$balloon MiB）大于新的内存大小。请先在 Web 界面中将其调低。';
  }

  @override
  String get bootCdFirst => 'CD/ISO 优先';

  @override
  String get bootCdFirstHint => '始终从 ISO 启动；安装完成后请更改';

  @override
  String get bootDiskFirst => '磁盘优先';

  @override
  String get bootDiskFirstHint => '仅在磁盘为空时启动安装程序';

  @override
  String get bootOrder => '引导顺序';

  @override
  String bridge(String bridge) {
    return '网桥 $bridge';
  }

  @override
  String get bridgeLabel => '网桥';

  @override
  String get browserVpnAnyway => '仍然打开浏览器';

  @override
  String get browserVpnBody => '此 VPN 仅供 GATGET Node 使用。浏览器只有在家中或通过其他 VPN 才能访问服务器。应用内的控制台在此仍可使用。';

  @override
  String get browserVpnConsole => '在应用中打开控制台';

  @override
  String get browserVpnTitle => '浏览器无法使用此 VPN';

  @override
  String get cancel => '取消';

  @override
  String certChangedBody(String host) {
    return '$host 的证书与之前信任的证书不同。证书续期后会出现这种情况 – 遭到攻击时也会。只有证书是你自己更换的，才应继续。';
  }

  @override
  String get certChangedTitle => '证书已更改';

  @override
  String get certCompareHint => '请与 Proxmox Web 界面中的指纹进行比对：节点 → 系统 → 证书。';

  @override
  String get certExpired => '已过期';

  @override
  String get certFingerprint => 'SHA-256 指纹';

  @override
  String get certIssuer => '颁发者';

  @override
  String get certReviewAction => '核对证书';

  @override
  String certReviewBody(String host) {
    return '$host 使用的证书并非由已知机构签发。这对 Proxmox 来说很正常，它在安装时会创建自签名证书。';
  }

  @override
  String get certReviewTitle => '信任此证书？';

  @override
  String get certSelfSigned => '自签名';

  @override
  String get certSubject => '颁发给';

  @override
  String get certTrust => '信任并连接';

  @override
  String get certTrustNew => '信任新证书';

  @override
  String get certType => '类型';

  @override
  String certUnconfirmedBody(String host) {
    return '$host 已保存，但此证书从未经过确认，也没有已知机构签名。如果服务器之前使用受信任的证书，可能有人正在拦截连接。继续之前请核对指纹。';
  }

  @override
  String get certValidUntil => '有效期至';

  @override
  String get certificatePinned => '已固定 – 仅接受与此完全一致的证书：';

  @override
  String get certificateSystemTrusted => '使用系统信任的证书（例如 Let’s Encrypt）。未固定任何证书。';

  @override
  String get certificatesEmpty => '尚未添加服务器';

  @override
  String get certificatesIntro => '自签名证书在首次使用时获得信任，之后会被固定。如果服务器之后出示了不同的证书，GATGET Node 会拒绝连接并向你确认。';

  @override
  String get certificatesSubtitle => '受信任的服务器证书';

  @override
  String get certificatesTitle => '证书';

  @override
  String get checksum => '校验和';

  @override
  String get checksumHint => 'Proxmox 会在下载后校验文件，如果校验和不匹配则删除该文件。';

  @override
  String get checksumOptional => '校验和（推荐）';

  @override
  String get chooseTemplate => '选择模板';

  @override
  String get clear => '清空';

  @override
  String get clearFilters => '清除筛选';

  @override
  String get clone => '克隆';

  @override
  String cloneDone(String name, int vmid) {
    return '$name（$vmid）已创建';
  }

  @override
  String get cloneHint => '创建完整副本';

  @override
  String get cloneMode => '克隆类型';

  @override
  String cloneOf(String name) {
    return '克隆 $name';
  }

  @override
  String get cloneRunningHint => '实例正在运行。只有在存储支持快照时，才能克隆运行中的容器。';

  @override
  String get cloneTemplateHint => '从此模板创建实例';

  @override
  String cloneTitle(String name, int vmid) {
    return '将 $name 克隆到 $vmid';
  }

  @override
  String get close => '关闭';

  @override
  String get commandInserted => '已插入。按 Enter 键运行。';

  @override
  String get commandLabel => '名称';

  @override
  String get commandNoSecrets => '仅限一行。请勿在此保存密码或令牌；已保存的命令不会加密。';

  @override
  String get commandText => '命令';

  @override
  String get configSaved => '配置已保存';

  @override
  String get configSavedRunning => '已保存。部分更改可能要重启后才会生效。';

  @override
  String get configuration => '配置';

  @override
  String get configurationHint => 'CPU、内存、磁盘、网络';

  @override
  String get confirm => '确认';

  @override
  String confirmActionTitle(String action, String name) {
    return '对 $name 执行“$action”？';
  }

  @override
  String get confirmShutdownBody => '将请求客户机系统正常关机。其服务将不可用。';

  @override
  String get confirmStopBody => '实例会立即关闭，就像拔掉电源一样。未保存的数据可能会丢失。';

  @override
  String get confirmSuspendBody => '虚拟机会暂停并保留内存内容。在恢复之前，服务不可用。';

  @override
  String confirmTarget(String server, String node) {
    return '服务器：$server · 节点：$node';
  }

  @override
  String get connect => '连接';

  @override
  String get console => '控制台';

  @override
  String containerCreated(String name) {
    return '容器 $name 已创建';
  }

  @override
  String get containerTemplate => 'CT 模板';

  @override
  String get copied => '已复制';

  @override
  String copiedValue(String value) {
    return '已复制 $value';
  }

  @override
  String get copy => '复制';

  @override
  String get cores => 'CPU 核心';

  @override
  String coresCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 核');
    return '$_temp0';
  }

  @override
  String get cpu => 'CPU';

  @override
  String get cpuAndMemory => 'CPU 和内存';

  @override
  String get cpuLastHour => 'CPU · 最近一小时';

  @override
  String get create => '创建';

  @override
  String get createBackup => '立即备份';

  @override
  String createContainerTitle(int vmid, String name) {
    return '创建容器 $vmid（$name）';
  }

  @override
  String get createInstance => '创建';

  @override
  String get createTaskHint => 'Proxmox 以任务形式执行创建操作。你可以查看进度和日志；在 Proxmox 确认之前，不会显示为已完成。';

  @override
  String createVmTitle(int vmid, String name) {
    return '创建虚拟机 $vmid（$name）';
  }

  @override
  String get created => '创建时间';

  @override
  String get credentialsIdentityChanged => '地址、端口、用户或登录方式已更改：请重新输入凭据。已保存的凭据只会用于输入时所对应的目标。';

  @override
  String get ctAccessBody => '通过到 Proxmox 主机的 SSH 连接，即可管理其容器中的文件，无需在每个容器中设置 SSH。支持读取和写入。';

  @override
  String get ctAccessSafe => '不会在容器中安装或更改任何内容，也不会打开端口。应用只在你打开的容器内操作。';

  @override
  String get ctAccessTitle => '通过 Proxmox 访问容器文件';

  @override
  String get ctConsole => '容器控制台';

  @override
  String get ctErrChanged => '这是另一个容器';

  @override
  String get ctErrChangedHint => '使用此编号的容器与你之前打开的不同。未打开任何内容。';

  @override
  String get ctErrFailed => '无法打开该容器';

  @override
  String get ctErrFailedHint => '主机未说明原因。请重试；容器控制台可能会显示更多信息。';

  @override
  String get ctErrNoServer => '容器中缺少文件访问组件';

  @override
  String get ctErrNoServerHint =>
      '其中未安装所需的程序（sftp-server）。它属于 OpenSSH，例如 Debian、Ubuntu 和 Alpine 的 openssh-sftp-server 软件包。无需运行 SSH 服务。应用不会自行安装任何内容。';

  @override
  String get ctErrNotHere => '容器不在此主机上';

  @override
  String get ctErrNotHereHint => '它可能已迁移到其他节点或被删除。未打开任何内容。';

  @override
  String get ctErrStopped => '容器未运行';

  @override
  String get ctGone => '服务器上已没有此容器。';

  @override
  String get ctLookAgain => '重新查找';

  @override
  String get ctNoConfig => '无法检查该容器';

  @override
  String get ctNoMarks => '无法将此容器与其他容器区分开。为避免误操作，未打开它。';

  @override
  String ctNoNodeBody(String node, String name) {
    return '要通过 Proxmox 打开 $name 的文件，应用需要到其主机 $node 的 SSH 连接。';
  }

  @override
  String ctNoNodeTitle(String node) {
    return '缺少到 $node 的 SSH';
  }

  @override
  String get ctOff => '关';

  @override
  String get ctOffHint => '关闭后，容器只能通过各自的 SSH 连接打开。容器内不会有任何变化。';

  @override
  String ctOffer(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '有 $count 个容器可通过 Proxmox 打开');
    return '$_temp0';
  }

  @override
  String get ctOn => '开';

  @override
  String get ctOpenVia => '通过 Proxmox 打开文件';

  @override
  String get ctOwnSsh => '使用容器自己的 SSH';

  @override
  String ctReplaced(int vmid) {
    return 'CT $vmid 与上次不是同一个容器，其历史和收藏将重新开始。';
  }

  @override
  String get ctRiskBackup => '回收站和历史版本能挽回许多失误，但不能代替备份。';

  @override
  String get ctRiskLoss => '删除或覆盖的内容可能永久丢失。';

  @override
  String get ctRiskOutage => '错误的更改可能损坏服务或导致容器无法启动。';

  @override
  String get ctRiskRoot => '你以 root 身份操作：容器不会阻止任何操作，包括对系统文件的操作。';

  @override
  String get ctRiskTitle => '你需要了解';

  @override
  String get ctStoppedBody => '只有在容器运行时才能打开其文件。应用不会自行启动它。';

  @override
  String ctStoppedTitle(String name) {
    return '$name 已停止';
  }

  @override
  String get ctToContainer => '前往容器';

  @override
  String get ctTurnOff => '关闭';

  @override
  String get ctTurnOn => '开启';

  @override
  String get ctUnderstood => '我已了解，并对自己的更改负责';

  @override
  String get ctVia => '通过 Proxmox';

  @override
  String ctViaHint(String node) {
    return '使用到 $node 的 SSH 连接，无需登录容器';
  }

  @override
  String get ctWeakBody => '它没有可供应用识别的网卡。如果以后其他容器使用了它的编号，应用可能无法察觉。';

  @override
  String ctWeakTitle(String name) {
    return '这是正确的容器吗：$name？';
  }

  @override
  String ctWhere(int vmid, String node) {
    return '$node 上的 CT $vmid';
  }

  @override
  String get dashAllHidden => '所有卡片都已隐藏。';

  @override
  String get dashCustomize => '自定义概览';

  @override
  String get dashCustomizeHint => '拖动卡片调整顺序，隐藏不需要的卡片。在概览中长按卡片即可直接移动。问题提示始终显示在顶部。';

  @override
  String get dashReset => '恢复默认布局';

  @override
  String dashShowCard(String card) {
    return '显示$card';
  }

  @override
  String dataAsOf(String time) {
    return '数据截至 $time';
  }

  @override
  String dateAt(String date, String time) {
    return '$date $time';
  }

  @override
  String get decrease => '减少';

  @override
  String get delete => '删除';

  @override
  String get deleteCommandTitle => '删除此命令？';

  @override
  String get deleteGuest => '删除';

  @override
  String get deleteGuestBackupsKept => '现有备份会保留。';

  @override
  String get deleteGuestBody => '此操作无法撤销。';

  @override
  String get deleteGuestDisks => '此实例的所有磁盘都会被删除，包括未引用的磁盘。';

  @override
  String get deleteGuestHint => '删除实例及其磁盘';

  @override
  String get deleteGuestJobs => '该实例会从备份作业、复制和 HA 中移除。';

  @override
  String deleteGuestTitle(String name) {
    return '删除 $name？';
  }

  @override
  String get deleteNeedsStop => '只能删除已停止的实例，请先将其关机。';

  @override
  String get deleteNeedsStopShort => '请先停止实例';

  @override
  String get deletePermanently => '永久删除';

  @override
  String get deleteServerBody => '该连接及其已保存的凭据会从此设备中移除。服务器上不会有任何改动。';

  @override
  String deleteServerTitle(String name) {
    return '移除 $name？';
  }

  @override
  String get deleteSnapshot => '删除快照';

  @override
  String get deleteSnapshotBody => '删除后将无法再回到此状态。';

  @override
  String get deleteSnapshotHint => '当前状态不受影响';

  @override
  String deleteSnapshotTitle(String snapshot) {
    return '删除快照 $snapshot？';
  }

  @override
  String get demoBadge => '演示';

  @override
  String get demoServerSubtitle => '演示 · 模拟的 Homelab';

  @override
  String get descriptionOptional => '描述（可选）';

  @override
  String get dgAgain => '再次检查';

  @override
  String get dgAllGood => '一切正常：连接、登录和文件访问。';

  @override
  String get dgCancelled => '未登录';

  @override
  String get dgCancelledHint => '没有密码，检查到此为止。到目前为止一切正常。';

  @override
  String get dgDisabled => 'SSH 服务已停用：未运行，也不会随系统启动。';

  @override
  String get dgFailed => '失败';

  @override
  String get dgInside => '在系统内部查看';

  @override
  String get dgInsideFailed => '无法查看系统内部。';

  @override
  String get dgInsideNoChange => '应用仅查看，未更改任何内容。';

  @override
  String get dgInsideNothing => '那里的 SSH 正在运行，设置中也没有阻碍。原因可能是网络、防火墙或登录信息。';

  @override
  String dgInsideTitle(String name) {
    return '在 $name 中看到';
  }

  @override
  String get dgInsideUnknown => '那里有 SSH 服务器，但无法确定它是否在运行。';

  @override
  String get dgNoKeys => '服务器不提供密钥登录';

  @override
  String get dgNoKeysHint => '它只列出其他方式，例如密码。有些服务器要求依次完成多个步骤。';

  @override
  String get dgNoPasswords => '服务器不提供密码登录';

  @override
  String get dgNoPasswordsHint => '它只列出其他方式，例如私钥。有些服务器要求依次完成多个步骤。';

  @override
  String get dgNoSftp => 'SSH 服务器未设置 SFTP 文件访问。';

  @override
  String get dgNotInstalled => '未安装 SSH 服务器。';

  @override
  String get dgNotRunning => 'SSH 服务未运行。';

  @override
  String get dgOk => '正常';

  @override
  String dgOtherAddress(String name) {
    return '$name 的地址不同';
  }

  @override
  String dgOtherAddressHint(String saved, String found) {
    return '此连接指向 $saved，但 Proxmox 报告该系统的地址为 $found。地址可能已更改。更改后需要重新确认主机密钥。';
  }

  @override
  String dgOtherPort(String ports, int port) {
    return '那里的 SSH 使用端口 $ports，而此连接使用端口 $port。';
  }

  @override
  String get dgRefused => '服务器拒绝登录';

  @override
  String get dgRefusedKey => '服务器接受密钥登录，但不接受此用户使用该密钥。';

  @override
  String get dgRefusedPassword => '服务器接受密码登录，但不接受此用户名和密码的组合。';

  @override
  String get dgRefusedRoot => '许多系统只允许 root 使用密钥登录。服务器没有说明这里是否如此。';

  @override
  String get dgRootKeysOnly => 'root 只能使用密钥登录，不能使用密码。';

  @override
  String get dgRootNever => '不允许 root 通过 SSH 登录。';

  @override
  String get dgStepFiles => '文件访问 (SFTP)';

  @override
  String get dgStepGreeting => 'SSH 有响应';

  @override
  String get dgStepName => '已找到地址';

  @override
  String dgStepPort(int port) {
    return '端口 $port 可访问';
  }

  @override
  String dgStepSignIn(String user) {
    return '以 $user 身份登录';
  }

  @override
  String get dgTitle => '检查 SSH 连接';

  @override
  String dgUseAddress(String address) {
    return '使用 $address';
  }

  @override
  String get dgViaHint => '无需容器内的 SSH。';

  @override
  String get diagnosticsClear => '清空日志';

  @override
  String get diagnosticsClearConfirm => '删除此设备上的所有诊断记录？';

  @override
  String get diagnosticsCleared => '日志已清空';

  @override
  String get diagnosticsCopied => '报告已复制到剪贴板';

  @override
  String get diagnosticsCopy => '复制报告';

  @override
  String get diagnosticsEmpty => '暂无记录。';

  @override
  String diagnosticsErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个错误', zero: '无错误');
    return '$_temp0';
  }

  @override
  String diagnosticsEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 条记录');
    return '$_temp0';
  }

  @override
  String get diagnosticsIntro => '应用会记录一份简短的日志，包含连接、网络和终端事件以及错误，且仅保存在此设备上。不会自动发送任何内容：是否分享报告由你决定。';

  @override
  String get diagnosticsPreview => '最新记录';

  @override
  String get diagnosticsPrivacy => '保存前已脱敏：不含密码、令牌、地址，不含服务器、节点或客户机名称，也不含终端的输入或输出。';

  @override
  String get diagnosticsReportSubject => 'GATGET Node 诊断';

  @override
  String get diagnosticsShare => '分享报告';

  @override
  String get diagnosticsSubtitle => '用于反馈问题的本地错误日志';

  @override
  String get diagnosticsTitle => '诊断';

  @override
  String get disabled => '已禁用';

  @override
  String get disk => '磁盘';

  @override
  String get diskCapacity => '容量';

  @override
  String get diskDevice => '设备';

  @override
  String diskResized(String disk) {
    return '$disk 已扩容';
  }

  @override
  String get diskSerial => '序列号';

  @override
  String get diskSize => '磁盘大小（GiB）';

  @override
  String get diskTemperature => '温度';

  @override
  String get diskUnknown => '未知';

  @override
  String get diskUsedAs => '用途';

  @override
  String get diskWear => '磨损';

  @override
  String get disks => '磁盘';

  @override
  String get dkActionBusy => '此系统上已有更改正在进行。请等待其完成。';

  @override
  String get dkActionFailed => 'Docker 无法执行此操作';

  @override
  String get dkActionUnknown => '没有响应';

  @override
  String get dkActionUnknownHint => '不确定该操作是否已执行。系统响应后，列表会显示当前状态。不会重复发送。';

  @override
  String dkActionsFor(String name) {
    return '$name 的操作';
  }

  @override
  String get dkAllCurrent => '镜像均为最新';

  @override
  String get dkAnonymous => '未命名';

  @override
  String get dkAreaHint => '容器和 Compose 项目';

  @override
  String get dkAreaNone => '尚未发现装有 Docker 的系统';

  @override
  String get dkAskAuth => '镜像仓库要求登录，或该镜像已不存在';

  @override
  String get dkAskLimit => '镜像仓库正在限制请求。请稍后重试。';

  @override
  String get dkAskMissing => '镜像仓库不再提供此标签';

  @override
  String get dkAskNetwork => '镜像仓库没有响应';

  @override
  String get dkAskSkipped => '未检查：耗时过长。请重新检查。';

  @override
  String get dkAskTool => '检查需要系统上有 curl 或 docker buildx';

  @override
  String get dkAsking => '正在查询镜像仓库 …';

  @override
  String get dkBlockAutoRemove => '此容器停止时会自动删除（--rm），无法保留以便回退。';

  @override
  String get dkBlockCompose => '此容器属于 Compose 项目。请更新该项目。';

  @override
  String get dkBlockConfig => 'Docker Compose 无法读取此项目的文件。请在系统上检查。';

  @override
  String get dkBlockFilesDiffer => '此项目的容器使用了不同的 Compose 文件启动。请先用同一组文件启动一次。';

  @override
  String get dkBlockFilesMissing => 'Compose 文件不在项目启动时的位置。可能由某个管理工具保存；请在该工具中更新项目。';

  @override
  String get dkBlockGone => '此容器或项目已不存在。';

  @override
  String get dkBlockKept => '上次更新前的版本仍被保留。如果一切正常，请先移除它。';

  @override
  String get dkBlockLeftover =>
      '之前的更改被中断（例如断电），留下了第二个容器：名称以 .gatget-new 或 .gatget-swap 结尾，或以 12 个字符加 _ 开头（Compose）。请先在系统上查看并将其删除。';

  @override
  String get dkBlockManaged => '此容器由其他程序管理。请在该程序中更新。';

  @override
  String get dkBlockName => '应用无法处理此容器或服务的名称。';

  @override
  String get dkBlockNetwork => '此容器与其他容器共享网络或进程。单独替换可能使它们断开。';

  @override
  String get dkBlockNoCompose => '此系统缺少 Docker Compose 或版本过旧。';

  @override
  String get dkBlockNoCurl => '这需要系统上有 curl。应用不会自行安装任何内容。';

  @override
  String get dkBlockNoPrevious => '没有可回退的先前版本。';

  @override
  String get dkBlockNothing => '一切均为最新。';

  @override
  String get dkBlockPreview => 'Compose 无法事先说明此次更新会更改什么。请直接在系统上更新此项目。';

  @override
  String get dkBlockResources => '此项目的某个网络或卷在 Compose 文件中的定义与启动时不同。Compose 会删除并重新创建它。请先在系统上检查。';

  @override
  String get dkBlockSameImage => '多个服务使用同一镜像，但版本不同。回退也会让其他服务使用旧版本。';

  @override
  String get dkBlockServiceGone => '某个正在运行的服务已不在 Compose 文件中。请先在系统上处理。';

  @override
  String get dkBlockSideEffects => '此次更新还会启动或替换当前未运行的容器。请先在系统上检查此项目。';

  @override
  String get dkBlockStopped => '当前未运行。请先启动，以便应用判断新版本是否正常。';

  @override
  String get dkBlockUntrusted => '应用无法确定此项目的 Compose 文件来源：它们可能被某个容器修改过。应用不会执行这些文件。';

  @override
  String get dkBlockVolumes => '此容器使用了无法安全沿用的未命名卷。';

  @override
  String get dkCheckUpdates => '检查镜像更新';

  @override
  String get dkContainerId => '容器 ID';

  @override
  String get dkContainers => '容器';

  @override
  String dkContainersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个容器');
    return '$_temp0';
  }

  @override
  String get dkCpuLimit => 'CPU 限制';

  @override
  String get dkDenied => '所用账户无权访问此系统上的 Docker。需要 root。';

  @override
  String get dkDown => 'Docker 已安装，但其服务没有响应。';

  @override
  String get dkEmpty => '没有容器';

  @override
  String dkExited(int code) {
    return '以错误 $code 退出';
  }

  @override
  String get dkFailDaemon => 'Docker 没有响应。未做任何更改。';

  @override
  String get dkFailPull => '无法下载新镜像。容器保持不变并继续运行。';

  @override
  String get dkFailRecreate => 'Docker 无法替换某个容器。输出中有原因。请检查哪些容器正在运行。';

  @override
  String get dkFailUndone => '新容器未能启动。已恢复使用先前的容器。';

  @override
  String get dkFailUnhealthy => '容器已替换，但至少有一个运行不正常。请查看其日志，或回退到先前版本。';

  @override
  String get dkFiles => 'Compose 文件';

  @override
  String get dkImageId => '镜像 ID';

  @override
  String dkImageUpdates(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个镜像更新');
    return '$_temp0';
  }

  @override
  String get dkImages => '镜像';

  @override
  String get dkImgLocal => '在此系统上构建或载入';

  @override
  String get dkImgPinned => '固定到特定镜像';

  @override
  String get dkImgPulled => '较新的镜像已下载';

  @override
  String get dkInternal => '仅内部';

  @override
  String get dkJobGoBackHint => '查看日志，或回退到先前版本';

  @override
  String get dkJobPlanChanged => '期间发生了变化';

  @override
  String get dkJobPlanChangedHint => '镜像、容器或 Compose 文件已不是您确认时的状态。正在运行的容器未受影响。请重新开始以查看当前状态。';

  @override
  String get dkJobRestoreFailed => '回退失败';

  @override
  String get dkJobRestored => '先前版本已重新运行';

  @override
  String get dkJobRestoredHint => '您离开的版本会保留，以便再次切换回去。';

  @override
  String get dkJobRestoring => '正在回退到先前版本';

  @override
  String get dkJobStillStarting => '等待结束时健康检查尚未完成。请几分钟后再查看。';

  @override
  String get dkJobUpdated => '容器已更新';

  @override
  String get dkJobUpdatedHint => '新容器正在运行。先前版本已保留。';

  @override
  String get dkKept => '先前版本';

  @override
  String get dkKeptHint => '上次更新前的版本，已停止并保留';

  @override
  String get dkKeptImage => '保留以便回退';

  @override
  String get dkLoading => '正在读取 Docker …';

  @override
  String get dkLogs => '日志';

  @override
  String get dkLogsEmpty => '此容器没有任何输出';

  @override
  String get dkLogsFollow => '跟踪';

  @override
  String get dkLogsMore => '显示更多';

  @override
  String dkLook(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '在 $count 个系统上查找 Docker');
    return '$_temp0';
  }

  @override
  String get dkLookHint => '检查尚未查询过 Docker 的系统。不会安装或更改任何内容。';

  @override
  String dkManaged(String name) {
    return '由 $name 管理';
  }

  @override
  String get dkMemoryLimit => '内存限制';

  @override
  String get dkMounts => '数据';

  @override
  String get dkNetworks => '网络';

  @override
  String get dkNeverStarted => '从未启动';

  @override
  String get dkNoCli => 'Docker 正在此处运行，但缺少“docker”命令。应用需要该命令。';

  @override
  String get dkNone => '此系统上没有 Docker。应用不会安装它。';

  @override
  String get dkNotAsked => '尚未检查镜像更新';

  @override
  String dkNoteAlso(String names) {
    return 'Compose 还会替换或重启：$names';
  }

  @override
  String get dkNoteData => '卷和数据保持不变。不会删除任何内容。';

  @override
  String get dkNoteDowntime => '这些容器会被替换，期间短暂不可用。';

  @override
  String dkNoteDrift(String names) {
    return '自上次启动后 Compose 文件中有更改，将一并应用：$names';
  }

  @override
  String get dkNoteKeepContainer => '当前容器会停止并保留，以便回退。';

  @override
  String get dkNoteKeepImage => '当前镜像会保留，以便回退。';

  @override
  String get dkNoteRelease => '应用无法得知新版本是否需要手动步骤。如有疑问，请先阅读其发行说明。';

  @override
  String get dkNoteRestoreData => '数据不会随之回退。如果新版本转换了数据库，旧版本可能无法启动。此时需要使用备份恢复。';

  @override
  String get dkNoteRestoreSwap => '当前运行的版本会保留，以便再次切换回来。';

  @override
  String dkNoteSpace(String free) {
    return 'Docker 存放镜像的位置仅剩 $free';
  }

  @override
  String get dkNothingDeleted => '应用绝不会删除镜像、卷或网络';

  @override
  String get dkNothingHere => '这里没有内容';

  @override
  String get dkPhaseReplacing => '正在替换容器';

  @override
  String get dkPlanLoading => '正在检查会有哪些更改 …';

  @override
  String get dkPodman => '此处响应的是 Podman 而非 Docker。应用不对其进行管理。';

  @override
  String get dkPortInside => '仅容器之间';

  @override
  String get dkPortLocal => '仅系统本机';

  @override
  String get dkPortPublic => '可从网络访问';

  @override
  String get dkPorts => '端口';

  @override
  String get dkPrivileged => '此容器对系统拥有完全权限。';

  @override
  String dkProblems(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个有问题');
    return '$_temp0';
  }

  @override
  String get dkProject => 'Compose 项目';

  @override
  String get dkProjectAsWhole => 'Compose 项目会作为整体更新。';

  @override
  String get dkReadOnly => '只读';

  @override
  String get dkRemoveKept => '移除';

  @override
  String get dkRemoveKeptHint => '之后将无法从这里回退到该版本。其镜像和卷仍保留在系统上。';

  @override
  String get dkRemoveKeptTitle => '移除先前版本？';

  @override
  String get dkRestart => '重启';

  @override
  String get dkRestartHint => '期间会短暂不可用。';

  @override
  String get dkRestartPolicy => '重启策略';

  @override
  String dkRestartTitle(String name) {
    return '重启 $name？';
  }

  @override
  String get dkRestarting => '反复重启';

  @override
  String get dkRestarts => '自动重启次数';

  @override
  String get dkRestore => '先前版本 …';

  @override
  String get dkRestoreNow => '立即回退';

  @override
  String dkRestoreTitle(String name) {
    return '回退到 $name 的先前版本？';
  }

  @override
  String get dkRootless => 'Docker 在此以无 root 方式为单个用户运行，应用不管理它。';

  @override
  String dkRunningOf(int running, int total) {
    return '$running/$total 正在运行';
  }

  @override
  String get dkSingle => '独立容器';

  @override
  String get dkSocket => '此容器可以控制 Docker，从而控制整个系统。';

  @override
  String get dkStartedAt => '启动时间';

  @override
  String get dkStarting => '正在启动';

  @override
  String get dkStop => '停止';

  @override
  String get dkStopHint => '将保持停止，直到您再次启动。数据会保留。';

  @override
  String dkStopTitle(String name) {
    return '停止 $name？';
  }

  @override
  String get dkStoppedAt => '停止时间';

  @override
  String dkSystems(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个系统装有 Docker');
    return '$_temp0';
  }

  @override
  String get dkUnavailable => 'Docker 不可用';

  @override
  String dkUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个无法检查');
    return '$_temp0';
  }

  @override
  String get dkUnhealthy => '不健康';

  @override
  String get dkUnused => '未使用';

  @override
  String get dkUpdate => '更新 …';

  @override
  String get dkUpdateAvailable => '有可用更新';

  @override
  String dkUpdateNamed(String name) {
    return '更新 $name …';
  }

  @override
  String get dkUpdateNow => '立即更新';

  @override
  String get dkUpdateShort => '更新';

  @override
  String dkUpdateTitle(String name) {
    return '更新 $name？';
  }

  @override
  String get dkVolumes => '卷';

  @override
  String get download => '下载';

  @override
  String downloadDone(String file) {
    return '$file 已下载';
  }

  @override
  String get downloadHint => '由节点直接将文件下载到存储中';

  @override
  String get downloadIso => '下载 ISO';

  @override
  String get downloadSecurityHint => '仅使用经过证书验证的 HTTPS。请从发布者的官方网站获取 URL 和校验和。';

  @override
  String get downloadTemplates => '下载模板';

  @override
  String get downloadTitle => '下载 ISO / 模板';

  @override
  String get downloadUrl => 'HTTPS URL';

  @override
  String downloadingFile(String file) {
    return '下载 $file';
  }

  @override
  String durationDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(days, locale: localeName, other: '$days 天');
    return '$_temp0';
  }

  @override
  String durationDaysHours(int days, int hours) {
    String _temp0 = intl.Intl.pluralLogic(days, locale: localeName, other: '$days 天 $hours 小时');
    return '$_temp0';
  }

  @override
  String durationHours(int hours) {
    return '$hours 小时';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours 小时 $minutes 分钟';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String get edit => '编辑';

  @override
  String get editCommandTitle => '编辑命令';

  @override
  String get editConfiguration => '编辑配置';

  @override
  String get editServer => '编辑服务器';

  @override
  String get enabled => '已启用';

  @override
  String get errorApiTitle => 'Proxmox 报告了错误';

  @override
  String get errorAuthHint => '请检查用户名、令牌或密码，以及该用户的权限。';

  @override
  String get errorAuthTitle => '登录失败';

  @override
  String get errorCertificateChangedHint => '服务器出示的证书与已固定的证书不同。如果你更新过证书，请核对并信任新证书。';

  @override
  String get errorCertificateChangedTitle => '证书已更改';

  @override
  String get errorCertificateHint => '服务器证书尚未受信任。请核对其指纹以继续。';

  @override
  String get errorCertificateTitle => '证书不受信任';

  @override
  String get errorConnectionHint => '请检查地址，并确认此设备与服务器处于同一网络或 VPN 中。';

  @override
  String get errorConnectionTitle => '无法连接服务器';

  @override
  String get errorMissingSecretHint => '此设备上缺少已保存的凭据。请编辑服务器并重新输入。';

  @override
  String get errorMissingSecretTitle => '缺少凭据';

  @override
  String get errorPermissionHint => '该用户或令牌缺少此操作所需的 Proxmox 权限。';

  @override
  String get errorPermissionTitle => '权限不足';

  @override
  String get errorProtocolHint => '服务器返回了意外的响应。这是 Proxmox VE 服务器吗？';

  @override
  String get errorProtocolTitle => '意外响应';

  @override
  String get errorTimeoutTitle => '连接超时';

  @override
  String get errorUnknownTitle => '出了点问题';

  @override
  String get favoriteMissing => '在此服务器上未找到';

  @override
  String get favorites => '收藏';

  @override
  String get favoritesEmpty => '点按星标即可将实例收藏到这里。';

  @override
  String get fileName => '文件名';

  @override
  String get filterAll => '全部';

  @override
  String get filterRunning => '运行中';

  @override
  String get filterStopped => '已停止';

  @override
  String get firewall => '防火墙';

  @override
  String get firewallHint => '对此接口应用 Proxmox 防火墙规则';

  @override
  String get firmware => '固件';

  @override
  String get fmAccessChange => '更改 SSH 连接';

  @override
  String fmAccessChanged(String name) {
    return '自选择此连接以来，$name 已发生变化。它可能是编号或名称相同的另一个系统。';
  }

  @override
  String get fmAccessDemo => '演示中没有此系统的 SSH 连接';

  @override
  String get fmAccessHint => '选择通向此系统的 SSH 连接。应用会检查是否属实。您只能查看和更改登录用户有权限的内容。';

  @override
  String get fmAccessNone => '选择或设置 SSH 连接';

  @override
  String fmAccessUnprovenBody(String address, String name) {
    return '连接正常，但应用无法通过此用户确认这是哪台机器。如果 $address 不是 $name，您以后会在错误的系统上更改文件。';
  }

  @override
  String get fmAccessUnprovenDo => '是，使用它';

  @override
  String fmAccessUnprovenTitle(String name) {
    return '这是否通向 $name？';
  }

  @override
  String fmActionsFor(String name) {
    return '$name 的操作';
  }

  @override
  String get fmAdd => '上传或新建';

  @override
  String get fmArchiveDamaged => '归档已损坏';

  @override
  String get fmArchiveDamagedHint => '内容与校验和或结构不符。未解压任何内容。';

  @override
  String get fmArchiveDuplicate => '重复出现';

  @override
  String fmArchiveHolds(String files, String size) {
    return '$files，解压后 $size';
  }

  @override
  String get fmArchiveHostile => '归档看起来有危险';

  @override
  String get fmArchiveHostileHint => '它被构造为会膨胀到极大体积。应用不会解压。';

  @override
  String get fmArchiveIncompleteHint => '缺少结尾部分。未解压任何内容。';

  @override
  String fmArchiveLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个条目不安全或不受支持，将被跳过');
    return '$_temp0';
  }

  @override
  String get fmArchiveReading => '正在读取归档…';

  @override
  String get fmArchiveUnsafeLink => '指向外部的链接';

  @override
  String get fmArchiveUnsafePath => '指向文件夹之外';

  @override
  String get fmArchiveUnsupported => '已加密或方法未知';

  @override
  String get fmAscending => '升序';

  @override
  String get fmBroken => '目标不存在';

  @override
  String fmCancelTransfer(String name) {
    return '取消 $name';
  }

  @override
  String get fmCancelled => '已取消';

  @override
  String get fmChangedBody => '打开此文件后，它已被他人或程序更改。覆盖会替换这些更改，系统上的版本会保留为备份。重新加载会丢弃你的更改。';

  @override
  String get fmChangedDeleted => '系统上已没有此文件。保存会重新创建它，之后只有其所有者可以打开。';

  @override
  String get fmChangedLoad => '重新加载';

  @override
  String get fmChangedOutside => '此文件在这里打开期间，已在系统上被更改。';

  @override
  String get fmChangedOverwrite => '仍然保存';

  @override
  String get fmClearTransfers => '清除已完成';

  @override
  String fmClipCopy(String host, String what) {
    return '从 $host 复制 $what';
  }

  @override
  String fmClipMove(String host, String what) {
    return '在 $host 上移动 $what';
  }

  @override
  String get fmClipWhere => '打开目标文件夹，任何系统均可。';

  @override
  String fmCloseTab(String name) {
    return '关闭标签页 $name';
  }

  @override
  String get fmCompareTitle => '从此版本到您的文本';

  @override
  String get fmCompress => '打包为归档';

  @override
  String get fmCompressDo => '打包';

  @override
  String get fmCompressHint => '无论内容如何，只有登录用户可以打开归档。内容会经过此手机。';

  @override
  String get fmCompressTarHint => '保留 Linux 权限和链接';

  @override
  String get fmCompressZipHint => '随处可打开，包括 Windows';

  @override
  String get fmConfigFiles => '配置文件';

  @override
  String get fmConflictFolderHint => '文件夹不会被合并或覆盖。';

  @override
  String get fmConflictHint => '覆盖会将新内容永久写入现有文件。其所有者、权限和访问控制列表保持不变。';

  @override
  String fmConflictLargeHint(int mib) {
    return '应用不会覆盖超过 $mib MiB 的文件：连接中断可能留下不完整的文件。请两者都保留，或先删除旧文件。';
  }

  @override
  String get fmConflictMoveHint => '移动绝不会替换任何内容。请两者都保留，或先删除已有的内容。';

  @override
  String fmConflictTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个名称已存在');
    return '$_temp0';
  }

  @override
  String get fmCopyAccessBody => '应用无法得知原件是否受访问控制列表（ACL）保护。若使用相同权限，能读取副本的用户可能比原件更多。';

  @override
  String get fmCopyAccessPrivate => '仅所有者';

  @override
  String get fmCopyAccessSame => '与原件相同的权限';

  @override
  String get fmCopyAccessTitle => '谁可以打开副本？';

  @override
  String get fmCopyHere => '复制到此处';

  @override
  String fmCopyHereTo(String host) {
    return '复制到 $host';
  }

  @override
  String get fmCopyPath => '复制路径';

  @override
  String get fmCopyTo => '复制到…';

  @override
  String get fmCounting => '正在查看内容…';

  @override
  String get fmCriticalAdd => '放入系统文件夹？';

  @override
  String get fmCriticalBody => '系统或登录依赖于此。出错可能导致服务停止、无法登录或系统无法启动。';

  @override
  String get fmCriticalDelete => '系统或登录依赖于此。';

  @override
  String fmCriticalSave(String name) {
    return '保存系统文件 $name？';
  }

  @override
  String get fmCrossFrom => '来源';

  @override
  String get fmCrossHint => '所有内容均加密经由此手机传输，不会存储在手机上。下载和上传都会消耗流量。所有者、访问控制列表和特殊权限不会保留。';

  @override
  String get fmCrossMoveHint => '原件会保留。应用不会在系统之间移动文件；查看副本后您可以自行删除原件。';

  @override
  String get fmCrossPrivate => '仅登录用户可以打开';

  @override
  String get fmCrossPrivateHint => '否则副本将使用原件的权限，但不了解其访问控制列表。';

  @override
  String get fmCrossTitle => '复制到另一个系统';

  @override
  String get fmCrossTo => '目标';

  @override
  String get fmCrossVerify => '回读并比较';

  @override
  String get fmCrossVerifyHint => '证明每个文件都完整无误地到达。流量约为两倍。';

  @override
  String get fmDeleteBody => '此操作无法撤销。';

  @override
  String fmDeleteFolderBody(String files, String folders) {
    return '这将永久删除 $folders 中的 $files。无法撤销。';
  }

  @override
  String fmDeleteMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '删除 $count 个项目？');
    return '$_temp0';
  }

  @override
  String fmDeleteSize(String size) {
    return '大小：$size';
  }

  @override
  String fmDeleteTitle(String name) {
    return '删除 $name？';
  }

  @override
  String fmDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '已删除 $count 个项目');
    return '$_temp0';
  }

  @override
  String get fmDeleting => '正在删除…';

  @override
  String get fmDescending => '降序';

  @override
  String get fmDiscard => '放弃';

  @override
  String fmDone(String size) {
    return '已完成，$size';
  }

  @override
  String get fmDownload => '下载';

  @override
  String get fmEmpty => '此文件夹为空';

  @override
  String get fmEnter => '进入';

  @override
  String fmEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个项目');
    return '$_temp0';
  }

  @override
  String get fmErrAttributes => '无法保留所有者或权限';

  @override
  String get fmErrAttributesCopied => '所有内容均已复制，但部分文件夹只有其所有者可以打开。';

  @override
  String get fmErrAttributesHint => '当前用户无权设置。未更改任何内容。';

  @override
  String get fmErrChanged => '期间已被更改';

  @override
  String fmErrChangedHint(String path) {
    return '$path 已不是你之前看到的内容。未再更改其他内容。';
  }

  @override
  String get fmErrCrossDevice => '位于其他文件系统';

  @override
  String get fmErrCrossDeviceHint => '无法直接移动到那里。';

  @override
  String get fmErrDevice => '手机无法打开';

  @override
  String get fmErrDeviceFull => '手机空间不足';

  @override
  String get fmErrDeviceHint => '请选择其他位置或文件。';

  @override
  String get fmErrExists => '已存在';

  @override
  String fmErrExistsHint(String name) {
    return '$name 已存在于该处。未覆盖任何内容。';
  }

  @override
  String get fmErrFailed => '服务器拒绝了此操作';

  @override
  String get fmErrIncomplete => '传输不完整';

  @override
  String get fmErrIncompleteHint => '收到的内容与原文件不符。目标未被替换。';

  @override
  String get fmErrIntoItself => '文件夹不能放入自身';

  @override
  String get fmErrLost => '连接已断开';

  @override
  String get fmErrLostHint => '无法确定上次更改是否生效。重复操作前请再次查看文件夹。';

  @override
  String get fmErrMount => '此处有挂载';

  @override
  String fmErrMountHint(String path) {
    return '$path 是另一个文件系统，可能是磁盘或共享。不会从这里删除。';
  }

  @override
  String get fmErrNoSftp => '无法访问文件';

  @override
  String get fmErrNoSftpHint => 'SSH 服务器不提供 SFTP。应用不会更改这一点；终端仍可使用。';

  @override
  String get fmErrNoSpace => '空间不足';

  @override
  String get fmErrNoSpaceHint => '服务器的文件系统已满。';

  @override
  String get fmErrNotFound => '已不存在';

  @override
  String fmErrNotFoundHint(String path) {
    return '$path 不存在。';
  }

  @override
  String get fmErrPermission => '没有权限';

  @override
  String fmErrPermissionHint(String path) {
    return '当前登录的用户无权对 $path 执行此操作。';
  }

  @override
  String get fmErrProtected => '系统的一部分';

  @override
  String fmErrProtectedHint(String path) {
    return '没有 $path，系统将无法运行。应用不会删除或移动它。';
  }

  @override
  String get fmErrReadOnly => '文件系统为只读';

  @override
  String get fmErrTooMany => '超出此处的处理范围';

  @override
  String fmErrTooManyHint(int count) {
    return '应用一次最多处理 $count 个项目。请改用终端。';
  }

  @override
  String get fmErrUnsafe => '无法安全覆盖';

  @override
  String get fmErrUnsupported => '不支持此操作';

  @override
  String get fmExecute => '执行';

  @override
  String get fmExternal => '其他 SSH 服务器';

  @override
  String get fmExtract => '解压';

  @override
  String get fmExtractFolder => '新文件夹名称';

  @override
  String get fmExtractHint => '解压始终创建新文件夹，绝不覆盖任何内容。由于 SFTP 无法在服务器上解压，内容会经过此手机。';

  @override
  String get fmExtractInto => '目标文件夹';

  @override
  String get fmExtractKeep => '使用归档中的权限';

  @override
  String get fmExtractKeepHint => '否则仅登录用户可以打开文件。其他用户始终不能写入。';

  @override
  String fmFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个文件');
    return '$_temp0';
  }

  @override
  String fmFilesOf(String name) {
    return '$name 的文件';
  }

  @override
  String get fmFind => '查找';

  @override
  String get fmFindSpace => '是什么占用了空间？';

  @override
  String fmFirst(String name) {
    return '接下来传输 $name';
  }

  @override
  String fmFolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个文件夹');
    return '$_temp0';
  }

  @override
  String get fmForeverHint => '释放空间。无法撤销。';

  @override
  String fmFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '此文件夹内有 $count 个结果');
    return '$_temp0';
  }

  @override
  String fmFoundMany(int count) {
    return '前 $count 个结果。输入更多内容以缩小范围。';
  }

  @override
  String fmFree(String free, String size) {
    return '可用 $free，共 $size';
  }

  @override
  String get fmGoTo => '前往路径';

  @override
  String get fmGroup => '用户组';

  @override
  String get fmGroupAclHint => '如果此条目有访问控制列表（ACL），组权限也适用于其中的用户和组。';

  @override
  String get fmHidden => '隐藏文件';

  @override
  String get fmHiddenHint => '以点开头的名称，包括本应用的备份';

  @override
  String get fmHomeFolder => '个人文件夹';

  @override
  String get fmHomeSearch => '搜索系统';

  @override
  String get fmInPlaceDo => '直接写入';

  @override
  String get fmInPlaceNoBackup => '你无权在此文件夹中创建文件，因此没有备份。如果写入时连接中断，文件可能保持不完整。';

  @override
  String get fmInPlaceTitle => '直接写入文件？';

  @override
  String fmInterrupted(String amount) {
    return '在 $amount 处中断';
  }

  @override
  String get fmKeepBoth => '两者都保留';

  @override
  String get fmKeepEditing => '继续编辑';

  @override
  String get fmKindFile => '文件';

  @override
  String get fmKindFolder => '文件夹';

  @override
  String get fmKindLink => '链接';

  @override
  String get fmKindSpecial => '设备或套接字';

  @override
  String get fmLineNumbers => '行号';

  @override
  String fmLinksOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '已跳过 $count 个指向外部的链接');
    return '$_temp0';
  }

  @override
  String get fmLogs => '查看日志';

  @override
  String get fmMatchCase => '区分大小写';

  @override
  String fmMatchOf(int at, int count) {
    return '$at/$count';
  }

  @override
  String get fmModified => '修改时间';

  @override
  String fmMorePlaces(int count) {
    return '更多位置（$count）';
  }

  @override
  String get fmMountsUnknown => '服务器未说明其中是否挂载了磁盘或共享。如有挂载，其内容也会被删除。';

  @override
  String get fmMove => '移动';

  @override
  String get fmMoveByCopy => '应用只能将其复制到那里，经由手机并消耗流量。访问控制列表和特殊属性不会被复制，因此原件会保留。检查副本后请自行删除原件。';

  @override
  String get fmMoveByCopyDo => '改为复制';

  @override
  String get fmMoveHere => '移动到此处';

  @override
  String get fmMoveTo => '移动到…';

  @override
  String get fmMoving => '正在移动…';

  @override
  String get fmNameInvalid => '此名称不可用';

  @override
  String get fmNameTaken => '此名称在这里已存在';

  @override
  String get fmNewFile => '新建文本文件';

  @override
  String get fmNewFolder => '新建文件夹';

  @override
  String get fmNewTab => '新标签页';

  @override
  String get fmNext => '下一个';

  @override
  String get fmNoHost => '此 SSH 主机已不存在。';

  @override
  String get fmNoTransfers => '没有传输';

  @override
  String get fmNoVersions => '每次保存时应用都会保留先前版本。目前还没有。';

  @override
  String fmNotSetUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个系统没有 SSH 连接');
    return '$_temp0';
  }

  @override
  String get fmNotText => '这不是文本文件。你可以下载它。';

  @override
  String get fmNothingFound => '未找到';

  @override
  String get fmOnePane => '单窗口';

  @override
  String get fmOnlyHidden => '这里只有隐藏文件。可在“视图”中显示它们。';

  @override
  String get fmOpenFolder => '打开';

  @override
  String get fmOpenInTab => '在新标签页中打开';

  @override
  String get fmOpenText => '以文本打开';

  @override
  String get fmOtherServerOpen => '是，打开';

  @override
  String fmOtherServerUnproven(String server, String address, String name) {
    return '应用当前未连接到 $server，因此无法核实。$address 仍然是 $name 吗？如果不是，你会修改错误系统上的文件。';
  }

  @override
  String get fmOthers => '其他';

  @override
  String fmOverwrite(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '覆盖 $count 个文件');
    return '$_temp0';
  }

  @override
  String fmOverwriteTitle(String name) {
    return '覆盖 $name？';
  }

  @override
  String get fmOwner => '所有者';

  @override
  String get fmOwnerChange => '更改所有者';

  @override
  String get fmOwnerFolder => '只更改文件夹本身，不更改其中内容。';

  @override
  String fmOwnerOf(String name) {
    return '$name 的所有者';
  }

  @override
  String get fmOwnerSpecialBits => '具有特殊权限（setuid、capabilities）的程序将失去这些权限。';

  @override
  String get fmOwnerUnknown => '此处没有该名称，也可以输入编号。';

  @override
  String get fmPartEnd => '文件末尾';

  @override
  String fmPartHint(String size) {
    return '超过 $size 的文件将分段显示，无法在此编辑。';
  }

  @override
  String fmPartOf(String from, String to, String size) {
    return '$from 至 $to，共 $size';
  }

  @override
  String get fmPartStart => '文件开头';

  @override
  String get fmPath => '路径';

  @override
  String get fmPathInvalid => '路径必须以 / 开头';

  @override
  String fmPause(String name) {
    return '暂停 $name';
  }

  @override
  String get fmPauseAll => '全部暂停';

  @override
  String fmPaused(String amount) {
    return '已暂停：$amount';
  }

  @override
  String get fmPermissions => '权限';

  @override
  String get fmPermissionsChange => '更改权限';

  @override
  String fmPermissionsOf(String name) {
    return '$name 的权限';
  }

  @override
  String get fmPictureFailed => '无法显示此图片。您可以下载。';

  @override
  String fmPictureTooLarge(String size) {
    return '超过 $size 的图片无法在此显示。您可以下载。';
  }

  @override
  String get fmPin => '固定';

  @override
  String get fmPlaceAdd => '添加文件夹';

  @override
  String get fmPlaceDocker => 'Docker 数据';

  @override
  String fmPlaceEdit(String name) {
    return '编辑 $name';
  }

  @override
  String get fmPlaceEtc => '系统配置';

  @override
  String get fmPlaceLog => '系统日志';

  @override
  String get fmPlaceMnt => '已挂载的存储';

  @override
  String get fmPlaceName => '名称（可选）';

  @override
  String get fmPlaceNas => 'NAS 共享';

  @override
  String get fmPlaceOpt => '附加软件';

  @override
  String get fmPlacePve => 'Proxmox 配置';

  @override
  String fmPlaceRemove(String name) {
    return '移除 $name';
  }

  @override
  String get fmPlaceRoot => '整个文件系统';

  @override
  String get fmPlaceSrv => '服务数据';

  @override
  String get fmPlaceUsers => '用户文件夹';

  @override
  String get fmPlaceVz => '本地 Proxmox 存储';

  @override
  String get fmPlaces => '快速访问';

  @override
  String get fmPlacesEdit => '编辑快速访问';

  @override
  String get fmPlacesHint => '应用连接并找到其他重要文件夹后，会显示在这里。';

  @override
  String get fmPlacesOn => '系统';

  @override
  String fmPlacesOwn(String host) {
    return '您在 $host 上的文件夹';
  }

  @override
  String get fmPlacesOwnEmpty => '添加常用文件夹。文件夹中的星标作用相同。';

  @override
  String get fmPrevious => '上一个';

  @override
  String fmProgressOf(int done, int total) {
    return '$done/$total';
  }

  @override
  String get fmRead => '读取';

  @override
  String get fmRecent => '最近打开';

  @override
  String get fmRecentClear => '清除历史记录';

  @override
  String get fmRecentCleared => '历史记录已清除';

  @override
  String get fmRecentEmpty => '您打开的文本文件会显示在这里。只保存位置和时间，且只保存在本手机上。';

  @override
  String get fmRecentKeep => '记住打开过的文件';

  @override
  String get fmRecentOff => '历史记录已关闭。应用不会记住您打开了哪些文件。';

  @override
  String get fmRecentOptions => '历史记录选项';

  @override
  String get fmRecentRemove => '从历史记录中移除';

  @override
  String get fmReconnecting => '连接已断开，正在重试…';

  @override
  String get fmRedo => '重做';

  @override
  String fmRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '已跳过 $count 个不安全的条目');
    return '$_temp0';
  }

  @override
  String get fmRename => '重命名';

  @override
  String fmRenameTitle(String name) {
    return '重命名 $name';
  }

  @override
  String get fmReplace => '替换';

  @override
  String get fmReplaceAll => '全部替换';

  @override
  String get fmReplaceWith => '替换为';

  @override
  String get fmResumeAll => '全部继续';

  @override
  String fmRetryTransfer(String name) {
    return '重新传输 $name';
  }

  @override
  String get fmReview => '您的更改';

  @override
  String fmReviewCount(int added, int removed) {
    return '新增 $added 行，删除 $removed 行';
  }

  @override
  String get fmReviewFirst => '保存前显示更改';

  @override
  String get fmReviewNone => '没有差异';

  @override
  String get fmReviewRough => '文件差异过大，无法逐行比较。';

  @override
  String get fmReviewShow => '显示更改';

  @override
  String get fmRootHint => '你在此处拥有 root 权限';

  @override
  String get fmSaveUnknown => '连接已断开。无法确定文件是否已保存。你的文本仍在；请再次保存以确认。';

  @override
  String get fmSaved => '已保存。已保留先前版本。';

  @override
  String get fmSavedNoBackup => '已保存，无备份';

  @override
  String get fmSearch => '搜索';

  @override
  String get fmSearchBelow => '同时搜索子文件夹';

  @override
  String get fmSearchHint => '名称';

  @override
  String get fmSelectAll => '全选';

  @override
  String fmSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '已选 $count 项');
    return '$_temp0';
  }

  @override
  String get fmSetUp => '设置';

  @override
  String get fmShowFolder => '打开文件夹';

  @override
  String get fmShowPicture => '显示图片';

  @override
  String get fmShowRights => '显示权限和所有者';

  @override
  String get fmSkip => '跳过';

  @override
  String get fmSkipDenied => '无权限';

  @override
  String get fmSkipMount => '其他磁盘';

  @override
  String get fmSkipNetwork => '网络共享';

  @override
  String get fmSkipVirtual => '虚拟，不占用空间';

  @override
  String fmSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '已跳过 $count 个特殊文件');
    return '$_temp0';
  }

  @override
  String get fmSourceChanged => '原文件期间已更改';

  @override
  String get fmSpace => '空间分析';

  @override
  String get fmSpaceCut => '条目过多：只统计了一部分。请从子文件夹开始。';

  @override
  String get fmSpaceDirect => '直接位于此处的文件';

  @override
  String get fmSpaceFolders => '按大小排列的文件夹';

  @override
  String get fmSpaceLargestFiles => '最大的文件';

  @override
  String get fmSpaceLargestFolders => '最大的文件夹';

  @override
  String get fmSpaceMountsUnknown => '服务器未说明挂载情况，可能包含共享和其他磁盘。';

  @override
  String get fmSpaceNote => '按 SFTP 报告的文件大小计算。带空洞的文件（例如虚拟机磁盘）看起来比实际占用更大，硬链接会重复计算。不会更改或删除任何内容。';

  @override
  String get fmSpacePartly => '部分';

  @override
  String get fmSpaceSkipped => '未计入';

  @override
  String fmSpaceSoFar(String files, String size) {
    return '目前 $files，$size';
  }

  @override
  String get fmSpaceUpTo => '上一级';

  @override
  String fmSpaceUsedBy(String path, String size) {
    return '$path 中共 $size';
  }

  @override
  String get fmSpaceVirtual => '此文件夹来自内核，不占用空间。';

  @override
  String get fmStateConnected => '已连接';

  @override
  String get fmStateOff => '已关闭';

  @override
  String fmStorageMounted(String path) {
    return '位于已挂载的存储 $path，其他系统可能也在使用它。';
  }

  @override
  String fmStorageShared(String path) {
    return '位于网络存储 $path，更改对所有使用者可见。';
  }

  @override
  String fmSwitchServer(String name) {
    return '切换到 $name';
  }

  @override
  String get fmSwitchServerBody => '此系统属于另一台 Proxmox 服务器。切换会关闭已打开的文件夹、传输和终端会话。';

  @override
  String fmSwitchServerTitle(String name) {
    return '切换到 $name？';
  }

  @override
  String get fmSystemsUnknown => '应用连接过此服务器后，系统会显示在这里。';

  @override
  String fmTabCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个标签页');
    return '$_temp0';
  }

  @override
  String fmTabOf(String folder, String host) {
    return '$host 上的 $folder';
  }

  @override
  String get fmTabs => '已打开的文件夹';

  @override
  String get fmTarget => '指向';

  @override
  String get fmTerminalHere => '在此文件夹中打开终端';

  @override
  String get fmTerminalHereNot => '此文件夹名称用于命令不安全。请打开终端手动进入。';

  @override
  String fmTerminalOf(String name) {
    return '$name 的终端';
  }

  @override
  String fmTimeLeft(String time) {
    return '剩余 $time';
  }

  @override
  String get fmTitle => '文件';

  @override
  String get fmToTrash => '移到回收站';

  @override
  String get fmToTrashHint => '可以恢复。清空回收站之前仍占用空间。';

  @override
  String fmTooLargeToSave(String size) {
    return '此处仅可编辑不超过 $size 的文件';
  }

  @override
  String get fmTransfers => '传输';

  @override
  String fmTransfersDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 项传输已结束');
    return '$_temp0';
  }

  @override
  String fmTransfersFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 项失败');
    return '$_temp0';
  }

  @override
  String get fmTransfersHint => '传输时请保持应用打开。中断的内容稍后可以继续，重启后也可以。';

  @override
  String get fmTransfersOk => '没有错误';

  @override
  String fmTransfersOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个未完成的传输');
    return '$_temp0';
  }

  @override
  String get fmTrash => '回收站';

  @override
  String fmTrashAbout(String host) {
    return '$host 上登录用户的回收站，如有桌面环境则与其共用。其中的内容绝不会自动删除。';
  }

  @override
  String get fmTrashEmpty => '回收站为空';

  @override
  String get fmTrashEmptyDo => '清空回收站';

  @override
  String get fmTrashEmptyTitle => '清空回收站？';

  @override
  String fmTrashFrom(String folder) {
    return '来自 $folder';
  }

  @override
  String get fmTrashNoTitle => '此处无法使用回收站';

  @override
  String get fmTrashNotPrivate => '应用无法在那里保持对其他用户安全的回收站，只能永久删除。';

  @override
  String get fmTrashOtherDisk => '它位于网络共享或没有回收站的文件系统上。移动意味着复制全部内容，因此只能永久删除。';

  @override
  String get fmTrashPurgeBody => '将永久删除，无法撤销。';

  @override
  String get fmTrashRestore => '恢复';

  @override
  String fmTrashRestored(String folder, String name) {
    return '$name 已恢复到 $folder';
  }

  @override
  String fmTrashStays(int count) {
    return '保留，无法从这里删除：$count';
  }

  @override
  String fmTrashed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '已将 $count 项移到回收站');
    return '$_temp0';
  }

  @override
  String get fmTwoPanes => '双窗口';

  @override
  String get fmType => '类型';

  @override
  String get fmUndo => '撤销';

  @override
  String fmUnfit(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '有 $n 个名称在那边不可用，已跳过');
    return '$_temp0';
  }

  @override
  String get fmUnpin => '取消固定';

  @override
  String get fmUnreadableName => '应用无法准确表示此名称。为安全起见，不会在此更改；请使用终端。';

  @override
  String get fmUnsaved => '未保存';

  @override
  String get fmUnsavedBody => '你对此文件的更改尚未保存。';

  @override
  String get fmUnsavedTitle => '放弃更改？';

  @override
  String get fmUpload => '从手机上传';

  @override
  String get fmVerified => '已校验';

  @override
  String get fmVerifyUploads => '上传后回读';

  @override
  String get fmVerifyUploadsHint => '将已到达的内容与文件比较，会再消耗同样多的流量。';

  @override
  String fmVerifying(String amount) {
    return '正在校验 $amount';
  }

  @override
  String get fmVersionLoad => '载入编辑器';

  @override
  String get fmVersionLoaded => '已载入编辑器。保存后生效。';

  @override
  String get fmVersions => '先前版本';

  @override
  String get fmVersionsHint => '它们以隐藏文件形式位于原文件旁，只有原文件的所有者可以读取。应用绝不会自行删除。';

  @override
  String fmVersionsOf(String name) {
    return '$name 的先前版本';
  }

  @override
  String get fmView => '视图';

  @override
  String get fmWaiting => '等待中';

  @override
  String fmWaitingAt(int n) {
    return '等待中，第 $n 位';
  }

  @override
  String get fmWorldWritable => '系统上的每个用户都可以更改它。';

  @override
  String get fmWrapLines => '长行自动换行';

  @override
  String get fmWrite => '写入';

  @override
  String get forget => '忘记';

  @override
  String get forgetCertificateBody => '下次连接时会要求你重新核对证书。';

  @override
  String get forgetCertificateTitle => '忘记证书？';

  @override
  String fragmentation(String value) {
    return '碎片率 $value';
  }

  @override
  String freeOf(String free, String total) {
    return '可用 $free，共 $total';
  }

  @override
  String freeRam(String free) {
    return '可用内存 $free';
  }

  @override
  String get fromUrlTab => '从 URL';

  @override
  String get fullClone => '完整';

  @override
  String get fullCloneHint => '所有磁盘的独立副本；需要占用全部磁盘空间。';

  @override
  String get gatewayOptional => '网关（可选）';

  @override
  String get general => '常规';

  @override
  String growDisk(String disk) {
    return '扩容 $disk';
  }

  @override
  String get growDiskAction => '扩容磁盘';

  @override
  String get guestAgent => 'QEMU 客户机代理';

  @override
  String get guestAgentHint => '如果在虚拟机中安装 qemu-guest-agent，请启用';

  @override
  String guestDeleted(String name) {
    return '$name 已删除';
  }

  @override
  String get guideHint => '应用只负责键入命令。请自行按 Enter 发送，并自行回答出现的提问。';

  @override
  String get guideInsert => '插入';

  @override
  String get guideNext => '下一步';

  @override
  String get guidePrevious => '上一步';

  @override
  String get hapticsHint => '操作和确认时短促振动';

  @override
  String get hapticsTitle => '触感反馈';

  @override
  String get hardware => '硬件';

  @override
  String get healthCritical => '严重';

  @override
  String get healthGood => '良好';

  @override
  String get healthUnknown => '未知';

  @override
  String get healthWarning => '警告';

  @override
  String get healthy => '正常';

  @override
  String get hidePassword => '隐藏';

  @override
  String get historyAverage => '平均';

  @override
  String historyClusterSource(String step) {
    return '所有在线节点的 Proxmox RRD 数据，每 $step 取平均值。';
  }

  @override
  String get historyCpu => 'CPU 使用率';

  @override
  String get historyDay => '日';

  @override
  String get historyHour => '小时';

  @override
  String get historyIn => '流入';

  @override
  String get historyLatest => '最新';

  @override
  String get historyMemory => '内存使用率';

  @override
  String historyMemoryOf(String used, String total) {
    return '$used / $total';
  }

  @override
  String get historyMonth => '月';

  @override
  String get historyNetwork => '网络流量';

  @override
  String get historyNoData => 'Proxmox 尚无此时间段的数据。';

  @override
  String get historyOpen => '打开历史记录';

  @override
  String get historyOut => '流出';

  @override
  String get historyPeak => '峰值';

  @override
  String historySource(String node, String step) {
    return '$node 的 Proxmox RRD 数据，每 $step 取平均值。';
  }

  @override
  String get historyTitle => '历史记录';

  @override
  String get historyWeek => '周';

  @override
  String get historyYear => '年';

  @override
  String get hostname => '主机名';

  @override
  String get hostnameHint => '例如 web-01';

  @override
  String get ifaceBond => 'Bond';

  @override
  String get ifaceBridge => '网桥';

  @override
  String get ifaceBridgeVlanAware => '网桥，VLAN 感知';

  @override
  String ifaceGateway(String address) {
    return '网关 $address';
  }

  @override
  String get ifaceInactive => '未激活';

  @override
  String ifaceOn(String device) {
    return '基于 $device';
  }

  @override
  String get ifacePending => '待应用';

  @override
  String get ifacePort => '网口';

  @override
  String ifacePorts(String ports) {
    return '端口 $ports';
  }

  @override
  String get ifaceThisApp => '本应用';

  @override
  String ifaceVlan(String id) {
    return 'VLAN $id';
  }

  @override
  String get inactive => '未激活';

  @override
  String get includeRam => '包含内存';

  @override
  String get includeRamHint => '保存运行状态；耗时更长，并需要存放内存数据的空间';

  @override
  String get increase => '增加';

  @override
  String get instance => '实例';

  @override
  String instanceNotFound(int vmid) {
    return '未找到实例 $vmid';
  }

  @override
  String get instances => '实例';

  @override
  String interfaceRemoved(String key) {
    return '$key 已移除';
  }

  @override
  String interfaceSaved(String key) {
    return '$key 已保存';
  }

  @override
  String get invalidNumber => '数字无效';

  @override
  String ioWait(String value) {
    return 'IO 等待 $value';
  }

  @override
  String get ipAddressCidr => '地址/前缀';

  @override
  String ipNone(String family) {
    return '无 $family';
  }

  @override
  String get ipOff => '关闭';

  @override
  String get ipStatic => '静态';

  @override
  String get isoImage => 'ISO 镜像';

  @override
  String get jobRunNotFound => '未找到运行记录';

  @override
  String get jobRunUnknown => '无法对应';

  @override
  String get jobRunUnknownHint => '只有能明确对应到此作业时，才会显示上次运行（每日或每周计划）。';

  @override
  String get keepDaily => '每日';

  @override
  String get keepHourly => '每小时';

  @override
  String get keepLast => '最近';

  @override
  String get keepMonthly => '每月';

  @override
  String get keepSecretHint => '留空则保留已保存的值';

  @override
  String get keepWeekly => '每周';

  @override
  String get keepYearly => '每年';

  @override
  String get languageSystem => '跟随系统';

  @override
  String get languageTitle => '语言';

  @override
  String lastBackupAt(String time) {
    return '上次备份：$time';
  }

  @override
  String get legalese => '© GATGET 贡献者 · Apache License 2.0';

  @override
  String get licenses => '开源许可证';

  @override
  String get linkedClone => '链接';

  @override
  String get linkedCloneHint => '共享模板磁盘；速度快、占用小，但必须保留模板。';

  @override
  String get linkedCloneOnlyTemplates => '只有模板才能创建链接克隆。';

  @override
  String get load => '负载';

  @override
  String loadAverage(String values) {
    return '负载 $values';
  }

  @override
  String get loadFailed => '无法从服务器加载数据。';

  @override
  String get lockAfterTitle => '自动锁定';

  @override
  String get lockFailed => '未解锁，请重试。';

  @override
  String get lockImmediately => '立即';

  @override
  String get lockReason => '解锁 GATGET Node';

  @override
  String get lockReasonDisable => '验证身份以关闭应用锁';

  @override
  String get lockReasonEnable => '验证身份以开启应用锁';

  @override
  String get lockSubtitle => '使用指纹、面容或设备 PIN 解锁。';

  @override
  String get lockTitle => 'GATGET Node 已锁定';

  @override
  String get lockUnlock => '解锁';

  @override
  String locked(String lock) {
    return '已锁定：$lock';
  }

  @override
  String lockedAs(String lock) {
    return '已锁定：$lock';
  }

  @override
  String get login => '登录';

  @override
  String loginTitle(String name) {
    return '登录 $name';
  }

  @override
  String get lxcNetLiveHint => '对运行中容器的网络更改会立即生效。';

  @override
  String get lxcSnapshotHint => '容器快照需要支持快照的存储（例如 ZFS、LVM-thin、Ceph）。快照不能替代备份。';

  @override
  String get machine => '机器类型';

  @override
  String get manageServers => '管理服务器';

  @override
  String get memory => '内存';

  @override
  String minutesLong(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 分钟');
    return '$_temp0';
  }

  @override
  String missingPrivilege(String privilege) {
    return '你的账号缺少 $privilege 权限。';
  }

  @override
  String mntAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个系统需要维护');
    return '$_temp0';
  }

  @override
  String get mntAvailable => '可用更新';

  @override
  String get mntBackupChecking => '正在查找上次备份…';

  @override
  String get mntBackupFirst => '先备份';

  @override
  String get mntBackupLastFailed => '上次备份失败。';

  @override
  String get mntBackupNone => '未找到备份。';

  @override
  String mntBackupOld(String when) {
    return '上次备份：$when – 时间有点久了';
  }

  @override
  String mntBackupRecent(String when) {
    return '上次备份：$when';
  }

  @override
  String get mntBackupSpace => '备份存储空间即将不足，可能放不下新的备份。';

  @override
  String get mntBackupUnknown => '无法读取备份状态。';

  @override
  String get mntBrokenBlock => '之前的安装尚未完成，请先将其完成。';

  @override
  String get mntBrokenPackages => '软件包未完整安装';

  @override
  String get mntBrokenPackagesHint => '部分软件包只安装了一半或尚未配置。必须先修复，才能继续更新。';

  @override
  String mntBusy(String program) {
    return '软件包管理器正被占用（$program）。应用会等待其完成，绝不会移除它的锁。';
  }

  @override
  String get mntCertAutoHint => 'Proxmox 通常会自行续期此证书。如果没有续期，请查看该节点的任务列表。';

  @override
  String get mntCertCustomHint => '这是你自己的证书。请按当初安装的方式续期（例如 ACME）；之后本应用会请你确认新证书。';

  @override
  String mntCertExpired(String date) {
    return '已于 $date 过期';
  }

  @override
  String get mntCertUnknown => '有效期未知';

  @override
  String mntCertValid(String date) {
    return '有效期至 $date';
  }

  @override
  String get mntCertificate => 'Web 界面证书';

  @override
  String get mntCertificates => '节点证书';

  @override
  String get mntCertificatesHint => '查看有效期';

  @override
  String get mntCertificatesIntro => 'Proxmox 会及时更新自己的证书。只有在证书即将过期时才需要你处理。';

  @override
  String get mntCertificatesTrusted => '此应用接受的指纹';

  @override
  String get mntChangelog => '显示更新日志';

  @override
  String get mntChangelogUnavailable => '此软件包没有可用的更新日志。';

  @override
  String get mntCheck => '检查更新';

  @override
  String get mntCheckAgain => '重新检查';

  @override
  String mntCheckAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '检查 $count 个系统');
    return '$_temp0';
  }

  @override
  String get mntCheckFailed => '上次检查失败';

  @override
  String get mntCheckFailedHint => '重新检查以查看原因。';

  @override
  String mntCheckedAt(String when) {
    return '检查时间：$when';
  }

  @override
  String get mntChecking => '正在检查更新…';

  @override
  String mntCheckingAll(int done, int total) {
    return '已检查 $done / $total';
  }

  @override
  String mntChecksBlocked(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '有 $count 项阻碍升级');
    return '$_temp0';
  }

  @override
  String mntChecksOk(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 项检查已通过');
    return '$_temp0';
  }

  @override
  String get mntChecksPassed => '所有检查均已通过';

  @override
  String mntChecksWarnings(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 项需要注意');
    return '$_temp0';
  }

  @override
  String get mntCkBackports => 'Backports 已启用';

  @override
  String get mntCkBackportsHint => '来自 Backports 的软件包可能会造成干扰。请在升级期间禁用该软件源。';

  @override
  String get mntCkBackup => '过去 24 小时内的备份';

  @override
  String get mntCkBackupHint => '没有近期成功的备份，就无法回退。';

  @override
  String get mntCkBootSpace => '/boot 可用空间';

  @override
  String get mntCkBusy => '软件包管理器被占用';

  @override
  String get mntCkContainer => 'Proxmox 能以容器方式运行新版本';

  @override
  String mntCkContainerBad(String version) {
    return '节点上的 pve-container $version 尚不识别此版本。升级后容器可能无法启动。请先更新节点。';
  }

  @override
  String get mntCkContainerUnknown => '无法读取 pve-container 的版本。请确保节点已更新到最新。';

  @override
  String get mntCkExcluded => '备份之外的数据';

  @override
  String get mntCkExcludedHint => '这些卷不包含在任何备份中。请单独备份其中的重要数据。';

  @override
  String mntCkFailedUnits(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个服务运行失败');
    return '$_temp0';
  }

  @override
  String mntCkForeign(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个没有来源的软件包');
    return '$_temp0';
  }

  @override
  String get mntCkForeignHint => '手动安装或遗留下来的软件包，不会随之升级。';

  @override
  String mntCkHeld(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个已锁定版本的软件包');
    return '$_temp0';
  }

  @override
  String get mntCkHeldHint => '已锁定的软件包会停留在旧版本，并可能阻碍升级。';

  @override
  String get mntCkNesting => '容器选项“嵌套”（Nesting）';

  @override
  String get mntCkNestingHint => '较新的版本在非特权容器中需要“嵌套”（Nesting），否则部分服务无法启动。请在容器选项中启用。';

  @override
  String get mntCkNoBroken => '没有未完整安装的软件包';

  @override
  String get mntCkNoHeld => '没有锁定版本的软件包';

  @override
  String get mntCkNoThirdParty => '没有第三方软件源';

  @override
  String get mntCkNotVerified => '备份未经验证';

  @override
  String get mntCkNotVerifiedHint => '只有 Proxmox Backup Server 能够验证归档。实际测试一次还原才能确定。';

  @override
  String mntCkPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个常规更新待安装');
    return '$_temp0';
  }

  @override
  String get mntCkPendingHint => '请先安装常规更新。';

  @override
  String get mntCkRebootHint => '请在升级前重启系统。';

  @override
  String get mntCkRoot => 'root 权限';

  @override
  String get mntCkServices => '需要单独升级步骤的程序';

  @override
  String get mntCkServicesHint => '数据库和运行时环境的主版本经常会随之变化。请先阅读它们的升级说明。';

  @override
  String get mntCkSources => '发行版的软件源';

  @override
  String mntCkSourcesMixed(String names) {
    return '启用了其他版本的软件源：$names';
  }

  @override
  String get mntCkSourcesNone => '未启用任何发行版软件源。';

  @override
  String get mntCkSpace => '可用磁盘空间';

  @override
  String get mntCkSpaceUnknown => '无法确定。';

  @override
  String mntCkSpaceValue(String free, String needed) {
    return '可用 $free，建议 $needed';
  }

  @override
  String get mntCkSystem => '支持的起始版本';

  @override
  String get mntCkSystemBad => '系统当前运行的已不是此次升级所对应的起始版本。';

  @override
  String mntCkThirdParty(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个第三方软件源');
    return '$_temp0';
  }

  @override
  String get mntCkThirdPartyHint => '请确认它们是否已提供适用于新版本的软件包。如果没有，请在升级前将其禁用。';

  @override
  String get mntCkUpToDate => '所有常规更新均已安装';

  @override
  String get mntCkVerified => '备份已验证';

  @override
  String get mntCkVerifyFailed => '备份未通过验证';

  @override
  String get mntConsoleOnlyHint => '在此系统上，只有软件包管理器本身会显示全部更改，包括被移除的软件包和新的签名密钥。请在控制台中确认：';

  @override
  String get mntConsoleOnlyTitle => '在控制台中安装';

  @override
  String mntConsoleTab(String name) {
    return '升级 $name';
  }

  @override
  String get mntDetails => '详细信息';

  @override
  String mntDownloadSize(String size) {
    return '下载 $size';
  }

  @override
  String mntDuration(String duration) {
    return '用时：$duration';
  }

  @override
  String get mntFailInterruptedBefore => '之前的安装被中断，必须先将其完成。';

  @override
  String get mntFailLocked => '其他程序正在使用软件包管理器。请等其完成后重试。';

  @override
  String get mntFailNetwork => '无法下载软件包。请检查系统的网络和软件源。';

  @override
  String get mntFailNoSpace => '磁盘已满。请先释放一些空间，然后重新检查。';

  @override
  String get mntFailPackage => '有一个软件包无法安装。具体是哪一个，请查看输出。';

  @override
  String get mntFilterAll => '全部';

  @override
  String get mntFilterEmpty => '没有匹配的系统。';

  @override
  String get mntFilterKind => '按类型筛选';

  @override
  String get mntFilterOutdated => '旧版本';

  @override
  String get mntFilterProblems => '有问题';

  @override
  String get mntFilterRestart => '需重启';

  @override
  String get mntFilterUpdates => '有更新';

  @override
  String mntFreeSpaceOn(String mount) {
    return '$mount 可用空间';
  }

  @override
  String get mntGiveUp => '停止查询';

  @override
  String get mntGiveUpHint => '这不会更改系统上的任何内容：仍在运行的安装会继续。适用于系统已被恢复、替换或移除的情况。';

  @override
  String get mntGiveUpTitle => '停止查询结果？';

  @override
  String get mntGuided => '依次更新多个系统';

  @override
  String get mntGuidedContinue => '仍要继续';

  @override
  String get mntGuidedDone => '所有系统均已处理';

  @override
  String get mntGuidedDoneHint => '绝不会自动重启。概览中会显示哪些系统需要重启。';

  @override
  String get mntGuidedFinish => '完成';

  @override
  String get mntGuidedHint => '应用会逐个处理各系统。每次安装都需要你确认；如果某次安装失败，应用会就此停下。';

  @override
  String mntGuidedInstall(String name) {
    return '检查并更新 $name';
  }

  @override
  String mntGuidedNext(String name) {
    return '继续处理 $name';
  }

  @override
  String get mntGuidedSkip => '跳过';

  @override
  String get mntGuidedSkipped => '已跳过';

  @override
  String mntGuidedStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '开始处理 $count 个系统');
    return '$_temp0';
  }

  @override
  String get mntGuidedStopped => '此次更新未成功。请先查明原因，再继续处理下一个系统。';

  @override
  String get mntGuidedTitle => '引导式维护';

  @override
  String get mntGuidedWaiting => '正在等待结果…';

  @override
  String get mntHeld => '由你锁定版本';

  @override
  String get mntHistory => '更新历史';

  @override
  String get mntHistoryEmpty => '尚未通过本应用安装过更新。';

  @override
  String get mntHistoryNote => '显示在此设备上通过本应用启动的更新。';

  @override
  String get mntImpact => '预期影响';

  @override
  String get mntImpactDuration => '通常需要 15 到 60 分钟，磁盘较慢时会更久。';

  @override
  String get mntImpactLxc => '容器与节点共用内核；不会替换任何内核。';

  @override
  String get mntImpactNoWayBack => '只能通过还原备份来回退。';

  @override
  String get mntImpactQuestions => '软件包管理器会提出问题，例如如何处理已修改的配置文件。由你在控制台中决定。';

  @override
  String get mntImpactServices => '升级期间，服务会停止并重新启动。';

  @override
  String get mntImpactVm => '会安装新内核，最后需要重启。';

  @override
  String get mntIncomplete => '响应不完整';

  @override
  String get mntIncompleteHint => '系统的响应被截断，因此不会将任何内容显示为最新。请重试。';

  @override
  String get mntIndexAge => '软件包列表更新于';

  @override
  String get mntInstall => '安装更新…';

  @override
  String get mntInstallConfigNote => '你修改过的配置文件会保持原样。';

  @override
  String get mntInstallNodeNote => '你的实例会继续运行。节点不会自动重启。';

  @override
  String get mntInstallNow => '立即安装';

  @override
  String get mntInstallServicesNote => '服务可能会短暂重启。系统本身不会重启。';

  @override
  String mntInstallTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '安装 $count 个更新？');
    return '$_temp0';
  }

  @override
  String get mntInstalledVersion => '已安装版本';

  @override
  String get mntJobFailed => '安装失败';

  @override
  String get mntJobInterrupted => '安装中断';

  @override
  String get mntJobInterruptedHint => '安装完成之前，系统发生了重启或安装被终止。请检查系统。';

  @override
  String get mntJobLost => '无法确定结果';

  @override
  String get mntJobLostHint => '安装可能已全部完成、部分完成或根本没有执行。再次安装前，请先检查系统。';

  @override
  String get mntJobNotStarted => '安装未启动';

  @override
  String get mntJobNotStartedHint => '请求始终未到达系统。未安装任何内容。';

  @override
  String get mntJobOtherServer => '这属于另一台服务器，而不是当前服务器。';

  @override
  String get mntJobPlanChanged => '更新内容已变化';

  @override
  String get mntJobPlanChangedHint => '在你确认之后出现了新的软件包版本。未安装任何内容。请重新检查。';

  @override
  String get mntJobRunning => '正在安装更新';

  @override
  String get mntJobRunningHint => '安装在系统自身上运行。关闭应用或连接中断后，安装仍会继续。';

  @override
  String get mntJobSucceeded => '更新已安装';

  @override
  String get mntJobSucceededHint => '软件包管理器已完成，没有出现错误。';

  @override
  String get mntJobUnknown => '结果尚不清楚';

  @override
  String get mntJobUnknownHint => '目前不清楚安装是否已开始。系统一有响应，应用就会查询结果，并且不会再次启动安装。';

  @override
  String get mntJobWrongSystem => '系统不符';

  @override
  String get mntJobWrongSystemHint => '该系统不是你检查过的那个系统。未安装任何内容。';

  @override
  String get mntKeptBack => '暂不安装';

  @override
  String mntKeptConfigs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '保留了 $count 个配置文件');
    return '$_temp0';
  }

  @override
  String get mntKeptConfigsHint => '软件包带来了新版本，但你的配置文件有过修改，因此继续生效。新版本放在它们旁边：';

  @override
  String get mntKindNode => 'Proxmox 节点';

  @override
  String get mntKindSsh => 'SSH 主机';

  @override
  String mntLastContact(String time) {
    return '上次联系 $time';
  }

  @override
  String get mntLinkFailed => '未关联';

  @override
  String get mntLinkVerifying => '正在确认是否为正确的机器…';

  @override
  String mntLinked(String host, String name) {
    return '已将 $host 关联到 $name';
  }

  @override
  String mntMinutes(int count) {
    return '$count 分钟';
  }

  @override
  String get mntMore => '更多维护';

  @override
  String get mntNewVersion => '新版本';

  @override
  String get mntNoConsole => '应用没有此系统的控制台。请在其他终端中执行这些步骤。';

  @override
  String get mntNoContact => '与系统无连接';

  @override
  String get mntNoContactHint => '这并不能说明更新的状况：更新仍在系统上运行。连接一恢复，这里的显示就会继续。';

  @override
  String get mntNoSpaceBlock => '可用磁盘空间不足，无法安装这些更新。';

  @override
  String get mntNotStarted => '未安装任何内容';

  @override
  String get mntNotStartedCheckAgain => '更新列表已过时。请先重新检查。';

  @override
  String get mntNotStartedInProgress => '此系统上仍有其他更新或检查正在运行。';

  @override
  String get mntNotStartedRefused => '系统无法启动安装，例如因为磁盘已满或为只读。';

  @override
  String get mntNotStartedWrongSystem => '作出响应的系统不是你检查过的那个系统。请重新检查后再安装。';

  @override
  String get mntNothingToInstall => '一切都是最新的。';

  @override
  String get mntOpenConsole => '打开控制台';

  @override
  String get mntOrigin => '来源';

  @override
  String get mntOutput => '输出';

  @override
  String get mntPackageManager => '软件包管理器';

  @override
  String mntPackageNew(String version) {
    return '新增：$version';
  }

  @override
  String get mntPackageRemoved => '将被删除';

  @override
  String mntPackages(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个软件包');
    return '$_temp0';
  }

  @override
  String get mntPhaseChecking => '正在检查结果';

  @override
  String get mntPhaseDownloading => '正在下载';

  @override
  String get mntPhaseInstalling => '正在安装';

  @override
  String get mntPhaseStarting => '正在启动';

  @override
  String get mntPhaseVerifying => '正在核对系统和更新';

  @override
  String get mntPlanFailed => '软件包管理器无法计算出更新方案，因此无法在此安装任何内容。';

  @override
  String get mntProblemAgentDisabled => '客户机代理已关闭';

  @override
  String get mntProblemAgentDisabledHint => '应用通过 QEMU 客户机代理访问虚拟机。请在虚拟机中安装它，在虚拟机选项中启用，然后重启虚拟机 – 或者关联一台 SSH 主机。';

  @override
  String get mntProblemAgentExec => '客户机代理不允许执行命令';

  @override
  String get mntProblemAgentExecHint => '虚拟机中的客户机代理被配置为拒绝执行命令。请在虚拟机中更改该配置，或关联一台 SSH 主机。';

  @override
  String get mntProblemAgentForbidden => '缺少客户机代理权限';

  @override
  String get mntProblemAgentForbiddenHint =>
      '当前登录身份无权通过客户机代理运行命令。Proxmox VE 9 需要 VM.GuestAgent.Unrestricted，版本 8 需要 VM.Monitor。也可以改为关联一台 SSH 主机。';

  @override
  String get mntProblemAgentNotRunning => '客户机代理无响应';

  @override
  String get mntProblemAgentNotRunningHint => '客户机代理已启用，但未在虚拟机中运行。请在虚拟机中安装或启动它（软件包 qemu-guest-agent）– 或者关联一台 SSH 主机。';

  @override
  String get mntProblemMissing => '未找到实例';

  @override
  String get mntProblemMissingHint => '节点上没有此实例。它可能已被移动或删除。';

  @override
  String get mntProblemNoShell => '没有可用的 Shell';

  @override
  String get mntProblemNoShellHint => '该系统没有可供应用使用的 Linux Shell。这对于 Windows 和封闭式设备系统来说很正常。';

  @override
  String get mntProblemNotLinked => '缺少节点访问权限';

  @override
  String get mntProblemNotLinkedHint => '容器通过其节点更新。只需设置一次访问，即适用于所有容器。';

  @override
  String get mntProblemNotRoot => '缺少 root 权限';

  @override
  String get mntProblemNotRootHint => '更新需要 root 权限。请以 root 身份登录，或在系统上允许该用户免密使用 sudo。';

  @override
  String get mntProblemSignIn => '需要登录';

  @override
  String get mntProblemSignInHint => '未保存 SSH 主机的密码或密码短语。请登录以继续。';

  @override
  String get mntProblemStopped => '未运行';

  @override
  String get mntProblemStoppedHint => '只有在实例运行时才能检查更新。应用不会自行启动实例。';

  @override
  String get mntProblemWindows => '不支持 Windows';

  @override
  String get mntProblemWindowsHint => 'Windows 没有可靠的官方途径来通过客户机代理安装更新。请在虚拟机中使用 Windows 更新。';

  @override
  String get mntProblemWrongMachine => '这是另一台机器';

  @override
  String get mntProblemWrongMachineHint => '无法证明该 SSH 主机就是此系统，因此不会在其上执行任何操作。请选择正确的主机。';

  @override
  String get mntPveAllBackedUp => '每个实例都有备份';

  @override
  String get mntPveChecking => '节点正在运行官方检查清单…';

  @override
  String get mntPveGuide => '官方指南';

  @override
  String get mntPveIncomplete => '检查清单未运行到结束。没有列出问题并不能证明没有问题。';

  @override
  String mntPveNoBackup(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个实例没有备份');
    return '$_temp0';
  }

  @override
  String get mntPveNoTool => '当前的 Proxmox 版本不包含针对下一个主版本的检查清单，因此目前没有需要准备的内容。';

  @override
  String get mntPveNotAutomated => '应用有意不执行此升级：一旦出错，所有实例都会离线。请按照官方指南操作，最好能直接接触到机器。';

  @override
  String get mntPveReadiness => '下一个 Proxmox 版本';

  @override
  String get mntPveReadinessHint => '运行官方检查清单，不做任何更改';

  @override
  String mntPveResult(String tool) {
    return '$tool 的结果';
  }

  @override
  String get mntRecovery => '如果出现问题';

  @override
  String get mntRecoveryGuest => '如果升级中途停止，请重新登录控制台并重复最后一步。如果系统无法再正常工作，请在该实例的备份页面还原备份。';

  @override
  String get mntRecoverySsh => '如果升级中途停止，请重新连接并重复最后一步。Proxmox 不会备份此系统：如果它无法再正常工作，请使用你自己的备份。';

  @override
  String get mntRefreshFailed => '软件包列表未能完全刷新。显示的更新可能已过时。';

  @override
  String mntRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '仍有 $count 个更新待安装');
    return '$_temp0';
  }

  @override
  String mntRemovals(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '将卸载 $count 个软件包：$names');
    return '$_temp0';
  }

  @override
  String get mntRepairConfigure => '配置待处理的软件包';

  @override
  String get mntRepairFix => '安装缺少的依赖';

  @override
  String get mntRepairOpen => '在控制台中修复';

  @override
  String get mntRepairTitle => '完成安装';

  @override
  String get mntRestartBecause => '需要重启的原因';

  @override
  String get mntRestartFlagged => '部分更新要重启后才会生效。';

  @override
  String get mntRestartKernel => '新内核要重启后才会启用。';

  @override
  String get mntRestartKernelListed => '已安装较新的内核，通常在下次重启后启用。';

  @override
  String get mntRestartNeeded => '需要重启';

  @override
  String get mntRestartNotNeeded => '无需重启';

  @override
  String get mntRestartRecommended => '建议重启';

  @override
  String get mntRestartServices => '部分程序仍在使用已被替换的文件，重启可一次性全部更新。';

  @override
  String get mntRestartUnknown => '不确定是否需要重启';

  @override
  String get mntSafety => '后备措施';

  @override
  String mntSeconds(int count) {
    return '$count 秒';
  }

  @override
  String get mntSecurity => '安全';

  @override
  String mntSecurityCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个安全更新');
    return '$_temp0';
  }

  @override
  String get mntSecurityNone => '其中没有安全更新';

  @override
  String get mntSecurityUnknown => '安全更新：无法确定';

  @override
  String mntShowAllPackages(int count) {
    return '显示全部 $count 个';
  }

  @override
  String get mntSignIn => '登录';

  @override
  String get mntSnapshotNote => '快照是一种快速的额外回退方式，但不能替代备份：它位于同一存储上，会随该存储一起丢失。';

  @override
  String get mntSources => '软件源';

  @override
  String get mntSourcesEnterprise => '已启用企业版软件源，但没有订阅。无法加载其中的更新。';

  @override
  String get mntSourcesNoProxmox => '未启用任何 Proxmox 软件源：此节点不会收到 Proxmox 更新。';

  @override
  String mntSourcesOk(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个已启用的软件源');
    return '$_temp0';
  }

  @override
  String mntSpaceFreed(String size) {
    return '释放 $size';
  }

  @override
  String mntSpaceUsed(String size) {
    return '多占用 $size 磁盘空间';
  }

  @override
  String get mntStale => '上次检查已超过一周';

  @override
  String get mntStaleServices => '仍在使用旧文件的服务';

  @override
  String mntStaleServicesHint(String names) {
    return '以下程序在重启之前仍会使用已被替换的文件：$names';
  }

  @override
  String mntStartedAt(String when) {
    return '开始时间：$when';
  }

  @override
  String get mntStarting => '正在启动…';

  @override
  String get mntStatusFailed => '更新失败';

  @override
  String get mntStatusNotChecked => '未检查';

  @override
  String get mntStatusProblem => '检查失败';

  @override
  String get mntStatusRestart => '需要重启';

  @override
  String get mntStatusRunning => '正在安装';

  @override
  String get mntStatusUnknownJob => '结果未知';

  @override
  String get mntStatusUnsupported => '不支持';

  @override
  String get mntStatusUpToDate => '已是最新';

  @override
  String get mntStepFull => '完整升级';

  @override
  String get mntStepHold => '保护会话';

  @override
  String get mntStepHoldHint => '连接中断后，再次运行此命令即可回到同一会话。';

  @override
  String get mntStepInstallUpgrader => '安装 Ubuntu 的升级工具';

  @override
  String get mntStepMinimal => '先进行最小升级';

  @override
  String get mntStepRefresh => '刷新软件包列表';

  @override
  String get mntStepRelease => '开始发行版升级';

  @override
  String get mntStepSaveSources => '备份软件源配置';

  @override
  String get mntStepSwitchSources => '将软件源切换到新版本';

  @override
  String get mntSteps => '升级步骤';

  @override
  String get mntStepsConsoleHint => '请在容器控制台中以 root 身份登录。手机断开连接时，控制台仍会在节点上继续运行。';

  @override
  String get mntStepsSshHint => '如果跳过第一步，SSH 会话会随连接一起结束 – 而此时升级可能正进行到一半。';

  @override
  String mntSumChecked(int checked, int total) {
    return '已检查 $checked / $total 个系统';
  }

  @override
  String mntSumFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个更新失败');
    return '$_temp0';
  }

  @override
  String get mntSumNone => '尚未检查任何系统';

  @override
  String get mntSumOk => '所有已检查的系统均为最新';

  @override
  String mntSumRestart(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个需要重启');
    return '$_temp0';
  }

  @override
  String mntSumRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个更新进行中');
    return '$_temp0';
  }

  @override
  String mntSumSecurity(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个有安全更新');
    return '$_temp0';
  }

  @override
  String mntSumUpdates(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个系统有更新');
    return '$_temp0';
  }

  @override
  String mntSupportEnded(String date) {
    return '自$date起不再提供安全更新';
  }

  @override
  String get mntSupportEndedShort => '版本已停止支持';

  @override
  String mntSupportEnding(String date) {
    return '支持将于$date结束';
  }

  @override
  String get mntSupportEndingShort => '即将停止支持';

  @override
  String mntSupportLts(String date) {
    return '长期支持至$date';
  }

  @override
  String get mntSupportUnknown => '支持期限未知';

  @override
  String mntSupportedUntil(String date) {
    return '支持至$date';
  }

  @override
  String get mntSystemGone => '当前服务器上已不存在此系统。';

  @override
  String get mntSystems => '系统';

  @override
  String get mntTechnicalDetails => '技术详情';

  @override
  String get mntTemplateDownload => '下载新版本';

  @override
  String mntTemplateNewer(String version) {
    return '版本 $version 可用';
  }

  @override
  String get mntTemplates => '容器模板';

  @override
  String get mntTemplatesCurrent => '你的模板均为最新';

  @override
  String get mntTemplatesHint => '查找新版本';

  @override
  String get mntTemplatesIntro => '将已下载的模板与 Proxmox 目录进行比较。现有容器不会改变。';

  @override
  String get mntUnlink => '取消关联';

  @override
  String get mntUnmanagedConsoleHint => '应用本身无法显示或安装这些软件包。你可以在控制台中使用常用命令进行更新：';

  @override
  String get mntUnmanagedHint => '此系统会自行更新，或者没有应用可识别的软件包管理器。';

  @override
  String mntUnmanagedTitle(String os) {
    return '$os：无法直接更新';
  }

  @override
  String get mntUpdates => '更新';

  @override
  String mntUpdatesOf(String name) {
    return '更新 · $name';
  }

  @override
  String get mntUpgradeBlocked => '请先解决标为红色的问题。';

  @override
  String get mntUpgradeChecking => '正在检查系统…';

  @override
  String get mntUpgradeConfirmBody => '除了还原备份，没有其他回退方法。此系统上的服务将会中断。';

  @override
  String mntUpgradeConfirmTitle(String name, String os, String version) {
    return '将 $name 升级到 $os $version？';
  }

  @override
  String mntUpgradeDone(String os) {
    return '当前运行 $os';
  }

  @override
  String get mntUpgradeDoneHint => '所有软件包均已安装。请重启系统并检查各项服务。在确认一切正常之前，请保留备份。';

  @override
  String get mntUpgradeIntro => '这不是普通更新：整个系统会迁移到新的发行版本。应用负责检查和准备；升级本身由你在控制台中执行。';

  @override
  String get mntUpgradeNone => '没有应用已知可安全升级到的更高版本。';

  @override
  String get mntUpgradeStart => '开始引导式升级';

  @override
  String get mntUpgradeSubtitle => '升级到新版本，含检查和分步指南';

  @override
  String mntUpgradeTo(String os, String version) {
    return '升级到 $os $version';
  }

  @override
  String get mntUpgradeUnfinished => '升级已开始，但尚未完成。请继续执行控制台中的步骤；重复某个步骤不会造成损害。';

  @override
  String get mntUpgradeVerify => '检查结果';

  @override
  String get mntUpgrades => '系统升级';

  @override
  String mntUpgradesEnded(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个系统已停止支持');
    return '$_temp0';
  }

  @override
  String get mntUpgradesHint => 'Proxmox 与你的系统的新主版本';

  @override
  String get mntUpgradesNone => '暂无待办。已检查的系统均运行受支持的版本，应用也没有适用于它们的升级。';

  @override
  String mntUpgradesReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个系统有新版本');
    return '$_temp0';
  }

  @override
  String get mntUpgradesSystems => '操作系统';

  @override
  String mntUpgradesUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个系统尚未检查，未在此列出。');
    return '$_temp0';
  }

  @override
  String get mode => '模式';

  @override
  String get more => '更多';

  @override
  String get moveUp => '上移';

  @override
  String get name => '名称';

  @override
  String get navData => '数据';

  @override
  String get navMaintenance => '维护';

  @override
  String get navOverview => '概览';

  @override
  String get navSettings => '设置';

  @override
  String get navSystems => '系统';

  @override
  String get navTerminal => '终端';

  @override
  String get nesting => '嵌套';

  @override
  String get nestingHint => '使用较新的 systemd 发行版以及在容器内运行 Docker 时需要';

  @override
  String get netChangeRunningHint => '客户机正在运行。更改网络可能会中断你与它的连接。';

  @override
  String get network => '网络';

  @override
  String get networkDevices => '网络设备';

  @override
  String networkSemantics(String down, String up) {
    return '网络：下载 $down，上传 $up';
  }

  @override
  String get newContainer => '新建容器';

  @override
  String get newContainerHint => '轻量级 Linux 容器（LXC）';

  @override
  String newSize(String size) {
    return '新大小：$size';
  }

  @override
  String get newVm => '新建虚拟机';

  @override
  String get newVmHint => '从 ISO 镜像安装的完整虚拟机（QEMU/KVM）';

  @override
  String get newVmid => '新 ID（VMID）';

  @override
  String get next => '下一步';

  @override
  String get no => '否';

  @override
  String get noAlerts => '未发现问题';

  @override
  String get noBackups => '此实例尚无备份';

  @override
  String get noBackupsYet => '未找到备份';

  @override
  String get noBridges => '在此节点上未找到网桥。';

  @override
  String get noDisks => '没有可扩容的磁盘';

  @override
  String get noInstances => '此服务器上尚无实例';

  @override
  String get noMatches => '没有符合筛选条件的实例';

  @override
  String get noMedium => '无介质';

  @override
  String get noMediumHint => '稍后再挂载 ISO，或从网络引导';

  @override
  String get noNetworkDevices => '没有网络设备';

  @override
  String get noOnlineNode => '没有在线的节点。';

  @override
  String get noOnlineNodes => '没有在线的节点';

  @override
  String get noServer => '没有服务器';

  @override
  String get noServerHint => '此部分属于 Proxmox VE。连接服务器后即可使用。';

  @override
  String get noSnapshots => '尚无快照。';

  @override
  String noStorageFor(String content) {
    return '此节点上没有支持“$content”的已激活存储。';
  }

  @override
  String get noStorages => '未找到存储';

  @override
  String get noTasks => '没有近期任务';

  @override
  String get noTemplates => '此节点上尚无容器模板。';

  @override
  String get node => '节点';

  @override
  String get nodeActions => '操作';

  @override
  String get nodeConnectionLost => '在节点恢复之前，本应用会失去连接。';

  @override
  String get nodeCpuModel => '处理器';

  @override
  String get nodeDisks => '磁盘和 ZFS';

  @override
  String nodeFailedTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '7 天内有 $count 个任务失败');
    return '$_temp0';
  }

  @override
  String get nodeKernel => '内核';

  @override
  String get nodeNeedsPowerOn => '节点不会自行开机（只能通过电源按钮、Wake-on-LAN 或 IPMI 开机）。';

  @override
  String get nodeNetwork => '网络接口';

  @override
  String get nodeNetworkReadOnly => '只读。更改网络 – 尤其是本应用连接所用的接口 – 可能会切断与服务器的连接；请在 Proxmox Web 界面中更改，并确保随时可以使用控制台。';

  @override
  String get nodeNoDiskData => '未报告磁盘数据。';

  @override
  String get nodeNoInterfaces => '未报告接口。';

  @override
  String get nodeOffline => '离线';

  @override
  String get nodePveVersion => 'Proxmox VE';

  @override
  String get nodeReboot => '重启节点';

  @override
  String get nodeRebootHint => '重启主机及其上所有运行中的实例。';

  @override
  String get nodeRootFs => '系统盘';

  @override
  String nodeRunningGuests(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个运行中的实例将被关机', zero: '没有运行中的实例');
    return '$_temp0';
  }

  @override
  String get nodeSectionUnavailable => '暂不可用。';

  @override
  String get nodeShell => '节点 Shell';

  @override
  String get nodeShutdown => '节点关机';

  @override
  String get nodeShutdownBody => 'Proxmox 会将运行中的实例关机，然后关闭主机电源。未能及时关机的实例（通常 3 分钟）会被 Proxmox 强制关闭。请输入节点名称以确认。';

  @override
  String get nodeShutdownHint => '关闭主机电源。之后需要有人重新开机。';

  @override
  String nodeShutdownRequested(String node) {
    return '已请求 $node 关机';
  }

  @override
  String nodeShutdownTitle(String node) {
    return '将 $node 关机？';
  }

  @override
  String nodeSockets(int count) {
    return '$count 个插槽';
  }

  @override
  String get nodeSystem => '系统';

  @override
  String get nodeTasks => '此节点上的任务';

  @override
  String get nodeUpdates => '系统更新';

  @override
  String nodeUpdatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个可用更新');
    return '$_temp0';
  }

  @override
  String get nodes => '节点';

  @override
  String get notes => '备注';

  @override
  String get notesEdit => '编辑备注';

  @override
  String get notesEmpty => '暂无备注。';

  @override
  String get notesHint => '这里运行什么、如何访问、需要注意什么…';

  @override
  String get notesSaved => '备注已保存';

  @override
  String get online => '在线';

  @override
  String get openInBrowser => '在浏览器中打开';

  @override
  String get openInBrowserHint => 'Proxmox Web 界面';

  @override
  String get openInBrowserVmHint => 'Proxmox Web 界面中的图形控制台（noVNC）';

  @override
  String get operatingSystem => '操作系统';

  @override
  String get optional => '可选';

  @override
  String get os => '操作系统';

  @override
  String get osOther => '其他';

  @override
  String get osUnmanaged => '非托管';

  @override
  String get outcomeFailed => '失败';

  @override
  String get outcomeOk => '成功';

  @override
  String get outcomeRunning => '运行中';

  @override
  String get outcomeUnknown => '未知';

  @override
  String get outcomeWarning => '有警告';

  @override
  String get password => '密码';

  @override
  String get passwordOrKeyRequired => '请设置密码或至少一个 SSH 密钥。';

  @override
  String get passwordRequired => '请输入密码';

  @override
  String get paste => '粘贴';

  @override
  String get pasteMultilineBody => '每个换行符都可能立即执行一条命令。请在粘贴前检查文本。';

  @override
  String pasteMultilineTitle(int count) {
    return '粘贴 $count 行？';
  }

  @override
  String get pendingBackup => '正在备份…';

  @override
  String get pendingClone => '正在克隆…';

  @override
  String get pendingDelete => '正在删除…';

  @override
  String get pendingGeneric => '正在处理…';

  @override
  String get pendingReboot => '正在重启…';

  @override
  String pendingRestart(String keys) {
    return '重启后才会生效：$keys';
  }

  @override
  String get pendingRestore => '正在还原…';

  @override
  String get pendingResume => '正在恢复…';

  @override
  String get pendingShutdown => '正在关机…';

  @override
  String get pendingStart => '正在启动…';

  @override
  String get pendingStop => '正在停止…';

  @override
  String get pendingSuspend => '正在暂停…';

  @override
  String get period24Hours => '24 小时';

  @override
  String get period30Days => '30 天';

  @override
  String get period7Days => '7 天';

  @override
  String get permissionUnknownNote => '无法检查你的权限。执行操作时由 Proxmox 决定是否允许。';

  @override
  String get physicalDisks => '物理磁盘';

  @override
  String get pressBackAgainToExit => '再按一次返回键退出';

  @override
  String get privacyPoint1 => '无遥测、无分析、无广告、无跟踪器。';

  @override
  String get privacyPoint2 => '应用只与你添加的 Proxmox 服务器以及（如已设置）你自己的 VPN 服务器通信。没有 GATGET 云，也没有账号。';

  @override
  String get privacyPoint3 => '令牌密钥、密码和 VPN 密钥以加密方式存储在 Android Keystore 或 iOS 钥匙串中，并且不会包含在备份内。';

  @override
  String get privacyPoint4 => '完整的源代码是公开的，任何人都可以审查。';

  @override
  String get privacyPoint5 => '只有在你开启后，更新检查才会向 GitHub 查询最新版本，且无需账号。诊断日志会一直留在设备上，直到你分享它。';

  @override
  String get privacySubtitle => '无遥测，无云端';

  @override
  String get privacyTitle => '隐私';

  @override
  String get privileged => '特权';

  @override
  String get privilegedNeedsSysModify => '特权容器需要 / 上的 Sys.Modify 权限。';

  @override
  String get privilegedWarning => '特权容器一旦被攻破，可能会危及主机。请仅在必要时使用。';

  @override
  String get pruneChanged => '归档列表在预览之后发生了变化。未删除任何内容 – 请重新查看预览。';

  @override
  String get pruneConfirmBody => '将永久删除预览中列出的归档，不多也不少。如果列表在此期间发生变化，则不会删除任何内容。请输入归档数量以确认。';

  @override
  String pruneConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '删除 $count 个归档？');
    return '$_temp0';
  }

  @override
  String pruneDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '已删除 $count 个归档');
    return '$_temp0';
  }

  @override
  String get pruneExplained => '仅为预览：在你确认之前，不会删除任何内容。受保护的归档绝不会被删除。';

  @override
  String get pruneKeep => '保留';

  @override
  String get prunePickStorage => '选择一个存储以预览清理结果。';

  @override
  String get prunePreview => '清理';

  @override
  String get pruneRemove => '将删除';

  @override
  String pruneRun(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '删除 $count 个归档', zero: '没有可删除的归档');
    return '$_temp0';
  }

  @override
  String pruneSummary(int remove, int keep) {
    return '将删除 $remove 个 · 保留 $keep 个';
  }

  @override
  String get pruneUntouched => '不处理（名称不符合 vzdump 格式）';

  @override
  String get quietCauseConsoleGetty => '如果按 Enter 无效：控制台模式“console”需要容器内的 /dev/console 上运行登录服务（getty）。';

  @override
  String get quietCauseConsoleOff => '容器的控制台设备已禁用（console: 0）。';

  @override
  String get quietCauseLoginPrompt => '连接之前输出的登录提示不会再次显示。按 Enter 即可显示。';

  @override
  String get quietCauseNoTty => '容器没有终端（tty: 0）。请将 tty 至少设为 1，或使用控制台模式“shell”。';

  @override
  String get quietCauseNotConfirmed => '服务器尚未确认控制台登录。这表明问题出在连接上，而不是容器。请尝试重新连接。';

  @override
  String get quietCauseShell => '控制台模式“shell”通常会立即显示提示符。Shell 可能正忙或正在等待输入。';

  @override
  String get quietCauseTtyGetty => '如果按 Enter 无效：控制台模式“tty”需要容器内的 tty1 上运行登录服务（getty）。某些精简模板没有该服务。';

  @override
  String quietConsoleSettings(String mode, int tty, int console) {
    return '控制台模式：$mode · tty：$tty · console：$console';
  }

  @override
  String get ram => '内存';

  @override
  String get ramLastHour => '内存 · 最近一小时';

  @override
  String get recentActivity => '最近活动';

  @override
  String get refresh => '刷新';

  @override
  String get refreshHint => '已打开页面的更新频率';

  @override
  String get refreshOff => '关闭';

  @override
  String get refreshTitle => '自动刷新';

  @override
  String get rememberPassword => '记住密码';

  @override
  String get rememberPasswordHint => '加密存储在此设备上。提示：API 令牌是更安全的选择。';

  @override
  String get remove => '移除';

  @override
  String get removeFavorite => '取消收藏';

  @override
  String get removeInterfaceBody => '客户机会立即或在下次重启后失去此网络连接。';

  @override
  String removeInterfaceTitle(String key) {
    return '移除 $key？';
  }

  @override
  String get repeatPassword => '再次输入密码';

  @override
  String get required => '必填';

  @override
  String resizeDiskTitle(String disk, String name) {
    return '扩容 $name 的 $disk';
  }

  @override
  String get resizeLxcHint => '磁盘只能扩大，不能缩小。Proxmox 会自动扩展容器的文件系统。';

  @override
  String get resizeVmHint => '磁盘只能扩大，不能缩小。之后请在虚拟机内扩展分区和文件系统。';

  @override
  String get resources => '资源';

  @override
  String get restore => '还原';

  @override
  String get restoreAsNew => '新实例';

  @override
  String get restoreBackup => '还原备份';

  @override
  String restoreDone(int vmid) {
    return '备份已还原到 $vmid';
  }

  @override
  String get restoreFromArchiveHint => '在下一页选择目标和选项。';

  @override
  String get restoreNeedsGuest => '该实例已不存在。请在 Proxmox Web 界面中还原。';

  @override
  String get restoreNeedsStop => '必须先停止实例，才能将其替换。';

  @override
  String get restoreOverwriteAction => '用备份替换';

  @override
  String restoreOverwriteBody(String date) {
    return '当前状态会被 $date 的备份替换。此操作无法撤销。';
  }

  @override
  String restoreOverwriteTitle(String name) {
    return '替换 $name？';
  }

  @override
  String get restoreReplace => '替换';

  @override
  String restoreReplaceHint(String code) {
    return '$code 会被备份覆盖。其当前磁盘会被删除。';
  }

  @override
  String get restoreTarget => '还原为';

  @override
  String restoreTitle(int vmid) {
    return '将备份还原到 $vmid';
  }

  @override
  String get retention => '保留规则';

  @override
  String get retentionEmpty => '请至少设置一个值，或选择“全部保留”。';

  @override
  String get retentionFromStorage => '按存储设置';

  @override
  String get retentionHint => '保留规则决定 Proxmox 在每次运行后删除哪些较旧的归档。';

  @override
  String get retentionKeepAll => '全部保留';

  @override
  String get retentionOwn => '为此作业单独设置保留规则';

  @override
  String get retry => '重试';

  @override
  String get rollback => '回滚';

  @override
  String get rollbackBody => '创建此快照之后的所有更改都会丢失。运行中的客户机会因回滚而停止。';

  @override
  String rollbackDone(String snapshot) {
    return '已回滚到 $snapshot';
  }

  @override
  String get rollbackHint => '回到此状态';

  @override
  String rollbackTitle(String name, String snapshot) {
    return '将 $name 回滚到 $snapshot？';
  }

  @override
  String get rootDisk => '根磁盘存储';

  @override
  String get rootPassword => 'root 密码';

  @override
  String get rstActive => '正在重启…';

  @override
  String rstBlockAccess(String privilege, String path) {
    return '此登录无权重启。管理员可在 Proxmox 的 Datacenter → Permissions 中为 $path 授予权限 $privilege。';
  }

  @override
  String get rstBlockBusy => '该系统正在安装软件包，或有程序请求不要关机。现在重启可能会损坏系统。';

  @override
  String rstBlockLock(String lock) {
    return '已被 Proxmox 锁定（$lock）。请等待该操作完成。';
  }

  @override
  String get rstBlockOther => '此处已有重启正在进行。';

  @override
  String get rstBlockStopped => '当前未运行，无需重启。';

  @override
  String rstBlockUpdate(String names) {
    return '正在安装更新：$names。请等待完成。';
  }

  @override
  String get rstBody => '系统将正常关机并重新启动。其上的服务会短暂不可用。不会强制执行。';

  @override
  String get rstBodyCt => '容器将正常关机后重新启动，其服务会短暂不可用。不会强制执行：如果容器没有关机，由你决定如何处理。';

  @override
  String get rstCanClose => '你可以关闭此窗口，状态仍会显示在系统页面上。';

  @override
  String get rstCheckAgain => '重新检查';

  @override
  String get rstChecking => '正在检查当前运行的内容…';

  @override
  String get rstConsent => '仍然重启并中断这些操作';

  @override
  String get rstDone => '已重启';

  @override
  String rstDoneHint(String name) {
    return '$name 已恢复，重启已确认。';
  }

  @override
  String get rstFailed => '未重启';

  @override
  String get rstFailedHint => '重启未成功。';

  @override
  String get rstForce => '强制关机并重启…';

  @override
  String rstForceBody(String name) {
    return '这相当于直接拔掉电源：$name 尚未保存的数据会丢失，数据库可能损坏。之后 Proxmox 会重新启动它。';
  }

  @override
  String get rstForceNow => '立即强制关机并重启';

  @override
  String get rstGuestsBusy => '其上的某个容器正在安装软件，重启会中断安装。';

  @override
  String get rstHangs => '容器没有关机';

  @override
  String rstHangsHint(String name) {
    return '上次查看时 $name 仍在运行，未执行任何强制操作。重启等待期间，Proxmox 会锁定该容器，备份等其他操作无法进行。';
  }

  @override
  String rstInhibited(String name) {
    return '“$name”请求现在不要关机。';
  }

  @override
  String get rstKeepWaiting => '继续等待';

  @override
  String rstManaged(String names) {
    return '受高可用性管理，由集群决定迁移还是重启：$names';
  }

  @override
  String get rstNodeBody =>
      'Proxmox 会关闭正在运行的实例并重启主机。未能及时关机的实例（通常 3 分钟）会被 Proxmox 强制关闭。之后启动标记为“开机启动”的实例。在此之前，其上的所有内容均不可用。';

  @override
  String get rstNotRestarted => '可能未重启';

  @override
  String get rstNotRestartedHint => '没有得到明确答复，系统仍在继续运行。请求没有重新发送。';

  @override
  String get rstNow => '立即重启';

  @override
  String get rstOffline => '正在重启…';

  @override
  String get rstOfflineHint => '连接已断开，这在重启期间是正常的。应用会继续检查，并在系统恢复时通知你。';

  @override
  String get rstOverdue => '耗时比平时更长，应用会继续检查。如果一直没有变化，请检查机器本身：屏幕、电源、网络。';

  @override
  String get rstQuorum => '没有此节点，集群可能会失去多数。在它恢复之前，其他节点无法启动或更改任何内容。';

  @override
  String get rstRecheck => '自检查以来情况已变化，请重新查看。';

  @override
  String get rstRequesting => '正在请求重启…';

  @override
  String get rstSignIn => '登录以查看结果';

  @override
  String get rstSignInHint => '此 SSH 主机的密码未保存，因此应用无法自行检查。';

  @override
  String get rstStayedOff => '已关机，但未重新启动';

  @override
  String rstStayedOffHint(String name) {
    return '$name 已关闭。可在 Proxmox 的最近任务中查看原因，也可在其页面上启动。';
  }

  @override
  String rstStaysOff(String names) {
    return '以下实例不会自动重新启动：$names';
  }

  @override
  String rstStaysOffUnknown(String names) {
    return '无法确认以下实例是否会重新启动：$names';
  }

  @override
  String get rstStopping => '正在关机…';

  @override
  String get rstStoppingHint => '服务正在有序停止，随后将重新启动。';

  @override
  String get rstStoppingNodeHint => '首先关闭实例，可能需要几分钟。';

  @override
  String rstTarget(String name) {
    return '正在请求重启 $name。';
  }

  @override
  String rstTasks(String tasks) {
    return '正在运行：$tasks';
  }

  @override
  String get rstTasksPartly => '此登录可能看不到所有正在运行的任务。请确认没有备份或迁移正在进行。';

  @override
  String rstTitle(String name) {
    return '重启 $name？';
  }

  @override
  String get rstUnreachable => '尚未恢复连接';

  @override
  String get rstUnreachableHint => '系统已离线，在应用检查期间没有恢复。请检查机器本身：屏幕、电源、网络。';

  @override
  String get rstWithdraw => '取消重启';

  @override
  String get rstWithdrawn => '已取消重启';

  @override
  String rstWithdrawnHint(String name) {
    return '$name 此前已收到关机请求，因此之后仍可能关机。应用不会自动重新启动它。';
  }

  @override
  String runningCount(int count) {
    return '$count 个运行中';
  }

  @override
  String get saConnections => '连接';

  @override
  String get saEmpty => '设置第一个连接：服务器、NAS、云存储或本机文件夹。';

  @override
  String get saProxmoxHint => '增加节点、容器、虚拟机、负载和备份';

  @override
  String get saSystemsEmpty => '通过 SSH 访问的系统会显示在这里。';

  @override
  String get sameStorage => '与源相同的存储';

  @override
  String get save => '保存';

  @override
  String get saveAndTest => '测试并保存';

  @override
  String get saveChanges => '保存更改';

  @override
  String saveConfigTitle(String name) {
    return '保存 $name 的配置';
  }

  @override
  String saveInterfaceTitle(String key, String name) {
    return '保存 $name 的 $key';
  }

  @override
  String get savedCommands => '已保存的命令';

  @override
  String get savedCommandsEmpty => '尚无已保存的命令。';

  @override
  String get savedCommandsHint => '命令只会被键入，绝不会自动运行。请检查后自行按 Enter。';

  @override
  String get schedulePresetDaily => '每天 03:00';

  @override
  String get schedulePresetSixHours => '每 6 小时';

  @override
  String get schedulePresetWeekdays => '周一至周五 03:00';

  @override
  String get schedulePresetWeekly => '每周日 03:00';

  @override
  String get seabiosHint => '传统 BIOS；几乎适用于所有操作系统';

  @override
  String get searchTemplates => '搜索模板';

  @override
  String secondsShort(int seconds) {
    return '$seconds 秒';
  }

  @override
  String get secretRequired => '请输入令牌密钥';

  @override
  String get secretsStoredLocally => '凭据仅以加密方式存储在此设备上，并且只会发送给此服务器。';

  @override
  String serverAdded(String name) {
    return '$name 已添加';
  }

  @override
  String get serverChangedAbort => '当前服务器已切换。未执行任何操作。';

  @override
  String get serverNameHelper => '可选 – 默认使用集群或节点名称';

  @override
  String get serverNameLabel => '显示名称';

  @override
  String get serverSaved => '服务器已保存';

  @override
  String get serversTitle => '服务器';

  @override
  String get sessionConnecting => '正在连接…';

  @override
  String sessionConnectingTo(String name) {
    return '正在连接 $name…';
  }

  @override
  String get sessionLoginRequired => '需要登录';

  @override
  String get sessionOffline => '未连接';

  @override
  String get settingsAbout => '关于';

  @override
  String get settingsAppUpdates => '应用更新';

  @override
  String get settingsAppearance => '外观';

  @override
  String get settingsData => '数据';

  @override
  String get settingsGeneral => '通用';

  @override
  String get settingsSecurity => '安全';

  @override
  String get shAdd => '添加连接';

  @override
  String get shAddressInvalid => '地址无效';

  @override
  String get shAllGood => '一切正常：连接、登录和文件。';

  @override
  String get shAppPassword => '应用密码';

  @override
  String get shAppPasswordHelp => '在 Nextcloud 的“设置 › 安全”中创建，可随时在那里撤销。';

  @override
  String get shBrowser => '在浏览器中登录';

  @override
  String get shBrowserHint => 'Nextcloud 会为本应用单独创建应用密码，双重验证也适用。应用不会看到你的真实密码。';

  @override
  String get shBrowserPinned => '浏览器不认识此证书，会显示警告。输入密码之前，请在浏览器中将其与你确认过的指纹进行比对。或者自行在 Nextcloud 中创建应用密码，并在此处输入。';

  @override
  String get shBrowserWaiting => '正在等待你在浏览器中允许访问…';

  @override
  String get shByHand => '手动输入应用密码';

  @override
  String get shCertConfirmed => '你已确认的证书';

  @override
  String get shCertForget => '忘记证书';

  @override
  String get shConnectSave => '连接并保存';

  @override
  String get shDavAddress => '地址';

  @override
  String get shDavAddressHelp => '对于 Nextcloud，填写你在浏览器中打开的地址即可。';

  @override
  String get shDelete => '删除连接';

  @override
  String get shDeleteBody => '只会移除保存在本应用中的连接及其密码，不会删除任何文件。';

  @override
  String get shDeleteDevice => '移除文件夹';

  @override
  String get shDeleteDeviceBody => '应用会放弃对此文件夹的访问权限，文件保持不动。';

  @override
  String get shDiagnose => '检查连接';

  @override
  String get shDomain => '域';

  @override
  String get shDomainHelp => '仅用于 Windows 域账户';

  @override
  String get shEdit => '编辑连接';

  @override
  String get shEncrypted => '仅限加密连接';

  @override
  String get shEncryptedHint => '拒绝不支持 SMB 3 加密的服务器。不启用时，内容始终防篡改，并在服务器支持时加密。';

  @override
  String get shErrAccount => '该账户无法登录';

  @override
  String get shErrAccountHint => '账户被锁定、停用或需要先修改密码，只能在服务器上解决。';

  @override
  String get shErrBusy => '尝试次数过多';

  @override
  String get shErrBusyHint => '服务器要求稍候，请几分钟后重试。';

  @override
  String get shErrCert => '证书不受信任';

  @override
  String get shErrCertHint => '它不是你确认过的证书，或无人为其担保。如果不是你自己更换的，请不要连接。可在连接设置中查看。';

  @override
  String get shErrFolder => '无法访问文件夹';

  @override
  String get shErrFolderHint => '文件夹被移动或删除、存储卡已取出，或 Android 收回了权限。请重新选择。';

  @override
  String get shErrForbidden => '没有访问权限';

  @override
  String get shErrForbiddenHint => '登录成功，但此用户无权打开。';

  @override
  String get shErrGuest => '仅以访客身份登录';

  @override
  String get shErrGuestHint => '服务器不认识此用户，会让你以无保护的访客身份进入。请检查用户名。';

  @override
  String get shErrLostHint => '连接已中断，请重试。';

  @override
  String get shErrMaintenance => '服务器正在维护';

  @override
  String get shErrMaintenanceHint => '请在维护结束后重试。';

  @override
  String get shErrMissing => '服务器上未找到';

  @override
  String get shErrMissingHint => '服务器上不存在该共享或地址，请检查拼写。';

  @override
  String get shErrMoved => '服务器将应用重定向到别处';

  @override
  String get shErrMovedHint => '为确保密码只发送到你输入的地址，应用不会跟随。请输入最终地址。';

  @override
  String get shErrOld => '仅支持 SMB 1';

  @override
  String get shErrOldHint => '此服务器仅提供过时且不安全的 SMB 1。请在服务器上启用 SMB 2 或 3。';

  @override
  String get shErrPassword => '需要密码';

  @override
  String get shErrPasswordHint => '此连接没有保存密码。';

  @override
  String get shErrPlain => '服务器不加密';

  @override
  String get shErrPlainHint => '你要求加密，但此服务器不提供。请在服务器上启用，或在此连接中更改。';

  @override
  String get shErrService => '那里响应的是其他服务';

  @override
  String get shErrServiceHint => '服务器可访问，但不支持此协议。请检查地址和端口。';

  @override
  String get shErrSignInHint => '服务器拒绝此用户名和密码。';

  @override
  String get shErrTampered => '传输途中内容被更改';

  @override
  String get shErrTamperedHint => '某个响应的签名不正确，应用已断开连接。如果再次发生，可能有人在干扰。';

  @override
  String get shErrUnsafe => '无法建立安全连接';

  @override
  String get shErrUnsafeHint => '应用与服务器未能就安全方式达成一致，应用不会降低要求。';

  @override
  String shExists(String name) {
    return '$name 已设置';
  }

  @override
  String shFactEncrypted(String dialect) {
    return '$dialect，已加密';
  }

  @override
  String shFactOpen(String dialect) {
    return '$dialect，无任何保护（访客）';
  }

  @override
  String shFactSigned(String dialect) {
    return '$dialect，防篡改但未加密';
  }

  @override
  String get shFindAgain => '重新搜索';

  @override
  String get shFindAway => '只有通过私有地址（在家或经由 VPN）连接 Proxmox 时，应用才会搜索你的 Proxmox 系统。';

  @override
  String shFindCount(int count) {
    return '在 Proxmox 中找到 $count 个';
  }

  @override
  String get shFindKnown => '已设置';

  @override
  String get shFindNone => '在 Proxmox 中没有找到。请自行输入地址。';

  @override
  String get shFindNoneCloud => '在 Proxmox 中没有找到。请输入你在浏览器中打开的地址。';

  @override
  String get shFindRunning => '正在检查运行中的 Proxmox 系统…';

  @override
  String get shFindUnsure => '未确认：请先检查证书';

  @override
  String get shFolderAgain => '重新选择文件夹';

  @override
  String get shFolderOther => '此文件夹属于其他应用。请选择内部存储、存储卡或 U 盘中的文件夹。';

  @override
  String get shGroup => '共享与云';

  @override
  String get shGroupDevice => '此手机';

  @override
  String get shGuest => '不使用账户（访客）';

  @override
  String get shGuestHint => '访客没有任何保护：同一网络中的任何人都可能读取或篡改传输内容。仅用于本就公开的文件。';

  @override
  String get shHomeEmpty => '在这里管理服务器、NAS、云端以及此手机文件夹中的文件：通过 SSH、SMB、WebDAV 或 Proxmox。';

  @override
  String get shHttpsOnly => '仅支持 https://，否则途中任何人都能读到你的密码。';

  @override
  String get shKindDav => 'Nextcloud 或 WebDAV';

  @override
  String get shKindDavHint => '通过 HTTPS 访问的云存储';

  @override
  String get shKindDevice => '此手机上的文件夹';

  @override
  String get shKindDeviceHint => '由你在 Android 中选择，应用看不到其他内容。';

  @override
  String get shKindProxmox => 'Proxmox 系统（SSH）';

  @override
  String get shKindProxmoxHint => '节点、虚拟机或容器';

  @override
  String get shKindSmb => '网络共享 (SMB)';

  @override
  String get shKindSmbHint => 'NAS、Samba 或 Windows';

  @override
  String get shKindSsh => 'SSH 服务器（手动）';

  @override
  String get shKindSshHint => 'Linux 服务器、NAS 或 VPS 的文件和终端';

  @override
  String get shMore => '更多选项';

  @override
  String shNameNotHere(String chars) {
    return '此系统不允许：$chars、CON 之类的名称，以及末尾的点或空格';
  }

  @override
  String get shNeedsPassword => '未保存密码时无法在后台同步文件夹。';

  @override
  String get shNoTrash => '此处没有本应用可用的回收站，删除后无法恢复。';

  @override
  String get shNoTrashCloud => '应用无法确定服务器是否会将已删除文件保留在自己的回收站中，请勿依赖。';

  @override
  String get shPassword => '密码';

  @override
  String get shPlaceRoot => '所有文件';

  @override
  String get shPlaceShares => '所有共享';

  @override
  String get shSaveAnyway => '不连接直接保存';

  @override
  String get shSaved => '连接已保存';

  @override
  String get shServer => '服务器';

  @override
  String get shShares => '其他共享';

  @override
  String get shSharesHelp => '如果服务器不自动列出，请用逗号分隔名称';

  @override
  String get shSmbAddressHelp => '名称或地址，也可以写成 \\\\nas\\共享名。登录后即可看到所有共享。';

  @override
  String get shStepCertificate => '证书';

  @override
  String get shStepFiles => '可列出文件';

  @override
  String get shStepSafe => '已协商安全连接';

  @override
  String get shStepService => 'WebDAV 有响应';

  @override
  String get shUser => '用户名';

  @override
  String get shWhat => '你想添加什么？';

  @override
  String get sharedStorage => '共享存储';

  @override
  String get showAll => '显示全部';

  @override
  String get showInstances => '显示实例';

  @override
  String get showMore => '显示更多';

  @override
  String get showPassword => '显示';

  @override
  String get size => '大小';

  @override
  String get smartFailing => '低于阈值';

  @override
  String get smartNone => '此硬盘未提供 SMART 数据，或当前账户无权读取。';

  @override
  String smartRow(String value, String worst, String limit) {
    return '当前值 $value · 最差 $worst · 阈值 $limit';
  }

  @override
  String get smartTitle => 'SMART 数据';

  @override
  String get snapshotBase => '当前基准';

  @override
  String snapshotCreateTitle(String snapshot, String name) {
    return '为 $name 创建快照 $snapshot';
  }

  @override
  String snapshotCreated(String snapshot) {
    return '快照 $snapshot 已创建';
  }

  @override
  String snapshotDeleted(String snapshot) {
    return '快照 $snapshot 已删除';
  }

  @override
  String get snapshots => '快照';

  @override
  String get sockets => 'CPU 插槽';

  @override
  String get socketsHint => '通常为 1';

  @override
  String get sortBy => '排序';

  @override
  String get sortCpu => 'CPU 使用率';

  @override
  String get sortFavorites => '收藏排序';

  @override
  String get sortFavoritesHint => '拖动手柄或使用箭头来移动条目。';

  @override
  String get sortId => 'ID';

  @override
  String get sortMemory => '内存使用率';

  @override
  String get sortName => '名称';

  @override
  String get sourceCode => '源代码';

  @override
  String get sourceCodeHint => 'GitHub · Apache-2.0';

  @override
  String get spaceFull => '几乎已满';

  @override
  String get spaceMayNotFit => '下次可能放不下';

  @override
  String get spaceNearlyFull => '空间渐满';

  @override
  String get sshAddHost => '添加 SSH 主机';

  @override
  String get sshAddHostHint => '使用密码或密钥直接进行 SSH 连接';

  @override
  String get sshAddressManual => '输入其他地址';

  @override
  String get sshAuthFailedHint => '服务器拒绝了用户名、密码或密钥。许多系统只允许 “root” 使用密钥登录：请使用密钥或其他用户。';

  @override
  String get sshAuthentication => '登录';

  @override
  String get sshConnect => '连接';

  @override
  String get sshConnection => '连接';

  @override
  String get sshConnectionHint => '请检查主机名、端口和网络。必须能从这部手机访问 SSH（例如通过 VPN）。';

  @override
  String get sshDelete => '删除 SSH 连接';

  @override
  String sshDeleteContainers(String names) {
    return '以下容器通过它打开，将失去此途径：$names。';
  }

  @override
  String sshDeleteHostTitle(String name) {
    return '删除 $name？';
  }

  @override
  String get sshDeleteOnly => '仅删除此应用中保存的连接。服务器上不会删除任何内容：文件、容器和虚拟机都保留。';

  @override
  String get sshDeleteSecrets => '密码、密钥和已记住的主机密钥将从此设备移除。';

  @override
  String sshDeleteSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '将结束 $count 个终端会话。');
    return '$_temp0';
  }

  @override
  String sshDeleteSystems(String systems) {
    return '用于：$systems。下次需在那里选择新连接。';
  }

  @override
  String sshDeleteTabs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '将关闭文件管理器中的 $count 个标签页。');
    return '$_temp0';
  }

  @override
  String sshDeleteTransfers(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 项传输尚未完成，将被中止。');
    return '$_temp0';
  }

  @override
  String sshDeleted(String name) {
    return '已移除连接 $name';
  }

  @override
  String get sshDemoOnlyHint => '切换到真实服务器后，即可使用你自己的 SSH 主机。';

  @override
  String get sshDemoOnlyTitle => '演示模式：仅有模拟主机';

  @override
  String get sshDisplayName => '显示名称';

  @override
  String get sshEditHost => '编辑 SSH 主机';

  @override
  String get sshForgetHostKey => '忘记主机密钥';

  @override
  String get sshForgetHostKeyBody => '只有在清楚密钥为何改变时才这样做，例如重装服务器之后。下次连接时需要确认新密钥。';

  @override
  String get sshForgetHostKeyTitle => '忘记主机密钥？';

  @override
  String get sshHostAddress => '主机名或 IP 地址';

  @override
  String sshHostExists(String name) {
    return '此连接已存在：$name';
  }

  @override
  String get sshHostKey => '主机密钥';

  @override
  String sshHostKeyMismatchHint(String fingerprint) {
    return '服务器出示的密钥（$fingerprint）与你确认过的密钥不同。这可能意味着遭到攻击。连接已被阻止。如果你重装过服务器，请在主机设置中忘记旧密钥。';
  }

  @override
  String get sshHostKeyMismatchTitle => '主机密钥已更改';

  @override
  String get sshHostKeyNotPinned => '尚未记录。首次连接时由你确认。';

  @override
  String get sshHostKeyRejectedHint => '未建立连接。';

  @override
  String get sshHostKeyRejectedTitle => '主机密钥未确认';

  @override
  String get sshHostKeyUnknown => '主机密钥尚未确认';

  @override
  String get sshHostSaved => 'SSH 主机已保存';

  @override
  String get sshKeyInvalid => '无法读取密钥';

  @override
  String get sshKeyInvalidHint => '请在主机设置中检查私钥及其密码短语。';

  @override
  String get sshKindNode => 'Proxmox 主机';

  @override
  String sshNewHostKeyBody(String address) {
    return '这是首次连接到 $address。服务器出示了以下密钥：';
  }

  @override
  String get sshNewHostKeyHint => '请将其与服务器上“ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub”的输出进行比对。它会被记住，并在每次连接时核对。';

  @override
  String get sshNewHostKeyTitle => '未知的主机密钥';

  @override
  String sshNoRouteHint(String host) {
    return '此手机与 $host 不在同一网络。在家请使用 Wi-Fi，在外请使用 VPN，并确认 VPN 覆盖此地址。';
  }

  @override
  String get sshNoRouteTitle => '无法到达此地址';

  @override
  String sshNotSshHint(String host) {
    return '$host 有响应，但不是 SSH。请检查端口：SSH 通常为 22，Proxmox 网页界面为 8006。';
  }

  @override
  String get sshNotSshTitle => '这不是 SSH 服务器';

  @override
  String get sshPassphrase => '密码短语';

  @override
  String sshPassphraseFor(String name) {
    return '$name 的密钥密码短语';
  }

  @override
  String get sshPassphraseHint => '仅用于加密的密钥。留空则在连接时询问。';

  @override
  String get sshPassphraseNeeded => '此密钥需要密码短语';

  @override
  String sshPasswordFor(String address) {
    return '$address 的密码';
  }

  @override
  String get sshPort => '端口';

  @override
  String get sshPrivateKey => '私钥';

  @override
  String get sshPrivateKeyHint => '粘贴 OpenSSH 或 PEM 格式的密钥（Ed25519、ECDSA 或 RSA）。';

  @override
  String get sshPublicKeys => 'SSH 公钥（可选）';

  @override
  String get sshPublicKeysHint => '每行一个密钥，例如 ssh-ed25519 AAAA…';

  @override
  String get sshRefusedHint => '系统可达，但此端口没有服务监听。请检查端口，并在该系统上确认 SSH 服务器已安装并运行（“systemctl status ssh”）。应用不会替您启用它。';

  @override
  String get sshRefusedTitle => '没有 SSH 服务响应';

  @override
  String get sshRememberPassword => '记住密码';

  @override
  String get sshRememberPasswordHint => '否则每次连接时都会询问。';

  @override
  String get sshSecretKeep => '已保存。留空则保持不变。';

  @override
  String get sshSecretsStored => '密码和密钥仅保存在设备的加密密钥库中。';

  @override
  String sshTimeoutHint(String host) {
    return '$host 没有响应。可能已关机、被防火墙阻止，或缺少 VPN。';
  }

  @override
  String get sshTrustAndConnect => '信任并连接';

  @override
  String sshUnknownNameHint(String host) {
    return '找不到 $host 的地址。请检查拼写或直接输入 IP 地址。有些名称只在家中或 VPN 内有效。';
  }

  @override
  String get sshUnknownNameTitle => '名称无法解析';

  @override
  String sshWhichAddress(String name) {
    return '$name 的哪个地址？';
  }

  @override
  String get sshWhichAddressHint => '请选择此手机可以访问的地址，例如通过 VPN。';

  @override
  String get stageCertificate => '正在检查证书…';

  @override
  String get stageFinishing => '正在完成…';

  @override
  String get stageLogin => '正在登录…';

  @override
  String get staleData => '显示的是最后已知的数据，可能已过时。';

  @override
  String staleDataSince(String time) {
    return '最后已知的数据来自 $time，可能已过时。';
  }

  @override
  String get startAfterCreate => '创建后启动';

  @override
  String get startAfterRestore => '还原后启动';

  @override
  String get startBackup => '开始备份';

  @override
  String get startDownload => '开始下载';

  @override
  String get startOnBoot => '开机自启动';

  @override
  String get startOnBootHint => '节点启动时自动启动';

  @override
  String get statePaused => '已暂停';

  @override
  String get stateRunning => '运行中';

  @override
  String get stateStopped => '已停止';

  @override
  String get stateUnknown => '未知';

  @override
  String get stepAccess => '访问凭据';

  @override
  String get stepConfirm => '确认';

  @override
  String get stepGeneral => '常规';

  @override
  String get stepMedium => '安装介质';

  @override
  String get stepNetwork => '网络';

  @override
  String stepOf(int current, int total) {
    return '第 $current 步，共 $total 步';
  }

  @override
  String get stepResources => '资源';

  @override
  String get stepSystem => '系统';

  @override
  String get stepTemplate => '模板';

  @override
  String stoppedCount(int count) {
    return '$count 个已停止';
  }

  @override
  String get storage => '存储';

  @override
  String storageFree(String free, String total) {
    return '可用 $free，共 $total';
  }

  @override
  String get storageFromBackup => '使用备份中的存储';

  @override
  String storageLocalKind(String type) {
    return '存储（$type）';
  }

  @override
  String get storageLocations => '存储位置';

  @override
  String get storageOpen => '打开存储';

  @override
  String get storagePbs => 'Proxmox Backup Server';

  @override
  String get storageShared => '共享';

  @override
  String get storageTypeDir => '目录';

  @override
  String get swap => '交换分区';

  @override
  String get switchServer => '切换服务器';

  @override
  String get syAccess => '保留权限';

  @override
  String get syAccessHint => '否则只有你在那边的用户能读取新文件。';

  @override
  String get syAdd => '新建同步';

  @override
  String syAlarmEmpty(String name) {
    return '$name 已没有任何文件。磁盘是否已连接？';
  }

  @override
  String get syAlarmMany => '将删除异常多的文件。请先查看列表。';

  @override
  String get syBoth => '两者';

  @override
  String get syBothWays => '双向';

  @override
  String get syBothWaysHint => '任一边的更改都会同步到另一边。';

  @override
  String get syBusy => '另一个同步正在进行，请稍后再试。';

  @override
  String get syCharging => '仅在充电时';

  @override
  String syComparing(String a, String b) {
    return '正在比较：目前 $a 项和 $b 项';
  }

  @override
  String get syConfAsk => '询问我';

  @override
  String get syConfBoth => '两个都保留';

  @override
  String syConfFrom(String name) {
    return '保留 $name 的版本';
  }

  @override
  String get syConfKept => '被舍弃的版本会保存在“.gatget-removed”文件夹中，除非你选择永久删除。';

  @override
  String get syConfNewer => '保留较新的';

  @override
  String get syConfirm => '确定要同步吗？';

  @override
  String get syConfirmBody => '这不仅仅是复制新的和已更改的文件：';

  @override
  String get syConflict => '当文件在两边都被更改时';

  @override
  String get syConflictBody => '两边内容不同。保留哪个版本？';

  @override
  String syConflicts(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n 个冲突');
    return '$_temp0';
  }

  @override
  String get syDaily => '每天一次';

  @override
  String get syDelForever => '在那边永久删除';

  @override
  String get syDelKeep => '移到那边的“.gatget-removed”';

  @override
  String get syDelNever => '在另一边保留';

  @override
  String get syDelete => '删除同步';

  @override
  String get syDeleteBody => '两边的文件都保持不变，只删除设置和历史记录。';

  @override
  String get syDeletion => '当文件在一边被删除时';

  @override
  String get syDirection => '方向';

  @override
  String syDoneDeleted(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '删除 $n 个');
    return '$_temp0';
  }

  @override
  String get syDoneNothing => '无需操作';

  @override
  String syDoneTo(int n, String name) {
    return '$n 个到 $name';
  }

  @override
  String get syEdit => '编辑同步';

  @override
  String get syEmpty => '让两个文件夹保持一致：手机、NAS、云端或服务器。除非你选择，否则不会删除任何内容。';

  @override
  String syEveryHours(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '每 $n 小时', one: '每小时');
    return '$_temp0';
  }

  @override
  String syEveryMinutes(int n) {
    return '每 $n 分钟';
  }

  @override
  String get syExchange => '替换已更改的大文件';

  @override
  String get syExchangeHint => '超过 8 MiB 的文件无法安全覆盖，会由新文件取代：保留所有者和权限，但不保留访问列表 (ACL)。';

  @override
  String get syExclude => '排除';

  @override
  String get syExcludeHelp => '每行一个，例如 *.tmp、cache/ 或 photos/raw/*';

  @override
  String get syFilter => '包含的内容';

  @override
  String get syFolderA => '第一个文件夹';

  @override
  String get syFolderB => '第二个文件夹';

  @override
  String get syForAll => '全部应用';

  @override
  String get syHidden => '包含隐藏文件';

  @override
  String get syHistory => '历史记录';

  @override
  String get syLater => '稍后';

  @override
  String get syMaxSize => '最大文件 (MiB)';

  @override
  String get syNested => '一个文件夹在另一个里面。请选择两个独立的文件夹。';

  @override
  String get syNever => '仅手动';

  @override
  String get syNeverRan => '尚未同步';

  @override
  String get syNoFolders => '此处没有文件夹';

  @override
  String get syNoLimit => '留空表示不限制';

  @override
  String get syNotWhole => '请选择一个文件夹，而不是全部。';

  @override
  String get syNothing => '没有需要处理的内容。';

  @override
  String get syNow => '同步';

  @override
  String syNowOf(String name) {
    return '同步 $name';
  }

  @override
  String get syOneWay => '单向';

  @override
  String get syOneWayHint => '第一个文件夹是原件，绝不会被更改。';

  @override
  String syOnlyOpen(String name) {
    return '$name 通过其 Proxmox 服务器访问，仅在应用打开且该服务器处于活动状态时有效。';
  }

  @override
  String syPairs(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n 对文件夹');
    return '$_temp0';
  }

  @override
  String syPlanBoth(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n 个文件保留两个版本');
    return '$_temp0';
  }

  @override
  String syPlanChanged(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n 个已更改文件到 $name');
    return '$_temp0';
  }

  @override
  String syPlanCompare(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '比较 $n 个大小相同的文件');
    return '$_temp0';
  }

  @override
  String syPlanDeleted(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '将在 $name 删除 $n 个文件');
    return '$_temp0';
  }

  @override
  String syPlanMoved(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n 个文件将移到 $name 的“.gatget-removed”');
    return '$_temp0';
  }

  @override
  String syPlanNew(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n 个新文件到 $name');
    return '$_temp0';
  }

  @override
  String get syPreview => '预览';

  @override
  String syProgress(String done, String total) {
    return '$done / $total';
  }

  @override
  String get sySchedule => '自动';

  @override
  String get syScheduleHint => '具体时间由 Android 决定。每次最多运行十分钟，下次会继续。异常情况、冲突和密码都不会在你不在时处理。';

  @override
  String get syScheduled => '计划';

  @override
  String get syStop => '停止';

  @override
  String get syStopAlarm => '等待你处理：有异常';

  @override
  String get syStopCancelled => '已停止';

  @override
  String get syStopGone => '文件夹不存在';

  @override
  String get syStopLost => '连接中断；下次会继续';

  @override
  String get syStopNoHost => '连接不存在，或其服务器未激活';

  @override
  String get syStopOffline => '无法访问';

  @override
  String get syStopSignIn => '需要登录';

  @override
  String get syStopTooMany => '超过 200,000 个文件；请选择较小的文件夹';

  @override
  String get syStopTrust => '服务器的身份证明与之前不同';

  @override
  String get sySwap => '交换文件夹';

  @override
  String get syTBroken => '上次运行中断时只覆盖了一部分，目前无法修复。两侧都保持不动。';

  @override
  String get syTChanged => '期间已更改；下次处理';

  @override
  String get syTDamaged => '未完整到达，已丢弃';

  @override
  String get syTFailed => '失败';

  @override
  String get syTKind => '一边是文件，另一边是文件夹';

  @override
  String get syTLarge => '已更改且超过 8 MiB；参见“替换已更改的大文件”';

  @override
  String get syTLink => '链接；既不跟随也不复制';

  @override
  String get syTName => '另一边不允许此名称';

  @override
  String get syTPermission => '没有权限';

  @override
  String get syTSameName => '另一个名称仅大小写不同';

  @override
  String get syTUnreadable => '无法读取';

  @override
  String get syTab => '同步';

  @override
  String syTrouble(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '跳过 $n 项');
    return '$_temp0';
  }

  @override
  String get syUnmetered => '不使用移动数据';

  @override
  String get syUseFolder => '使用此文件夹';

  @override
  String syUsedBy(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n 个同步将无法再使用');
    return '$_temp0';
  }

  @override
  String get syVerify => '复制后检查每个文件';

  @override
  String get syVerifyHint => '读回已到达的内容，会再消耗同样多的流量。';

  @override
  String get syVpnHint => '只能通过本应用 VPN 访问的内容会在应用打开时同步。';

  @override
  String get syWeekly => '每周一次';

  @override
  String get syWhere => '文件夹在哪里？';

  @override
  String get systemsHint => '搜索名称、ID、标签或节点';

  @override
  String get takeSnapshot => '创建快照';

  @override
  String takeSnapshotOf(String name) {
    return '$name 的快照';
  }

  @override
  String get tapBackupToRestore => '点按备份即可还原。';

  @override
  String get targetStorage => '目标存储';

  @override
  String get taskAptUpdate => '刷新软件包列表';

  @override
  String get taskBackup => '备份';

  @override
  String get taskClone => '克隆';

  @override
  String get taskConsole => '控制台';

  @override
  String get taskContinuesInBackground => '关闭此页面后，任务仍会在服务器上继续运行。';

  @override
  String get taskCreate => '创建';

  @override
  String get taskDestroy => '删除';

  @override
  String get taskEndedUnknown => '已结束但没有结果 – 请查看日志';

  @override
  String taskFailed(String title, String exit) {
    return '“$title”失败：$exit';
  }

  @override
  String taskFailedStatus(String status) {
    return '失败：$status';
  }

  @override
  String taskFailedTitle(String title) {
    return '“$title”失败';
  }

  @override
  String get taskLog => '任务日志';

  @override
  String get taskLogEmpty => '暂无日志输出。';

  @override
  String get taskMigrate => '迁移';

  @override
  String get taskOk => '已成功完成';

  @override
  String get taskReboot => '重启';

  @override
  String get taskRestore => '还原';

  @override
  String get taskResult => '结果';

  @override
  String get taskResume => '恢复';

  @override
  String get taskRollback => '快照回滚';

  @override
  String get taskRunning => '运行中…';

  @override
  String get taskShutdown => '关机';

  @override
  String get taskSnapshot => '快照';

  @override
  String get taskStart => '启动';

  @override
  String get taskStartAll => '全部启动';

  @override
  String taskStillRunning(String title) {
    return '“$title”仍在服务器上运行';
  }

  @override
  String get taskStop => '停止';

  @override
  String get taskStopAll => '全部停止';

  @override
  String taskSucceeded(String title) {
    return '$title：已完成';
  }

  @override
  String taskSucceededWithWarnings(String title) {
    return '$title：已完成，但有警告 – 请查看任务日志';
  }

  @override
  String get taskSuspend => '暂停';

  @override
  String get taskType => '类型';

  @override
  String taskUnknown(String title) {
    return '$title：结果未知，请查看任务日志';
  }

  @override
  String taskWarnings(String status) {
    return '已完成，但有警告：$status';
  }

  @override
  String get tasksHistoryNote => '显示 Proxmox 近期任务列表中保留的任务（按节点筛选时，还会显示该节点的任务历史）。';

  @override
  String get tasksTitle => '任务';

  @override
  String get template => '模板';

  @override
  String get templatesTab => '容器模板';

  @override
  String get terminalCloseSession => '关闭会话';

  @override
  String get terminalClosed => '会话已结束';

  @override
  String terminalConnecting(String name) {
    return '正在连接 $name…';
  }

  @override
  String get terminalCtrlHint => 'Ctrl 作用于下一个按键';

  @override
  String get terminalDuplicate => '打开第二个会话';

  @override
  String get terminalExitFullscreen => '退出全屏';

  @override
  String get terminalFontBigger => '放大文字';

  @override
  String get terminalFontSize => '字号';

  @override
  String get terminalFontSmaller => '缩小文字';

  @override
  String get terminalFullscreen => '全屏';

  @override
  String get terminalGaveUp => '连接已断开。网络恢复后会重新连接。';

  @override
  String get terminalGraphical => '图形控制台';

  @override
  String get terminalHelp => '终端帮助';

  @override
  String get terminalHideHint => '隐藏';

  @override
  String get terminalInterrupt => '中断（Ctrl+C）';

  @override
  String get terminalIntro => '打开节点的 Shell 或运行中容器的控制台。虚拟机会打开其图形控制台。';

  @override
  String get terminalIntroSessions => '使用其他页面时，会话会保持打开。文件管理器使用相同的 SSH 连接。';

  @override
  String get terminalKeyDown => '下箭头';

  @override
  String get terminalKeyLeft => '左箭头';

  @override
  String get terminalKeyRight => '右箭头';

  @override
  String get terminalKeyUp => '上箭头';

  @override
  String get terminalKeyboard => '显示或隐藏键盘';

  @override
  String get terminalNewSession => '新建会话';

  @override
  String get terminalNewSessionNotice => '已重新连接。这是一个新会话；之前的程序没有恢复运行。';

  @override
  String get terminalNoTargets => '没有可用的节点或运行中的容器';

  @override
  String terminalNodeShell(String node) {
    return '$node 上的 Shell';
  }

  @override
  String get terminalNodeShellHint => '节点 Shell';

  @override
  String get terminalQuietConfirmed => '连接正常，只是控制台尚未发送任何内容。';

  @override
  String get terminalQuietGeneric => '有些系统要在按下 Enter 后才会显示提示符。';

  @override
  String get terminalQuietTitle => '已连接 – 暂无输出';

  @override
  String get terminalReconnect => '重新连接';

  @override
  String terminalReconnecting(int attempt) {
    return '连接已断开。正在重新连接（第 $attempt 次尝试，新会话）…';
  }

  @override
  String get terminalRetryNow => '立即重试';

  @override
  String get terminalSendEnter => '发送 Enter';

  @override
  String terminalSessionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个会话');
    return '$_temp0';
  }

  @override
  String get terminalTitle => '终端';

  @override
  String get terminalWaitingForNetwork => '连接中断，正在重新连接…';

  @override
  String get tfaInvalid => '验证码未被接受';

  @override
  String get tfaRecoveryHint => '请输入一个恢复密钥。';

  @override
  String get tfaTitle => '双因素认证';

  @override
  String get tfaTotpHint => '请输入身份验证器应用中的验证码。';

  @override
  String get tfaUseRecovery => '使用恢复密钥';

  @override
  String get tfaUseTotp => '使用身份验证器验证码';

  @override
  String get tfaWebauthnUnsupported => '此账号仅使用 WebAuthn/通行密钥作为第二因素，应用目前尚不支持。请在 Proxmox Web 界面中设置 TOTP，或使用 API 令牌。';

  @override
  String get themeDark => '深色';

  @override
  String get themeLight => '浅色';

  @override
  String get themeSystem => '跟随系统';

  @override
  String get themeTitle => '主题';

  @override
  String todayAt(String time) {
    return '今天 $time';
  }

  @override
  String get tokenHelpBody =>
      '1. 在 Proxmox Web 界面中，打开“数据中心 → 权限 → API 令牌 → 添加”。\n2. 选择一个用户（例如 root@pam），并填写令牌 ID（例如 gatget）。\n3. 复制密钥（Secret）– 它只会显示一次。\n4. 如果启用了特权分离，请在“数据中心 → 权限”中为令牌分配角色，例如 PVEAuditor（只读）或 PVEVMUser（电源操作和控制台）。\n\n令牌 ID 的格式为 user@realm!tokenid。';

  @override
  String get tokenHelpTitle => '如何创建 API 令牌？';

  @override
  String get tokenIdInvalid => '格式：user@realm!tokenid';

  @override
  String get tokenIdLabel => '令牌 ID';

  @override
  String get tokenSecretLabel => '令牌密钥';

  @override
  String get trademarkNote => 'Proxmox® 是 Proxmox Server Solutions GmbH 的注册商标。GATGET Node 是独立的开源项目，与该公司没有关联。';

  @override
  String get tryDemo => '体验演示';

  @override
  String get type => '类型';

  @override
  String get typeContainer => '容器（LXC）';

  @override
  String typeToConfirm(String value) {
    return '输入 $value 以确认';
  }

  @override
  String get typeVm => '虚拟机（QEMU）';

  @override
  String get uefiHint => '现代固件；会添加一个 EFI 磁盘';

  @override
  String get uniqueMac => '新的 MAC 地址';

  @override
  String get uniqueMacHint => '避免在原实例继续运行时发生冲突';

  @override
  String get unprivileged => '非特权';

  @override
  String get unprivilegedContainer => '非特权容器';

  @override
  String get unprivilegedHint => '推荐：容器中的 root 并非主机上的 root';

  @override
  String updatedMinutesAgo(int minutes) {
    return '$minutes 分钟前更新';
  }

  @override
  String updatedSecondsAgo(int seconds) {
    return '$seconds 秒前更新';
  }

  @override
  String get updatesAndroidOnly => '只能在 Android 应用中安装更新。';

  @override
  String get updatesAutoHint => '应用启动时检查，每天最多一次。默认关闭。';

  @override
  String get updatesAutoTitle => '自动检查';

  @override
  String updatesAvailable(String version) {
    return '版本 $version 可用';
  }

  @override
  String updatesAvailableShort(String version) {
    return '$version 可用';
  }

  @override
  String updatesBuild(String code) {
    return '构建号 $code';
  }

  @override
  String get updatesCertificate => '签名证书';

  @override
  String get updatesCheckNow => '立即检查';

  @override
  String get updatesCheckPackage => '应用 ID 相同';

  @override
  String get updatesCheckSha => 'SHA-256 与发布的校验和一致';

  @override
  String get updatesCheckSignature => '使用与已安装应用相同的证书签名';

  @override
  String get updatesCheckVersion => '构建版本较新（versionCode）';

  @override
  String get updatesChecking => '正在检查…';

  @override
  String get updatesChecksTitle => '安装前检查';

  @override
  String updatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个更新');
    return '$_temp0';
  }

  @override
  String updatesDownload(String size) {
    return '下载并验证（$size）';
  }

  @override
  String get updatesDownloadFailed => '下载失败，请重试。';

  @override
  String get updatesDownloading => '正在下载…';

  @override
  String get updatesFailed => '检查更新失败。请检查连接后重试。';

  @override
  String get updatesInstall => '安装';

  @override
  String get updatesInstallFailed => '无法打开系统安装程序。';

  @override
  String get updatesInstallHint => 'Android 会要求确认。服务器和设置会保留。';

  @override
  String get updatesInstalled => '已安装';

  @override
  String get updatesIntro => '更新检查会向 GitHub 查询最新版本，无需账号或令牌。与访问任何网站一样，GitHub 会看到你的 IP 地址；除此之外不会发送任何内容。';

  @override
  String updatesLastChecked(String time) {
    return '上次检查：$time';
  }

  @override
  String get updatesNeedsPermission => '请在 Android 设置中允许 GATGET Node 安装应用，然后再次点按“安装”。';

  @override
  String get updatesNoApk => '此版本不包含 APK。';

  @override
  String get updatesNoPublicRelease => '未找到公开发布的版本。在仓库处于私有状态期间，应用没有凭据就看不到发布版本，而应用也从不存储此类凭据。目前请手动安装测试版本。';

  @override
  String get updatesOpenRelease => '打开发布页面';

  @override
  String get updatesRateLimited => '已达到 GitHub 的匿名请求上限。请在一小时后重试。';

  @override
  String get updatesRejected => '不提供安装此 APK。';

  @override
  String get updatesSignatureMismatch => '此 APK 的签名证书与已安装应用的不同。只有先卸载应用，Android 才会安装它，而卸载会删除你的服务器和设置。';

  @override
  String get updatesSubtitle => '在 GitHub 上查找新版本';

  @override
  String get updatesUnreadable => 'Android 无法读取此 APK 或其签名。';

  @override
  String get updatesUpToDate => 'GATGET Node 已是最新版本。';

  @override
  String get updatesVerified => '所有检查均已通过。';

  @override
  String get updatesVerifying => '正在验证…';

  @override
  String get uptime => '运行时间';

  @override
  String uptimeLabel(String uptime) {
    return '已运行 $uptime';
  }

  @override
  String usedOf(String used, String total) {
    return '已用 $used，共 $total';
  }

  @override
  String get usernameHelper => '需包含领域（Realm），例如 root@pam 或 admin@pve';

  @override
  String get usernameLabel => '用户名';

  @override
  String get usernameRequired => '请输入用户名';

  @override
  String get vChecksum => '校验和与所选算法不匹配';

  @override
  String get vCidr => '请使用“地址/前缀”格式，例如 192.168.1.20/24';

  @override
  String get vFileName => '文件名或扩展名无效';

  @override
  String get vHostname => '只能使用字母、数字和连字符；开头和结尾不能是连字符';

  @override
  String get vHttpsOnly => '只允许使用 HTTPS URL';

  @override
  String get vIp => '不是有效的 IP 地址';

  @override
  String get vNewline => '不允许换行';

  @override
  String get vOutOfRange => '数值超出范围';

  @override
  String get vPasswordMismatch => '两次输入的密码不一致';

  @override
  String vPasswordShort(int min) {
    return '至少 $min 个字符';
  }

  @override
  String vRange(int min, int max) {
    return '允许范围：$min – $max';
  }

  @override
  String get vRequired => '必填';

  @override
  String get vSnapshotName => '以字母开头；只能使用字母、数字、- 和 _';

  @override
  String get vSshKey => '不是有效的 SSH 公钥（每行一个）';

  @override
  String get vTooLong => '过长';

  @override
  String get vUrl => '不是有效的 URL';

  @override
  String get vUserName => '不能包含空格、控制字符或 @';

  @override
  String get vVmidTaken => '此 ID 已被使用';

  @override
  String get verified => '已验证';

  @override
  String get verifyFailed => '验证失败';

  @override
  String get verifyNone => '未验证';

  @override
  String get verifyNotSupported => '有归档';

  @override
  String get vlanAware => 'VLAN 感知';

  @override
  String get vlanTag => 'VLAN 标签（可选）';

  @override
  String get vlanTagHint => '留空表示流量不带标签';

  @override
  String get vmConsoleDemo => '演示模式下无法使用虚拟机图形控制台。';

  @override
  String vmCreated(String name) {
    return '虚拟机 $name 已创建';
  }

  @override
  String get vmDefaultsHint => '使用 CPU 类型 x86-64-v2-AES 和 VirtIO SCSI single，与 Proxmox Web 界面一致。';

  @override
  String vmDiskHint(String bus) {
    return '总线：$bus';
  }

  @override
  String get vmHotplugHint => '对于运行中的虚拟机，CPU 和内存更改需要热插拔支持；否则会在下次重启后生效。';

  @override
  String get vmNameHint => '例如 win11-test';

  @override
  String get vmNetworkHint => '虚拟机自行配置 IP 地址（通过 DHCP 或在客户机内设置）。';

  @override
  String get vmSnapshotHint => '快照需要 qcow2 磁盘或支持快照的存储。快照不能替代备份。';

  @override
  String get vmid => 'ID（VMID）';

  @override
  String get vmidHint => '由服务器建议；在集群中必须唯一';

  @override
  String vncConnecting(String name) {
    return '正在连接 $name…';
  }

  @override
  String get vncCtrlAltDel => '发送 Ctrl+Alt+Del';

  @override
  String get vncEnded => '控制台已关闭';

  @override
  String get vncHelp => '轻触为单击，长按为右键，长按并移动为拖动。用双指缩放。';

  @override
  String get vncKeyboard => '键盘';

  @override
  String get vncLayout => '虚拟机中的键盘布局';

  @override
  String get vncLayoutDe => '德语';

  @override
  String get vncLayoutFr => '法语';

  @override
  String get vncLayoutUs => '英语（美国）';

  @override
  String get vncPaste => '键入剪贴板内容';

  @override
  String get vncPasteDo => '键入';

  @override
  String get vncPasteEmpty => '剪贴板中没有文本。';

  @override
  String vncPasteEnters(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '将按下 $count 次 Enter(⏎)。在控制台中这会执行命令。');
    return '$_temp0';
  }

  @override
  String vncPasteMissing(String chars) {
    return '所选键盘上没有,将被略过:$chars';
  }

  @override
  String get vncPasteTitle => '将此内容键入虚拟机？';

  @override
  String vncPasteTooLong(int max) {
    return '文本过长。最多可输入 $max 个字符。';
  }

  @override
  String vncScreen(String name) {
    return '$name 的屏幕';
  }

  @override
  String get vncSkipped => '所选键盘布局中没有某些字符，已将其跳过。';

  @override
  String get vpnAdd => '添加 VPN 配置';

  @override
  String get vpnAddFile => '从文件或压缩包导入';

  @override
  String get vpnAddFileHint => '配置文件 (.conf) 或 ZIP';

  @override
  String get vpnAddManual => '手动创建';

  @override
  String get vpnAddManualHint => '使用自己的密钥';

  @override
  String get vpnAddPeer => '添加另一个对端';

  @override
  String get vpnAddQr => '扫描二维码';

  @override
  String get vpnAddQrHint => '例如来自 FRITZ!Box';

  @override
  String get vpnAddresses => '地址';

  @override
  String get vpnAddressesHint => '本机在 VPN 中的地址。多个地址用逗号分隔。';

  @override
  String get vpnAdvanced => '高级';

  @override
  String get vpnAllTraffic => 'GATGET Node 的所有流量都经过此 VPN。';

  @override
  String get vpnAllow => '继续';

  @override
  String get vpnAllowedIps => '其后的网络';

  @override
  String get vpnAllowedIpsHint => '仅这些网络经过 VPN，例如 192.168.178.0/24。';

  @override
  String get vpnAssignFirst => '请先分配服务器。';

  @override
  String get vpnAuto => '自动';

  @override
  String vpnAutoFor(String name) {
    return '$name 自动连接';
  }

  @override
  String get vpnAutoHint => '仅在无法以其他方式访问服务器时连接，回家后自动断开。';

  @override
  String get vpnAutomaticValue => '自动';

  @override
  String get vpnByHandHint => '没有 Proxmox 服务器时需手动连接。之后应用的所有连接都经由 VPN。';

  @override
  String get vpnChoose => '选择哪个连接？';

  @override
  String get vpnConnect => '连接';

  @override
  String get vpnConsentNote => 'Android 会询问一次是否允许 GATGET Node 建立 VPN 连接。它仅用于访问你的服务器。';

  @override
  String get vpnDeleteBody => '配置及其密钥将从本机删除。路由器中的连接仍然保留；不再需要时请在路由器中一并删除。';

  @override
  String vpnDeleteTitle(String name) {
    return '删除 $name？';
  }

  @override
  String get vpnDenied => 'Android 未允许此 VPN。如果其他应用开启了“始终开启的 VPN”，请先在 VPN 设置中关闭。';

  @override
  String get vpnDisconnect => '断开';

  @override
  String get vpnDns => 'DNS 服务器';

  @override
  String get vpnEditTitle => '编辑 VPN 配置';

  @override
  String get vpnEmptyText => '添加路由器的 WireGuard 连接。当服务器无法直接访问时，GATGET Node 会自动连接。';

  @override
  String get vpnEmptyTitle => '外出时也能访问家庭网络';

  @override
  String get vpnEndpoint => 'VPN 服务器';

  @override
  String get vpnEndpointField => '地址和端口';

  @override
  String get vpnErAddress => '本机地址缺失或无效。';

  @override
  String get vpnErAllowedIps => '请输入网络，例如 192.168.178.0/24。';

  @override
  String get vpnErCameraDenied => 'GATGET Node 无权使用相机。请在应用设置中允许，或导入文件。';

  @override
  String get vpnErDamaged => '压缩包已损坏。';

  @override
  String get vpnErDns => 'DNS 服务器无效。';

  @override
  String get vpnErDuplicate => '同一公钥出现了两次。';

  @override
  String get vpnErEmpty => '此压缩包中没有 WireGuard 配置。';

  @override
  String get vpnErEndpoint => '请输入带端口的地址，例如 home.example.net:51820。';

  @override
  String vpnErLine(String message, int line) {
    return '$message（第 $line 行）';
  }

  @override
  String get vpnErNoCamera => '此设备没有可用的相机。';

  @override
  String get vpnErNoPeer => '缺少带有地址和网络的 VPN 服务器。';

  @override
  String get vpnErNotConfig => '这不是 WireGuard 配置。';

  @override
  String get vpnErNumber => '数值超出范围。';

  @override
  String get vpnErOwnKey => 'VPN 服务器的密钥与本机相同。请输入路由器的公钥。';

  @override
  String get vpnErPrivateKey => '私钥缺失或无效。';

  @override
  String get vpnErPsk => '预共享密钥无效。';

  @override
  String get vpnErPublicKey => '公钥缺失或无效。';

  @override
  String get vpnErSyntax => '有一行无法识别。';

  @override
  String get vpnErTooLarge => '文件过大。';

  @override
  String get vpnErUnreadable => '无法读取文件。';

  @override
  String get vpnErUnsupported => '此压缩包已加密或类型未知。';

  @override
  String get vpnForServers => '用于以下服务器';

  @override
  String get vpnForServersHint => '每台服务器使用一个 VPN 配置。';

  @override
  String get vpnGenerate => '生成新密钥';

  @override
  String get vpnGuide => 'FRITZ!Box 指南';

  @override
  String get vpnGuide1 => '在电脑上打开 fritz.box，在“Internet > MyFRITZ! 帐户”中确认 FRITZ!Box 可从互联网访问。';

  @override
  String get vpnGuide2 => '打开“Internet > 共享 > VPN (WireGuard)”，选择“添加连接”。';

  @override
  String get vpnGuide3 => '选择“连接单个设备”，输入名称（例如“GATGET Node”）并确认。';

  @override
  String get vpnGuide4 => 'FRITZ!Box 会显示二维码，请在此扫描。此连接仅用于本设备。';

  @override
  String get vpnHandshake => '上次握手';

  @override
  String get vpnHomeOnly => '仅家庭网络';

  @override
  String get vpnHomeOnlyHint => '其他流量不经过 VPN。推荐。';

  @override
  String get vpnHowKeys => '你的密钥加密保存在本机。';

  @override
  String get vpnHowOne => 'Android 同一时间只允许一个 VPN。GATGET Node 绝不会擅自断开其他 VPN；其他 VPN 活动期间，内置 VPN 会等待。';

  @override
  String get vpnHowOnlyApp => '只有 GATGET Node 使用此 VPN，浏览器和其他应用不受影响。';

  @override
  String get vpnHowTitle => '须知';

  @override
  String vpnIgnored(String names) {
    return '此处不使用：$names';
  }

  @override
  String get vpnImportTitle => '设置 VPN';

  @override
  String get vpnKeepSecret => '已保存。留空则保持不变。';

  @override
  String get vpnKeepalive => '持久保活（秒）';

  @override
  String get vpnListenPort => '监听端口';

  @override
  String get vpnMtu => 'MTU';

  @override
  String get vpnName => '名称';

  @override
  String get vpnNetworks => '网络';

  @override
  String get vpnNoServer => '未分配服务器';

  @override
  String get vpnNoServersYet => '还没有服务器。添加服务器时再分配 VPN。';

  @override
  String vpnNotCovered(String address) {
    return '$address 不在此 VPN 的网络中，无法通过它访问服务器。';
  }

  @override
  String get vpnOpenSettings => 'VPN 设置';

  @override
  String get vpnPeer => 'VPN 服务器（对端）';

  @override
  String get vpnPrAutoOff => 'VPN 未连接';

  @override
  String get vpnPrAutoOffHint => '服务器无法直接访问，且自动连接已关闭。';

  @override
  String get vpnPrBehind => 'VPN 已连接，但服务器无响应';

  @override
  String get vpnPrBehindHint => '请检查服务器是否运行，以及其地址是否属于 VPN 配置中的网络。';

  @override
  String get vpnPrConfig => 'VPN 配置无效';

  @override
  String get vpnPrConfigHint => '请检查配置的 WireGuard 设置。';

  @override
  String get vpnPrConsent => 'Android 需要你的许可';

  @override
  String get vpnPrConsentHint => 'GATGET Node 目前无权建立 VPN。使用过其他 VPN 应用后，Android 会再次询问。';

  @override
  String get vpnPrDisplaced => '已被其他 VPN 取代';

  @override
  String get vpnPrDns => '找不到 VPN 服务器';

  @override
  String get vpnPrDnsHint => '无法解析路由器的地址。请检查其动态 DNS，例如 MyFRITZ!。';

  @override
  String get vpnPrForeign => '此地址属于其他设备';

  @override
  String get vpnPrForeignHint => '此处响应的设备没有你服务器的证书，未向其发送任何内容。';

  @override
  String get vpnPrHandshake => 'VPN 服务器无响应';

  @override
  String get vpnPrHandshakeHint => '路由器可能离线，或当前网络阻止了 WireGuard。另请检查路由器中是否仍有该连接。';

  @override
  String get vpnPrKeys => '缺少 VPN 密钥';

  @override
  String get vpnPrKeysHint => 'Android 中已没有此配置的密钥。请重新导入或在配置中输入。';

  @override
  String get vpnPrOffline => '无网络';

  @override
  String get vpnPrOfflineHint => '此设备处于离线状态。网络恢复后 GATGET Node 会重新连接。';

  @override
  String get vpnPrOther => '其他 VPN 正在运行';

  @override
  String get vpnPrOtherHint => '无法通过该连接访问你的 Proxmox 服务器。请关闭其他 VPN，以便 GATGET Node 连接到家庭网络。';

  @override
  String get vpnPrOtherPlainHint => '无法通过该连接访问你的 Proxmox 服务器。请检查或关闭其他 VPN。';

  @override
  String get vpnPrPaused => 'VPN 已断开';

  @override
  String get vpnPrPausedHint => '你已将其断开。在你重新连接之前它会保持关闭。';

  @override
  String get vpnPrService => 'VPN 无法启动';

  @override
  String get vpnPrServiceHint => 'Android 未启动 VPN 服务。请重试。';

  @override
  String get vpnPrUnreachable => '服务器无法访问';

  @override
  String get vpnPrUnreachableHint => '服务器在家庭网络中没有响应。请检查它是否正在运行。';

  @override
  String get vpnPrivateKey => '私钥';

  @override
  String get vpnProfile => 'VPN 配置';

  @override
  String get vpnPsk => '预共享密钥';

  @override
  String get vpnPublicKey => '公钥';

  @override
  String get vpnPublicKeyHint => '请在路由器中填写此公钥。';

  @override
  String get vpnQrPrompt => '将相机对准 WireGuard 连接的二维码';

  @override
  String get vpnRemoteAccess => '远程访问';

  @override
  String get vpnRemoteNone => '未设置';

  @override
  String get vpnRemovePeer => '移除对端';

  @override
  String get vpnRemovePsk => '移除已保存的密钥';

  @override
  String get vpnReplaceBody => 'Android 同一时间只允许一个 VPN。如果现在连接，其他应用的 VPN 将对所有应用断开。';

  @override
  String get vpnReplaceDo => '断开并连接';

  @override
  String get vpnReplaceTitle => '断开其他 VPN？';

  @override
  String get vpnSaveTest => '保存并测试';

  @override
  String get vpnSaved => 'VPN 配置已保存';

  @override
  String vpnServerUses(String name) {
    return '当前使用 $name';
  }

  @override
  String get vpnSetUp => '设置远程访问';

  @override
  String get vpnShareKeyNote => '请妥善保管文件或二维码：其中包含你网络的密钥。不要在第二台设备上使用。';

  @override
  String get vpnStBlocked => '受其他 VPN 限制';

  @override
  String get vpnStDirect => '已直接连接';

  @override
  String get vpnStLocal => '已本地连接';

  @override
  String get vpnStOff => '未连接';

  @override
  String get vpnStOther => '通过现有 VPN 连接';

  @override
  String get vpnStReady => '就绪';

  @override
  String get vpnStStarting => '正在建立 VPN';

  @override
  String get vpnStTunnel => 'VPN 已连接';

  @override
  String get vpnStUnreachable => '无法访问';

  @override
  String vpnStrayDns(String address) {
    return 'DNS 服务器 $address 不在此 VPN 的网络中，可能无法解析名称。';
  }

  @override
  String get vpnSubtitle => '随时随地访问家庭网络';

  @override
  String vpnSwitches(String name) {
    return '将切换到 $name';
  }

  @override
  String get vpnTest => '测试连接';

  @override
  String get vpnTestAtHome => '在家中即使一切正常，此测试也可能失败：有些路由器不响应来自内部的连接。请关闭 Wi-Fi，用移动数据测试。';

  @override
  String get vpnTestOk => '连接正常';

  @override
  String vpnTestOkHint(String name) {
    return '已通过 VPN 访问 $name，并通过证书确认其身份。';
  }

  @override
  String get vpnTesting => '正在测试连接…';

  @override
  String get vpnThisDevice => '本机';

  @override
  String get vpnTitle => '远程访问与 VPN';

  @override
  String get vpnTraffic => '已接收 / 已发送';

  @override
  String get vpnUnsupported => '内置 VPN 仅适用于 Android。';

  @override
  String get vpnUpHint => '应用的所有连接都经由 VPN，直到你断开或较长时间离开应用。';

  @override
  String vpnViaProfile(String name) {
    return '通过 $name 连接';
  }

  @override
  String get vpnWay => '到服务器的路径';

  @override
  String get vpnWayDirect => '直接';

  @override
  String get vpnWayHint => '外出时通过 VPN 配置访问服务器。';

  @override
  String get vpnWgSettings => 'WireGuard 设置';

  @override
  String wearout(String value) {
    return '磨损 $value';
  }

  @override
  String get welcomeAlone => '不使用 Proxmox 开始';

  @override
  String get welcomeAloneHint => '可随时添加 Proxmox VE。';

  @override
  String get welcomeFeature1 => '负载、实例和备份一目了然 – 轻点一下即可启动、停止或打开控制台。';

  @override
  String get welcomeFeature1Title => '口袋里的 Homelab';

  @override
  String get welcomeFeature2 => '直接的 HTTPS 连接，并采用证书固定。机密信息始终保存在设备的安全存储中。';

  @override
  String get welcomeFeature2Title => '安全始于设计';

  @override
  String get welcomeFeature3 => '免费开源。无账号、无云端、无遥测、无广告。';

  @override
  String get welcomeFeature3Title => '免费且注重隐私';

  @override
  String get welcomeFiles => '服务器、NAS、Nextcloud 与本机文件夹集中一处：编辑、复制、保持同步。';

  @override
  String get welcomeFilesTitle => '所有文件';

  @override
  String get welcomeProxmox => '连接 Proxmox VE';

  @override
  String get welcomeSubtitle => '面向家庭服务器的 Proxmox VE、文件与终端工具，开源。';

  @override
  String get welcomeTitle => '欢迎使用 GATGET Node';

  @override
  String get win11NeedsUefi => 'Windows 11 需要 UEFI 和 TPM；两者都会自动添加。';

  @override
  String get windowsHint => '对于默认的磁盘和网络设备，Windows 需要 VirtIO 驱动程序。Proxmox 针对 Windows 的默认设置则使用模拟设备。';

  @override
  String get withRam => '含内存';

  @override
  String get yes => '是';

  @override
  String yesterdayAt(String time) {
    return '昨天 $time';
  }

  @override
  String get zfsPool => 'ZFS 池';
}
