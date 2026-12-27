// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get aboutTagline => 'Klien Proxmox VE gratis & open source';

  @override
  String get accChange => 'Ubah';

  @override
  String get accConsole => 'Lakukan sendiri di konsol Proxmox';

  @override
  String get accConsoleHint =>
      'Alternatif terpandu: peningkatan bawaan Proxmox dimulai di sana dan kamu menjawab pertanyaannya. Aplikasi tidak memantau hasilnya.';

  @override
  String accFirstTime(String node) {
    return 'Pertama kali, aplikasi meminta akses ke node $node. Itu berlaku untuk semua kontainernya.';
  }

  @override
  String get accMatches => 'tampaknya sistem ini';

  @override
  String get accNewSsh => 'Koneksi SSH baru';

  @override
  String get accNewSshHint => 'Alamat dan nama sudah diisi';

  @override
  String get accNoShell =>
      'Kamu sudah masuk sebagai root, tetapi konsol Proxmox node ini barusan tidak membuka shell yang bisa dipakai. Coba lagi beberapa menit lagi atau gunakan SSH.';

  @override
  String get accNodeHint =>
      'Untuk memasang pembaruan, aplikasi perlu hak root di node ini satu kali. Itu juga mencakup semua kontainer di dalamnya.';

  @override
  String accNodeRow(String node) {
    return 'Siapkan akses ke $node';
  }

  @override
  String accNodeRowHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Sekali, untuk $count kontainer');
    return '$_temp0';
  }

  @override
  String get accOrSsh => 'Atau secara permanen lewat SSH';

  @override
  String accOtherHosts(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count host SSH lain');
    return '$_temp0';
  }

  @override
  String get accRootHint =>
      'Hanya dikirim ke server Proxmox kamu dan tidak disimpan. Berlaku sampai sesi berakhir; SSH tidak diperlukan.';

  @override
  String get accRootPassword => 'Kata sandi root@pam';

  @override
  String get accSetUp => 'Siapkan akses';

  @override
  String accTitle(String name) {
    return 'Akses ke $name';
  }

  @override
  String get accVia => 'Akses';

  @override
  String get accViaAgent => 'Agen tamu QEMU';

  @override
  String get accViaApi => 'API Proxmox (hanya daftar pembaruan)';

  @override
  String accViaHost(String name, String address) {
    return 'SSH: $name ($address)';
  }

  @override
  String get accViaRoot => 'Sesi root Proxmox, tanpa SSH';

  @override
  String get accViaSsh => 'SSH';

  @override
  String get accVmHint =>
      'Pilih koneksi SSH ke VM ini. Sebelum dipakai, aplikasi membandingkan alamat jaringannya (MAC) dengan konfigurasi VM.';

  @override
  String get accessHint => 'Tetapkan kata sandi root, kunci SSH, atau keduanya.';

  @override
  String actionDone(String action, String name) {
    return '$name: “$action” selesai';
  }

  @override
  String actionFailed(String action) {
    return '“$action” gagal';
  }

  @override
  String get actionReboot => 'Mulai ulang';

  @override
  String get actionResume => 'Lanjutkan';

  @override
  String get actionShutdown => 'Matikan';

  @override
  String get actionStart => 'Jalankan';

  @override
  String get actionStop => 'Paksa berhenti';

  @override
  String get actionStopHint => 'Seperti mencabut kabel listrik – data yang belum disimpan bisa hilang.';

  @override
  String get actionSuspend => 'Jeda';

  @override
  String get actions => 'Tindakan';

  @override
  String activeServer(String name) {
    return 'Aktif: $name';
  }

  @override
  String get add => 'Tambah';

  @override
  String get addCommandTitle => 'Simpan perintah';

  @override
  String get addDemoServer => 'Tambah server demo';

  @override
  String get addDemoServerHint => 'Simulasi homelab dengan data contoh';

  @override
  String get addFavorite => 'Tambahkan ke favorit';

  @override
  String get addGib => 'Tambah';

  @override
  String get addInterface => 'Tambah interface';

  @override
  String get addServer => 'Tambah server';

  @override
  String get addServerIntro =>
      'Terhubung langsung ke server Proxmox VE Anda. Tanpa cloud, tanpa akun – data Anda tetap berada di antara perangkat ini dan server Anda.';

  @override
  String get addressHelper => 'Alamat IP atau hostname, port opsional (default 8006)';

  @override
  String get addressInsecure => 'HTTP tanpa enkripsi tidak didukung. Proxmox selalu menggunakan HTTPS.';

  @override
  String get addressInvalid => 'Alamat tidak valid';

  @override
  String get addressLabel => 'Alamat server';

  @override
  String get addressRequired => 'Masukkan alamat server';

  @override
  String get addresses => 'Alamat IP';

  @override
  String get addressesNoAgent =>
      'Tidak ada alamat yang dilaporkan. Instal dan aktifkan QEMU guest agent untuk melihat alamat VM.';

  @override
  String get addressesNone => 'Tidak ada alamat IP yang dilaporkan';

  @override
  String get addressesStopped => 'Jalankan instans untuk melihat alamatnya';

  @override
  String alertBackupFailed(String name) {
    return 'Backup $name gagal';
  }

  @override
  String alertBackupJobFailed(String node) {
    return 'Job backup di $node gagal';
  }

  @override
  String alertBackupOverdue(String name) {
    return 'Backup $name terlambat';
  }

  @override
  String get alertConnection => 'Server tidak dapat dijangkau';

  @override
  String alertDiskFailed(String disk) {
    return '$disk: pemeriksaan SMART gagal';
  }

  @override
  String alertDiskTemperature(String disk) {
    return 'Suhu $disk tinggi';
  }

  @override
  String alertDiskWear(String disk, int used) {
    return '$disk: $used% masa pakai sudah terpakai';
  }

  @override
  String alertNodeOffline(String node) {
    return 'Node $node offline';
  }

  @override
  String get alertNodeOfflineHint => 'Instans di node ini tidak dapat dijangkau melalui cluster ini';

  @override
  String alertStorageFull(String storage, String percent) {
    return '$storage sudah terisi $percent';
  }

  @override
  String alertZfs(String pool, String health) {
    return 'Pool ZFS $pool berstatus $health';
  }

  @override
  String get alertsCollapse => 'Sembunyikan peringatan';

  @override
  String alertsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count pemberitahuan');
    return '$_temp0';
  }

  @override
  String alertsCritical(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count peringatan');
    return '$_temp0';
  }

  @override
  String get alertsExpand => 'Tampilkan peringatan';

  @override
  String alertsSummaryCritical(int count) {
    return '$count kritis';
  }

  @override
  String alertsSummaryInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count pemberitahuan');
    return '$_temp0';
  }

  @override
  String alertsSummaryWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count peringatan');
    return '$_temp0';
  }

  @override
  String allocated(String size) {
    return '$size dialokasikan';
  }

  @override
  String get alreadyDownloaded => 'Sudah ada di storage ini';

  @override
  String andMore(int count) {
    return '… dan $count lainnya';
  }

  @override
  String get appLockHint => 'Sidik jari, wajah, atau PIN perangkat saat membuka aplikasi';

  @override
  String get appLockTitle => 'Kunci aplikasi';

  @override
  String get appLockUnsupported => 'Kunci layar belum diatur di perangkat ini.';

  @override
  String get architecture => 'Arsitektur';

  @override
  String archiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count arsip', zero: 'tidak ada arsip');
    return '$_temp0';
  }

  @override
  String get archiveDelete => 'Hapus arsip';

  @override
  String get archiveDeleteBody => 'Arsip akan dihapus secara permanen. Setelah itu, arsip tidak dapat dipulihkan lagi.';

  @override
  String get archiveDeleteHint => 'Menghapus arsip ini secara permanen.';

  @override
  String get archiveDeleteProtected =>
      'Arsip yang dilindungi tidak dapat dihapus. Cabut perlindungannya terlebih dahulu.';

  @override
  String archiveDeleteTitle(String name) {
    return 'Hapus backup $name?';
  }

  @override
  String get archiveDeleted => 'Arsip dihapus';

  @override
  String get archiveEncrypted => 'terenkripsi';

  @override
  String get archiveProtect => 'Lindungi';

  @override
  String get archiveProtectHint => 'Tidak pernah dihapus oleh aturan retensi atau pembersihan.';

  @override
  String get archiveProtected => 'Dilindungi';

  @override
  String get archiveProtectedDone => 'Arsip dilindungi';

  @override
  String get archiveUnprotect => 'Cabut perlindungan';

  @override
  String get archiveUnprotectBody =>
      'Tanpa perlindungan, backup atau pembersihan berikutnya dapat menghapus arsip ini sesuai aturan retensi.';

  @override
  String get archiveUnprotectHint => 'Setelah itu, aturan retensi dapat menghapusnya.';

  @override
  String get archiveUnprotectedDone => 'Perlindungan dicabut';

  @override
  String archivesSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count arsip');
    return '$_temp0 · $size';
  }

  @override
  String get authApiToken => 'Token API';

  @override
  String get authMethodLabel => 'Login dengan';

  @override
  String get authPassword => 'Kata sandi';

  @override
  String get back => 'Kembali';

  @override
  String backupAllExcept(String ids) {
    return 'Semua kecuali $ids';
  }

  @override
  String get backupAllGuests => 'Semua instans';

  @override
  String get backupAllNodes => 'Semua node';

  @override
  String get backupComment => 'Komentar';

  @override
  String get backupCoverageUnknown => 'keterkaitan job tidak diketahui';

  @override
  String backupDone(String name) {
    return 'Backup $name selesai';
  }

  @override
  String get backupExcludeHint => 'Kecualikan (opsional):';

  @override
  String get backupHealthFailed => 'Gagal';

  @override
  String get backupHealthNoArchive => 'Tidak ada arsip';

  @override
  String get backupHealthNotCovered => 'Tidak ada job';

  @override
  String get backupHealthOk => 'Terkini';

  @override
  String get backupHealthOverdue => 'Terlambat';

  @override
  String get backupHint => 'Mode snapshot dengan kompresi zstd. Instans tetap berjalan.';

  @override
  String get backupIncludeHint => 'Backup instans berikut:';

  @override
  String get backupIncompleteNote =>
      'Sebagian data backup tidak dapat dibaca (izin kurang atau storage tidak tersedia). Bagian tersebut ditampilkan sebagai tidak diketahui – bukan sebagai tidak ada.';

  @override
  String backupJobDisable(String id) {
    return 'Nonaktifkan $id';
  }

  @override
  String get backupJobDisabled => 'nonaktif';

  @override
  String backupJobDisabledDone(String id) {
    return '$id dinonaktifkan';
  }

  @override
  String get backupJobEdit => 'Edit job';

  @override
  String backupJobEnable(String id) {
    return 'Aktifkan $id';
  }

  @override
  String backupJobEnabled(String id) {
    return '$id diaktifkan';
  }

  @override
  String get backupJobNew => 'Job baru';

  @override
  String get backupJobOptions => 'Opsi';

  @override
  String get backupJobSaved => 'Job backup disimpan';

  @override
  String backupJobStartedOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Backup dimulai di $count node');
    return '$_temp0 – pantau di daftar tugas.';
  }

  @override
  String get backupJobs => 'Job backup';

  @override
  String get backupJobsUnreadable =>
      'Job backup tidak dapat dibaca. Untuk membacanya diperlukan izin Sys.Audit pada /.';

  @override
  String get backupLastRun => 'Eksekusi terakhir';

  @override
  String backupLastTaskFailed(String when) {
    return 'backup gagal ($when)';
  }

  @override
  String backupLatestArchive(String when, String storage) {
    return 'Terbaru: $when di $storage';
  }

  @override
  String get backupModeSnapshot => 'Snapshot';

  @override
  String get backupModeStop => 'Stop';

  @override
  String get backupModeSuspend => 'Suspend';

  @override
  String get backupNextRun => 'Eksekusi berikutnya';

  @override
  String backupNextRuns(String times) {
    return 'Berikutnya: $times';
  }

  @override
  String get backupNoArchiveFound => 'Arsip tidak ditemukan';

  @override
  String get backupNoJobs => 'Belum ada job backup. Tanpa job, Proxmox tidak membuat backup apa pun secara otomatis.';

  @override
  String get backupNoProblems => 'Tidak ditemukan masalah backup.';

  @override
  String get backupNoStorage => 'Tidak ada storage backup yang tersedia di node ini.';

  @override
  String get backupNoTargets => 'Storage untuk backup tidak ditemukan.';

  @override
  String backupOnNode(String node) {
    return 'hanya di $node';
  }

  @override
  String get backupPickAtLeastOne => 'Pilih minimal satu instans.';

  @override
  String get backupPickGuest => 'Backup instans yang mana?';

  @override
  String backupPool(String pool) {
    return 'Pool $pool';
  }

  @override
  String get backupPoolName => 'Nama pool';

  @override
  String get backupProblemsOnly => 'Masalah';

  @override
  String get backupRecentRuns => 'Tugas backup terbaru';

  @override
  String backupRunNodes(String nodes) {
    return 'Node: $nodes';
  }

  @override
  String get backupRunNow => 'Jalankan sekarang';

  @override
  String get backupRunNowBody => 'Menjalankan job satu kali dengan setelan yang tersimpan. Jadwal tidak berubah.';

  @override
  String backupRunNowTitle(String name) {
    return 'Jalankan “$name” sekarang?';
  }

  @override
  String get backupScheduleCustom => 'Jadwal (format Proxmox)';

  @override
  String get backupScheduleHelp => 'mis. 03:00 · mon..fri 22:30 · sat,sun 04:00';

  @override
  String get backupScheduleLabel => 'Jadwal';

  @override
  String get backupSchedulePreviewUnavailable =>
      'Pratinjau tidak tersedia untuk jadwal ini – Proxmox memeriksanya saat disimpan.';

  @override
  String backupScheduleZone(String zone) {
    return 'Proxmox menjalankannya dalam zona waktu server ($zone); waktu di atas ditampilkan dalam waktu perangkat Anda.';
  }

  @override
  String get backupSelectAll => 'Semua';

  @override
  String get backupSelectInclude => 'Dipilih';

  @override
  String get backupSelectPool => 'Pool';

  @override
  String get backupSelection => 'Instans';

  @override
  String get backupStatusExplained =>
      '“Terkini” berarti ada arsip yang masih baru. Kepastian bahwa arsip bisa dipulihkan hanya ada untuk arsip yang sudah diverifikasi Proxmox Backup Server. Kegagalan hanya dikaitkan dengan sebuah instans jika tugasnya khusus untuk instans itu.';

  @override
  String get backupTabArchives => 'Arsip';

  @override
  String get backupTabGuests => 'Instans';

  @override
  String get backupTabJobs => 'Job';

  @override
  String get backupTarget => 'Storage tujuan';

  @override
  String get backupTargets => 'Tujuan backup';

  @override
  String get backupTimezone => 'Zona waktu';

  @override
  String backupTitle(String name) {
    return 'Backup $name';
  }

  @override
  String get backups => 'Backup';

  @override
  String balloonAboveMemory(int balloon) {
    return 'Memori minimum (ballooning, $balloon MiB) lebih besar daripada ukuran memori yang baru. Turunkan dahulu di antarmuka web.';
  }

  @override
  String get bootCdFirst => 'CD/ISO dahulu';

  @override
  String get bootCdFirstHint => 'Selalu boot dari ISO; ubah setelah instalasi';

  @override
  String get bootDiskFirst => 'Disk dahulu';

  @override
  String get bootDiskFirstHint => 'Boot ke installer hanya selama disk masih kosong';

  @override
  String get bootOrder => 'Urutan boot';

  @override
  String bridge(String bridge) {
    return 'Bridge $bridge';
  }

  @override
  String get bridgeLabel => 'Bridge';

  @override
  String get browserVpnAnyway => 'Tetap buka browser';

  @override
  String get browserVpnBody =>
      'VPN ini hanya milik GATGET Node. Browser hanya menjangkau server di rumah atau lewat VPN lain. Konsol di aplikasi tetap berfungsi di sini.';

  @override
  String get browserVpnConsole => 'Buka konsol di aplikasi';

  @override
  String get browserVpnTitle => 'Browser tidak dapat memakai VPN ini';

  @override
  String get cancel => 'Batal';

  @override
  String certChangedBody(String host) {
    return 'Sertifikat $host berbeda dari yang sebelumnya Anda percayai. Ini terjadi setelah sertifikat diperpanjang – atau saat ada serangan. Lanjutkan hanya jika Anda sendiri yang mengganti sertifikatnya.';
  }

  @override
  String get certChangedTitle => 'Sertifikat berubah';

  @override
  String get certCompareHint =>
      'Bandingkan fingerprint dengan yang ada di antarmuka web Proxmox: Node → System → Certificates.';

  @override
  String get certExpired => 'Kedaluwarsa';

  @override
  String get certFingerprint => 'Fingerprint SHA-256';

  @override
  String get certIssuer => 'Penerbit';

  @override
  String get certReviewAction => 'Tinjau sertifikat';

  @override
  String certReviewBody(String host) {
    return '$host menggunakan sertifikat yang tidak ditandatangani oleh otoritas yang dikenal. Ini wajar untuk Proxmox, yang membuat sertifikat self-signed saat instalasi.';
  }

  @override
  String get certReviewTitle => 'Percayai sertifikat ini?';

  @override
  String get certSelfSigned => 'Self-signed';

  @override
  String get certSubject => 'Diterbitkan untuk';

  @override
  String get certTrust => 'Percayai dan hubungkan';

  @override
  String get certTrustNew => 'Percayai sertifikat baru';

  @override
  String get certType => 'Jenis';

  @override
  String certUnconfirmedBody(String host) {
    return '$host sudah tersimpan, tetapi sertifikat ini belum pernah dikonfirmasi dan tidak ditandatangani otoritas yang dikenal. Jika sebelumnya server memakai sertifikat tepercaya, mungkin ada yang menyadap koneksi. Bandingkan sidik jarinya sebelum melanjutkan.';
  }

  @override
  String get certValidUntil => 'Berlaku hingga';

  @override
  String get certificatePinned => 'Disematkan – hanya sertifikat yang persis ini yang diterima:';

  @override
  String get certificateSystemTrusted =>
      'Menggunakan sertifikat yang dipercaya oleh sistem (mis. Let’s Encrypt). Tidak ada yang disematkan.';

  @override
  String get certificatesEmpty => 'Belum ada server yang ditambahkan';

  @override
  String get certificatesIntro =>
      'Sertifikat self-signed dipercaya saat pertama kali digunakan, lalu disematkan. Jika server kemudian menunjukkan sertifikat yang berbeda, GATGET Node menolak koneksi dan bertanya kepada Anda.';

  @override
  String get certificatesSubtitle => 'Sertifikat server tepercaya';

  @override
  String get certificatesTitle => 'Sertifikat';

  @override
  String get checksum => 'Checksum';

  @override
  String get checksumHint => 'Proxmox memverifikasi file setelah diunduh dan menghapusnya jika checksum tidak cocok.';

  @override
  String get checksumOptional => 'Checksum (disarankan)';

  @override
  String get chooseTemplate => 'Pilih template';

  @override
  String get clear => 'Kosongkan';

  @override
  String get clearFilters => 'Hapus filter';

  @override
  String get clone => 'Kloning';

  @override
  String cloneDone(String name, int vmid) {
    return '$name ($vmid) dibuat';
  }

  @override
  String get cloneHint => 'Buat salinan penuh';

  @override
  String get cloneMode => 'Jenis kloning';

  @override
  String cloneOf(String name) {
    return 'Kloning $name';
  }

  @override
  String get cloneRunningHint =>
      'Instans sedang berjalan. Container hanya bisa dikloning saat berjalan jika storage-nya mendukung snapshot.';

  @override
  String get cloneTemplateHint => 'Buat instans dari template ini';

  @override
  String cloneTitle(String name, int vmid) {
    return 'Kloning $name ke $vmid';
  }

  @override
  String get close => 'Tutup';

  @override
  String get commandInserted => 'Perintah disisipkan. Tekan Enter untuk menjalankannya.';

  @override
  String get commandLabel => 'Label';

  @override
  String get commandNoSecrets =>
      'Satu baris. Jangan simpan kata sandi atau token di sini; perintah tersimpan tidak dienkripsi.';

  @override
  String get commandText => 'Perintah';

  @override
  String get configSaved => 'Konfigurasi disimpan';

  @override
  String get configSavedRunning => 'Disimpan. Beberapa perubahan mungkin baru berlaku setelah dimulai ulang.';

  @override
  String get configuration => 'Konfigurasi';

  @override
  String get configurationHint => 'CPU, memori, disk, jaringan';

  @override
  String get confirm => 'Konfirmasi';

  @override
  String confirmActionTitle(String action, String name) {
    return '$action $name?';
  }

  @override
  String get confirmShutdownBody => 'Sistem guest diminta untuk mati secara normal. Layanannya tidak akan tersedia.';

  @override
  String get confirmStopBody =>
      'Instans langsung dimatikan, seperti mencabut kabel listrik. Data yang belum disimpan bisa hilang.';

  @override
  String get confirmSuspendBody =>
      'VM dijeda dan isi memorinya dipertahankan. Layanan tidak tersedia sampai VM dilanjutkan.';

  @override
  String confirmTarget(String server, String node) {
    return 'Server: $server · Node: $node';
  }

  @override
  String get connect => 'Hubungkan';

  @override
  String get console => 'Konsol';

  @override
  String containerCreated(String name) {
    return 'Container $name dibuat';
  }

  @override
  String get containerTemplate => 'Template CT';

  @override
  String get copied => 'Disalin';

  @override
  String copiedValue(String value) {
    return '$value disalin';
  }

  @override
  String get copy => 'Salin';

  @override
  String get cores => 'Core CPU';

  @override
  String coresCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count core');
    return '$_temp0';
  }

  @override
  String get cpu => 'CPU';

  @override
  String get cpuAndMemory => 'CPU & memori';

  @override
  String get cpuLastHour => 'CPU · 1 jam terakhir';

  @override
  String get create => 'Buat';

  @override
  String get createBackup => 'Backup sekarang';

  @override
  String createContainerTitle(int vmid, String name) {
    return 'Buat CT $vmid ($name)';
  }

  @override
  String get createInstance => 'Buat';

  @override
  String get createTaskHint =>
      'Proxmox menjalankan pembuatan ini sebagai tugas. Anda dapat memantau progres dan log-nya; tidak ada yang dinyatakan selesai sebelum Proxmox mengonfirmasinya.';

  @override
  String createVmTitle(int vmid, String name) {
    return 'Buat VM $vmid ($name)';
  }

  @override
  String get created => 'Dibuat';

  @override
  String get credentialsIdentityChanged =>
      'Alamat, port, pengguna, atau metode login berubah: masukkan kembali kredensialnya. Kredensial tersimpan hanya digunakan untuk tujuan yang berlaku saat kredensial itu dimasukkan.';

  @override
  String get ctAccessBody =>
      'Dengan koneksi SSH ke host Proxmox, Anda dapat mengelola file kontainernya tanpa menyiapkan SSH di masing-masing. Baca dan tulis.';

  @override
  String get ctAccessSafe =>
      'Tidak ada yang dipasang atau diubah di kontainer, dan tidak ada port yang dibuka. Aplikasi tetap berada di dalam kontainer yang Anda buka.';

  @override
  String get ctAccessTitle => 'File kontainer lewat Proxmox';

  @override
  String get ctConsole => 'Konsol kontainer';

  @override
  String get ctErrChanged => 'Ini kontainer yang berbeda';

  @override
  String get ctErrChangedHint =>
      'Kontainer dengan nomor ini tampak berbeda dari yang Anda buka sebelumnya. Tidak ada yang dibuka.';

  @override
  String get ctErrFailed => 'Kontainer tidak dapat dibuka';

  @override
  String get ctErrFailedHint =>
      'Host tidak menyebut alasannya. Coba lagi; konsol kontainer mungkin menunjukkan lebih banyak.';

  @override
  String get ctErrNoServer => 'Akses file tidak ada di kontainer';

  @override
  String get ctErrNoServerHint =>
      'Programnya (sftp-server) tidak terpasang di sana. Program ini bagian dari OpenSSH, misalnya paket openssh-sftp-server di Debian, Ubuntu, dan Alpine. Layanan SSH tidak perlu berjalan. Aplikasi tidak memasang apa pun sendiri.';

  @override
  String get ctErrNotHere => 'Kontainer tidak ada di host ini';

  @override
  String get ctErrNotHereHint => 'Mungkin sudah pindah ke node lain atau dihapus. Tidak ada yang dibuka.';

  @override
  String get ctErrStopped => 'Kontainer tidak berjalan';

  @override
  String get ctGone => 'Kontainer ini tidak ada lagi di server.';

  @override
  String get ctLookAgain => 'Cari lagi';

  @override
  String get ctNoConfig => 'Kontainer tidak dapat diperiksa';

  @override
  String get ctNoMarks =>
      'Tidak ada yang membedakan kontainer ini dari yang lain. Kontainer tidak dibuka agar tidak salah sasaran.';

  @override
  String ctNoNodeBody(String node, String name) {
    return 'Untuk membuka file $name lewat Proxmox, aplikasi memerlukan koneksi SSH ke host $node.';
  }

  @override
  String ctNoNodeTitle(String node) {
    return 'SSH ke $node belum ada';
  }

  @override
  String get ctOff => 'Nonaktif';

  @override
  String get ctOffHint =>
      'Jika dinonaktifkan, kontainer hanya dibuka lewat koneksi SSH-nya sendiri. Tidak ada yang berubah di dalamnya.';

  @override
  String ctOffer(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kontainer dapat dibuka lewat Proxmox',
    );
    return '$_temp0';
  }

  @override
  String get ctOn => 'Aktif';

  @override
  String get ctOpenVia => 'Buka file lewat Proxmox';

  @override
  String get ctOwnSsh => 'Pakai SSH sendiri';

  @override
  String ctReplaced(int vmid) {
    return 'CT $vmid bukan kontainer yang sama seperti terakhir kali. Riwayat dan favoritnya dimulai dari awal.';
  }

  @override
  String get ctRiskBackup =>
      'Tempat sampah dan versi sebelumnya membantu banyak kekeliruan, tetapi bukan pengganti cadangan.';

  @override
  String get ctRiskLoss => 'Yang dihapus atau ditimpa bisa hilang selamanya.';

  @override
  String get ctRiskOutage => 'Perubahan yang salah bisa merusak layanan atau membuat kontainer tidak dapat dimulai.';

  @override
  String get ctRiskRoot => 'Anda bekerja sebagai root: kontainer tidak menghalangi apa pun, bahkan untuk file sistem.';

  @override
  String get ctRiskTitle => 'Yang perlu Anda ketahui';

  @override
  String get ctStoppedBody =>
      'File kontainer hanya dapat dibuka saat kontainer berjalan. Aplikasi tidak memulainya sendiri.';

  @override
  String ctStoppedTitle(String name) {
    return '$name berhenti';
  }

  @override
  String get ctToContainer => 'Ke kontainer';

  @override
  String get ctTurnOff => 'Nonaktifkan';

  @override
  String get ctTurnOn => 'Aktifkan';

  @override
  String get ctUnderstood => 'Saya mengerti dan bertanggung jawab atas perubahan saya';

  @override
  String get ctVia => 'Lewat Proxmox';

  @override
  String ctViaHint(String node) {
    return 'Lewat koneksi SSH ke $node, tanpa masuk ke kontainer';
  }

  @override
  String get ctWeakBody =>
      'Kontainer ini tidak punya kartu jaringan sebagai pengenal. Jika nomornya nanti dipakai kontainer lain, aplikasi mungkin tidak menyadarinya.';

  @override
  String ctWeakTitle(String name) {
    return 'Apakah ini kontainer yang benar: $name?';
  }

  @override
  String ctWhere(int vmid, String node) {
    return 'CT $vmid di $node';
  }

  @override
  String get dashAllHidden => 'Semua kartu disembunyikan.';

  @override
  String get dashCustomize => 'Sesuaikan ringkasan';

  @override
  String get dashCustomizeHint =>
      'Seret kartu ke urutan yang kamu mau dan sembunyikan yang tidak diperlukan. Di ringkasan, tekan lama sebuah kartu untuk memindahkannya. Masalah selalu tetap di atas.';

  @override
  String get dashReset => 'Pulihkan tata letak bawaan';

  @override
  String dashShowCard(String card) {
    return 'Tampilkan $card';
  }

  @override
  String dataAsOf(String time) {
    return 'data per $time';
  }

  @override
  String dateAt(String date, String time) {
    return '$date, $time';
  }

  @override
  String get decrease => 'Kurangi';

  @override
  String get delete => 'Hapus';

  @override
  String get deleteCommandTitle => 'Hapus perintah ini?';

  @override
  String get deleteGuest => 'Hapus';

  @override
  String get deleteGuestBackupsKept => 'Backup yang ada tetap disimpan.';

  @override
  String get deleteGuestBody => 'Tindakan ini tidak dapat dibatalkan.';

  @override
  String get deleteGuestDisks => 'Semua disk instans ini akan dihapus, termasuk yang tidak direferensikan.';

  @override
  String get deleteGuestHint => 'Menghapus instans beserta disk-nya';

  @override
  String get deleteGuestJobs => 'Instans ini dikeluarkan dari job backup, replikasi, dan HA.';

  @override
  String deleteGuestTitle(String name) {
    return 'Hapus $name?';
  }

  @override
  String get deleteNeedsStop => 'Hanya instans yang berhenti yang dapat dihapus. Matikan dahulu instans ini.';

  @override
  String get deleteNeedsStopShort => 'Hentikan instans dahulu';

  @override
  String get deletePermanently => 'Hapus permanen';

  @override
  String get deleteServerBody =>
      'Koneksi dan kredensial tersimpannya dihapus dari perangkat ini. Tidak ada yang berubah di server.';

  @override
  String deleteServerTitle(String name) {
    return 'Hapus $name?';
  }

  @override
  String get deleteSnapshot => 'Hapus snapshot';

  @override
  String get deleteSnapshotBody => 'Anda tidak akan bisa kembali lagi ke kondisi ini.';

  @override
  String get deleteSnapshotHint => 'Kondisi saat ini tidak terpengaruh';

  @override
  String deleteSnapshotTitle(String snapshot) {
    return 'Hapus snapshot $snapshot?';
  }

  @override
  String get demoBadge => 'Demo';

  @override
  String get demoServerSubtitle => 'Demo · simulasi homelab';

  @override
  String get descriptionOptional => 'Deskripsi (opsional)';

  @override
  String get dgAgain => 'Periksa lagi';

  @override
  String get dgAllGood => 'Semuanya berfungsi: koneksi, proses masuk, dan akses file.';

  @override
  String get dgCancelled => 'Tidak masuk';

  @override
  String get dgCancelledHint => 'Tanpa kata sandi, pemeriksaan berhenti di sini. Sampai titik ini semuanya berfungsi.';

  @override
  String get dgDisabled => 'Layanan SSH dinonaktifkan: tidak berjalan dan tidak dimulai bersama sistem.';

  @override
  String get dgFailed => 'Gagal';

  @override
  String get dgInside => 'Lihat ke dalam sistem';

  @override
  String get dgInsideFailed => 'Tidak berhasil melihat ke dalam.';

  @override
  String get dgInsideNoChange => 'Aplikasi hanya melihat dan tidak mengubah apa pun.';

  @override
  String get dgInsideNothing =>
      'SSH berjalan di sana dan tidak ada pengaturan yang menghalangi. Penyebabnya bisa jaringan, firewall, atau data masuk.';

  @override
  String dgInsideTitle(String name) {
    return 'Terlihat di $name';
  }

  @override
  String get dgInsideUnknown => 'Ada server SSH di sana. Tidak dapat dipastikan apakah sedang berjalan.';

  @override
  String get dgNoKeys => 'Server tidak menawarkan masuk dengan kunci';

  @override
  String get dgNoKeysHint =>
      'Server hanya menyebut cara lain, misalnya kata sandi. Beberapa server meminta beberapa langkah berturut-turut.';

  @override
  String get dgNoPasswords => 'Server tidak menawarkan masuk dengan kata sandi';

  @override
  String get dgNoPasswordsHint =>
      'Server hanya menyebut cara lain, misalnya kunci pribadi. Beberapa server meminta beberapa langkah berturut-turut.';

  @override
  String get dgNoSftp => 'Akses file lewat SFTP belum disiapkan di server SSH.';

  @override
  String get dgNotInstalled => 'Tidak ada server SSH yang terpasang.';

  @override
  String get dgNotRunning => 'Layanan SSH tidak berjalan.';

  @override
  String get dgOk => 'OK';

  @override
  String dgOtherAddress(String name) {
    return '$name punya alamat lain';
  }

  @override
  String dgOtherAddressHint(String saved, String found) {
    return 'Koneksi ini menuju $saved, tetapi Proxmox melaporkan $found untuk sistem ini. Alamatnya mungkin berubah. Setelah diubah, kamu mengonfirmasi kunci host lagi.';
  }

  @override
  String dgOtherPort(String ports, int port) {
    return 'SSH di sana memakai port $ports. Koneksi memakai port $port.';
  }

  @override
  String get dgRefused => 'Server menolak proses masuk';

  @override
  String get dgRefusedKey => 'Server menerima kunci, tetapi bukan kunci ini untuk pengguna ini.';

  @override
  String get dgRefusedPassword => 'Server menerima kata sandi, tetapi bukan nama pengguna ini dengan kata sandi ini.';

  @override
  String get dgRefusedRoot =>
      'Banyak sistem hanya mengizinkan root masuk dengan kunci. Server tidak memberi tahu apakah demikian di sini.';

  @override
  String get dgRootKeysOnly => 'root hanya boleh masuk dengan kunci, bukan kata sandi.';

  @override
  String get dgRootNever => 'root tidak boleh masuk lewat SSH.';

  @override
  String get dgStepFiles => 'Akses file (SFTP)';

  @override
  String get dgStepGreeting => 'SSH menjawab';

  @override
  String get dgStepName => 'Alamat ditemukan';

  @override
  String dgStepPort(int port) {
    return 'Port $port dapat dijangkau';
  }

  @override
  String dgStepSignIn(String user) {
    return 'Masuk sebagai $user';
  }

  @override
  String get dgTitle => 'Periksa koneksi SSH';

  @override
  String dgUseAddress(String address) {
    return 'Pakai $address';
  }

  @override
  String get dgViaHint => 'Tidak memerlukan SSH di kontainer.';

  @override
  String get diagnosticsClear => 'Kosongkan log';

  @override
  String get diagnosticsClearConfirm => 'Hapus semua entri diagnostik di perangkat ini?';

  @override
  String get diagnosticsCleared => 'Log dikosongkan';

  @override
  String get diagnosticsCopied => 'Laporan disalin ke papan klip';

  @override
  String get diagnosticsCopy => 'Salin laporan';

  @override
  String get diagnosticsEmpty => 'Belum ada entri.';

  @override
  String diagnosticsErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count error', zero: 'tidak ada error');
    return '$_temp0';
  }

  @override
  String diagnosticsEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count entri');
    return '$_temp0';
  }

  @override
  String get diagnosticsIntro =>
      'Aplikasi menyimpan log kecil berisi peristiwa koneksi, jaringan, dan terminal serta error, hanya di perangkat ini. Tidak ada yang dikirim secara otomatis: Anda yang menentukan apakah laporan dibagikan.';

  @override
  String get diagnosticsPreview => 'Entri terbaru';

  @override
  String get diagnosticsPrivacy =>
      'Disaring sebelum disimpan: tanpa kata sandi, token, alamat, nama server, node, atau guest, dan tanpa input maupun output terminal.';

  @override
  String get diagnosticsReportSubject => 'Diagnostik GATGET Node';

  @override
  String get diagnosticsShare => 'Bagikan laporan';

  @override
  String get diagnosticsSubtitle => 'Log error lokal untuk laporan bug';

  @override
  String get diagnosticsTitle => 'Diagnostik';

  @override
  String get disabled => 'Nonaktif';

  @override
  String get disk => 'Disk';

  @override
  String get diskCapacity => 'Kapasitas';

  @override
  String get diskDevice => 'Perangkat';

  @override
  String diskResized(String disk) {
    return '$disk diperbesar';
  }

  @override
  String get diskSerial => 'Nomor seri';

  @override
  String get diskSize => 'Ukuran disk (GiB)';

  @override
  String get diskTemperature => 'Suhu';

  @override
  String get diskUnknown => 'Tidak diketahui';

  @override
  String get diskUsedAs => 'Digunakan untuk';

  @override
  String get diskWear => 'Keausan';

  @override
  String get disks => 'Disk';

  @override
  String get dkActionBusy => 'Sistem ini sedang diubah. Tunggu sampai selesai.';

  @override
  String get dkActionFailed => 'Docker tidak dapat melakukannya';

  @override
  String get dkActionUnknown => 'Tidak ada jawaban';

  @override
  String get dkActionUnknownHint =>
      'Tidak jelas apakah tindakan itu dijalankan. Daftar menampilkan status terkini begitu sistem menjawab. Tidak ada yang dikirim ulang.';

  @override
  String dkActionsFor(String name) {
    return 'Tindakan untuk $name';
  }

  @override
  String get dkAllCurrent => 'Image sudah terbaru';

  @override
  String get dkAnonymous => 'Tanpa nama';

  @override
  String get dkAreaHint => 'Kontainer dan proyek Compose';

  @override
  String get dkAreaNone => 'Belum ada sistem dengan Docker yang diketahui';

  @override
  String get dkAskAuth => 'Registry meminta login, atau image tidak ada lagi di sana';

  @override
  String get dkAskLimit => 'Registry sedang membatasi permintaan. Coba lagi nanti.';

  @override
  String get dkAskMissing => 'Registry tidak lagi menyediakan tag ini';

  @override
  String get dkAskNetwork => 'Registry tidak menjawab';

  @override
  String get dkAskSkipped => 'Tidak diperiksa: akan terlalu lama. Periksa lagi.';

  @override
  String get dkAskTool => 'Pemeriksaan memerlukan curl atau docker buildx di sistem';

  @override
  String get dkAsking => 'Menanyakan registry …';

  @override
  String get dkBlockAutoRemove =>
      'Kontainer ini menghapus dirinya saat berhenti (--rm). Tidak dapat disimpan untuk kembali.';

  @override
  String get dkBlockCompose => 'Kontainer ini milik proyek Compose. Perbarui proyeknya.';

  @override
  String get dkBlockConfig => 'Docker Compose tidak dapat membaca berkas proyek ini. Periksa di sistem.';

  @override
  String get dkBlockFilesDiffer =>
      'Kontainer proyek ini dijalankan dengan berkas Compose yang berbeda. Jalankan sekali dengan berkas yang sama.';

  @override
  String get dkBlockFilesMissing =>
      'Berkas Compose tidak ada di tempat proyek dijalankan. Mungkin disimpan oleh alat pengelola; perbarui proyek di sana.';

  @override
  String get dkBlockGone => 'Kontainer atau proyek ini tidak ada lagi.';

  @override
  String get dkBlockKept =>
      'Versi sebelum pembaruan terakhir masih disimpan. Hapus dahulu jika semuanya berjalan baik.';

  @override
  String get dkBlockLeftover =>
      'Perubahan sebelumnya terputus, misalnya karena listrik padam, dan meninggalkan kontainer kedua: namanya berakhir dengan .gatget-new atau .gatget-swap, atau diawali 12 karakter dan _ (Compose). Periksa dulu di sistem lalu hapus.';

  @override
  String get dkBlockManaged => 'Program lain mengelola kontainer ini. Perbarui di sana.';

  @override
  String get dkBlockName => 'Aplikasi tidak dapat menangani nama kontainer atau layanan ini.';

  @override
  String get dkBlockNetwork =>
      'Kontainer ini berbagi jaringan atau proses dengan yang lain. Menggantinya sendiri dapat memutus mereka.';

  @override
  String get dkBlockNoCompose => 'Docker Compose tidak ada di sistem ini atau terlalu lama.';

  @override
  String get dkBlockNoCurl => 'Ini memerlukan curl di sistem. Aplikasi tidak menginstal apa pun sendiri.';

  @override
  String get dkBlockNoPrevious => 'Tidak ada versi sebelumnya untuk dikembalikan.';

  @override
  String get dkBlockNothing => 'Semuanya sudah terbaru.';

  @override
  String get dkBlockPreview =>
      'Compose tidak dapat memberi tahu sebelumnya apa yang akan diubah pembaruan ini. Perbarui proyek ini langsung di sistem.';

  @override
  String get dkBlockResources =>
      'Jaringan atau volume proyek ini didefinisikan berbeda di berkas Compose dibanding saat dijalankan. Compose akan menghapus dan membuatnya ulang. Periksa dulu di sistem.';

  @override
  String get dkBlockSameImage =>
      'Beberapa layanan memakai image yang sama, tetapi tidak dalam versi yang sama. Kembali juga akan memberi yang lain versi lebih lama.';

  @override
  String get dkBlockServiceGone => 'Layanan yang berjalan tidak ada lagi di berkas Compose. Bereskan dahulu di sistem.';

  @override
  String get dkBlockSideEffects =>
      'Pembaruan juga akan menjalankan atau mengganti kontainer yang saat ini tidak berjalan. Periksa dulu proyek ini di sistem.';

  @override
  String get dkBlockStopped => 'Tidak sedang berjalan. Jalankan dahulu agar aplikasi tahu apakah versi baru berfungsi.';

  @override
  String get dkBlockUntrusted =>
      'Aplikasi tidak dapat memastikan asal berkas Compose proyek ini: kontainer mungkin mengubahnya. Aplikasi tidak menjalankannya.';

  @override
  String get dkBlockVolumes => 'Kontainer ini memakai volume tanpa nama yang tidak dapat dipindahkan dengan aman.';

  @override
  String get dkCheckUpdates => 'Periksa pembaruan image';

  @override
  String get dkContainerId => 'ID kontainer';

  @override
  String get dkContainers => 'Kontainer';

  @override
  String dkContainersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count kontainer');
    return '$_temp0';
  }

  @override
  String get dkCpuLimit => 'Batas CPU';

  @override
  String get dkDenied => 'Akun yang dipakai tidak boleh mengakses Docker di sistem ini. Diperlukan root.';

  @override
  String get dkDown => 'Docker terinstal, tetapi layanannya tidak menjawab.';

  @override
  String get dkEmpty => 'Tidak ada kontainer';

  @override
  String dkExited(int code) {
    return 'Berhenti dengan galat $code';
  }

  @override
  String get dkFailDaemon => 'Docker tidak menjawab. Tidak ada yang diubah.';

  @override
  String get dkFailPull => 'Image baru tidak dapat diunduh. Kontainer tetap berjalan tanpa perubahan.';

  @override
  String get dkFailRecreate =>
      'Docker tidak dapat mengganti kontainer. Keluaran menunjukkan alasannya. Periksa kontainer mana yang berjalan.';

  @override
  String get dkFailUndone => 'Kontainer baru tidak mau berjalan. Yang sebelumnya dipakai kembali.';

  @override
  String get dkFailUnhealthy =>
      'Kontainer telah diganti, tetapi setidaknya satu tidak berjalan dengan benar. Lihat lognya atau kembali ke versi sebelumnya.';

  @override
  String get dkFiles => 'Berkas Compose';

  @override
  String get dkImageId => 'ID image';

  @override
  String dkImageUpdates(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count pembaruan image');
    return '$_temp0';
  }

  @override
  String get dkImages => 'Image';

  @override
  String get dkImgLocal => 'Dibuat atau dimuat di sistem ini';

  @override
  String get dkImgPinned => 'Dikunci ke satu image tertentu';

  @override
  String get dkImgPulled => 'Image yang lebih baru sudah diunduh';

  @override
  String get dkInternal => 'Hanya internal';

  @override
  String get dkJobGoBackHint => 'Lihat log atau kembali ke versi sebelumnya';

  @override
  String get dkJobPlanChanged => 'Ada yang berubah sementara itu';

  @override
  String get dkJobPlanChangedHint =>
      'Image, kontainer, atau berkas Compose bukan lagi yang Anda konfirmasi. Kontainer yang berjalan tidak disentuh. Mulai lagi untuk melihat keadaan terkini.';

  @override
  String get dkJobRestoreFailed => 'Gagal kembali';

  @override
  String get dkJobRestored => 'Versi sebelumnya berjalan lagi';

  @override
  String get dkJobRestoredHint => 'Versi yang ditinggalkan tetap disimpan sehingga Anda dapat kembali.';

  @override
  String get dkJobRestoring => 'Kembali ke versi sebelumnya';

  @override
  String get dkJobStillStarting =>
      'Pemeriksaan kesehatan belum selesai saat waktu tunggu berakhir. Lihat lagi beberapa menit lagi.';

  @override
  String get dkJobUpdated => 'Kontainer diperbarui';

  @override
  String get dkJobUpdatedHint => 'Kontainer baru berjalan. Versi sebelumnya disimpan.';

  @override
  String get dkKept => 'Versi sebelumnya';

  @override
  String get dkKeptHint => 'Disimpan dalam keadaan berhenti, dari sebelum pembaruan terakhir';

  @override
  String get dkKeptImage => 'disimpan untuk kembali';

  @override
  String get dkLoading => 'Membaca Docker …';

  @override
  String get dkLogs => 'Log';

  @override
  String get dkLogsEmpty => 'Kontainer ini belum menulis apa pun';

  @override
  String get dkLogsFollow => 'Ikuti';

  @override
  String get dkLogsMore => 'Tampilkan lagi';

  @override
  String dkLook(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Cari Docker di $count sistem');
    return '$_temp0';
  }

  @override
  String get dkLookHint => 'Memeriksa sistem yang belum ditanya tentang Docker. Tidak ada yang diinstal atau diubah.';

  @override
  String dkManaged(String name) {
    return 'Dikelola oleh $name';
  }

  @override
  String get dkMemoryLimit => 'Batas memori';

  @override
  String get dkMounts => 'Data';

  @override
  String get dkNetworks => 'Jaringan';

  @override
  String get dkNeverStarted => 'Belum pernah dijalankan';

  @override
  String get dkNoCli => 'Docker berjalan di sini, tetapi perintah “docker” tidak ada. Aplikasi memerlukannya.';

  @override
  String get dkNone => 'Tidak ada Docker di sistem ini. Aplikasi tidak menginstalnya.';

  @override
  String get dkNotAsked => 'Pembaruan image belum diperiksa';

  @override
  String dkNoteAlso(String names) {
    return 'Compose juga mengganti atau memulai ulang: $names';
  }

  @override
  String get dkNoteData => 'Volume dan data tidak disentuh. Tidak ada yang dihapus.';

  @override
  String get dkNoteDowntime => 'Kontainer ini diganti dan sebentar tidak tersedia.';

  @override
  String dkNoteDrift(String names) {
    return 'Berubah di berkas Compose sejak terakhir dijalankan dan ikut diterapkan: $names';
  }

  @override
  String get dkNoteKeepContainer => 'Kontainer saat ini disimpan dalam keadaan berhenti agar Anda dapat kembali.';

  @override
  String get dkNoteKeepImage => 'Image saat ini disimpan agar Anda dapat kembali.';

  @override
  String get dkNoteRelease =>
      'Aplikasi tidak tahu apakah versi baru memerlukan langkah manual. Jika ragu, baca catatan rilisnya dahulu.';

  @override
  String get dkNoteRestoreData =>
      'Data tidak ikut kembali. Jika versi baru mengubah basis datanya, versi lama mungkin tidak mau berjalan. Saat itu diperlukan backup.';

  @override
  String get dkNoteRestoreSwap => 'Versi yang berjalan sekarang disimpan sehingga Anda dapat kembali.';

  @override
  String dkNoteSpace(String free) {
    return 'Hanya $free tersisa di tempat Docker menyimpan image';
  }

  @override
  String get dkNothingDeleted => 'Aplikasi tidak pernah menghapus image, volume, atau jaringan';

  @override
  String get dkNothingHere => 'Tidak ada apa-apa di sini';

  @override
  String get dkPhaseReplacing => 'Mengganti kontainer';

  @override
  String get dkPlanLoading => 'Memeriksa apa yang akan berubah …';

  @override
  String get dkPodman => 'Di sini Podman yang menjawab, bukan Docker. Aplikasi tidak mengelolanya.';

  @override
  String get dkPortInside => 'Hanya antarkontainer';

  @override
  String get dkPortLocal => 'Hanya di sistem itu sendiri';

  @override
  String get dkPortPublic => 'Terbuka ke jaringan';

  @override
  String get dkPorts => 'Port';

  @override
  String get dkPrivileged => 'Kontainer ini memiliki hak penuh atas sistem.';

  @override
  String dkProblems(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count bermasalah');
    return '$_temp0';
  }

  @override
  String get dkProject => 'Proyek Compose';

  @override
  String get dkProjectAsWhole => 'Proyek Compose diperbarui secara keseluruhan.';

  @override
  String get dkReadOnly => 'hanya baca';

  @override
  String get dkRemoveKept => 'Hapus';

  @override
  String get dkRemoveKeptHint =>
      'Anda tidak dapat lagi kembali ke versi itu dari sini. Image dan volumenya tetap di sistem.';

  @override
  String get dkRemoveKeptTitle => 'Hapus versi sebelumnya?';

  @override
  String get dkRestart => 'Mulai ulang';

  @override
  String get dkRestartHint => 'Sebentar tidak tersedia.';

  @override
  String get dkRestartPolicy => 'Kebijakan mulai ulang';

  @override
  String dkRestartTitle(String name) {
    return 'Mulai ulang $name?';
  }

  @override
  String get dkRestarting => 'Terus dimulai ulang';

  @override
  String get dkRestarts => 'Mulai ulang otomatis';

  @override
  String get dkRestore => 'Versi sebelumnya …';

  @override
  String get dkRestoreNow => 'Kembali sekarang';

  @override
  String dkRestoreTitle(String name) {
    return 'Kembali ke versi sebelumnya dari $name?';
  }

  @override
  String get dkRootless => 'Docker berjalan di sini tanpa root, untuk satu pengguna. Aplikasi tidak mengelolanya.';

  @override
  String dkRunningOf(int running, int total) {
    return '$running dari $total berjalan';
  }

  @override
  String get dkSingle => 'Kontainer mandiri';

  @override
  String get dkSocket => 'Kontainer ini dapat mengendalikan Docker, dan dengan itu seluruh sistem.';

  @override
  String get dkStartedAt => 'Dimulai';

  @override
  String get dkStarting => 'Memulai';

  @override
  String get dkStop => 'Hentikan';

  @override
  String get dkStopHint => 'Tetap mati sampai Anda menjalankannya lagi. Data tetap ada.';

  @override
  String dkStopTitle(String name) {
    return 'Hentikan $name?';
  }

  @override
  String get dkStoppedAt => 'Dihentikan';

  @override
  String dkSystems(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count sistem dengan Docker');
    return '$_temp0';
  }

  @override
  String get dkUnavailable => 'Docker tidak tersedia';

  @override
  String dkUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count tidak dapat diperiksa');
    return '$_temp0';
  }

  @override
  String get dkUnhealthy => 'Tidak sehat';

  @override
  String get dkUnused => 'Tidak dipakai';

  @override
  String get dkUpdate => 'Perbarui …';

  @override
  String get dkUpdateAvailable => 'Pembaruan tersedia';

  @override
  String dkUpdateNamed(String name) {
    return 'Perbarui $name …';
  }

  @override
  String get dkUpdateNow => 'Perbarui sekarang';

  @override
  String get dkUpdateShort => 'Baru';

  @override
  String dkUpdateTitle(String name) {
    return 'Perbarui $name?';
  }

  @override
  String get dkVolumes => 'Volume';

  @override
  String get download => 'Unduh';

  @override
  String downloadDone(String file) {
    return '$file diunduh';
  }

  @override
  String get downloadHint => 'Node mengunduh file langsung ke storage';

  @override
  String get downloadIso => 'Unduh ISO';

  @override
  String get downloadSecurityHint =>
      'Hanya HTTPS dengan verifikasi sertifikat yang digunakan. Ambil URL dan checksum dari situs resmi penerbitnya.';

  @override
  String get downloadTemplates => 'Unduh template';

  @override
  String get downloadTitle => 'Unduh ISO / template';

  @override
  String get downloadUrl => 'URL HTTPS';

  @override
  String downloadingFile(String file) {
    return 'Unduh $file';
  }

  @override
  String durationDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(days, locale: localeName, other: '$days hari');
    return '$_temp0';
  }

  @override
  String durationDaysHours(int days, int hours) {
    String _temp0 = intl.Intl.pluralLogic(days, locale: localeName, other: '$days hari $hours jam');
    return '$_temp0';
  }

  @override
  String durationHours(int hours) {
    return '$hours jam';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours jam $minutes mnt';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes mnt';
  }

  @override
  String get edit => 'Edit';

  @override
  String get editCommandTitle => 'Edit perintah';

  @override
  String get editConfiguration => 'Edit konfigurasi';

  @override
  String get editServer => 'Edit server';

  @override
  String get enabled => 'Aktif';

  @override
  String get errorApiTitle => 'Proxmox melaporkan error';

  @override
  String get errorAuthHint => 'Periksa nama pengguna, token atau kata sandi, serta izin pengguna tersebut.';

  @override
  String get errorAuthTitle => 'Login gagal';

  @override
  String get errorCertificateChangedHint =>
      'Server menunjukkan sertifikat yang berbeda dari yang disematkan. Jika Anda memperpanjangnya, tinjau dan percayai sertifikat yang baru.';

  @override
  String get errorCertificateChangedTitle => 'Sertifikat telah berubah';

  @override
  String get errorCertificateHint => 'Sertifikat server belum dipercaya. Tinjau fingerprint-nya untuk melanjutkan.';

  @override
  String get errorCertificateTitle => 'Sertifikat tidak tepercaya';

  @override
  String get errorConnectionHint =>
      'Periksa alamatnya dan pastikan perangkat ini berada di jaringan atau VPN yang sama dengan server.';

  @override
  String get errorConnectionTitle => 'Server tidak dapat dijangkau';

  @override
  String get errorMissingSecretHint =>
      'Kredensial tersimpan tidak ada di perangkat ini. Edit server dan masukkan kembali.';

  @override
  String get errorMissingSecretTitle => 'Kredensial tidak ada';

  @override
  String get errorPermissionHint =>
      'Pengguna atau token tidak memiliki izin Proxmox yang diperlukan untuk tindakan ini.';

  @override
  String get errorPermissionTitle => 'Izin ditolak';

  @override
  String get errorProtocolHint => 'Server mengirim respons yang tidak terduga. Apakah ini server Proxmox VE?';

  @override
  String get errorProtocolTitle => 'Respons tidak terduga';

  @override
  String get errorTimeoutTitle => 'Waktu koneksi habis';

  @override
  String get errorUnknownTitle => 'Terjadi kesalahan';

  @override
  String get favoriteMissing => 'Tidak ditemukan di server ini';

  @override
  String get favorites => 'Favorit';

  @override
  String get favoritesEmpty => 'Tandai instans dengan bintang agar muncul di sini.';

  @override
  String get fileName => 'Nama file';

  @override
  String get filterAll => 'Semua';

  @override
  String get filterRunning => 'Berjalan';

  @override
  String get filterStopped => 'Berhenti';

  @override
  String get firewall => 'Firewall';

  @override
  String get firewallHint => 'Terapkan aturan firewall Proxmox pada interface ini';

  @override
  String get firmware => 'Firmware';

  @override
  String get fmAccessChange => 'Ubah koneksi SSH';

  @override
  String fmAccessChanged(String name) {
    return '$name telah berubah sejak koneksi ini dipilih. Mungkin ini sistem lain dengan nomor atau nama yang sama.';
  }

  @override
  String get fmAccessDemo => 'Demo tidak punya koneksi SSH untuk sistem ini';

  @override
  String get fmAccessHint =>
      'Pilih koneksi SSH yang menuju sistem ini. Aplikasi memeriksa apakah itu benar. Anda hanya melihat dan mengubah yang diizinkan bagi pengguna yang masuk.';

  @override
  String get fmAccessNone => 'Pilih atau siapkan koneksi SSH';

  @override
  String fmAccessUnprovenBody(String address, String name) {
    return 'Koneksi berfungsi, tetapi dengan pengguna ini aplikasi tidak bisa mengetahui mesin mana ini. Jika $address bukan $name, nanti Anda mengubah file di sistem yang salah.';
  }

  @override
  String get fmAccessUnprovenDo => 'Ya, gunakan';

  @override
  String fmAccessUnprovenTitle(String name) {
    return 'Apakah ini menuju $name?';
  }

  @override
  String fmActionsFor(String name) {
    return 'Tindakan untuk $name';
  }

  @override
  String get fmAdd => 'Unggah atau buat';

  @override
  String get fmArchiveDamaged => 'Arsip rusak';

  @override
  String get fmArchiveDamagedHint => 'Isinya tidak cocok dengan checksum atau strukturnya. Tidak ada yang diekstrak.';

  @override
  String get fmArchiveDuplicate => 'muncul dua kali';

  @override
  String fmArchiveHolds(String files, String size) {
    return '$files, $size setelah diekstrak';
  }

  @override
  String get fmArchiveHostile => 'Arsip tampak berbahaya';

  @override
  String get fmArchiveHostileHint => 'Arsip ini dibuat agar membengkak sangat besar. Aplikasi tidak mengekstraknya.';

  @override
  String get fmArchiveIncompleteHint => 'Bagian akhirnya hilang. Tidak ada yang diekstrak.';

  @override
  String fmArchiveLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entri akan dilewati karena tidak aman atau tidak didukung',
    );
    return '$_temp0';
  }

  @override
  String get fmArchiveReading => 'Membaca arsip …';

  @override
  String get fmArchiveUnsafeLink => 'tautan ke luar';

  @override
  String get fmArchiveUnsafePath => 'mengarah ke luar folder';

  @override
  String get fmArchiveUnsupported => 'terenkripsi atau metode tidak dikenal';

  @override
  String get fmAscending => 'Naik';

  @override
  String get fmBroken => 'target tidak ada';

  @override
  String fmCancelTransfer(String name) {
    return 'Batalkan $name';
  }

  @override
  String get fmCancelled => 'Dibatalkan';

  @override
  String get fmChangedBody =>
      'Seseorang atau sesuatu mengubah file ini setelah Anda membukanya. Menimpa akan mengganti perubahan itu; versi di sistem disimpan sebagai cadangan. Memuat ulang membuang perubahan Anda.';

  @override
  String get fmChangedDeleted =>
      'File ini sudah tidak ada di sistem. Menyimpan akan membuatnya lagi. Setelah itu hanya pemiliknya yang boleh membukanya.';

  @override
  String get fmChangedLoad => 'Muat ulang';

  @override
  String get fmChangedOutside => 'Berkas ini diubah di sistem saat terbuka di sini.';

  @override
  String get fmChangedOverwrite => 'Tetap simpan';

  @override
  String get fmClearTransfers => 'Hapus yang selesai';

  @override
  String fmClipCopy(String host, String what) {
    return 'Salin $what dari $host';
  }

  @override
  String fmClipMove(String host, String what) {
    return 'Pindahkan $what di $host';
  }

  @override
  String get fmClipWhere => 'Buka folder tujuan, di sistem mana pun.';

  @override
  String fmCloseTab(String name) {
    return 'Tutup tab $name';
  }

  @override
  String get fmCompareTitle => 'Dari versi ini ke teks Anda';

  @override
  String get fmCompress => 'Kemas sebagai arsip';

  @override
  String get fmCompressDo => 'Kemas';

  @override
  String get fmCompressHint =>
      'Hanya pengguna yang masuk yang boleh membuka arsip, apa pun isinya. Isinya lewat ponsel ini.';

  @override
  String get fmCompressTarHint => 'mempertahankan izin dan tautan Linux';

  @override
  String get fmCompressZipHint => 'bisa dibuka di mana saja, juga di Windows';

  @override
  String get fmConfigFiles => 'Berkas konfigurasi';

  @override
  String get fmConflictFolderHint => 'Folder tidak pernah digabung atau ditimpa.';

  @override
  String get fmConflictHint =>
      'Menimpa akan menulis isi baru secara permanen ke file yang ada. Pemilik, izin, dan daftar aksesnya tetap.';

  @override
  String fmConflictLargeHint(int mib) {
    return 'Aplikasi tidak menimpa file di atas $mib MiB: koneksi yang putus bisa menyisakan file setengah jadi. Simpan keduanya, atau hapus yang lama dulu.';
  }

  @override
  String get fmConflictMoveHint =>
      'Memindahkan tidak pernah mengganti apa pun. Simpan keduanya, atau hapus dulu yang sudah ada.';

  @override
  String fmConflictTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count nama sudah ada');
    return '$_temp0';
  }

  @override
  String get fmCopyAccessBody =>
      'Aplikasi tidak bisa mengetahui apakah aslinya dilindungi daftar akses (ACL). Dengan izin yang sama, lebih banyak pengguna mungkin bisa membaca salinan daripada aslinya.';

  @override
  String get fmCopyAccessPrivate => 'Hanya pemilik';

  @override
  String get fmCopyAccessSame => 'Izin sama seperti aslinya';

  @override
  String get fmCopyAccessTitle => 'Siapa yang boleh membuka salinannya?';

  @override
  String get fmCopyHere => 'Salin ke sini';

  @override
  String fmCopyHereTo(String host) {
    return 'Salin ke $host';
  }

  @override
  String get fmCopyPath => 'Salin path';

  @override
  String get fmCopyTo => 'Salin ke …';

  @override
  String get fmCounting => 'Memeriksa isinya …';

  @override
  String get fmCriticalAdd => 'Taruh di folder sistem?';

  @override
  String get fmCriticalBody =>
      'Sistem atau proses masuk bergantung pada ini. Kesalahan dapat menghentikan layanan, membuat Anda tidak bisa masuk, atau mencegah sistem dimulai.';

  @override
  String get fmCriticalDelete => 'Sistem atau proses masuk bergantung pada ini.';

  @override
  String fmCriticalSave(String name) {
    return 'Simpan file sistem $name?';
  }

  @override
  String get fmCrossFrom => 'Dari';

  @override
  String get fmCrossHint =>
      'Semuanya lewat terenkripsi melalui ponsel ini tanpa disimpan. Ini memakai kuota data untuk unduh dan unggah. Pemilik, daftar akses, dan izin khusus tidak ikut disalin.';

  @override
  String get fmCrossMoveHint =>
      'Berkas asli tetap ada. Aplikasi tidak memindahkan antar sistem; Anda bisa menghapusnya setelah memeriksa salinannya.';

  @override
  String get fmCrossPrivate => 'Hanya pengguna yang masuk yang boleh membukanya';

  @override
  String get fmCrossPrivateHint => 'Jika tidak, salinan mendapat izin berkas asli, tanpa mengetahui daftar aksesnya.';

  @override
  String get fmCrossTitle => 'Salin ke sistem lain';

  @override
  String get fmCrossTo => 'Ke';

  @override
  String get fmCrossVerify => 'Baca ulang dan bandingkan';

  @override
  String get fmCrossVerifyHint =>
      'Membuktikan setiap berkas tiba tanpa perubahan. Memakai sekitar dua kali lipat data.';

  @override
  String get fmDeleteBody => 'Ini tidak dapat dibatalkan.';

  @override
  String fmDeleteFolderBody(String files, String folders) {
    return 'Ini menghapus $files di $folders secara permanen. Tidak dapat dibatalkan.';
  }

  @override
  String fmDeleteMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Hapus $count entri?');
    return '$_temp0';
  }

  @override
  String fmDeleteSize(String size) {
    return 'Ukuran: $size';
  }

  @override
  String fmDeleteTitle(String name) {
    return 'Hapus $name?';
  }

  @override
  String fmDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count entri dihapus');
    return '$_temp0';
  }

  @override
  String get fmDeleting => 'Menghapus …';

  @override
  String get fmDescending => 'Turun';

  @override
  String get fmDiscard => 'Buang';

  @override
  String fmDone(String size) {
    return 'Selesai, $size';
  }

  @override
  String get fmDownload => 'Unduh';

  @override
  String get fmEmpty => 'Folder ini kosong';

  @override
  String get fmEnter => 'Buka';

  @override
  String fmEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count entri');
    return '$_temp0';
  }

  @override
  String get fmErrAttributes => 'Pemilik atau izin tidak bisa dipertahankan';

  @override
  String get fmErrAttributesCopied =>
      'Semuanya sudah disalin, tetapi beberapa folder hanya dapat dibuka oleh pemiliknya.';

  @override
  String get fmErrAttributesHint => 'Pengguna yang masuk tidak boleh mengaturnya. Tidak ada yang diubah.';

  @override
  String get fmErrChanged => 'Berubah sementara itu';

  @override
  String fmErrChangedHint(String path) {
    return '$path bukan lagi yang Anda lihat. Tidak ada lagi yang diubah.';
  }

  @override
  String get fmErrCrossDevice => 'Di sistem file lain';

  @override
  String get fmErrCrossDeviceHint => 'Tidak bisa langsung dipindahkan ke sana.';

  @override
  String get fmErrDevice => 'Ponsel tidak bisa membukanya';

  @override
  String get fmErrDeviceFull => 'Ruang di ponsel habis';

  @override
  String get fmErrDeviceHint => 'Pilih tempat atau file lain.';

  @override
  String get fmErrExists => 'Sudah ada';

  @override
  String fmErrExistsHint(String name) {
    return '$name sudah ada di sana. Tidak ada yang ditimpa.';
  }

  @override
  String get fmErrFailed => 'Server menolaknya';

  @override
  String get fmErrIncomplete => 'Tidak ditransfer sepenuhnya';

  @override
  String get fmErrIncompleteHint => 'Yang diterima tidak cocok dengan aslinya. Tujuan tidak diganti.';

  @override
  String get fmErrIntoItself => 'Folder tidak bisa dimasukkan ke dirinya sendiri';

  @override
  String get fmErrLost => 'Koneksi terputus';

  @override
  String get fmErrLostHint =>
      'Tidak pasti apakah perubahan terakhir berlaku. Periksa foldernya lagi sebelum mengulanginya.';

  @override
  String get fmErrMount => 'Ada yang di-mount di sini';

  @override
  String fmErrMountHint(String path) {
    return '$path adalah sistem file lain, mungkin disk atau share. Tidak dihapus dari sini.';
  }

  @override
  String get fmErrNoSftp => 'Tidak ada akses file';

  @override
  String get fmErrNoSftpHint =>
      'Server SSH tidak menawarkan SFTP. Aplikasi tidak mengubahnya; terminal tetap berfungsi.';

  @override
  String get fmErrNoSpace => 'Ruang habis';

  @override
  String get fmErrNoSpaceHint => 'Sistem file server penuh.';

  @override
  String get fmErrNotFound => 'Sudah tidak ada';

  @override
  String fmErrNotFoundHint(String path) {
    return '$path tidak ada.';
  }

  @override
  String get fmErrPermission => 'Tidak ada izin';

  @override
  String fmErrPermissionHint(String path) {
    return 'Pengguna yang masuk tidak boleh melakukan ini pada $path.';
  }

  @override
  String get fmErrProtected => 'Bagian dari sistem';

  @override
  String fmErrProtectedHint(String path) {
    return 'Tanpa $path sistem tidak akan berfungsi. Aplikasi tidak menghapus atau memindahkannya.';
  }

  @override
  String get fmErrReadOnly => 'Sistem file hanya-baca';

  @override
  String get fmErrTooMany => 'Terlalu besar untuk ini';

  @override
  String fmErrTooManyHint(int count) {
    return 'Aplikasi menangani paling banyak $count entri sekaligus. Gunakan terminal untuk ini.';
  }

  @override
  String get fmErrUnsafe => 'Tidak bisa ditimpa dengan aman';

  @override
  String get fmErrUnsupported => 'Tidak bisa dilakukan pada ini';

  @override
  String get fmExecute => 'Jalankan';

  @override
  String get fmExternal => 'Server SSH lain';

  @override
  String get fmExtract => 'Ekstrak';

  @override
  String get fmExtractFolder => 'Nama folder baru';

  @override
  String get fmExtractHint =>
      'Ekstraksi selalu membuat folder baru dan tidak pernah menimpa apa pun. Isinya lewat ponsel ini, karena SFTP tidak dapat mengekstrak di server.';

  @override
  String get fmExtractInto => 'Folder tujuan';

  @override
  String get fmExtractKeep => 'Izin dari arsip';

  @override
  String get fmExtractKeepHint =>
      'Jika tidak, hanya pengguna yang masuk yang boleh membuka berkas. Pengguna lain tidak pernah boleh menulis.';

  @override
  String fmFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count file');
    return '$_temp0';
  }

  @override
  String fmFilesOf(String name) {
    return 'File di $name';
  }

  @override
  String get fmFind => 'Cari';

  @override
  String get fmFindSpace => 'Apa yang memakan ruang?';

  @override
  String fmFirst(String name) {
    return '$name berikutnya';
  }

  @override
  String fmFolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count folder');
    return '$_temp0';
  }

  @override
  String get fmForeverHint => 'Mengosongkan ruang. Tidak dapat dibatalkan.';

  @override
  String fmFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count hasil di dalam folder ini');
    return '$_temp0';
  }

  @override
  String fmFoundMany(int count) {
    return '$count hasil pertama. Ketik lebih banyak untuk mempersempit.';
  }

  @override
  String fmFree(String free, String size) {
    return '$free dari $size kosong';
  }

  @override
  String get fmGoTo => 'Buka path';

  @override
  String get fmGroup => 'Grup';

  @override
  String get fmGroupAclHint =>
      'Jika entri ini punya daftar akses (ACL), izin grup juga berlaku bagi pengguna dan grup di dalamnya.';

  @override
  String get fmHidden => 'File tersembunyi';

  @override
  String get fmHiddenHint => 'Nama yang diawali titik, termasuk cadangan aplikasi ini';

  @override
  String get fmHomeFolder => 'Folder pribadi';

  @override
  String get fmHomeSearch => 'Cari sistem';

  @override
  String get fmInPlaceDo => 'Tulis langsung';

  @override
  String get fmInPlaceNoBackup =>
      'Anda tidak boleh membuat file di folder ini, jadi tidak ada cadangan. Jika koneksi putus saat menulis, file mungkin tetap tidak lengkap.';

  @override
  String get fmInPlaceTitle => 'Tulis langsung ke file?';

  @override
  String fmInterrupted(String amount) {
    return 'Terhenti di $amount';
  }

  @override
  String get fmKeepBoth => 'Simpan keduanya';

  @override
  String get fmKeepEditing => 'Lanjut mengedit';

  @override
  String get fmKindFile => 'File';

  @override
  String get fmKindFolder => 'Folder';

  @override
  String get fmKindLink => 'Tautan';

  @override
  String get fmKindSpecial => 'Perangkat atau soket';

  @override
  String get fmLineNumbers => 'Nomor baris';

  @override
  String fmLinksOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tautan dilewati karena mengarah ke luar',
    );
    return '$_temp0';
  }

  @override
  String get fmLogs => 'Lihat log';

  @override
  String get fmMatchCase => 'Bedakan huruf besar';

  @override
  String fmMatchOf(int at, int count) {
    return '$at dari $count';
  }

  @override
  String get fmModified => 'Diubah';

  @override
  String fmMorePlaces(int count) {
    return 'Tempat lainnya ($count)';
  }

  @override
  String get fmMountsUnknown =>
      'Server tidak memberi tahu apakah ada disk atau share yang di-mount di dalamnya. Jika ada, isinya juga akan terhapus.';

  @override
  String get fmMove => 'Pindahkan';

  @override
  String get fmMoveByCopy =>
      'Aplikasi hanya bisa menyalinnya ke sana, lewat ponsel dan memakai data. Daftar akses dan atribut khusus tidak ikut disalin. Karena itu aslinya tetap ada. Hapus sendiri setelah Anda memeriksa salinannya.';

  @override
  String get fmMoveByCopyDo => 'Salin saja';

  @override
  String get fmMoveHere => 'Pindahkan ke sini';

  @override
  String get fmMoveTo => 'Pindahkan ke …';

  @override
  String get fmMoving => 'Memindahkan …';

  @override
  String get fmNameInvalid => 'Nama ini tidak bisa dipakai';

  @override
  String get fmNameTaken => 'Nama ini sudah ada di sini';

  @override
  String get fmNewFile => 'File teks baru';

  @override
  String get fmNewFolder => 'Folder baru';

  @override
  String get fmNewTab => 'Tab baru';

  @override
  String get fmNext => 'Berikutnya';

  @override
  String get fmNoHost => 'Host SSH ini sudah tidak ada.';

  @override
  String get fmNoTransfers => 'Tidak ada transfer';

  @override
  String get fmNoVersions => 'Aplikasi menyimpan versi sebelumnya setiap kali Anda menyimpan. Belum ada.';

  @override
  String fmNotSetUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count sistem tanpa koneksi SSH');
    return '$_temp0';
  }

  @override
  String get fmNotText => 'Ini bukan file teks. Anda dapat mengunduhnya.';

  @override
  String get fmNothingFound => 'Tidak ditemukan';

  @override
  String get fmOnePane => 'Satu jendela';

  @override
  String get fmOnlyHidden => 'Di sini hanya ada file tersembunyi. Anda dapat menampilkannya di “Tampilan”.';

  @override
  String get fmOpenFolder => 'Buka';

  @override
  String get fmOpenInTab => 'Buka di tab baru';

  @override
  String get fmOpenText => 'Buka sebagai teks';

  @override
  String get fmOtherServerOpen => 'Ya, buka';

  @override
  String fmOtherServerUnproven(String server, String address, String name) {
    return 'Aplikasi sedang tidak terhubung ke $server, jadi tidak dapat memeriksanya. Apakah $address masih $name? Jika tidak, kamu akan mengubah file di sistem yang salah.';
  }

  @override
  String get fmOthers => 'Lainnya';

  @override
  String fmOverwrite(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Timpa $count file');
    return '$_temp0';
  }

  @override
  String fmOverwriteTitle(String name) {
    return 'Timpa $name?';
  }

  @override
  String get fmOwner => 'Pemilik';

  @override
  String get fmOwnerChange => 'Ubah pemilik';

  @override
  String get fmOwnerFolder => 'Hanya foldernya yang berubah, bukan isinya.';

  @override
  String fmOwnerOf(String name) {
    return 'Pemilik $name';
  }

  @override
  String get fmOwnerSpecialBits => 'Program dengan hak khusus (setuid, capabilities) akan kehilangan hak tersebut.';

  @override
  String get fmOwnerUnknown => 'Nama itu tidak ada di sini. Nomor juga bisa.';

  @override
  String get fmPartEnd => 'Akhir berkas';

  @override
  String fmPartHint(String size) {
    return 'Berkas di atas $size ditampilkan per bagian dan tidak dapat diedit di sini.';
  }

  @override
  String fmPartOf(String from, String to, String size) {
    return '$from sampai $to dari $size';
  }

  @override
  String get fmPartStart => 'Awal berkas';

  @override
  String get fmPath => 'Path';

  @override
  String get fmPathInvalid => 'Jalur diawali dengan /';

  @override
  String fmPause(String name) {
    return 'Jeda $name';
  }

  @override
  String get fmPauseAll => 'Jeda semua';

  @override
  String fmPaused(String amount) {
    return 'Dijeda pada $amount';
  }

  @override
  String get fmPermissions => 'Izin';

  @override
  String get fmPermissionsChange => 'Ubah izin';

  @override
  String fmPermissionsOf(String name) {
    return 'Izin $name';
  }

  @override
  String get fmPictureFailed => 'Gambar ini tidak dapat ditampilkan. Anda bisa mengunduhnya.';

  @override
  String fmPictureTooLarge(String size) {
    return 'Gambar di atas $size tidak ditampilkan di sini. Anda bisa mengunduhnya.';
  }

  @override
  String get fmPin => 'Sematkan';

  @override
  String get fmPlaceAdd => 'Tambah folder';

  @override
  String get fmPlaceDocker => 'Data Docker';

  @override
  String fmPlaceEdit(String name) {
    return 'Edit $name';
  }

  @override
  String get fmPlaceEtc => 'Konfigurasi sistem';

  @override
  String get fmPlaceLog => 'Log sistem';

  @override
  String get fmPlaceMnt => 'Penyimpanan terpasang';

  @override
  String get fmPlaceName => 'Nama (opsional)';

  @override
  String get fmPlaceNas => 'Berbagi NAS';

  @override
  String get fmPlaceOpt => 'Perangkat lunak tambahan';

  @override
  String get fmPlacePve => 'Konfigurasi Proxmox';

  @override
  String fmPlaceRemove(String name) {
    return 'Hapus $name';
  }

  @override
  String get fmPlaceRoot => 'Seluruh sistem berkas';

  @override
  String get fmPlaceSrv => 'Data layanan';

  @override
  String get fmPlaceUsers => 'Folder pengguna';

  @override
  String get fmPlaceVz => 'Penyimpanan lokal Proxmox';

  @override
  String get fmPlaces => 'Akses cepat';

  @override
  String get fmPlacesEdit => 'Edit akses cepat';

  @override
  String get fmPlacesHint => 'Folder penting lainnya muncul di sini setelah aplikasi terhubung dan menemukannya.';

  @override
  String get fmPlacesOn => 'Sistem';

  @override
  String fmPlacesOwn(String host) {
    return 'Folder Anda di $host';
  }

  @override
  String get fmPlacesOwnEmpty =>
      'Tambahkan folder yang sering Anda perlukan. Bintang di dalam folder melakukan hal yang sama.';

  @override
  String get fmPrevious => 'Sebelumnya';

  @override
  String fmProgressOf(int done, int total) {
    return '$done dari $total';
  }

  @override
  String get fmRead => 'Baca';

  @override
  String get fmRecent => 'Terakhir dibuka';

  @override
  String get fmRecentClear => 'Hapus riwayat';

  @override
  String get fmRecentCleared => 'Riwayat dihapus';

  @override
  String get fmRecentEmpty =>
      'File teks yang Anda buka muncul di sini. Hanya lokasi dan waktunya yang disimpan, hanya di ponsel ini.';

  @override
  String get fmRecentKeep => 'Ingat file yang dibuka';

  @override
  String get fmRecentOff => 'Riwayat nonaktif. Aplikasi tidak mengingat file yang Anda buka.';

  @override
  String get fmRecentOptions => 'Opsi riwayat';

  @override
  String get fmRecentRemove => 'Hapus dari riwayat';

  @override
  String get fmReconnecting => 'Koneksi terputus, mencoba lagi …';

  @override
  String get fmRedo => 'Ulangi';

  @override
  String fmRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count entri tidak aman dilewati');
    return '$_temp0';
  }

  @override
  String get fmRename => 'Ganti nama';

  @override
  String fmRenameTitle(String name) {
    return 'Ganti nama $name';
  }

  @override
  String get fmReplace => 'Ganti';

  @override
  String get fmReplaceAll => 'Ganti semua';

  @override
  String get fmReplaceWith => 'Ganti dengan';

  @override
  String get fmResumeAll => 'Lanjutkan semua';

  @override
  String fmRetryTransfer(String name) {
    return 'Transfer $name lagi';
  }

  @override
  String get fmReview => 'Perubahan Anda';

  @override
  String fmReviewCount(int added, int removed) {
    return 'Baris ditambah: $added, dihapus: $removed';
  }

  @override
  String get fmReviewFirst => 'Tampilkan perubahan sebelum menyimpan';

  @override
  String get fmReviewNone => 'Tidak ada perbedaan';

  @override
  String get fmReviewRough => 'Berkas terlalu berbeda untuk dibandingkan baris demi baris.';

  @override
  String get fmReviewShow => 'Tampilkan perubahan';

  @override
  String get fmRootHint => 'Anda bekerja di sini dengan hak root';

  @override
  String get fmSaveUnknown =>
      'Koneksi terputus. Tidak pasti apakah file tersimpan. Teks Anda masih di sini; simpan lagi untuk memastikan.';

  @override
  String get fmSaved => 'Disimpan. Versi sebelumnya dipertahankan.';

  @override
  String get fmSavedNoBackup => 'Disimpan, tanpa cadangan';

  @override
  String get fmSearch => 'Cari';

  @override
  String get fmSearchBelow => 'Cari juga di subfolder';

  @override
  String get fmSearchHint => 'Nama';

  @override
  String get fmSelectAll => 'Pilih semua';

  @override
  String fmSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count dipilih');
    return '$_temp0';
  }

  @override
  String get fmSetUp => 'Siapkan';

  @override
  String get fmShowFolder => 'Buka folder';

  @override
  String get fmShowPicture => 'Tampilkan gambar';

  @override
  String get fmShowRights => 'Tampilkan izin dan pemilik';

  @override
  String get fmSkip => 'Lewati';

  @override
  String get fmSkipDenied => 'tanpa izin';

  @override
  String get fmSkipMount => 'disk lain';

  @override
  String get fmSkipNetwork => 'berbagi jaringan';

  @override
  String get fmSkipVirtual => 'virtual, tidak memakan ruang';

  @override
  String fmSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count file khusus dilewati');
    return '$_temp0';
  }

  @override
  String get fmSourceChanged => 'file asli berubah sementara itu';

  @override
  String get fmSpace => 'Analisis ruang';

  @override
  String get fmSpaceCut => 'Terlalu banyak entri: hanya sebagian yang dihitung. Mulailah dari subfolder.';

  @override
  String get fmSpaceDirect => 'Berkas langsung di sini';

  @override
  String get fmSpaceFolders => 'Folder menurut ukuran';

  @override
  String get fmSpaceLargestFiles => 'Berkas terbesar';

  @override
  String get fmSpaceLargestFolders => 'Folder terbesar';

  @override
  String get fmSpaceMountsUnknown =>
      'Server tidak memberi tahu apa yang dipasang. Berbagi dan disk lain mungkin ikut terhitung.';

  @override
  String get fmSpaceNote =>
      'Yang dihitung adalah ukuran berkas menurut SFTP. Berkas berlubang, seperti disk VM, tampak lebih besar dari ruang yang dipakai, dan hard link dihitung setiap kali. Tidak ada yang diubah atau dihapus.';

  @override
  String get fmSpacePartly => 'sebagian';

  @override
  String get fmSpaceSkipped => 'Tidak dihitung';

  @override
  String fmSpaceSoFar(String files, String size) {
    return 'Sejauh ini $files, $size';
  }

  @override
  String get fmSpaceUpTo => 'Naik satu tingkat';

  @override
  String fmSpaceUsedBy(String path, String size) {
    return '$size di $path';
  }

  @override
  String get fmSpaceVirtual => 'Folder ini berasal dari kernel dan tidak memakan ruang.';

  @override
  String get fmStateConnected => 'terhubung';

  @override
  String get fmStateOff => 'mati';

  @override
  String fmStorageMounted(String path) {
    return 'Berada di penyimpanan terpasang $path. Sistem lain mungkin juga memakainya.';
  }

  @override
  String fmStorageShared(String path) {
    return 'Berada di penyimpanan jaringan $path. Perubahan terlihat oleh semua yang memakainya.';
  }

  @override
  String fmSwitchServer(String name) {
    return 'Beralih ke $name';
  }

  @override
  String get fmSwitchServerBody =>
      'Sistem ini milik server Proxmox lain. Beralih akan menutup folder terbuka, transfer, dan sesi terminal.';

  @override
  String fmSwitchServerTitle(String name) {
    return 'Beralih ke $name?';
  }

  @override
  String get fmSystemsUnknown => 'Sistem muncul di sini setelah aplikasi pernah terhubung ke server ini.';

  @override
  String fmTabCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count tab');
    return '$_temp0';
  }

  @override
  String fmTabOf(String folder, String host) {
    return '$folder di $host';
  }

  @override
  String get fmTabs => 'Folder terbuka';

  @override
  String get fmTarget => 'Menunjuk ke';

  @override
  String get fmTerminalHere => 'Terminal di folder ini';

  @override
  String get fmTerminalHereNot =>
      'Nama folder ini tidak aman untuk perintah. Buka terminal dan masuk ke sana secara manual.';

  @override
  String fmTerminalOf(String name) {
    return 'Terminal $name';
  }

  @override
  String fmTimeLeft(String time) {
    return 'sisa $time';
  }

  @override
  String get fmTitle => 'File';

  @override
  String get fmToTrash => 'Pindahkan ke tempat sampah';

  @override
  String get fmToTrashHint => 'Bisa dipulihkan. Tetap memakan ruang sampai tempat sampah dikosongkan.';

  @override
  String fmTooLargeToSave(String size) {
    return 'Hanya file hingga $size yang bisa diedit di sini';
  }

  @override
  String get fmTransfers => 'Transfer';

  @override
  String fmTransfersDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count transfer selesai');
    return '$_temp0';
  }

  @override
  String fmTransfersFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count gagal');
    return '$_temp0';
  }

  @override
  String get fmTransfersHint =>
      'Biarkan aplikasi terbuka selama transfer. Yang terputus bisa dilanjutkan nanti, juga setelah dimulai ulang.';

  @override
  String get fmTransfersOk => 'Tanpa kesalahan';

  @override
  String fmTransfersOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count transfer belum selesai');
    return '$_temp0';
  }

  @override
  String get fmTrash => 'Tempat sampah';

  @override
  String fmTrashAbout(String host) {
    return 'Tempat sampah pengguna yang masuk di $host, dipakai bersama desktop bila ada. Tidak ada yang dihapus dengan sendirinya.';
  }

  @override
  String get fmTrashEmpty => 'Tempat sampah kosong';

  @override
  String get fmTrashEmptyDo => 'Kosongkan tempat sampah';

  @override
  String get fmTrashEmptyTitle => 'Kosongkan tempat sampah?';

  @override
  String fmTrashFrom(String folder) {
    return 'dari $folder';
  }

  @override
  String get fmTrashNoTitle => 'Tempat sampah tidak tersedia di sini';

  @override
  String get fmTrashNotPrivate =>
      'Aplikasi tidak dapat menyimpan tempat sampah yang aman dari pengguna lain di sana. Anda hanya bisa menghapus permanen.';

  @override
  String get fmTrashOtherDisk =>
      'Ini berada di berbagi jaringan atau sistem berkas tanpa tempat sampah sendiri. Memindahkannya berarti menyalin semuanya. Anda hanya bisa menghapus permanen.';

  @override
  String get fmTrashPurgeBody => 'Ini menghapus permanen dan tidak dapat dibatalkan.';

  @override
  String get fmTrashRestore => 'Pulihkan';

  @override
  String fmTrashRestored(String folder, String name) {
    return '$name kembali di $folder';
  }

  @override
  String fmTrashStays(int count) {
    return 'Tetap ada, tidak dapat dihapus dari sini: $count';
  }

  @override
  String fmTrashed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entri dipindahkan ke tempat sampah',
    );
    return '$_temp0';
  }

  @override
  String get fmTwoPanes => 'Dua jendela';

  @override
  String get fmType => 'Jenis';

  @override
  String get fmUndo => 'Urungkan';

  @override
  String fmUnfit(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n nama tidak bisa dipakai di sana dan dilewati',
    );
    return '$_temp0';
  }

  @override
  String get fmUnpin => 'Lepas sematan';

  @override
  String get fmUnreadableName =>
      'Aplikasi tidak bisa menampilkan nama ini dengan tepat. Demi keamanan, tidak ada yang diubah di sini; gunakan terminal.';

  @override
  String get fmUnsaved => 'Belum disimpan';

  @override
  String get fmUnsavedBody => 'Perubahan Anda pada file ini belum disimpan.';

  @override
  String get fmUnsavedTitle => 'Buang perubahan?';

  @override
  String get fmUpload => 'Unggah dari ponsel';

  @override
  String get fmVerified => 'diperiksa';

  @override
  String get fmVerifyUploads => 'Baca ulang unggahan';

  @override
  String get fmVerifyUploadsHint => 'Membandingkan yang sampai dengan file. Memakai data sebanyak itu lagi.';

  @override
  String fmVerifying(String amount) {
    return 'Memeriksa $amount';
  }

  @override
  String get fmVersionLoad => 'Muat ke editor';

  @override
  String get fmVersionLoaded => 'Dimuat ke editor. Simpan untuk memakainya.';

  @override
  String get fmVersions => 'Versi sebelumnya';

  @override
  String get fmVersionsHint =>
      'Tersimpan sebagai file tersembunyi di samping aslinya dan hanya bisa dibaca pemiliknya. Aplikasi tidak pernah menghapusnya sendiri.';

  @override
  String fmVersionsOf(String name) {
    return 'Versi sebelumnya dari $name';
  }

  @override
  String get fmView => 'Tampilan';

  @override
  String get fmWaiting => 'Menunggu';

  @override
  String fmWaitingAt(int n) {
    return 'Menunggu, urutan $n';
  }

  @override
  String get fmWorldWritable => 'Setiap pengguna sistem dapat mengubahnya.';

  @override
  String get fmWrapLines => 'Bungkus baris panjang';

  @override
  String get fmWrite => 'Tulis';

  @override
  String get forget => 'Lupakan';

  @override
  String get forgetCertificateBody => 'Pada koneksi berikutnya, Anda akan diminta meninjau sertifikatnya lagi.';

  @override
  String get forgetCertificateTitle => 'Lupakan sertifikat?';

  @override
  String fragmentation(String value) {
    return 'Fragmentasi $value';
  }

  @override
  String freeOf(String free, String total) {
    return '$free kosong dari $total';
  }

  @override
  String freeRam(String free) {
    return 'RAM kosong $free';
  }

  @override
  String get fromUrlTab => 'Dari URL';

  @override
  String get fullClone => 'Penuh';

  @override
  String get fullCloneHint => 'Salinan mandiri dari semua disk; membutuhkan ruang disk penuh.';

  @override
  String get gatewayOptional => 'Gateway (opsional)';

  @override
  String get general => 'Umum';

  @override
  String growDisk(String disk) {
    return 'Perbesar $disk';
  }

  @override
  String get growDiskAction => 'Perbesar disk';

  @override
  String get guestAgent => 'QEMU guest agent';

  @override
  String get guestAgentHint => 'Aktifkan jika Anda menginstal qemu-guest-agent di VM';

  @override
  String guestDeleted(String name) {
    return '$name dihapus';
  }

  @override
  String get guideHint =>
      'Aplikasi hanya mengetikkan perintahnya. Anda sendiri yang mengirimnya dengan Enter dan menjawab pertanyaan yang muncul.';

  @override
  String get guideInsert => 'Sisipkan';

  @override
  String get guideNext => 'Langkah berikutnya';

  @override
  String get guidePrevious => 'Langkah sebelumnya';

  @override
  String get hapticsHint => 'Getaran singkat saat ada tindakan dan konfirmasi';

  @override
  String get hapticsTitle => 'Respons getar';

  @override
  String get hardware => 'Hardware';

  @override
  String get healthCritical => 'Kritis';

  @override
  String get healthGood => 'Baik';

  @override
  String get healthUnknown => 'Tidak diketahui';

  @override
  String get healthWarning => 'Peringatan';

  @override
  String get healthy => 'Sehat';

  @override
  String get hidePassword => 'Sembunyikan';

  @override
  String get historyAverage => 'Rata-rata';

  @override
  String historyClusterSource(String step) {
    return 'Data RRD Proxmox dari semua node yang online, dirata-ratakan per $step.';
  }

  @override
  String get historyCpu => 'Penggunaan CPU';

  @override
  String get historyDay => 'Hari';

  @override
  String get historyHour => 'Jam';

  @override
  String get historyIn => 'Masuk';

  @override
  String get historyLatest => 'Terbaru';

  @override
  String get historyMemory => 'Penggunaan memori';

  @override
  String historyMemoryOf(String used, String total) {
    return '$used dari $total';
  }

  @override
  String get historyMonth => 'Bulan';

  @override
  String get historyNetwork => 'Lalu lintas jaringan';

  @override
  String get historyNoData => 'Proxmox belum memiliki data untuk periode ini.';

  @override
  String get historyOpen => 'Buka riwayat';

  @override
  String get historyOut => 'Keluar';

  @override
  String get historyPeak => 'Puncak';

  @override
  String historySource(String node, String step) {
    return 'Data RRD Proxmox dari $node, dirata-ratakan per $step.';
  }

  @override
  String get historyTitle => 'Riwayat';

  @override
  String get historyWeek => 'Minggu';

  @override
  String get historyYear => 'Tahun';

  @override
  String get hostname => 'Hostname';

  @override
  String get hostnameHint => 'mis. web-01';

  @override
  String get ifaceBond => 'Bond';

  @override
  String get ifaceBridge => 'Bridge';

  @override
  String get ifaceBridgeVlanAware => 'Bridge, VLAN-aware';

  @override
  String ifaceGateway(String address) {
    return 'gateway $address';
  }

  @override
  String get ifaceInactive => 'Tidak aktif';

  @override
  String ifaceOn(String device) {
    return 'di $device';
  }

  @override
  String get ifacePending => 'Tertunda';

  @override
  String get ifacePort => 'Port jaringan';

  @override
  String ifacePorts(String ports) {
    return 'port $ports';
  }

  @override
  String get ifaceThisApp => 'Aplikasi ini';

  @override
  String ifaceVlan(String id) {
    return 'VLAN $id';
  }

  @override
  String get inactive => 'Tidak aktif';

  @override
  String get includeRam => 'Sertakan RAM';

  @override
  String get includeRamHint => 'Menyimpan kondisi yang sedang berjalan; lebih lama dan membutuhkan ruang untuk isi RAM';

  @override
  String get increase => 'Tambah';

  @override
  String get instance => 'Instans';

  @override
  String instanceNotFound(int vmid) {
    return 'Instans $vmid tidak ditemukan';
  }

  @override
  String get instances => 'Instans';

  @override
  String interfaceRemoved(String key) {
    return '$key dihapus';
  }

  @override
  String interfaceSaved(String key) {
    return '$key disimpan';
  }

  @override
  String get invalidNumber => 'Angka tidak valid';

  @override
  String ioWait(String value) {
    return 'IO wait $value';
  }

  @override
  String get ipAddressCidr => 'Alamat/prefiks';

  @override
  String ipNone(String family) {
    return 'tanpa $family';
  }

  @override
  String get ipOff => 'Nonaktif';

  @override
  String get ipStatic => 'Statis';

  @override
  String get isoImage => 'Image ISO';

  @override
  String get jobRunNotFound => 'Eksekusi tidak ditemukan';

  @override
  String get jobRunUnknown => 'Tidak dapat dipastikan';

  @override
  String get jobRunUnknownHint =>
      'Eksekusi terakhir hanya ditampilkan jika dapat dikaitkan dengan job ini tanpa keraguan (jadwal harian atau mingguan).';

  @override
  String get keepDaily => 'Harian';

  @override
  String get keepHourly => 'Per jam';

  @override
  String get keepLast => 'Terakhir';

  @override
  String get keepMonthly => 'Bulanan';

  @override
  String get keepSecretHint => 'Biarkan kosong untuk mempertahankan nilai yang tersimpan';

  @override
  String get keepWeekly => 'Mingguan';

  @override
  String get keepYearly => 'Tahunan';

  @override
  String get languageSystem => 'Bahasa sistem';

  @override
  String get languageTitle => 'Bahasa';

  @override
  String lastBackupAt(String time) {
    return 'Backup terakhir: $time';
  }

  @override
  String get legalese => '© Kontributor GATGET · Apache License 2.0';

  @override
  String get licenses => 'Lisensi open source';

  @override
  String get linkedClone => 'Tertaut';

  @override
  String get linkedCloneHint => 'Berbagi disk dengan template; cepat dan kecil, tetapi template-nya harus tetap ada.';

  @override
  String get linkedCloneOnlyTemplates => 'Kloning tertaut hanya bisa dibuat dari template.';

  @override
  String get load => 'Beban';

  @override
  String loadAverage(String values) {
    return 'Beban $values';
  }

  @override
  String get loadFailed => 'Tidak dapat memuat data dari server.';

  @override
  String get lockAfterTitle => 'Kunci setelah';

  @override
  String get lockFailed => 'Kunci belum terbuka. Coba lagi.';

  @override
  String get lockImmediately => 'Segera';

  @override
  String get lockReason => 'Buka kunci GATGET Node';

  @override
  String get lockReasonDisable => 'Konfirmasi untuk menonaktifkan kunci aplikasi';

  @override
  String get lockReasonEnable => 'Konfirmasi untuk mengaktifkan kunci aplikasi';

  @override
  String get lockSubtitle => 'Buka kunci dengan sidik jari, wajah, atau PIN perangkat.';

  @override
  String get lockTitle => 'GATGET Node terkunci';

  @override
  String get lockUnlock => 'Buka kunci';

  @override
  String locked(String lock) {
    return 'Terkunci: $lock';
  }

  @override
  String lockedAs(String lock) {
    return 'terkunci: $lock';
  }

  @override
  String get login => 'Login';

  @override
  String loginTitle(String name) {
    return 'Login ke $name';
  }

  @override
  String get lxcNetLiveHint => 'Perubahan jaringan pada container yang sedang berjalan langsung berlaku.';

  @override
  String get lxcSnapshotHint =>
      'Snapshot container membutuhkan storage yang mendukung snapshot (mis. ZFS, LVM-thin, Ceph). Snapshot tidak menggantikan backup.';

  @override
  String get machine => 'Jenis mesin';

  @override
  String get manageServers => 'Kelola server';

  @override
  String get memory => 'Memori';

  @override
  String minutesLong(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count menit');
    return '$_temp0';
  }

  @override
  String missingPrivilege(String privilege) {
    return 'Akun Anda tidak memiliki izin $privilege.';
  }

  @override
  String mntAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count sistem perlu perawatan');
    return '$_temp0';
  }

  @override
  String get mntAvailable => 'Pembaruan tersedia';

  @override
  String get mntBackupChecking => 'Mencari backup terakhir …';

  @override
  String get mntBackupFirst => 'Backup dahulu';

  @override
  String get mntBackupLastFailed => 'Backup terakhir gagal.';

  @override
  String get mntBackupNone => 'Backup tidak ditemukan.';

  @override
  String mntBackupOld(String when) {
    return 'Backup terakhir: $when – sudah agak lama';
  }

  @override
  String mntBackupRecent(String when) {
    return 'Backup terakhir: $when';
  }

  @override
  String get mntBackupSpace => 'Storage backup mulai penuh. Backup berikutnya mungkin tidak muat.';

  @override
  String get mntBackupUnknown => 'Status backup tidak dapat dibaca.';

  @override
  String get mntBrokenBlock => 'Instalasi sebelumnya belum selesai. Selesaikan dahulu.';

  @override
  String get mntBrokenPackages => 'Paket belum terinstal sepenuhnya';

  @override
  String get mntBrokenPackagesHint =>
      'Beberapa paket baru terinstal sebagian atau belum dikonfigurasi. Ini harus diperbaiki sebelum pembaruan berikutnya.';

  @override
  String mntBusy(String program) {
    return 'Manajer paket sedang digunakan ($program). Aplikasi menunggu sampai selesai dan tidak pernah menghapus lock-nya.';
  }

  @override
  String get mntCertAutoHint =>
      'Proxmox biasanya memperpanjang sertifikat ini sendiri. Jika itu tidak terjadi, periksa daftar tugas node.';

  @override
  String get mntCertCustomHint =>
      'Ini sertifikat Anda sendiri. Perpanjang dengan cara yang sama seperti saat memasangnya (misalnya ACME); setelah itu aplikasi ini akan meminta Anda mengonfirmasi sertifikat yang baru.';

  @override
  String mntCertExpired(String date) {
    return 'Kedaluwarsa pada $date';
  }

  @override
  String get mntCertUnknown => 'Masa berlaku tidak diketahui';

  @override
  String mntCertValid(String date) {
    return 'Berlaku hingga $date';
  }

  @override
  String get mntCertificate => 'Sertifikat antarmuka web';

  @override
  String get mntCertificates => 'Sertifikat node';

  @override
  String get mntCertificatesHint => 'Lihat sampai kapan berlaku';

  @override
  String get mntCertificatesIntro =>
      'Proxmox memperbarui sertifikatnya sendiri tepat waktu. Kamu hanya perlu bertindak jika ada yang hampir kedaluwarsa.';

  @override
  String get mntCertificatesTrusted => 'Sidik jari yang diterima aplikasi ini';

  @override
  String get mntChangelog => 'Lihat changelog';

  @override
  String get mntChangelogUnavailable => 'Changelog tidak tersedia untuk paket ini.';

  @override
  String get mntCheck => 'Periksa pembaruan';

  @override
  String get mntCheckAgain => 'Periksa lagi';

  @override
  String mntCheckAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Periksa $count sistem');
    return '$_temp0';
  }

  @override
  String get mntCheckFailed => 'Pemeriksaan terakhir gagal';

  @override
  String get mntCheckFailedHint => 'Periksa lagi untuk melihat penyebabnya.';

  @override
  String mntCheckedAt(String when) {
    return 'Diperiksa: $when';
  }

  @override
  String get mntChecking => 'Memeriksa pembaruan …';

  @override
  String mntCheckingAll(int done, int total) {
    return '$done dari $total sudah diperiksa';
  }

  @override
  String mntChecksBlocked(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count hal menghalangi upgrade');
    return '$_temp0';
  }

  @override
  String mntChecksOk(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count pemeriksaan lolos');
    return '$_temp0';
  }

  @override
  String get mntChecksPassed => 'Semua pemeriksaan lolos';

  @override
  String mntChecksWarnings(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count hal perlu diperhatikan');
    return '$_temp0';
  }

  @override
  String get mntCkBackports => 'Backports aktif';

  @override
  String get mntCkBackportsHint => 'Paket dari backports dapat mengganggu. Nonaktifkan sumber ini untuk upgrade.';

  @override
  String get mntCkBackup => 'Backup dalam 24 jam terakhir';

  @override
  String get mntCkBackupHint => 'Tanpa backup terbaru yang berhasil, tidak ada jalan untuk kembali.';

  @override
  String get mntCkBootSpace => 'Ruang kosong di /boot';

  @override
  String get mntCkBusy => 'Manajer paket sedang digunakan';

  @override
  String get mntCkContainer => 'Proxmox dapat menjalankan rilis baru ini sebagai container';

  @override
  String mntCkContainerBad(String version) {
    return 'pve-container $version di node Anda belum mengenal rilis ini. Container mungkin tidak bisa berjalan setelahnya. Perbarui node terlebih dahulu.';
  }

  @override
  String get mntCkContainerUnknown =>
      'Versi pve-container tidak dapat dibaca. Pastikan node sudah menggunakan versi terbaru.';

  @override
  String get mntCkExcluded => 'Data di luar backup';

  @override
  String get mntCkExcludedHint =>
      'Volume ini tidak termasuk dalam backup mana pun. Simpan data penting di dalamnya secara terpisah.';

  @override
  String mntCkFailedUnits(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count layanan gagal');
    return '$_temp0';
  }

  @override
  String mntCkForeign(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count paket tanpa sumber');
    return '$_temp0';
  }

  @override
  String get mntCkForeignHint => 'Diinstal secara manual atau sisa dari sebelumnya. Paket ini tidak ikut di-upgrade.';

  @override
  String mntCkHeld(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count paket ditahan');
    return '$_temp0';
  }

  @override
  String get mntCkHeldHint => 'Paket yang ditahan tetap di versi lama dan dapat menghambat upgrade.';

  @override
  String get mntCkNesting => 'Opsi container “Nesting”';

  @override
  String get mntCkNestingHint =>
      'Rilis yang lebih baru membutuhkan “Nesting” di container unprivileged; tanpa itu, beberapa layanan tidak berjalan. Aktifkan di opsi container.';

  @override
  String get mntCkNoBroken => 'Tidak ada paket yang belum lengkap';

  @override
  String get mntCkNoHeld => 'Tidak ada paket yang ditahan';

  @override
  String get mntCkNoThirdParty => 'Tidak ada sumber pihak ketiga';

  @override
  String get mntCkNotVerified => 'Backup belum diverifikasi';

  @override
  String get mntCkNotVerifiedHint =>
      'Hanya Proxmox Backup Server yang dapat memverifikasi arsip. Uji coba pemulihan memberi kepastian.';

  @override
  String mntCkPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count pembaruan biasa belum diinstal');
    return '$_temp0';
  }

  @override
  String get mntCkPendingHint => 'Instal pembaruan biasa terlebih dahulu.';

  @override
  String get mntCkRebootHint => 'Mulai ulang sistem sebelum upgrade.';

  @override
  String get mntCkRoot => 'Hak akses root';

  @override
  String get mntCkServices => 'Program dengan langkah upgrade tersendiri';

  @override
  String get mntCkServicesHint => 'Database dan runtime sering berganti versi mayor. Baca dahulu catatan upgrade-nya.';

  @override
  String get mntCkSources => 'Sumber paket distribusi';

  @override
  String mntCkSourcesMixed(String names) {
    return 'Sumber dari rilis lain masih aktif: $names';
  }

  @override
  String get mntCkSourcesNone => 'Tidak ada sumber paket distribusi yang aktif.';

  @override
  String get mntCkSpace => 'Ruang disk kosong';

  @override
  String get mntCkSpaceUnknown => 'Tidak dapat ditentukan.';

  @override
  String mntCkSpaceValue(String free, String needed) {
    return '$free kosong, disarankan $needed';
  }

  @override
  String get mntCkSystem => 'Versi awal yang didukung';

  @override
  String get mntCkSystemBad => 'Sistem ini tidak lagi menjalankan rilis yang menjadi titik awal upgrade ini.';

  @override
  String mntCkThirdParty(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count sumber pihak ketiga');
    return '$_temp0';
  }

  @override
  String get mntCkThirdPartyHint =>
      'Cari tahu apakah sumber tersebut sudah menyediakan paket untuk rilis baru. Jika belum, nonaktifkan sebelum upgrade.';

  @override
  String get mntCkUpToDate => 'Semua pembaruan biasa sudah terinstal';

  @override
  String get mntCkVerified => 'Backup terverifikasi';

  @override
  String get mntCkVerifyFailed => 'Verifikasi backup gagal';

  @override
  String get mntConsoleOnlyHint =>
      'Di sistem ini, hanya pengelola paket sendiri yang menampilkan semua perubahan, termasuk paket yang dihapus dan kunci tanda tangan baru. Anda mengonfirmasinya di konsol:';

  @override
  String get mntConsoleOnlyTitle => 'Instal di konsol';

  @override
  String mntConsoleTab(String name) {
    return 'Upgrade $name';
  }

  @override
  String get mntDetails => 'Detail';

  @override
  String mntDownloadSize(String size) {
    return 'Unduhan $size';
  }

  @override
  String mntDuration(String duration) {
    return 'Durasi: $duration';
  }

  @override
  String get mntFailInterruptedBefore => 'Instalasi sebelumnya terputus dan harus diselesaikan terlebih dahulu.';

  @override
  String get mntFailLocked =>
      'Manajer paket sedang dipakai program lain saat itu. Coba lagi setelah program itu selesai.';

  @override
  String get mntFailNetwork => 'Paket tidak dapat diunduh. Periksa jaringan dan sumber paket sistem.';

  @override
  String get mntFailNoSpace => 'Disk penuh. Kosongkan sebagian ruang, lalu periksa lagi.';

  @override
  String get mntFailPackage => 'Ada paket yang tidak dapat diinstal. Output menunjukkan paket yang mana.';

  @override
  String get mntFilterAll => 'Semua';

  @override
  String get mntFilterEmpty => 'Tidak ada sistem yang cocok.';

  @override
  String get mntFilterKind => 'Filter menurut jenis';

  @override
  String get mntFilterOutdated => 'Rilis lama';

  @override
  String get mntFilterProblems => 'Masalah';

  @override
  String get mntFilterRestart => 'Mulai ulang';

  @override
  String get mntFilterUpdates => 'Pembaruan';

  @override
  String mntFreeSpaceOn(String mount) {
    return 'Ruang kosong di $mount';
  }

  @override
  String get mntGiveUp => 'Berhenti memeriksa';

  @override
  String get mntGiveUpHint =>
      'Ini tidak mengubah apa pun di sistem: instalasi yang masih berjalan tetap berlanjut. Gunakan jika sistem telah dipulihkan, diganti, atau dihapus.';

  @override
  String get mntGiveUpTitle => 'Berhenti memeriksa hasilnya?';

  @override
  String get mntGuided => 'Perbarui beberapa secara berurutan';

  @override
  String get mntGuidedContinue => 'Tetap lanjutkan';

  @override
  String get mntGuidedDone => 'Semua sistem selesai';

  @override
  String get mntGuidedDoneHint =>
      'Mulai ulang tidak pernah dilakukan secara otomatis. Ringkasan menunjukkan sistem mana yang memerlukannya.';

  @override
  String get mntGuidedFinish => 'Selesai';

  @override
  String get mntGuidedHint =>
      'Aplikasi menangani sistem satu per satu. Anda mengonfirmasi setiap instalasi; jika ada yang gagal, aplikasi berhenti di situ.';

  @override
  String mntGuidedInstall(String name) {
    return 'Periksa dan perbarui $name';
  }

  @override
  String mntGuidedNext(String name) {
    return 'Lanjut ke $name';
  }

  @override
  String get mntGuidedSkip => 'Lewati';

  @override
  String get mntGuidedSkipped => 'Dilewati';

  @override
  String mntGuidedStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Mulai dengan $count sistem');
    return '$_temp0';
  }

  @override
  String get mntGuidedStopped =>
      'Pembaruan ini tidak berhasil. Cari tahu penyebabnya sebelum Anda melanjutkan ke sistem berikutnya.';

  @override
  String get mntGuidedTitle => 'Pemeliharaan terpandu';

  @override
  String get mntGuidedWaiting => 'Menunggu hasil …';

  @override
  String get mntHeld => 'Ditahan oleh Anda';

  @override
  String get mntHistory => 'Riwayat pembaruan';

  @override
  String get mntHistoryEmpty => 'Belum ada pembaruan yang diinstal dengan aplikasi ini.';

  @override
  String get mntHistoryNote => 'Menampilkan pembaruan yang dimulai dengan aplikasi ini di perangkat ini.';

  @override
  String get mntImpact => 'Apa yang akan terjadi';

  @override
  String get mntImpactDuration => 'Biasanya 15 hingga 60 menit, lebih lama pada disk yang lambat.';

  @override
  String get mntImpactLxc => 'Container berbagi kernel dengan node; tidak ada kernel yang diganti.';

  @override
  String get mntImpactNoWayBack => 'Kembali ke kondisi semula hanya bisa dengan memulihkan backup.';

  @override
  String get mntImpactQuestions =>
      'Manajer paket akan mengajukan pertanyaan, misalnya tentang file konfigurasi yang berubah. Anda yang memutuskan di konsol.';

  @override
  String get mntImpactServices => 'Layanan berhenti dan dimulai ulang selama upgrade.';

  @override
  String get mntImpactVm => 'Kernel baru akan diinstal dan sistem perlu dimulai ulang di akhir.';

  @override
  String get mntIncomplete => 'Jawaban tidak lengkap';

  @override
  String get mntIncompleteHint =>
      'Jawaban dari sistem terpotong. Karena itu, tidak ada yang ditampilkan sebagai sudah terbaru. Coba lagi.';

  @override
  String get mntIndexAge => 'Daftar paket per';

  @override
  String get mntInstall => 'Instal pembaruan …';

  @override
  String get mntInstallConfigNote => 'File konfigurasi yang Anda ubah tetap seperti semula.';

  @override
  String get mntInstallNodeNote => 'Instans Anda tetap berjalan. Node tidak dimulai ulang secara otomatis.';

  @override
  String get mntInstallNow => 'Instal sekarang';

  @override
  String get mntInstallServicesNote => 'Layanan mungkin dimulai ulang sebentar. Sistemnya sendiri tidak dimulai ulang.';

  @override
  String mntInstallTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Instal $count pembaruan?');
    return '$_temp0';
  }

  @override
  String get mntInstalledVersion => 'Versi terinstal';

  @override
  String get mntJobFailed => 'Instalasi gagal';

  @override
  String get mntJobInterrupted => 'Instalasi terputus';

  @override
  String get mntJobInterruptedHint =>
      'Sistem dimulai ulang atau instalasi dihentikan sebelum selesai. Periksa sistemnya.';

  @override
  String get mntJobLost => 'Hasil tidak dapat dipastikan';

  @override
  String get mntJobLostHint =>
      'Instalasi mungkin berjalan sepenuhnya, sebagian, atau tidak sama sekali. Periksa sistem sebelum menginstal lagi.';

  @override
  String get mntJobNotStarted => 'Instalasi tidak dimulai';

  @override
  String get mntJobNotStartedHint => 'Permintaan tidak pernah sampai ke sistem. Tidak ada yang diinstal.';

  @override
  String get mntJobOtherServer => 'Ini milik server lain, bukan server yang sedang aktif.';

  @override
  String get mntJobPlanChanged => 'Pembaruan telah berubah';

  @override
  String get mntJobPlanChangedHint =>
      'Ada versi paket baru yang muncul setelah Anda mengonfirmasi. Tidak ada yang diinstal. Periksa lagi.';

  @override
  String get mntJobRunning => 'Pembaruan sedang diinstal';

  @override
  String get mntJobRunningHint =>
      'Instalasi berjalan di sistem itu sendiri. Instalasi tetap berlanjut jika Anda menutup aplikasi atau koneksi terputus.';

  @override
  String get mntJobSucceeded => 'Pembaruan terinstal';

  @override
  String get mntJobSucceededHint => 'Manajer paket selesai tanpa error.';

  @override
  String get mntJobUnknown => 'Hasil belum diketahui';

  @override
  String get mntJobUnknownHint =>
      'Tidak jelas apakah instalasi sudah dimulai. Aplikasi akan memeriksanya begitu sistem menjawab dan tidak akan memulainya lagi.';

  @override
  String get mntJobWrongSystem => 'Sistem yang salah';

  @override
  String get mntJobWrongSystemHint => 'Sistem ini bukan yang Anda periksa. Tidak ada yang diinstal.';

  @override
  String get mntKeptBack => 'Tidak diinstal untuk saat ini';

  @override
  String mntKeptConfigs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count file konfigurasi dipertahankan');
    return '$_temp0';
  }

  @override
  String get mntKeptConfigsHint =>
      'Paket membawa versi baru, tetapi file Anda sudah diubah sehingga tetap aktif. Versi barunya ada di sebelahnya:';

  @override
  String get mntKindNode => 'Node Proxmox';

  @override
  String get mntKindSsh => 'Host SSH';

  @override
  String mntLastContact(String time) {
    return 'kontak terakhir $time';
  }

  @override
  String get mntLinkFailed => 'Tidak ditautkan';

  @override
  String get mntLinkVerifying => 'Memeriksa apakah ini mesin yang benar …';

  @override
  String mntLinked(String host, String name) {
    return '$host ditautkan ke $name';
  }

  @override
  String mntMinutes(int count) {
    return '$count mnt';
  }

  @override
  String get mntMore => 'Perawatan lainnya';

  @override
  String get mntNewVersion => 'Versi baru';

  @override
  String get mntNoConsole =>
      'Aplikasi tidak memiliki konsol untuk sistem ini. Jalankan langkah-langkahnya di terminal lain.';

  @override
  String get mntNoContact => 'Tidak ada koneksi ke sistem';

  @override
  String get mntNoContactHint =>
      'Ini tidak menunjukkan apa pun tentang pembaruannya: prosesnya tetap berjalan di sistem. Tampilan dilanjutkan begitu koneksi kembali.';

  @override
  String get mntNoSpaceBlock => 'Ruang disk kosong tidak cukup untuk pembaruan ini.';

  @override
  String get mntNotStarted => 'Tidak ada yang diinstal';

  @override
  String get mntNotStartedCheckAgain => 'Daftar pembaruan sudah usang. Periksa lagi terlebih dahulu.';

  @override
  String get mntNotStartedInProgress => 'Pembaruan atau pemeriksaan lain pada sistem ini masih berjalan.';

  @override
  String get mntNotStartedRefused =>
      'Sistem tidak dapat memulai instalasi, misalnya karena disk-nya penuh atau hanya-baca.';

  @override
  String get mntNotStartedWrongSystem =>
      'Sistem yang menjawab bukan yang Anda periksa. Periksa lagi sebelum menginstal.';

  @override
  String get mntNothingToInstall => 'Semuanya sudah terbaru.';

  @override
  String get mntOpenConsole => 'Buka konsol';

  @override
  String get mntOrigin => 'Sumber';

  @override
  String get mntOutput => 'Output';

  @override
  String get mntPackageManager => 'Manajer paket';

  @override
  String mntPackageNew(String version) {
    return 'Baru: $version';
  }

  @override
  String get mntPackageRemoved => 'Akan dihapus';

  @override
  String mntPackages(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count paket');
    return '$_temp0';
  }

  @override
  String get mntPhaseChecking => 'Memeriksa hasil';

  @override
  String get mntPhaseDownloading => 'Mengunduh';

  @override
  String get mntPhaseInstalling => 'Menginstal';

  @override
  String get mntPhaseStarting => 'Memulai';

  @override
  String get mntPhaseVerifying => 'Memverifikasi sistem dan pembaruan';

  @override
  String get mntPlanFailed =>
      'Manajer paket tidak dapat menghitung pembaruan, jadi tidak ada yang bisa diinstal di sini.';

  @override
  String get mntProblemAgentDisabled => 'Guest agent dinonaktifkan';

  @override
  String get mntProblemAgentDisabledHint =>
      'Aplikasi menjangkau VM melalui QEMU guest agent. Instal di VM, aktifkan di opsi VM, lalu mulai ulang VM – atau tautkan host SSH.';

  @override
  String get mntProblemAgentExec => 'Guest agent tidak mengizinkan perintah';

  @override
  String get mntProblemAgentExecHint =>
      'Guest agent di VM dikonfigurasi untuk menolak perintah. Ubah di VM tersebut, atau tautkan host SSH.';

  @override
  String get mntProblemAgentForbidden => 'Tidak ada izin untuk guest agent';

  @override
  String get mntProblemAgentForbiddenHint =>
      'Akun login Anda tidak diizinkan menjalankan perintah melalui guest agent. Proxmox VE 9 memerlukan VM.GuestAgent.Unrestricted, versi 8 VM.Monitor. Sebagai alternatif, tautkan host SSH.';

  @override
  String get mntProblemAgentNotRunning => 'Guest agent tidak menjawab';

  @override
  String get mntProblemAgentNotRunningHint =>
      'Guest agent sudah diaktifkan, tetapi tidak berjalan di VM. Instal atau jalankan di sana (paket qemu-guest-agent) – atau tautkan host SSH.';

  @override
  String get mntProblemMissing => 'Instans tidak ditemukan';

  @override
  String get mntProblemMissingHint => 'Node tidak mengenal instans ini. Mungkin sudah dipindahkan atau dihapus.';

  @override
  String get mntProblemNoShell => 'Tidak ada shell yang bisa digunakan';

  @override
  String get mntProblemNoShellHint =>
      'Sistem ini tidak memiliki shell Linux yang bisa digunakan aplikasi. Ini wajar untuk Windows dan appliance tertutup.';

  @override
  String get mntProblemNotLinked => 'Akses ke node belum ada';

  @override
  String get mntProblemNotLinkedHint =>
      'Kontainer diperbarui lewat node-nya. Siapkan akses sekali; berlaku untuk semuanya.';

  @override
  String get mntProblemNotRoot => 'Tidak ada hak akses root';

  @override
  String get mntProblemNotRootHint =>
      'Pembaruan memerlukan hak akses root. Login sebagai root, atau izinkan pengguna menjalankan sudo tanpa kata sandi di sistem tersebut.';

  @override
  String get mntProblemSignIn => 'Perlu login';

  @override
  String get mntProblemSignInHint =>
      'Kata sandi atau passphrase untuk host SSH tidak disimpan. Login untuk melanjutkan.';

  @override
  String get mntProblemStopped => 'Tidak berjalan';

  @override
  String get mntProblemStoppedHint =>
      'Pembaruan hanya dapat diperiksa saat instans berjalan. Aplikasi tidak menjalankannya dengan sendirinya.';

  @override
  String get mntProblemWindows => 'Windows tidak didukung';

  @override
  String get mntProblemWindowsHint =>
      'Windows tidak memiliki cara resmi yang andal untuk menginstal pembaruan melalui guest agent. Gunakan Windows Update di VM.';

  @override
  String get mntProblemWrongMachine => 'Ini mesin yang berbeda';

  @override
  String get mntProblemWrongMachineHint =>
      'Host SSH tidak terbukti sebagai sistem ini, jadi tidak ada yang dilakukan di sana. Pilih host yang benar.';

  @override
  String get mntPveAllBackedUp => 'Setiap instans memiliki backup';

  @override
  String get mntPveChecking => 'Node menjalankan checklist resmi …';

  @override
  String get mntPveGuide => 'Panduan resmi';

  @override
  String get mntPveIncomplete =>
      'Checklist tidak berjalan sampai selesai. Tidak adanya masalah yang ditampilkan tidak membuktikan apa pun.';

  @override
  String mntPveNoBackup(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count instans tanpa backup');
    return '$_temp0';
  }

  @override
  String get mntPveNoTool =>
      'Versi Proxmox Anda tidak menyertakan checklist untuk versi mayor berikutnya. Jadi, saat ini tidak ada yang perlu disiapkan.';

  @override
  String get mntPveNotAutomated =>
      'Aplikasi sengaja tidak menjalankan upgrade ini: jika gagal, semua instans akan offline. Ikuti panduan resmi, sebaiknya dengan akses langsung ke mesinnya.';

  @override
  String get mntPveReadiness => 'Versi Proxmox berikutnya';

  @override
  String get mntPveReadinessHint => 'Menjalankan checklist resmi, tidak mengubah apa pun';

  @override
  String mntPveResult(String tool) {
    return 'Hasil $tool';
  }

  @override
  String get mntRecovery => 'Jika terjadi masalah';

  @override
  String get mntRecoveryGuest =>
      'Jika upgrade terhenti, login kembali ke konsol dan ulangi langkah terakhir. Jika sistem tidak berfungsi lagi, pulihkan backup dari halaman backup instans tersebut.';

  @override
  String get mntRecoverySsh =>
      'Jika upgrade terhenti, hubungkan ulang dan ulangi langkah terakhir. Sistem ini tidak di-backup oleh Proxmox: gunakan backup Anda sendiri jika sistem tidak berfungsi lagi.';

  @override
  String get mntRefreshFailed =>
      'Daftar paket tidak dapat diperbarui sepenuhnya. Pembaruan yang ditampilkan mungkin sudah usang.';

  @override
  String mntRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count pembaruan belum diinstal');
    return '$_temp0';
  }

  @override
  String mntRemovals(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count paket akan dihapus: $names');
    return '$_temp0';
  }

  @override
  String get mntRepairConfigure => 'Konfigurasikan paket yang tertunda';

  @override
  String get mntRepairFix => 'Instal dependensi yang kurang';

  @override
  String get mntRepairOpen => 'Perbaiki di konsol';

  @override
  String get mntRepairTitle => 'Selesaikan instalasi';

  @override
  String get mntRestartBecause => 'Mulai ulang karena';

  @override
  String get mntRestartFlagged => 'Beberapa pembaruan baru berlaku setelah sistem dimulai ulang.';

  @override
  String get mntRestartKernel => 'Kernel baru hanya aktif setelah sistem dimulai ulang.';

  @override
  String get mntRestartKernelListed =>
      'Kernel yang lebih baru sudah terpasang. Biasanya dipakai setelah mulai ulang berikutnya.';

  @override
  String get mntRestartNeeded => 'Perlu dimulai ulang';

  @override
  String get mntRestartNotNeeded => 'Tidak perlu mulai ulang';

  @override
  String get mntRestartRecommended => 'Mulai ulang disarankan';

  @override
  String get mntRestartServices =>
      'Beberapa program masih memakai berkas yang sudah diganti. Mulai ulang memperbarui semuanya sekaligus.';

  @override
  String get mntRestartUnknown => 'Tidak diketahui apakah perlu mulai ulang';

  @override
  String get mntSafety => 'Pengaman';

  @override
  String mntSeconds(int count) {
    return '$count dtk';
  }

  @override
  String get mntSecurity => 'Keamanan';

  @override
  String mntSecurityCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count pembaruan keamanan');
    return '$_temp0';
  }

  @override
  String get mntSecurityNone => 'Tidak ada pembaruan keamanan di antaranya';

  @override
  String get mntSecurityUnknown => 'Pembaruan keamanan: tidak diketahui';

  @override
  String mntShowAllPackages(int count) {
    return 'Tampilkan semua ($count)';
  }

  @override
  String get mntSignIn => 'Login';

  @override
  String get mntSnapshotNote =>
      'Snapshot adalah jalan kembali tambahan yang cepat, tetapi bukan pengganti backup: snapshot berada di storage yang sama dan ikut hilang bersamanya.';

  @override
  String get mntSources => 'Sumber paket';

  @override
  String get mntSourcesEnterprise => 'Sumber enterprise aktif tanpa langganan. Pembaruannya tidak dapat dimuat.';

  @override
  String get mntSourcesNoProxmox =>
      'Tidak ada sumber Proxmox yang aktif: node ini tidak mendapatkan pembaruan Proxmox.';

  @override
  String mntSourcesOk(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count sumber aktif');
    return '$_temp0';
  }

  @override
  String mntSpaceFreed(String size) {
    return 'Membebaskan $size';
  }

  @override
  String mntSpaceUsed(String size) {
    return 'Perlu $size ruang disk lagi';
  }

  @override
  String get mntStale => 'Diperiksa >1 minggu lalu';

  @override
  String get mntStaleServices => 'Layanan dengan file lama';

  @override
  String mntStaleServicesHint(String names) {
    return 'Program ini masih memakai file yang sudah diganti sampai dimulai ulang: $names';
  }

  @override
  String mntStartedAt(String when) {
    return 'Dimulai: $when';
  }

  @override
  String get mntStarting => 'Memulai …';

  @override
  String get mntStatusFailed => 'Pembaruan gagal';

  @override
  String get mntStatusNotChecked => 'Belum diperiksa';

  @override
  String get mntStatusProblem => 'Pemeriksaan gagal';

  @override
  String get mntStatusRestart => 'Perlu dimulai ulang';

  @override
  String get mntStatusRunning => 'Menginstal';

  @override
  String get mntStatusUnknownJob => 'Hasil belum diketahui';

  @override
  String get mntStatusUnsupported => 'Tidak didukung';

  @override
  String get mntStatusUpToDate => 'Sudah terbaru';

  @override
  String get mntStepFull => 'Upgrade penuh';

  @override
  String get mntStepHold => 'Amankan sesi';

  @override
  String get mntStepHoldHint => 'Jalankan lagi perintah ini setelah koneksi terputus untuk kembali ke sesi yang sama.';

  @override
  String get mntStepInstallUpgrader => 'Instal alat upgrade Ubuntu';

  @override
  String get mntStepMinimal => 'Upgrade minimal dahulu';

  @override
  String get mntStepRefresh => 'Perbarui daftar paket';

  @override
  String get mntStepRelease => 'Mulai upgrade rilis';

  @override
  String get mntStepSaveSources => 'Simpan salinan sumber paket';

  @override
  String get mntStepSwitchSources => 'Alihkan sumber ke rilis baru';

  @override
  String get mntSteps => 'Langkah upgrade';

  @override
  String get mntStepsConsoleHint =>
      'Login sebagai root di konsol container. Konsol tetap berjalan di node saat ponsel Anda kehilangan koneksi.';

  @override
  String get mntStepsSshHint =>
      'Tanpa langkah pertama, sesi SSH berakhir bersama koneksi Anda – di tengah proses upgrade.';

  @override
  String mntSumChecked(int checked, int total) {
    return '$checked dari $total sistem diperiksa';
  }

  @override
  String mntSumFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count pembaruan gagal');
    return '$_temp0';
  }

  @override
  String get mntSumNone => 'Belum ada sistem yang diperiksa';

  @override
  String get mntSumOk => 'Semua sistem yang diperiksa sudah terbaru';

  @override
  String mntSumRestart(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count perlu dimulai ulang');
    return '$_temp0';
  }

  @override
  String mntSumRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count pembaruan sedang berjalan');
    return '$_temp0';
  }

  @override
  String mntSumSecurity(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count dengan pembaruan keamanan');
    return '$_temp0';
  }

  @override
  String mntSumUpdates(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count sistem dengan pembaruan');
    return '$_temp0';
  }

  @override
  String mntSupportEnded(String date) {
    return 'Tidak ada pembaruan keamanan sejak $date';
  }

  @override
  String get mntSupportEndedShort => 'Rilis tidak lagi didukung';

  @override
  String mntSupportEnding(String date) {
    return 'Dukungan berakhir $date';
  }

  @override
  String get mntSupportEndingShort => 'Dukungan segera berakhir';

  @override
  String mntSupportLts(String date) {
    return 'Dukungan jangka panjang hingga $date';
  }

  @override
  String get mntSupportUnknown => 'Masa dukungan tidak diketahui';

  @override
  String mntSupportedUntil(String date) {
    return 'Didukung hingga $date';
  }

  @override
  String get mntSystemGone => 'Sistem ini tidak ada lagi di server yang aktif.';

  @override
  String get mntSystems => 'Sistem';

  @override
  String get mntTechnicalDetails => 'Detail teknis';

  @override
  String get mntTemplateDownload => 'Unduh versi baru';

  @override
  String mntTemplateNewer(String version) {
    return 'Versi $version tersedia';
  }

  @override
  String get mntTemplates => 'Template container';

  @override
  String get mntTemplatesCurrent => 'Template Anda sudah terbaru';

  @override
  String get mntTemplatesHint => 'Cari versi yang lebih baru';

  @override
  String get mntTemplatesIntro =>
      'Membandingkan template yang kamu unduh dengan katalog Proxmox. Kontainer yang ada tidak berubah.';

  @override
  String get mntUnlink => 'Lepas tautan';

  @override
  String get mntUnmanagedConsoleHint =>
      'Aplikasi tidak dapat menampilkan atau menginstal paket ini sendiri. Anda dapat memperbaruinya di konsol dengan perintah yang biasa:';

  @override
  String get mntUnmanagedHint =>
      'Sistem ini memperbarui dirinya sendiri atau tidak memiliki manajer paket yang dikenal aplikasi.';

  @override
  String mntUnmanagedTitle(String os) {
    return '$os: tanpa pembaruan langsung';
  }

  @override
  String get mntUpdates => 'Pembaruan';

  @override
  String mntUpdatesOf(String name) {
    return 'Pembaruan · $name';
  }

  @override
  String get mntUpgradeBlocked => 'Perbaiki dahulu hal-hal yang ditandai merah.';

  @override
  String get mntUpgradeChecking => 'Memeriksa sistem …';

  @override
  String get mntUpgradeConfirmBody =>
      'Tidak ada jalan kembali selain memulihkan backup. Layanan di sistem ini akan terganggu.';

  @override
  String mntUpgradeConfirmTitle(String name, String os, String version) {
    return 'Upgrade $name ke $os $version?';
  }

  @override
  String mntUpgradeDone(String os) {
    return 'Sekarang menjalankan $os';
  }

  @override
  String get mntUpgradeDoneHint =>
      'Semua paket sudah terinstal. Mulai ulang sistem dan periksa layanan Anda. Simpan backup sampai semuanya berfungsi.';

  @override
  String get mntUpgradeIntro =>
      'Ini bukan pembaruan biasa: seluruh sistem berpindah ke rilis baru. Aplikasi memeriksa dan menyiapkannya; upgrade-nya sendiri Anda jalankan di konsol.';

  @override
  String get mntUpgradeNone => 'Aplikasi tidak mengetahui jalur aman ke rilis yang lebih baru.';

  @override
  String get mntUpgradeStart => 'Mulai upgrade terpandu';

  @override
  String get mntUpgradeSubtitle => 'Rilis baru dengan pemeriksaan dan panduan langkah demi langkah';

  @override
  String mntUpgradeTo(String os, String version) {
    return 'Upgrade ke $os $version';
  }

  @override
  String get mntUpgradeUnfinished =>
      'Upgrade sudah dimulai tetapi belum selesai. Lanjutkan langkah-langkahnya di konsol; mengulangi langkah tidak menimbulkan masalah.';

  @override
  String get mntUpgradeVerify => 'Periksa hasilnya';

  @override
  String get mntUpgrades => 'Upgrade sistem';

  @override
  String mntUpgradesEnded(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count sistem tanpa dukungan');
    return '$_temp0';
  }

  @override
  String get mntUpgradesHint => 'Versi utama baru Proxmox dan sistemmu';

  @override
  String get mntUpgradesNone =>
      'Tidak ada yang perlu dilakukan. Sistem yang diperiksa memakai versi yang didukung, dan aplikasi tidak mengenal upgrade untuknya.';

  @override
  String mntUpgradesReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Versi lebih baru untuk $count sistem');
    return '$_temp0';
  }

  @override
  String get mntUpgradesSystems => 'Sistem operasi';

  @override
  String mntUpgradesUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sistem belum diperiksa dan tidak tercantum di sini.',
    );
    return '$_temp0';
  }

  @override
  String get mode => 'Mode';

  @override
  String get more => 'Lainnya';

  @override
  String get moveUp => 'Pindahkan ke atas';

  @override
  String get name => 'Nama';

  @override
  String get navData => 'Data';

  @override
  String get navMaintenance => 'Perawatan';

  @override
  String get navOverview => 'Ringkasan';

  @override
  String get navSettings => 'Setelan';

  @override
  String get navSystems => 'Sistem';

  @override
  String get navTerminal => 'Terminal';

  @override
  String get nesting => 'Nesting';

  @override
  String get nestingHint => 'Diperlukan oleh distribusi dengan systemd terkini dan untuk Docker di dalam container';

  @override
  String get netChangeRunningHint =>
      'Guest sedang berjalan. Mengubah jaringan dapat memutus koneksi Anda ke guest tersebut.';

  @override
  String get network => 'Jaringan';

  @override
  String get networkDevices => 'Perangkat jaringan';

  @override
  String networkSemantics(String down, String up) {
    return 'Jaringan: unduh $down, unggah $up';
  }

  @override
  String get newContainer => 'Container baru';

  @override
  String get newContainerHint => 'Container Linux yang ringan (LXC)';

  @override
  String newSize(String size) {
    return 'Ukuran baru: $size';
  }

  @override
  String get newVm => 'Mesin virtual baru';

  @override
  String get newVmHint => 'VM penuh (QEMU/KVM) dari image ISO';

  @override
  String get newVmid => 'ID baru (VMID)';

  @override
  String get next => 'Lanjut';

  @override
  String get no => 'Tidak';

  @override
  String get noAlerts => 'Tidak ada masalah terdeteksi';

  @override
  String get noBackups => 'Belum ada backup untuk instans ini';

  @override
  String get noBackupsYet => 'Backup tidak ditemukan';

  @override
  String get noBridges => 'Bridge jaringan tidak ditemukan di node ini.';

  @override
  String get noDisks => 'Tidak ada disk yang bisa diperbesar';

  @override
  String get noInstances => 'Belum ada instans di server ini';

  @override
  String get noMatches => 'Tidak ada instans yang cocok dengan filter';

  @override
  String get noMedium => 'Tanpa media';

  @override
  String get noMediumHint => 'Pasang ISO nanti atau boot dari jaringan';

  @override
  String get noNetworkDevices => 'Tidak ada perangkat jaringan';

  @override
  String get noOnlineNode => 'Tidak ada node yang online.';

  @override
  String get noOnlineNodes => 'Tidak ada node yang online';

  @override
  String get noServer => 'Tidak ada server';

  @override
  String get noServerHint => 'Bagian ini milik Proxmox VE. Hubungkan server Anda untuk menggunakannya.';

  @override
  String get noSnapshots => 'Belum ada snapshot.';

  @override
  String noStorageFor(String content) {
    return 'Tidak ada storage aktif di node ini yang menerima “$content”.';
  }

  @override
  String get noStorages => 'Storage tidak ditemukan';

  @override
  String get noTasks => 'Tidak ada tugas terbaru';

  @override
  String get noTemplates => 'Belum ada template container di node ini.';

  @override
  String get node => 'Node';

  @override
  String get nodeActions => 'Tindakan';

  @override
  String get nodeConnectionLost => 'Aplikasi ini kehilangan koneksi sampai node kembali aktif.';

  @override
  String get nodeCpuModel => 'Prosesor';

  @override
  String get nodeDisks => 'Disk dan ZFS';

  @override
  String nodeFailedTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count tugas gagal dalam 7 hari');
    return '$_temp0';
  }

  @override
  String get nodeKernel => 'Kernel';

  @override
  String get nodeNeedsPowerOn =>
      'Node tidak akan menyala kembali dengan sendirinya (hanya lewat tombol daya, Wake-on-LAN, atau IPMI).';

  @override
  String get nodeNetwork => 'Interface jaringan';

  @override
  String get nodeNetworkReadOnly =>
      'Hanya tampilan. Perubahan jaringan – terutama pada interface yang dipakai aplikasi ini untuk terhubung – dapat memutus koneksi ke server; lakukan di antarmuka web Proxmox dengan akses konsol yang siap dipakai.';

  @override
  String get nodeNoDiskData => 'Tidak ada data disk yang dilaporkan.';

  @override
  String get nodeNoInterfaces => 'Tidak ada interface yang dilaporkan.';

  @override
  String get nodeOffline => 'Offline';

  @override
  String get nodePveVersion => 'Proxmox VE';

  @override
  String get nodeReboot => 'Mulai ulang node';

  @override
  String get nodeRebootHint => 'Memulai ulang host dan semua instans yang berjalan di dalamnya.';

  @override
  String get nodeRootFs => 'Disk root';

  @override
  String nodeRunningGuests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instans yang berjalan akan dimatikan',
      zero: 'Tidak ada instans yang berjalan',
    );
    return '$_temp0';
  }

  @override
  String get nodeSectionUnavailable => 'Saat ini tidak tersedia.';

  @override
  String get nodeShell => 'Shell node';

  @override
  String get nodeShutdown => 'Matikan node';

  @override
  String get nodeShutdownBody =>
      'Proxmox mematikan instans yang berjalan, lalu mematikan host. Instans yang tidak mati tepat waktu (biasanya 3 menit) dimatikan paksa oleh Proxmox. Ketik nama node untuk mengonfirmasi.';

  @override
  String get nodeShutdownHint => 'Mematikan host. Seseorang harus menyalakannya kembali.';

  @override
  String nodeShutdownRequested(String node) {
    return 'Permintaan mematikan $node dikirim';
  }

  @override
  String nodeShutdownTitle(String node) {
    return 'Matikan $node?';
  }

  @override
  String nodeSockets(int count) {
    return '$count socket';
  }

  @override
  String get nodeSystem => 'Sistem';

  @override
  String get nodeTasks => 'Tugas di node ini';

  @override
  String get nodeUpdates => 'Pembaruan sistem';

  @override
  String nodeUpdatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count pembaruan tersedia');
    return '$_temp0';
  }

  @override
  String get nodes => 'Node';

  @override
  String get notes => 'Catatan';

  @override
  String get notesEdit => 'Edit catatan';

  @override
  String get notesEmpty => 'Belum ada catatan.';

  @override
  String get notesHint => 'Apa yang berjalan di sini, cara mengaksesnya, apa yang perlu diperhatikan …';

  @override
  String get notesSaved => 'Catatan disimpan';

  @override
  String get online => 'Online';

  @override
  String get openInBrowser => 'Buka di browser';

  @override
  String get openInBrowserHint => 'Antarmuka web Proxmox';

  @override
  String get openInBrowserVmHint => 'Konsol grafis (noVNC) di antarmuka web Proxmox';

  @override
  String get operatingSystem => 'Sistem operasi';

  @override
  String get optional => 'Opsional';

  @override
  String get os => 'Sistem operasi';

  @override
  String get osOther => 'Lainnya';

  @override
  String get osUnmanaged => 'Tidak dikelola';

  @override
  String get outcomeFailed => 'Gagal';

  @override
  String get outcomeOk => 'Berhasil';

  @override
  String get outcomeRunning => 'Berjalan';

  @override
  String get outcomeUnknown => 'Tidak diketahui';

  @override
  String get outcomeWarning => 'Dengan peringatan';

  @override
  String get password => 'Kata sandi';

  @override
  String get passwordOrKeyRequired => 'Tetapkan kata sandi atau minimal satu kunci SSH.';

  @override
  String get passwordRequired => 'Masukkan kata sandi';

  @override
  String get paste => 'Tempel';

  @override
  String get pasteMultilineBody =>
      'Setiap pergantian baris dapat langsung menjalankan perintah. Periksa teksnya sebelum Anda menempelkannya.';

  @override
  String pasteMultilineTitle(int count) {
    return 'Tempel $count baris?';
  }

  @override
  String get pendingBackup => 'Membuat backup …';

  @override
  String get pendingClone => 'Mengkloning…';

  @override
  String get pendingDelete => 'Menghapus…';

  @override
  String get pendingGeneric => 'Memproses …';

  @override
  String get pendingReboot => 'Memulai ulang …';

  @override
  String pendingRestart(String keys) {
    return 'Baru berlaku setelah dimulai ulang: $keys';
  }

  @override
  String get pendingRestore => 'Memulihkan…';

  @override
  String get pendingResume => 'Melanjutkan …';

  @override
  String get pendingShutdown => 'Mematikan …';

  @override
  String get pendingStart => 'Menjalankan …';

  @override
  String get pendingStop => 'Menghentikan …';

  @override
  String get pendingSuspend => 'Menjeda …';

  @override
  String get period24Hours => '24 jam';

  @override
  String get period30Days => '30 hari';

  @override
  String get period7Days => '7 hari';

  @override
  String get permissionUnknownNote =>
      'Izin Anda tidak dapat diperiksa. Proxmox yang menentukan saat tindakan dijalankan.';

  @override
  String get physicalDisks => 'Disk fisik';

  @override
  String get pressBackAgainToExit => 'Tekan kembali sekali lagi untuk keluar';

  @override
  String get privacyPoint1 => 'Tanpa telemetri, tanpa analitik, tanpa iklan, tanpa pelacak.';

  @override
  String get privacyPoint2 =>
      'Aplikasi hanya berkomunikasi dengan server Proxmox yang Anda tambahkan dan, jika disiapkan, server VPN Anda sendiri. Tidak ada cloud GATGET dan tidak ada akun.';

  @override
  String get privacyPoint3 =>
      'Secret token, kata sandi, dan kunci VPN disimpan terenkripsi di Android Keystore atau Keychain iOS dan tidak disertakan dalam backup.';

  @override
  String get privacyPoint4 => 'Seluruh kode sumber bersifat publik dan dapat diaudit oleh siapa saja.';

  @override
  String get privacyPoint5 =>
      'Hanya jika Anda mengaktifkannya, pemeriksaan pembaruan menanyakan rilis terbaru ke GitHub, tanpa akun. Log diagnostik tetap berada di perangkat sampai Anda membagikannya.';

  @override
  String get privacySubtitle => 'Tanpa telemetri, tanpa cloud';

  @override
  String get privacyTitle => 'Privasi';

  @override
  String get privileged => 'Privileged';

  @override
  String get privilegedNeedsSysModify => 'Container privileged memerlukan izin Sys.Modify pada /.';

  @override
  String get privilegedWarning =>
      'Container privileged dapat membahayakan host jika disusupi. Gunakan hanya jika memang perlu.';

  @override
  String get pruneChanged =>
      'Daftar arsip berubah sejak pratinjau dibuat. Tidak ada yang dihapus – periksa pratinjau sekali lagi.';

  @override
  String get pruneConfirmBody =>
      'Yang dihapus secara permanen adalah persis arsip yang ada di pratinjau. Jika daftarnya sudah berubah sejak itu, tidak ada yang dihapus. Ketik jumlah arsip untuk mengonfirmasi.';

  @override
  String pruneConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Hapus $count arsip?');
    return '$_temp0';
  }

  @override
  String pruneDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count arsip dihapus');
    return '$_temp0';
  }

  @override
  String get pruneExplained =>
      'Hanya pratinjau: tidak ada yang dihapus sebelum Anda mengonfirmasi. Arsip yang dilindungi tidak pernah dihapus.';

  @override
  String get pruneKeep => 'Dipertahankan';

  @override
  String get prunePickStorage => 'Pilih storage untuk melihat pratinjau pembersihan.';

  @override
  String get prunePreview => 'Bersihkan';

  @override
  String get pruneRemove => 'Akan dihapus';

  @override
  String pruneRun(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hapus $count arsip',
      zero: 'Tidak ada yang perlu dihapus',
    );
    return '$_temp0';
  }

  @override
  String pruneSummary(int remove, int keep) {
    return '$remove akan dihapus · $keep dipertahankan';
  }

  @override
  String get pruneUntouched => 'Tidak disentuh (nama bukan format vzdump)';

  @override
  String get quietCauseConsoleGetty =>
      'Jika Enter tidak membantu: mode konsol “console” memerlukan layanan login (getty) pada /dev/console di dalam container.';

  @override
  String get quietCauseConsoleOff => 'Perangkat konsol container ini dinonaktifkan (console: 0).';

  @override
  String get quietCauseLoginPrompt =>
      'Prompt login yang muncul sebelum Anda terhubung tidak ditampilkan lagi. Tekan Enter untuk menampilkannya.';

  @override
  String get quietCauseNoTty =>
      'Container ini tidak memiliki terminal (tty: 0). Atur tty minimal ke 1 atau gunakan mode konsol “shell”.';

  @override
  String get quietCauseNotConfirmed =>
      'Server belum mengonfirmasi login konsol. Ini mengarah ke masalah koneksi, bukan container. Coba hubungkan ulang.';

  @override
  String get quietCauseShell =>
      'Mode konsol “shell” biasanya langsung menampilkan prompt. Shell mungkin sedang sibuk atau menunggu input.';

  @override
  String get quietCauseTtyGetty =>
      'Jika Enter tidak membantu: mode konsol “tty” memerlukan layanan login (getty) pada tty1 di dalam container. Beberapa template minimal tidak memilikinya.';

  @override
  String quietConsoleSettings(String mode, int tty, int console) {
    return 'Mode konsol: $mode · tty: $tty · console: $console';
  }

  @override
  String get ram => 'RAM';

  @override
  String get ramLastHour => 'RAM · 1 jam terakhir';

  @override
  String get recentActivity => 'Aktivitas terbaru';

  @override
  String get refresh => 'Muat ulang';

  @override
  String get refreshHint => 'Seberapa sering tampilan yang terbuka diperbarui';

  @override
  String get refreshOff => 'Nonaktif';

  @override
  String get refreshTitle => 'Muat ulang otomatis';

  @override
  String get rememberPassword => 'Ingat kata sandi';

  @override
  String get rememberPasswordHint =>
      'Disimpan terenkripsi di perangkat ini. Tips: token API adalah pilihan yang lebih aman.';

  @override
  String get remove => 'Hapus';

  @override
  String get removeFavorite => 'Hapus dari favorit';

  @override
  String get removeInterfaceBody =>
      'Guest akan kehilangan koneksi jaringan ini seketika atau setelah mulai ulang berikutnya.';

  @override
  String removeInterfaceTitle(String key) {
    return 'Hapus $key?';
  }

  @override
  String get repeatPassword => 'Ulangi kata sandi';

  @override
  String get required => 'Wajib diisi';

  @override
  String resizeDiskTitle(String disk, String name) {
    return 'Perbesar $disk milik $name';
  }

  @override
  String get resizeLxcHint =>
      'Disk hanya bisa diperbesar, tidak bisa diperkecil. Proxmox memperbesar sistem file container secara otomatis.';

  @override
  String get resizeVmHint =>
      'Disk hanya bisa diperbesar, tidak bisa diperkecil. Setelah itu, perbesar partisi dan sistem file di dalam VM.';

  @override
  String get resources => 'Sumber daya';

  @override
  String get restore => 'Pulihkan';

  @override
  String get restoreAsNew => 'Instans baru';

  @override
  String get restoreBackup => 'Pulihkan backup';

  @override
  String restoreDone(int vmid) {
    return 'Backup dipulihkan ke $vmid';
  }

  @override
  String get restoreFromArchiveHint => 'Pilih tujuan dan opsi di halaman berikutnya.';

  @override
  String get restoreNeedsGuest => 'Instans ini sudah tidak ada. Pulihkan melalui antarmuka web Proxmox.';

  @override
  String get restoreNeedsStop => 'Instans harus dihentikan sebelum dapat diganti.';

  @override
  String get restoreOverwriteAction => 'Ganti dengan backup';

  @override
  String restoreOverwriteBody(String date) {
    return 'Kondisi saat ini diganti dengan backup dari $date. Tindakan ini tidak dapat dibatalkan.';
  }

  @override
  String restoreOverwriteTitle(String name) {
    return 'Ganti $name?';
  }

  @override
  String get restoreReplace => 'Ganti';

  @override
  String restoreReplaceHint(String code) {
    return '$code ditimpa dengan backup. Disk yang ada saat ini dihapus.';
  }

  @override
  String get restoreTarget => 'Pulihkan sebagai';

  @override
  String restoreTitle(int vmid) {
    return 'Pulihkan backup ke $vmid';
  }

  @override
  String get retention => 'Retensi';

  @override
  String get retentionEmpty => 'Isi minimal satu nilai atau pilih “Simpan semua”.';

  @override
  String get retentionFromStorage => 'Setelan storage';

  @override
  String get retentionHint => 'Aturan retensi menentukan arsip lama mana yang dihapus Proxmox setelah setiap eksekusi.';

  @override
  String get retentionKeepAll => 'Simpan semua';

  @override
  String get retentionOwn => 'Retensi khusus untuk job ini';

  @override
  String get retry => 'Coba lagi';

  @override
  String get rollback => 'Rollback';

  @override
  String get rollbackBody =>
      'Semua perubahan sejak snapshot ini akan hilang. Guest yang sedang berjalan dihentikan untuk rollback.';

  @override
  String rollbackDone(String snapshot) {
    return 'Rollback ke $snapshot selesai';
  }

  @override
  String get rollbackHint => 'Kembali ke kondisi ini';

  @override
  String rollbackTitle(String name, String snapshot) {
    return 'Rollback $name ke $snapshot?';
  }

  @override
  String get rootDisk => 'Storage untuk disk root';

  @override
  String get rootPassword => 'Kata sandi root';

  @override
  String get rstActive => 'Memulai ulang …';

  @override
  String rstBlockAccess(String privilege, String path) {
    return 'Login ini tidak boleh memulai ulang. Administrator dapat memberi hak $privilege untuk $path di Proxmox pada Datacenter → Permissions.';
  }

  @override
  String get rstBlockBusy =>
      'Paket sedang dipasang di sana, atau sebuah program meminta agar tidak dimatikan. Mulai ulang sekarang dapat merusak sistem.';

  @override
  String rstBlockLock(String lock) {
    return 'Dikunci oleh Proxmox ($lock). Tunggu sampai operasi selesai.';
  }

  @override
  String get rstBlockOther => 'Mulai ulang sudah berjalan di sini.';

  @override
  String get rstBlockStopped => 'Tidak sedang berjalan, jadi tidak ada yang perlu dimulai ulang.';

  @override
  String rstBlockUpdate(String names) {
    return 'Pembaruan sedang dipasang: $names. Tunggu sampai selesai.';
  }

  @override
  String get rstBody =>
      'Sistem dimatikan secara teratur lalu dinyalakan lagi. Layanan di dalamnya tidak tersedia sesaat. Tidak ada yang dipaksa.';

  @override
  String get rstBodyCt =>
      'Kontainer dimatikan dengan tertib lalu dimulai lagi. Layanannya tidak tersedia sebentar. Tidak ada yang dipaksa: jika tidak mau mati, kamu yang memutuskan.';

  @override
  String get rstCanClose => 'Kamu bisa menutup ini. Statusnya tetap terlihat di halaman sistem.';

  @override
  String get rstCheckAgain => 'Periksa lagi';

  @override
  String get rstChecking => 'Memeriksa apa yang sedang berjalan …';

  @override
  String get rstConsent => 'Tetap mulai ulang dan hentikan ini';

  @override
  String get rstDone => 'Sudah dimulai ulang';

  @override
  String rstDoneHint(String name) {
    return '$name sudah kembali. Mulai ulang terkonfirmasi.';
  }

  @override
  String get rstFailed => 'Tidak dimulai ulang';

  @override
  String get rstFailedHint => 'Mulai ulang tidak berhasil.';

  @override
  String get rstForce => 'Matikan paksa dan mulai ulang …';

  @override
  String rstForceBody(String name) {
    return 'Ini seperti mencabut stekernya: data $name yang belum disimpan hilang dan basis data bisa rusak. Setelah itu Proxmox menyalakannya lagi.';
  }

  @override
  String get rstForceNow => 'Matikan paksa dan mulai ulang sekarang';

  @override
  String get rstGuestsBusy =>
      'Perangkat lunak sedang dipasang di salah satu kontainernya. Mulai ulang akan menghentikannya.';

  @override
  String get rstHangs => 'Kontainer tidak mau mati';

  @override
  String rstHangsHint(String name) {
    return '$name masih berjalan saat terakhir dilihat; tidak ada yang dipaksa. Selama mulai ulang menunggu, Proxmox mengunci kontainer untuk operasi lain seperti backup.';
  }

  @override
  String rstInhibited(String name) {
    return '“$name” meminta agar tidak dimatikan sekarang.';
  }

  @override
  String get rstKeepWaiting => 'Tetap menunggu';

  @override
  String rstManaged(String names) {
    return 'Dalam ketersediaan tinggi. Klaster yang memutuskan apakah dipindah atau dimulai ulang: $names';
  }

  @override
  String get rstNodeBody =>
      'Proxmox mematikan instans yang berjalan dan memulai ulang host. Instans yang tidak mati tepat waktu (biasanya 3 menit) dimatikan paksa oleh Proxmox. Setelah itu instans yang ditandai “mulai saat boot” dinyalakan. Sampai saat itu semua di dalamnya tidak tersedia.';

  @override
  String get rstNotRestarted => 'Kemungkinan tidak dimulai ulang';

  @override
  String get rstNotRestartedHint =>
      'Tidak ada jawaban yang jelas dan sistem tetap berjalan. Permintaan tidak dikirim lagi.';

  @override
  String get rstNow => 'Mulai ulang sekarang';

  @override
  String get rstOffline => 'Memulai ulang …';

  @override
  String get rstOfflineHint =>
      'Koneksi terputus. Itu normal saat memulai ulang. Aplikasi terus memeriksa dan memberi tahu saat sistem kembali.';

  @override
  String get rstOverdue =>
      'Ini lebih lama dari biasanya. Aplikasi terus memeriksa. Jika tidak ada perubahan, periksa mesinnya langsung: layar, daya, jaringan.';

  @override
  String get rstQuorum =>
      'Tanpa node ini klaster kemungkinan kehilangan mayoritas. Sampai node kembali, node lain tidak dapat memulai atau mengubah apa pun.';

  @override
  String get rstRecheck => 'Keadaan berubah sejak pemeriksaan. Mohon lihat sekali lagi.';

  @override
  String get rstRequesting => 'Meminta mulai ulang …';

  @override
  String get rstSignIn => 'Masuk untuk melihat hasilnya';

  @override
  String get rstSignInHint => 'Kata sandi host SSH ini tidak disimpan, jadi aplikasi tidak dapat memeriksa sendiri.';

  @override
  String get rstStayedOff => 'Sudah mati, tetapi tidak dimulai lagi';

  @override
  String rstStayedOffHint(String name) {
    return '$name mati. Tugas terakhirnya di Proxmox menunjukkan alasannya. Kamu bisa memulainya di halamannya.';
  }

  @override
  String rstStaysOff(String names) {
    return 'Ini tidak menyala lagi dengan sendirinya: $names';
  }

  @override
  String rstStaysOffUnknown(String names) {
    return 'Tidak dapat dipastikan apakah ini akan menyala lagi: $names';
  }

  @override
  String get rstStopping => 'Mematikan …';

  @override
  String get rstStoppingHint => 'Layanan dihentikan secara teratur, lalu sistem menyala lagi.';

  @override
  String get rstStoppingNodeHint => 'Instance dimatikan terlebih dahulu. Ini bisa memakan waktu beberapa menit.';

  @override
  String rstTarget(String name) {
    return '$name diminta memulai ulang.';
  }

  @override
  String rstTasks(String tasks) {
    return 'Sedang berjalan: $tasks';
  }

  @override
  String get rstTasksPartly =>
      'Login ini mungkin tidak melihat semua tugas yang berjalan. Pastikan tidak ada pencadangan atau migrasi yang berjalan.';

  @override
  String rstTitle(String name) {
    return 'Mulai ulang $name?';
  }

  @override
  String get rstUnreachable => 'Belum dapat dijangkau lagi';

  @override
  String get rstUnreachableHint =>
      'Sistem terputus dan tidak kembali selama aplikasi memeriksa. Periksa mesinnya langsung: layar, daya, jaringan.';

  @override
  String get rstWithdraw => 'Batalkan mulai ulang';

  @override
  String get rstWithdrawn => 'Mulai ulang dibatalkan';

  @override
  String rstWithdrawnHint(String name) {
    return '$name sudah diminta mati sebelumnya, jadi masih bisa mati nanti. Aplikasi tidak akan menyalakannya lagi dengan sendirinya.';
  }

  @override
  String runningCount(int count) {
    return '$count berjalan';
  }

  @override
  String get saConnections => 'Koneksi';

  @override
  String get saEmpty => 'Siapkan koneksi pertama Anda: ke server, NAS, cloud, atau folder di ponsel ini.';

  @override
  String get saProxmoxHint => 'Menambahkan node, container, VM, beban, dan backup';

  @override
  String get saSystemsEmpty => 'Sistem yang Anda jangkau melalui SSH muncul di sini.';

  @override
  String get sameStorage => 'Storage yang sama dengan sumbernya';

  @override
  String get save => 'Simpan';

  @override
  String get saveAndTest => 'Uji & simpan';

  @override
  String get saveChanges => 'Simpan perubahan';

  @override
  String saveConfigTitle(String name) {
    return 'Simpan konfigurasi $name';
  }

  @override
  String saveInterfaceTitle(String key, String name) {
    return 'Simpan $key milik $name';
  }

  @override
  String get savedCommands => 'Perintah tersimpan';

  @override
  String get savedCommandsEmpty => 'Belum ada perintah tersimpan.';

  @override
  String get savedCommandsHint =>
      'Perintah hanya diketikkan, tidak pernah dijalankan. Periksa, lalu tekan Enter sendiri.';

  @override
  String get schedulePresetDaily => 'Setiap hari 03:00';

  @override
  String get schedulePresetSixHours => 'Setiap 6 jam';

  @override
  String get schedulePresetWeekdays => 'Sen–Jum 03:00';

  @override
  String get schedulePresetWeekly => 'Hari Minggu 03:00';

  @override
  String get seabiosHint => 'BIOS klasik; bekerja dengan hampir semua OS';

  @override
  String get searchTemplates => 'Cari template';

  @override
  String secondsShort(int seconds) {
    return '$seconds dtk';
  }

  @override
  String get secretRequired => 'Masukkan secret token';

  @override
  String get secretsStoredLocally =>
      'Kredensial hanya disimpan terenkripsi di perangkat ini dan hanya dikirim ke server ini.';

  @override
  String serverAdded(String name) {
    return '$name ditambahkan';
  }

  @override
  String get serverChangedAbort => 'Server yang aktif telah berubah. Tidak ada tindakan yang dilakukan.';

  @override
  String get serverNameHelper => 'Opsional – secara default memakai nama cluster atau node';

  @override
  String get serverNameLabel => 'Nama tampilan';

  @override
  String get serverSaved => 'Server disimpan';

  @override
  String get serversTitle => 'Server';

  @override
  String get sessionConnecting => 'Menghubungkan …';

  @override
  String sessionConnectingTo(String name) {
    return 'Menghubungkan ke $name …';
  }

  @override
  String get sessionLoginRequired => 'Perlu login';

  @override
  String get sessionOffline => 'Tidak terhubung';

  @override
  String get settingsAbout => 'Tentang';

  @override
  String get settingsAppUpdates => 'Pembaruan aplikasi';

  @override
  String get settingsAppearance => 'Tampilan';

  @override
  String get settingsData => 'Data';

  @override
  String get settingsGeneral => 'Umum';

  @override
  String get settingsSecurity => 'Keamanan';

  @override
  String get shAdd => 'Tambah koneksi';

  @override
  String get shAddressInvalid => 'Alamat ini tidak valid';

  @override
  String get shAllGood => 'Semua berfungsi: koneksi, proses masuk, dan file.';

  @override
  String get shAppPassword => 'Kata sandi aplikasi';

  @override
  String get shAppPasswordHelp => 'Di Nextcloud pada Setelan › Keamanan. Kamu bisa mencabutnya di sana kapan saja.';

  @override
  String get shBrowser => 'Masuk lewat browser';

  @override
  String get shBrowserHint =>
      'Nextcloud lalu membuat kata sandi khusus untuk aplikasi ini, juga dengan dua faktor. Aplikasi tidak pernah melihat kata sandi aslimu.';

  @override
  String get shBrowserPinned =>
      'Browser Anda tidak mengenal sertifikat ini dan akan memberi peringatan. Bandingkan di sana dengan sidik jari yang Anda konfirmasi sebelum memasukkan kata sandi. Atau buat sendiri kata sandi aplikasi di Nextcloud dan masukkan di sini.';

  @override
  String get shBrowserWaiting => 'Menunggu kamu mengizinkan akses di browser …';

  @override
  String get shByHand => 'Masukkan kata sandi aplikasi sendiri';

  @override
  String get shCertConfirmed => 'Sertifikat yang kamu konfirmasi';

  @override
  String get shCertForget => 'Lupakan sertifikat';

  @override
  String get shConnectSave => 'Hubungkan dan simpan';

  @override
  String get shDavAddress => 'Alamat';

  @override
  String get shDavAddressHelp => 'Untuk Nextcloud cukup alamat yang kamu buka di browser.';

  @override
  String get shDelete => 'Hapus koneksi';

  @override
  String get shDeleteBody =>
      'Hanya koneksi yang disimpan di aplikasi ini beserta kata sandinya yang hilang. Tidak ada satu file pun yang dihapus.';

  @override
  String get shDeleteDevice => 'Lepas folder';

  @override
  String get shDeleteDeviceBody => 'Aplikasi melepaskan aksesnya ke folder ini. File tetap di tempatnya.';

  @override
  String get shDiagnose => 'Periksa koneksi';

  @override
  String get shDomain => 'Domain';

  @override
  String get shDomainHelp => 'Hanya untuk akun domain Windows';

  @override
  String get shEdit => 'Edit koneksi';

  @override
  String get shEncrypted => 'Hanya dengan enkripsi';

  @override
  String get shEncryptedHint =>
      'Menolak server tanpa enkripsi SMB 3. Tanpa opsi ini, isi selalu terlindung dari perubahan, dan dienkripsi jika server mampu.';

  @override
  String get shErrAccount => 'Akun tidak boleh masuk';

  @override
  String get shErrAccountHint =>
      'Akun terkunci, dinonaktifkan, atau kata sandinya harus diganti dulu. Itu hanya bisa diatasi di server.';

  @override
  String get shErrBusy => 'Terlalu banyak percobaan';

  @override
  String get shErrBusyHint => 'Server meminta menunggu. Coba lagi beberapa menit lagi.';

  @override
  String get shErrCert => 'Sertifikat tidak tepercaya';

  @override
  String get shErrCertHint =>
      'Bukan yang kamu konfirmasi, atau tidak ada yang menjaminnya. Jika bukan kamu yang menggantinya, jangan terhubung. Kamu bisa melihatnya di setelan koneksi.';

  @override
  String get shErrFolder => 'Folder tidak bisa dijangkau';

  @override
  String get shErrFolderHint =>
      'Folder dipindah atau dihapus, kartu memori dilepas, atau Android mencabut izinnya. Pilih folder lagi.';

  @override
  String get shErrForbidden => 'Tidak ada akses';

  @override
  String get shErrForbiddenHint => 'Proses masuk berhasil, tetapi pengguna ini tidak boleh membukanya.';

  @override
  String get shErrGuest => 'Hanya masuk sebagai tamu';

  @override
  String get shErrGuestHint =>
      'Server tidak mengenal pengguna ini dan akan memasukkanmu sebagai tamu tanpa perlindungan. Periksa nama pengguna.';

  @override
  String get shErrLostHint => 'Koneksi terputus. Coba lagi.';

  @override
  String get shErrMaintenance => 'Server sedang dalam pemeliharaan';

  @override
  String get shErrMaintenanceHint => 'Coba lagi setelah selesai.';

  @override
  String get shErrMissing => 'Tidak ditemukan di server';

  @override
  String get shErrMissingHint => 'Folder bersama atau alamat itu tidak ada di server. Periksa penulisannya.';

  @override
  String get shErrMoved => 'Server mengalihkan aplikasi ke tempat lain';

  @override
  String get shErrMovedHint =>
      'Aplikasi tidak mengikutinya agar kata sandimu hanya sampai ke alamat yang kamu masukkan. Masukkan alamat akhirnya.';

  @override
  String get shErrOld => 'Hanya SMB 1';

  @override
  String get shErrOldHint =>
      'Server ini hanya menawarkan SMB 1 yang usang dan tidak aman. Aktifkan SMB 2 atau 3 di server.';

  @override
  String get shErrPassword => 'Perlu kata sandi';

  @override
  String get shErrPasswordHint => 'Tidak ada kata sandi tersimpan untuk koneksi ini.';

  @override
  String get shErrPlain => 'Server tidak mengenkripsi';

  @override
  String get shErrPlainHint =>
      'Kamu meminta enkripsi, tetapi server ini tidak menawarkannya. Aktifkan di sana, atau ubah di koneksi ini.';

  @override
  String get shErrService => 'Yang menjawab di sana bukan layanan ini';

  @override
  String get shErrServiceHint => 'Server terjangkau tetapi tidak memakai protokol ini. Periksa alamat dan port.';

  @override
  String get shErrSignInHint => 'Server menolak nama pengguna dengan kata sandi ini.';

  @override
  String get shErrTampered => 'Ada yang diubah di perjalanan';

  @override
  String get shErrTamperedHint =>
      'Sebuah jawaban tidak memiliki tanda tangan yang benar. Aplikasi memutus koneksi. Jika terulang, mungkin ada yang mengganggu.';

  @override
  String get shErrUnsafe => 'Koneksi aman tidak memungkinkan';

  @override
  String get shErrUnsafeHint =>
      'Aplikasi dan server tidak menyepakati metode yang aman. Aplikasi tidak menerima yang lebih rendah.';

  @override
  String shExists(String name) {
    return '$name sudah disiapkan';
  }

  @override
  String shFactEncrypted(String dialect) {
    return '$dialect, terenkripsi';
  }

  @override
  String shFactOpen(String dialect) {
    return '$dialect, tanpa perlindungan (tamu)';
  }

  @override
  String shFactSigned(String dialect) {
    return '$dialect, terlindung dari perubahan, tetapi tidak terenkripsi';
  }

  @override
  String get shFindAgain => 'Cari lagi';

  @override
  String get shFindAway =>
      'Aplikasi hanya mencari di sistem Proxmox jika Proxmox dijangkau lewat alamat privat, di rumah atau lewat VPN.';

  @override
  String shFindCount(int count) {
    return '$count ditemukan di Proxmox';
  }

  @override
  String get shFindKnown => 'sudah disiapkan';

  @override
  String get shFindNone => 'Tidak ditemukan di Proxmox. Masukkan alamatnya sendiri.';

  @override
  String get shFindNoneCloud => 'Tidak ditemukan di Proxmox. Masukkan alamat yang Anda buka di browser.';

  @override
  String get shFindRunning => 'Memeriksa sistem Proxmox yang berjalan …';

  @override
  String get shFindUnsure => 'Belum dipastikan: periksa sertifikat dulu';

  @override
  String get shFolderAgain => 'Pilih folder lagi';

  @override
  String get shFolderOther =>
      'Folder ini milik aplikasi lain. Pilih yang ada di penyimpanan internal, kartu memori, atau drive USB.';

  @override
  String get shGroup => 'Folder bersama dan cloud';

  @override
  String get shGroupDevice => 'Ponsel ini';

  @override
  String get shGuest => 'Tanpa pengguna (tamu)';

  @override
  String get shGuestHint =>
      'Tamu tidak terlindungi: siapa pun di jaringan yang sama bisa membaca atau mengubah yang dikirim. Hanya untuk file yang memang publik.';

  @override
  String get shHomeEmpty =>
      'Kelola file server, NAS, dan cloud-mu di sini, juga folder di ponsel ini: lewat SSH, SMB, WebDAV, atau Proxmox.';

  @override
  String get shHttpsOnly => 'Hanya https:// – jika tidak, siapa pun di jalur bisa membaca kata sandimu.';

  @override
  String get shKindDav => 'Nextcloud atau WebDAV';

  @override
  String get shKindDavHint => 'Penyimpanan cloud lewat HTTPS';

  @override
  String get shKindDevice => 'Folder di ponsel ini';

  @override
  String get shKindDeviceHint => 'Kamu memilihnya di Android. Aplikasi tidak melihat yang lain.';

  @override
  String get shKindProxmox => 'Sistem Proxmox (SSH)';

  @override
  String get shKindProxmoxHint => 'Node, mesin virtual, atau kontainer';

  @override
  String get shKindSmb => 'Folder jaringan (SMB)';

  @override
  String get shKindSmbHint => 'NAS, Samba, atau Windows';

  @override
  String get shKindSsh => 'Server SSH (manual)';

  @override
  String get shKindSshHint => 'File dan terminal server Linux, NAS, atau VPS';

  @override
  String get shMore => 'Opsi lainnya';

  @override
  String shNameNotHere(String chars) {
    return 'Tidak bisa di sistem ini: $chars, nama seperti CON, serta titik atau spasi di akhir';
  }

  @override
  String get shNeedsPassword => 'Tanpa kata sandi tersimpan, sinkronisasi latar belakang tidak bisa.';

  @override
  String get shNoTrash => 'Di sini tidak ada tempat sampah yang bisa dipakai aplikasi ini. Yang dihapus akan hilang.';

  @override
  String get shNoTrashCloud =>
      'Aplikasi tidak bisa memastikan apakah server menyimpan file terhapus di tempat sampahnya. Jangan mengandalkannya.';

  @override
  String get shPassword => 'Kata sandi';

  @override
  String get shPlaceRoot => 'Semua file';

  @override
  String get shPlaceShares => 'Semua folder bersama';

  @override
  String get shSaveAnyway => 'Simpan tanpa koneksi';

  @override
  String get shSaved => 'Koneksi disimpan';

  @override
  String get shServer => 'Server';

  @override
  String get shShares => 'Folder bersama lainnya';

  @override
  String get shSharesHelp => 'Nama dipisah koma, jika server tidak menampilkannya sendiri';

  @override
  String get shSmbAddressHelp =>
      'Nama atau alamat, bisa juga \\\\nas\\folder. Setelah masuk, Anda melihat semua folder berbagi.';

  @override
  String get shStepCertificate => 'Sertifikat';

  @override
  String get shStepFiles => 'File ditampilkan';

  @override
  String get shStepSafe => 'Koneksi aman disepakati';

  @override
  String get shStepService => 'WebDAV menjawab';

  @override
  String get shUser => 'Nama pengguna';

  @override
  String get shWhat => 'Apa yang ingin kamu tambahkan?';

  @override
  String get sharedStorage => 'Storage bersama';

  @override
  String get showAll => 'Tampilkan semua';

  @override
  String get showInstances => 'Tampilkan instans';

  @override
  String get showMore => 'Tampilkan lainnya';

  @override
  String get showPassword => 'Tampilkan';

  @override
  String get size => 'Ukuran';

  @override
  String get smartFailing => 'Di bawah batas';

  @override
  String get smartNone => 'Drive ini tidak memberikan nilai SMART, atau akun tidak boleh membacanya.';

  @override
  String smartRow(String value, String worst, String limit) {
    return 'Nilai $value · terburuk $worst · batas $limit';
  }

  @override
  String get smartTitle => 'Nilai SMART';

  @override
  String get snapshotBase => 'basis saat ini';

  @override
  String snapshotCreateTitle(String snapshot, String name) {
    return 'Snapshot $snapshot dari $name';
  }

  @override
  String snapshotCreated(String snapshot) {
    return 'Snapshot $snapshot dibuat';
  }

  @override
  String snapshotDeleted(String snapshot) {
    return 'Snapshot $snapshot dihapus';
  }

  @override
  String get snapshots => 'Snapshot';

  @override
  String get sockets => 'Socket CPU';

  @override
  String get socketsHint => 'Biasanya 1';

  @override
  String get sortBy => 'Urutkan';

  @override
  String get sortCpu => 'Penggunaan CPU';

  @override
  String get sortFavorites => 'Urutkan favorit';

  @override
  String get sortFavoritesHint => 'Seret gagangnya atau gunakan panah untuk memindahkan entri.';

  @override
  String get sortId => 'ID';

  @override
  String get sortMemory => 'Penggunaan memori';

  @override
  String get sortName => 'Nama';

  @override
  String get sourceCode => 'Kode sumber';

  @override
  String get sourceCodeHint => 'GitHub · Apache-2.0';

  @override
  String get spaceFull => 'Hampir penuh';

  @override
  String get spaceMayNotFit => 'Berikutnya mungkin tak muat';

  @override
  String get spaceNearlyFull => 'Mulai penuh';

  @override
  String get sshAddHost => 'Tambah host SSH';

  @override
  String get sshAddHostHint => 'SSH langsung dengan kata sandi atau kunci';

  @override
  String get sshAddressManual => 'Masukkan alamat lain';

  @override
  String get sshAuthFailedHint =>
      'Server menolak nama pengguna, kata sandi, atau kunci. Banyak sistem hanya mengizinkan “root” dengan kunci: gunakan kunci atau pengguna lain.';

  @override
  String get sshAuthentication => 'Login';

  @override
  String get sshConnect => 'Hubungkan';

  @override
  String get sshConnection => 'Koneksi';

  @override
  String get sshConnectionHint =>
      'Periksa nama host, port, dan jaringan. SSH harus dapat dijangkau dari ponsel ini (mis. lewat VPN).';

  @override
  String get sshDelete => 'Hapus koneksi SSH';

  @override
  String sshDeleteContainers(String names) {
    return 'Kontainer ini dibuka lewat koneksi tersebut dan kehilangan akses ini: $names.';
  }

  @override
  String sshDeleteHostTitle(String name) {
    return 'Hapus $name?';
  }

  @override
  String get sshDeleteOnly =>
      'Hanya koneksi yang tersimpan di aplikasi ini yang dihapus. Tidak ada yang dihapus di server: tidak ada file, kontainer, atau mesin virtual.';

  @override
  String get sshDeleteSecrets => 'Kata sandi, kunci, dan kunci host yang diingat dihapus dari perangkat ini.';

  @override
  String sshDeleteSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count sesi terminal berakhir.');
    return '$_temp0';
  }

  @override
  String sshDeleteSystems(String systems) {
    return 'Dipakai untuk: $systems. Lain kali Anda memilih koneksi baru di sana.';
  }

  @override
  String sshDeleteTabs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tab terbuka di pengelola file ditutup.',
    );
    return '$_temp0';
  }

  @override
  String sshDeleteTransfers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transfer belum selesai dan dihentikan.',
    );
    return '$_temp0';
  }

  @override
  String sshDeleted(String name) {
    return 'Koneksi $name dihapus';
  }

  @override
  String get sshDemoOnlyHint => 'Host SSH Anda sendiri tersedia setelah Anda beralih ke server sungguhan.';

  @override
  String get sshDemoOnlyTitle => 'Mode demo: hanya host simulasi';

  @override
  String get sshDisplayName => 'Nama tampilan';

  @override
  String get sshEditHost => 'Edit host SSH';

  @override
  String get sshForgetHostKey => 'Lupakan kunci host';

  @override
  String get sshForgetHostKeyBody =>
      'Lakukan ini hanya jika Anda tahu mengapa kuncinya berubah, mis. setelah server diinstal ulang. Anda akan mengonfirmasi kunci yang baru pada koneksi berikutnya.';

  @override
  String get sshForgetHostKeyTitle => 'Lupakan kunci host?';

  @override
  String get sshHostAddress => 'Nama host atau alamat IP';

  @override
  String sshHostExists(String name) {
    return 'Koneksi ini sudah ada: $name';
  }

  @override
  String get sshHostKey => 'Kunci host';

  @override
  String sshHostKeyMismatchHint(String fingerprint) {
    return 'Server menunjukkan kunci yang berbeda ($fingerprint) dari yang Anda konfirmasi. Ini bisa berarti serangan. Koneksi diblokir. Jika Anda menginstal ulang server, lupakan kunci lama di setelan host.';
  }

  @override
  String get sshHostKeyMismatchTitle => 'Kunci host telah berubah';

  @override
  String get sshHostKeyNotPinned => 'Belum dikenal. Anda mengonfirmasinya pada koneksi pertama.';

  @override
  String get sshHostKeyRejectedHint => 'Koneksi tidak dibuka.';

  @override
  String get sshHostKeyRejectedTitle => 'Kunci host tidak dikonfirmasi';

  @override
  String get sshHostKeyUnknown => 'kunci host belum dikonfirmasi';

  @override
  String get sshHostSaved => 'Host SSH disimpan';

  @override
  String get sshKeyInvalid => 'Kunci tidak dapat dibaca';

  @override
  String get sshKeyInvalidHint => 'Periksa kunci privat dan passphrase-nya di setelan host.';

  @override
  String get sshKindNode => 'Host Proxmox';

  @override
  String sshNewHostKeyBody(String address) {
    return 'Ini koneksi pertama ke $address. Server menunjukkan kunci berikut:';
  }

  @override
  String get sshNewHostKeyHint =>
      'Bandingkan dengan output “ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub” di server. Kunci ini diingat dan diperiksa pada setiap koneksi.';

  @override
  String get sshNewHostKeyTitle => 'Kunci host tidak dikenal';

  @override
  String sshNoRouteHint(String host) {
    return 'Ponsel ini tidak berada di jaringan yang sama dengan $host. Di rumah gunakan Wi-Fi, di luar gunakan VPN, dan periksa apakah VPN mencakup alamat ini.';
  }

  @override
  String get sshNoRouteTitle => 'Tidak ada jalur ke alamat ini';

  @override
  String sshNotSshHint(String host) {
    return 'Ada yang menjawab di $host, tetapi bukan SSH. Periksa port: SSH biasanya 22, antarmuka web Proxmox 8006.';
  }

  @override
  String get sshNotSshTitle => 'Ini bukan server SSH';

  @override
  String get sshPassphrase => 'Passphrase';

  @override
  String sshPassphraseFor(String name) {
    return 'Passphrase untuk kunci $name';
  }

  @override
  String get sshPassphraseHint => 'Hanya untuk kunci terenkripsi. Biarkan kosong agar ditanyakan saat menghubungkan.';

  @override
  String get sshPassphraseNeeded => 'Kunci ini memerlukan passphrase';

  @override
  String sshPasswordFor(String address) {
    return 'Kata sandi untuk $address';
  }

  @override
  String get sshPort => 'Port';

  @override
  String get sshPrivateKey => 'Kunci privat';

  @override
  String get sshPrivateKeyHint => 'Tempel kunci dalam format OpenSSH atau PEM (Ed25519, ECDSA, atau RSA).';

  @override
  String get sshPublicKeys => 'Kunci publik SSH (opsional)';

  @override
  String get sshPublicKeysHint => 'Satu kunci per baris, mis. ssh-ed25519 AAAA…';

  @override
  String get sshRefusedHint =>
      'Sistem dapat dijangkau, tetapi tidak ada yang mendengarkan di port ini. Periksa port, dan di sistemnya apakah server SSH terpasang dan berjalan (“systemctl status ssh”). Aplikasi tidak menyalakannya untuk Anda.';

  @override
  String get sshRefusedTitle => 'Tidak ada layanan SSH yang menjawab';

  @override
  String get sshRememberPassword => 'Ingat kata sandi';

  @override
  String get sshRememberPasswordHint => 'Jika tidak, Anda akan ditanya pada setiap koneksi.';

  @override
  String get sshSecretKeep => 'Tersimpan. Biarkan kosong untuk mempertahankannya.';

  @override
  String get sshSecretsStored => 'Kata sandi dan kunci hanya disimpan di keystore perangkat yang terenkripsi.';

  @override
  String sshTimeoutHint(String host) {
    return '$host tidak menjawab. Mungkin mati, diblokir firewall, atau VPN belum aktif.';
  }

  @override
  String get sshTrustAndConnect => 'Percayai dan hubungkan';

  @override
  String sshUnknownNameHint(String host) {
    return 'Tidak ada alamat untuk $host. Periksa ejaannya atau masukkan alamat IP. Beberapa nama hanya dikenal di rumah atau di VPN.';
  }

  @override
  String get sshUnknownNameTitle => 'Nama ini tidak dikenal';

  @override
  String sshWhichAddress(String name) {
    return 'Alamat $name yang mana?';
  }

  @override
  String get sshWhichAddressHint => 'Pilih yang bisa dijangkau ponsel ini, misalnya lewat VPN.';

  @override
  String get stageCertificate => 'Memeriksa sertifikat …';

  @override
  String get stageFinishing => 'Menyelesaikan …';

  @override
  String get stageLogin => 'Sedang login …';

  @override
  String get staleData => 'Menampilkan data terakhir yang diketahui; mungkin sudah usang.';

  @override
  String staleDataSince(String time) {
    return 'Data terakhir yang diketahui dari $time; mungkin sudah usang.';
  }

  @override
  String get startAfterCreate => 'Jalankan setelah dibuat';

  @override
  String get startAfterRestore => 'Jalankan setelah dipulihkan';

  @override
  String get startBackup => 'Mulai backup';

  @override
  String get startDownload => 'Mulai unduhan';

  @override
  String get startOnBoot => 'Jalankan saat boot';

  @override
  String get startOnBootHint => 'Dijalankan otomatis saat node boot';

  @override
  String get statePaused => 'Dijeda';

  @override
  String get stateRunning => 'Berjalan';

  @override
  String get stateStopped => 'Berhenti';

  @override
  String get stateUnknown => 'Tidak diketahui';

  @override
  String get stepAccess => 'Akses';

  @override
  String get stepConfirm => 'Konfirmasi';

  @override
  String get stepGeneral => 'Umum';

  @override
  String get stepMedium => 'Media instalasi';

  @override
  String get stepNetwork => 'Jaringan';

  @override
  String stepOf(int current, int total) {
    return 'Langkah $current dari $total';
  }

  @override
  String get stepResources => 'Sumber daya';

  @override
  String get stepSystem => 'Sistem';

  @override
  String get stepTemplate => 'Template';

  @override
  String stoppedCount(int count) {
    return '$count berhenti';
  }

  @override
  String get storage => 'Storage';

  @override
  String storageFree(String free, String total) {
    return '$free kosong dari $total';
  }

  @override
  String get storageFromBackup => 'Storage seperti di backup';

  @override
  String storageLocalKind(String type) {
    return 'Storage ($type)';
  }

  @override
  String get storageLocations => 'Lokasi storage';

  @override
  String get storageOpen => 'Buka storage';

  @override
  String get storagePbs => 'Proxmox Backup Server';

  @override
  String get storageShared => 'bersama';

  @override
  String get storageTypeDir => 'Direktori';

  @override
  String get swap => 'Swap';

  @override
  String get switchServer => 'Ganti server';

  @override
  String get syAccess => 'Bawa izin';

  @override
  String get syAccessHint => 'Jika tidak, hanya pengguna Anda di sana yang bisa membaca file baru.';

  @override
  String get syAdd => 'Sinkronisasi baru';

  @override
  String syAlarmEmpty(String name) {
    return '$name tidak lagi berisi file. Apakah disk terhubung?';
  }

  @override
  String get syAlarmMany => 'Sangat banyak file akan dihapus. Periksa daftarnya dulu.';

  @override
  String get syBoth => 'Keduanya';

  @override
  String get syBothWays => 'Dua arah';

  @override
  String get syBothWaysHint => 'Perubahan di satu sisi diteruskan ke sisi lain.';

  @override
  String get syBusy => 'Sinkronisasi lain sedang berjalan. Coba lagi sebentar lagi.';

  @override
  String get syCharging => 'Hanya saat mengisi daya';

  @override
  String syComparing(String a, String b) {
    return 'Membandingkan: $a dan $b entri sejauh ini';
  }

  @override
  String get syConfAsk => 'Tanya saya';

  @override
  String get syConfBoth => 'Simpan keduanya';

  @override
  String syConfFrom(String name) {
    return 'Yang dari $name dipertahankan';
  }

  @override
  String get syConfKept => 'Versi yang kalah disimpan di folder “.gatget-removed”, kecuali Anda menghapus permanen.';

  @override
  String get syConfNewer => 'Yang lebih baru dipertahankan';

  @override
  String get syConfirm => 'Benar-benar sinkronkan?';

  @override
  String get syConfirmBody => 'Ini lebih dari sekadar menyalin file baru dan berubah:';

  @override
  String get syConflict => 'Jika file berubah di kedua sisi';

  @override
  String get syConflictBody => 'File ini berbeda di kedua sisi. Versi mana yang dipertahankan?';

  @override
  String syConflicts(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n konflik');
    return '$_temp0';
  }

  @override
  String get syDaily => 'Sekali sehari';

  @override
  String get syDelForever => 'Hapus permanen di sana';

  @override
  String get syDelKeep => 'Pindahkan ke “.gatget-removed” di sana';

  @override
  String get syDelNever => 'Biarkan di sisi lain';

  @override
  String get syDelete => 'Hapus sinkronisasi';

  @override
  String get syDeleteBody => 'File di kedua sisi tetap seperti adanya. Hanya setelan dan riwayat yang hilang.';

  @override
  String get syDeletion => 'Jika file dihapus di satu sisi';

  @override
  String get syDirection => 'Arah';

  @override
  String syDoneDeleted(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n dihapus');
    return '$_temp0';
  }

  @override
  String get syDoneNothing => 'Tidak ada pekerjaan';

  @override
  String syDoneTo(int n, String name) {
    return '$n ke $name';
  }

  @override
  String get syEdit => 'Edit sinkronisasi';

  @override
  String get syEmpty =>
      'Samakan dua folder: di ponsel ini, NAS, cloud, atau server. Tidak ada yang dihapus kecuali Anda memilihnya.';

  @override
  String syEveryHours(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: 'Setiap $n jam', one: 'Setiap jam');
    return '$_temp0';
  }

  @override
  String syEveryMinutes(int n) {
    return 'Setiap $n menit';
  }

  @override
  String get syExchange => 'Ganti file besar yang berubah';

  @override
  String get syExchangeHint =>
      'Di atas 8 MiB file tidak bisa ditimpa dengan aman. File baru menggantikannya: pemilik dan izin tetap, daftar akses (ACL) tidak.';

  @override
  String get syExclude => 'Lewati';

  @override
  String get syExcludeHelp => 'Satu per baris, misalnya *.tmp, cache/ atau foto/raw/*';

  @override
  String get syFilter => 'Yang disertakan';

  @override
  String get syFolderA => 'Folder pertama';

  @override
  String get syFolderB => 'Folder kedua';

  @override
  String get syForAll => 'Untuk semua';

  @override
  String get syHidden => 'Sertakan file tersembunyi';

  @override
  String get syHistory => 'Riwayat';

  @override
  String get syLater => 'Nanti';

  @override
  String get syMaxSize => 'File terbesar (MiB)';

  @override
  String get syNested => 'Satu folder berada di dalam yang lain. Pilih dua yang terpisah.';

  @override
  String get syNever => 'Hanya saat saya ketuk';

  @override
  String get syNeverRan => 'Belum disinkronkan';

  @override
  String get syNoFolders => 'Tidak ada folder di sini';

  @override
  String get syNoLimit => 'Kosong berarti tanpa batas';

  @override
  String get syNotWhole => 'Pilih satu folder, bukan semuanya.';

  @override
  String get syNothing => 'Tidak ada yang perlu dilakukan.';

  @override
  String get syNow => 'Sinkronkan';

  @override
  String syNowOf(String name) {
    return 'Sinkronkan $name';
  }

  @override
  String get syOneWay => 'Satu arah';

  @override
  String get syOneWayHint => 'Folder pertama adalah aslinya dan tidak pernah diubah.';

  @override
  String syOnlyOpen(String name) {
    return '$name diakses melalui server Proxmox-nya. Ini hanya berfungsi saat aplikasi terbuka dan server itu aktif.';
  }

  @override
  String syPairs(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n pasangan folder');
    return '$_temp0';
  }

  @override
  String syPlanBoth(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n file disimpan dalam kedua versi');
    return '$_temp0';
  }

  @override
  String syPlanChanged(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n file berubah ke $name');
    return '$_temp0';
  }

  @override
  String syPlanCompare(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n file berukuran sama dibandingkan');
    return '$_temp0';
  }

  @override
  String syPlanDeleted(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n file akan dihapus di $name');
    return '$_temp0';
  }

  @override
  String syPlanMoved(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n file dipindah ke “.gatget-removed” di $name',
    );
    return '$_temp0';
  }

  @override
  String syPlanNew(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n file baru ke $name');
    return '$_temp0';
  }

  @override
  String get syPreview => 'Pratinjau';

  @override
  String syProgress(String done, String total) {
    return '$done dari $total';
  }

  @override
  String get sySchedule => 'Otomatis';

  @override
  String get syScheduleHint =>
      'Android menentukan kapan tepatnya. Satu proses boleh sepuluh menit; berikutnya melanjutkan. Hal mencurigakan, konflik, dan kata sandi tidak diputuskan tanpa Anda.';

  @override
  String get syScheduled => 'terjadwal';

  @override
  String get syStop => 'Hentikan';

  @override
  String get syStopAlarm => 'Menunggu Anda: ada yang tampak salah';

  @override
  String get syStopCancelled => 'Dihentikan';

  @override
  String get syStopGone => 'Sebuah folder tidak ada';

  @override
  String get syStopLost => 'Koneksi putus; proses berikutnya melanjutkan';

  @override
  String get syStopNoHost => 'Koneksi tidak ada atau servernya tidak aktif';

  @override
  String get syStopOffline => 'Tidak terjangkau';

  @override
  String get syStopSignIn => 'Perlu masuk';

  @override
  String get syStopTooMany => 'Lebih dari 200.000 file; pilih folder yang lebih kecil';

  @override
  String get syStopTrust => 'Server membuktikan diri secara berbeda';

  @override
  String get sySwap => 'Tukar folder';

  @override
  String get syTBroken =>
      'Hanya tertimpa sebagian saat proses terputus, dan belum dapat diperbaiki. Dibiarkan di kedua sisi.';

  @override
  String get syTChanged => 'Berubah sementara itu; lain kali';

  @override
  String get syTDamaged => 'Tidak sampai utuh dan dibuang';

  @override
  String get syTFailed => 'Gagal';

  @override
  String get syTKind => 'Di sini file, di sana folder';

  @override
  String get syTLarge => 'Berubah dan di atas 8 MiB; lihat “Ganti file besar yang berubah”';

  @override
  String get syTLink => 'Tautan; tidak diikuti maupun disalin';

  @override
  String get syTName => 'Sisi lain tidak mengizinkan nama ini';

  @override
  String get syTPermission => 'Tidak diizinkan';

  @override
  String get syTSameName => 'Nama lain hanya berbeda huruf besar-kecil';

  @override
  String get syTUnreadable => 'Tidak bisa dibuka';

  @override
  String get syTab => 'Sinkron';

  @override
  String syTrouble(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n dilewati');
    return '$_temp0';
  }

  @override
  String get syUnmetered => 'Tidak lewat data seluler';

  @override
  String get syUseFolder => 'Gunakan folder ini';

  @override
  String syUsedBy(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n sinkronisasi tidak akan berfungsi lagi');
    return '$_temp0';
  }

  @override
  String get syVerify => 'Periksa setiap file setelah disalin';

  @override
  String get syVerifyHint => 'Membaca kembali yang sudah sampai. Ini memakai data sebanyak itu lagi.';

  @override
  String get syVpnHint => 'Yang hanya bisa dijangkau lewat VPN aplikasi ini disinkronkan saat aplikasi terbuka.';

  @override
  String get syWeekly => 'Sekali seminggu';

  @override
  String get syWhere => 'Di mana foldernya?';

  @override
  String get systemsHint => 'Cari nama, ID, tag, atau node';

  @override
  String get takeSnapshot => 'Buat snapshot';

  @override
  String takeSnapshotOf(String name) {
    return 'Snapshot $name';
  }

  @override
  String get tapBackupToRestore => 'Ketuk backup untuk memulihkannya.';

  @override
  String get targetStorage => 'Storage tujuan';

  @override
  String get taskAptUpdate => 'Perbarui daftar paket';

  @override
  String get taskBackup => 'Backup';

  @override
  String get taskClone => 'Kloning';

  @override
  String get taskConsole => 'Konsol';

  @override
  String get taskContinuesInBackground => 'Tugas tetap berjalan di server jika Anda menutup ini.';

  @override
  String get taskCreate => 'Buat';

  @override
  String get taskDestroy => 'Hapus';

  @override
  String get taskEndedUnknown => 'Berakhir tanpa hasil – periksa log';

  @override
  String taskFailed(String title, String exit) {
    return '“$title” gagal: $exit';
  }

  @override
  String taskFailedStatus(String status) {
    return 'Gagal: $status';
  }

  @override
  String taskFailedTitle(String title) {
    return '“$title” gagal';
  }

  @override
  String get taskLog => 'Log tugas';

  @override
  String get taskLogEmpty => 'Belum ada output log.';

  @override
  String get taskMigrate => 'Migrasi';

  @override
  String get taskOk => 'Berhasil diselesaikan';

  @override
  String get taskReboot => 'Mulai ulang';

  @override
  String get taskRestore => 'Pulihkan';

  @override
  String get taskResult => 'Hasil';

  @override
  String get taskResume => 'Lanjutkan';

  @override
  String get taskRollback => 'Rollback snapshot';

  @override
  String get taskRunning => 'Berjalan…';

  @override
  String get taskShutdown => 'Matikan';

  @override
  String get taskSnapshot => 'Snapshot';

  @override
  String get taskStart => 'Jalankan';

  @override
  String get taskStartAll => 'Jalankan semua';

  @override
  String taskStillRunning(String title) {
    return '“$title” masih berjalan di server';
  }

  @override
  String get taskStop => 'Hentikan';

  @override
  String get taskStopAll => 'Hentikan semua';

  @override
  String taskSucceeded(String title) {
    return '“$title”: selesai';
  }

  @override
  String taskSucceededWithWarnings(String title) {
    return '“$title”: selesai dengan peringatan – periksa log tugas';
  }

  @override
  String get taskSuspend => 'Jeda';

  @override
  String get taskType => 'Jenis';

  @override
  String taskUnknown(String title) {
    return '“$title”: hasil tidak diketahui, periksa log tugas';
  }

  @override
  String taskWarnings(String status) {
    return 'Selesai dengan peringatan: $status';
  }

  @override
  String get tasksHistoryNote =>
      'Menampilkan tugas yang disimpan Proxmox dalam daftar tugas terbarunya (dan, dengan filter node, riwayat tugas node tersebut).';

  @override
  String get tasksTitle => 'Tugas';

  @override
  String get template => 'Template';

  @override
  String get templatesTab => 'Template container';

  @override
  String get terminalCloseSession => 'Tutup sesi';

  @override
  String get terminalClosed => 'Sesi berakhir';

  @override
  String terminalConnecting(String name) {
    return 'Menghubungkan ke $name …';
  }

  @override
  String get terminalCtrlHint => 'Ctrl berlaku untuk tombol berikutnya';

  @override
  String get terminalDuplicate => 'Buka sesi kedua';

  @override
  String get terminalExitFullscreen => 'Keluar dari layar penuh';

  @override
  String get terminalFontBigger => 'Perbesar teks';

  @override
  String get terminalFontSize => 'Ukuran font';

  @override
  String get terminalFontSmaller => 'Perkecil teks';

  @override
  String get terminalFullscreen => 'Layar penuh';

  @override
  String get terminalGaveUp => 'Koneksi terputus. Akan dihubungkan ulang saat jaringan kembali.';

  @override
  String get terminalGraphical => 'Konsol grafis';

  @override
  String get terminalHelp => 'Bantuan terminal';

  @override
  String get terminalHideHint => 'Sembunyikan';

  @override
  String get terminalInterrupt => 'Interupsi (Ctrl+C)';

  @override
  String get terminalIntro =>
      'Buka shell di node atau konsol container yang sedang berjalan. VM membuka konsol grafisnya.';

  @override
  String get terminalIntroSessions =>
      'Sesi tetap terbuka saat kamu memakai tampilan lain. Pengelola file memakai koneksi SSH yang sama.';

  @override
  String get terminalKeyDown => 'Panah bawah';

  @override
  String get terminalKeyLeft => 'Panah kiri';

  @override
  String get terminalKeyRight => 'Panah kanan';

  @override
  String get terminalKeyUp => 'Panah atas';

  @override
  String get terminalKeyboard => 'Tampilkan atau sembunyikan keyboard';

  @override
  String get terminalNewSession => 'Sesi baru';

  @override
  String get terminalNewSessionNotice =>
      'Terhubung kembali. Ini sesi baru; program dari sesi sebelumnya tidak dilanjutkan.';

  @override
  String get terminalNoTargets => 'Tidak ada node atau container berjalan yang tersedia';

  @override
  String terminalNodeShell(String node) {
    return 'Shell di $node';
  }

  @override
  String get terminalNodeShellHint => 'Shell node';

  @override
  String get terminalQuietConfirmed => 'Koneksi berfungsi. Hanya saja, konsol belum mengirim apa pun.';

  @override
  String get terminalQuietGeneric => 'Beberapa sistem baru menampilkan prompt setelah Anda menekan Enter.';

  @override
  String get terminalQuietTitle => 'Terhubung – belum ada output';

  @override
  String get terminalReconnect => 'Hubungkan ulang';

  @override
  String terminalReconnecting(int attempt) {
    return 'Koneksi terputus. Menghubungkan ulang (percobaan $attempt, sesi baru)…';
  }

  @override
  String get terminalRetryNow => 'Coba sekarang';

  @override
  String get terminalSendEnter => 'Kirim Enter';

  @override
  String terminalSessionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count sesi');
    return '$_temp0';
  }

  @override
  String get terminalTitle => 'Terminal';

  @override
  String get terminalWaitingForNetwork => 'Koneksi terganggu, menghubungkan ulang…';

  @override
  String get tfaInvalid => 'Kode tidak diterima';

  @override
  String get tfaRecoveryHint => 'Masukkan salah satu kunci pemulihan Anda.';

  @override
  String get tfaTitle => 'Autentikasi dua faktor';

  @override
  String get tfaTotpHint => 'Masukkan kode dari aplikasi autentikator Anda.';

  @override
  String get tfaUseRecovery => 'Gunakan kunci pemulihan';

  @override
  String get tfaUseTotp => 'Gunakan kode autentikator';

  @override
  String get tfaWebauthnUnsupported =>
      'Akun ini hanya menggunakan WebAuthn/passkey sebagai faktor kedua, yang belum didukung aplikasi ini. Siapkan TOTP di antarmuka web Proxmox atau gunakan token API.';

  @override
  String get themeDark => 'Gelap';

  @override
  String get themeLight => 'Terang';

  @override
  String get themeSystem => 'Sistem';

  @override
  String get themeTitle => 'Tema';

  @override
  String todayAt(String time) {
    return 'Hari ini, $time';
  }

  @override
  String get tokenHelpBody =>
      '1. Di antarmuka web Proxmox, buka Datacenter → Permissions → API Tokens → Add.\n2. Pilih pengguna (mis. root@pam) dan ID token (mis. gatget).\n3. Salin secret-nya – hanya ditampilkan satu kali.\n4. Jika privilege separation aktif, beri token sebuah role di Datacenter → Permissions, mis. PVEAuditor (hanya-baca) atau PVEVMUser (tindakan daya dan konsol).\n\nID token berbentuk user@realm!tokenid.';

  @override
  String get tokenHelpTitle => 'Bagaimana cara membuat token API?';

  @override
  String get tokenIdInvalid => 'Format: user@realm!tokenid';

  @override
  String get tokenIdLabel => 'ID token';

  @override
  String get tokenSecretLabel => 'Secret';

  @override
  String get trademarkNote =>
      'Proxmox® adalah merek dagang terdaftar milik Proxmox Server Solutions GmbH. GATGET Node adalah proyek open source independen dan tidak berafiliasi dengannya.';

  @override
  String get tryDemo => 'Coba demo';

  @override
  String get type => 'Jenis';

  @override
  String get typeContainer => 'Container (LXC)';

  @override
  String typeToConfirm(String value) {
    return 'Ketik $value untuk mengonfirmasi';
  }

  @override
  String get typeVm => 'Mesin virtual (QEMU)';

  @override
  String get uefiHint => 'Firmware modern; menambahkan disk EFI';

  @override
  String get uniqueMac => 'Alamat MAC baru';

  @override
  String get uniqueMacHint => 'Mencegah konflik jika instans aslinya tetap berjalan';

  @override
  String get unprivileged => 'Unprivileged';

  @override
  String get unprivilegedContainer => 'Container unprivileged';

  @override
  String get unprivilegedHint => 'Disarankan: root di container bukan root di host';

  @override
  String updatedMinutesAgo(int minutes) {
    return 'Diperbarui $minutes mnt lalu';
  }

  @override
  String updatedSecondsAgo(int seconds) {
    return 'Diperbarui $seconds dtk lalu';
  }

  @override
  String get updatesAndroidOnly => 'Pembaruan hanya dapat diinstal di aplikasi Android.';

  @override
  String get updatesAutoHint => 'Paling banyak sekali sehari saat aplikasi dibuka. Nonaktif secara default.';

  @override
  String get updatesAutoTitle => 'Periksa otomatis';

  @override
  String updatesAvailable(String version) {
    return 'Versi $version tersedia';
  }

  @override
  String updatesAvailableShort(String version) {
    return '$version tersedia';
  }

  @override
  String updatesBuild(String code) {
    return 'Build $code';
  }

  @override
  String get updatesCertificate => 'Sertifikat penandatanganan';

  @override
  String get updatesCheckNow => 'Periksa sekarang';

  @override
  String get updatesCheckPackage => 'ID aplikasi sama';

  @override
  String get updatesCheckSha => 'SHA-256 cocok dengan checksum yang dipublikasikan';

  @override
  String get updatesCheckSignature => 'Ditandatangani dengan sertifikat yang terinstal';

  @override
  String get updatesCheckVersion => 'Build lebih baru (versionCode)';

  @override
  String get updatesChecking => 'Memeriksa…';

  @override
  String get updatesChecksTitle => 'Pemeriksaan sebelum menginstal';

  @override
  String updatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count pembaruan');
    return '$_temp0';
  }

  @override
  String updatesDownload(String size) {
    return 'Unduh dan verifikasi ($size)';
  }

  @override
  String get updatesDownloadFailed => 'Unduhan gagal. Coba lagi.';

  @override
  String get updatesDownloading => 'Mengunduh…';

  @override
  String get updatesFailed => 'Pemeriksaan pembaruan gagal. Periksa koneksi dan coba lagi.';

  @override
  String get updatesInstall => 'Instal';

  @override
  String get updatesInstallFailed => 'Penginstal sistem tidak dapat dibuka.';

  @override
  String get updatesInstallHint => 'Android akan meminta konfirmasi. Server dan setelan tetap tersimpan.';

  @override
  String get updatesInstalled => 'Terinstal';

  @override
  String get updatesIntro =>
      'Pemeriksaan pembaruan menanyakan rilis terbaru ke GitHub, tanpa akun atau token. GitHub melihat alamat IP Anda, seperti halnya situs web mana pun; tidak ada hal lain yang dikirim.';

  @override
  String updatesLastChecked(String time) {
    return 'Terakhir diperiksa: $time';
  }

  @override
  String get updatesNeedsPermission =>
      'Izinkan GATGET Node menginstal aplikasi di setelan Android, lalu ketuk Instal lagi.';

  @override
  String get updatesNoApk => 'Rilis ini tidak berisi APK.';

  @override
  String get updatesNoPublicRelease =>
      'Tidak ditemukan rilis publik. Selama repositori bersifat privat, aplikasi tidak dapat melihat rilis tanpa kredensial, dan aplikasi tidak pernah menyimpannya. Untuk saat ini, instal build uji secara manual.';

  @override
  String get updatesOpenRelease => 'Buka halaman rilis';

  @override
  String get updatesRateLimited => 'Batas GitHub untuk permintaan anonim telah tercapai. Coba lagi satu jam lagi.';

  @override
  String get updatesRejected => 'APK ini tidak ditawarkan untuk diinstal.';

  @override
  String get updatesSignatureMismatch =>
      'APK ini ditandatangani dengan sertifikat yang berbeda dari aplikasi yang terinstal. Android hanya mau menginstalnya setelah aplikasi dihapus instalannya, dan itu menghapus server dan setelan Anda.';

  @override
  String get updatesSubtitle => 'Cari versi baru di GitHub';

  @override
  String get updatesUnreadable => 'Android tidak dapat membaca APK atau tanda tangannya.';

  @override
  String get updatesUpToDate => 'GATGET Node sudah versi terbaru.';

  @override
  String get updatesVerified => 'Semua pemeriksaan lolos.';

  @override
  String get updatesVerifying => 'Memverifikasi…';

  @override
  String get uptime => 'Uptime';

  @override
  String uptimeLabel(String uptime) {
    return 'Uptime $uptime';
  }

  @override
  String usedOf(String used, String total) {
    return '$used dari $total terpakai';
  }

  @override
  String get usernameHelper => 'Beserta realm, mis. root@pam atau admin@pve';

  @override
  String get usernameLabel => 'Nama pengguna';

  @override
  String get usernameRequired => 'Masukkan nama pengguna';

  @override
  String get vChecksum => 'Checksum tidak cocok dengan algoritme yang dipilih';

  @override
  String get vCidr => 'Gunakan alamat/prefiks, mis. 192.168.1.20/24';

  @override
  String get vFileName => 'Nama atau ekstensi file tidak valid';

  @override
  String get vHostname => 'Hanya huruf, angka, dan tanda hubung; tidak boleh ada tanda hubung di awal atau akhir';

  @override
  String get vHttpsOnly => 'Hanya URL HTTPS yang diizinkan';

  @override
  String get vIp => 'Bukan alamat IP yang valid';

  @override
  String get vNewline => 'Pergantian baris tidak diizinkan';

  @override
  String get vOutOfRange => 'Nilai di luar rentang';

  @override
  String get vPasswordMismatch => 'Kata sandi tidak sama';

  @override
  String vPasswordShort(int min) {
    return 'Minimal $min karakter';
  }

  @override
  String vRange(int min, int max) {
    return 'Diizinkan: $min – $max';
  }

  @override
  String get vRequired => 'Wajib diisi';

  @override
  String get vSnapshotName => 'Awali dengan huruf; hanya huruf, angka, - dan _';

  @override
  String get vSshKey => 'Bukan kunci publik SSH yang valid (satu per baris)';

  @override
  String get vTooLong => 'Terlalu panjang';

  @override
  String get vUrl => 'Bukan URL yang valid';

  @override
  String get vUserName => 'Tanpa spasi, karakter kontrol, atau @';

  @override
  String get vVmidTaken => 'ID ini sudah digunakan';

  @override
  String get verified => 'Terverifikasi';

  @override
  String get verifyFailed => 'Verifikasi gagal';

  @override
  String get verifyNone => 'Belum diverifikasi';

  @override
  String get verifyNotSupported => 'Arsip ada';

  @override
  String get vlanAware => 'VLAN-aware';

  @override
  String get vlanTag => 'Tag VLAN (opsional)';

  @override
  String get vlanTagHint => 'Biarkan kosong untuk lalu lintas tanpa tag';

  @override
  String get vmConsoleDemo => 'Konsol grafis VM tidak tersedia di demo.';

  @override
  String vmCreated(String name) {
    return 'VM $name dibuat';
  }

  @override
  String get vmDefaultsHint =>
      'Menggunakan tipe CPU x86-64-v2-AES dan VirtIO SCSI single, seperti di antarmuka web Proxmox.';

  @override
  String vmDiskHint(String bus) {
    return 'Bus: $bus';
  }

  @override
  String get vmHotplugHint =>
      'Untuk VM yang berjalan, perubahan CPU dan memori memerlukan dukungan hotplug; jika tidak ada, perubahan berlaku setelah mulai ulang berikutnya.';

  @override
  String get vmNameHint => 'mis. win11-test';

  @override
  String get vmNetworkHint => 'VM mengatur alamat IP-nya sendiri (DHCP atau di dalam guest).';

  @override
  String get vmSnapshotHint =>
      'Snapshot membutuhkan disk qcow2 atau storage yang mendukung snapshot. Snapshot tidak menggantikan backup.';

  @override
  String get vmid => 'ID (VMID)';

  @override
  String get vmidHint => 'Disarankan oleh server; harus unik di dalam cluster';

  @override
  String vncConnecting(String name) {
    return 'Menghubungkan ke $name …';
  }

  @override
  String get vncCtrlAltDel => 'Kirim Ctrl+Alt+Del';

  @override
  String get vncEnded => 'Konsol ditutup';

  @override
  String get vncHelp =>
      'Ketuk untuk klik, tahan untuk klik kanan, tahan lalu geser untuk menyeret. Gunakan dua jari untuk zoom.';

  @override
  String get vncKeyboard => 'Keyboard';

  @override
  String get vncLayout => 'Tata letak keyboard di VM';

  @override
  String get vncLayoutDe => 'Jerman';

  @override
  String get vncLayoutFr => 'Prancis';

  @override
  String get vncLayoutUs => 'Inggris (AS)';

  @override
  String get vncPaste => 'Ketik isi papan klip';

  @override
  String get vncPasteDo => 'Ketik';

  @override
  String get vncPasteEmpty => 'Papan klip tidak berisi teks.';

  @override
  String vncPasteEnters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Enter (⏎) ditekan $count kali. Di konsol ini menjalankan perintah.',
    );
    return '$_temp0';
  }

  @override
  String vncPasteMissing(String chars) {
    return 'Tidak ada di papan ketik yang dipilih, akan dilewati: $chars';
  }

  @override
  String get vncPasteTitle => 'Ketik ini ke VM?';

  @override
  String vncPasteTooLong(int max) {
    return 'Teks terlalu panjang. Paling banyak $max karakter dapat diketik.';
  }

  @override
  String vncScreen(String name) {
    return 'Layar $name';
  }

  @override
  String get vncSkipped => 'Beberapa karakter tidak ada di keyboard yang dipilih dan dilewati.';

  @override
  String get vpnAdd => 'Tambah profil VPN';

  @override
  String get vpnAddFile => 'Impor dari file atau arsip';

  @override
  String get vpnAddFileHint => 'Konfigurasi (.conf) atau ZIP';

  @override
  String get vpnAddManual => 'Buat manual';

  @override
  String get vpnAddManualHint => 'Dengan kunci sendiri';

  @override
  String get vpnAddPeer => 'Tambah peer lain';

  @override
  String get vpnAddQr => 'Pindai kode QR';

  @override
  String get vpnAddQrHint => 'Misalnya dari FRITZ!Box';

  @override
  String get vpnAddresses => 'Alamat';

  @override
  String get vpnAddressesHint => 'Alamat perangkat ini di VPN. Pisahkan dengan koma.';

  @override
  String get vpnAdvanced => 'Lanjutan';

  @override
  String get vpnAllTraffic => 'Semua lalu lintas GATGET Node melewati VPN ini.';

  @override
  String get vpnAllow => 'Lanjutkan';

  @override
  String get vpnAllowedIps => 'Jaringan di baliknya';

  @override
  String get vpnAllowedIpsHint => 'Hanya ini yang melewati VPN, misalnya 192.168.178.0/24.';

  @override
  String get vpnAssignFirst => 'Tetapkan server dahulu.';

  @override
  String get vpnAuto => 'Otomatis';

  @override
  String vpnAutoFor(String name) {
    return 'Otomatis untuk $name';
  }

  @override
  String get vpnAutoHint => 'Tersambung hanya jika server tidak terjangkau dengan cara lain, dan terputus di rumah.';

  @override
  String get vpnAutomaticValue => 'Otomatis';

  @override
  String get vpnByHandHint =>
      'Tanpa server Proxmox, Anda menghubungkan secara manual. Semua koneksi aplikasi lalu melewati VPN.';

  @override
  String get vpnChoose => 'Koneksi yang mana?';

  @override
  String get vpnConnect => 'Sambungkan';

  @override
  String get vpnConsentNote =>
      'Android akan bertanya sekali apakah GATGET Node boleh membuat koneksi VPN. Koneksi ini hanya untuk menjangkau server Anda.';

  @override
  String get vpnDeleteBody =>
      'Profil dan kuncinya dihapus dari perangkat ini. Koneksi di router tetap ada; hapus juga di sana jika tidak diperlukan lagi.';

  @override
  String vpnDeleteTitle(String name) {
    return 'Hapus $name?';
  }

  @override
  String get vpnDenied =>
      'Android tidak mengizinkan VPN. Jika aplikasi lain disetel “VPN selalu aktif”, matikan dulu di setelan VPN.';

  @override
  String get vpnDisconnect => 'Putuskan';

  @override
  String get vpnDns => 'Server DNS';

  @override
  String get vpnEditTitle => 'Edit profil VPN';

  @override
  String get vpnEmptyText =>
      'Tambahkan koneksi WireGuard dari router Anda. Jika server tidak terjangkau langsung, GATGET Node akan tersambung sendiri.';

  @override
  String get vpnEmptyTitle => 'Jaringan rumah di mana pun';

  @override
  String get vpnEndpoint => 'Server VPN';

  @override
  String get vpnEndpointField => 'Alamat dan port';

  @override
  String get vpnErAddress => 'Alamat perangkat ini tidak ada atau tidak valid.';

  @override
  String get vpnErAllowedIps => 'Masukkan jaringan seperti 192.168.178.0/24.';

  @override
  String get vpnErCameraDenied =>
      'GATGET Node tidak boleh memakai kamera. Izinkan di setelan aplikasi, atau impor file.';

  @override
  String get vpnErDamaged => 'Arsip rusak.';

  @override
  String get vpnErDns => 'Server DNS tidak valid.';

  @override
  String get vpnErDuplicate => 'Kunci publik yang sama muncul dua kali.';

  @override
  String get vpnErEmpty => 'Tidak ada konfigurasi WireGuard di arsip ini.';

  @override
  String get vpnErEndpoint => 'Masukkan alamat dengan port, misalnya home.example.net:51820.';

  @override
  String vpnErLine(String message, int line) {
    return '$message (baris $line)';
  }

  @override
  String get vpnErNoCamera => 'Perangkat ini tidak memiliki kamera yang bisa dipakai.';

  @override
  String get vpnErNoPeer => 'Server VPN beserta alamat dan jaringannya tidak ada.';

  @override
  String get vpnErNotConfig => 'Ini bukan konfigurasi WireGuard.';

  @override
  String get vpnErNumber => 'Ada angka di luar rentang.';

  @override
  String get vpnErOwnKey => 'Kunci server VPN sama dengan kunci perangkat ini. Masukkan kunci publik router.';

  @override
  String get vpnErPrivateKey => 'Kunci privat tidak ada atau tidak valid.';

  @override
  String get vpnErPsk => 'Kunci pra-berbagi tidak valid.';

  @override
  String get vpnErPublicKey => 'Kunci publik tidak ada atau tidak valid.';

  @override
  String get vpnErSyntax => 'Ada baris yang tidak dipahami.';

  @override
  String get vpnErTooLarge => 'File terlalu besar.';

  @override
  String get vpnErUnreadable => 'File tidak dapat dibaca.';

  @override
  String get vpnErUnsupported => 'Arsip ini terenkripsi atau jenisnya tidak dikenal.';

  @override
  String get vpnForServers => 'Untuk server ini';

  @override
  String get vpnForServersHint => 'Setiap server memakai satu profil VPN.';

  @override
  String get vpnGenerate => 'Buat kunci baru';

  @override
  String get vpnGuide => 'Panduan FRITZ!Box';

  @override
  String get vpnGuide1 =>
      'Di komputer, buka fritz.box dan periksa di Internet > Akun MyFRITZ! bahwa FRITZ!Box dapat dijangkau dari internet.';

  @override
  String get vpnGuide2 => 'Buka Internet > Izin Akses > VPN (WireGuard) lalu pilih Tambah Koneksi.';

  @override
  String get vpnGuide3 => 'Pilih Hubungkan satu perangkat, beri nama seperti “GATGET Node”, lalu konfirmasi.';

  @override
  String get vpnGuide4 => 'FRITZ!Box menampilkan kode QR. Pindai di sini. Gunakan koneksi ini hanya di perangkat ini.';

  @override
  String get vpnHandshake => 'Handshake terakhir';

  @override
  String get vpnHomeOnly => 'Hanya jaringan rumah';

  @override
  String get vpnHomeOnlyHint => 'Lainnya tetap di luar VPN. Disarankan.';

  @override
  String get vpnHowKeys => 'Kunci Anda tetap terenkripsi di perangkat ini.';

  @override
  String get vpnHowOne =>
      'Android hanya mengizinkan satu VPN sekaligus. GATGET Node tidak pernah memutus VPN lain tanpa bertanya. Selama VPN itu aktif, VPN bawaan menunggu.';

  @override
  String get vpnHowOnlyApp => 'Hanya GATGET Node yang memakai VPN ini. Browser dan aplikasi lain tidak terpengaruh.';

  @override
  String get vpnHowTitle => 'Perlu diketahui';

  @override
  String vpnIgnored(String names) {
    return 'Tidak dipakai di sini: $names';
  }

  @override
  String get vpnImportTitle => 'Siapkan VPN';

  @override
  String get vpnKeepSecret => 'Tersimpan. Kosongkan untuk mempertahankannya.';

  @override
  String get vpnKeepalive => 'Keepalive (detik)';

  @override
  String get vpnListenPort => 'Port dengar';

  @override
  String get vpnMtu => 'MTU';

  @override
  String get vpnName => 'Nama';

  @override
  String get vpnNetworks => 'Jaringan';

  @override
  String get vpnNoServer => 'Belum ada server';

  @override
  String get vpnNoServersYet => 'Belum ada server. Tetapkan VPN saat Anda menambahkannya.';

  @override
  String vpnNotCovered(String address) {
    return '$address tidak ada di jaringan VPN ini. Server tidak terjangkau dengan cara ini.';
  }

  @override
  String get vpnOpenSettings => 'Setelan VPN';

  @override
  String get vpnPeer => 'Server VPN (peer)';

  @override
  String get vpnPrAutoOff => 'VPN tidak tersambung';

  @override
  String get vpnPrAutoOffHint => 'Server tidak terjangkau langsung, dan koneksi otomatis mati.';

  @override
  String get vpnPrBehind => 'VPN aktif, server tidak menjawab';

  @override
  String get vpnPrBehindHint => 'Pastikan server menyala dan alamatnya termasuk jaringan di profil VPN.';

  @override
  String get vpnPrConfig => 'Profil VPN tidak valid';

  @override
  String get vpnPrConfigHint => 'Periksa pengaturan WireGuard di profil.';

  @override
  String get vpnPrConsent => 'Android memerlukan persetujuan Anda';

  @override
  String get vpnPrConsentHint =>
      'GATGET Node saat ini belum boleh membuat VPN. Android bertanya lagi setelah aplikasi VPN lain dipakai.';

  @override
  String get vpnPrDisplaced => 'VPN lain mengambil alih';

  @override
  String get vpnPrDns => 'Server VPN tidak ditemukan';

  @override
  String get vpnPrDnsHint => 'Alamat router tidak dapat ditemukan. Periksa DNS dinamisnya, misalnya MyFRITZ!.';

  @override
  String get vpnPrForeign => 'Perangkat lain memakai alamat ini';

  @override
  String get vpnPrForeignHint =>
      'Yang menjawab di sini tidak memiliki sertifikat server Anda. Tidak ada yang dikirim ke sana.';

  @override
  String get vpnPrHandshake => 'Server VPN tidak menjawab';

  @override
  String get vpnPrHandshakeHint =>
      'Router mungkin offline, atau jaringan ini memblokir WireGuard. Periksa juga apakah koneksi masih ada di router.';

  @override
  String get vpnPrKeys => 'Kunci VPN tidak ada';

  @override
  String get vpnPrKeysHint => 'Android tidak lagi memiliki kunci profil ini. Impor ulang atau masukkan di profil.';

  @override
  String get vpnPrOffline => 'Tidak ada jaringan';

  @override
  String get vpnPrOfflineHint => 'Perangkat ini offline. GATGET Node akan tersambung lagi begitu ada jaringan.';

  @override
  String get vpnPrOther => 'VPN lain sedang aktif';

  @override
  String get vpnPrOtherHint =>
      'Server Proxmox Anda tidak terjangkau lewat koneksi itu. Matikan VPN lain agar GATGET Node dapat tersambung ke jaringan rumah.';

  @override
  String get vpnPrOtherPlainHint =>
      'Server Proxmox Anda tidak terjangkau lewat koneksi itu. Periksa VPN lain atau matikan.';

  @override
  String get vpnPrPaused => 'VPN terputus';

  @override
  String get vpnPrPausedHint => 'Anda memutusnya. VPN tetap mati sampai Anda menyambungkannya lagi.';

  @override
  String get vpnPrService => 'VPN gagal dimulai';

  @override
  String get vpnPrServiceHint => 'Android tidak memulai layanan VPN. Coba lagi.';

  @override
  String get vpnPrUnreachable => 'Server tidak terjangkau';

  @override
  String get vpnPrUnreachableHint => 'Server tidak menjawab di jaringan rumah. Pastikan server menyala.';

  @override
  String get vpnPrivateKey => 'Kunci privat';

  @override
  String get vpnProfile => 'Profil VPN';

  @override
  String get vpnPsk => 'Kunci pra-berbagi';

  @override
  String get vpnPublicKey => 'Kunci publik';

  @override
  String get vpnPublicKeyHint => 'Masukkan yang ini di router.';

  @override
  String get vpnQrPrompt => 'Arahkan kamera ke kode QR koneksi WireGuard';

  @override
  String get vpnRemoteAccess => 'Akses jarak jauh';

  @override
  String get vpnRemoteNone => 'Belum disiapkan';

  @override
  String get vpnRemovePeer => 'Hapus peer';

  @override
  String get vpnRemovePsk => 'Hapus kunci tersimpan';

  @override
  String get vpnReplaceBody =>
      'Android hanya mengizinkan satu VPN sekaligus. Jika Anda menyambung sekarang, VPN aplikasi lain berakhir untuk semua aplikasi.';

  @override
  String get vpnReplaceDo => 'Putuskan lalu sambungkan';

  @override
  String get vpnReplaceTitle => 'Putuskan VPN lain?';

  @override
  String get vpnSaveTest => 'Simpan dan uji';

  @override
  String get vpnSaved => 'Profil VPN disimpan';

  @override
  String vpnServerUses(String name) {
    return 'Saat ini memakai $name';
  }

  @override
  String get vpnSetUp => 'Siapkan akses jarak jauh';

  @override
  String get vpnShareKeyNote =>
      'Simpan file atau kode QR dengan aman: isinya kunci jaringan Anda. Jangan pakai di perangkat kedua.';

  @override
  String get vpnStBlocked => 'Dibatasi VPN lain';

  @override
  String get vpnStDirect => 'Terhubung langsung';

  @override
  String get vpnStLocal => 'Terhubung lokal';

  @override
  String get vpnStOff => 'Tidak terhubung';

  @override
  String get vpnStOther => 'Terhubung lewat VPN yang ada';

  @override
  String get vpnStReady => 'Siap';

  @override
  String get vpnStStarting => 'VPN sedang tersambung';

  @override
  String get vpnStTunnel => 'VPN terhubung';

  @override
  String get vpnStUnreachable => 'Tidak terjangkau';

  @override
  String vpnStrayDns(String address) {
    return 'Server DNS $address tidak ada di jaringan VPN ini. Nama mungkin tidak ditemukan.';
  }

  @override
  String get vpnSubtitle => 'Jangkau jaringan rumah dari mana saja';

  @override
  String vpnSwitches(String name) {
    return 'Beralih ke $name';
  }

  @override
  String get vpnTest => 'Uji koneksi';

  @override
  String get vpnTestAtHome =>
      'Di rumah tes ini bisa gagal walau semuanya benar: beberapa router tidak menjawab dari dalam. Matikan Wi-Fi dan uji lewat data seluler.';

  @override
  String get vpnTestOk => 'Berhasil';

  @override
  String vpnTestOkHint(String name) {
    return '$name terjangkau lewat VPN dan dikenali dari sertifikatnya.';
  }

  @override
  String get vpnTesting => 'Menguji koneksi …';

  @override
  String get vpnThisDevice => 'Perangkat ini';

  @override
  String get vpnTitle => 'Akses jarak jauh & VPN';

  @override
  String get vpnTraffic => 'Diterima / dikirim';

  @override
  String get vpnUnsupported => 'VPN bawaan hanya tersedia di Android.';

  @override
  String get vpnUpHint =>
      'Semua koneksi aplikasi melewati VPN sampai Anda memutusnya atau meninggalkan aplikasi lebih lama.';

  @override
  String vpnViaProfile(String name) {
    return 'Sambungkan lewat $name';
  }

  @override
  String get vpnWay => 'Jalur ke server';

  @override
  String get vpnWayDirect => 'Langsung';

  @override
  String get vpnWayHint => 'Di luar rumah, server dijangkau lewat profil VPN.';

  @override
  String get vpnWgSettings => 'Pengaturan WireGuard';

  @override
  String wearout(String value) {
    return 'Keausan $value';
  }

  @override
  String get welcomeAlone => 'Mulai tanpa Proxmox';

  @override
  String get welcomeAloneHint => 'Proxmox VE dapat ditambahkan kapan saja.';

  @override
  String get welcomeFeature1 =>
      'Beban, instans, dan backup dalam sekali lihat – jalankan, hentikan, atau buka konsol dengan satu ketukan.';

  @override
  String get welcomeFeature1Title => 'Homelab di saku Anda';

  @override
  String get welcomeFeature2 =>
      'Koneksi HTTPS langsung dengan certificate pinning. Data rahasia tetap berada di penyimpanan aman perangkat Anda.';

  @override
  String get welcomeFeature2Title => 'Aman sejak awal';

  @override
  String get welcomeFeature3 => 'Gratis dan open source. Tanpa akun, tanpa cloud, tanpa telemetri, tanpa iklan.';

  @override
  String get welcomeFeature3Title => 'Gratis & privat';

  @override
  String get welcomeFiles =>
      'Server, NAS, Nextcloud, dan folder ponsel ini di satu tempat: edit, salin, dan jaga tetap sinkron.';

  @override
  String get welcomeFilesTitle => 'Semua file Anda';

  @override
  String get welcomeProxmox => 'Hubungkan Proxmox VE';

  @override
  String get welcomeSubtitle => 'Proxmox VE, file, dan terminal untuk server rumah Anda. Open source.';

  @override
  String get welcomeTitle => 'Selamat datang di GATGET Node';

  @override
  String get win11NeedsUefi => 'Windows 11 memerlukan UEFI dan TPM; keduanya ditambahkan secara otomatis.';

  @override
  String get windowsHint =>
      'Windows memerlukan driver VirtIO untuk perangkat disk dan jaringan default. Setelan default Proxmox untuk Windows memakai perangkat emulasi.';

  @override
  String get withRam => 'dengan RAM';

  @override
  String get yes => 'Ya';

  @override
  String yesterdayAt(String time) {
    return 'Kemarin, $time';
  }

  @override
  String get zfsPool => 'Pool ZFS';
}
