// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get aboutTagline => 'Бесплатный клиент Proxmox VE с открытым кодом';

  @override
  String get accChange => 'Изменить';

  @override
  String get accConsole => 'Сделать самостоятельно в консоли Proxmox';

  @override
  String get accConsoleHint =>
      'Пошаговая альтернатива: там запускается собственное обновление Proxmox, а вы отвечаете на его вопросы. Приложение не отслеживает результат.';

  @override
  String accFirstTime(String node) {
    return 'В первый раз приложение запросит доступ к узлу $node. Он действует для всех его контейнеров.';
  }

  @override
  String get accMatches => 'похоже, это она';

  @override
  String get accNewSsh => 'Новое SSH-подключение';

  @override
  String get accNewSshHint => 'Адрес и имя уже заполнены';

  @override
  String get accNoShell =>
      'Вы вошли как root, но консоль Proxmox этого узла сейчас не открыла рабочую оболочку. Повторите попытку через несколько минут или используйте SSH.';

  @override
  String get accNodeHint =>
      'Для установки обновлений приложению один раз нужны права root на этом узле. Это охватывает и все контейнеры на нём.';

  @override
  String accNodeRow(String node) {
    return 'Настроить доступ к $node';
  }

  @override
  String accNodeRowHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Один раз, для $count контейнера',
      many: 'Один раз, для $count контейнеров',
      few: 'Один раз, для $count контейнеров',
      one: 'Один раз, для $count контейнера',
    );
    return '$_temp0';
  }

  @override
  String get accOrSsh => 'Или постоянно через SSH';

  @override
  String accOtherHosts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ещё $count SSH-хоста',
      many: 'Ещё $count SSH-хостов',
      few: 'Ещё $count SSH-хоста',
      one: 'Ещё $count SSH-хост',
    );
    return '$_temp0';
  }

  @override
  String get accRootHint =>
      'Отправляется только на ваш сервер Proxmox и не сохраняется. Действует до конца сеанса; SSH не нужен.';

  @override
  String get accRootPassword => 'Пароль root@pam';

  @override
  String get accSetUp => 'Настроить доступ';

  @override
  String accTitle(String name) {
    return 'Доступ к $name';
  }

  @override
  String get accVia => 'Доступ';

  @override
  String get accViaAgent => 'Гостевой агент QEMU';

  @override
  String get accViaApi => 'API Proxmox (только список обновлений)';

  @override
  String accViaHost(String name, String address) {
    return 'SSH: $name ($address)';
  }

  @override
  String get accViaRoot => 'Сеанс root в Proxmox, без SSH';

  @override
  String get accViaSsh => 'SSH';

  @override
  String get accVmHint =>
      'Выберите SSH-подключение к этой ВМ. Перед использованием приложение сравнит её сетевые адреса (MAC) с конфигурацией ВМ.';

  @override
  String get accessHint => 'Задайте пароль root, SSH-ключ или и то и другое.';

  @override
  String actionDone(String action, String name) {
    return '$name: действие «$action» выполнено';
  }

  @override
  String actionFailed(String action) {
    return 'Действие «$action» не выполнено';
  }

  @override
  String get actionReboot => 'Перезагрузить';

  @override
  String get actionResume => 'Возобновить';

  @override
  String get actionShutdown => 'Выключить';

  @override
  String get actionStart => 'Запустить';

  @override
  String get actionStop => 'Принудительно остановить';

  @override
  String get actionStopHint => 'Как выдернуть вилку из розетки – несохранённые данные могут быть потеряны.';

  @override
  String get actionSuspend => 'Приостановить';

  @override
  String get actions => 'Действия';

  @override
  String activeServer(String name) {
    return 'Активный: $name';
  }

  @override
  String get add => 'Добавить';

  @override
  String get addCommandTitle => 'Сохранить команду';

  @override
  String get addDemoServer => 'Добавить демо-сервер';

  @override
  String get addDemoServerHint => 'Имитация homelab с примерами данных';

  @override
  String get addFavorite => 'Добавить в избранное';

  @override
  String get addGib => 'Добавить';

  @override
  String get addInterface => 'Добавить интерфейс';

  @override
  String get addServer => 'Добавить сервер';

  @override
  String get addServerIntro =>
      'Подключайтесь напрямую к своему серверу Proxmox VE. Без облака и без учётной записи – ваши данные остаются между этим устройством и вашим сервером.';

  @override
  String get addressHelper => 'IP-адрес или имя хоста, при необходимости с портом (по умолчанию 8006)';

  @override
  String get addressInsecure => 'HTTP без шифрования не поддерживается. Proxmox всегда использует HTTPS.';

  @override
  String get addressInvalid => 'Неверный адрес';

  @override
  String get addressLabel => 'Адрес сервера';

  @override
  String get addressRequired => 'Введите адрес сервера';

  @override
  String get addresses => 'IP-адреса';

  @override
  String get addressesNoAgent =>
      'Адреса не получены. Чтобы видеть адреса VM, установите и включите гостевой агент QEMU.';

  @override
  String get addressesNone => 'IP-адреса не получены';

  @override
  String get addressesStopped => 'Запустите экземпляр, чтобы увидеть его адреса';

  @override
  String alertBackupFailed(String name) {
    return 'Не удалось создать резервную копию $name';
  }

  @override
  String alertBackupJobFailed(String node) {
    return 'Ошибка задания резервного копирования на $node';
  }

  @override
  String alertBackupOverdue(String name) {
    return 'Резервная копия $name просрочена';
  }

  @override
  String get alertConnection => 'Сервер недоступен';

  @override
  String alertDiskFailed(String disk) {
    return '$disk: проверка SMART не пройдена';
  }

  @override
  String alertDiskTemperature(String disk) {
    return '$disk: высокая температура';
  }

  @override
  String alertDiskWear(String disk, int used) {
    return '$disk: израсходовано $used % ресурса';
  }

  @override
  String alertNodeOffline(String node) {
    return 'Узел $node не в сети';
  }

  @override
  String get alertNodeOfflineHint => 'Его экземпляры недоступны через этот кластер';

  @override
  String alertStorageFull(String storage, String percent) {
    return 'Хранилище $storage заполнено на $percent';
  }

  @override
  String alertZfs(String pool, String health) {
    return 'Пул ZFS $pool: $health';
  }

  @override
  String get alertsCollapse => 'Скрыть оповещения';

  @override
  String alertsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count замечания',
      many: '$count замечаний',
      few: '$count замечания',
      one: '$count замечание',
    );
    return '$_temp0';
  }

  @override
  String alertsCritical(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count оповещения',
      many: '$count оповещений',
      few: '$count оповещения',
      one: '$count оповещение',
    );
    return '$_temp0';
  }

  @override
  String get alertsExpand => 'Показать оповещения';

  @override
  String alertsSummaryCritical(int count) {
    return 'критических: $count';
  }

  @override
  String alertsSummaryInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count замечания',
      many: '$count замечаний',
      few: '$count замечания',
      one: '$count замечание',
    );
    return '$_temp0';
  }

  @override
  String alertsSummaryWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count предупреждения',
      many: '$count предупреждений',
      few: '$count предупреждения',
      one: '$count предупреждение',
    );
    return '$_temp0';
  }

  @override
  String allocated(String size) {
    return 'выделено $size';
  }

  @override
  String get alreadyDownloaded => 'Уже есть в этом хранилище';

  @override
  String andMore(int count) {
    return '… и ещё $count';
  }

  @override
  String get appLockHint => 'Отпечаток, лицо или PIN-код устройства при открытии приложения';

  @override
  String get appLockTitle => 'Блокировка приложения';

  @override
  String get appLockUnsupported => 'На этом устройстве не настроена блокировка экрана.';

  @override
  String get architecture => 'Архитектура';

  @override
  String archiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count архива',
      many: '$count архивов',
      few: '$count архива',
      one: '$count архив',
      zero: 'нет архивов',
    );
    return '$_temp0';
  }

  @override
  String get archiveDelete => 'Удалить архив';

  @override
  String get archiveDeleteBody => 'Архив будет удалён навсегда. Восстановить его после этого нельзя.';

  @override
  String get archiveDeleteHint => 'Удаляет этот архив навсегда.';

  @override
  String get archiveDeleteProtected => 'Защищённые архивы нельзя удалить. Сначала снимите защиту.';

  @override
  String archiveDeleteTitle(String name) {
    return 'Удалить резервную копию $name?';
  }

  @override
  String get archiveDeleted => 'Архив удалён';

  @override
  String get archiveEncrypted => 'зашифрован';

  @override
  String get archiveProtect => 'Защитить';

  @override
  String get archiveProtectHint => 'Никогда не удаляется по правилам хранения или при очистке.';

  @override
  String get archiveProtected => 'Защищён';

  @override
  String get archiveProtectedDone => 'Архив защищён';

  @override
  String get archiveUnprotect => 'Снять защиту';

  @override
  String get archiveUnprotectBody =>
      'Без защиты следующее резервное копирование или очистка может удалить этот архив по правилам хранения.';

  @override
  String get archiveUnprotectHint => 'После этого архив может быть удалён по правилам хранения.';

  @override
  String get archiveUnprotectedDone => 'Защита снята';

  @override
  String archivesSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count архива',
      many: '$count архивов',
      few: '$count архива',
      one: '$count архив',
    );
    return '$_temp0 · $size';
  }

  @override
  String get authApiToken => 'Токен API';

  @override
  String get authMethodLabel => 'Способ входа';

  @override
  String get authPassword => 'Пароль';

  @override
  String get back => 'Назад';

  @override
  String backupAllExcept(String ids) {
    return 'Все, кроме $ids';
  }

  @override
  String get backupAllGuests => 'Все экземпляры';

  @override
  String get backupAllNodes => 'Все узлы';

  @override
  String get backupComment => 'Комментарий';

  @override
  String get backupCoverageUnknown => 'привязка к заданию неизвестна';

  @override
  String backupDone(String name) {
    return 'Резервная копия $name создана';
  }

  @override
  String get backupExcludeHint => 'Исключить (необязательно):';

  @override
  String get backupHealthFailed => 'Ошибка';

  @override
  String get backupHealthNoArchive => 'Нет архива';

  @override
  String get backupHealthNotCovered => 'Нет задания';

  @override
  String get backupHealthOk => 'Актуально';

  @override
  String get backupHealthOverdue => 'Просрочено';

  @override
  String get backupHint => 'Режим снимка со сжатием zstd. Экземпляр продолжает работать.';

  @override
  String get backupIncludeHint => 'Копировать эти экземпляры:';

  @override
  String get backupIncompleteNote =>
      'Часть данных о резервных копиях не удалось прочитать (нет разрешений или хранилище недоступно). Она показана как неизвестная, а не как отсутствующая.';

  @override
  String backupJobDisable(String id) {
    return 'Отключить $id';
  }

  @override
  String get backupJobDisabled => 'отключено';

  @override
  String backupJobDisabledDone(String id) {
    return 'Задание $id отключено';
  }

  @override
  String get backupJobEdit => 'Изменить задание';

  @override
  String backupJobEnable(String id) {
    return 'Включить $id';
  }

  @override
  String backupJobEnabled(String id) {
    return 'Задание $id включено';
  }

  @override
  String get backupJobNew => 'Новое задание';

  @override
  String get backupJobOptions => 'Параметры';

  @override
  String get backupJobSaved => 'Задание сохранено';

  @override
  String backupJobStartedOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Резервное копирование запущено на $count узла',
      many: 'Резервное копирование запущено на $count узлах',
      few: 'Резервное копирование запущено на $count узлах',
      one: 'Резервное копирование запущено на $count узле',
    );
    return '$_temp0 – следите за ним в списке задач.';
  }

  @override
  String get backupJobs => 'Задания копирования';

  @override
  String get backupJobsUnreadable =>
      'Не удалось прочитать задания резервного копирования. Для этого нужно разрешение Sys.Audit на /.';

  @override
  String get backupLastRun => 'Последний запуск';

  @override
  String backupLastTaskFailed(String when) {
    return 'ошибка копирования: $when';
  }

  @override
  String backupLatestArchive(String when, String storage) {
    return 'Последний: $when в $storage';
  }

  @override
  String get backupModeSnapshot => 'Снимок';

  @override
  String get backupModeStop => 'Остановка';

  @override
  String get backupModeSuspend => 'Приостановка';

  @override
  String get backupNextRun => 'Следующий запуск';

  @override
  String backupNextRuns(String times) {
    return 'Далее: $times';
  }

  @override
  String get backupNoArchiveFound => 'Архив не найден';

  @override
  String get backupNoJobs =>
      'Заданий резервного копирования пока нет. Без задания Proxmox ничего не копирует автоматически.';

  @override
  String get backupNoProblems => 'Проблем с резервными копиями не найдено.';

  @override
  String get backupNoStorage => 'На этом узле нет хранилища для резервных копий.';

  @override
  String get backupNoTargets => 'Хранилища для резервных копий не найдены.';

  @override
  String backupOnNode(String node) {
    return 'только на $node';
  }

  @override
  String get backupPickAtLeastOne => 'Выберите хотя бы один экземпляр.';

  @override
  String get backupPickGuest => 'Какой экземпляр копировать?';

  @override
  String backupPool(String pool) {
    return 'Пул $pool';
  }

  @override
  String get backupPoolName => 'Имя пула';

  @override
  String get backupProblemsOnly => 'Проблемы';

  @override
  String get backupRecentRuns => 'Недавние задачи копирования';

  @override
  String backupRunNodes(String nodes) {
    return 'Узлы: $nodes';
  }

  @override
  String get backupRunNow => 'Запустить сейчас';

  @override
  String get backupRunNowBody => 'Задание запустится один раз с сохранёнными настройками. Расписание не изменится.';

  @override
  String backupRunNowTitle(String name) {
    return 'Запустить «$name» сейчас?';
  }

  @override
  String get backupScheduleCustom => 'Расписание (формат Proxmox)';

  @override
  String get backupScheduleHelp => 'например, 03:00 · mon..fri 22:30 · sat,sun 04:00';

  @override
  String get backupScheduleLabel => 'Расписание';

  @override
  String get backupSchedulePreviewUnavailable =>
      'Для этого расписания нет предварительного просмотра – Proxmox проверит его при сохранении.';

  @override
  String backupScheduleZone(String zone) {
    return 'Proxmox запускает задание по часовому поясу сервера ($zone); время выше указано по часовому поясу устройства.';
  }

  @override
  String get backupSelectAll => 'Все';

  @override
  String get backupSelectInclude => 'Выбранные';

  @override
  String get backupSelectPool => 'Пул';

  @override
  String get backupSelection => 'Экземпляры';

  @override
  String get backupStatusExplained =>
      '«Актуально» означает, что есть свежий архив. Возможность восстановления подтверждена только для архивов, которые проверил Proxmox Backup Server. Ошибка относится к экземпляру, только если задача касается его одного.';

  @override
  String get backupTabArchives => 'Архивы';

  @override
  String get backupTabGuests => 'Экземпляры';

  @override
  String get backupTabJobs => 'Задания';

  @override
  String get backupTarget => 'Целевое хранилище';

  @override
  String get backupTargets => 'Хранилища для копий';

  @override
  String get backupTimezone => 'Часовой пояс';

  @override
  String backupTitle(String name) {
    return 'Резервная копия $name';
  }

  @override
  String get backups => 'Резервные копии';

  @override
  String balloonAboveMemory(int balloon) {
    return 'Минимальный объём памяти (ballooning, $balloon MiB) больше нового значения. Сначала уменьшите его в веб-интерфейсе.';
  }

  @override
  String get bootCdFirst => 'Сначала CD/ISO';

  @override
  String get bootCdFirstHint => 'Всегда загружается с ISO; измените после установки';

  @override
  String get bootDiskFirst => 'Сначала диск';

  @override
  String get bootDiskFirstHint => 'Загружает установщик, только пока диск пуст';

  @override
  String get bootOrder => 'Порядок загрузки';

  @override
  String bridge(String bridge) {
    return 'Мост $bridge';
  }

  @override
  String get bridgeLabel => 'Мост';

  @override
  String get browserVpnAnyway => 'Всё равно открыть браузер';

  @override
  String get browserVpnBody =>
      'VPN принадлежит только GATGET Node. Браузер видит сервер лишь дома или через другой VPN. Консоль в приложении работает и здесь.';

  @override
  String get browserVpnConsole => 'Открыть консоль в приложении';

  @override
  String get browserVpnTitle => 'Браузер не может использовать этот VPN';

  @override
  String get cancel => 'Отмена';

  @override
  String certChangedBody(String host) {
    return 'Сертификат $host отличается от того, которому вы доверяли раньше. Так бывает после обновления сертификата – или при атаке. Продолжайте, только если вы сами сменили сертификат.';
  }

  @override
  String get certChangedTitle => 'Сертификат изменился';

  @override
  String get certCompareHint => 'Сравните отпечаток с веб-интерфейсом Proxmox: Узел → Система → Сертификаты.';

  @override
  String get certExpired => 'Истёк';

  @override
  String get certFingerprint => 'Отпечаток SHA-256';

  @override
  String get certIssuer => 'Издатель';

  @override
  String get certReviewAction => 'Проверить сертификат';

  @override
  String certReviewBody(String host) {
    return '$host использует сертификат, не подписанный известным центром сертификации. Для Proxmox это нормально: при установке он создаёт самоподписанный сертификат.';
  }

  @override
  String get certReviewTitle => 'Доверять этому сертификату?';

  @override
  String get certSelfSigned => 'Самоподписанный';

  @override
  String get certSubject => 'Кому выдан';

  @override
  String get certTrust => 'Доверять и подключиться';

  @override
  String get certTrustNew => 'Доверять новому сертификату';

  @override
  String get certType => 'Тип';

  @override
  String certUnconfirmedBody(String host) {
    return '$host уже сохранён, но этот сертификат ещё никто не подтверждал, и он не подписан известным центром. Если раньше у сервера был доверенный сертификат, соединение, возможно, перехватывают. Сравните отпечаток, прежде чем продолжить.';
  }

  @override
  String get certValidUntil => 'Действителен до';

  @override
  String get certificatePinned => 'Закреплён – принимается только именно этот сертификат:';

  @override
  String get certificateSystemTrusted =>
      'Используется сертификат, которому доверяет система (например, Let’s Encrypt). Ничего не закреплено.';

  @override
  String get certificatesEmpty => 'Серверы пока не добавлены';

  @override
  String get certificatesIntro =>
      'Самоподписанным сертификатам приложение доверяет с первого подключения и затем закрепляет их. Если сервер позже предъявит другой сертификат, GATGET Node откажется подключаться и спросит вас.';

  @override
  String get certificatesSubtitle => 'Доверенные сертификаты серверов';

  @override
  String get certificatesTitle => 'Сертификаты';

  @override
  String get checksum => 'Контрольная сумма';

  @override
  String get checksumHint => 'После скачивания Proxmox проверит файл и удалит его, если контрольная сумма не совпадёт.';

  @override
  String get checksumOptional => 'Контрольная сумма (рекомендуется)';

  @override
  String get chooseTemplate => 'Выберите шаблон';

  @override
  String get clear => 'Очистить';

  @override
  String get clearFilters => 'Сбросить фильтры';

  @override
  String get clone => 'Клонировать';

  @override
  String cloneDone(String name, int vmid) {
    return 'Создан клон $name ($vmid)';
  }

  @override
  String get cloneHint => 'Создать полную копию';

  @override
  String get cloneMode => 'Тип клона';

  @override
  String cloneOf(String name) {
    return 'Клонировать $name';
  }

  @override
  String get cloneRunningHint =>
      'Экземпляр работает. Работающие контейнеры можно клонировать, только если их хранилище поддерживает снимки.';

  @override
  String get cloneTemplateHint => 'Создать экземпляр из этого шаблона';

  @override
  String cloneTitle(String name, int vmid) {
    return 'Клонирование $name в $vmid';
  }

  @override
  String get close => 'Закрыть';

  @override
  String get commandInserted => 'Вставлено. Нажмите Enter, чтобы выполнить.';

  @override
  String get commandLabel => 'Название';

  @override
  String get commandNoSecrets => 'Одна строка. Не храните здесь пароли и токены: сохранённые команды не шифруются.';

  @override
  String get commandText => 'Команда';

  @override
  String get configSaved => 'Конфигурация сохранена';

  @override
  String get configSavedRunning => 'Сохранено. Некоторые изменения могут вступить в силу только после перезагрузки.';

  @override
  String get configuration => 'Конфигурация';

  @override
  String get configurationHint => 'CPU, память, диски, сеть';

  @override
  String get confirm => 'Подтвердить';

  @override
  String confirmActionTitle(String action, String name) {
    return '$action $name?';
  }

  @override
  String get confirmShutdownBody =>
      'Гостевая система получит запрос на штатное завершение работы. Её службы станут недоступны.';

  @override
  String get confirmStopBody =>
      'Экземпляр выключится немедленно, как если выдернуть вилку из розетки. Несохранённые данные могут быть потеряны.';

  @override
  String get confirmSuspendBody =>
      'VM будет приостановлена, содержимое её памяти сохранится. Службы недоступны, пока её работа не возобновлена.';

  @override
  String confirmTarget(String server, String node) {
    return 'Сервер: $server · Узел: $node';
  }

  @override
  String get connect => 'Подключиться';

  @override
  String get console => 'Консоль';

  @override
  String containerCreated(String name) {
    return 'Контейнер $name создан';
  }

  @override
  String get containerTemplate => 'Шаблон CT';

  @override
  String get copied => 'Скопировано';

  @override
  String copiedValue(String value) {
    return 'Скопировано: $value';
  }

  @override
  String get copy => 'Копировать';

  @override
  String get cores => 'Ядра CPU';

  @override
  String coresCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ядра',
      many: '$count ядер',
      few: '$count ядра',
      one: '$count ядро',
    );
    return '$_temp0';
  }

  @override
  String get cpu => 'CPU';

  @override
  String get cpuAndMemory => 'CPU и память';

  @override
  String get cpuLastHour => 'CPU · последний час';

  @override
  String get create => 'Создать';

  @override
  String get createBackup => 'Создать резервную копию';

  @override
  String createContainerTitle(int vmid, String name) {
    return 'Создание CT $vmid ($name)';
  }

  @override
  String get createInstance => 'Создать';

  @override
  String get createTaskHint =>
      'Proxmox выполняет создание как задачу. Вы можете следить за её ходом и журналом; ничего не показывается как готовое, пока Proxmox это не подтвердит.';

  @override
  String createVmTitle(int vmid, String name) {
    return 'Создание VM $vmid ($name)';
  }

  @override
  String get created => 'Создано';

  @override
  String get credentialsIdentityChanged =>
      'Изменился адрес, порт, пользователь или способ входа: введите учётные данные заново. Сохранённые учётные данные используются только для того подключения, для которого они были введены.';

  @override
  String get ctAccessBody =>
      'Через SSH-подключение к узлу Proxmox можно управлять файлами его контейнеров, не настраивая SSH в каждом. С чтением и записью.';

  @override
  String get ctAccessSafe =>
      'В контейнерах ничего не устанавливается и не меняется, порты не открываются. Приложение остаётся внутри открытого контейнера.';

  @override
  String get ctAccessTitle => 'Файлы контейнеров через Proxmox';

  @override
  String get ctConsole => 'Консоль контейнера';

  @override
  String get ctErrChanged => 'Это другой контейнер';

  @override
  String get ctErrChangedHint => 'Контейнер с этим номером не похож на тот, что вы открывали. Ничего не открыто.';

  @override
  String get ctErrFailed => 'Не удалось открыть контейнер';

  @override
  String get ctErrFailedHint =>
      'Узел не сообщил причину. Попробуйте ещё раз; возможно, консоль контейнера покажет больше.';

  @override
  String get ctErrNoServer => 'В контейнере нет доступа к файлам';

  @override
  String get ctErrNoServerHint =>
      'Там не установлена нужная программа (sftp-server). Она входит в OpenSSH, например в пакет openssh-sftp-server в Debian, Ubuntu и Alpine. Служба SSH работать не обязана. Приложение само ничего не устанавливает.';

  @override
  String get ctErrNotHere => 'Контейнера нет на этом узле';

  @override
  String get ctErrNotHereHint => 'Возможно, он переехал на другой узел или удалён. Ничего не открыто.';

  @override
  String get ctErrStopped => 'Контейнер не работает';

  @override
  String get ctGone => 'Этого контейнера больше нет на сервере.';

  @override
  String get ctLookAgain => 'Найти заново';

  @override
  String get ctNoConfig => 'Не удалось проверить контейнер';

  @override
  String get ctNoMarks =>
      'Этот контейнер ничем не отличается от других. Он не открывается, чтобы ничего не изменить не в том месте.';

  @override
  String ctNoNodeBody(String node, String name) {
    return 'Чтобы открыть файлы $name через Proxmox, нужно SSH-подключение к узлу $node.';
  }

  @override
  String ctNoNodeTitle(String node) {
    return 'Нет SSH к $node';
  }

  @override
  String get ctOff => 'Выкл.';

  @override
  String get ctOffHint =>
      'Если выключить, контейнеры будут открываться только по собственным SSH-подключениям. В них ничего не изменится.';

  @override
  String ctOffer(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count контейнера можно открыть через Proxmox',
      many: '$count контейнеров можно открыть через Proxmox',
      few: '$count контейнера можно открыть через Proxmox',
      one: '$count контейнер можно открыть через Proxmox',
    );
    return '$_temp0';
  }

  @override
  String get ctOn => 'Вкл.';

  @override
  String get ctOpenVia => 'Открыть файлы через Proxmox';

  @override
  String get ctOwnSsh => 'Использовать собственный SSH';

  @override
  String ctReplaced(int vmid) {
    return 'CT $vmid — уже другой контейнер. История и избранное начинаются заново.';
  }

  @override
  String get ctRiskBackup => 'Корзина и прежние версии выручают при многих ошибках, но не заменяют резервную копию.';

  @override
  String get ctRiskLoss => 'Удалённое или перезаписанное может быть потеряно навсегда.';

  @override
  String get ctRiskOutage => 'Неверные изменения могут нарушить работу служб или помешать запуску контейнера.';

  @override
  String get ctRiskRoot => 'Вы работаете как root: контейнер не помешает ничему, даже изменению системных файлов.';

  @override
  String get ctRiskTitle => 'Что важно знать';

  @override
  String get ctStoppedBody => 'Файлы контейнера доступны, только пока он работает. Приложение не запускает его само.';

  @override
  String ctStoppedTitle(String name) {
    return '$name остановлен';
  }

  @override
  String get ctToContainer => 'К контейнеру';

  @override
  String get ctTurnOff => 'Выключить';

  @override
  String get ctTurnOn => 'Включить';

  @override
  String get ctUnderstood => 'Я понимаю и отвечаю за свои изменения';

  @override
  String get ctVia => 'Через Proxmox';

  @override
  String ctViaHint(String node) {
    return 'Через SSH-подключение к $node, без входа в контейнер';
  }

  @override
  String get ctWeakBody =>
      'У него нет сетевой карты, по которой приложение могло бы его узнать. Если позже номер получит другой контейнер, приложение может этого не заметить.';

  @override
  String ctWeakTitle(String name) {
    return 'Это нужный контейнер: $name?';
  }

  @override
  String ctWhere(int vmid, String node) {
    return 'CT $vmid на $node';
  }

  @override
  String get dashAllHidden => 'Все карточки скрыты.';

  @override
  String get dashCustomize => 'Настроить обзор';

  @override
  String get dashCustomizeHint =>
      'Перетащите карточки в нужном порядке и скройте лишнее. На самом обзоре удерживайте карточку, чтобы переместить её. Сообщения о проблемах всегда остаются сверху.';

  @override
  String get dashReset => 'Восстановить стандартный вид';

  @override
  String dashShowCard(String card) {
    return 'Показывать: $card';
  }

  @override
  String dataAsOf(String time) {
    return 'последние данные: $time';
  }

  @override
  String dateAt(String date, String time) {
    return '$date, $time';
  }

  @override
  String get decrease => 'Уменьшить';

  @override
  String get delete => 'Удалить';

  @override
  String get deleteCommandTitle => 'Удалить эту команду?';

  @override
  String get deleteGuest => 'Удалить';

  @override
  String get deleteGuestBackupsKept => 'Имеющиеся резервные копии сохранятся.';

  @override
  String get deleteGuestBody => 'Это действие нельзя отменить.';

  @override
  String get deleteGuestDisks => 'Все диски этого экземпляра будут удалены, включая не указанные в конфигурации.';

  @override
  String get deleteGuestHint => 'Удаляет экземпляр и его диски';

  @override
  String get deleteGuestJobs => 'Экземпляр будет удалён из заданий резервного копирования, репликации и HA.';

  @override
  String deleteGuestTitle(String name) {
    return 'Удалить $name?';
  }

  @override
  String get deleteNeedsStop => 'Удалить можно только остановленный экземпляр. Сначала выключите его.';

  @override
  String get deleteNeedsStopShort => 'Сначала остановите экземпляр';

  @override
  String get deletePermanently => 'Удалить навсегда';

  @override
  String get deleteServerBody =>
      'Подключение и сохранённые для него учётные данные будут удалены с этого устройства. На сервере ничего не изменится.';

  @override
  String deleteServerTitle(String name) {
    return 'Удалить $name?';
  }

  @override
  String get deleteSnapshot => 'Удалить снимок';

  @override
  String get deleteSnapshotBody => 'Вернуться к этому состоянию будет уже нельзя.';

  @override
  String get deleteSnapshotHint => 'Текущее состояние не изменится';

  @override
  String deleteSnapshotTitle(String snapshot) {
    return 'Удалить снимок $snapshot?';
  }

  @override
  String get demoBadge => 'Демо';

  @override
  String get demoServerSubtitle => 'Демо · имитация homelab';

  @override
  String get descriptionOptional => 'Описание (необязательно)';

  @override
  String get dgAgain => 'Проверить снова';

  @override
  String get dgAllGood => 'Всё работает: подключение, вход и доступ к файлам.';

  @override
  String get dgCancelled => 'Вход не выполнен';

  @override
  String get dgCancelledHint => 'Без пароля проверка заканчивается здесь. До этого места всё работает.';

  @override
  String get dgDisabled => 'Служба SSH отключена: не работает и не запускается вместе с системой.';

  @override
  String get dgFailed => 'Ошибка';

  @override
  String get dgInside => 'Посмотреть внутри системы';

  @override
  String get dgInsideFailed => 'Посмотреть внутри не удалось.';

  @override
  String get dgInsideNoChange => 'Приложение только посмотрело и ничего не изменило.';

  @override
  String get dgInsideNothing =>
      'SSH там работает, и настройки доступу не мешают. Дело может быть в сети, брандмауэре или данных для входа.';

  @override
  String dgInsideTitle(String name) {
    return 'Что видно в $name';
  }

  @override
  String get dgInsideUnknown => 'SSH-сервер там есть. Работает ли он, определить не удалось.';

  @override
  String get dgNoKeys => 'Сервер не предлагает вход по ключу';

  @override
  String get dgNoKeysHint =>
      'Он называет только другие способы, например пароль. Некоторые серверы требуют несколько шагов подряд.';

  @override
  String get dgNoPasswords => 'Сервер не предлагает вход по паролю';

  @override
  String get dgNoPasswordsHint =>
      'Он называет только другие способы, например закрытый ключ. Некоторые серверы требуют несколько шагов подряд.';

  @override
  String get dgNoSftp => 'Доступ к файлам по SFTP не настроен в SSH-сервере.';

  @override
  String get dgNotInstalled => 'SSH-сервер не установлен.';

  @override
  String get dgNotRunning => 'Служба SSH не работает.';

  @override
  String get dgOk => 'В порядке';

  @override
  String dgOtherAddress(String name) {
    return 'У $name другой адрес';
  }

  @override
  String dgOtherAddressHint(String saved, String found) {
    return 'Это подключение ведёт к $saved, но Proxmox сообщает для системы $found. Возможно, адрес изменился. После изменения ключ хоста нужно подтвердить заново.';
  }

  @override
  String dgOtherPort(String ports, int port) {
    return 'Там для SSH задан порт $ports. Подключение использует порт $port.';
  }

  @override
  String get dgRefused => 'Сервер отклоняет вход';

  @override
  String get dgRefusedKey => 'Он принимает ключи, но не этот для данного пользователя.';

  @override
  String get dgRefusedPassword => 'Он принимает пароли, но не это имя пользователя с этим паролем.';

  @override
  String get dgRefusedRoot => 'Многие системы пускают root только по ключу. Так ли это здесь, сервер не сообщает.';

  @override
  String get dgRootKeysOnly => 'root может входить только по ключу, не по паролю.';

  @override
  String get dgRootNever => 'root не может входить по SSH.';

  @override
  String get dgStepFiles => 'Доступ к файлам (SFTP)';

  @override
  String get dgStepGreeting => 'SSH отвечает';

  @override
  String get dgStepName => 'Адрес найден';

  @override
  String dgStepPort(int port) {
    return 'Порт $port доступен';
  }

  @override
  String dgStepSignIn(String user) {
    return 'Вход как $user';
  }

  @override
  String get dgTitle => 'Проверить SSH-подключение';

  @override
  String dgUseAddress(String address) {
    return 'Использовать $address';
  }

  @override
  String get dgViaHint => 'SSH в контейнере не нужен.';

  @override
  String get diagnosticsClear => 'Очистить журнал';

  @override
  String get diagnosticsClearConfirm => 'Удалить все записи диагностики на этом устройстве?';

  @override
  String get diagnosticsCleared => 'Журнал очищен';

  @override
  String get diagnosticsCopied => 'Отчёт скопирован в буфер обмена';

  @override
  String get diagnosticsCopy => 'Копировать отчёт';

  @override
  String get diagnosticsEmpty => 'Записей пока нет.';

  @override
  String diagnosticsErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ошибки',
      many: '$count ошибок',
      few: '$count ошибки',
      one: '$count ошибка',
      zero: 'нет ошибок',
    );
    return '$_temp0';
  }

  @override
  String diagnosticsEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count записи',
      many: '$count записей',
      few: '$count записи',
      one: '$count запись',
    );
    return '$_temp0';
  }

  @override
  String get diagnosticsIntro =>
      'Приложение ведёт небольшой журнал событий подключения, сети и терминала, а также ошибок – только на этом устройстве. Автоматически ничего не отправляется: делиться ли отчётом, решаете вы.';

  @override
  String get diagnosticsPreview => 'Последние записи';

  @override
  String get diagnosticsPrivacy =>
      'Очищается перед сохранением: никаких паролей, токенов, адресов, имён серверов, узлов и гостевых систем, никакого ввода и вывода терминала.';

  @override
  String get diagnosticsReportSubject => 'Диагностика GATGET Node';

  @override
  String get diagnosticsShare => 'Поделиться отчётом';

  @override
  String get diagnosticsSubtitle => 'Локальный журнал для отчётов об ошибках';

  @override
  String get diagnosticsTitle => 'Диагностика';

  @override
  String get disabled => 'Отключено';

  @override
  String get disk => 'Диск';

  @override
  String get diskCapacity => 'Ёмкость';

  @override
  String get diskDevice => 'Устройство';

  @override
  String diskResized(String disk) {
    return 'Диск $disk увеличен';
  }

  @override
  String get diskSerial => 'Серийный номер';

  @override
  String get diskSize => 'Размер диска (GiB)';

  @override
  String get diskTemperature => 'Температура';

  @override
  String get diskUnknown => 'Неизвестно';

  @override
  String get diskUsedAs => 'Используется как';

  @override
  String get diskWear => 'Износ';

  @override
  String get disks => 'Диски';

  @override
  String get dkActionBusy => 'В этой системе уже выполняется изменение. Дождитесь его завершения.';

  @override
  String get dkActionFailed => 'Docker не смог это выполнить';

  @override
  String get dkActionUnknown => 'Нет ответа';

  @override
  String get dkActionUnknownHint =>
      'Неясно, было ли действие выполнено. Список покажет текущее состояние, как только система ответит. Повторно ничего не отправляется.';

  @override
  String dkActionsFor(String name) {
    return 'Действия для $name';
  }

  @override
  String get dkAllCurrent => 'Образы актуальны';

  @override
  String get dkAnonymous => 'Без имени';

  @override
  String get dkAreaHint => 'Контейнеры и проекты Compose';

  @override
  String get dkAreaNone => 'Систем с Docker пока не найдено';

  @override
  String get dkAskAuth => 'Реестр требует входа, или образа там больше нет';

  @override
  String get dkAskLimit => 'Реестр ограничивает число запросов. Повторите попытку позже.';

  @override
  String get dkAskMissing => 'Этого тега в реестре больше нет';

  @override
  String get dkAskNetwork => 'Реестр не ответил';

  @override
  String get dkAskSkipped => 'Не проверено: это заняло бы слишком много времени. Проверьте ещё раз.';

  @override
  String get dkAskTool => 'Для проверки в системе нужен curl или docker buildx';

  @override
  String get dkAsking => 'Запрос к реестрам …';

  @override
  String get dkBlockAutoRemove => 'Этот контейнер удаляется при остановке (--rm). Сохранить его для возврата нельзя.';

  @override
  String get dkBlockCompose => 'Этот контейнер входит в проект Compose. Обновите проект.';

  @override
  String get dkBlockConfig => 'Docker Compose не может прочитать файлы этого проекта. Проверьте их в системе.';

  @override
  String get dkBlockFilesDiffer =>
      'Контейнеры этого проекта запущены с разными файлами Compose. Запустите проект один раз с одним набором файлов.';

  @override
  String get dkBlockFilesMissing =>
      'Файлов Compose нет там, откуда был запущен проект. Возможно, их хранит средство управления — тогда обновите проект в нём.';

  @override
  String get dkBlockGone => 'Этого контейнера или проекта больше нет.';

  @override
  String get dkBlockKept => 'Версия до последнего обновления ещё сохранена. Если всё работает, сначала удалите её.';

  @override
  String get dkBlockLeftover =>
      'Предыдущее изменение прервалось, например из-за отключения питания, и остался второй контейнер: его имя заканчивается на .gatget-new или .gatget-swap либо начинается с 12 символов и _ (Compose). Сначала посмотрите на него в системе и удалите его.';

  @override
  String get dkBlockManaged => 'Этим контейнером управляет другая программа. Обновите его там.';

  @override
  String get dkBlockName => 'Приложение не поддерживает имя этого контейнера или сервиса.';

  @override
  String get dkBlockNetwork =>
      'Этот контейнер делит сеть или процессы с другими. Замена только его могла бы нарушить их связь.';

  @override
  String get dkBlockNoCompose => 'Docker Compose в этой системе отсутствует или слишком старый.';

  @override
  String get dkBlockNoCurl => 'Для этого в системе нужен curl. Приложение ничего не устанавливает само.';

  @override
  String get dkBlockNoPrevious => 'Нет предыдущей версии, к которой можно вернуться.';

  @override
  String get dkBlockNothing => 'Всё актуально.';

  @override
  String get dkBlockPreview =>
      'Compose не может заранее сообщить, что изменит это обновление. Обновите этот проект прямо в системе.';

  @override
  String get dkBlockResources =>
      'Сеть или том этого проекта описаны в файлах Compose иначе, чем при запуске. Compose удалил бы их и создал заново. Сначала проверьте это в системе.';

  @override
  String get dkBlockSameImage =>
      'Несколько сервисов используют один образ, но разных версий. Возврат дал бы более старую версию и остальным.';

  @override
  String get dkBlockServiceGone => 'Работающего сервиса больше нет в файлах Compose. Сначала исправьте это в системе.';

  @override
  String get dkBlockSideEffects =>
      'Обновление также запустило бы или заменило контейнеры, которые сейчас не работают. Сначала проверьте этот проект в системе.';

  @override
  String get dkBlockStopped => 'Сейчас не работает. Сначала запустите, чтобы приложение могло проверить новую версию.';

  @override
  String get dkBlockUntrusted =>
      'Приложение не может быть уверено в происхождении файлов Compose этого проекта: их мог изменить контейнер. Оно их не выполняет.';

  @override
  String get dkBlockVolumes => 'Контейнер использует безымянный том, который нельзя безопасно перенести.';

  @override
  String get dkCheckUpdates => 'Проверить обновления образов';

  @override
  String get dkContainerId => 'ID контейнера';

  @override
  String get dkContainers => 'Контейнеры';

  @override
  String dkContainersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count контейнера',
      many: '$count контейнеров',
      few: '$count контейнера',
      one: '$count контейнер',
    );
    return '$_temp0';
  }

  @override
  String get dkCpuLimit => 'Лимит CPU';

  @override
  String get dkDenied => 'У используемой учётной записи нет доступа к Docker в этой системе. Нужен root.';

  @override
  String get dkDown => 'Docker установлен, но его служба не отвечает.';

  @override
  String get dkEmpty => 'Контейнеров нет';

  @override
  String dkExited(int code) {
    return 'Завершён с ошибкой $code';
  }

  @override
  String get dkFailDaemon => 'Docker не ответил. Ничего не изменено.';

  @override
  String get dkFailPull => 'Не удалось скачать новый образ. Контейнеры работают без изменений.';

  @override
  String get dkFailRecreate =>
      'Docker не смог заменить контейнер. Причина указана в выводе. Проверьте, какие контейнеры работают.';

  @override
  String get dkFailUndone => 'Новый контейнер не запустился. Снова используется предыдущий.';

  @override
  String get dkFailUnhealthy =>
      'Контейнеры заменены, но хотя бы один работает неправильно. Посмотрите его журнал или вернитесь к предыдущей версии.';

  @override
  String get dkFiles => 'Файлы Compose';

  @override
  String get dkImageId => 'ID образа';

  @override
  String dkImageUpdates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count обновления образов',
      many: '$count обновлений образов',
      few: '$count обновления образов',
      one: '$count обновление образа',
    );
    return '$_temp0';
  }

  @override
  String get dkImages => 'Образы';

  @override
  String get dkImgLocal => 'Собран или загружен в этой системе';

  @override
  String get dkImgPinned => 'Закреплён за конкретным образом';

  @override
  String get dkImgPulled => 'Более новый образ уже скачан';

  @override
  String get dkInternal => 'Только внутренняя';

  @override
  String get dkJobGoBackHint => 'Посмотреть журнал или вернуться к предыдущей версии';

  @override
  String get dkJobPlanChanged => 'Тем временем что-то изменилось';

  @override
  String get dkJobPlanChangedHint =>
      'Образы, контейнеры или файлы Compose уже не те, что вы подтвердили. Работающие контейнеры не затронуты. Начните заново, чтобы увидеть текущее состояние.';

  @override
  String get dkJobRestoreFailed => 'Не удалось вернуться';

  @override
  String get dkJobRestored => 'Предыдущая версия снова работает';

  @override
  String get dkJobRestoredHint => 'Оставленная версия сохранена, к ней можно вернуться.';

  @override
  String get dkJobRestoring => 'Возврат к предыдущей версии';

  @override
  String get dkJobStillStarting =>
      'Проверка состояния не завершилась за время ожидания. Посмотрите ещё раз через несколько минут.';

  @override
  String get dkJobUpdated => 'Контейнеры обновлены';

  @override
  String get dkJobUpdatedHint => 'Новые контейнеры работают. Предыдущая версия сохранена.';

  @override
  String get dkKept => 'Предыдущая версия';

  @override
  String get dkKeptHint => 'Сохранена остановленной, до последнего обновления';

  @override
  String get dkKeptImage => 'сохранён для возврата';

  @override
  String get dkLoading => 'Чтение Docker …';

  @override
  String get dkLogs => 'Журнал';

  @override
  String get dkLogsEmpty => 'Контейнер ничего не вывел';

  @override
  String get dkLogsFollow => 'Следить';

  @override
  String get dkLogsMore => 'Показать больше';

  @override
  String dkLook(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Искать Docker на $count системы',
      many: 'Искать Docker на $count системах',
      few: 'Искать Docker на $count системах',
      one: 'Искать Docker на $count системе',
    );
    return '$_temp0';
  }

  @override
  String get dkLookHint =>
      'Проверяет системы, которые ещё не опрашивались о Docker. Ничего не устанавливается и не меняется.';

  @override
  String dkManaged(String name) {
    return 'Управляется $name';
  }

  @override
  String get dkMemoryLimit => 'Лимит памяти';

  @override
  String get dkMounts => 'Данные';

  @override
  String get dkNetworks => 'Сети';

  @override
  String get dkNeverStarted => 'Не запускался';

  @override
  String get dkNoCli => 'Docker здесь работает, но нет команды «docker». Она нужна приложению.';

  @override
  String get dkNone => 'В этой системе нет Docker. Приложение его не устанавливает.';

  @override
  String get dkNotAsked => 'Обновления образов ещё не проверены';

  @override
  String dkNoteAlso(String names) {
    return 'Compose также заменит или перезапустит: $names';
  }

  @override
  String get dkNoteData => 'Тома и данные не затрагиваются. Ничего не удаляется.';

  @override
  String get dkNoteDowntime => 'Эти контейнеры будут заменены и ненадолго станут недоступны.';

  @override
  String dkNoteDrift(String names) {
    return 'Изменено в файлах Compose с последнего запуска и будет применено: $names';
  }

  @override
  String get dkNoteKeepContainer => 'Текущий контейнер сохраняется остановленным, чтобы можно было вернуться.';

  @override
  String get dkNoteKeepImage => 'Текущие образы сохраняются, чтобы можно было вернуться.';

  @override
  String get dkNoteRelease =>
      'Приложение не знает, требует ли новая версия ручных действий. Если сомневаетесь, сначала прочитайте описание выпуска.';

  @override
  String get dkNoteRestoreData =>
      'Данные назад не возвращаются. Если новая версия преобразовала базу данных, старая может не запуститься. Тогда поможет резервная копия.';

  @override
  String get dkNoteRestoreSwap => 'Работающая сейчас версия сохраняется, к ней можно вернуться.';

  @override
  String dkNoteSpace(String free) {
    return 'Там, где Docker хранит образы, свободно только $free';
  }

  @override
  String get dkNothingDeleted => 'Приложение никогда не удаляет образы, тома и сети';

  @override
  String get dkNothingHere => 'Здесь ничего нет';

  @override
  String get dkPhaseReplacing => 'Замена контейнеров';

  @override
  String get dkPlanLoading => 'Проверка, что изменится …';

  @override
  String get dkPodman => 'Здесь вместо Docker отвечает Podman. Приложение им не управляет.';

  @override
  String get dkPortInside => 'Только между контейнерами';

  @override
  String get dkPortLocal => 'Только в самой системе';

  @override
  String get dkPortPublic => 'Доступен из сети';

  @override
  String get dkPorts => 'Порты';

  @override
  String get dkPrivileged => 'Этот контейнер имеет полные права на систему.';

  @override
  String dkProblems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count с ошибками',
      many: '$count с ошибками',
      few: '$count с ошибками',
      one: '$count с ошибкой',
    );
    return '$_temp0';
  }

  @override
  String get dkProject => 'Проект Compose';

  @override
  String get dkProjectAsWhole => 'Проект Compose обновляется целиком.';

  @override
  String get dkReadOnly => 'только чтение';

  @override
  String get dkRemoveKept => 'Удалить';

  @override
  String get dkRemoveKeptHint => 'Вернуться к ней отсюда больше не получится. Её образ и тома останутся в системе.';

  @override
  String get dkRemoveKeptTitle => 'Удалить предыдущую версию?';

  @override
  String get dkRestart => 'Перезапустить';

  @override
  String get dkRestartHint => 'Ненадолго станет недоступен.';

  @override
  String get dkRestartPolicy => 'Политика перезапуска';

  @override
  String dkRestartTitle(String name) {
    return 'Перезапустить $name?';
  }

  @override
  String get dkRestarting => 'Постоянно перезапускается';

  @override
  String get dkRestarts => 'Автоматические перезапуски';

  @override
  String get dkRestore => 'Предыдущая версия …';

  @override
  String get dkRestoreNow => 'Вернуться сейчас';

  @override
  String dkRestoreTitle(String name) {
    return 'Вернуться к предыдущей версии $name?';
  }

  @override
  String get dkRootless => 'Docker работает здесь без root, для одного пользователя. Приложение им не управляет.';

  @override
  String dkRunningOf(int running, int total) {
    return 'Работает $running из $total';
  }

  @override
  String get dkSingle => 'Отдельные контейнеры';

  @override
  String get dkSocket => 'Этот контейнер может управлять Docker, а значит, и всей системой.';

  @override
  String get dkStartedAt => 'Запущен';

  @override
  String get dkStarting => 'Запускается';

  @override
  String get dkStop => 'Остановить';

  @override
  String get dkStopHint => 'Останется выключенным, пока вы не запустите снова. Данные сохраняются.';

  @override
  String dkStopTitle(String name) {
    return 'Остановить $name?';
  }

  @override
  String get dkStoppedAt => 'Остановлен';

  @override
  String dkSystems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count системы с Docker',
      many: '$count систем с Docker',
      few: '$count системы с Docker',
      one: '$count система с Docker',
    );
    return '$_temp0';
  }

  @override
  String get dkUnavailable => 'Docker недоступен';

  @override
  String dkUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count не удалось проверить',
      many: '$count не удалось проверить',
      few: '$count не удалось проверить',
      one: '$count не удалось проверить',
    );
    return '$_temp0';
  }

  @override
  String get dkUnhealthy => 'Сообщает об ошибке';

  @override
  String get dkUnused => 'Не используется';

  @override
  String get dkUpdate => 'Обновить …';

  @override
  String get dkUpdateAvailable => 'Доступно обновление';

  @override
  String dkUpdateNamed(String name) {
    return 'Обновить $name …';
  }

  @override
  String get dkUpdateNow => 'Обновить сейчас';

  @override
  String get dkUpdateShort => 'Новый';

  @override
  String dkUpdateTitle(String name) {
    return 'Обновить $name?';
  }

  @override
  String get dkVolumes => 'Тома';

  @override
  String get download => 'Скачать';

  @override
  String downloadDone(String file) {
    return 'Файл $file скачан';
  }

  @override
  String get downloadHint => 'Узел скачивает файл прямо в хранилище';

  @override
  String get downloadIso => 'Скачать ISO';

  @override
  String get downloadSecurityHint =>
      'Используется только HTTPS с проверкой сертификата. Берите URL и контрольные суммы с официального сайта разработчика.';

  @override
  String get downloadTemplates => 'Скачать шаблоны';

  @override
  String get downloadTitle => 'Скачать ISO / шаблон';

  @override
  String get downloadUrl => 'HTTPS-ссылка';

  @override
  String downloadingFile(String file) {
    return 'Скачивание $file';
  }

  @override
  String durationDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days дня',
      many: '$days дней',
      few: '$days дня',
      one: '$days день',
    );
    return '$_temp0';
  }

  @override
  String durationDaysHours(int days, int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days дня $hours ч',
      many: '$days дней $hours ч',
      few: '$days дня $hours ч',
      one: '$days день $hours ч',
    );
    return '$_temp0';
  }

  @override
  String durationHours(int hours) {
    return '$hours ч';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours ч $minutes мин';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes мин';
  }

  @override
  String get edit => 'Изменить';

  @override
  String get editCommandTitle => 'Изменить команду';

  @override
  String get editConfiguration => 'Изменить конфигурацию';

  @override
  String get editServer => 'Изменить сервер';

  @override
  String get enabled => 'Включено';

  @override
  String get errorApiTitle => 'Proxmox сообщает об ошибке';

  @override
  String get errorAuthHint => 'Проверьте имя пользователя, токен или пароль, а также разрешения пользователя.';

  @override
  String get errorAuthTitle => 'Не удалось войти';

  @override
  String get errorCertificateChangedHint =>
      'Сервер предъявляет не тот сертификат, который закреплён. Если вы его обновили, проверьте новый сертификат и подтвердите доверие.';

  @override
  String get errorCertificateChangedTitle => 'Сертификат изменился';

  @override
  String get errorCertificateHint =>
      'Сертификат сервера ещё не признан доверенным. Чтобы продолжить, проверьте его отпечаток.';

  @override
  String get errorCertificateTitle => 'Недоверенный сертификат';

  @override
  String get errorConnectionHint =>
      'Проверьте адрес и то, находится ли это устройство в одной сети или VPN с сервером.';

  @override
  String get errorConnectionTitle => 'Сервер недоступен';

  @override
  String get errorMissingSecretHint =>
      'Сохранённых учётных данных нет на этом устройстве. Откройте настройки сервера и введите их снова.';

  @override
  String get errorMissingSecretTitle => 'Нет учётных данных';

  @override
  String get errorPermissionHint => 'У пользователя или токена нет разрешений Proxmox, необходимых для этого действия.';

  @override
  String get errorPermissionTitle => 'Недостаточно прав';

  @override
  String get errorProtocolHint => 'Сервер прислал неожиданный ответ. Это точно сервер Proxmox VE?';

  @override
  String get errorProtocolTitle => 'Неожиданный ответ';

  @override
  String get errorTimeoutTitle => 'Время ожидания истекло';

  @override
  String get errorUnknownTitle => 'Что-то пошло не так';

  @override
  String get favoriteMissing => 'Не найдено на этом сервере';

  @override
  String get favorites => 'Избранное';

  @override
  String get favoritesEmpty => 'Отметьте экземпляры звёздочкой, чтобы видеть их здесь.';

  @override
  String get fileName => 'Имя файла';

  @override
  String get filterAll => 'Все';

  @override
  String get filterRunning => 'Работают';

  @override
  String get filterStopped => 'Остановлены';

  @override
  String get firewall => 'Сетевой экран';

  @override
  String get firewallHint => 'Применять к этому интерфейсу правила сетевого экрана Proxmox';

  @override
  String get firmware => 'Прошивка';

  @override
  String get fmAccessChange => 'Сменить SSH-подключение';

  @override
  String fmAccessChanged(String name) {
    return '$name изменился с тех пор, как было выбрано это подключение. Возможно, это другая система с тем же номером или именем.';
  }

  @override
  String get fmAccessDemo => 'В демо нет SSH-подключения к этой системе';

  @override
  String get fmAccessHint =>
      'Выберите SSH-подключение, которое ведёт к этой системе. Приложение проверит, так ли это. Вы видите и меняете только то, что разрешено вошедшему пользователю.';

  @override
  String get fmAccessNone => 'Выбрать или настроить SSH-подключение';

  @override
  String fmAccessUnprovenBody(String address, String name) {
    return 'Подключение работает, но с этим пользователем приложение не может узнать, что это за машина. Если $address — не $name, потом вы измените файлы не на той системе.';
  }

  @override
  String get fmAccessUnprovenDo => 'Да, использовать';

  @override
  String fmAccessUnprovenTitle(String name) {
    return 'Это ведёт к $name?';
  }

  @override
  String fmActionsFor(String name) {
    return 'Действия: $name';
  }

  @override
  String get fmAdd => 'Загрузить или создать';

  @override
  String get fmArchiveDamaged => 'Архив повреждён';

  @override
  String get fmArchiveDamagedHint =>
      'Содержимое не соответствует контрольным суммам или структуре. Ничего не распаковано.';

  @override
  String get fmArchiveDuplicate => 'встречается дважды';

  @override
  String fmArchiveHolds(String files, String size) {
    return '$files, $size после распаковки';
  }

  @override
  String get fmArchiveHostile => 'Архив выглядит опасным';

  @override
  String get fmArchiveHostileHint =>
      'Он устроен так, чтобы раздуться до огромного размера. Приложение его не распаковывает.';

  @override
  String get fmArchiveIncompleteHint => 'Конец отсутствует. Ничего не распаковано.';

  @override
  String fmArchiveLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count записи будет пропущено: небезопасны или не поддерживаются',
      many: '$count записей будет пропущено: небезопасны или не поддерживаются',
      few: '$count записи будут пропущены: небезопасны или не поддерживаются',
      one: '$count запись будет пропущена: небезопасна или не поддерживается',
    );
    return '$_temp0';
  }

  @override
  String get fmArchiveReading => 'Чтение архива …';

  @override
  String get fmArchiveUnsafeLink => 'ссылка наружу';

  @override
  String get fmArchiveUnsafePath => 'ведёт за пределы папки';

  @override
  String get fmArchiveUnsupported => 'зашифровано или неизвестный метод';

  @override
  String get fmAscending => 'По возрастанию';

  @override
  String get fmBroken => 'цель отсутствует';

  @override
  String fmCancelTransfer(String name) {
    return 'Отменить: $name';
  }

  @override
  String get fmCancelled => 'Отменено';

  @override
  String get fmChangedBody =>
      'Файл был изменён после того, как вы его открыли. Перезапись заменит эти изменения; версия в системе сохранится как копия. Загрузка отбросит ваши изменения.';

  @override
  String get fmChangedDeleted =>
      'Этого файла больше нет в системе. Сохранение создаст его заново. Открыть его тогда сможет только владелец.';

  @override
  String get fmChangedLoad => 'Загрузить заново';

  @override
  String get fmChangedOutside => 'Файл изменили в системе, пока он был открыт здесь.';

  @override
  String get fmChangedOverwrite => 'Всё равно сохранить';

  @override
  String get fmClearTransfers => 'Убрать завершённые';

  @override
  String fmClipCopy(String host, String what) {
    return 'Копировать $what с $host';
  }

  @override
  String fmClipMove(String host, String what) {
    return 'Переместить $what на $host';
  }

  @override
  String get fmClipWhere => 'Откройте папку назначения на любой системе.';

  @override
  String fmCloseTab(String name) {
    return 'Закрыть вкладку $name';
  }

  @override
  String get fmCompareTitle => 'От этой версии к вашему тексту';

  @override
  String get fmCompress => 'Упаковать в архив';

  @override
  String get fmCompressDo => 'Упаковать';

  @override
  String get fmCompressHint =>
      'Открыть архив сможет только вошедший пользователь, что бы в нём ни было. Содержимое идёт через телефон.';

  @override
  String get fmCompressTarHint => 'сохраняет права и ссылки Linux';

  @override
  String get fmCompressZipHint => 'открывается везде, и в Windows';

  @override
  String get fmConfigFiles => 'Файлы конфигурации';

  @override
  String get fmConflictFolderHint => 'Папки никогда не объединяются и не перезаписываются.';

  @override
  String get fmConflictHint =>
      'Перезапись безвозвратно записывает новое содержимое в существующие файлы. Их владелец, права и списки доступа сохраняются.';

  @override
  String fmConflictLargeHint(int mib) {
    return 'Приложение не перезаписывает файлы больше $mib МиБ: при обрыве связи мог бы остаться неполный файл. Оставьте оба или сначала удалите старый.';
  }

  @override
  String get fmConflictMoveHint =>
      'Перемещение никогда ничего не заменяет. Оставьте оба или сначала удалите существующее.';

  @override
  String fmConflictTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count имени уже занято',
      many: '$count имён уже занято',
      few: '$count имени уже заняты',
      one: '$count имя уже занято',
    );
    return '$_temp0';
  }

  @override
  String get fmCopyAccessBody =>
      'Приложение не может узнать, защищён ли оригинал списком доступа (ACL). С теми же правами копию могло бы прочитать больше пользователей, чем оригинал.';

  @override
  String get fmCopyAccessPrivate => 'Только владелец';

  @override
  String get fmCopyAccessSame => 'Права как у оригинала';

  @override
  String get fmCopyAccessTitle => 'Кто может открывать копии?';

  @override
  String get fmCopyHere => 'Копировать сюда';

  @override
  String fmCopyHereTo(String host) {
    return 'Копировать на $host';
  }

  @override
  String get fmCopyPath => 'Скопировать путь';

  @override
  String get fmCopyTo => 'Копировать в …';

  @override
  String get fmCounting => 'Просмотр содержимого …';

  @override
  String get fmCriticalAdd => 'Поместить в системную папку?';

  @override
  String get fmCriticalBody =>
      'От этого зависит система или вход в неё. Ошибка может остановить службы, лишить вас доступа или помешать запуску.';

  @override
  String get fmCriticalDelete => 'От этого зависит система или вход в неё.';

  @override
  String fmCriticalSave(String name) {
    return 'Сохранить системный файл $name?';
  }

  @override
  String get fmCrossFrom => 'Откуда';

  @override
  String get fmCrossHint =>
      'Всё идёт через телефон в зашифрованном виде и не сохраняется на нём. Расходуется трафик на приём и отправку. Владельцы, списки доступа и особые права не переносятся.';

  @override
  String get fmCrossMoveHint =>
      'Оригинал остаётся. Между системами приложение не перемещает; вы сможете удалить его, проверив копию.';

  @override
  String get fmCrossPrivate => 'Открыть сможет только вошедший пользователь';

  @override
  String get fmCrossPrivateHint => 'Иначе копии получат права оригиналов, без учёта их списков доступа.';

  @override
  String get fmCrossTitle => 'Копирование на другую систему';

  @override
  String get fmCrossTo => 'Куда';

  @override
  String get fmCrossVerify => 'Прочитать обратно и сравнить';

  @override
  String get fmCrossVerifyHint =>
      'Доказывает, что каждый файл пришёл без изменений. Расходует примерно вдвое больше трафика.';

  @override
  String get fmDeleteBody => 'Это нельзя отменить.';

  @override
  String fmDeleteFolderBody(String files, String folders) {
    return 'Будет окончательно удалено: $files, $folders. Это нельзя отменить.';
  }

  @override
  String fmDeleteMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Удалить $count объекта?',
      many: 'Удалить $count объектов?',
      few: 'Удалить $count объекта?',
      one: 'Удалить $count объект?',
    );
    return '$_temp0';
  }

  @override
  String fmDeleteSize(String size) {
    return 'Размер: $size';
  }

  @override
  String fmDeleteTitle(String name) {
    return 'Удалить $name?';
  }

  @override
  String fmDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Удалено $count объекта',
      many: 'Удалено $count объектов',
      few: 'Удалено $count объекта',
      one: 'Удалён $count объект',
    );
    return '$_temp0';
  }

  @override
  String get fmDeleting => 'Удаление …';

  @override
  String get fmDescending => 'По убыванию';

  @override
  String get fmDiscard => 'Отбросить';

  @override
  String fmDone(String size) {
    return 'Готово, $size';
  }

  @override
  String get fmDownload => 'Скачать';

  @override
  String get fmEmpty => 'Папка пуста';

  @override
  String get fmEnter => 'Вход';

  @override
  String fmEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count объекта',
      many: '$count объектов',
      few: '$count объекта',
      one: '$count объект',
    );
    return '$_temp0';
  }

  @override
  String get fmErrAttributes => 'Нельзя сохранить владельца или права';

  @override
  String get fmErrAttributesCopied => 'Всё скопировано, но некоторые папки может открыть только их владелец.';

  @override
  String get fmErrAttributesHint => 'Вошедший пользователь не может их задать. Ничего не изменено.';

  @override
  String get fmErrChanged => 'Изменено за это время';

  @override
  String fmErrChangedHint(String path) {
    return '$path уже не то, что вы видели. Больше ничего не изменено.';
  }

  @override
  String get fmErrCrossDevice => 'На другой файловой системе';

  @override
  String get fmErrCrossDeviceHint => 'Просто переместить туда нельзя.';

  @override
  String get fmErrDevice => 'Телефон не может это открыть';

  @override
  String get fmErrDeviceFull => 'На телефоне нет места';

  @override
  String get fmErrDeviceHint => 'Выберите другое место или файл.';

  @override
  String get fmErrExists => 'Уже существует';

  @override
  String fmErrExistsHint(String name) {
    return '$name там уже есть. Ничего не перезаписано.';
  }

  @override
  String get fmErrFailed => 'Сервер отклонил это';

  @override
  String get fmErrIncomplete => 'Передано не полностью';

  @override
  String get fmErrIncompleteHint => 'Полученное не совпадает с оригиналом. Цель не заменена.';

  @override
  String get fmErrIntoItself => 'Папку нельзя поместить в саму себя';

  @override
  String get fmErrLost => 'Соединение потеряно';

  @override
  String get fmErrLostHint => 'Неизвестно, применилось ли последнее изменение. Проверьте папку, прежде чем повторять.';

  @override
  String get fmErrMount => 'Здесь что-то смонтировано';

  @override
  String fmErrMountHint(String path) {
    return '$path — другая файловая система, возможно диск или общая папка. Отсюда она не удаляется.';
  }

  @override
  String get fmErrNoSftp => 'Нет доступа к файлам';

  @override
  String get fmErrNoSftpHint => 'SSH-сервер не предлагает SFTP. Приложение ничего в этом не меняет; терминал работает.';

  @override
  String get fmErrNoSpace => 'Нет места';

  @override
  String get fmErrNoSpaceHint => 'Файловая система сервера заполнена.';

  @override
  String get fmErrNotFound => 'Больше не существует';

  @override
  String fmErrNotFoundHint(String path) {
    return '$path не существует.';
  }

  @override
  String get fmErrPermission => 'Нет прав';

  @override
  String fmErrPermissionHint(String path) {
    return 'Вошедшему пользователю это запрещено: $path.';
  }

  @override
  String get fmErrProtected => 'Часть системы';

  @override
  String fmErrProtectedHint(String path) {
    return 'Без $path система не будет работать. Приложение не удаляет и не перемещает это.';
  }

  @override
  String get fmErrReadOnly => 'Файловая система только для чтения';

  @override
  String get fmErrTooMany => 'Слишком много для этого';

  @override
  String fmErrTooManyHint(int count) {
    return 'Приложение обрабатывает не более $count объектов за раз. Используйте терминал.';
  }

  @override
  String get fmErrUnsafe => 'Нельзя безопасно перезаписать';

  @override
  String get fmErrUnsupported => 'С этим невозможно';

  @override
  String get fmExecute => 'Запуск';

  @override
  String get fmExternal => 'Другие SSH-серверы';

  @override
  String get fmExtract => 'Распаковать';

  @override
  String get fmExtractFolder => 'Имя новой папки';

  @override
  String get fmExtractHint =>
      'Распаковка всегда создаёт новую папку и ничего не перезаписывает. Содержимое идёт через телефон, потому что SFTP не умеет распаковывать на сервере.';

  @override
  String get fmExtractInto => 'Папка назначения';

  @override
  String get fmExtractKeep => 'Права из архива';

  @override
  String get fmExtractKeepHint =>
      'Иначе файлы сможет открыть только вошедший пользователь. Другие никогда не могут записывать.';

  @override
  String fmFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count файла',
      many: '$count файлов',
      few: '$count файла',
      one: '$count файл',
    );
    return '$_temp0';
  }

  @override
  String fmFilesOf(String name) {
    return 'Файлы: $name';
  }

  @override
  String get fmFind => 'Найти';

  @override
  String get fmFindSpace => 'Что занимает место?';

  @override
  String fmFirst(String name) {
    return '$name следующим';
  }

  @override
  String fmFolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count папки',
      many: '$count папок',
      few: '$count папки',
      one: '$count папка',
    );
    return '$_temp0';
  }

  @override
  String get fmForeverHint => 'Освобождает место. Отменить нельзя.';

  @override
  String fmFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count результата внутри этой папки',
      many: '$count результатов внутри этой папки',
      few: '$count результата внутри этой папки',
      one: '$count результат внутри этой папки',
    );
    return '$_temp0';
  }

  @override
  String fmFoundMany(int count) {
    return 'Первые $count результатов. Введите больше, чтобы уточнить.';
  }

  @override
  String fmFree(String free, String size) {
    return 'Свободно $free из $size';
  }

  @override
  String get fmGoTo => 'Перейти к пути';

  @override
  String get fmGroup => 'Группа';

  @override
  String get fmGroupAclHint =>
      'Если у этого объекта есть список доступа (ACL), права группы действуют и для указанных в нём пользователей и групп.';

  @override
  String get fmHidden => 'Скрытые файлы';

  @override
  String get fmHiddenHint => 'Имена, начинающиеся с точки, в том числе копии этого приложения';

  @override
  String get fmHomeFolder => 'Личная папка';

  @override
  String get fmHomeSearch => 'Поиск систем';

  @override
  String get fmInPlaceDo => 'Записать напрямую';

  @override
  String get fmInPlaceNoBackup =>
      'В этой папке нельзя создавать файлы, поэтому копии не будет. Если соединение прервётся во время записи, файл может остаться неполным.';

  @override
  String get fmInPlaceTitle => 'Записать прямо в файл?';

  @override
  String fmInterrupted(String amount) {
    return 'Прервано на $amount';
  }

  @override
  String get fmKeepBoth => 'Оставить оба';

  @override
  String get fmKeepEditing => 'Продолжить правку';

  @override
  String get fmKindFile => 'Файл';

  @override
  String get fmKindFolder => 'Папка';

  @override
  String get fmKindLink => 'Ссылка';

  @override
  String get fmKindSpecial => 'Устройство или сокет';

  @override
  String get fmLineNumbers => 'Номера строк';

  @override
  String fmLinksOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Пропущено $count ссылки, ведущей наружу',
      many: 'Пропущено $count ссылок, ведущих наружу',
      few: 'Пропущены $count ссылки, ведущие наружу',
      one: 'Пропущена $count ссылка, ведущая наружу',
    );
    return '$_temp0';
  }

  @override
  String get fmLogs => 'Посмотреть журналы';

  @override
  String get fmMatchCase => 'С учётом регистра';

  @override
  String fmMatchOf(int at, int count) {
    return '$at из $count';
  }

  @override
  String get fmModified => 'Изменён';

  @override
  String fmMorePlaces(int count) {
    return 'Другие места ($count)';
  }

  @override
  String get fmMountsUnknown =>
      'Сервер не сообщает, смонтированы ли внутри диск или общая папка. Тогда их содержимое тоже было бы удалено.';

  @override
  String get fmMove => 'Переместить';

  @override
  String get fmMoveByCopy =>
      'Туда приложение может только скопировать, через телефон и с расходом трафика. Списки доступа и особые атрибуты не копируются. Поэтому оригинал остаётся. Удалите его сами, когда проверите копию.';

  @override
  String get fmMoveByCopyDo => 'Скопировать';

  @override
  String get fmMoveHere => 'Переместить сюда';

  @override
  String get fmMoveTo => 'Переместить в …';

  @override
  String get fmMoving => 'Перемещение …';

  @override
  String get fmNameInvalid => 'Такое имя невозможно';

  @override
  String get fmNameTaken => 'Такое имя здесь уже есть';

  @override
  String get fmNewFile => 'Новый текстовый файл';

  @override
  String get fmNewFolder => 'Новая папка';

  @override
  String get fmNewTab => 'Новая вкладка';

  @override
  String get fmNext => 'Далее';

  @override
  String get fmNoHost => 'Этого SSH-хоста больше нет.';

  @override
  String get fmNoTransfers => 'Нет передач';

  @override
  String get fmNoVersions => 'При каждом сохранении остаётся прежняя версия. Пока их нет.';

  @override
  String fmNotSetUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count системы без SSH-подключения',
      many: '$count систем без SSH-подключения',
      few: '$count системы без SSH-подключения',
      one: '$count система без SSH-подключения',
    );
    return '$_temp0';
  }

  @override
  String get fmNotText => 'Это не текстовый файл. Его можно скачать.';

  @override
  String get fmNothingFound => 'Ничего не найдено';

  @override
  String get fmOnePane => 'Одно окно';

  @override
  String get fmOnlyHidden => 'Здесь только скрытые файлы. Их можно показать в разделе «Вид».';

  @override
  String get fmOpenFolder => 'Открыть';

  @override
  String get fmOpenInTab => 'Открыть в новой вкладке';

  @override
  String get fmOpenText => 'Открыть как текст';

  @override
  String get fmOtherServerOpen => 'Да, открыть';

  @override
  String fmOtherServerUnproven(String server, String address, String name) {
    return 'Приложение сейчас не подключено к $server и не может это проверить. $address — всё ещё $name? Иначе вы измените файлы не на той системе.';
  }

  @override
  String get fmOthers => 'Остальные';

  @override
  String fmOverwrite(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Перезаписать $count файла',
      many: 'Перезаписать $count файлов',
      few: 'Перезаписать $count файла',
      one: 'Перезаписать $count файл',
    );
    return '$_temp0';
  }

  @override
  String fmOverwriteTitle(String name) {
    return 'Перезаписать $name?';
  }

  @override
  String get fmOwner => 'Владелец';

  @override
  String get fmOwnerChange => 'Сменить владельца';

  @override
  String get fmOwnerFolder => 'Меняется только сама папка, а не её содержимое.';

  @override
  String fmOwnerOf(String name) {
    return 'Владелец $name';
  }

  @override
  String get fmOwnerSpecialBits => 'Программа с особыми правами (setuid, capabilities) их потеряет.';

  @override
  String get fmOwnerUnknown => 'Такого имени здесь нет. Можно указать номер.';

  @override
  String get fmPartEnd => 'Конец файла';

  @override
  String fmPartHint(String size) {
    return 'Файлы больше $size показываются частями и здесь не редактируются.';
  }

  @override
  String fmPartOf(String from, String to, String size) {
    return '$from–$to из $size';
  }

  @override
  String get fmPartStart => 'Начало файла';

  @override
  String get fmPath => 'Путь';

  @override
  String get fmPathInvalid => 'Путь начинается с /';

  @override
  String fmPause(String name) {
    return 'Приостановить $name';
  }

  @override
  String get fmPauseAll => 'Приостановить все';

  @override
  String fmPaused(String amount) {
    return 'Приостановлено на $amount';
  }

  @override
  String get fmPermissions => 'Права';

  @override
  String get fmPermissionsChange => 'Изменить права';

  @override
  String fmPermissionsOf(String name) {
    return 'Права: $name';
  }

  @override
  String get fmPictureFailed => 'Это изображение нельзя показать. Его можно скачать.';

  @override
  String fmPictureTooLarge(String size) {
    return 'Изображения больше $size здесь не показываются. Его можно скачать.';
  }

  @override
  String get fmPin => 'Закрепить';

  @override
  String get fmPlaceAdd => 'Добавить папку';

  @override
  String get fmPlaceDocker => 'Данные Docker';

  @override
  String fmPlaceEdit(String name) {
    return 'Изменить $name';
  }

  @override
  String get fmPlaceEtc => 'Конфигурация системы';

  @override
  String get fmPlaceLog => 'Системные журналы';

  @override
  String get fmPlaceMnt => 'Подключённые хранилища';

  @override
  String get fmPlaceName => 'Название (необязательно)';

  @override
  String get fmPlaceNas => 'Общие папки NAS';

  @override
  String get fmPlaceOpt => 'Дополнительное ПО';

  @override
  String get fmPlacePve => 'Конфигурация Proxmox';

  @override
  String fmPlaceRemove(String name) {
    return 'Убрать $name';
  }

  @override
  String get fmPlaceRoot => 'Вся файловая система';

  @override
  String get fmPlaceSrv => 'Данные служб';

  @override
  String get fmPlaceUsers => 'Папки пользователей';

  @override
  String get fmPlaceVz => 'Локальное хранилище Proxmox';

  @override
  String get fmPlaces => 'Быстрый доступ';

  @override
  String get fmPlacesEdit => 'Изменить быстрый доступ';

  @override
  String get fmPlacesHint => 'Другие важные папки появятся здесь, когда приложение подключится и найдёт их.';

  @override
  String get fmPlacesOn => 'Система';

  @override
  String fmPlacesOwn(String host) {
    return 'Ваши папки на $host';
  }

  @override
  String get fmPlacesOwnEmpty => 'Добавьте папки, которые нужны часто. Звёздочка в папке делает то же самое.';

  @override
  String get fmPrevious => 'Назад';

  @override
  String fmProgressOf(int done, int total) {
    return '$done из $total';
  }

  @override
  String get fmRead => 'Чтение';

  @override
  String get fmRecent => 'Недавно открытые';

  @override
  String get fmRecentClear => 'Очистить историю';

  @override
  String get fmRecentCleared => 'История очищена';

  @override
  String get fmRecentEmpty =>
      'Здесь появятся открытые текстовые файлы. Сохраняются только место и время, только на этом телефоне.';

  @override
  String get fmRecentKeep => 'Запоминать открытые файлы';

  @override
  String get fmRecentOff => 'История выключена. Приложение не запоминает, какие файлы вы открываете.';

  @override
  String get fmRecentOptions => 'Параметры истории';

  @override
  String get fmRecentRemove => 'Убрать из истории';

  @override
  String get fmReconnecting => 'Соединение потеряно, повтор …';

  @override
  String get fmRedo => 'Повторить';

  @override
  String fmRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Пропущено $count небезопасной записи',
      many: 'Пропущено $count небезопасных записей',
      few: 'Пропущены $count небезопасные записи',
      one: 'Пропущена $count небезопасная запись',
    );
    return '$_temp0';
  }

  @override
  String get fmRename => 'Переименовать';

  @override
  String fmRenameTitle(String name) {
    return 'Переименовать $name';
  }

  @override
  String get fmReplace => 'Заменить';

  @override
  String get fmReplaceAll => 'Заменить все';

  @override
  String get fmReplaceWith => 'Заменить на';

  @override
  String get fmResumeAll => 'Продолжить все';

  @override
  String fmRetryTransfer(String name) {
    return 'Передать $name ещё раз';
  }

  @override
  String get fmReview => 'Ваши изменения';

  @override
  String fmReviewCount(int added, int removed) {
    return 'Строк добавлено: $added, удалено: $removed';
  }

  @override
  String get fmReviewFirst => 'Показывать изменения перед сохранением';

  @override
  String get fmReviewNone => 'Различий нет';

  @override
  String get fmReviewRough => 'Файлы слишком различаются для построчного сравнения.';

  @override
  String get fmReviewShow => 'Показать изменения';

  @override
  String get fmRootHint => 'Здесь вы работаете с правами root';

  @override
  String get fmSaveUnknown =>
      'Соединение потеряно. Неизвестно, сохранён ли файл. Ваш текст на месте; сохраните ещё раз, чтобы проверить.';

  @override
  String get fmSaved => 'Сохранено. Прежняя версия осталась.';

  @override
  String get fmSavedNoBackup => 'Сохранено, без копии';

  @override
  String get fmSearch => 'Поиск';

  @override
  String get fmSearchBelow => 'Искать и во вложенных папках';

  @override
  String get fmSearchHint => 'Имя';

  @override
  String get fmSelectAll => 'Выбрать все';

  @override
  String fmSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Выбрано $count',
      many: 'Выбрано $count',
      few: 'Выбрано $count',
      one: 'Выбран $count',
    );
    return '$_temp0';
  }

  @override
  String get fmSetUp => 'Настроить';

  @override
  String get fmShowFolder => 'Открыть папку';

  @override
  String get fmShowPicture => 'Показать изображение';

  @override
  String get fmShowRights => 'Показывать права и владельца';

  @override
  String get fmSkip => 'Пропустить';

  @override
  String get fmSkipDenied => 'нет прав';

  @override
  String get fmSkipMount => 'другой диск';

  @override
  String get fmSkipNetwork => 'сетевая папка';

  @override
  String get fmSkipVirtual => 'виртуальная, места не занимает';

  @override
  String fmSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'пропущено $count специального файла',
      many: 'пропущено $count специальных файлов',
      few: 'пропущено $count специальных файла',
      one: 'пропущен $count специальный файл',
    );
    return '$_temp0';
  }

  @override
  String get fmSourceChanged => 'оригинал за это время изменился';

  @override
  String get fmSpace => 'Анализ места';

  @override
  String get fmSpaceCut => 'Слишком много записей: учтена только часть. Начните с вложенной папки.';

  @override
  String get fmSpaceDirect => 'Файлы прямо здесь';

  @override
  String get fmSpaceFolders => 'Папки по размеру';

  @override
  String get fmSpaceLargestFiles => 'Самые большие файлы';

  @override
  String get fmSpaceLargestFolders => 'Самые большие папки';

  @override
  String get fmSpaceMountsUnknown =>
      'Сервер не сообщает, что куда подключено. Сетевые папки и другие диски могли попасть в подсчёт.';

  @override
  String get fmSpaceNote =>
      'Учитываются размеры файлов по данным SFTP. Разреженные файлы, например диски ВМ, кажутся больше, чем занимают, а жёсткие ссылки считаются каждый раз. Ничего не меняется и не удаляется.';

  @override
  String get fmSpacePartly => 'частично';

  @override
  String get fmSpaceSkipped => 'Не учтено';

  @override
  String fmSpaceSoFar(String files, String size) {
    return 'Пока $files, $size';
  }

  @override
  String get fmSpaceUpTo => 'На уровень выше';

  @override
  String fmSpaceUsedBy(String path, String size) {
    return '$size в $path';
  }

  @override
  String get fmSpaceVirtual => 'Эта папка создана ядром и не занимает места.';

  @override
  String get fmStateConnected => 'подключено';

  @override
  String get fmStateOff => 'выключено';

  @override
  String fmStorageMounted(String path) {
    return 'Находится в подключённом хранилище $path. Возможно, его используют и другие системы.';
  }

  @override
  String fmStorageShared(String path) {
    return 'Находится в сетевом хранилище $path. Изменения увидят все, кто им пользуется.';
  }

  @override
  String fmSwitchServer(String name) {
    return 'Перейти на $name';
  }

  @override
  String get fmSwitchServerBody =>
      'Эта система относится к другому серверу Proxmox. При переходе закроются открытые папки, передачи и сеансы терминала.';

  @override
  String fmSwitchServerTitle(String name) {
    return 'Перейти на $name?';
  }

  @override
  String get fmSystemsUnknown => 'Системы появятся здесь после первого подключения к этому серверу.';

  @override
  String fmTabCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count вкладки',
      many: '$count вкладок',
      few: '$count вкладки',
      one: '$count вкладка',
    );
    return '$_temp0';
  }

  @override
  String fmTabOf(String folder, String host) {
    return '$folder на $host';
  }

  @override
  String get fmTabs => 'Открытые папки';

  @override
  String get fmTarget => 'Указывает на';

  @override
  String get fmTerminalHere => 'Терминал в этой папке';

  @override
  String get fmTerminalHereNot => 'Имя этой папки небезопасно для команды. Откройте терминал и перейдите туда вручную.';

  @override
  String fmTerminalOf(String name) {
    return 'Терминал $name';
  }

  @override
  String fmTimeLeft(String time) {
    return 'осталось $time';
  }

  @override
  String get fmTitle => 'Файлы';

  @override
  String get fmToTrash => 'В корзину';

  @override
  String get fmToTrashHint => 'Можно восстановить. Место освободится только после очистки корзины.';

  @override
  String fmTooLargeToSave(String size) {
    return 'Здесь можно править файлы до $size';
  }

  @override
  String get fmTransfers => 'Передачи';

  @override
  String fmTransfersDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count передачи завершено',
      many: '$count передач завершено',
      few: '$count передачи завершены',
      one: '$count передача завершена',
    );
    return '$_temp0';
  }

  @override
  String fmTransfersFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ошибок: $count',
      many: 'Ошибок: $count',
      few: 'Ошибок: $count',
      one: 'Ошибок: $count',
    );
    return '$_temp0';
  }

  @override
  String get fmTransfersHint =>
      'Не закрывайте приложение во время передачи. Прерванное можно продолжить позже, даже после перезапуска.';

  @override
  String get fmTransfersOk => 'Без ошибок';

  @override
  String fmTransfersOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count незавершённой передачи',
      many: '$count незавершённых передач',
      few: '$count незавершённые передачи',
      one: '$count незавершённая передача',
    );
    return '$_temp0';
  }

  @override
  String get fmTrash => 'Корзина';

  @override
  String fmTrashAbout(String host) {
    return 'Корзина вошедшего пользователя на $host, общая с рабочим столом, если он есть. Само собой ничего не удаляется.';
  }

  @override
  String get fmTrashEmpty => 'Корзина пуста';

  @override
  String get fmTrashEmptyDo => 'Очистить корзину';

  @override
  String get fmTrashEmptyTitle => 'Очистить корзину?';

  @override
  String fmTrashFrom(String folder) {
    return 'из $folder';
  }

  @override
  String get fmTrashNoTitle => 'Корзина здесь невозможна';

  @override
  String get fmTrashNotPrivate =>
      'Приложение не может держать там корзину, защищённую от других пользователей. Возможно только окончательное удаление.';

  @override
  String get fmTrashOtherDisk =>
      'Это лежит в сетевой папке или на файловой системе без своей корзины. Перенос означал бы копирование всего. Возможно только окончательное удаление.';

  @override
  String get fmTrashPurgeBody => 'Удаление окончательное, отменить его нельзя.';

  @override
  String get fmTrashRestore => 'Восстановить';

  @override
  String fmTrashRestored(String folder, String name) {
    return '$name снова в $folder';
  }

  @override
  String fmTrashStays(int count) {
    return 'Останется, отсюда удалить нельзя: $count';
  }

  @override
  String fmTrashed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count записи перемещено в корзину',
      many: '$count записей перемещено в корзину',
      few: '$count записи перемещены в корзину',
      one: '$count запись перемещена в корзину',
    );
    return '$_temp0';
  }

  @override
  String get fmTwoPanes => 'Два окна';

  @override
  String get fmType => 'Тип';

  @override
  String get fmUndo => 'Отменить';

  @override
  String fmUnfit(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n имени там невозможны и пропущены',
      many: '$n имён там невозможны и пропущены',
      few: '$n имени там невозможны и пропущены',
      one: '$n имя там невозможно и пропущено',
    );
    return '$_temp0';
  }

  @override
  String get fmUnpin => 'Открепить';

  @override
  String get fmUnreadableName =>
      'Приложение не может точно отобразить это имя. Для безопасности оно ничего здесь не меняет; используйте терминал.';

  @override
  String get fmUnsaved => 'Не сохранено';

  @override
  String get fmUnsavedBody => 'Ваши изменения в этом файле не сохранены.';

  @override
  String get fmUnsavedTitle => 'Отбросить изменения?';

  @override
  String get fmUpload => 'Загрузить с телефона';

  @override
  String get fmVerified => 'проверено';

  @override
  String get fmVerifyUploads => 'Перечитывать загруженное';

  @override
  String get fmVerifyUploadsHint => 'Сравнивает то, что пришло, с файлом. Столько же трафика ещё раз.';

  @override
  String fmVerifying(String amount) {
    return 'Проверка: $amount';
  }

  @override
  String get fmVersionLoad => 'Загрузить в редактор';

  @override
  String get fmVersionLoaded => 'Загружено в редактор. Сохраните, чтобы применить.';

  @override
  String get fmVersions => 'Прежние версии';

  @override
  String get fmVersionsHint =>
      'Они лежат скрытыми файлами рядом с оригиналом, и прочитать их может только его владелец. Приложение само их не удаляет.';

  @override
  String fmVersionsOf(String name) {
    return 'Прежние версии: $name';
  }

  @override
  String get fmView => 'Вид';

  @override
  String get fmWaiting => 'Ожидает';

  @override
  String fmWaitingAt(int n) {
    return 'Ожидает, место $n';
  }

  @override
  String get fmWorldWritable => 'Любой пользователь системы сможет это изменить.';

  @override
  String get fmWrapLines => 'Переносить длинные строки';

  @override
  String get fmWrite => 'Запись';

  @override
  String get forget => 'Забыть';

  @override
  String get forgetCertificateBody => 'При следующем подключении вам снова будет предложено проверить сертификат.';

  @override
  String get forgetCertificateTitle => 'Забыть сертификат?';

  @override
  String fragmentation(String value) {
    return 'Фрагментация $value';
  }

  @override
  String freeOf(String free, String total) {
    return '$free из $total свободно';
  }

  @override
  String freeRam(String free) {
    return '$free RAM свободно';
  }

  @override
  String get fromUrlTab => 'По ссылке';

  @override
  String get fullClone => 'Полный';

  @override
  String get fullCloneHint => 'Независимая копия всех дисков; требует места на весь их объём.';

  @override
  String get gatewayOptional => 'Шлюз (необязательно)';

  @override
  String get general => 'Общее';

  @override
  String growDisk(String disk) {
    return 'Увеличить $disk';
  }

  @override
  String get growDiskAction => 'Увеличить диск';

  @override
  String get guestAgent => 'Гостевой агент QEMU';

  @override
  String get guestAgentHint => 'Включите, если установите в VM qemu-guest-agent';

  @override
  String guestDeleted(String name) {
    return 'Экземпляр $name удалён';
  }

  @override
  String get guideHint =>
      'Приложение только вводит команду. Вы сами отправляете её клавишей Enter и отвечаете на вопросы.';

  @override
  String get guideInsert => 'Вставить';

  @override
  String get guideNext => 'Следующий шаг';

  @override
  String get guidePrevious => 'Предыдущий шаг';

  @override
  String get hapticsHint => 'Короткая вибрация при действиях и подтверждениях';

  @override
  String get hapticsTitle => 'Виброотклик';

  @override
  String get hardware => 'Оборудование';

  @override
  String get healthCritical => 'Критично';

  @override
  String get healthGood => 'Хорошо';

  @override
  String get healthUnknown => 'Неизвестно';

  @override
  String get healthWarning => 'Предупреждение';

  @override
  String get healthy => 'Исправен';

  @override
  String get hidePassword => 'Скрыть';

  @override
  String get historyAverage => 'Среднее';

  @override
  String historyClusterSource(String step) {
    return 'Данные RRD Proxmox со всех узлов в сети, интервал усреднения – $step.';
  }

  @override
  String get historyCpu => 'Загрузка CPU';

  @override
  String get historyDay => 'День';

  @override
  String get historyHour => 'Час';

  @override
  String get historyIn => 'Входящий';

  @override
  String get historyLatest => 'Последнее';

  @override
  String get historyMemory => 'Использование памяти';

  @override
  String historyMemoryOf(String used, String total) {
    return '$used из $total';
  }

  @override
  String get historyMonth => 'Месяц';

  @override
  String get historyNetwork => 'Сетевой трафик';

  @override
  String get historyNoData => 'У Proxmox пока нет данных за этот период.';

  @override
  String get historyOpen => 'Открыть историю';

  @override
  String get historyOut => 'Исходящий';

  @override
  String get historyPeak => 'Максимум';

  @override
  String historySource(String node, String step) {
    return 'Данные RRD Proxmox с узла $node, интервал усреднения – $step.';
  }

  @override
  String get historyTitle => 'История';

  @override
  String get historyWeek => 'Неделя';

  @override
  String get historyYear => 'Год';

  @override
  String get hostname => 'Имя хоста';

  @override
  String get hostnameHint => 'например, web-01';

  @override
  String get ifaceBond => 'Bond';

  @override
  String get ifaceBridge => 'Мост';

  @override
  String get ifaceBridgeVlanAware => 'Мост с поддержкой VLAN';

  @override
  String ifaceGateway(String address) {
    return 'шлюз $address';
  }

  @override
  String get ifaceInactive => 'Неактивен';

  @override
  String ifaceOn(String device) {
    return 'на $device';
  }

  @override
  String get ifacePending => 'Не применено';

  @override
  String get ifacePort => 'Сетевой порт';

  @override
  String ifacePorts(String ports) {
    return 'порты $ports';
  }

  @override
  String get ifaceThisApp => 'Это приложение';

  @override
  String ifaceVlan(String id) {
    return 'VLAN $id';
  }

  @override
  String get inactive => 'Неактивно';

  @override
  String get includeRam => 'Сохранить содержимое RAM';

  @override
  String get includeRamHint => 'Сохраняет рабочее состояние; занимает больше времени и требует места под RAM';

  @override
  String get increase => 'Увеличить';

  @override
  String get instance => 'Экземпляр';

  @override
  String instanceNotFound(int vmid) {
    return 'Экземпляр $vmid не найден';
  }

  @override
  String get instances => 'Экземпляры';

  @override
  String interfaceRemoved(String key) {
    return 'Интерфейс $key удалён';
  }

  @override
  String interfaceSaved(String key) {
    return 'Интерфейс $key сохранён';
  }

  @override
  String get invalidNumber => 'Неверное число';

  @override
  String ioWait(String value) {
    return 'Ожидание I/O $value';
  }

  @override
  String get ipAddressCidr => 'Адрес/префикс';

  @override
  String ipNone(String family) {
    return 'без $family';
  }

  @override
  String get ipOff => 'Выкл.';

  @override
  String get ipStatic => 'Вручную';

  @override
  String get isoImage => 'ISO-образ';

  @override
  String get jobRunNotFound => 'Запуск не найден';

  @override
  String get jobRunUnknown => 'Не определён';

  @override
  String get jobRunUnknownHint =>
      'Последний запуск показывается, только если его можно однозначно отнести к этому заданию (ежедневные или еженедельные расписания).';

  @override
  String get keepDaily => 'Дневные';

  @override
  String get keepHourly => 'Почасовые';

  @override
  String get keepLast => 'Последние';

  @override
  String get keepMonthly => 'Месячные';

  @override
  String get keepSecretHint => 'Оставьте пустым, чтобы не менять сохранённое значение';

  @override
  String get keepWeekly => 'Недельные';

  @override
  String get keepYearly => 'Годовые';

  @override
  String get languageSystem => 'Язык системы';

  @override
  String get languageTitle => 'Язык';

  @override
  String lastBackupAt(String time) {
    return 'Последняя копия: $time';
  }

  @override
  String get legalese => '© Участники проекта GATGET · Apache License 2.0';

  @override
  String get licenses => 'Лицензии открытого ПО';

  @override
  String get linkedClone => 'Связанный';

  @override
  String get linkedCloneHint => 'Использует диски шаблона; быстро и компактно, но шаблон должен остаться.';

  @override
  String get linkedCloneOnlyTemplates => 'Связанные клоны можно создавать только из шаблонов.';

  @override
  String get load => 'Нагрузка';

  @override
  String loadAverage(String values) {
    return 'Нагрузка $values';
  }

  @override
  String get loadFailed => 'Не удалось загрузить данные с сервера.';

  @override
  String get lockAfterTitle => 'Автоблокировка';

  @override
  String get lockFailed => 'Не разблокировано. Попробуйте ещё раз.';

  @override
  String get lockImmediately => 'Сразу';

  @override
  String get lockReason => 'Разблокировать GATGET Node';

  @override
  String get lockReasonDisable => 'Подтвердите, чтобы отключить блокировку приложения';

  @override
  String get lockReasonEnable => 'Подтвердите, чтобы включить блокировку приложения';

  @override
  String get lockSubtitle => 'Разблокируйте отпечатком, лицом или PIN-кодом устройства.';

  @override
  String get lockTitle => 'GATGET Node заблокирован';

  @override
  String get lockUnlock => 'Разблокировать';

  @override
  String locked(String lock) {
    return 'Блокировка: $lock';
  }

  @override
  String lockedAs(String lock) {
    return 'блокировка: $lock';
  }

  @override
  String get login => 'Войти';

  @override
  String loginTitle(String name) {
    return 'Вход на сервер $name';
  }

  @override
  String get lxcNetLiveHint => 'Изменения сети у работающих контейнеров применяются сразу.';

  @override
  String get lxcSnapshotHint =>
      'Для снимков контейнеров нужно хранилище с поддержкой снимков (например, ZFS, LVM-thin, Ceph). Снимки не заменяют резервные копии.';

  @override
  String get machine => 'Тип машины';

  @override
  String get manageServers => 'Управление серверами';

  @override
  String get memory => 'Память';

  @override
  String minutesLong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count минуты',
      many: '$count минут',
      few: '$count минуты',
      one: '$count минута',
    );
    return '$_temp0';
  }

  @override
  String missingPrivilege(String privilege) {
    return 'У вашей учётной записи нет разрешения $privilege.';
  }

  @override
  String mntAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count системы требуют обслуживания',
      many: '$count систем требуют обслуживания',
      few: '$count системы требуют обслуживания',
      one: '$count система требует обслуживания',
    );
    return '$_temp0';
  }

  @override
  String get mntAvailable => 'Доступные обновления';

  @override
  String get mntBackupChecking => 'Поиск последней резервной копии…';

  @override
  String get mntBackupFirst => 'Сначала создать копию';

  @override
  String get mntBackupLastFailed => 'Последнее резервное копирование завершилось ошибкой.';

  @override
  String get mntBackupNone => 'Резервная копия не найдена.';

  @override
  String mntBackupOld(String when) {
    return 'Последняя копия: $when – уже не очень свежая';
  }

  @override
  String mntBackupRecent(String when) {
    return 'Последняя копия: $when';
  }

  @override
  String get mntBackupSpace => 'В хранилище резервных копий заканчивается место. Ещё одна копия может не поместиться.';

  @override
  String get mntBackupUnknown => 'Не удалось узнать состояние резервных копий.';

  @override
  String get mntBrokenBlock => 'Предыдущая установка не была завершена. Сначала завершите её.';

  @override
  String get mntBrokenPackages => 'Не полностью установленные пакеты';

  @override
  String get mntBrokenPackagesHint =>
      'Некоторые пакеты установлены лишь частично или не настроены. Это нужно исправить до следующих обновлений.';

  @override
  String mntBusy(String program) {
    return 'Менеджер пакетов занят ($program). Приложение ждёт его и никогда не снимает его блокировку.';
  }

  @override
  String get mntCertAutoHint =>
      'Обычно Proxmox сам продлевает этот сертификат. Если этого не происходит, проверьте список задач узла.';

  @override
  String get mntCertCustomHint =>
      'Это ваш собственный сертификат. Обновите его тем же способом, каким устанавливали (например, через ACME); затем приложение попросит подтвердить новый.';

  @override
  String mntCertExpired(String date) {
    return 'Истёк $date';
  }

  @override
  String get mntCertUnknown => 'Срок действия неизвестен';

  @override
  String mntCertValid(String date) {
    return 'Действителен до $date';
  }

  @override
  String get mntCertificate => 'Сертификат веб-интерфейса';

  @override
  String get mntCertificates => 'Сертификаты узлов';

  @override
  String get mntCertificatesHint => 'Проверьте срок действия';

  @override
  String get mntCertificatesIntro =>
      'Proxmox сам вовремя обновляет свои сертификаты. Действовать нужно, только если срок скоро истекает.';

  @override
  String get mntCertificatesTrusted => 'Отпечатки, которые принимает приложение';

  @override
  String get mntChangelog => 'Показать список изменений';

  @override
  String get mntChangelogUnavailable => 'Для этого пакета нет списка изменений.';

  @override
  String get mntCheck => 'Проверить обновления';

  @override
  String get mntCheckAgain => 'Проверить снова';

  @override
  String mntCheckAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Проверить $count системы',
      many: 'Проверить $count систем',
      few: 'Проверить $count системы',
      one: 'Проверить $count систему',
    );
    return '$_temp0';
  }

  @override
  String get mntCheckFailed => 'Последняя проверка не удалась';

  @override
  String get mntCheckFailedHint => 'Проверьте снова, чтобы увидеть причину.';

  @override
  String mntCheckedAt(String when) {
    return 'Проверено: $when';
  }

  @override
  String get mntChecking => 'Проверка обновлений…';

  @override
  String mntCheckingAll(int done, int total) {
    return 'Проверено $done из $total';
  }

  @override
  String mntChecksBlocked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count пункта мешает переходу',
      many: '$count пунктов мешают переходу',
      few: '$count пункта мешают переходу',
      one: '$count пункт мешает переходу',
    );
    return '$_temp0';
  }

  @override
  String mntChecksOk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count проверки пройдено',
      many: '$count проверок пройдено',
      few: '$count проверки пройдены',
      one: '$count проверка пройдена',
    );
    return '$_temp0';
  }

  @override
  String get mntChecksPassed => 'Все проверки пройдены';

  @override
  String mntChecksWarnings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count замечания',
      many: '$count замечаний',
      few: '$count замечания',
      one: '$count замечание',
    );
    return '$_temp0';
  }

  @override
  String get mntCkBackports => 'Подключены backports';

  @override
  String get mntCkBackportsHint => 'Пакеты из backports могут помешать. Отключите этот репозиторий на время перехода.';

  @override
  String get mntCkBackup => 'Резервная копия за последние 24 часа';

  @override
  String get mntCkBackupHint => 'Без свежей успешной резервной копии пути назад нет.';

  @override
  String get mntCkBootSpace => 'Свободное место в /boot';

  @override
  String get mntCkBusy => 'Менеджер пакетов занят';

  @override
  String get mntCkContainer => 'Proxmox может запустить новую версию в контейнере';

  @override
  String mntCkContainerBad(String version) {
    return 'pve-container $version на вашем узле ещё не знает эту версию. После перехода контейнер может не запуститься. Сначала обновите узел.';
  }

  @override
  String get mntCkContainerUnknown => 'Не удалось узнать версию pve-container. Убедитесь, что узел обновлён.';

  @override
  String get mntCkExcluded => 'Данные вне резервной копии';

  @override
  String get mntCkExcludedHint =>
      'Эти тома не входят ни в одну резервную копию. Важные данные с них сохраните отдельно.';

  @override
  String mntCkFailedUnits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count службы с ошибкой',
      many: '$count служб с ошибкой',
      few: '$count службы с ошибкой',
      one: '$count служба с ошибкой',
    );
    return '$_temp0';
  }

  @override
  String mntCkForeign(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count пакета без репозитория',
      many: '$count пакетов без репозитория',
      few: '$count пакета без репозитория',
      one: '$count пакет без репозитория',
    );
    return '$_temp0';
  }

  @override
  String get mntCkForeignHint => 'Установлены вручную или остались в системе. При переходе они не обновляются.';

  @override
  String mntCkHeld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count удерживаемого пакета',
      many: '$count удерживаемых пакетов',
      few: '$count удерживаемых пакета',
      one: '$count удерживаемый пакет',
    );
    return '$_temp0';
  }

  @override
  String get mntCkHeldHint => 'Удерживаемые пакеты остаются на старой версии и могут помешать переходу.';

  @override
  String get mntCkNesting => 'Параметр контейнера «Nesting»';

  @override
  String get mntCkNestingHint =>
      'Новым версиям в непривилегированных контейнерах нужен «Nesting», иначе некоторые службы не запускаются. Включите его в параметрах контейнера.';

  @override
  String get mntCkNoBroken => 'Нет незавершённых пакетов';

  @override
  String get mntCkNoHeld => 'Нет удерживаемых пакетов';

  @override
  String get mntCkNoThirdParty => 'Нет сторонних репозиториев';

  @override
  String get mntCkNotVerified => 'Резервная копия не проверена';

  @override
  String get mntCkNotVerifiedHint =>
      'Проверять архивы умеет только Proxmox Backup Server. Уверенность даёт пробное восстановление.';

  @override
  String mntCkPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count обычного обновления не установлено',
      many: '$count обычных обновлений не установлено',
      few: '$count обычных обновления не установлены',
      one: '$count обычное обновление не установлено',
    );
    return '$_temp0';
  }

  @override
  String get mntCkPendingHint => 'Сначала установите обычные обновления.';

  @override
  String get mntCkRebootHint => 'Перезагрузите систему перед переходом.';

  @override
  String get mntCkRoot => 'Права root';

  @override
  String get mntCkServices => 'Программы, которые обновляются по-своему';

  @override
  String get mntCkServicesHint =>
      'У баз данных и сред выполнения часто меняется основная версия. Сначала прочитайте указания по их обновлению.';

  @override
  String get mntCkSources => 'Репозитории дистрибутива';

  @override
  String mntCkSourcesMixed(String names) {
    return 'Подключены репозитории другой версии: $names';
  }

  @override
  String get mntCkSourcesNone => 'Не подключён ни один репозиторий дистрибутива.';

  @override
  String get mntCkSpace => 'Свободное место на диске';

  @override
  String get mntCkSpaceUnknown => 'Не удалось определить.';

  @override
  String mntCkSpaceValue(String free, String needed) {
    return '$free свободно, рекомендуется $needed';
  }

  @override
  String get mntCkSystem => 'Поддерживаемая исходная версия';

  @override
  String get mntCkSystemBad => 'В системе уже не та версия, с которой начинается этот переход.';

  @override
  String mntCkThirdParty(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count стороннего репозитория',
      many: '$count сторонних репозиториев',
      few: '$count сторонних репозитория',
      one: '$count сторонний репозиторий',
    );
    return '$_temp0';
  }

  @override
  String get mntCkThirdPartyHint =>
      'Узнайте, есть ли в них уже пакеты для новой версии. Если нет, отключите их перед переходом.';

  @override
  String get mntCkUpToDate => 'Все обычные обновления установлены';

  @override
  String get mntCkVerified => 'Резервная копия проверена';

  @override
  String get mntCkVerifyFailed => 'Резервная копия не прошла проверку';

  @override
  String get mntConsoleOnlyHint =>
      'В этой системе только сам менеджер пакетов показывает все изменения, включая удаляемые пакеты и новые ключи подписи. Подтвердите их в консоли:';

  @override
  String get mntConsoleOnlyTitle => 'Установка в консоли';

  @override
  String mntConsoleTab(String name) {
    return 'Обновление $name';
  }

  @override
  String get mntDetails => 'Подробности';

  @override
  String mntDownloadSize(String size) {
    return 'К скачиванию: $size';
  }

  @override
  String mntDuration(String duration) {
    return 'Длительность: $duration';
  }

  @override
  String get mntFailInterruptedBefore => 'Предыдущая установка была прервана, сначала её нужно завершить.';

  @override
  String get mntFailLocked => 'Менеджер пакетов был занят другой программой. Попробуйте снова, когда она закончит.';

  @override
  String get mntFailNetwork => 'Не удалось скачать пакеты. Проверьте сеть и репозитории системы.';

  @override
  String get mntFailNoSpace => 'Диск заполнен. Освободите место и проверьте снова.';

  @override
  String get mntFailPackage => 'Не удалось установить один из пакетов. Какой именно, видно в выводе.';

  @override
  String get mntFilterAll => 'Все';

  @override
  String get mntFilterEmpty => 'Подходящих систем нет.';

  @override
  String get mntFilterKind => 'Фильтр по типу';

  @override
  String get mntFilterOutdated => 'Старая версия';

  @override
  String get mntFilterProblems => 'Проблемы';

  @override
  String get mntFilterRestart => 'Перезагрузка';

  @override
  String get mntFilterUpdates => 'Обновления';

  @override
  String mntFreeSpaceOn(String mount) {
    return 'Место на $mount';
  }

  @override
  String get mntGiveUp => 'Больше не проверять';

  @override
  String get mntGiveUpHint =>
      'В системе ничего не изменится: идущая установка продолжится. Используйте это, если система была восстановлена, заменена или удалена.';

  @override
  String get mntGiveUpTitle => 'Больше не проверять результат?';

  @override
  String get mntGuided => 'Обновить несколько по очереди';

  @override
  String get mntGuidedContinue => 'Всё равно продолжить';

  @override
  String get mntGuidedDone => 'Все системы обработаны';

  @override
  String get mntGuidedDoneHint =>
      'Перезагрузка никогда не выполняется автоматически. В обзоре видно, каким системам она нужна.';

  @override
  String get mntGuidedFinish => 'Завершить';

  @override
  String get mntGuidedHint =>
      'Приложение проходит системы одну за другой. Каждую установку подтверждаете вы; если одна завершится ошибкой, приложение на ней остановится.';

  @override
  String mntGuidedInstall(String name) {
    return 'Проверить и обновить $name';
  }

  @override
  String mntGuidedNext(String name) {
    return 'Продолжить: $name';
  }

  @override
  String get mntGuidedSkip => 'Пропустить';

  @override
  String get mntGuidedSkipped => 'Пропущено';

  @override
  String mntGuidedStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Начать: $count системы',
      many: 'Начать: $count систем',
      few: 'Начать: $count системы',
      one: 'Начать: $count система',
    );
    return '$_temp0';
  }

  @override
  String get mntGuidedStopped =>
      'Это обновление не удалось. Разберитесь с ним, прежде чем переходить к следующей системе.';

  @override
  String get mntGuidedTitle => 'Пошаговое обслуживание';

  @override
  String get mntGuidedWaiting => 'Ожидание результата…';

  @override
  String get mntHeld => 'Удерживаются вами';

  @override
  String get mntHistory => 'История обновлений';

  @override
  String get mntHistoryEmpty => 'Через приложение обновления ещё не устанавливались.';

  @override
  String get mntHistoryNote => 'Показаны обновления, запущенные из этого приложения на этом устройстве.';

  @override
  String get mntImpact => 'Чего ожидать';

  @override
  String get mntImpactDuration => 'Обычно от 15 до 60 минут, на медленных дисках дольше.';

  @override
  String get mntImpactLxc => 'Контейнер использует ядро узла; ядро не заменяется.';

  @override
  String get mntImpactNoWayBack => 'Вернуться назад можно только восстановлением из резервной копии.';

  @override
  String get mntImpactQuestions =>
      'Менеджер пакетов задаёт вопросы, например об изменённых файлах конфигурации. Решение вы принимаете в консоли.';

  @override
  String get mntImpactServices => 'Во время перехода службы останавливаются и перезапускаются.';

  @override
  String get mntImpactVm => 'Устанавливается новое ядро, поэтому в конце нужна перезагрузка.';

  @override
  String get mntIncomplete => 'Неполный ответ';

  @override
  String get mntIncompleteHint =>
      'Ответ системы был обрезан. Поэтому ничего не показано как актуальное. Попробуйте снова.';

  @override
  String get mntIndexAge => 'Дата списков пакетов';

  @override
  String get mntInstall => 'Установить обновления…';

  @override
  String get mntInstallConfigNote => 'Изменённые вами файлы конфигурации останутся как есть.';

  @override
  String get mntInstallNodeNote => 'Ваши экземпляры продолжат работать. Узел не перезагружается автоматически.';

  @override
  String get mntInstallNow => 'Установить сейчас';

  @override
  String get mntInstallServicesNote => 'Службы могут ненадолго перезапуститься. Сама система не перезагружается.';

  @override
  String mntInstallTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Установить $count обновления?',
      many: 'Установить $count обновлений?',
      few: 'Установить $count обновления?',
      one: 'Установить $count обновление?',
    );
    return '$_temp0';
  }

  @override
  String get mntInstalledVersion => 'Установленная версия';

  @override
  String get mntJobFailed => 'Установка не удалась';

  @override
  String get mntJobInterrupted => 'Установка прервана';

  @override
  String get mntJobInterruptedHint =>
      'Система перезагрузилась или установка была остановлена до её завершения. Проверьте систему.';

  @override
  String get mntJobLost => 'Результат установить не удалось';

  @override
  String get mntJobLostHint =>
      'Установка могла пройти полностью, частично или не начаться вовсе. Проверьте систему, прежде чем устанавливать снова.';

  @override
  String get mntJobNotStarted => 'Установка не началась';

  @override
  String get mntJobNotStartedHint => 'Запрос так и не дошёл до системы. Ничего не установлено.';

  @override
  String get mntJobOtherServer => 'Это относится не к активному серверу, а к другому.';

  @override
  String get mntJobPlanChanged => 'Обновления изменились';

  @override
  String get mntJobPlanChangedHint =>
      'После вашего подтверждения появились новые версии пакетов. Ничего не установлено. Проверьте снова.';

  @override
  String get mntJobRunning => 'Обновления устанавливаются';

  @override
  String get mntJobRunningHint =>
      'Установка выполняется в самой системе. Она продолжится, если вы закроете приложение или потеряете соединение.';

  @override
  String get mntJobSucceeded => 'Обновления установлены';

  @override
  String get mntJobSucceededHint => 'Менеджер пакетов завершил работу без ошибок.';

  @override
  String get mntJobUnknown => 'Результат пока неизвестен';

  @override
  String get mntJobUnknownHint =>
      'Неясно, началась ли установка. Приложение узнает это, как только система ответит, и не будет запускать установку повторно.';

  @override
  String get mntJobWrongSystem => 'Не та система';

  @override
  String get mntJobWrongSystemHint => 'Это не та система, которую вы проверяли. Ничего не установлено.';

  @override
  String get mntKeptBack => 'Пока не устанавливаются';

  @override
  String mntKeptConfigs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Сохранено $count файла конфигурации',
      many: 'Сохранено $count файлов конфигурации',
      few: 'Сохранены $count файла конфигурации',
      one: 'Сохранён $count файл конфигурации',
    );
    return '$_temp0';
  }

  @override
  String get mntKeptConfigsHint =>
      'В пакетах есть новые версии, но ваши файлы были изменены и остаются в силе. Новые лежат рядом:';

  @override
  String get mntKindNode => 'Узел Proxmox';

  @override
  String get mntKindSsh => 'SSH-хост';

  @override
  String mntLastContact(String time) {
    return 'последняя связь: $time';
  }

  @override
  String get mntLinkFailed => 'Не назначен';

  @override
  String get mntLinkVerifying => 'Проверка, та ли это машина…';

  @override
  String mntLinked(String host, String name) {
    return 'Хост $host назначен для $name';
  }

  @override
  String mntMinutes(int count) {
    return '$count мин';
  }

  @override
  String get mntMore => 'Другое обслуживание';

  @override
  String get mntNewVersion => 'Новая версия';

  @override
  String get mntNoConsole => 'Для этой системы в приложении нет консоли. Выполните шаги в другом терминале.';

  @override
  String get mntNoContact => 'Нет связи с системой';

  @override
  String get mntNoContactHint =>
      'Об обновлении это ничего не говорит: в самой системе оно продолжается. Показ возобновится, как только связь восстановится.';

  @override
  String get mntNoSpaceBlock => 'Для этих обновлений недостаточно места на диске.';

  @override
  String get mntNotStarted => 'Ничего не установлено';

  @override
  String get mntNotStartedCheckAgain => 'Список обновлений устарел. Сначала проверьте снова.';

  @override
  String get mntNotStartedInProgress => 'В этой системе ещё выполняется другое обновление или проверка.';

  @override
  String get mntNotStartedRefused =>
      'Система не смогла начать установку, например потому, что её диск заполнен или доступен только для чтения.';

  @override
  String get mntNotStartedWrongSystem =>
      'Ответила не та система, которую вы проверяли. Проверьте снова, прежде чем устанавливать.';

  @override
  String get mntNothingToInstall => 'Всё обновлено.';

  @override
  String get mntOpenConsole => 'Открыть консоль';

  @override
  String get mntOrigin => 'Источник';

  @override
  String get mntOutput => 'Вывод';

  @override
  String get mntPackageManager => 'Менеджер пакетов';

  @override
  String mntPackageNew(String version) {
    return 'Новый: $version';
  }

  @override
  String get mntPackageRemoved => 'Будет удалён';

  @override
  String mntPackages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count пакета',
      many: '$count пакетов',
      few: '$count пакета',
      one: '$count пакет',
    );
    return '$_temp0';
  }

  @override
  String get mntPhaseChecking => 'Проверка результата';

  @override
  String get mntPhaseDownloading => 'Скачивание';

  @override
  String get mntPhaseInstalling => 'Установка';

  @override
  String get mntPhaseStarting => 'Запуск';

  @override
  String get mntPhaseVerifying => 'Проверка системы и обновлений';

  @override
  String get mntPlanFailed => 'Менеджер пакетов не смог рассчитать обновления, поэтому здесь ничего нельзя установить.';

  @override
  String get mntProblemAgentDisabled => 'Гостевой агент выключен';

  @override
  String get mntProblemAgentDisabledHint =>
      'С VM приложение работает через гостевой агент QEMU. Установите его в VM, включите в параметрах VM и перезагрузите её – или назначьте SSH-хост.';

  @override
  String get mntProblemAgentExec => 'Гостевой агент не разрешает команды';

  @override
  String get mntProblemAgentExecHint =>
      'Гостевой агент в VM настроен так, что отклоняет команды. Измените это в VM или назначьте SSH-хост.';

  @override
  String get mntProblemAgentForbidden => 'Нет разрешения для гостевого агента';

  @override
  String get mntProblemAgentForbiddenHint =>
      'Вашей учётной записи не разрешено выполнять команды через гостевой агент. Для Proxmox VE 9 нужно разрешение VM.GuestAgent.Unrestricted, для версии 8 – VM.Monitor. Другой вариант – назначить SSH-хост.';

  @override
  String get mntProblemAgentNotRunning => 'Гостевой агент не отвечает';

  @override
  String get mntProblemAgentNotRunningHint =>
      'Гостевой агент включён, но в VM не запущен. Установите или запустите его там (пакет qemu-guest-agent) – или назначьте SSH-хост.';

  @override
  String get mntProblemMissing => 'Экземпляр не найден';

  @override
  String get mntProblemMissingHint => 'Узел не знает этот экземпляр. Возможно, он перемещён или удалён.';

  @override
  String get mntProblemNoShell => 'Нет подходящей оболочки';

  @override
  String get mntProblemNoShellHint =>
      'В системе нет оболочки Linux, которую могло бы использовать приложение. Для Windows и закрытых готовых систем это нормально.';

  @override
  String get mntProblemNotLinked => 'Нет доступа к узлу';

  @override
  String get mntProblemNotLinkedHint =>
      'Контейнеры обновляются через свой узел. Настройте доступ один раз — он действует для всех.';

  @override
  String get mntProblemNotRoot => 'Нет прав root';

  @override
  String get mntProblemNotRootHint =>
      'Для обновлений нужны права root. Войдите как root или разрешите пользователю в системе sudo без пароля.';

  @override
  String get mntProblemSignIn => 'Нужен вход';

  @override
  String get mntProblemSignInHint =>
      'Пароль или парольная фраза для SSH-хоста не сохранены. Войдите, чтобы продолжить.';

  @override
  String get mntProblemStopped => 'Не запущен';

  @override
  String get mntProblemStoppedHint =>
      'Проверить обновления можно, только пока экземпляр работает. Само приложение его не запускает.';

  @override
  String get mntProblemWindows => 'Windows не поддерживается';

  @override
  String get mntProblemWindowsHint =>
      'Для Windows нет надёжного официального способа устанавливать обновления через гостевой агент. Используйте Центр обновления Windows в VM.';

  @override
  String get mntProblemWrongMachine => 'Это другая машина';

  @override
  String get mntProblemWrongMachineHint =>
      'SSH-хост не подтвердил, что он и есть эта система, поэтому на нём ничего не выполняется. Выберите правильный хост.';

  @override
  String get mntPveAllBackedUp => 'У каждого экземпляра есть резервная копия';

  @override
  String get mntPveChecking => 'Узел выполняет официальный контрольный список…';

  @override
  String get mntPveGuide => 'Официальное руководство';

  @override
  String get mntPveIncomplete =>
      'Контрольный список не был выполнен до конца. Отсутствие проблем ничего не доказывает.';

  @override
  String mntPveNoBackup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count экземпляра без резервной копии',
      many: '$count экземпляров без резервной копии',
      few: '$count экземпляра без резервной копии',
      one: '$count экземпляр без резервной копии',
    );
    return '$_temp0';
  }

  @override
  String get mntPveNoTool =>
      'В вашей версии Proxmox нет контрольного списка для следующей основной версии. Поэтому сейчас готовить нечего.';

  @override
  String get mntPveNotAutomated =>
      'Приложение намеренно не выполняет этот переход: если он сорвётся, все экземпляры окажутся недоступны. Следуйте официальному руководству, лучше всего с прямым доступом к машине.';

  @override
  String get mntPveReadiness => 'Следующая версия Proxmox';

  @override
  String get mntPveReadinessHint => 'Выполняет официальный контрольный список, ничего не меняет';

  @override
  String mntPveResult(String tool) {
    return 'Результат $tool';
  }

  @override
  String get mntRecovery => 'Если что-то пойдёт не так';

  @override
  String get mntRecoveryGuest =>
      'Если переход прервётся, снова войдите в консоль и повторите последний шаг. Если система больше не работает, восстановите резервную копию на странице резервных копий экземпляра.';

  @override
  String get mntRecoverySsh =>
      'Если переход прервётся, подключитесь снова и повторите последний шаг. Proxmox не создаёт резервных копий этой системы: если она больше не работает, используйте собственную резервную копию.';

  @override
  String get mntRefreshFailed =>
      'Не удалось полностью обновить списки пакетов. Показанные обновления могут быть устаревшими.';

  @override
  String mntRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Осталось $count обновления',
      many: 'Осталось $count обновлений',
      few: 'Осталось $count обновления',
      one: 'Осталось $count обновление',
    );
    return '$_temp0';
  }

  @override
  String mntRemovals(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Будет удалено $count пакета: $names',
      many: 'Будет удалено $count пакетов: $names',
      few: 'Будут удалены $count пакета: $names',
      one: 'Будет удалён $count пакет: $names',
    );
    return '$_temp0';
  }

  @override
  String get mntRepairConfigure => 'Настроить ожидающие пакеты';

  @override
  String get mntRepairFix => 'Установить недостающие зависимости';

  @override
  String get mntRepairOpen => 'Исправить в консоли';

  @override
  String get mntRepairTitle => 'Завершить установку';

  @override
  String get mntRestartBecause => 'Причина перезагрузки';

  @override
  String get mntRestartFlagged => 'Некоторые обновления вступят в силу только после перезагрузки.';

  @override
  String get mntRestartKernel => 'Новое ядро начнёт работать только после перезагрузки.';

  @override
  String get mntRestartKernelListed =>
      'Установлено более новое ядро. Обычно оно используется после следующего перезапуска.';

  @override
  String get mntRestartNeeded => 'Нужна перезагрузка';

  @override
  String get mntRestartNotNeeded => 'Перезапуск не требуется';

  @override
  String get mntRestartRecommended => 'Рекомендуется перезапуск';

  @override
  String get mntRestartServices =>
      'Некоторые программы ещё используют заменённые файлы. Перезапуск обновит их все сразу.';

  @override
  String get mntRestartUnknown => 'Неизвестно, нужен ли перезапуск';

  @override
  String get mntSafety => 'Подстраховка';

  @override
  String mntSeconds(int count) {
    return '$count с';
  }

  @override
  String get mntSecurity => 'Безопасность';

  @override
  String mntSecurityCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count обновления безопасности',
      many: '$count обновлений безопасности',
      few: '$count обновления безопасности',
      one: '$count обновление безопасности',
    );
    return '$_temp0';
  }

  @override
  String get mntSecurityNone => 'Обновлений безопасности среди них нет';

  @override
  String get mntSecurityUnknown => 'Обновления безопасности: неизвестно';

  @override
  String mntShowAllPackages(int count) {
    return 'Показать все ($count)';
  }

  @override
  String get mntSignIn => 'Войти';

  @override
  String get mntSnapshotNote =>
      'Снимок – быстрый дополнительный способ вернуться назад, но не замена резервной копии: он лежит в том же хранилище и пропадёт вместе с ним.';

  @override
  String get mntSources => 'Репозитории';

  @override
  String get mntSourcesEnterprise => 'Репозиторий Enterprise подключён без подписки. Его обновления нельзя загрузить.';

  @override
  String get mntSourcesNoProxmox =>
      'Ни один репозиторий Proxmox не подключён: этот узел не получает обновлений Proxmox.';

  @override
  String mntSourcesOk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count активного репозитория',
      many: '$count активных репозиториев',
      few: '$count активных репозитория',
      one: '$count активный репозиторий',
    );
    return '$_temp0';
  }

  @override
  String mntSpaceFreed(String size) {
    return 'Освободится $size';
  }

  @override
  String mntSpaceUsed(String size) {
    return 'Займёт ещё $size';
  }

  @override
  String get mntStale => 'Проверено больше недели назад';

  @override
  String get mntStaleServices => 'Службы со старыми файлами';

  @override
  String mntStaleServicesHint(String names) {
    return 'Эти программы используют заменённые файлы, пока их не перезапустят: $names';
  }

  @override
  String mntStartedAt(String when) {
    return 'Начало: $when';
  }

  @override
  String get mntStarting => 'Запуск…';

  @override
  String get mntStatusFailed => 'Ошибка обновления';

  @override
  String get mntStatusNotChecked => 'Не проверено';

  @override
  String get mntStatusProblem => 'Проверка не удалась';

  @override
  String get mntStatusRestart => 'Нужна перезагрузка';

  @override
  String get mntStatusRunning => 'Установка';

  @override
  String get mntStatusUnknownJob => 'Результат неизвестен';

  @override
  String get mntStatusUnsupported => 'Не поддерживается';

  @override
  String get mntStatusUpToDate => 'Актуально';

  @override
  String get mntStepFull => 'Полное обновление';

  @override
  String get mntStepHold => 'Защитить сеанс';

  @override
  String get mntStepHoldHint => 'После обрыва связи выполните эту команду ещё раз, чтобы вернуться в тот же сеанс.';

  @override
  String get mntStepInstallUpgrader => 'Установить утилиту обновления Ubuntu';

  @override
  String get mntStepMinimal => 'Сначала минимальное обновление';

  @override
  String get mntStepRefresh => 'Обновить списки пакетов';

  @override
  String get mntStepRelease => 'Запустить переход на новую версию';

  @override
  String get mntStepSaveSources => 'Сохранить список репозиториев';

  @override
  String get mntStepSwitchSources => 'Переключить репозитории на новую версию';

  @override
  String get mntSteps => 'Шаги перехода';

  @override
  String get mntStepsConsoleHint =>
      'Войдите в консоль контейнера как root. Консоль продолжит работать на узле, если телефон потеряет соединение.';

  @override
  String get mntStepsSshHint => 'Без первого шага сеанс SSH завершится вместе с вашим соединением – посреди перехода.';

  @override
  String mntSumChecked(int checked, int total) {
    return 'Проверено систем: $checked из $total';
  }

  @override
  String mntSumFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count неудачного обновления',
      many: '$count неудачных обновлений',
      few: '$count неудачных обновления',
      one: '$count неудачное обновление',
    );
    return '$_temp0';
  }

  @override
  String get mntSumNone => 'Ни одна система ещё не проверена';

  @override
  String get mntSumOk => 'Все проверенные системы обновлены';

  @override
  String mntSumRestart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Нужно $count перезагрузки',
      many: 'Нужно $count перезагрузок',
      few: 'Нужны $count перезагрузки',
      one: 'Нужна $count перезагрузка',
    );
    return '$_temp0';
  }

  @override
  String mntSumRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Выполняется $count обновления',
      many: 'Выполняется $count обновлений',
      few: 'Выполняются $count обновления',
      one: 'Выполняется $count обновление',
    );
    return '$_temp0';
  }

  @override
  String mntSumSecurity(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count с обновлениями безопасности',
      many: '$count с обновлениями безопасности',
      few: '$count с обновлениями безопасности',
      one: '$count с обновлениями безопасности',
    );
    return '$_temp0';
  }

  @override
  String mntSumUpdates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count системы с обновлениями',
      many: '$count систем с обновлениями',
      few: '$count системы с обновлениями',
      one: '$count система с обновлениями',
    );
    return '$_temp0';
  }

  @override
  String mntSupportEnded(String date) {
    return 'Обновления безопасности закончились: $date';
  }

  @override
  String get mntSupportEndedShort => 'Версия больше не поддерживается';

  @override
  String mntSupportEnding(String date) {
    return 'Конец поддержки: $date';
  }

  @override
  String get mntSupportEndingShort => 'Скоро конец поддержки';

  @override
  String mntSupportLts(String date) {
    return 'Конец долгосрочной поддержки: $date';
  }

  @override
  String get mntSupportUnknown => 'Срок поддержки неизвестен';

  @override
  String mntSupportedUntil(String date) {
    return 'Срок поддержки: $date';
  }

  @override
  String get mntSystemGone => 'Этой системы больше нет на активном сервере.';

  @override
  String get mntSystems => 'Системы';

  @override
  String get mntTechnicalDetails => 'Технические подробности';

  @override
  String get mntTemplateDownload => 'Скачать новую версию';

  @override
  String mntTemplateNewer(String version) {
    return 'Доступна версия $version';
  }

  @override
  String get mntTemplates => 'Шаблоны контейнеров';

  @override
  String get mntTemplatesCurrent => 'Ваши шаблоны актуальны';

  @override
  String get mntTemplatesHint => 'Поискать новые версии';

  @override
  String get mntTemplatesIntro =>
      'Сравнивает загруженные шаблоны с каталогом Proxmox. Существующие контейнеры не меняются.';

  @override
  String get mntUnlink => 'Отменить назначение';

  @override
  String get mntUnmanagedConsoleHint =>
      'Приложение не может само показать или установить эти пакеты. Обновить систему можно в консоли обычной командой:';

  @override
  String get mntUnmanagedHint => 'Эта система обновляется сама или не имеет менеджера пакетов, известного приложению.';

  @override
  String mntUnmanagedTitle(String os) {
    return '$os: прямых обновлений нет';
  }

  @override
  String get mntUpdates => 'Обновления';

  @override
  String mntUpdatesOf(String name) {
    return 'Обновления · $name';
  }

  @override
  String get mntUpgradeBlocked => 'Сначала устраните пункты, отмеченные красным.';

  @override
  String get mntUpgradeChecking => 'Проверка системы…';

  @override
  String get mntUpgradeConfirmBody =>
      'Вернуться назад можно только восстановлением из резервной копии. Работа служб в этой системе будет прервана.';

  @override
  String mntUpgradeConfirmTitle(String name, String os, String version) {
    return '$name: перейти на $os $version?';
  }

  @override
  String mntUpgradeDone(String os) {
    return 'Теперь работает $os';
  }

  @override
  String get mntUpgradeDoneHint =>
      'Все пакеты установлены. Перезагрузите систему и проверьте свои службы. Сохраняйте резервную копию, пока не убедитесь, что всё работает.';

  @override
  String get mntUpgradeIntro =>
      'Это не обычное обновление: вся система переходит на новую версию. Приложение проверяет и подготавливает её, а сам переход вы выполняете в консоли.';

  @override
  String get mntUpgradeNone => 'Нет новой версии, безопасный путь к которой известен приложению.';

  @override
  String get mntUpgradeStart => 'Начать пошаговый переход';

  @override
  String get mntUpgradeSubtitle => 'Новая версия: проверки и пошаговая инструкция';

  @override
  String mntUpgradeTo(String os, String version) {
    return 'Переход на $os $version';
  }

  @override
  String get mntUpgradeUnfinished =>
      'Переход начат, но не завершён. Продолжайте выполнять шаги в консоли; повторить шаг не вредно.';

  @override
  String get mntUpgradeVerify => 'Проверить результат';

  @override
  String get mntUpgrades => 'Обновление версий';

  @override
  String mntUpgradesEnded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count системы без поддержки',
      many: '$count систем без поддержки',
      few: '$count системы без поддержки',
      one: '$count система без поддержки',
    );
    return '$_temp0';
  }

  @override
  String get mntUpgradesHint => 'Новые основные версии Proxmox и ваших систем';

  @override
  String get mntUpgradesNone =>
      'Ничего не требуется. Проверенные системы работают на поддерживаемой версии, и приложению не известны обновления для них.';

  @override
  String mntUpgradesReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Новая версия для $count систем',
      many: 'Новая версия для $count систем',
      few: 'Новая версия для $count систем',
      one: 'Новая версия для $count системы',
    );
    return '$_temp0';
  }

  @override
  String get mntUpgradesSystems => 'Операционные системы';

  @override
  String mntUpgradesUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count системы ещё не проверены и здесь не показаны.',
      many: '$count систем ещё не проверены и здесь не показаны.',
      few: '$count системы ещё не проверены и здесь не показаны.',
      one: '$count система ещё не проверена и здесь не показана.',
    );
    return '$_temp0';
  }

  @override
  String get mode => 'Режим';

  @override
  String get more => 'Ещё';

  @override
  String get moveUp => 'Переместить вверх';

  @override
  String get name => 'Имя';

  @override
  String get navData => 'Данные';

  @override
  String get navMaintenance => 'Сервис';

  @override
  String get navOverview => 'Обзор';

  @override
  String get navSettings => 'Настройки';

  @override
  String get navSystems => 'Системы';

  @override
  String get navTerminal => 'Терминал';

  @override
  String get nesting => 'Nesting';

  @override
  String get nestingHint => 'Нужен современным дистрибутивам с systemd и для Docker внутри контейнера';

  @override
  String get netChangeRunningHint => 'Гостевая система работает. Изменение сети может прервать ваше подключение к ней.';

  @override
  String get network => 'Сеть';

  @override
  String get networkDevices => 'Сетевые устройства';

  @override
  String networkSemantics(String down, String up) {
    return 'Сеть: приём $down, отправка $up';
  }

  @override
  String get newContainer => 'Новый контейнер';

  @override
  String get newContainerHint => 'Лёгкий контейнер Linux (LXC)';

  @override
  String newSize(String size) {
    return 'Новый размер: $size';
  }

  @override
  String get newVm => 'Новая виртуальная машина';

  @override
  String get newVmHint => 'Полноценная VM (QEMU/KVM) из ISO-образа';

  @override
  String get newVmid => 'Новый ID (VMID)';

  @override
  String get next => 'Далее';

  @override
  String get no => 'Нет';

  @override
  String get noAlerts => 'Проблем не обнаружено';

  @override
  String get noBackups => 'Резервных копий этого экземпляра пока нет';

  @override
  String get noBackupsYet => 'Резервные копии не найдены';

  @override
  String get noBridges => 'На этом узле не найден сетевой мост.';

  @override
  String get noDisks => 'Нет дисков, которые можно увеличить';

  @override
  String get noInstances => 'На этом сервере пока нет экземпляров';

  @override
  String get noMatches => 'Нет экземпляров, подходящих под фильтр';

  @override
  String get noMedium => 'Без носителя';

  @override
  String get noMediumHint => 'Подключите ISO позже или загрузитесь по сети';

  @override
  String get noNetworkDevices => 'Нет сетевых устройств';

  @override
  String get noOnlineNode => 'Нет узлов в сети.';

  @override
  String get noOnlineNodes => 'Нет узлов в сети';

  @override
  String get noServer => 'Нет сервера';

  @override
  String get noServerHint => 'Этот раздел относится к Proxmox VE. Подключите сервер, чтобы пользоваться им.';

  @override
  String get noSnapshots => 'Снимков пока нет.';

  @override
  String noStorageFor(String content) {
    return 'Ни одно активное хранилище на этом узле не принимает «$content».';
  }

  @override
  String get noStorages => 'Хранилища не найдены';

  @override
  String get noTasks => 'Недавних задач нет';

  @override
  String get noTemplates => 'На этом узле пока нет шаблонов контейнеров.';

  @override
  String get node => 'Узел';

  @override
  String get nodeActions => 'Действия';

  @override
  String get nodeConnectionLost => 'Это приложение потеряет соединение до тех пор, пока узел снова не заработает.';

  @override
  String get nodeCpuModel => 'Процессор';

  @override
  String get nodeDisks => 'Диски и ZFS';

  @override
  String nodeFailedTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count задачи с ошибкой за 7 дней',
      many: '$count задач с ошибкой за 7 дней',
      few: '$count задачи с ошибкой за 7 дней',
      one: '$count задача с ошибкой за 7 дней',
    );
    return '$_temp0';
  }

  @override
  String get nodeKernel => 'Ядро';

  @override
  String get nodeNeedsPowerOn => 'Сам узел снова не включится (только кнопкой питания, через Wake-on-LAN или IPMI).';

  @override
  String get nodeNetwork => 'Сетевые интерфейсы';

  @override
  String get nodeNetworkReadOnly =>
      'Только просмотр. Изменения сети – особенно интерфейса, через который подключено это приложение, – могут оборвать связь с сервером; вносите их в веб-интерфейсе Proxmox, имея под рукой доступ к консоли.';

  @override
  String get nodeNoDiskData => 'Данные о дисках не получены.';

  @override
  String get nodeNoInterfaces => 'Данные об интерфейсах не получены.';

  @override
  String get nodeOffline => 'Не в сети';

  @override
  String get nodePveVersion => 'Proxmox VE';

  @override
  String get nodeReboot => 'Перезагрузить узел';

  @override
  String get nodeRebootHint => 'Перезагружает хост и все работающие на нём экземпляры.';

  @override
  String get nodeRootFs => 'Системный диск';

  @override
  String nodeRunningGuests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Будет выключено $count работающего экземпляра',
      many: 'Будет выключено $count работающих экземпляров',
      few: 'Будут выключены $count работающих экземпляра',
      one: 'Будет выключен $count работающий экземпляр',
      zero: 'Нет работающих экземпляров',
    );
    return '$_temp0';
  }

  @override
  String get nodeSectionUnavailable => 'Сейчас недоступно.';

  @override
  String get nodeShell => 'Оболочка узла';

  @override
  String get nodeShutdown => 'Выключить узел';

  @override
  String get nodeShutdownBody =>
      'Proxmox выключит работающие экземпляры, а затем и сам хост. Те, что не выключатся вовремя (обычно 3 минуты), Proxmox выключит принудительно. Для подтверждения введите имя узла.';

  @override
  String get nodeShutdownHint => 'Выключает хост. Потом кто-то должен будет снова его включить.';

  @override
  String nodeShutdownRequested(String node) {
    return 'Запрошено выключение $node';
  }

  @override
  String nodeShutdownTitle(String node) {
    return 'Выключить $node?';
  }

  @override
  String nodeSockets(int count) {
    return 'сокетов: $count';
  }

  @override
  String get nodeSystem => 'Система';

  @override
  String get nodeTasks => 'Задачи на этом узле';

  @override
  String get nodeUpdates => 'Обновления системы';

  @override
  String nodeUpdatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Доступно $count обновления',
      many: 'Доступно $count обновлений',
      few: 'Доступно $count обновления',
      one: 'Доступно $count обновление',
    );
    return '$_temp0';
  }

  @override
  String get nodes => 'Узлы';

  @override
  String get notes => 'Заметки';

  @override
  String get notesEdit => 'Изменить заметки';

  @override
  String get notesEmpty => 'Заметок пока нет.';

  @override
  String get notesHint => 'Что здесь работает, как к этому подключиться, на что обратить внимание…';

  @override
  String get notesSaved => 'Заметки сохранены';

  @override
  String get online => 'В сети';

  @override
  String get openInBrowser => 'Открыть в браузере';

  @override
  String get openInBrowserHint => 'Веб-интерфейс Proxmox';

  @override
  String get openInBrowserVmHint => 'Графическая консоль (noVNC) в веб-интерфейсе Proxmox';

  @override
  String get operatingSystem => 'Операционная система';

  @override
  String get optional => 'Необязательно';

  @override
  String get os => 'Операционная система';

  @override
  String get osOther => 'Другая';

  @override
  String get osUnmanaged => 'Неуправляемая';

  @override
  String get outcomeFailed => 'Ошибка';

  @override
  String get outcomeOk => 'Успешно';

  @override
  String get outcomeRunning => 'Выполняется';

  @override
  String get outcomeUnknown => 'Неизвестно';

  @override
  String get outcomeWarning => 'С предупреждениями';

  @override
  String get password => 'Пароль';

  @override
  String get passwordOrKeyRequired => 'Задайте пароль или хотя бы один SSH-ключ.';

  @override
  String get passwordRequired => 'Введите пароль';

  @override
  String get paste => 'Вставить';

  @override
  String get pasteMultilineBody =>
      'Каждый перевод строки может сразу выполнить команду. Проверьте текст перед вставкой.';

  @override
  String pasteMultilineTitle(int count) {
    return 'Вставить строки ($count)?';
  }

  @override
  String get pendingBackup => 'Создание копии…';

  @override
  String get pendingClone => 'Клонирование…';

  @override
  String get pendingDelete => 'Удаление…';

  @override
  String get pendingGeneric => 'Выполнение…';

  @override
  String get pendingReboot => 'Перезагрузка…';

  @override
  String pendingRestart(String keys) {
    return 'Вступит в силу после перезагрузки: $keys';
  }

  @override
  String get pendingRestore => 'Восстановление…';

  @override
  String get pendingResume => 'Возобновление…';

  @override
  String get pendingShutdown => 'Выключение…';

  @override
  String get pendingStart => 'Запуск…';

  @override
  String get pendingStop => 'Остановка…';

  @override
  String get pendingSuspend => 'Приостановка…';

  @override
  String get period24Hours => '24 часа';

  @override
  String get period30Days => '30 дней';

  @override
  String get period7Days => '7 дней';

  @override
  String get permissionUnknownNote =>
      'Не удалось проверить ваши разрешения. Решение примет Proxmox при выполнении действия.';

  @override
  String get physicalDisks => 'Физические диски';

  @override
  String get pressBackAgainToExit => 'Нажмите «Назад» ещё раз, чтобы выйти';

  @override
  String get privacyPoint1 => 'Никакой телеметрии, аналитики, рекламы и трекеров.';

  @override
  String get privacyPoint2 =>
      'Приложение обменивается данными только с теми серверами Proxmox, которые добавили вы, и с вашим собственным VPN-сервером, если вы его настроили. Нет ни облака GATGET, ни учётной записи.';

  @override
  String get privacyPoint3 =>
      'Секреты токенов, пароли и ключи VPN хранятся в зашифрованном виде в Android Keystore или Связке ключей iOS и не попадают в резервные копии.';

  @override
  String get privacyPoint4 => 'Весь исходный код открыт, и проверить его может любой.';

  @override
  String get privacyPoint5 =>
      'Только если вы её включите, проверка обновлений запрашивает у GitHub последний релиз, без учётной записи. Журнал диагностики остаётся на устройстве, пока вы сами им не поделитесь.';

  @override
  String get privacySubtitle => 'Без телеметрии, без облака';

  @override
  String get privacyTitle => 'Конфиденциальность';

  @override
  String get privileged => 'Привилегированный';

  @override
  String get privilegedNeedsSysModify => 'Для привилегированных контейнеров нужно разрешение Sys.Modify на /.';

  @override
  String get privilegedWarning =>
      'Взломанный привилегированный контейнер может поставить под угрозу хост. Используйте такие контейнеры, только когда это необходимо.';

  @override
  String get pruneChanged =>
      'Список архивов изменился после предварительного просмотра. Ничего не удалено – проверьте список заново.';

  @override
  String get pruneConfirmBody =>
      'Навсегда будут удалены ровно те архивы, которые показаны в предварительном просмотре. Если список за это время изменился, ничего не будет удалено. Для подтверждения введите число архивов.';

  @override
  String pruneConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Удалить $count архива?',
      many: 'Удалить $count архивов?',
      few: 'Удалить $count архива?',
      one: 'Удалить $count архив?',
    );
    return '$_temp0';
  }

  @override
  String pruneDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Удалено $count архива',
      many: 'Удалено $count архивов',
      few: 'Удалены $count архива',
      one: 'Удалён $count архив',
    );
    return '$_temp0';
  }

  @override
  String get pruneExplained =>
      'Это только предварительный просмотр: без вашего подтверждения ничего не удаляется. Защищённые архивы не удаляются никогда.';

  @override
  String get pruneKeep => 'Останется';

  @override
  String get prunePickStorage => 'Выберите хранилище, чтобы заранее увидеть результат очистки.';

  @override
  String get prunePreview => 'Очистка';

  @override
  String get pruneRemove => 'К удалению';

  @override
  String pruneRun(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Удалить $count архива',
      many: 'Удалить $count архивов',
      few: 'Удалить $count архива',
      one: 'Удалить $count архив',
      zero: 'Удалять нечего',
    );
    return '$_temp0';
  }

  @override
  String pruneSummary(int remove, int keep) {
    return 'К удалению: $remove · останется: $keep';
  }

  @override
  String get pruneUntouched => 'Не затрагивается (имя не в формате vzdump)';

  @override
  String get quietCauseConsoleGetty =>
      'Если Enter не помогает: режиму консоли «console» нужна служба входа (getty) на /dev/console внутри контейнера.';

  @override
  String get quietCauseConsoleOff => 'Устройство консоли контейнера отключено (console: 0).';

  @override
  String get quietCauseLoginPrompt =>
      'Приглашение ко входу, выведенное до вашего подключения, повторно не показывается. Нажмите Enter, чтобы увидеть его.';

  @override
  String get quietCauseNoTty =>
      'У контейнера нет терминалов (tty: 0). Установите для tty значение не меньше 1 или используйте режим консоли «shell».';

  @override
  String get quietCauseNotConfirmed =>
      'Сервер ещё не подтвердил вход в консоль. Это указывает на проблему с соединением, а не с контейнером. Попробуйте подключиться заново.';

  @override
  String get quietCauseShell =>
      'В режиме консоли «shell» приглашение обычно появляется сразу. Возможно, оболочка занята или ждёт ввода.';

  @override
  String get quietCauseTtyGetty =>
      'Если Enter не помогает: режиму консоли «tty» нужна служба входа (getty) на tty1 внутри контейнера. В некоторых минимальных шаблонах её нет.';

  @override
  String quietConsoleSettings(String mode, int tty, int console) {
    return 'Режим консоли: $mode · tty: $tty · console: $console';
  }

  @override
  String get ram => 'RAM';

  @override
  String get ramLastHour => 'RAM · последний час';

  @override
  String get recentActivity => 'Недавняя активность';

  @override
  String get refresh => 'Обновить';

  @override
  String get refreshHint => 'Как часто обновляются открытые экраны';

  @override
  String get refreshOff => 'Выкл.';

  @override
  String get refreshTitle => 'Автообновление экрана';

  @override
  String get rememberPassword => 'Запомнить пароль';

  @override
  String get rememberPasswordHint => 'Хранится на этом устройстве в зашифрованном виде. Совет: токены API безопаснее.';

  @override
  String get remove => 'Удалить';

  @override
  String get removeFavorite => 'Удалить из избранного';

  @override
  String get removeInterfaceBody =>
      'Гостевая система потеряет это сетевое подключение сразу или после следующей перезагрузки.';

  @override
  String removeInterfaceTitle(String key) {
    return 'Удалить $key?';
  }

  @override
  String get repeatPassword => 'Повторите пароль';

  @override
  String get required => 'Обязательное поле';

  @override
  String resizeDiskTitle(String disk, String name) {
    return 'Увеличение $disk ($name)';
  }

  @override
  String get resizeLxcHint =>
      'Диски можно только увеличивать, но не уменьшать. Файловую систему контейнера Proxmox расширит автоматически.';

  @override
  String get resizeVmHint =>
      'Диски можно только увеличивать, но не уменьшать. После этого расширьте раздел и файловую систему внутри VM.';

  @override
  String get resources => 'Ресурсы';

  @override
  String get restore => 'Восстановить';

  @override
  String get restoreAsNew => 'Новый экземпляр';

  @override
  String get restoreBackup => 'Восстановить копию';

  @override
  String restoreDone(int vmid) {
    return 'Резервная копия восстановлена в $vmid';
  }

  @override
  String get restoreFromArchiveHint => 'Куда и с какими параметрами восстановить, вы выберете на следующей странице.';

  @override
  String get restoreNeedsGuest => 'Этого экземпляра больше нет. Восстановите его через веб-интерфейс Proxmox.';

  @override
  String get restoreNeedsStop => 'Чтобы заменить экземпляр, его нужно сначала остановить.';

  @override
  String get restoreOverwriteAction => 'Заменить копией';

  @override
  String restoreOverwriteBody(String date) {
    return 'Текущее состояние будет заменено резервной копией ($date). Это действие нельзя отменить.';
  }

  @override
  String restoreOverwriteTitle(String name) {
    return 'Заменить $name?';
  }

  @override
  String get restoreReplace => 'Заменить';

  @override
  String restoreReplaceHint(String code) {
    return 'Экземпляр $code будет перезаписан резервной копией. Его текущие диски будут удалены.';
  }

  @override
  String get restoreTarget => 'Восстановить как';

  @override
  String restoreTitle(int vmid) {
    return 'Восстановление копии в $vmid';
  }

  @override
  String get retention => 'Хранение';

  @override
  String get retentionEmpty => 'Задайте хотя бы одно значение или выберите «Хранить все».';

  @override
  String get retentionFromStorage => 'Настройки хранилища';

  @override
  String get retentionHint => 'Правила хранения определяют, какие старые архивы Proxmox удаляет после каждого запуска.';

  @override
  String get retentionKeepAll => 'Хранить все';

  @override
  String get retentionOwn => 'Свои правила хранения для этого задания';

  @override
  String get retry => 'Повторить';

  @override
  String get rollback => 'Откатить';

  @override
  String get rollbackBody =>
      'Все изменения, сделанные после этого снимка, будут потеряны. Работающая гостевая система будет остановлена для отката.';

  @override
  String rollbackDone(String snapshot) {
    return 'Выполнен откат к снимку $snapshot';
  }

  @override
  String get rollbackHint => 'Вернуться к этому состоянию';

  @override
  String rollbackTitle(String name, String snapshot) {
    return 'Откатить $name к снимку $snapshot?';
  }

  @override
  String get rootDisk => 'Хранилище корневого диска';

  @override
  String get rootPassword => 'Пароль root';

  @override
  String get rstActive => 'Перезапуск…';

  @override
  String rstBlockAccess(String privilege, String path) {
    return 'Эта учётная запись не может выполнить перезапуск. Администратор может выдать право $privilege для $path в Proxmox: Datacenter → Permissions.';
  }

  @override
  String get rstBlockBusy =>
      'На системе устанавливаются пакеты или программа просит не завершать работу. Перезапуск сейчас может повредить систему.';

  @override
  String rstBlockLock(String lock) {
    return 'Заблокировано Proxmox ($lock). Дождитесь завершения операции.';
  }

  @override
  String get rstBlockOther => 'Здесь уже выполняется перезапуск.';

  @override
  String get rstBlockStopped => 'Система не запущена, перезапускать нечего.';

  @override
  String rstBlockUpdate(String names) {
    return 'Устанавливаются обновления: $names. Дождитесь завершения.';
  }

  @override
  String get rstBody =>
      'Система штатно завершит работу и запустится снова. Её службы будут ненадолго недоступны. Ничего не прерывается принудительно.';

  @override
  String get rstBodyCt =>
      'Контейнер штатно завершит работу и запустится снова. Его службы будут ненадолго недоступны. Ничего не делается принудительно: если он не выключится, решать вам.';

  @override
  String get rstCanClose => 'Это окно можно закрыть. Состояние останется видно на странице системы.';

  @override
  String get rstCheckAgain => 'Проверить снова';

  @override
  String get rstChecking => 'Проверка того, что сейчас выполняется…';

  @override
  String get rstConsent => 'Всё равно перезапустить и прервать это';

  @override
  String get rstDone => 'Перезапущено';

  @override
  String rstDoneHint(String name) {
    return '$name снова доступен. Перезапуск подтверждён.';
  }

  @override
  String get rstFailed => 'Не перезапущено';

  @override
  String get rstFailedHint => 'Перезапуск не удался.';

  @override
  String get rstForce => 'Выключить принудительно и перезапустить…';

  @override
  String rstForceBody(String name) {
    return 'Это как выдернуть вилку: всё, что $name не успел сохранить, пропадёт, базы данных могут повредиться. Затем Proxmox запустит контейнер снова.';
  }

  @override
  String get rstForceNow => 'Выключить и перезапустить сейчас';

  @override
  String get rstGuestsBusy => 'В одном из его контейнеров устанавливается ПО. Перезапуск прервёт установку.';

  @override
  String get rstHangs => 'Контейнер не выключается';

  @override
  String rstHangsHint(String name) {
    return 'При последней проверке $name ещё работал; ничего не делалось принудительно. Пока перезапуск ожидает, Proxmox блокирует контейнер для других операций, например резервного копирования.';
  }

  @override
  String rstInhibited(String name) {
    return '«$name» просит не завершать работу сейчас.';
  }

  @override
  String get rstKeepWaiting => 'Ждать дальше';

  @override
  String rstManaged(String names) {
    return 'Под управлением высокой доступности. Кластер решает, переместить их или перезапустить: $names';
  }

  @override
  String get rstNodeBody =>
      'Proxmox завершит работу запущенных экземпляров и перезапустит узел. Те, что не выключатся вовремя (обычно 3 минуты), Proxmox выключит принудительно. Затем запустятся экземпляры с отметкой «запускать при загрузке». До этого всё на узле будет недоступно.';

  @override
  String get rstNotRestarted => 'Вероятно, не перезапущено';

  @override
  String get rstNotRestartedHint =>
      'Чёткого ответа не было, и система просто продолжала работать. Запрос повторно не отправлялся.';

  @override
  String get rstNow => 'Перезапустить сейчас';

  @override
  String get rstOffline => 'Перезапуск…';

  @override
  String get rstOfflineHint =>
      'Соединение прервано. При перезапуске это нормально. Приложение продолжает проверять и сообщит, когда система вернётся.';

  @override
  String get rstOverdue =>
      'Это длится дольше обычного. Приложение продолжает проверять. Если ничего не меняется, проверьте саму машину: экран, питание, сеть.';

  @override
  String get rstQuorum =>
      'Без этого узла кластер, вероятно, потеряет большинство. Пока он не вернётся, остальные узлы не смогут ничего запускать и менять.';

  @override
  String get rstRecheck => 'С момента проверки ситуация изменилась. Посмотрите ещё раз.';

  @override
  String get rstRequesting => 'Запрос перезапуска…';

  @override
  String get rstSignIn => 'Войдите, чтобы увидеть результат';

  @override
  String get rstSignInHint => 'Пароль этого SSH-хоста не сохранён, поэтому приложение не может проверить само.';

  @override
  String get rstStayedOff => 'Выключено, но не запустилось снова';

  @override
  String rstStayedOffHint(String name) {
    return '$name выключено. Причину покажут последние задачи в Proxmox. Запустить можно на странице системы.';
  }

  @override
  String rstStaysOff(String names) {
    return 'Эти экземпляры сами не запустятся: $names';
  }

  @override
  String rstStaysOffUnknown(String names) {
    return 'Не удалось проверить, запустятся ли снова: $names';
  }

  @override
  String get rstStopping => 'Завершение работы…';

  @override
  String get rstStoppingHint => 'Службы штатно останавливаются, затем система запустится снова.';

  @override
  String get rstStoppingNodeHint => 'Сначала завершают работу экземпляры. Это может занять несколько минут.';

  @override
  String rstTarget(String name) {
    return 'Система $name получает запрос на перезапуск.';
  }

  @override
  String rstTasks(String tasks) {
    return 'Сейчас выполняется: $tasks';
  }

  @override
  String get rstTasksPartly =>
      'Эта учётная запись может видеть не все выполняющиеся задачи. Убедитесь, что не идёт резервное копирование или миграция.';

  @override
  String rstTitle(String name) {
    return 'Перезапустить $name?';
  }

  @override
  String get rstUnreachable => 'Пока недоступно';

  @override
  String get rstUnreachableHint =>
      'Система отключилась и не вернулась, пока приложение проверяло. Проверьте саму машину: экран, питание, сеть.';

  @override
  String get rstWithdraw => 'Отменить перезапуск';

  @override
  String get rstWithdrawn => 'Перезапуск отменён';

  @override
  String rstWithdrawnHint(String name) {
    return '$name уже получил запрос на выключение и может выключиться позже. Приложение не запустит его само.';
  }

  @override
  String runningCount(int count) {
    return 'Работает: $count';
  }

  @override
  String get saConnections => 'Подключения';

  @override
  String get saEmpty => 'Настройте первое подключение: к серверу, NAS, облаку или папке этого телефона.';

  @override
  String get saProxmoxHint => 'Добавит узлы, контейнеры, ВМ, нагрузку и резервные копии';

  @override
  String get saSystemsEmpty => 'Здесь появятся системы, доступные по SSH.';

  @override
  String get sameStorage => 'То же хранилище, что у оригинала';

  @override
  String get save => 'Сохранить';

  @override
  String get saveAndTest => 'Проверить и сохранить';

  @override
  String get saveChanges => 'Сохранить изменения';

  @override
  String saveConfigTitle(String name) {
    return 'Сохранение конфигурации $name';
  }

  @override
  String saveInterfaceTitle(String key, String name) {
    return 'Сохранение $key ($name)';
  }

  @override
  String get savedCommands => 'Сохранённые команды';

  @override
  String get savedCommandsEmpty => 'Сохранённых команд пока нет.';

  @override
  String get savedCommandsHint => 'Команда только вводится, но не выполняется. Проверьте её и сами нажмите Enter.';

  @override
  String get schedulePresetDaily => 'Ежедневно 03:00';

  @override
  String get schedulePresetSixHours => 'Каждые 6 ч';

  @override
  String get schedulePresetWeekdays => 'Пн–пт 03:00';

  @override
  String get schedulePresetWeekly => 'Вс 03:00';

  @override
  String get seabiosHint => 'Классический BIOS; работает почти с любой ОС';

  @override
  String get searchTemplates => 'Поиск шаблонов';

  @override
  String secondsShort(int seconds) {
    return '$seconds с';
  }

  @override
  String get secretRequired => 'Введите секрет токена';

  @override
  String get secretsStoredLocally =>
      'Учётные данные хранятся в зашифрованном виде только на этом устройстве и отправляются исключительно на этот сервер.';

  @override
  String serverAdded(String name) {
    return 'Сервер $name добавлен';
  }

  @override
  String get serverChangedAbort => 'Активный сервер сменился. Ничего не выполнено.';

  @override
  String get serverNameHelper => 'Необязательно – по умолчанию имя кластера или узла';

  @override
  String get serverNameLabel => 'Отображаемое имя';

  @override
  String get serverSaved => 'Сервер сохранён';

  @override
  String get serversTitle => 'Серверы';

  @override
  String get sessionConnecting => 'Подключение…';

  @override
  String sessionConnectingTo(String name) {
    return 'Подключение к $name…';
  }

  @override
  String get sessionLoginRequired => 'Требуется вход';

  @override
  String get sessionOffline => 'Нет подключения';

  @override
  String get settingsAbout => 'О приложении';

  @override
  String get settingsAppUpdates => 'Обновления приложения';

  @override
  String get settingsAppearance => 'Внешний вид';

  @override
  String get settingsData => 'Данные';

  @override
  String get settingsGeneral => 'Общие';

  @override
  String get settingsSecurity => 'Безопасность';

  @override
  String get shAdd => 'Добавить подключение';

  @override
  String get shAddressInvalid => 'Это недопустимый адрес';

  @override
  String get shAllGood => 'Всё работает: подключение, вход и файлы.';

  @override
  String get shAppPassword => 'Пароль приложения';

  @override
  String get shAppPasswordHelp => 'В Nextcloud: Настройки › Безопасность. Там его можно отозвать в любой момент.';

  @override
  String get shBrowser => 'Войти в браузере';

  @override
  String get shBrowserHint =>
      'Nextcloud создаст пароль только для этого приложения, в том числе при двухфакторном входе. Ваш настоящий пароль приложение не увидит.';

  @override
  String get shBrowserPinned =>
      'Браузер не знает этот сертификат и покажет предупреждение. Прежде чем вводить пароль, сравните его там с подтверждённым отпечатком. Или создайте пароль приложения в Nextcloud сами и введите его здесь.';

  @override
  String get shBrowserWaiting => 'Ожидание разрешения в браузере…';

  @override
  String get shByHand => 'Ввести пароль приложения вручную';

  @override
  String get shCertConfirmed => 'Подтверждённый вами сертификат';

  @override
  String get shCertForget => 'Забыть сертификат';

  @override
  String get shConnectSave => 'Подключиться и сохранить';

  @override
  String get shDavAddress => 'Адрес';

  @override
  String get shDavAddressHelp => 'Для Nextcloud достаточно адреса, который вы открываете в браузере.';

  @override
  String get shDelete => 'Удалить подключение';

  @override
  String get shDeleteBody =>
      'Исчезнет только сохранённое в приложении подключение с паролем. Ни один файл не удаляется.';

  @override
  String get shDeleteDevice => 'Убрать папку';

  @override
  String get shDeleteDeviceBody => 'Приложение отказывается от доступа к этой папке. Файлы остаются на месте.';

  @override
  String get shDiagnose => 'Проверить подключение';

  @override
  String get shDomain => 'Домен';

  @override
  String get shDomainHelp => 'Только для учётных записей домена Windows';

  @override
  String get shEdit => 'Изменить подключение';

  @override
  String get shEncrypted => 'Только с шифрованием';

  @override
  String get shEncryptedHint =>
      'Отклоняет серверы без шифрования SMB 3. Без этого содержимое всегда защищено от изменений и шифруется, если сервер умеет.';

  @override
  String get shErrAccount => 'Вход для учётной записи закрыт';

  @override
  String get shErrAccountHint =>
      'Она заблокирована, отключена или требует смены пароля. Это решается только на сервере.';

  @override
  String get shErrBusy => 'Слишком много попыток';

  @override
  String get shErrBusyHint => 'Сервер просит подождать. Повторите через несколько минут.';

  @override
  String get shErrCert => 'Сертификату нет доверия';

  @override
  String get shErrCertHint =>
      'Это не тот, что вы подтвердили, или за него никто не ручается. Если вы его не меняли, не подключайтесь. Посмотреть его можно в настройках подключения.';

  @override
  String get shErrFolder => 'Папка недоступна';

  @override
  String get shErrFolderHint =>
      'Её переместили или удалили, карта извлечена, или Android отозвал разрешение. Выберите папку заново.';

  @override
  String get shErrForbidden => 'Нет доступа';

  @override
  String get shErrForbiddenHint => 'Вход выполнен, но этому пользователю доступ закрыт.';

  @override
  String get shErrGuest => 'Вход только как гость';

  @override
  String get shErrGuestHint =>
      'Сервер не знает этого пользователя и впустил бы вас как гостя без защиты. Проверьте имя.';

  @override
  String get shErrLostHint => 'Соединение прервано. Повторите попытку.';

  @override
  String get shErrMaintenance => 'Сервер на обслуживании';

  @override
  String get shErrMaintenanceHint => 'Повторите, когда оно закончится.';

  @override
  String get shErrMissing => 'Не найдено на сервере';

  @override
  String get shErrMissingHint => 'Такой папки или адреса на сервере нет. Проверьте написание.';

  @override
  String get shErrMoved => 'Сервер перенаправляет в другое место';

  @override
  String get shErrMovedHint =>
      'Приложение не следует туда, чтобы пароль попал только на введённый адрес. Введите конечный адрес.';

  @override
  String get shErrOld => 'Только SMB 1';

  @override
  String get shErrOldHint => 'Сервер предлагает только устаревший небезопасный SMB 1. Включите на сервере SMB 2 или 3.';

  @override
  String get shErrPassword => 'Нужен пароль';

  @override
  String get shErrPasswordHint => 'Для этого подключения пароль не сохранён.';

  @override
  String get shErrPlain => 'Сервер не шифрует';

  @override
  String get shErrPlainHint =>
      'Вы требуете шифрование, но сервер его не предлагает. Включите его там или измените это подключение.';

  @override
  String get shErrService => 'Там отвечает что-то другое';

  @override
  String get shErrServiceHint => 'Сервер доступен, но не поддерживает этот протокол. Проверьте адрес и порт.';

  @override
  String get shErrSignInHint => 'Сервер отклоняет это имя с этим паролем.';

  @override
  String get shErrTampered => 'Что-то изменено по дороге';

  @override
  String get shErrTamperedHint =>
      'Ответ не имел верной подписи. Приложение разорвало соединение. Если это повторится, возможно, кто-то вмешивается.';

  @override
  String get shErrUnsafe => 'Безопасное соединение невозможно';

  @override
  String get shErrUnsafeHint =>
      'Приложение и сервер не договорились о безопасном способе. На меньшее приложение не соглашается.';

  @override
  String shExists(String name) {
    return '$name уже настроено';
  }

  @override
  String shFactEncrypted(String dialect) {
    return '$dialect, с шифрованием';
  }

  @override
  String shFactOpen(String dialect) {
    return '$dialect, без защиты (гость)';
  }

  @override
  String shFactSigned(String dialect) {
    return '$dialect, защищено от изменений, но не зашифровано';
  }

  @override
  String get shFindAgain => 'Искать снова';

  @override
  String get shFindAway =>
      'Приложение ищет на системах Proxmox, только если Proxmox доступен по частному адресу: дома или через VPN.';

  @override
  String shFindCount(int count) {
    return 'Найдено в Proxmox: $count';
  }

  @override
  String get shFindKnown => 'уже настроено';

  @override
  String get shFindNone => 'В Proxmox ничего не найдено. Введите адрес вручную.';

  @override
  String get shFindNoneCloud => 'В Proxmox ничего не найдено. Введите адрес, который вы открываете в браузере.';

  @override
  String get shFindRunning => 'Проверка работающих систем Proxmox…';

  @override
  String get shFindUnsure => 'Не подтверждено: сначала проверьте сертификат';

  @override
  String get shFolderAgain => 'Выбрать папку заново';

  @override
  String get shFolderOther =>
      'Эта папка принадлежит другому приложению. Выберите папку во внутренней памяти, на карте или USB-накопителе.';

  @override
  String get shGroup => 'Общие папки и облака';

  @override
  String get shGroupDevice => 'Этот телефон';

  @override
  String get shGuest => 'Без пользователя (гость)';

  @override
  String get shGuestHint =>
      'У гостей нет защиты: любой в той же сети может прочитать или изменить передаваемое. Только для и так открытых файлов.';

  @override
  String get shHomeEmpty =>
      'Управляйте здесь файлами серверов, NAS и облака, а также папками телефона: по SSH, SMB, WebDAV или через Proxmox.';

  @override
  String get shHttpsOnly => 'Только https:// – иначе пароль можно прочитать по дороге.';

  @override
  String get shKindDav => 'Nextcloud или WebDAV';

  @override
  String get shKindDavHint => 'Облачное хранилище по HTTPS';

  @override
  String get shKindDevice => 'Папка на этом телефоне';

  @override
  String get shKindDeviceHint => 'Вы выбираете её в Android. Больше приложение ничего не видит.';

  @override
  String get shKindProxmox => 'Система Proxmox (SSH)';

  @override
  String get shKindProxmoxHint => 'Узел, виртуальная машина или контейнер';

  @override
  String get shKindSmb => 'Сетевая папка (SMB)';

  @override
  String get shKindSmbHint => 'NAS, Samba или Windows';

  @override
  String get shKindSsh => 'SSH-сервер (вручную)';

  @override
  String get shKindSshHint => 'Файлы и терминал Linux-сервера, NAS или VPS';

  @override
  String get shMore => 'Дополнительно';

  @override
  String shNameNotHere(String chars) {
    return 'В этой системе нельзя: $chars, имена вроде CON, точка или пробел в конце';
  }

  @override
  String get shNeedsPassword => 'Без сохранённого пароля фоновая синхронизация невозможна.';

  @override
  String get shNoTrash => 'Здесь нет корзины, доступной приложению. Удалённое не вернуть.';

  @override
  String get shNoTrashCloud =>
      'Приложение не знает, хранит ли сервер удалённое в своей корзине. Не рассчитывайте на это.';

  @override
  String get shPassword => 'Пароль';

  @override
  String get shPlaceRoot => 'Все файлы';

  @override
  String get shPlaceShares => 'Все общие папки';

  @override
  String get shSaveAnyway => 'Сохранить без подключения';

  @override
  String get shSaved => 'Подключение сохранено';

  @override
  String get shServer => 'Сервер';

  @override
  String get shShares => 'Другие общие папки';

  @override
  String get shSharesHelp => 'Имена через запятую, если сервер их не показывает';

  @override
  String get shSmbAddressHelp => 'Имя или адрес, можно в виде \\\\nas\\папка. После входа вы увидите все общие папки.';

  @override
  String get shStepCertificate => 'Сертификат';

  @override
  String get shStepFiles => 'Файлы видны';

  @override
  String get shStepSafe => 'Безопасное соединение согласовано';

  @override
  String get shStepService => 'WebDAV отвечает';

  @override
  String get shUser => 'Имя пользователя';

  @override
  String get shWhat => 'Что вы хотите добавить?';

  @override
  String get sharedStorage => 'Общее хранилище';

  @override
  String get showAll => 'Показать все';

  @override
  String get showInstances => 'Показать экземпляры';

  @override
  String get showMore => 'Показать ещё';

  @override
  String get showPassword => 'Показать';

  @override
  String get size => 'Размер';

  @override
  String get smartFailing => 'Ниже порога';

  @override
  String get smartNone => 'Диск не сообщает значения SMART, или у учётной записи нет прав на их чтение.';

  @override
  String smartRow(String value, String worst, String limit) {
    return 'Значение $value · худшее $worst · порог $limit';
  }

  @override
  String get smartTitle => 'Значения SMART';

  @override
  String get snapshotBase => 'текущая основа';

  @override
  String snapshotCreateTitle(String snapshot, String name) {
    return 'Снимок $snapshot ($name)';
  }

  @override
  String snapshotCreated(String snapshot) {
    return 'Снимок $snapshot создан';
  }

  @override
  String snapshotDeleted(String snapshot) {
    return 'Снимок $snapshot удалён';
  }

  @override
  String get snapshots => 'Снимки';

  @override
  String get sockets => 'Сокеты CPU';

  @override
  String get socketsHint => 'Обычно 1';

  @override
  String get sortBy => 'Сортировка';

  @override
  String get sortCpu => 'Загрузка CPU';

  @override
  String get sortFavorites => 'Порядок избранного';

  @override
  String get sortFavoritesHint => 'Перетащите запись за маркер или переместите её стрелкой.';

  @override
  String get sortId => 'ID';

  @override
  String get sortMemory => 'Использование памяти';

  @override
  String get sortName => 'Имя';

  @override
  String get sourceCode => 'Исходный код';

  @override
  String get sourceCodeHint => 'GitHub · Apache-2.0';

  @override
  String get spaceFull => 'Почти заполнено';

  @override
  String get spaceMayNotFit => 'Места может не хватить';

  @override
  String get spaceNearlyFull => 'Заполняется';

  @override
  String get sshAddHost => 'Добавить SSH-хост';

  @override
  String get sshAddHostHint => 'Прямое SSH-подключение по паролю или ключу';

  @override
  String get sshAddressManual => 'Ввести другой адрес';

  @override
  String get sshAuthFailedHint =>
      'Сервер отклонил имя, пароль или ключ. Многие системы пускают «root» только по ключу: используйте ключ или другого пользователя.';

  @override
  String get sshAuthentication => 'Вход';

  @override
  String get sshConnect => 'Подключиться';

  @override
  String get sshConnection => 'Подключение';

  @override
  String get sshConnectionHint =>
      'Проверьте имя хоста, порт и сеть. SSH должен быть доступен с этого телефона (например, через VPN).';

  @override
  String get sshDelete => 'Удалить SSH-подключение';

  @override
  String sshDeleteContainers(String names) {
    return 'Эти контейнеры открываются через него и потеряют этот путь: $names.';
  }

  @override
  String sshDeleteHostTitle(String name) {
    return 'Удалить $name?';
  }

  @override
  String get sshDeleteOnly =>
      'Удаляется только подключение, сохранённое в приложении. На сервере ничего не удаляется: ни файлы, ни контейнеры, ни виртуальные машины.';

  @override
  String get sshDeleteSecrets => 'Пароль, ключ и запомненный ключ узла удаляются с этого устройства.';

  @override
  String sshDeleteSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Завершится $count сеанса терминала.',
      many: 'Завершится $count сеансов терминала.',
      few: 'Завершатся $count сеанса терминала.',
      one: 'Завершится $count сеанс терминала.',
    );
    return '$_temp0';
  }

  @override
  String sshDeleteSystems(String systems) {
    return 'Используется для: $systems. В следующий раз там нужно выбрать новое подключение.';
  }

  @override
  String sshDeleteTabs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Закроется $count открытой вкладки файлов.',
      many: 'Закроется $count открытых вкладок файлов.',
      few: 'Закроются $count открытые вкладки файлов.',
      one: 'Закроется $count открытая вкладка файлов.',
    );
    return '$_temp0';
  }

  @override
  String sshDeleteTransfers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count передачи не завершено и прервётся.',
      many: '$count передач не завершено и прервётся.',
      few: '$count передачи не завершены и прервутся.',
      one: '$count передача не завершена и прервётся.',
    );
    return '$_temp0';
  }

  @override
  String sshDeleted(String name) {
    return 'Подключение $name удалено';
  }

  @override
  String get sshDemoOnlyHint =>
      'Ваши собственные SSH-хосты станут доступны, когда вы переключитесь на настоящий сервер.';

  @override
  String get sshDemoOnlyTitle => 'Демо-режим: только имитация хоста';

  @override
  String get sshDisplayName => 'Отображаемое имя';

  @override
  String get sshEditHost => 'Изменить SSH-хост';

  @override
  String get sshForgetHostKey => 'Забыть ключ хоста';

  @override
  String get sshForgetHostKeyBody =>
      'Делайте это, только если знаете, почему ключ изменился, например после переустановки сервера. Новый ключ вы подтвердите при следующем подключении.';

  @override
  String get sshForgetHostKeyTitle => 'Забыть ключ хоста?';

  @override
  String get sshHostAddress => 'Имя хоста или IP-адрес';

  @override
  String sshHostExists(String name) {
    return 'Такое подключение уже есть: $name';
  }

  @override
  String get sshHostKey => 'Ключ хоста';

  @override
  String sshHostKeyMismatchHint(String fingerprint) {
    return 'Сервер предъявил не тот ключ, который вы подтвердили, а другой ($fingerprint). Это может означать атаку. Подключение заблокировано. Если вы переустановили сервер, забудьте старый ключ в настройках хоста.';
  }

  @override
  String get sshHostKeyMismatchTitle => 'Ключ хоста изменился';

  @override
  String get sshHostKeyNotPinned => 'Пока неизвестен. Вы подтвердите его при первом подключении.';

  @override
  String get sshHostKeyRejectedHint => 'Подключение не было установлено.';

  @override
  String get sshHostKeyRejectedTitle => 'Ключ хоста не подтверждён';

  @override
  String get sshHostKeyUnknown => 'ключ хоста ещё не подтверждён';

  @override
  String get sshHostSaved => 'SSH-хост сохранён';

  @override
  String get sshKeyInvalid => 'Не удалось прочитать ключ';

  @override
  String get sshKeyInvalidHint => 'Проверьте закрытый ключ и его парольную фразу в настройках хоста.';

  @override
  String get sshKindNode => 'Узел Proxmox';

  @override
  String sshNewHostKeyBody(String address) {
    return 'Это первое подключение к $address. Сервер предъявляет такой ключ:';
  }

  @override
  String get sshNewHostKeyHint =>
      'Сравните его с выводом «ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub» на сервере. Ключ запоминается и проверяется при каждом подключении.';

  @override
  String get sshNewHostKeyTitle => 'Неизвестный ключ хоста';

  @override
  String sshNoRouteHint(String host) {
    return 'Телефон не в одной сети с $host. Дома используйте Wi-Fi, в дороге — VPN, и проверьте, охватывает ли VPN этот адрес.';
  }

  @override
  String get sshNoRouteTitle => 'Нет пути к этому адресу';

  @override
  String sshNotSshHint(String host) {
    return 'По адресу $host что-то отвечает, но не SSH. Проверьте порт: у SSH обычно 22, у веб-интерфейса Proxmox — 8006.';
  }

  @override
  String get sshNotSshTitle => 'Это не SSH-сервер';

  @override
  String get sshPassphrase => 'Парольная фраза';

  @override
  String sshPassphraseFor(String name) {
    return 'Парольная фраза для ключа $name';
  }

  @override
  String get sshPassphraseHint => 'Только для зашифрованных ключей. Оставьте пустым, чтобы вводить её при подключении.';

  @override
  String get sshPassphraseNeeded => 'Для этого ключа нужна парольная фраза';

  @override
  String sshPasswordFor(String address) {
    return 'Пароль для $address';
  }

  @override
  String get sshPort => 'Порт';

  @override
  String get sshPrivateKey => 'Закрытый ключ';

  @override
  String get sshPrivateKeyHint => 'Вставьте ключ в формате OpenSSH или PEM (Ed25519, ECDSA или RSA).';

  @override
  String get sshPublicKeys => 'Открытые SSH-ключи (необязательно)';

  @override
  String get sshPublicKeysHint => 'По одному ключу в строке, например ssh-ed25519 AAAA…';

  @override
  String get sshRefusedHint =>
      'Система доступна, но на этом порту ничего не отвечает. Проверьте порт, а в самой системе — установлен ли и запущен ли SSH-сервер («systemctl status ssh»). Приложение не включает его за вас.';

  @override
  String get sshRefusedTitle => 'SSH-служба не отвечает';

  @override
  String get sshRememberPassword => 'Запомнить пароль';

  @override
  String get sshRememberPasswordHint => 'Иначе он будет запрашиваться при каждом подключении.';

  @override
  String get sshSecretKeep => 'Сохранено. Оставьте пустым, чтобы не менять.';

  @override
  String get sshSecretsStored => 'Пароли и ключи хранятся только в зашифрованном хранилище ключей устройства.';

  @override
  String sshTimeoutHint(String host) {
    return '$host не отвечает. Возможно, система выключена, мешает брандмауэр или нет VPN.';
  }

  @override
  String get sshTrustAndConnect => 'Доверять и подключиться';

  @override
  String sshUnknownNameHint(String host) {
    return 'Для $host не найден адрес. Проверьте написание или введите IP-адрес. Некоторые имена известны только дома или в VPN.';
  }

  @override
  String get sshUnknownNameTitle => 'Это имя неизвестно';

  @override
  String sshWhichAddress(String name) {
    return 'Какой адрес у $name?';
  }

  @override
  String get sshWhichAddressHint => 'Выберите тот, который доступен с этого телефона, например через VPN.';

  @override
  String get stageCertificate => 'Проверка сертификата…';

  @override
  String get stageFinishing => 'Завершение…';

  @override
  String get stageLogin => 'Вход…';

  @override
  String get staleData => 'Показаны последние известные данные; они могли устареть.';

  @override
  String staleDataSince(String time) {
    return 'Последние известные данные: $time; они могли устареть.';
  }

  @override
  String get startAfterCreate => 'Запустить после создания';

  @override
  String get startAfterRestore => 'Запустить после восстановления';

  @override
  String get startBackup => 'Начать копирование';

  @override
  String get startDownload => 'Начать скачивание';

  @override
  String get startOnBoot => 'Запуск при загрузке';

  @override
  String get startOnBootHint => 'Запускать автоматически при загрузке узла';

  @override
  String get statePaused => 'На паузе';

  @override
  String get stateRunning => 'Работает';

  @override
  String get stateStopped => 'Остановлен';

  @override
  String get stateUnknown => 'Неизвестно';

  @override
  String get stepAccess => 'Доступ';

  @override
  String get stepConfirm => 'Подтверждение';

  @override
  String get stepGeneral => 'Общее';

  @override
  String get stepMedium => 'Установочный носитель';

  @override
  String get stepNetwork => 'Сеть';

  @override
  String stepOf(int current, int total) {
    return 'Шаг $current из $total';
  }

  @override
  String get stepResources => 'Ресурсы';

  @override
  String get stepSystem => 'Система';

  @override
  String get stepTemplate => 'Шаблон';

  @override
  String stoppedCount(int count) {
    return 'Остановлено: $count';
  }

  @override
  String get storage => 'Хранилище';

  @override
  String storageFree(String free, String total) {
    return '$free из $total свободно';
  }

  @override
  String get storageFromBackup => 'Хранилище как в резервной копии';

  @override
  String storageLocalKind(String type) {
    return 'Хранилище ($type)';
  }

  @override
  String get storageLocations => 'Места хранения';

  @override
  String get storageOpen => 'Открыть хранилище';

  @override
  String get storagePbs => 'Proxmox Backup Server';

  @override
  String get storageShared => 'общее';

  @override
  String get storageTypeDir => 'Каталог';

  @override
  String get swap => 'Подкачка (swap)';

  @override
  String get switchServer => 'Сменить сервер';

  @override
  String get syAccess => 'Переносить права';

  @override
  String get syAccessHint => 'Иначе новые файлы сможет читать только ваш пользователь.';

  @override
  String get syAdd => 'Новая синхронизация';

  @override
  String syAlarmEmpty(String name) {
    return 'В $name больше нет файлов. Диск подключён?';
  }

  @override
  String get syAlarmMany => 'Было бы удалено необычно много файлов. Сначала посмотрите список.';

  @override
  String get syBoth => 'Обе';

  @override
  String get syBothWays => 'В обе стороны';

  @override
  String get syBothWaysHint => 'Изменения с одной стороны переходят на другую.';

  @override
  String get syBusy => 'Идёт другая синхронизация. Повторите чуть позже.';

  @override
  String get syCharging => 'Только при зарядке';

  @override
  String syComparing(String a, String b) {
    return 'Сравнение: пока $a и $b записей';
  }

  @override
  String get syConfAsk => 'Спросить меня';

  @override
  String get syConfBoth => 'Сохранить оба';

  @override
  String syConfFrom(String name) {
    return 'Остаётся файл из $name';
  }

  @override
  String get syConfKept =>
      'Отброшенная версия сохраняется в папке «.gatget-removed», если не выбрано удаление навсегда.';

  @override
  String get syConfNewer => 'Остаётся более новый';

  @override
  String get syConfirm => 'Точно синхронизировать?';

  @override
  String get syConfirmBody => 'Это больше, чем копирование новых и изменённых файлов:';

  @override
  String get syConflict => 'Если файл изменился с обеих сторон';

  @override
  String get syConflictBody => 'Они различаются с двух сторон. Какая версия остаётся?';

  @override
  String syConflicts(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n конфликта',
      many: '$n конфликтов',
      few: '$n конфликта',
      one: '$n конфликт',
    );
    return '$_temp0';
  }

  @override
  String get syDaily => 'Раз в день';

  @override
  String get syDelForever => 'Удалить там навсегда';

  @override
  String get syDelKeep => 'Переместить там в «.gatget-removed»';

  @override
  String get syDelNever => 'Оставить на другой стороне';

  @override
  String get syDelete => 'Удалить синхронизацию';

  @override
  String get syDeleteBody => 'Файлы с обеих сторон остаются как есть. Удаляются только настройки и история.';

  @override
  String get syDeletion => 'Если файл удалён с одной стороны';

  @override
  String get syDirection => 'Направление';

  @override
  String syDoneDeleted(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n удалено',
      many: '$n удалено',
      few: '$n удалено',
      one: '$n удалён',
    );
    return '$_temp0';
  }

  @override
  String get syDoneNothing => 'Нечего делать';

  @override
  String syDoneTo(int n, String name) {
    return '$n в $name';
  }

  @override
  String get syEdit => 'Изменить синхронизацию';

  @override
  String get syEmpty =>
      'Держите две папки одинаковыми: на этом телефоне, NAS, в облаке или на сервере. Ничего не удаляется, если вы сами это не выберете.';

  @override
  String syEveryHours(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Каждые $n часа',
      many: 'Каждые $n часов',
      few: 'Каждые $n часа',
      one: 'Каждый $n час',
    );
    return '$_temp0';
  }

  @override
  String syEveryMinutes(int n) {
    return 'Каждые $n минут';
  }

  @override
  String get syExchange => 'Заменять большие изменённые файлы';

  @override
  String get syExchangeHint =>
      'Файл больше 8 MiB нельзя безопасно перезаписать. Его заменяет новый: владелец и права сохраняются, списки доступа (ACL) — нет.';

  @override
  String get syExclude => 'Пропускать';

  @override
  String get syExcludeHelp => 'По одному в строке, например *.tmp, cache/ или photos/raw/*';

  @override
  String get syFilter => 'Что участвует';

  @override
  String get syFolderA => 'Первая папка';

  @override
  String get syFolderB => 'Вторая папка';

  @override
  String get syForAll => 'Для всех';

  @override
  String get syHidden => 'Включать скрытые файлы';

  @override
  String get syHistory => 'История';

  @override
  String get syLater => 'Позже';

  @override
  String get syMaxSize => 'Наибольший файл (MiB)';

  @override
  String get syNested => 'Одна папка лежит внутри другой. Выберите две отдельные.';

  @override
  String get syNever => 'Только вручную';

  @override
  String get syNeverRan => 'Ещё не синхронизировано';

  @override
  String get syNoFolders => 'Здесь нет папок';

  @override
  String get syNoLimit => 'Пусто — без ограничения';

  @override
  String get syNotWhole => 'Выберите папку, а не всё сразу.';

  @override
  String get syNothing => 'Делать нечего.';

  @override
  String get syNow => 'Синхронизировать';

  @override
  String syNowOf(String name) {
    return 'Синхронизировать $name';
  }

  @override
  String get syOneWay => 'В одну сторону';

  @override
  String get syOneWayHint => 'Первая папка — оригинал и никогда не меняется.';

  @override
  String syOnlyOpen(String name) {
    return '$name доступен через сервер Proxmox. Это работает, только пока приложение открыто и сервер активен.';
  }

  @override
  String syPairs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n пары папок',
      many: '$n пар папок',
      few: '$n пары папок',
      one: '$n пара папок',
    );
    return '$_temp0';
  }

  @override
  String syPlanBoth(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n файла сохраняются в обеих версиях',
      many: '$n файлов сохраняются в обеих версиях',
      few: '$n файла сохраняются в обеих версиях',
      one: '$n файл сохраняется в обеих версиях',
    );
    return '$_temp0';
  }

  @override
  String syPlanChanged(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n изменённых файла в $name',
      many: '$n изменённых файлов в $name',
      few: '$n изменённых файла в $name',
      one: '$n изменённый файл в $name',
    );
    return '$_temp0';
  }

  @override
  String syPlanCompare(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Сравниваются $n файла того же размера',
      many: 'Сравниваются $n файлов того же размера',
      few: 'Сравниваются $n файла того же размера',
      one: 'Сравнивается $n файл того же размера',
    );
    return '$_temp0';
  }

  @override
  String syPlanDeleted(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n файла будут удалены на $name',
      many: '$n файлов будут удалены на $name',
      few: '$n файла будут удалены на $name',
      one: '$n файл будет удалён на $name',
    );
    return '$_temp0';
  }

  @override
  String syPlanMoved(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n файла уйдут в «.gatget-removed» на $name',
      many: '$n файлов уйдут в «.gatget-removed» на $name',
      few: '$n файла уйдут в «.gatget-removed» на $name',
      one: '$n файл уйдёт в «.gatget-removed» на $name',
    );
    return '$_temp0';
  }

  @override
  String syPlanNew(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n новых файла в $name',
      many: '$n новых файлов в $name',
      few: '$n новых файла в $name',
      one: '$n новый файл в $name',
    );
    return '$_temp0';
  }

  @override
  String get syPreview => 'Просмотр';

  @override
  String syProgress(String done, String total) {
    return '$done из $total';
  }

  @override
  String get sySchedule => 'Автоматически';

  @override
  String get syScheduleHint =>
      'Точное время выбирает Android. Запуск длится до десяти минут, следующий продолжает. Подозрительное, конфликты и пароли без вас не решаются.';

  @override
  String get syScheduled => 'по расписанию';

  @override
  String get syStop => 'Остановить';

  @override
  String get syStopAlarm => 'Ждёт вас: что-то выглядит неправильно';

  @override
  String get syStopCancelled => 'Остановлено';

  @override
  String get syStopGone => 'Папка отсутствует';

  @override
  String get syStopLost => 'Связь прервалась; следующий запуск продолжит';

  @override
  String get syStopNoHost => 'Подключения нет или его сервер не активен';

  @override
  String get syStopOffline => 'Недоступно';

  @override
  String get syStopSignIn => 'Нужен вход';

  @override
  String get syStopTooMany => 'Более 200 000 файлов; выберите папку меньше';

  @override
  String get syStopTrust => 'Сервер подтверждает себя иначе, чем раньше';

  @override
  String get sySwap => 'Поменять папки местами';

  @override
  String get syTBroken =>
      'Перезаписан лишь частично из-за прерванного запуска, и сейчас его нельзя восстановить. На обеих сторонах он не изменяется.';

  @override
  String get syTChanged => 'Изменился за это время; в следующий раз';

  @override
  String get syTDamaged => 'Пришёл повреждённым и отброшен';

  @override
  String get syTFailed => 'Не удалось';

  @override
  String get syTKind => 'Здесь файл, там папка';

  @override
  String get syTLarge => 'Изменён и больше 8 MiB; см. «Заменять большие изменённые файлы»';

  @override
  String get syTLink => 'Ссылка; по ним не переходят и их не копируют';

  @override
  String get syTName => 'Другая сторона не допускает такое имя';

  @override
  String get syTPermission => 'Нет прав';

  @override
  String get syTSameName => 'Другое имя отличается только регистром';

  @override
  String get syTUnreadable => 'Невозможно открыть';

  @override
  String get syTab => 'Синхр.';

  @override
  String syTrouble(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n пропущено',
      many: '$n пропущено',
      few: '$n пропущено',
      one: '$n пропущен',
    );
    return '$_temp0';
  }

  @override
  String get syUnmetered => 'Не через мобильную сеть';

  @override
  String get syUseFolder => 'Выбрать эту папку';

  @override
  String syUsedBy(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n синхронизации перестанут работать',
      many: '$n синхронизаций перестанут работать',
      few: '$n синхронизации перестанут работать',
      one: '$n синхронизация перестанет работать',
    );
    return '$_temp0';
  }

  @override
  String get syVerify => 'Проверять каждый файл после копирования';

  @override
  String get syVerifyHint => 'Считывает обратно то, что пришло. Это столько же трафика ещё раз.';

  @override
  String get syVpnHint => 'То, что доступно только через VPN приложения, синхронизируется, пока приложение открыто.';

  @override
  String get syWeekly => 'Раз в неделю';

  @override
  String get syWhere => 'Где находится папка?';

  @override
  String get systemsHint => 'Поиск: имя, ID, тег или узел';

  @override
  String get takeSnapshot => 'Создать снимок';

  @override
  String takeSnapshotOf(String name) {
    return 'Снимок $name';
  }

  @override
  String get tapBackupToRestore => 'Нажмите на резервную копию, чтобы восстановить её.';

  @override
  String get targetStorage => 'Целевое хранилище';

  @override
  String get taskAptUpdate => 'Обновление списков пакетов';

  @override
  String get taskBackup => 'Резервное копирование';

  @override
  String get taskClone => 'Клонирование';

  @override
  String get taskConsole => 'Консоль';

  @override
  String get taskContinuesInBackground => 'Если закрыть это окно, задача продолжит выполняться на сервере.';

  @override
  String get taskCreate => 'Создание';

  @override
  String get taskDestroy => 'Удаление';

  @override
  String get taskEndedUnknown => 'Завершено без результата – проверьте журнал';

  @override
  String taskFailed(String title, String exit) {
    return '$title – ошибка: $exit';
  }

  @override
  String taskFailedStatus(String status) {
    return 'Ошибка: $status';
  }

  @override
  String taskFailedTitle(String title) {
    return '$title – ошибка';
  }

  @override
  String get taskLog => 'Журнал задачи';

  @override
  String get taskLogEmpty => 'В журнале пока ничего нет.';

  @override
  String get taskMigrate => 'Миграция';

  @override
  String get taskOk => 'Успешно завершено';

  @override
  String get taskReboot => 'Перезагрузка';

  @override
  String get taskRestore => 'Восстановление';

  @override
  String get taskResult => 'Результат';

  @override
  String get taskResume => 'Возобновление';

  @override
  String get taskRollback => 'Откат к снимку';

  @override
  String get taskRunning => 'Выполняется…';

  @override
  String get taskShutdown => 'Выключение';

  @override
  String get taskSnapshot => 'Снимок';

  @override
  String get taskStart => 'Запуск';

  @override
  String get taskStartAll => 'Запуск всех';

  @override
  String taskStillRunning(String title) {
    return '$title – ещё выполняется на сервере';
  }

  @override
  String get taskStop => 'Остановка';

  @override
  String get taskStopAll => 'Остановка всех';

  @override
  String taskSucceeded(String title) {
    return '$title – готово';
  }

  @override
  String taskSucceededWithWarnings(String title) {
    return '$title – готово, но с предупреждениями; проверьте журнал задачи';
  }

  @override
  String get taskSuspend => 'Приостановка';

  @override
  String get taskType => 'Тип';

  @override
  String taskUnknown(String title) {
    return '$title – результат неизвестен, проверьте журнал задачи';
  }

  @override
  String taskWarnings(String status) {
    return 'Завершено с предупреждениями: $status';
  }

  @override
  String get tasksHistoryNote =>
      'Показаны задачи из списка недавних задач Proxmox (а с фильтром по узлу – и история задач этого узла).';

  @override
  String get tasksTitle => 'Задачи';

  @override
  String get template => 'Шаблон';

  @override
  String get templatesTab => 'Шаблоны контейнеров';

  @override
  String get terminalCloseSession => 'Закрыть сеанс';

  @override
  String get terminalClosed => 'Сеанс завершён';

  @override
  String terminalConnecting(String name) {
    return 'Подключение к $name…';
  }

  @override
  String get terminalCtrlHint => 'Ctrl действует на следующую клавишу';

  @override
  String get terminalDuplicate => 'Открыть второй сеанс';

  @override
  String get terminalExitFullscreen => 'Выйти из полного экрана';

  @override
  String get terminalFontBigger => 'Крупнее';

  @override
  String get terminalFontSize => 'Размер шрифта';

  @override
  String get terminalFontSmaller => 'Мельче';

  @override
  String get terminalFullscreen => 'Во весь экран';

  @override
  String get terminalGaveUp => 'Соединение потеряно. Оно восстановится, когда появится сеть.';

  @override
  String get terminalGraphical => 'Графическая консоль';

  @override
  String get terminalHelp => 'Справка по терминалу';

  @override
  String get terminalHideHint => 'Скрыть';

  @override
  String get terminalInterrupt => 'Прервать (Ctrl+C)';

  @override
  String get terminalIntro =>
      'Откройте оболочку узла или консоль работающего контейнера. Для VM открывается графическая консоль.';

  @override
  String get terminalIntroSessions =>
      'Сеансы остаются открытыми, пока вы пользуетесь другими разделами. Файловый менеджер использует те же SSH-подключения.';

  @override
  String get terminalKeyDown => 'Стрелка вниз';

  @override
  String get terminalKeyLeft => 'Стрелка влево';

  @override
  String get terminalKeyRight => 'Стрелка вправо';

  @override
  String get terminalKeyUp => 'Стрелка вверх';

  @override
  String get terminalKeyboard => 'Показать или скрыть клавиатуру';

  @override
  String get terminalNewSession => 'Новый сеанс';

  @override
  String get terminalNewSessionNotice =>
      'Подключение восстановлено. Это новый сеанс; программы из прежнего не возобновлены.';

  @override
  String get terminalNoTargets => 'Нет доступных узлов и работающих контейнеров';

  @override
  String terminalNodeShell(String node) {
    return 'Оболочка на $node';
  }

  @override
  String get terminalNodeShellHint => 'Оболочка узла';

  @override
  String get terminalQuietConfirmed => 'Соединение работает. Просто консоль пока ничего не прислала.';

  @override
  String get terminalQuietGeneric => 'Некоторые системы выводят приглашение только после нажатия Enter.';

  @override
  String get terminalQuietTitle => 'Подключено – вывода пока нет';

  @override
  String get terminalReconnect => 'Подключиться снова';

  @override
  String terminalReconnecting(int attempt) {
    return 'Соединение потеряно. Переподключение (попытка $attempt, новый сеанс)…';
  }

  @override
  String get terminalRetryNow => 'Повторить сейчас';

  @override
  String get terminalSendEnter => 'Отправить Enter';

  @override
  String terminalSessionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count сеанса',
      many: '$count сеансов',
      few: '$count сеанса',
      one: '$count сеанс',
    );
    return '$_temp0';
  }

  @override
  String get terminalTitle => 'Терминал';

  @override
  String get terminalWaitingForNetwork => 'Соединение прервано, переподключение…';

  @override
  String get tfaInvalid => 'Код не принят';

  @override
  String get tfaRecoveryHint => 'Введите один из своих ключей восстановления.';

  @override
  String get tfaTitle => 'Двухфакторная аутентификация';

  @override
  String get tfaTotpHint => 'Введите код из приложения-аутентификатора.';

  @override
  String get tfaUseRecovery => 'Ввести ключ восстановления';

  @override
  String get tfaUseTotp => 'Ввести код из аутентификатора';

  @override
  String get tfaWebauthnUnsupported =>
      'Для этой учётной записи вторым фактором служит только WebAuthn/passkey, а приложение это пока не поддерживает. Настройте TOTP в веб-интерфейсе Proxmox или используйте токен API.';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeSystem => 'Системная';

  @override
  String get themeTitle => 'Тема';

  @override
  String todayAt(String time) {
    return 'Сегодня, $time';
  }

  @override
  String get tokenHelpBody =>
      '1. В веб-интерфейсе Proxmox откройте Датацентр → Разрешения → Токены API → Добавить.\n2. Выберите пользователя (например, root@pam) и ID токена (например, gatget).\n3. Скопируйте секрет – он показывается только один раз.\n4. Если включено разделение привилегий, назначьте токену роль в разделе Датацентр → Разрешения, например PVEAuditor (только чтение) или PVEVMUser (управление питанием и консоль).\n\nID токена имеет вид user@realm!tokenid.';

  @override
  String get tokenHelpTitle => 'Как создать токен API?';

  @override
  String get tokenIdInvalid => 'Формат: user@realm!tokenid';

  @override
  String get tokenIdLabel => 'ID токена';

  @override
  String get tokenSecretLabel => 'Секрет';

  @override
  String get trademarkNote =>
      'Proxmox® – зарегистрированный товарный знак Proxmox Server Solutions GmbH. GATGET Node – независимый проект с открытым исходным кодом, не связанный с этой компанией.';

  @override
  String get tryDemo => 'Попробовать демо';

  @override
  String get type => 'Тип';

  @override
  String get typeContainer => 'Контейнер (LXC)';

  @override
  String typeToConfirm(String value) {
    return 'Для подтверждения введите $value';
  }

  @override
  String get typeVm => 'Виртуальная машина (QEMU)';

  @override
  String get uefiHint => 'Современная прошивка; добавляет диск EFI';

  @override
  String get uniqueMac => 'Новые MAC-адреса';

  @override
  String get uniqueMacHint => 'Предотвращает конфликты, если оригинал продолжает работать';

  @override
  String get unprivileged => 'Непривилегированный';

  @override
  String get unprivilegedContainer => 'Непривилегированный контейнер';

  @override
  String get unprivilegedHint => 'Рекомендуется: root в контейнере – не root на хосте';

  @override
  String updatedMinutesAgo(int minutes) {
    return 'Обновлено $minutes мин назад';
  }

  @override
  String updatedSecondsAgo(int seconds) {
    return 'Обновлено $seconds с назад';
  }

  @override
  String get updatesAndroidOnly => 'Обновления можно устанавливать только в приложении для Android.';

  @override
  String get updatesAutoHint => 'Не чаще раза в день при запуске приложения. По умолчанию выключено.';

  @override
  String get updatesAutoTitle => 'Проверять автоматически';

  @override
  String updatesAvailable(String version) {
    return 'Доступна версия $version';
  }

  @override
  String updatesAvailableShort(String version) {
    return 'доступна $version';
  }

  @override
  String updatesBuild(String code) {
    return 'Сборка $code';
  }

  @override
  String get updatesCertificate => 'Сертификат подписи';

  @override
  String get updatesCheckNow => 'Проверить сейчас';

  @override
  String get updatesCheckPackage => 'Тот же ID приложения';

  @override
  String get updatesCheckSha => 'SHA-256 совпадает с опубликованной контрольной суммой';

  @override
  String get updatesCheckSignature => 'Подписано тем же сертификатом, что и установленное приложение';

  @override
  String get updatesCheckVersion => 'Более новая сборка (versionCode)';

  @override
  String get updatesChecking => 'Проверка…';

  @override
  String get updatesChecksTitle => 'Проверки перед установкой';

  @override
  String updatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count обновления',
      many: '$count обновлений',
      few: '$count обновления',
      one: '$count обновление',
    );
    return '$_temp0';
  }

  @override
  String updatesDownload(String size) {
    return 'Скачать и проверить ($size)';
  }

  @override
  String get updatesDownloadFailed => 'Не удалось скачать. Попробуйте ещё раз.';

  @override
  String get updatesDownloading => 'Скачивание…';

  @override
  String get updatesFailed => 'Не удалось проверить обновления. Проверьте соединение и попробуйте ещё раз.';

  @override
  String get updatesInstall => 'Установить';

  @override
  String get updatesInstallFailed => 'Не удалось открыть системный установщик.';

  @override
  String get updatesInstallHint => 'Android запросит подтверждение. Серверы и настройки сохранятся.';

  @override
  String get updatesInstalled => 'Установлено';

  @override
  String get updatesIntro =>
      'Проверка обновлений запрашивает у GitHub последний релиз, без учётной записи и токена. GitHub видит ваш IP-адрес, как и любой сайт; больше ничего не отправляется.';

  @override
  String updatesLastChecked(String time) {
    return 'Последняя проверка: $time';
  }

  @override
  String get updatesNeedsPermission =>
      'Разрешите GATGET Node устанавливать приложения в настройках Android, затем снова нажмите «Установить».';

  @override
  String get updatesNoApk => 'В этом релизе нет APK.';

  @override
  String get updatesNoPublicRelease =>
      'Публичный релиз не найден. Пока репозиторий закрыт, приложение не видит релизы без учётных данных, а их оно никогда не хранит. Тестовые сборки пока устанавливайте вручную.';

  @override
  String get updatesOpenRelease => 'Открыть страницу релиза';

  @override
  String get updatesRateLimited => 'Достигнут лимит GitHub на анонимные запросы. Попробуйте через час.';

  @override
  String get updatesRejected => 'Этот APK не предлагается для установки.';

  @override
  String get updatesSignatureMismatch =>
      'APK подписан не тем сертификатом, что установленное приложение. Android установит его только после удаления приложения, а при этом будут удалены ваши серверы и настройки.';

  @override
  String get updatesSubtitle => 'Поиск новой версии на GitHub';

  @override
  String get updatesUnreadable => 'Android не может прочитать APK или его подпись.';

  @override
  String get updatesUpToDate => 'Установлена последняя версия GATGET Node.';

  @override
  String get updatesVerified => 'Все проверки пройдены.';

  @override
  String get updatesVerifying => 'Проверка файла…';

  @override
  String get uptime => 'Время работы';

  @override
  String uptimeLabel(String uptime) {
    return 'Работает $uptime';
  }

  @override
  String usedOf(String used, String total) {
    return '$used из $total занято';
  }

  @override
  String get usernameHelper => 'Вместе с областью (realm), например root@pam или admin@pve';

  @override
  String get usernameLabel => 'Имя пользователя';

  @override
  String get usernameRequired => 'Введите имя пользователя';

  @override
  String get vChecksum => 'Контрольная сумма не соответствует выбранному алгоритму';

  @override
  String get vCidr => 'Формат адрес/префикс, например 192.168.1.20/24';

  @override
  String get vFileName => 'Неверное имя файла или расширение';

  @override
  String get vHostname => 'Только буквы, цифры и дефисы; без дефиса в начале и в конце';

  @override
  String get vHttpsOnly => 'Разрешены только HTTPS-ссылки';

  @override
  String get vIp => 'Неверный IP-адрес';

  @override
  String get vNewline => 'Переводы строк не допускаются';

  @override
  String get vOutOfRange => 'Значение вне допустимого диапазона';

  @override
  String get vPasswordMismatch => 'Пароли не совпадают';

  @override
  String vPasswordShort(int min) {
    return 'Минимум символов: $min';
  }

  @override
  String vRange(int min, int max) {
    return 'Допустимо: $min – $max';
  }

  @override
  String get vRequired => 'Обязательное поле';

  @override
  String get vSnapshotName => 'Начните с буквы; только буквы, цифры, - и _';

  @override
  String get vSshKey => 'Неверный открытый SSH-ключ (по одному в строке)';

  @override
  String get vTooLong => 'Слишком длинно';

  @override
  String get vUrl => 'Неверный URL';

  @override
  String get vUserName => 'Без пробелов, управляющих символов и @';

  @override
  String get vVmidTaken => 'Этот ID уже занят';

  @override
  String get verified => 'Проверен';

  @override
  String get verifyFailed => 'Проверка не пройдена';

  @override
  String get verifyNone => 'Не проверен';

  @override
  String get verifyNotSupported => 'Архив есть';

  @override
  String get vlanAware => 'Поддержка VLAN';

  @override
  String get vlanTag => 'Тег VLAN (необязательно)';

  @override
  String get vlanTagHint => 'Оставьте пустым для трафика без тегов';

  @override
  String get vmConsoleDemo => 'Графическая консоль ВМ недоступна в демо-режиме.';

  @override
  String vmCreated(String name) {
    return 'VM $name создана';
  }

  @override
  String get vmDefaultsHint => 'Используются тип CPU x86-64-v2-AES и VirtIO SCSI single, как в веб-интерфейсе Proxmox.';

  @override
  String vmDiskHint(String bus) {
    return 'Шина: $bus';
  }

  @override
  String get vmHotplugHint =>
      'У работающих VM для изменения CPU и памяти нужна поддержка hotplug; иначе изменения вступят в силу после следующей перезагрузки.';

  @override
  String get vmNameHint => 'например, win11-test';

  @override
  String get vmNetworkHint => 'VM настраивает свой IP-адрес сама (по DHCP или в гостевой системе).';

  @override
  String get vmSnapshotHint =>
      'Для снимков нужны диски qcow2 или хранилище с поддержкой снимков. Снимки не заменяют резервные копии.';

  @override
  String get vmid => 'ID (VMID)';

  @override
  String get vmidHint => 'Предложен сервером; должен быть уникальным в кластере';

  @override
  String vncConnecting(String name) {
    return 'Подключение к $name…';
  }

  @override
  String get vncCtrlAltDel => 'Отправить Ctrl+Alt+Del';

  @override
  String get vncEnded => 'Консоль закрыта';

  @override
  String get vncHelp =>
      'Касание — щелчок, удержание — правая кнопка, удержание с движением — перетаскивание. Масштаб — двумя пальцами.';

  @override
  String get vncKeyboard => 'Клавиатура';

  @override
  String get vncLayout => 'Раскладка клавиатуры в ВМ';

  @override
  String get vncLayoutDe => 'Немецкая';

  @override
  String get vncLayoutFr => 'Французская';

  @override
  String get vncLayoutUs => 'Английская (США)';

  @override
  String get vncPaste => 'Ввести из буфера обмена';

  @override
  String get vncPasteDo => 'Ввести';

  @override
  String get vncPasteEmpty => 'В буфере обмена нет текста.';

  @override
  String vncPasteEnters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Enter (⏎) будет нажат $count раза. В консоли это выполняет команды.',
      many: 'Enter (⏎) будет нажат $count раз. В консоли это выполняет команды.',
      few: 'Enter (⏎) будет нажат $count раза. В консоли это выполняет команды.',
      one: 'Enter (⏎) будет нажат $count раз. В консоли это выполняет команды.',
    );
    return '$_temp0';
  }

  @override
  String vncPasteMissing(String chars) {
    return 'Нет на выбранной клавиатуре, будет пропущено: $chars';
  }

  @override
  String get vncPasteTitle => 'Ввести это в ВМ?';

  @override
  String vncPasteTooLong(int max) {
    return 'Текст слишком длинный. Можно ввести не более $max символов.';
  }

  @override
  String vncScreen(String name) {
    return 'Экран $name';
  }

  @override
  String get vncSkipped => 'Некоторых символов нет на выбранной раскладке, они пропущены.';

  @override
  String get vpnAdd => 'Добавить профиль VPN';

  @override
  String get vpnAddFile => 'Импорт из файла или архива';

  @override
  String get vpnAddFileHint => 'Конфигурация (.conf) или ZIP';

  @override
  String get vpnAddManual => 'Создать вручную';

  @override
  String get vpnAddManualHint => 'С собственными ключами';

  @override
  String get vpnAddPeer => 'Добавить ещё один peer';

  @override
  String get vpnAddQr => 'Сканировать QR-код';

  @override
  String get vpnAddQrHint => 'Например, с FRITZ!Box';

  @override
  String get vpnAddresses => 'Адреса';

  @override
  String get vpnAddressesHint => 'Адрес устройства в VPN. Несколько — через запятую.';

  @override
  String get vpnAdvanced => 'Дополнительно';

  @override
  String get vpnAllTraffic => 'Весь трафик GATGET Node идёт через этот VPN.';

  @override
  String get vpnAllow => 'Продолжить';

  @override
  String get vpnAllowedIps => 'Сети за ним';

  @override
  String get vpnAllowedIpsHint => 'Только они идут через VPN, например 192.168.178.0/24.';

  @override
  String get vpnAssignFirst => 'Сначала назначьте сервер.';

  @override
  String get vpnAuto => 'Автоматически';

  @override
  String vpnAutoFor(String name) {
    return 'Автоматически для $name';
  }

  @override
  String get vpnAutoHint => 'Подключается, только если сервер иначе недоступен, и отключается дома.';

  @override
  String get vpnAutomaticValue => 'Автоматически';

  @override
  String get vpnByHandHint =>
      'Без сервера Proxmox вы подключаетесь вручную. Тогда все соединения приложения идут через VPN.';

  @override
  String get vpnChoose => 'Какое подключение?';

  @override
  String get vpnConnect => 'Подключить';

  @override
  String get vpnConsentNote =>
      'Android один раз спросит, можно ли GATGET Node создать VPN-подключение. Оно нужно только для связи с вашими серверами.';

  @override
  String get vpnDeleteBody =>
      'Профиль и ключи будут удалены с устройства. Подключение в роутере останется; удалите его и там, если оно больше не нужно.';

  @override
  String vpnDeleteTitle(String name) {
    return 'Удалить $name?';
  }

  @override
  String get vpnDenied =>
      'Android не разрешил VPN. Если у другого приложения включён «Постоянный VPN», сначала выключите его в настройках VPN.';

  @override
  String get vpnDisconnect => 'Отключить';

  @override
  String get vpnDns => 'DNS-серверы';

  @override
  String get vpnEditTitle => 'Изменить профиль VPN';

  @override
  String get vpnEmptyText =>
      'Добавьте подключение WireGuard вашего роутера. Если сервер недоступен напрямую, GATGET Node подключится сам.';

  @override
  String get vpnEmptyTitle => 'Домашняя сеть в дороге';

  @override
  String get vpnEndpoint => 'VPN-сервер';

  @override
  String get vpnEndpointField => 'Адрес и порт';

  @override
  String get vpnErAddress => 'Адрес устройства отсутствует или неверен.';

  @override
  String get vpnErAllowedIps => 'Введите сети, например 192.168.178.0/24.';

  @override
  String get vpnErCameraDenied =>
      'GATGET Node не может использовать камеру. Разрешите это в настройках приложения или импортируйте файл.';

  @override
  String get vpnErDamaged => 'Архив повреждён.';

  @override
  String get vpnErDns => 'DNS-сервер указан неверно.';

  @override
  String get vpnErDuplicate => 'Один и тот же открытый ключ указан дважды.';

  @override
  String get vpnErEmpty => 'В архиве нет конфигурации WireGuard.';

  @override
  String get vpnErEndpoint => 'Введите адрес с портом, например home.example.net:51820.';

  @override
  String vpnErLine(String message, int line) {
    return '$message (строка $line)';
  }

  @override
  String get vpnErNoCamera => 'На устройстве нет доступной камеры.';

  @override
  String get vpnErNoPeer => 'Не указан VPN-сервер с адресом и сетями.';

  @override
  String get vpnErNotConfig => 'Это не конфигурация WireGuard.';

  @override
  String get vpnErNumber => 'Число вне допустимого диапазона.';

  @override
  String get vpnErOwnKey => 'Ключ VPN-сервера совпадает с ключом устройства. Введите открытый ключ роутера.';

  @override
  String get vpnErPrivateKey => 'Закрытый ключ отсутствует или неверен.';

  @override
  String get vpnErPsk => 'Общий ключ неверен.';

  @override
  String get vpnErPublicKey => 'Открытый ключ отсутствует или неверен.';

  @override
  String get vpnErSyntax => 'Не удалось разобрать строку.';

  @override
  String get vpnErTooLarge => 'Файл слишком большой.';

  @override
  String get vpnErUnreadable => 'Не удалось прочитать файл.';

  @override
  String get vpnErUnsupported => 'Архив зашифрован или неизвестного типа.';

  @override
  String get vpnForServers => 'Для этих серверов';

  @override
  String get vpnForServersHint => 'Каждый сервер использует один профиль VPN.';

  @override
  String get vpnGenerate => 'Создать новый ключ';

  @override
  String get vpnGuide => 'Инструкция для FRITZ!Box';

  @override
  String get vpnGuide1 =>
      'На компьютере откройте fritz.box и проверьте в разделе «Интернет > Аккаунт MyFRITZ!», что FRITZ!Box доступен из интернета.';

  @override
  String get vpnGuide2 => 'Откройте «Интернет > Разрешения > VPN (WireGuard)» и выберите «Добавить подключение».';

  @override
  String get vpnGuide3 => 'Выберите «Подключить одно устройство», введите имя, например «GATGET Node», и подтвердите.';

  @override
  String get vpnGuide4 =>
      'FRITZ!Box покажет QR-код. Отсканируйте его здесь. Используйте это подключение только на этом устройстве.';

  @override
  String get vpnHandshake => 'Последнее рукопожатие';

  @override
  String get vpnHomeOnly => 'Только домашняя сеть';

  @override
  String get vpnHomeOnlyHint => 'Всё остальное идёт мимо VPN. Рекомендуется.';

  @override
  String get vpnHowKeys => 'Ваши ключи хранятся на устройстве в зашифрованном виде.';

  @override
  String get vpnHowOne =>
      'Android допускает только один VPN одновременно. GATGET Node никогда не отключает другой без спроса. Пока он активен, встроенный VPN ждёт.';

  @override
  String get vpnHowOnlyApp => 'Этот VPN использует только GATGET Node. Браузер и другие приложения не затронуты.';

  @override
  String get vpnHowTitle => 'Полезно знать';

  @override
  String vpnIgnored(String names) {
    return 'Здесь не используется: $names';
  }

  @override
  String get vpnImportTitle => 'Настройка VPN';

  @override
  String get vpnKeepSecret => 'Сохранён. Оставьте пустым, чтобы не менять.';

  @override
  String get vpnKeepalive => 'Постоянный keepalive (секунды)';

  @override
  String get vpnListenPort => 'Порт прослушивания';

  @override
  String get vpnMtu => 'MTU';

  @override
  String get vpnName => 'Название';

  @override
  String get vpnNetworks => 'Сети';

  @override
  String get vpnNoServer => 'Сервер не назначен';

  @override
  String get vpnNoServersYet => 'Серверов пока нет. Назначьте VPN при добавлении сервера.';

  @override
  String vpnNotCovered(String address) {
    return '$address не входит в сети этого VPN. Сервер так недоступен.';
  }

  @override
  String get vpnOpenSettings => 'Настройки VPN';

  @override
  String get vpnPeer => 'VPN-сервер (peer)';

  @override
  String get vpnPrAutoOff => 'VPN не подключён';

  @override
  String get vpnPrAutoOffHint => 'Сервер недоступен напрямую, а автоматическое подключение выключено.';

  @override
  String get vpnPrBehind => 'VPN работает, сервер не отвечает';

  @override
  String get vpnPrBehindHint => 'Проверьте, что сервер включён и его адрес входит в сети профиля VPN.';

  @override
  String get vpnPrConfig => 'Профиль VPN неверен';

  @override
  String get vpnPrConfigHint => 'Проверьте настройки WireGuard в профиле.';

  @override
  String get vpnPrConsent => 'Нужно ваше разрешение Android';

  @override
  String get vpnPrConsentHint =>
      'Сейчас GATGET Node нельзя создавать VPN. Android спрашивает снова, если использовалось другое VPN-приложение.';

  @override
  String get vpnPrDisplaced => 'Другой VPN занял соединение';

  @override
  String get vpnPrDns => 'VPN-сервер не найден';

  @override
  String get vpnPrDnsHint => 'Адрес роутера не определяется. Проверьте динамический DNS, например MyFRITZ!.';

  @override
  String get vpnPrForeign => 'Этот адрес занят другим устройством';

  @override
  String get vpnPrForeignHint => 'Ответившее устройство не имеет сертификата вашего сервера. Ему ничего не отправлено.';

  @override
  String get vpnPrHandshake => 'VPN-сервер не отвечает';

  @override
  String get vpnPrHandshakeHint =>
      'Возможно, роутер не в сети или эта сеть блокирует WireGuard. Проверьте также, есть ли ещё подключение в роутере.';

  @override
  String get vpnPrKeys => 'Нет ключей VPN';

  @override
  String get vpnPrKeysHint =>
      'У Android больше нет ключей этого профиля. Импортируйте его снова или введите ключи в профиле.';

  @override
  String get vpnPrOffline => 'Нет сети';

  @override
  String get vpnPrOfflineHint => 'Устройство не в сети. GATGET Node подключится, как только сеть появится.';

  @override
  String get vpnPrOther => 'Активен другой VPN';

  @override
  String get vpnPrOtherHint =>
      'Сервер Proxmox недоступен через это соединение. Отключите другой VPN, чтобы GATGET Node мог подключиться к домашней сети.';

  @override
  String get vpnPrOtherPlainHint =>
      'Сервер Proxmox недоступен через это соединение. Проверьте другой VPN или отключите его.';

  @override
  String get vpnPrPaused => 'VPN отключён';

  @override
  String get vpnPrPausedHint => 'Вы его отключили. Он останется выключенным, пока вы не подключитесь снова.';

  @override
  String get vpnPrService => 'VPN не запустился';

  @override
  String get vpnPrServiceHint => 'Android не запустил службу VPN. Попробуйте ещё раз.';

  @override
  String get vpnPrUnreachable => 'Сервер недоступен';

  @override
  String get vpnPrUnreachableHint => 'Сервер не отвечает в домашней сети. Проверьте, включён ли он.';

  @override
  String get vpnPrivateKey => 'Закрытый ключ';

  @override
  String get vpnProfile => 'Профиль VPN';

  @override
  String get vpnPsk => 'Общий ключ (PSK)';

  @override
  String get vpnPublicKey => 'Открытый ключ';

  @override
  String get vpnPublicKeyHint => 'Введите его в роутере.';

  @override
  String get vpnQrPrompt => 'Наведите камеру на QR-код подключения WireGuard';

  @override
  String get vpnRemoteAccess => 'Удалённый доступ';

  @override
  String get vpnRemoteNone => 'Не настроен';

  @override
  String get vpnRemovePeer => 'Удалить peer';

  @override
  String get vpnRemovePsk => 'Удалить сохранённый ключ';

  @override
  String get vpnReplaceBody =>
      'Android допускает только один VPN одновременно. Если подключиться сейчас, VPN другого приложения отключится для всех приложений.';

  @override
  String get vpnReplaceDo => 'Отключить и подключить';

  @override
  String get vpnReplaceTitle => 'Отключить другой VPN?';

  @override
  String get vpnSaveTest => 'Сохранить и проверить';

  @override
  String get vpnSaved => 'Профиль VPN сохранён';

  @override
  String vpnServerUses(String name) {
    return 'Сейчас использует $name';
  }

  @override
  String get vpnSetUp => 'Настроить удалённый доступ';

  @override
  String get vpnShareKeyNote =>
      'Храните файл и QR-код в безопасности: в них ключ от вашей сети. Не используйте их на втором устройстве.';

  @override
  String get vpnStBlocked => 'Ограничено другим VPN';

  @override
  String get vpnStDirect => 'Подключено напрямую';

  @override
  String get vpnStLocal => 'Подключено локально';

  @override
  String get vpnStOff => 'Не подключено';

  @override
  String get vpnStOther => 'Подключено через имеющийся VPN';

  @override
  String get vpnStReady => 'Готов';

  @override
  String get vpnStStarting => 'VPN подключается';

  @override
  String get vpnStTunnel => 'VPN подключён';

  @override
  String get vpnStUnreachable => 'Недоступен';

  @override
  String vpnStrayDns(String address) {
    return 'DNS-сервер $address не входит в сети этого VPN. Имена могут не находиться.';
  }

  @override
  String get vpnSubtitle => 'Домашняя сеть доступна отовсюду';

  @override
  String vpnSwitches(String name) {
    return 'Переключит на $name';
  }

  @override
  String get vpnTest => 'Проверить подключение';

  @override
  String get vpnTestAtHome =>
      'Дома проверка может не пройти, даже если всё в порядке: некоторые роутеры не отвечают изнутри. Выключите Wi-Fi и проверьте через мобильную сеть.';

  @override
  String get vpnTestOk => 'Всё работает';

  @override
  String vpnTestOkHint(String name) {
    return '$name доступен через VPN и опознан по сертификату.';
  }

  @override
  String get vpnTesting => 'Проверка подключения…';

  @override
  String get vpnThisDevice => 'Это устройство';

  @override
  String get vpnTitle => 'Удалённый доступ и VPN';

  @override
  String get vpnTraffic => 'Получено / отправлено';

  @override
  String get vpnUnsupported => 'Встроенный VPN доступен только на Android.';

  @override
  String get vpnUpHint =>
      'Все соединения приложения идут через VPN, пока вы его не отключите или надолго не покинете приложение.';

  @override
  String vpnViaProfile(String name) {
    return 'Подключиться через $name';
  }

  @override
  String get vpnWay => 'Путь к серверу';

  @override
  String get vpnWayDirect => 'Напрямую';

  @override
  String get vpnWayHint => 'Вне дома сервер доступен через VPN-профиль.';

  @override
  String get vpnWgSettings => 'Настройки WireGuard';

  @override
  String wearout(String value) {
    return 'Износ $value';
  }

  @override
  String get welcomeAlone => 'Начать без Proxmox';

  @override
  String get welcomeAloneHint => 'Proxmox VE можно добавить в любой момент.';

  @override
  String get welcomeFeature1 =>
      'Нагрузка, экземпляры и резервные копии как на ладони – запуск, остановка и консоль в одно касание.';

  @override
  String get welcomeFeature1Title => 'Ваш homelab в кармане';

  @override
  String get welcomeFeature2 =>
      'Прямое HTTPS-подключение с закреплением сертификата. Секреты остаются в защищённом хранилище вашего устройства.';

  @override
  String get welcomeFeature2Title => 'Безопасность в основе';

  @override
  String get welcomeFeature3 => 'Бесплатно и с открытым кодом. Без учётной записи, облака, телеметрии и рекламы.';

  @override
  String get welcomeFeature3Title => 'Свободно и приватно';

  @override
  String get welcomeFiles =>
      'Серверы, NAS, Nextcloud и папки этого телефона в одном месте: редактируйте, копируйте и синхронизируйте.';

  @override
  String get welcomeFilesTitle => 'Все ваши файлы';

  @override
  String get welcomeProxmox => 'Подключить Proxmox VE';

  @override
  String get welcomeSubtitle => 'Proxmox VE, файлы и терминал для домашнего сервера. Открытый исходный код.';

  @override
  String get welcomeTitle => 'Добро пожаловать в GATGET Node';

  @override
  String get win11NeedsUefi => 'Для Windows 11 нужны UEFI и TPM; и то и другое добавляется автоматически.';

  @override
  String get windowsHint =>
      'Для стандартных дисков и сетевых устройств Windows нужны драйверы VirtIO. В настройках Proxmox по умолчанию для Windows вместо них используются эмулируемые устройства.';

  @override
  String get withRam => 'с RAM';

  @override
  String get yes => 'Да';

  @override
  String yesterdayAt(String time) {
    return 'Вчера, $time';
  }

  @override
  String get zfsPool => 'Пул ZFS';
}
