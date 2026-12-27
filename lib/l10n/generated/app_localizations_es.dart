// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get aboutTagline => 'Cliente libre y de código abierto para Proxmox VE';

  @override
  String get accChange => 'Cambiar';

  @override
  String get accConsole => 'Hacerlo tú en la consola de Proxmox';

  @override
  String get accConsoleHint =>
      'Alternativa guiada: allí se inicia la actualización del propio Proxmox y tú respondes a sus preguntas. La app no sigue el resultado.';

  @override
  String accFirstTime(String node) {
    return 'La primera vez, la app pide acceso al nodo $node. Vale para todos sus contenedores.';
  }

  @override
  String get accMatches => 'parece ser este sistema';

  @override
  String get accNewSsh => 'Nueva conexión SSH';

  @override
  String get accNewSshHint => 'La dirección y el nombre ya están rellenados';

  @override
  String get accNoShell =>
      'Has iniciado sesión como root, pero la consola de Proxmox de este nodo no ha abierto ahora un shell utilizable. Inténtalo de nuevo en unos minutos o usa SSH.';

  @override
  String get accNodeHint =>
      'Para instalar actualizaciones, la app necesita permisos de root en este nodo una vez. Eso cubre también todos sus contenedores.';

  @override
  String accNodeRow(String node) {
    return 'Configurar acceso a $node';
  }

  @override
  String accNodeRowHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Una vez, para $count contenedores',
      one: 'Una vez, para 1 contenedor',
    );
    return '$_temp0';
  }

  @override
  String get accOrSsh => 'O de forma permanente por SSH';

  @override
  String accOtherHosts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hosts SSH más',
      one: '1 host SSH más',
    );
    return '$_temp0';
  }

  @override
  String get accRootHint =>
      'Solo se envía a tu servidor Proxmox y no se guarda. Vale hasta que termine la sesión; no hace falta SSH.';

  @override
  String get accRootPassword => 'Contraseña de root@pam';

  @override
  String get accSetUp => 'Configurar acceso';

  @override
  String accTitle(String name) {
    return 'Acceso a $name';
  }

  @override
  String get accVia => 'Acceso';

  @override
  String get accViaAgent => 'Agente invitado de QEMU';

  @override
  String get accViaApi => 'API de Proxmox (solo la lista de actualizaciones)';

  @override
  String accViaHost(String name, String address) {
    return 'SSH: $name ($address)';
  }

  @override
  String get accViaRoot => 'Sesión root de Proxmox, sin SSH';

  @override
  String get accViaSsh => 'SSH';

  @override
  String get accVmHint =>
      'Elige la conexión SSH a esta VM. Antes de usarla, la app compara sus direcciones de red (MAC) con la configuración de la VM.';

  @override
  String get accessHint => 'Define una contraseña de root, una clave SSH o ambas.';

  @override
  String actionDone(String action, String name) {
    return '$name: acción “$action” completada';
  }

  @override
  String actionFailed(String action) {
    return 'Error en la acción “$action”';
  }

  @override
  String get actionReboot => 'Reiniciar';

  @override
  String get actionResume => 'Reanudar';

  @override
  String get actionShutdown => 'Apagar';

  @override
  String get actionStart => 'Iniciar';

  @override
  String get actionStop => 'Detener a la fuerza';

  @override
  String get actionStopHint => 'Como desenchufar el equipo – los datos no guardados pueden perderse.';

  @override
  String get actionSuspend => 'Pausar';

  @override
  String get actions => 'Acciones';

  @override
  String activeServer(String name) {
    return 'Activo: $name';
  }

  @override
  String get add => 'Añadir';

  @override
  String get addCommandTitle => 'Guardar comando';

  @override
  String get addDemoServer => 'Añadir servidor demo';

  @override
  String get addDemoServerHint => 'Homelab simulado con datos de ejemplo';

  @override
  String get addFavorite => 'Añadir a favoritos';

  @override
  String get addGib => 'Añadir';

  @override
  String get addInterface => 'Añadir interfaz';

  @override
  String get addServer => 'Añadir servidor';

  @override
  String get addServerIntro =>
      'Conéctate directamente a tu servidor Proxmox VE. Sin nube y sin cuenta – tus datos se quedan entre este dispositivo y tu servidor.';

  @override
  String get addressHelper => 'Dirección IP o nombre de host, con puerto opcional (8006 por defecto)';

  @override
  String get addressInsecure => 'No se admite HTTP sin cifrar. Proxmox siempre usa HTTPS.';

  @override
  String get addressInvalid => 'Dirección no válida';

  @override
  String get addressLabel => 'Dirección del servidor';

  @override
  String get addressRequired => 'Introduce la dirección del servidor';

  @override
  String get addresses => 'Direcciones IP';

  @override
  String get addressesNoAgent =>
      'No consta ninguna dirección. Instala y activa el agente invitado de QEMU para ver las direcciones de la VM.';

  @override
  String get addressesNone => 'No consta ninguna dirección IP';

  @override
  String get addressesStopped => 'Inicia la instancia para ver sus direcciones';

  @override
  String alertBackupFailed(String name) {
    return 'Falló la copia de seguridad de $name';
  }

  @override
  String alertBackupJobFailed(String node) {
    return 'Falló el trabajo de copia en $node';
  }

  @override
  String alertBackupOverdue(String name) {
    return 'La copia de seguridad de $name está atrasada';
  }

  @override
  String get alertConnection => 'Servidor inaccesible';

  @override
  String alertDiskFailed(String disk) {
    return '$disk: la comprobación SMART falló';
  }

  @override
  String alertDiskTemperature(String disk) {
    return '$disk: temperatura alta';
  }

  @override
  String alertDiskWear(String disk, int used) {
    return '$disk: consumido el $used % de la vida útil prevista';
  }

  @override
  String alertNodeOffline(String node) {
    return 'El nodo $node está sin conexión';
  }

  @override
  String get alertNodeOfflineHint => 'No se puede acceder a sus instancias a través de este clúster';

  @override
  String alertStorageFull(String storage, String percent) {
    return '$storage: $percent ocupado';
  }

  @override
  String alertZfs(String pool, String health) {
    return 'Estado del pool ZFS $pool: $health';
  }

  @override
  String get alertsCollapse => 'Ocultar alertas';

  @override
  String alertsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count avisos', one: '1 aviso');
    return '$_temp0';
  }

  @override
  String alertsCritical(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count alertas', one: '1 alerta');
    return '$_temp0';
  }

  @override
  String get alertsExpand => 'Mostrar alertas';

  @override
  String alertsSummaryCritical(int count) {
    return 'Críticas: $count';
  }

  @override
  String alertsSummaryInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count avisos', one: '1 aviso');
    return '$_temp0';
  }

  @override
  String alertsSummaryWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count advertencias',
      one: '1 advertencia',
    );
    return '$_temp0';
  }

  @override
  String allocated(String size) {
    return '$size asignados';
  }

  @override
  String get alreadyDownloaded => 'Ya está en este almacenamiento';

  @override
  String andMore(int count) {
    return '… y $count más';
  }

  @override
  String get appLockHint => 'Huella, rostro o PIN del dispositivo al abrir la app';

  @override
  String get appLockTitle => 'Bloqueo de la app';

  @override
  String get appLockUnsupported => 'Este dispositivo no tiene configurado ningún bloqueo de pantalla.';

  @override
  String get architecture => 'Arquitectura';

  @override
  String archiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count copias',
      one: '1 copia',
      zero: 'sin copias',
    );
    return '$_temp0';
  }

  @override
  String get archiveDelete => 'Eliminar copia';

  @override
  String get archiveDeleteBody => 'La copia se elimina definitivamente. Después no se podrá restaurar.';

  @override
  String get archiveDeleteHint => 'Elimina esta copia definitivamente.';

  @override
  String get archiveDeleteProtected => 'Las copias protegidas no se pueden eliminar. Quita primero la protección.';

  @override
  String archiveDeleteTitle(String name) {
    return '¿Eliminar la copia de $name?';
  }

  @override
  String get archiveDeleted => 'Copia eliminada';

  @override
  String get archiveEncrypted => 'cifrada';

  @override
  String get archiveProtect => 'Proteger';

  @override
  String get archiveProtectHint => 'Las reglas de retención y las limpiezas nunca la eliminan.';

  @override
  String get archiveProtected => 'Protegida';

  @override
  String get archiveProtectedDone => 'Copia protegida';

  @override
  String get archiveUnprotect => 'Quitar protección';

  @override
  String get archiveUnprotectBody =>
      'Sin protección, la próxima ejecución de copias o una limpieza puede eliminar esta copia según las reglas de retención.';

  @override
  String get archiveUnprotectHint => 'Después, las reglas de retención podrán eliminarla.';

  @override
  String get archiveUnprotectedDone => 'Protección quitada';

  @override
  String archivesSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count copias', one: '1 copia');
    return '$_temp0 · $size';
  }

  @override
  String get authApiToken => 'Token de API';

  @override
  String get authMethodLabel => 'Iniciar sesión con';

  @override
  String get authPassword => 'Contraseña';

  @override
  String get back => 'Atrás';

  @override
  String backupAllExcept(String ids) {
    return 'Todas excepto $ids';
  }

  @override
  String get backupAllGuests => 'Todas las instancias';

  @override
  String get backupAllNodes => 'Todos los nodos';

  @override
  String get backupComment => 'Comentario';

  @override
  String get backupCoverageUnknown => 'trabajo asignado desconocido';

  @override
  String backupDone(String name) {
    return 'Copia de seguridad de $name completada';
  }

  @override
  String get backupExcludeHint => 'Excluir (opcional):';

  @override
  String get backupHealthFailed => 'Fallida';

  @override
  String get backupHealthNoArchive => 'Sin copia';

  @override
  String get backupHealthNotCovered => 'Sin programar';

  @override
  String get backupHealthOk => 'Al día';

  @override
  String get backupHealthOverdue => 'Atrasada';

  @override
  String get backupHint => 'Modo de instantánea con compresión zstd. La instancia sigue en ejecución.';

  @override
  String get backupIncludeHint => 'Hacer copia de estas instancias:';

  @override
  String get backupIncompleteNote =>
      'No se pudieron leer algunos datos de las copias (faltan permisos o un almacenamiento no está disponible). Esas partes se muestran como desconocidas – no como ausentes.';

  @override
  String backupJobDisable(String id) {
    return 'Desactivar $id';
  }

  @override
  String get backupJobDisabled => 'desactivado';

  @override
  String backupJobDisabledDone(String id) {
    return '$id desactivado';
  }

  @override
  String get backupJobEdit => 'Editar trabajo';

  @override
  String backupJobEnable(String id) {
    return 'Activar $id';
  }

  @override
  String backupJobEnabled(String id) {
    return '$id activado';
  }

  @override
  String get backupJobNew => 'Nuevo trabajo';

  @override
  String get backupJobOptions => 'Opciones';

  @override
  String get backupJobSaved => 'Trabajo de copia guardado';

  @override
  String backupJobStartedOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copia iniciada en $count nodos',
      one: 'Copia iniciada en 1 nodo',
    );
    return '$_temp0 – síguela en la lista de tareas.';
  }

  @override
  String get backupJobs => 'Trabajos de copia';

  @override
  String get backupJobsUnreadable =>
      'No se pudieron leer los trabajos de copia. Para leerlos se necesita Sys.Audit en /.';

  @override
  String get backupLastRun => 'Última ejecución';

  @override
  String backupLastTaskFailed(String when) {
    return 'última copia fallida: $when';
  }

  @override
  String backupLatestArchive(String when, String storage) {
    return 'Última: $when en $storage';
  }

  @override
  String get backupModeSnapshot => 'Instantánea';

  @override
  String get backupModeStop => 'Detener';

  @override
  String get backupModeSuspend => 'Suspender';

  @override
  String get backupNextRun => 'Próxima ejecución';

  @override
  String backupNextRuns(String times) {
    return 'Próximas: $times';
  }

  @override
  String get backupNoArchiveFound => 'No se encontró ninguna copia';

  @override
  String get backupNoJobs => 'Aún no hay trabajos de copia. Sin ellos, Proxmox no hace ninguna copia automáticamente.';

  @override
  String get backupNoProblems => 'No se encontraron problemas con las copias.';

  @override
  String get backupNoStorage => 'En este nodo no hay ningún almacenamiento disponible para copias de seguridad.';

  @override
  String get backupNoTargets => 'No se encontró ningún almacenamiento para copias de seguridad.';

  @override
  String backupOnNode(String node) {
    return 'solo en $node';
  }

  @override
  String get backupPickAtLeastOne => 'Elige al menos una instancia.';

  @override
  String get backupPickGuest => '¿De qué instancia quieres hacer la copia?';

  @override
  String backupPool(String pool) {
    return 'Pool $pool';
  }

  @override
  String get backupPoolName => 'Nombre del pool';

  @override
  String get backupProblemsOnly => 'Problemas';

  @override
  String get backupRecentRuns => 'Tareas de copia recientes';

  @override
  String backupRunNodes(String nodes) {
    return 'Nodos: $nodes';
  }

  @override
  String get backupRunNow => 'Ejecutar ahora';

  @override
  String get backupRunNowBody => 'Inicia el trabajo una vez con los ajustes guardados. La programación no cambia.';

  @override
  String backupRunNowTitle(String name) {
    return '¿Ejecutar “$name” ahora?';
  }

  @override
  String get backupScheduleCustom => 'Programación (formato de Proxmox)';

  @override
  String get backupScheduleHelp => 'p. ej. 03:00 · mon..fri 22:30 · sat,sun 04:00';

  @override
  String get backupScheduleLabel => 'Programación';

  @override
  String get backupSchedulePreviewUnavailable =>
      'Esta programación no tiene vista previa – Proxmox la comprueba al guardar.';

  @override
  String backupScheduleZone(String zone) {
    return 'Proxmox la aplica en la zona horaria del servidor ($zone); las horas de arriba se muestran en la hora de tu dispositivo.';
  }

  @override
  String get backupSelectAll => 'Todas';

  @override
  String get backupSelectInclude => 'Elegidas';

  @override
  String get backupSelectPool => 'Pool';

  @override
  String get backupSelection => 'Instancias';

  @override
  String get backupStatusExplained =>
      '“Al día” significa que existe una copia reciente. Que se pueda restaurar solo está confirmado en las copias que Proxmox Backup Server ha verificado. Los fallos solo se asignan a una instancia cuando la tarea es exclusivamente suya.';

  @override
  String get backupTabArchives => 'Copias';

  @override
  String get backupTabGuests => 'Instancias';

  @override
  String get backupTabJobs => 'Trabajos';

  @override
  String get backupTarget => 'Almacenamiento de destino';

  @override
  String get backupTargets => 'Destinos de copia';

  @override
  String get backupTimezone => 'Zona horaria';

  @override
  String backupTitle(String name) {
    return 'Hacer copia de $name';
  }

  @override
  String get backups => 'Copias de seguridad';

  @override
  String balloonAboveMemory(int balloon) {
    return 'La memoria mínima (ballooning, $balloon MiB) es mayor que el nuevo tamaño de memoria. Redúcela primero en la interfaz web.';
  }

  @override
  String get bootCdFirst => 'Primero CD/ISO';

  @override
  String get bootCdFirstHint => 'Arranca siempre desde la ISO; cámbialo después de instalar';

  @override
  String get bootDiskFirst => 'Primero disco';

  @override
  String get bootDiskFirstHint => 'Arranca el instalador solo mientras el disco está vacío';

  @override
  String get bootOrder => 'Orden de arranque';

  @override
  String bridge(String bridge) {
    return 'Puente $bridge';
  }

  @override
  String get bridgeLabel => 'Puente';

  @override
  String get browserVpnAnyway => 'Abrir el navegador igualmente';

  @override
  String get browserVpnBody =>
      'La VPN es solo de GATGET Node. El navegador llega al servidor únicamente en casa o por otra VPN. La consola de la app sí funciona aquí.';

  @override
  String get browserVpnConsole => 'Abrir consola en la app';

  @override
  String get browserVpnTitle => 'El navegador no puede usar esta VPN';

  @override
  String get cancel => 'Cancelar';

  @override
  String certChangedBody(String host) {
    return 'El certificado de $host es distinto de aquel en el que confiaste antes. Esto ocurre tras renovar un certificado – o durante un ataque. Continúa solo si fuiste tú quien cambió el certificado.';
  }

  @override
  String get certChangedTitle => 'El certificado ha cambiado';

  @override
  String get certCompareHint =>
      'Compara la huella con la que muestra la interfaz web de Proxmox: Nodo → Sistema → Certificados.';

  @override
  String get certExpired => 'Caducado';

  @override
  String get certFingerprint => 'Huella SHA-256';

  @override
  String get certIssuer => 'Emisor';

  @override
  String get certReviewAction => 'Revisar certificado';

  @override
  String certReviewBody(String host) {
    return '$host usa un certificado que no está firmado por una autoridad conocida. Es normal en Proxmox, que crea un certificado autofirmado durante la instalación.';
  }

  @override
  String get certReviewTitle => '¿Confiar en este certificado?';

  @override
  String get certSelfSigned => 'Autofirmado';

  @override
  String get certSubject => 'Emitido para';

  @override
  String get certTrust => 'Confiar y conectar';

  @override
  String get certTrustNew => 'Confiar en el nuevo certificado';

  @override
  String get certType => 'Tipo';

  @override
  String certUnconfirmedBody(String host) {
    return '$host ya está guardado, pero nadie ha confirmado aún este certificado y ninguna autoridad conocida lo ha firmado. Si el servidor tenía hasta ahora un certificado de confianza, alguien podría estar interceptando la conexión. Compara la huella antes de continuar.';
  }

  @override
  String get certValidUntil => 'Válido hasta';

  @override
  String get certificatePinned => 'Fijado – solo se acepta exactamente este certificado:';

  @override
  String get certificateSystemTrusted =>
      'Usa un certificado en el que confía el sistema (p. ej. Let’s Encrypt). No hay nada fijado.';

  @override
  String get certificatesEmpty => 'Aún no has añadido ningún servidor';

  @override
  String get certificatesIntro =>
      'Se confía en los certificados autofirmados en el primer uso y después quedan fijados. Si más adelante un servidor presenta otro certificado, GATGET Node rechaza la conexión y te pregunta.';

  @override
  String get certificatesSubtitle => 'Certificados de servidor de confianza';

  @override
  String get certificatesTitle => 'Certificados';

  @override
  String get checksum => 'Suma de verificación';

  @override
  String get checksumHint =>
      'Proxmox verifica el archivo tras la descarga y lo elimina si la suma de verificación no coincide.';

  @override
  String get checksumOptional => 'Suma de verificación (recomendada)';

  @override
  String get chooseTemplate => 'Elige una plantilla';

  @override
  String get clear => 'Borrar';

  @override
  String get clearFilters => 'Quitar filtros';

  @override
  String get clone => 'Clonar';

  @override
  String cloneDone(String name, int vmid) {
    return '$name ($vmid): clon creado';
  }

  @override
  String get cloneHint => 'Crear un clon completo';

  @override
  String get cloneMode => 'Tipo de clon';

  @override
  String cloneOf(String name) {
    return 'Clonar $name';
  }

  @override
  String get cloneRunningHint =>
      'La instancia está en ejecución. Los contenedores solo se pueden clonar en ejecución si su almacenamiento admite instantáneas.';

  @override
  String get cloneTemplateHint => 'Crear una instancia a partir de esta plantilla';

  @override
  String cloneTitle(String name, int vmid) {
    return 'Clonar $name como $vmid';
  }

  @override
  String get close => 'Cerrar';

  @override
  String get commandInserted => 'Insertado. Pulsa Enter para ejecutarlo.';

  @override
  String get commandLabel => 'Etiqueta';

  @override
  String get commandNoSecrets =>
      'Una sola línea. No guardes aquí contraseñas ni tokens; los comandos guardados no se cifran.';

  @override
  String get commandText => 'Comando';

  @override
  String get configSaved => 'Configuración guardada';

  @override
  String get configSavedRunning => 'Guardado. Es posible que algunos cambios no se apliquen hasta reiniciar.';

  @override
  String get configuration => 'Configuración';

  @override
  String get configurationHint => 'CPU, memoria, discos, red';

  @override
  String get confirm => 'Confirmar';

  @override
  String confirmActionTitle(String action, String name) {
    return '¿$action $name?';
  }

  @override
  String get confirmShutdownBody =>
      'Se pide al sistema invitado que se apague de forma ordenada. Sus servicios dejarán de estar disponibles.';

  @override
  String get confirmStopBody =>
      'La instancia se apaga de inmediato, como si la desenchufaras. Los datos no guardados pueden perderse.';

  @override
  String get confirmSuspendBody =>
      'La VM se pausa y conserva su memoria. Los servicios no estarán disponibles hasta que se reanude.';

  @override
  String confirmTarget(String server, String node) {
    return 'Servidor: $server · Nodo: $node';
  }

  @override
  String get connect => 'Conectar';

  @override
  String get console => 'Consola';

  @override
  String containerCreated(String name) {
    return 'Contenedor $name creado';
  }

  @override
  String get containerTemplate => 'Plantilla CT';

  @override
  String get copied => 'Copiado';

  @override
  String copiedValue(String value) {
    return 'Copiado: $value';
  }

  @override
  String get copy => 'Copiar';

  @override
  String get cores => 'Núcleos de CPU';

  @override
  String coresCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count núcleos', one: '1 núcleo');
    return '$_temp0';
  }

  @override
  String get cpu => 'CPU';

  @override
  String get cpuAndMemory => 'CPU y memoria';

  @override
  String get cpuLastHour => 'CPU · última hora';

  @override
  String get create => 'Crear';

  @override
  String get createBackup => 'Hacer copia ahora';

  @override
  String createContainerTitle(int vmid, String name) {
    return 'Crear CT $vmid ($name)';
  }

  @override
  String get createInstance => 'Crear';

  @override
  String get createTaskHint =>
      'Proxmox realiza la creación como una tarea. Puedes seguir su progreso y su registro; nada se da por terminado hasta que Proxmox lo confirma.';

  @override
  String createVmTitle(int vmid, String name) {
    return 'Crear VM $vmid ($name)';
  }

  @override
  String get created => 'Fecha de creación';

  @override
  String get credentialsIdentityChanged =>
      'La dirección, el puerto, el usuario o el método de inicio de sesión han cambiado: vuelve a introducir las credenciales. Las credenciales guardadas solo se usan para el destino para el que se introdujeron.';

  @override
  String get ctAccessBody =>
      'Con la conexión SSH a un host de Proxmox puedes administrar los archivos de sus contenedores sin configurar SSH en cada uno. Con lectura y escritura.';

  @override
  String get ctAccessSafe =>
      'No se instala ni se cambia nada en los contenedores y no se abre ningún puerto. La app permanece dentro del contenedor que has abierto.';

  @override
  String get ctAccessTitle => 'Archivos de contenedores a través de Proxmox';

  @override
  String get ctConsole => 'Consola del contenedor';

  @override
  String get ctErrChanged => 'Este es otro contenedor';

  @override
  String get ctErrChangedHint => 'El que tiene este número no se parece al que abriste antes. No se abrió nada.';

  @override
  String get ctErrFailed => 'No se pudo abrir el contenedor';

  @override
  String get ctErrFailedHint =>
      'El host no indica el motivo. Inténtalo de nuevo; quizá la consola del contenedor muestre más.';

  @override
  String get ctErrNoServer => 'Falta el acceso a archivos en el contenedor';

  @override
  String get ctErrNoServerHint =>
      'El programa necesario (sftp-server) no está instalado allí. Forma parte de OpenSSH, por ejemplo en el paquete openssh-sftp-server de Debian, Ubuntu y Alpine. No hace falta que se ejecute ningún servicio SSH. La app no instala nada por su cuenta.';

  @override
  String get ctErrNotHere => 'El contenedor no está en este host';

  @override
  String get ctErrNotHereHint => 'Quizá se haya movido a otro nodo o se haya eliminado. No se abrió nada.';

  @override
  String get ctErrStopped => 'El contenedor no está en marcha';

  @override
  String get ctGone => 'Este contenedor ya no aparece en el servidor.';

  @override
  String get ctLookAgain => 'Buscar de nuevo';

  @override
  String get ctNoConfig => 'No se pudo comprobar el contenedor';

  @override
  String get ctNoMarks =>
      'Nada distingue este contenedor de otros. No se abre para que no ocurra nada en el equivocado.';

  @override
  String ctNoNodeBody(String node, String name) {
    return 'Para abrir los archivos de $name a través de Proxmox, la app necesita una conexión SSH con su host $node.';
  }

  @override
  String ctNoNodeTitle(String node) {
    return 'Falta SSH a $node';
  }

  @override
  String get ctOff => 'Desactivado';

  @override
  String get ctOffHint =>
      'Si se desactiva, los contenedores solo se abren con sus propias conexiones SSH. Nada cambia en ellos.';

  @override
  String ctOffer(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contenedores se podrían abrir a través de Proxmox',
      one: '1 contenedor se podría abrir a través de Proxmox',
    );
    return '$_temp0';
  }

  @override
  String get ctOn => 'Activado';

  @override
  String get ctOpenVia => 'Abrir archivos a través de Proxmox';

  @override
  String get ctOwnSsh => 'Usar su propio SSH';

  @override
  String ctReplaced(int vmid) {
    return 'CT $vmid es un contenedor distinto al de la última vez. Su historial y sus favoritos empiezan de nuevo.';
  }

  @override
  String get ctRiskBackup =>
      'La papelera y las versiones anteriores ayudan con muchos descuidos, pero no sustituyen una copia de seguridad.';

  @override
  String get ctRiskLoss => 'Lo que borres o sobrescribas puede perderse para siempre.';

  @override
  String get ctRiskOutage => 'Los cambios erróneos pueden dañar servicios o impedir que un contenedor arranque.';

  @override
  String get ctRiskRoot => 'Trabajas como root: el contenedor no te impide nada, ni siquiera con archivos del sistema.';

  @override
  String get ctRiskTitle => 'Lo que debes saber';

  @override
  String get ctStoppedBody =>
      'Los archivos de un contenedor solo se pueden abrir mientras está en marcha. La app no lo inicia por su cuenta.';

  @override
  String ctStoppedTitle(String name) {
    return '$name está detenido';
  }

  @override
  String get ctToContainer => 'Ir al contenedor';

  @override
  String get ctTurnOff => 'Desactivar';

  @override
  String get ctTurnOn => 'Activar';

  @override
  String get ctUnderstood => 'Lo entiendo y soy responsable de mis cambios';

  @override
  String get ctVia => 'A través de Proxmox';

  @override
  String ctViaHint(String node) {
    return 'Por la conexión SSH con $node, sin iniciar sesión en el contenedor';
  }

  @override
  String get ctWeakBody =>
      'No tiene tarjeta de red por la que la app pueda reconocerlo. Si más adelante otro contenedor recibe su número, puede que la app no lo note.';

  @override
  String ctWeakTitle(String name) {
    return '¿Es este el contenedor correcto: $name?';
  }

  @override
  String ctWhere(int vmid, String node) {
    return 'CT $vmid en $node';
  }

  @override
  String get dashAllHidden => 'Todas las tarjetas están ocultas.';

  @override
  String get dashCustomize => 'Personalizar el resumen';

  @override
  String get dashCustomizeHint =>
      'Arrastra las tarjetas al orden que quieras y oculta lo que no necesites. En el propio resumen, mantén pulsada una tarjeta para moverla. Los avisos de problemas siempre quedan arriba.';

  @override
  String get dashReset => 'Restaurar el diseño predeterminado';

  @override
  String dashShowCard(String card) {
    return 'Mostrar $card';
  }

  @override
  String dataAsOf(String time) {
    return 'últimos datos: $time';
  }

  @override
  String dateAt(String date, String time) {
    return '$date, $time';
  }

  @override
  String get decrease => 'Reducir';

  @override
  String get delete => 'Eliminar';

  @override
  String get deleteCommandTitle => '¿Eliminar este comando?';

  @override
  String get deleteGuest => 'Eliminar';

  @override
  String get deleteGuestBackupsKept => 'Las copias de seguridad existentes se conservan.';

  @override
  String get deleteGuestBody => 'Esta acción no se puede deshacer.';

  @override
  String get deleteGuestDisks =>
      'Se eliminan todos los discos de esta instancia, incluidos los que no están referenciados.';

  @override
  String get deleteGuestHint => 'Elimina la instancia y sus discos';

  @override
  String get deleteGuestJobs => 'Se quita de los trabajos de copia, la replicación y HA.';

  @override
  String deleteGuestTitle(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String get deleteNeedsStop => 'Solo se pueden eliminar instancias detenidas. Apaga primero la instancia.';

  @override
  String get deleteNeedsStopShort => 'Detén primero la instancia';

  @override
  String get deletePermanently => 'Eliminar definitivamente';

  @override
  String get deleteServerBody =>
      'La conexión y sus credenciales guardadas se eliminan de este dispositivo. En el servidor no cambia nada.';

  @override
  String deleteServerTitle(String name) {
    return '¿Quitar $name?';
  }

  @override
  String get deleteSnapshot => 'Eliminar instantánea';

  @override
  String get deleteSnapshotBody => 'Ya no podrás volver a este estado.';

  @override
  String get deleteSnapshotHint => 'El estado actual no se ve afectado';

  @override
  String deleteSnapshotTitle(String snapshot) {
    return '¿Eliminar la instantánea $snapshot?';
  }

  @override
  String get demoBadge => 'Demo';

  @override
  String get demoServerSubtitle => 'Demo · homelab simulado';

  @override
  String get descriptionOptional => 'Descripción (opcional)';

  @override
  String get dgAgain => 'Comprobar de nuevo';

  @override
  String get dgAllGood => 'Todo funciona: la conexión, el inicio de sesión y el acceso a los archivos.';

  @override
  String get dgCancelled => 'Sin iniciar sesión';

  @override
  String get dgCancelledHint => 'Sin la contraseña, la comprobación termina aquí. Hasta este punto todo funciona.';

  @override
  String get dgDisabled => 'El servicio SSH está desactivado: no está en marcha ni arranca con el sistema.';

  @override
  String get dgFailed => 'Fallido';

  @override
  String get dgInside => 'Mirar dentro del sistema';

  @override
  String get dgInsideFailed => 'No se pudo mirar dentro.';

  @override
  String get dgInsideNoChange => 'La app solo ha mirado y no ha cambiado nada.';

  @override
  String get dgInsideNothing =>
      'SSH está en marcha allí y nada en su configuración lo impide. Puede deberse a la red, a un cortafuegos o a los datos de acceso.';

  @override
  String dgInsideTitle(String name) {
    return 'Visto en $name';
  }

  @override
  String get dgInsideUnknown => 'Hay un servidor SSH. No se pudo saber si está en marcha.';

  @override
  String get dgNoKeys => 'El servidor no ofrece el inicio de sesión con clave';

  @override
  String get dgNoKeysHint =>
      'Solo indica otras formas, como una contraseña. Algunos servidores piden varios pasos seguidos.';

  @override
  String get dgNoPasswords => 'El servidor no ofrece el inicio de sesión con contraseña';

  @override
  String get dgNoPasswordsHint =>
      'Solo indica otras formas, como una clave privada. Algunos servidores piden varios pasos seguidos.';

  @override
  String get dgNoSftp => 'El acceso a archivos por SFTP no está configurado en el servidor SSH.';

  @override
  String get dgNotInstalled => 'No hay ningún servidor SSH instalado.';

  @override
  String get dgNotRunning => 'El servicio SSH no está en marcha.';

  @override
  String get dgOk => 'Correcto';

  @override
  String dgOtherAddress(String name) {
    return '$name tiene otra dirección';
  }

  @override
  String dgOtherAddressHint(String saved, String found) {
    return 'Esta conexión lleva a $saved, pero Proxmox indica $found para el sistema. Puede que la dirección haya cambiado. Tras el cambio vuelves a confirmar la clave del host.';
  }

  @override
  String dgOtherPort(String ports, int port) {
    return 'SSH está configurado allí en el puerto $ports. La conexión usa el puerto $port.';
  }

  @override
  String get dgRefused => 'El servidor rechaza el inicio de sesión';

  @override
  String get dgRefusedKey => 'Acepta claves, pero no esta para este usuario.';

  @override
  String get dgRefusedPassword => 'Acepta contraseñas, pero no este usuario con esta contraseña.';

  @override
  String get dgRefusedRoot =>
      'Muchos sistemas solo permiten entrar a root con una clave. El servidor no dice si es el caso aquí.';

  @override
  String get dgRootKeysOnly => 'root solo puede iniciar sesión con una clave, no con contraseña.';

  @override
  String get dgRootNever => 'root no puede iniciar sesión por SSH.';

  @override
  String get dgStepFiles => 'Acceso a archivos (SFTP)';

  @override
  String get dgStepGreeting => 'SSH responde';

  @override
  String get dgStepName => 'Dirección encontrada';

  @override
  String dgStepPort(int port) {
    return 'Puerto $port accesible';
  }

  @override
  String dgStepSignIn(String user) {
    return 'Inicio de sesión como $user';
  }

  @override
  String get dgTitle => 'Comprobar la conexión SSH';

  @override
  String dgUseAddress(String address) {
    return 'Usar $address';
  }

  @override
  String get dgViaHint => 'No necesita SSH en el contenedor.';

  @override
  String get diagnosticsClear => 'Vaciar registro';

  @override
  String get diagnosticsClearConfirm => '¿Eliminar todas las entradas de diagnóstico de este dispositivo?';

  @override
  String get diagnosticsCleared => 'Registro vaciado';

  @override
  String get diagnosticsCopied => 'Informe copiado al portapapeles';

  @override
  String get diagnosticsCopy => 'Copiar informe';

  @override
  String get diagnosticsEmpty => 'Aún no hay entradas.';

  @override
  String diagnosticsErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errores',
      one: '1 error',
      zero: 'sin errores',
    );
    return '$_temp0';
  }

  @override
  String diagnosticsEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count entradas', one: '1 entrada');
    return '$_temp0';
  }

  @override
  String get diagnosticsIntro =>
      'La app lleva un pequeño registro de eventos de conexión, red y terminal y de errores, solo en este dispositivo. No se envía nada automáticamente: tú decides si compartes el informe.';

  @override
  String get diagnosticsPreview => 'Entradas más recientes';

  @override
  String get diagnosticsPrivacy =>
      'Se depura antes de guardarse: sin contraseñas, tokens, direcciones ni nombres de servidores, nodos o invitados, y sin entrada ni salida del terminal.';

  @override
  String get diagnosticsReportSubject => 'Diagnóstico de GATGET Node';

  @override
  String get diagnosticsShare => 'Compartir informe';

  @override
  String get diagnosticsSubtitle => 'Registro local de errores para informar de fallos';

  @override
  String get diagnosticsTitle => 'Diagnóstico';

  @override
  String get disabled => 'Desactivado';

  @override
  String get disk => 'Disco';

  @override
  String get diskCapacity => 'Capacidad';

  @override
  String get diskDevice => 'Dispositivo';

  @override
  String diskResized(String disk) {
    return '$disk ampliado';
  }

  @override
  String get diskSerial => 'Número de serie';

  @override
  String get diskSize => 'Tamaño del disco (GiB)';

  @override
  String get diskTemperature => 'Temperatura';

  @override
  String get diskUnknown => 'Desconocido';

  @override
  String get diskUsedAs => 'Uso';

  @override
  String get diskWear => 'Desgaste';

  @override
  String get disks => 'Discos';

  @override
  String get dkActionBusy => 'Ya se está cambiando algo en este sistema. Espera a que termine.';

  @override
  String get dkActionFailed => 'Docker no pudo hacerlo';

  @override
  String get dkActionUnknown => 'Sin respuesta';

  @override
  String get dkActionUnknownHint =>
      'No está claro si la acción se realizó. La lista mostrará el estado actual en cuanto el sistema responda. No se envía nada de nuevo.';

  @override
  String dkActionsFor(String name) {
    return 'Acciones para $name';
  }

  @override
  String get dkAllCurrent => 'Las imágenes están actualizadas';

  @override
  String get dkAnonymous => 'Sin nombre';

  @override
  String get dkAreaHint => 'Contenedores y proyectos de Compose';

  @override
  String get dkAreaNone => 'Aún no se conoce ningún sistema con Docker';

  @override
  String get dkAskAuth => 'El registro exige iniciar sesión o la imagen ya no existe allí';

  @override
  String get dkAskLimit => 'El registro limita las consultas. Inténtalo más tarde.';

  @override
  String get dkAskMissing => 'El registro ya no ofrece esta etiqueta';

  @override
  String get dkAskNetwork => 'El registro no respondió';

  @override
  String get dkAskSkipped => 'Sin comprobar: habría tardado demasiado. Vuelve a comprobar.';

  @override
  String get dkAskTool => 'Para comprobarlo, el sistema necesita curl o docker buildx';

  @override
  String get dkAsking => 'Consultando los registros …';

  @override
  String get dkBlockAutoRemove =>
      'Este contenedor se borra solo al detenerse (--rm). No se puede conservar para volver atrás.';

  @override
  String get dkBlockCompose => 'Este contenedor pertenece a un proyecto de Compose. Actualiza el proyecto.';

  @override
  String get dkBlockConfig => 'Docker Compose no puede leer los archivos de este proyecto. Revísalos en el sistema.';

  @override
  String get dkBlockFilesDiffer =>
      'Los contenedores de este proyecto se iniciaron con archivos de Compose distintos. Inícialo una vez con los mismos archivos.';

  @override
  String get dkBlockFilesMissing =>
      'Los archivos de Compose no están donde se inició el proyecto. Puede que los guarde una herramienta de gestión; en ese caso, actualiza el proyecto allí.';

  @override
  String get dkBlockGone => 'Este contenedor o proyecto ya no existe.';

  @override
  String get dkBlockKept =>
      'Aún se conserva la versión anterior a la última actualización. Si todo funciona, elimínala primero.';

  @override
  String get dkBlockLeftover =>
      'Un cambio anterior se interrumpió, por ejemplo por un corte de luz, y dejó un segundo contenedor: su nombre termina en .gatget-new o .gatget-swap, o empieza con 12 caracteres y _ (Compose). Revísalo primero en el sistema y elimínalo.';

  @override
  String get dkBlockManaged => 'Otro programa gestiona este contenedor. Actualízalo allí.';

  @override
  String get dkBlockName => 'La aplicación no admite el nombre de este contenedor o servicio.';

  @override
  String get dkBlockNetwork =>
      'Este contenedor comparte su red o sus procesos con otros. Sustituirlo solo podría desconectarlos.';

  @override
  String get dkBlockNoCompose => 'Docker Compose falta en este sistema o es demasiado antiguo.';

  @override
  String get dkBlockNoCurl => 'Para esto el sistema necesita curl. La aplicación no instala nada por su cuenta.';

  @override
  String get dkBlockNoPrevious => 'No hay ninguna versión anterior a la que volver.';

  @override
  String get dkBlockNothing => 'Todo está actualizado.';

  @override
  String get dkBlockPreview =>
      'Compose no puede indicar de antemano qué cambiaría esta actualización. Actualiza este proyecto directamente en el sistema.';

  @override
  String get dkBlockResources =>
      'Una red o un volumen de este proyecto está definido en los archivos de Compose de otra forma que al iniciarlo. Compose lo eliminaría y lo crearía de nuevo. Revísalo primero en el sistema.';

  @override
  String get dkBlockSameImage =>
      'Varios servicios usan la misma imagen, pero no en la misma versión. Volver atrás también daría a los demás una más antigua.';

  @override
  String get dkBlockServiceGone =>
      'Un servicio en ejecución ya no figura en los archivos de Compose. Resuélvelo primero en el sistema.';

  @override
  String get dkBlockSideEffects =>
      'La actualización también iniciaría o sustituiría contenedores que ahora no están en marcha. Revisa primero este proyecto en el sistema.';

  @override
  String get dkBlockStopped =>
      'No está en ejecución. Inícialo primero para que la aplicación sepa si la nueva versión funciona.';

  @override
  String get dkBlockUntrusted =>
      'La aplicación no puede asegurar de dónde proceden los archivos de Compose de este proyecto: un contenedor podría haberlos cambiado. No los ejecuta.';

  @override
  String get dkBlockVolumes => 'Este contenedor usa un volumen sin nombre que no se puede trasladar con seguridad.';

  @override
  String get dkCheckUpdates => 'Buscar actualizaciones de imágenes';

  @override
  String get dkContainerId => 'ID del contenedor';

  @override
  String get dkContainers => 'Contenedores';

  @override
  String dkContainersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count contenedores', one: '1 contenedor');
    return '$_temp0';
  }

  @override
  String get dkCpuLimit => 'Límite de CPU';

  @override
  String get dkDenied => 'La cuenta utilizada no puede acceder a Docker en este sistema. Hace falta root.';

  @override
  String get dkDown => 'Docker está instalado, pero su servicio no responde.';

  @override
  String get dkEmpty => 'No hay contenedores';

  @override
  String dkExited(int code) {
    return 'Terminó con el error $code';
  }

  @override
  String get dkFailDaemon => 'Docker no respondió. No se cambió nada.';

  @override
  String get dkFailPull => 'No se pudo descargar la nueva imagen. Los contenedores siguen sin cambios.';

  @override
  String get dkFailRecreate =>
      'Docker no pudo sustituir un contenedor. La salida muestra el motivo. Comprueba qué contenedores están en marcha.';

  @override
  String get dkFailUndone => 'El contenedor nuevo no arrancó. El anterior vuelve a estar en uso.';

  @override
  String get dkFailUnhealthy =>
      'Los contenedores se sustituyeron, pero al menos uno no funciona bien. Mira sus registros o vuelve a la versión anterior.';

  @override
  String get dkFiles => 'Archivos de Compose';

  @override
  String get dkImageId => 'ID de la imagen';

  @override
  String dkImageUpdates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actualizaciones de imagen',
      one: '1 actualización de imagen',
    );
    return '$_temp0';
  }

  @override
  String get dkImages => 'Imágenes';

  @override
  String get dkImgLocal => 'Creada o cargada en este sistema';

  @override
  String get dkImgPinned => 'Fijada a una imagen exacta';

  @override
  String get dkImgPulled => 'Ya se descargó una imagen más nueva';

  @override
  String get dkInternal => 'Solo interna';

  @override
  String get dkJobGoBackHint => 'Mira los registros o vuelve a la versión anterior';

  @override
  String get dkJobPlanChanged => 'Algo cambió entretanto';

  @override
  String get dkJobPlanChangedHint =>
      'Las imágenes, los contenedores o los archivos de Compose ya no son los que confirmaste. Los contenedores en marcha no se tocaron. Empieza de nuevo para ver el estado actual.';

  @override
  String get dkJobRestoreFailed => 'No se pudo volver atrás';

  @override
  String get dkJobRestored => 'La versión anterior vuelve a estar en marcha';

  @override
  String get dkJobRestoredHint => 'La versión que dejaste se conserva por si quieres volver a ella.';

  @override
  String get dkJobRestoring => 'Volviendo a la versión anterior';

  @override
  String get dkJobStillStarting =>
      'Una comprobación de estado no había terminado al acabar la espera. Vuelve a mirar en unos minutos.';

  @override
  String get dkJobUpdated => 'Contenedores actualizados';

  @override
  String get dkJobUpdatedHint => 'Los contenedores nuevos están en marcha. La versión anterior se conserva.';

  @override
  String get dkKept => 'Versión anterior';

  @override
  String get dkKeptHint => 'Conservada y detenida, de antes de la última actualización';

  @override
  String get dkKeptImage => 'conservada para volver atrás';

  @override
  String get dkLoading => 'Consultando Docker …';

  @override
  String get dkLogs => 'Registros';

  @override
  String get dkLogsEmpty => 'Este contenedor no ha escrito nada';

  @override
  String get dkLogsFollow => 'Seguir';

  @override
  String get dkLogsMore => 'Mostrar más';

  @override
  String dkLook(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Buscar Docker en $count sistemas',
      one: 'Buscar Docker en 1 sistema',
    );
    return '$_temp0';
  }

  @override
  String get dkLookHint =>
      'Mira en los sistemas a los que aún no se ha preguntado por Docker. No se instala ni cambia nada.';

  @override
  String dkManaged(String name) {
    return 'Gestionado por $name';
  }

  @override
  String get dkMemoryLimit => 'Límite de memoria';

  @override
  String get dkMounts => 'Datos';

  @override
  String get dkNetworks => 'Redes';

  @override
  String get dkNeverStarted => 'Nunca iniciado';

  @override
  String get dkNoCli => 'Docker funciona aquí, pero falta el comando «docker». La aplicación lo necesita.';

  @override
  String get dkNone => 'No hay Docker en este sistema. La aplicación no lo instala.';

  @override
  String get dkNotAsked => 'Actualizaciones de imágenes sin comprobar';

  @override
  String dkNoteAlso(String names) {
    return 'Compose también sustituye o reinicia: $names';
  }

  @override
  String get dkNoteData => 'Los volúmenes y los datos no se tocan. No se borra nada.';

  @override
  String get dkNoteDowntime => 'Estos contenedores se sustituyen y no estarán disponibles durante un momento.';

  @override
  String dkNoteDrift(String names) {
    return 'Cambiado en los archivos de Compose desde el último inicio y se aplicará también: $names';
  }

  @override
  String get dkNoteKeepContainer => 'El contenedor actual se conserva detenido para que puedas volver atrás.';

  @override
  String get dkNoteKeepImage => 'Las imágenes actuales se conservan para que puedas volver atrás.';

  @override
  String get dkNoteRelease =>
      'La aplicación no puede saber si una versión nueva exige pasos manuales. En caso de duda, lee antes sus notas de versión.';

  @override
  String get dkNoteRestoreData =>
      'Los datos no vuelven atrás. Si la versión nueva convirtió su base de datos, puede que la anterior no arranque. Entonces hace falta una copia de seguridad.';

  @override
  String get dkNoteRestoreSwap => 'La versión en marcha ahora se conserva por si quieres volver a ella.';

  @override
  String dkNoteSpace(String free) {
    return 'Solo quedan $free libres donde Docker guarda sus imágenes';
  }

  @override
  String get dkNothingDeleted => 'La aplicación nunca borra imágenes, volúmenes ni redes';

  @override
  String get dkNothingHere => 'No hay nada aquí';

  @override
  String get dkPhaseReplacing => 'Sustituyendo contenedores';

  @override
  String get dkPlanLoading => 'Comprobando qué cambiaría …';

  @override
  String get dkPodman => 'Aquí responde Podman en lugar de Docker. La aplicación no lo gestiona.';

  @override
  String get dkPortInside => 'Solo entre contenedores';

  @override
  String get dkPortLocal => 'Solo en el propio sistema';

  @override
  String get dkPortPublic => 'Accesible desde la red';

  @override
  String get dkPorts => 'Puertos';

  @override
  String get dkPrivileged => 'Este contenedor tiene plenos derechos sobre el sistema.';

  @override
  String dkProblems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count con problemas',
      one: '1 con un problema',
    );
    return '$_temp0';
  }

  @override
  String get dkProject => 'Proyecto de Compose';

  @override
  String get dkProjectAsWhole => 'Un proyecto de Compose se actualiza completo.';

  @override
  String get dkReadOnly => 'solo lectura';

  @override
  String get dkRemoveKept => 'Eliminar';

  @override
  String get dkRemoveKeptHint =>
      'Ya no podrás volver a ella desde aquí. Su imagen y sus volúmenes permanecen en el sistema.';

  @override
  String get dkRemoveKeptTitle => '¿Eliminar la versión anterior?';

  @override
  String get dkRestart => 'Reiniciar';

  @override
  String get dkRestartHint => 'No estará disponible durante un momento.';

  @override
  String get dkRestartPolicy => 'Política de reinicio';

  @override
  String dkRestartTitle(String name) {
    return '¿Reiniciar $name?';
  }

  @override
  String get dkRestarting => 'Se reinicia una y otra vez';

  @override
  String get dkRestarts => 'Reinicios automáticos';

  @override
  String get dkRestore => 'Versión anterior …';

  @override
  String get dkRestoreNow => 'Volver ahora';

  @override
  String dkRestoreTitle(String name) {
    return '¿Volver a la versión anterior de $name?';
  }

  @override
  String get dkRootless => 'Docker se ejecuta aquí sin root, para un solo usuario. La app no lo administra.';

  @override
  String dkRunningOf(int running, int total) {
    return '$running de $total en ejecución';
  }

  @override
  String get dkSingle => 'Contenedores independientes';

  @override
  String get dkSocket => 'Este contenedor puede controlar Docker y, con ello, todo el sistema.';

  @override
  String get dkStartedAt => 'Iniciado';

  @override
  String get dkStarting => 'Iniciando';

  @override
  String get dkStop => 'Detener';

  @override
  String get dkStopHint => 'Quedará detenido hasta que lo inicies de nuevo. Los datos se conservan.';

  @override
  String dkStopTitle(String name) {
    return '¿Detener $name?';
  }

  @override
  String get dkStoppedAt => 'Detenido';

  @override
  String dkSystems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sistemas con Docker',
      one: '1 sistema con Docker',
    );
    return '$_temp0';
  }

  @override
  String get dkUnavailable => 'Docker no está disponible';

  @override
  String dkUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count no se pudieron comprobar',
      one: '1 no se pudo comprobar',
    );
    return '$_temp0';
  }

  @override
  String get dkUnhealthy => 'Con fallos';

  @override
  String get dkUnused => 'Sin usar';

  @override
  String get dkUpdate => 'Actualizar …';

  @override
  String get dkUpdateAvailable => 'Actualización disponible';

  @override
  String dkUpdateNamed(String name) {
    return 'Actualizar $name …';
  }

  @override
  String get dkUpdateNow => 'Actualizar ahora';

  @override
  String get dkUpdateShort => 'Nueva';

  @override
  String dkUpdateTitle(String name) {
    return '¿Actualizar $name?';
  }

  @override
  String get dkVolumes => 'Volúmenes';

  @override
  String get download => 'Descargar';

  @override
  String downloadDone(String file) {
    return 'Descargado: $file';
  }

  @override
  String get downloadHint => 'El nodo descarga el archivo directamente en un almacenamiento';

  @override
  String get downloadIso => 'Descargar ISO';

  @override
  String get downloadSecurityHint =>
      'Solo se usa HTTPS con verificación del certificado. Toma las URL y las sumas de verificación del sitio oficial del proveedor.';

  @override
  String get downloadTemplates => 'Descargar plantillas';

  @override
  String get downloadTitle => 'Descargar ISO / plantilla';

  @override
  String get downloadUrl => 'URL HTTPS';

  @override
  String downloadingFile(String file) {
    return 'Descargar $file';
  }

  @override
  String durationDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(days, locale: localeName, other: '$days días', one: '1 día');
    return '$_temp0';
  }

  @override
  String durationDaysHours(int days, int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días $hours h',
      one: '1 día $hours h',
    );
    return '$_temp0';
  }

  @override
  String durationHours(int hours) {
    return '$hours h';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get edit => 'Editar';

  @override
  String get editCommandTitle => 'Editar comando';

  @override
  String get editConfiguration => 'Editar configuración';

  @override
  String get editServer => 'Editar servidor';

  @override
  String get enabled => 'Activado';

  @override
  String get errorApiTitle => 'Proxmox informó de un error';

  @override
  String get errorAuthHint => 'Comprueba el nombre de usuario, el token o la contraseña y los permisos del usuario.';

  @override
  String get errorAuthTitle => 'Error al iniciar sesión';

  @override
  String get errorCertificateChangedHint =>
      'El servidor presenta un certificado distinto del fijado. Si lo renovaste, revisa el nuevo certificado y confía en él.';

  @override
  String get errorCertificateChangedTitle => 'El certificado ha cambiado';

  @override
  String get errorCertificateHint =>
      'El certificado del servidor aún no es de confianza. Revisa su huella para continuar.';

  @override
  String get errorCertificateTitle => 'Certificado no confiable';

  @override
  String get errorConnectionHint =>
      'Comprueba la dirección y si este dispositivo está en la misma red o VPN que el servidor.';

  @override
  String get errorConnectionTitle => 'Servidor inaccesible';

  @override
  String get errorMissingSecretHint =>
      'Las credenciales guardadas no están en este dispositivo. Edita el servidor y vuelve a introducirlas.';

  @override
  String get errorMissingSecretTitle => 'Faltan las credenciales';

  @override
  String get errorPermissionHint =>
      'El usuario o el token no tiene los permisos de Proxmox necesarios para esta acción.';

  @override
  String get errorPermissionTitle => 'Permiso denegado';

  @override
  String get errorProtocolHint => 'El servidor envió una respuesta inesperada. ¿Es un servidor Proxmox VE?';

  @override
  String get errorProtocolTitle => 'Respuesta inesperada';

  @override
  String get errorTimeoutTitle => 'Se agotó el tiempo de conexión';

  @override
  String get errorUnknownTitle => 'Algo salió mal';

  @override
  String get favoriteMissing => 'No se encuentra en este servidor';

  @override
  String get favorites => 'Favoritos';

  @override
  String get favoritesEmpty => 'Marca instancias con la estrella para verlas aquí.';

  @override
  String get fileName => 'Nombre del archivo';

  @override
  String get filterAll => 'Todas';

  @override
  String get filterRunning => 'Activas';

  @override
  String get filterStopped => 'Detenidas';

  @override
  String get firewall => 'Firewall';

  @override
  String get firewallHint => 'Aplicar las reglas del firewall de Proxmox a esta interfaz';

  @override
  String get firmware => 'Firmware';

  @override
  String get fmAccessChange => 'Cambiar conexión SSH';

  @override
  String fmAccessChanged(String name) {
    return '$name ha cambiado desde que se eligió esta conexión. Puede ser otro sistema con el mismo número o nombre.';
  }

  @override
  String get fmAccessDemo => 'La demo no tiene conexión SSH para este sistema';

  @override
  String get fmAccessHint =>
      'Elige la conexión SSH que lleva a este sistema. La app comprueba que sea así. Ves y cambias solo lo que puede el usuario que inicia sesión.';

  @override
  String get fmAccessNone => 'Elegir o configurar una conexión SSH';

  @override
  String fmAccessUnprovenBody(String address, String name) {
    return 'La conexión funciona, pero con este usuario la app no puede saber qué equipo es. Si $address no es $name, luego cambiarías archivos en el sistema equivocado.';
  }

  @override
  String get fmAccessUnprovenDo => 'Sí, usarla';

  @override
  String fmAccessUnprovenTitle(String name) {
    return '¿Lleva esto a $name?';
  }

  @override
  String fmActionsFor(String name) {
    return 'Acciones para $name';
  }

  @override
  String get fmAdd => 'Subir o crear';

  @override
  String get fmArchiveDamaged => 'El archivo comprimido está dañado';

  @override
  String get fmArchiveDamagedHint =>
      'El contenido no coincide con las sumas de verificación o la estructura. No se descomprimió nada.';

  @override
  String get fmArchiveDuplicate => 'aparece dos veces';

  @override
  String fmArchiveHolds(String files, String size) {
    return '$files, $size descomprimidos';
  }

  @override
  String get fmArchiveHostile => 'El archivo comprimido parece peligroso';

  @override
  String get fmArchiveHostileHint => 'Está hecho para crecer hasta un tamaño enorme. La app no lo descomprime.';

  @override
  String get fmArchiveIncompleteHint => 'Falta el final. No se descomprimió nada.';

  @override
  String fmArchiveLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entradas se omitirán por ser inseguras o no compatibles',
      one: '$count entrada se omitirá por ser insegura o no compatible',
    );
    return '$_temp0';
  }

  @override
  String get fmArchiveReading => 'Leyendo el archivo comprimido …';

  @override
  String get fmArchiveUnsafeLink => 'enlace hacia fuera';

  @override
  String get fmArchiveUnsafePath => 'lleva fuera de la carpeta';

  @override
  String get fmArchiveUnsupported => 'cifrado o método desconocido';

  @override
  String get fmAscending => 'Ascendente';

  @override
  String get fmBroken => 'falta el destino';

  @override
  String fmCancelTransfer(String name) {
    return 'Cancelar $name';
  }

  @override
  String get fmCancelled => 'Cancelado';

  @override
  String get fmChangedBody =>
      'Alguien o algo cambió este archivo después de que lo abrieras. Sobrescribir reemplaza esos cambios; la versión del sistema se conserva como copia. Cargarlo descarta tus cambios.';

  @override
  String get fmChangedDeleted =>
      'Este archivo ya no existe en el sistema. Guardar lo crea de nuevo. Entonces solo su propietario podrá abrirlo.';

  @override
  String get fmChangedLoad => 'Cargar de nuevo';

  @override
  String get fmChangedOutside => 'Este archivo cambió en el sistema mientras estaba abierto aquí.';

  @override
  String get fmChangedOverwrite => 'Guardar igualmente';

  @override
  String get fmClearTransfers => 'Quitar terminadas';

  @override
  String fmClipCopy(String host, String what) {
    return 'Copiar $what de $host';
  }

  @override
  String fmClipMove(String host, String what) {
    return 'Mover $what en $host';
  }

  @override
  String get fmClipWhere => 'Abre la carpeta de destino, en cualquier sistema.';

  @override
  String fmCloseTab(String name) {
    return 'Cerrar la pestaña $name';
  }

  @override
  String get fmCompareTitle => 'De esta versión a tu texto';

  @override
  String get fmCompress => 'Comprimir';

  @override
  String get fmCompressDo => 'Comprimir';

  @override
  String get fmCompressHint =>
      'Solo el usuario conectado puede abrir el archivo comprimido, contenga lo que contenga. El contenido pasa por este teléfono.';

  @override
  String get fmCompressTarHint => 'conserva permisos y enlaces de Linux';

  @override
  String get fmCompressZipHint => 'se abre en todas partes, también en Windows';

  @override
  String get fmConfigFiles => 'Archivos de configuración';

  @override
  String get fmConflictFolderHint => 'Las carpetas nunca se combinan ni se sobrescriben.';

  @override
  String get fmConflictHint =>
      'Sobrescribir escribe definitivamente el nuevo contenido en los archivos existentes. Su propietario, permisos y listas de acceso se mantienen.';

  @override
  String fmConflictLargeHint(int mib) {
    return 'La app no sobrescribe archivos de más de $mib MiB: un corte podría dejar uno a medias. Conserva ambos o elimina antes el antiguo.';
  }

  @override
  String get fmConflictMoveHint => 'Mover nunca reemplaza nada. Conserva ambos o elimina antes lo que ya existe.';

  @override
  String fmConflictTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ya existen $count nombres',
      one: 'Ya existe $count nombre',
    );
    return '$_temp0';
  }

  @override
  String get fmCopyAccessBody =>
      'La app no puede saber si un original está protegido por una lista de acceso (ACL). Con los mismos permisos, más usuarios podrían leer la copia que el original.';

  @override
  String get fmCopyAccessPrivate => 'Solo el propietario';

  @override
  String get fmCopyAccessSame => 'Mismos permisos que el original';

  @override
  String get fmCopyAccessTitle => '¿Quién puede abrir las copias?';

  @override
  String get fmCopyHere => 'Copiar aquí';

  @override
  String fmCopyHereTo(String host) {
    return 'Copiar a $host';
  }

  @override
  String get fmCopyPath => 'Copiar ruta';

  @override
  String get fmCopyTo => 'Copiar a …';

  @override
  String get fmCounting => 'Revisando el contenido …';

  @override
  String get fmCriticalAdd => '¿Ponerlo en una carpeta del sistema?';

  @override
  String get fmCriticalBody =>
      'El sistema o el inicio de sesión dependen de esto. Un error puede detener servicios, dejarte fuera o impedir el arranque.';

  @override
  String get fmCriticalDelete => 'El sistema o el inicio de sesión dependen de esto.';

  @override
  String fmCriticalSave(String name) {
    return '¿Guardar el archivo del sistema $name?';
  }

  @override
  String get fmCrossFrom => 'Desde';

  @override
  String get fmCrossHint =>
      'Todo pasa cifrado por este teléfono, sin guardarse en él. Consume datos de bajada y de subida. No se conservan propietarios, listas de acceso ni permisos especiales.';

  @override
  String get fmCrossMoveHint =>
      'El original se conserva. La app no mueve entre sistemas; puedes borrarlo después de revisar la copia.';

  @override
  String get fmCrossPrivate => 'Solo el usuario conectado puede abrirlos';

  @override
  String get fmCrossPrivateHint =>
      'Si no, las copias reciben los permisos de los originales, sin conocer sus listas de acceso.';

  @override
  String get fmCrossTitle => 'Copiar a otro sistema';

  @override
  String get fmCrossTo => 'Hacia';

  @override
  String get fmCrossVerify => 'Releer y comparar';

  @override
  String get fmCrossVerifyHint =>
      'Demuestra que cada archivo llegó sin cambios. Usa aproximadamente el doble de datos.';

  @override
  String get fmDeleteBody => 'No se puede deshacer.';

  @override
  String fmDeleteFolderBody(String files, String folders) {
    return 'Esto borra $files en $folders definitivamente. No se puede deshacer.';
  }

  @override
  String fmDeleteMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Eliminar $count elementos?',
      one: '¿Eliminar $count elemento?',
    );
    return '$_temp0';
  }

  @override
  String fmDeleteSize(String size) {
    return 'Tamaño: $size';
  }

  @override
  String fmDeleteTitle(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String fmDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos eliminados',
      one: '$count elemento eliminado',
    );
    return '$_temp0';
  }

  @override
  String get fmDeleting => 'Eliminando …';

  @override
  String get fmDescending => 'Descendente';

  @override
  String get fmDiscard => 'Descartar';

  @override
  String fmDone(String size) {
    return 'Listo, $size';
  }

  @override
  String get fmDownload => 'Descargar';

  @override
  String get fmEmpty => 'Esta carpeta está vacía';

  @override
  String get fmEnter => 'Abrir';

  @override
  String fmEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count elementos', one: '$count elemento');
    return '$_temp0';
  }

  @override
  String get fmErrAttributes => 'No se pueden conservar propietario o permisos';

  @override
  String get fmErrAttributesCopied => 'Se ha copiado todo, pero algunas carpetas solo las puede abrir su propietario.';

  @override
  String get fmErrAttributesHint => 'El usuario conectado no puede establecerlos. No se cambió nada.';

  @override
  String get fmErrChanged => 'Cambiado entretanto';

  @override
  String fmErrChangedHint(String path) {
    return '$path ya no es lo que viste. No se cambió nada más.';
  }

  @override
  String get fmErrCrossDevice => 'En otro sistema de archivos';

  @override
  String get fmErrCrossDeviceHint => 'No se puede mover allí directamente.';

  @override
  String get fmErrDevice => 'El teléfono no puede abrirlo';

  @override
  String get fmErrDeviceFull => 'Sin espacio en el teléfono';

  @override
  String get fmErrDeviceHint => 'Elige otro lugar o archivo.';

  @override
  String get fmErrExists => 'Ya existe';

  @override
  String fmErrExistsHint(String name) {
    return '$name ya existe allí. No se sobrescribió nada.';
  }

  @override
  String get fmErrFailed => 'El servidor lo rechazó';

  @override
  String get fmErrIncomplete => 'Transferencia incompleta';

  @override
  String get fmErrIncompleteHint => 'Lo recibido no coincide con el original. El destino no se reemplazó.';

  @override
  String get fmErrIntoItself => 'Una carpeta no cabe en sí misma';

  @override
  String get fmErrLost => 'Conexión perdida';

  @override
  String get fmErrLostHint =>
      'No es seguro que el último cambio se aplicara. Vuelve a mirar la carpeta antes de repetirlo.';

  @override
  String get fmErrMount => 'Aquí hay algo montado';

  @override
  String fmErrMountHint(String path) {
    return '$path es otro sistema de archivos, quizá un disco o recurso compartido. No se elimina desde aquí.';
  }

  @override
  String get fmErrNoSftp => 'Sin acceso a archivos';

  @override
  String get fmErrNoSftpHint =>
      'El servidor SSH no ofrece SFTP. La app no cambia nada de eso; el terminal sigue funcionando.';

  @override
  String get fmErrNoSpace => 'Sin espacio';

  @override
  String get fmErrNoSpaceHint => 'El sistema de archivos del servidor está lleno.';

  @override
  String get fmErrNotFound => 'Ya no existe';

  @override
  String fmErrNotFoundHint(String path) {
    return '$path no existe.';
  }

  @override
  String get fmErrPermission => 'Sin permiso';

  @override
  String fmErrPermissionHint(String path) {
    return 'El usuario conectado no puede hacer esto con $path.';
  }

  @override
  String get fmErrProtected => 'Parte del sistema';

  @override
  String fmErrProtectedHint(String path) {
    return 'Sin $path el sistema no funcionaría. La app no lo elimina ni lo mueve.';
  }

  @override
  String get fmErrReadOnly => 'Sistema de archivos de solo lectura';

  @override
  String get fmErrTooMany => 'Demasiado grande para esto';

  @override
  String fmErrTooManyHint(int count) {
    return 'La app gestiona como máximo $count elementos a la vez. Usa el terminal para esto.';
  }

  @override
  String get fmErrUnsafe => 'No se puede sobrescribir con seguridad';

  @override
  String get fmErrUnsupported => 'No es posible con esto';

  @override
  String get fmExecute => 'Ejecutar';

  @override
  String get fmExternal => 'Otros servidores SSH';

  @override
  String get fmExtract => 'Descomprimir';

  @override
  String get fmExtractFolder => 'Nombre de la carpeta nueva';

  @override
  String get fmExtractHint =>
      'Siempre se descomprime en una carpeta nueva y nunca se sobrescribe nada. El contenido pasa por este teléfono, porque SFTP no puede descomprimir en el servidor.';

  @override
  String get fmExtractInto => 'Carpeta de destino';

  @override
  String get fmExtractKeep => 'Permisos del archivo comprimido';

  @override
  String get fmExtractKeepHint =>
      'Si no, solo el usuario conectado puede abrir los archivos. Los demás nunca pueden escribir.';

  @override
  String fmFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count archivos', one: '$count archivo');
    return '$_temp0';
  }

  @override
  String fmFilesOf(String name) {
    return 'Archivos de $name';
  }

  @override
  String get fmFind => 'Buscar';

  @override
  String get fmFindSpace => '¿Qué ocupa el espacio?';

  @override
  String fmFirst(String name) {
    return '$name a continuación';
  }

  @override
  String fmFolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count carpetas', one: '$count carpeta');
    return '$_temp0';
  }

  @override
  String get fmForeverHint => 'Libera espacio. No se puede deshacer.';

  @override
  String fmFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count resultados dentro de esta carpeta',
      one: '$count resultado dentro de esta carpeta',
    );
    return '$_temp0';
  }

  @override
  String fmFoundMany(int count) {
    return 'Los primeros $count resultados. Escribe más para acotar.';
  }

  @override
  String fmFree(String free, String size) {
    return '$free de $size libres';
  }

  @override
  String get fmGoTo => 'Ir a ruta';

  @override
  String get fmGroup => 'Grupo';

  @override
  String get fmGroupAclHint =>
      'Si esta entrada tiene una lista de acceso (ACL), los permisos del grupo también valen para los usuarios y grupos que contiene.';

  @override
  String get fmHidden => 'Archivos ocultos';

  @override
  String get fmHiddenHint => 'Nombres que empiezan por punto, también las copias de esta app';

  @override
  String get fmHomeFolder => 'Carpeta personal';

  @override
  String get fmHomeSearch => 'Buscar sistemas';

  @override
  String get fmInPlaceDo => 'Escribir directamente';

  @override
  String get fmInPlaceNoBackup =>
      'No puedes crear archivos en esta carpeta, así que no hay copia. Si la conexión se corta al escribir, el archivo puede quedar incompleto.';

  @override
  String get fmInPlaceTitle => '¿Escribir directamente en el archivo?';

  @override
  String fmInterrupted(String amount) {
    return 'Interrumpido en $amount';
  }

  @override
  String get fmKeepBoth => 'Conservar ambos';

  @override
  String get fmKeepEditing => 'Seguir editando';

  @override
  String get fmKindFile => 'Archivo';

  @override
  String get fmKindFolder => 'Carpeta';

  @override
  String get fmKindLink => 'Enlace';

  @override
  String get fmKindSpecial => 'Dispositivo o socket';

  @override
  String get fmLineNumbers => 'Números de línea';

  @override
  String fmLinksOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count enlaces omitidos porque llevan fuera',
      one: '$count enlace omitido porque lleva fuera',
    );
    return '$_temp0';
  }

  @override
  String get fmLogs => 'Ver los registros';

  @override
  String get fmMatchCase => 'Distinguir mayúsculas';

  @override
  String fmMatchOf(int at, int count) {
    return '$at de $count';
  }

  @override
  String get fmModified => 'Modificado';

  @override
  String fmMorePlaces(int count) {
    return 'Más lugares ($count)';
  }

  @override
  String get fmMountsUnknown =>
      'El servidor no indica si dentro hay un disco o recurso montado. En ese caso también se eliminaría su contenido.';

  @override
  String get fmMove => 'Mover';

  @override
  String get fmMoveByCopy =>
      'La app solo puede copiarlo allí, a través del teléfono y consumiendo datos. Las listas de acceso y los atributos especiales no se copian. Por eso el original se queda. Elimínalo tú cuando hayas comprobado la copia.';

  @override
  String get fmMoveByCopyDo => 'Copiar en su lugar';

  @override
  String get fmMoveHere => 'Mover aquí';

  @override
  String get fmMoveTo => 'Mover a …';

  @override
  String get fmMoving => 'Moviendo …';

  @override
  String get fmNameInvalid => 'Este nombre no es posible';

  @override
  String get fmNameTaken => 'Este nombre ya existe aquí';

  @override
  String get fmNewFile => 'Archivo de texto nuevo';

  @override
  String get fmNewFolder => 'Carpeta nueva';

  @override
  String get fmNewTab => 'Nueva pestaña';

  @override
  String get fmNext => 'Siguiente';

  @override
  String get fmNoHost => 'Este host SSH ya no existe.';

  @override
  String get fmNoTransfers => 'Sin transferencias';

  @override
  String get fmNoVersions => 'La app conserva la versión anterior cada vez que guardas. Aún no hay ninguna.';

  @override
  String fmNotSetUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sistemas sin conexión SSH',
      one: '$count sistema sin conexión SSH',
    );
    return '$_temp0';
  }

  @override
  String get fmNotText => 'No es un archivo de texto. Puedes descargarlo.';

  @override
  String get fmNothingFound => 'Nada encontrado';

  @override
  String get fmOnePane => 'Una ventana';

  @override
  String get fmOnlyHidden => 'Aquí solo hay archivos ocultos. Puedes mostrarlos en «Vista».';

  @override
  String get fmOpenFolder => 'Abrir';

  @override
  String get fmOpenInTab => 'Abrir en una pestaña nueva';

  @override
  String get fmOpenText => 'Abrir como texto';

  @override
  String get fmOtherServerOpen => 'Sí, abrir';

  @override
  String fmOtherServerUnproven(String server, String address, String name) {
    return 'La app no está conectada ahora a $server, así que no puede comprobarlo. ¿$address sigue siendo $name? Si no, cambiarías archivos en el sistema equivocado.';
  }

  @override
  String get fmOthers => 'Otros';

  @override
  String fmOverwrite(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sobrescribir $count archivos',
      one: 'Sobrescribir $count archivo',
    );
    return '$_temp0';
  }

  @override
  String fmOverwriteTitle(String name) {
    return '¿Sobrescribir $name?';
  }

  @override
  String get fmOwner => 'Propietario';

  @override
  String get fmOwnerChange => 'Cambiar propietario';

  @override
  String get fmOwnerFolder => 'Solo cambia la carpeta, no su contenido.';

  @override
  String fmOwnerOf(String name) {
    return 'Propietario de $name';
  }

  @override
  String get fmOwnerSpecialBits => 'Un programa con permisos especiales (setuid, capabilities) los pierde.';

  @override
  String get fmOwnerUnknown => 'Ese nombre no existe aquí. También vale un número.';

  @override
  String get fmPartEnd => 'Final del archivo';

  @override
  String fmPartHint(String size) {
    return 'Los archivos de más de $size se muestran por partes y no se pueden editar aquí.';
  }

  @override
  String fmPartOf(String from, String to, String size) {
    return '$from a $to de $size';
  }

  @override
  String get fmPartStart => 'Inicio del archivo';

  @override
  String get fmPath => 'Ruta';

  @override
  String get fmPathInvalid => 'Una ruta empieza por /';

  @override
  String fmPause(String name) {
    return 'Pausar $name';
  }

  @override
  String get fmPauseAll => 'Pausar todo';

  @override
  String fmPaused(String amount) {
    return 'En pausa en $amount';
  }

  @override
  String get fmPermissions => 'Permisos';

  @override
  String get fmPermissionsChange => 'Cambiar permisos';

  @override
  String fmPermissionsOf(String name) {
    return 'Permisos de $name';
  }

  @override
  String get fmPictureFailed => 'Esta imagen no se puede mostrar. Puedes descargarla.';

  @override
  String fmPictureTooLarge(String size) {
    return 'Las imágenes de más de $size no se muestran aquí. Puedes descargarla.';
  }

  @override
  String get fmPin => 'Fijar';

  @override
  String get fmPlaceAdd => 'Añadir carpeta';

  @override
  String get fmPlaceDocker => 'Datos de Docker';

  @override
  String fmPlaceEdit(String name) {
    return 'Editar $name';
  }

  @override
  String get fmPlaceEtc => 'Configuración del sistema';

  @override
  String get fmPlaceLog => 'Registros del sistema';

  @override
  String get fmPlaceMnt => 'Almacenamiento montado';

  @override
  String get fmPlaceName => 'Nombre (opcional)';

  @override
  String get fmPlaceNas => 'Recursos del NAS';

  @override
  String get fmPlaceOpt => 'Software adicional';

  @override
  String get fmPlacePve => 'Configuración de Proxmox';

  @override
  String fmPlaceRemove(String name) {
    return 'Quitar $name';
  }

  @override
  String get fmPlaceRoot => 'Todo el sistema de archivos';

  @override
  String get fmPlaceSrv => 'Datos de servicios';

  @override
  String get fmPlaceUsers => 'Carpetas de usuarios';

  @override
  String get fmPlaceVz => 'Almacenamiento local de Proxmox';

  @override
  String get fmPlaces => 'Acceso rápido';

  @override
  String get fmPlacesEdit => 'Editar acceso rápido';

  @override
  String get fmPlacesHint =>
      'Otras carpetas importantes aparecen aquí cuando la app se haya conectado y las haya encontrado.';

  @override
  String get fmPlacesOn => 'Sistema';

  @override
  String fmPlacesOwn(String host) {
    return 'Tus carpetas en $host';
  }

  @override
  String get fmPlacesOwnEmpty => 'Añade carpetas que usas a menudo. La estrella de una carpeta hace lo mismo.';

  @override
  String get fmPrevious => 'Anterior';

  @override
  String fmProgressOf(int done, int total) {
    return '$done de $total';
  }

  @override
  String get fmRead => 'Leer';

  @override
  String get fmRecent => 'Abiertos recientemente';

  @override
  String get fmRecentClear => 'Borrar historial';

  @override
  String get fmRecentCleared => 'Historial borrado';

  @override
  String get fmRecentEmpty =>
      'Aquí aparecen los archivos de texto que abras. Solo se guardan su ubicación y la hora, solo en este teléfono.';

  @override
  String get fmRecentKeep => 'Recordar archivos abiertos';

  @override
  String get fmRecentOff => 'El historial está desactivado. La app no recuerda qué archivos abres.';

  @override
  String get fmRecentOptions => 'Opciones del historial';

  @override
  String get fmRecentRemove => 'Quitar del historial';

  @override
  String get fmReconnecting => 'Conexión perdida, reintentando …';

  @override
  String get fmRedo => 'Rehacer';

  @override
  String fmRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entradas inseguras omitidas',
      one: '$count entrada insegura omitida',
    );
    return '$_temp0';
  }

  @override
  String get fmRename => 'Cambiar nombre';

  @override
  String fmRenameTitle(String name) {
    return 'Cambiar nombre de $name';
  }

  @override
  String get fmReplace => 'Reemplazar';

  @override
  String get fmReplaceAll => 'Reemplazar todo';

  @override
  String get fmReplaceWith => 'Reemplazar por';

  @override
  String get fmResumeAll => 'Reanudar todo';

  @override
  String fmRetryTransfer(String name) {
    return 'Transferir $name de nuevo';
  }

  @override
  String get fmReview => 'Tus cambios';

  @override
  String fmReviewCount(int added, int removed) {
    return 'Líneas añadidas: $added, quitadas: $removed';
  }

  @override
  String get fmReviewFirst => 'Mostrar cambios antes de guardar';

  @override
  String get fmReviewNone => 'No hay diferencias';

  @override
  String get fmReviewRough => 'Los archivos son demasiado distintos para compararlos línea por línea.';

  @override
  String get fmReviewShow => 'Mostrar cambios';

  @override
  String get fmRootHint => 'Trabajas aquí con permisos de root';

  @override
  String get fmSaveUnknown =>
      'Conexión perdida. No es seguro que el archivo se guardara. Tu texto sigue aquí; guarda de nuevo para comprobarlo.';

  @override
  String get fmSaved => 'Guardado. Se conservó la versión anterior.';

  @override
  String get fmSavedNoBackup => 'Guardado, sin copia';

  @override
  String get fmSearch => 'Buscar';

  @override
  String get fmSearchBelow => 'Buscar también en subcarpetas';

  @override
  String get fmSearchHint => 'Nombre';

  @override
  String get fmSelectAll => 'Seleccionar todo';

  @override
  String fmSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seleccionados',
      one: '$count seleccionado',
    );
    return '$_temp0';
  }

  @override
  String get fmSetUp => 'Configurar';

  @override
  String get fmShowFolder => 'Abrir carpeta';

  @override
  String get fmShowPicture => 'Mostrar imagen';

  @override
  String get fmShowRights => 'Mostrar permisos y propietario';

  @override
  String get fmSkip => 'Omitir';

  @override
  String get fmSkipDenied => 'sin permiso';

  @override
  String get fmSkipMount => 'otro disco';

  @override
  String get fmSkipNetwork => 'recurso de red';

  @override
  String get fmSkipVirtual => 'virtual, no ocupa espacio';

  @override
  String fmSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos especiales omitidos',
      one: '$count archivo especial omitido',
    );
    return '$_temp0';
  }

  @override
  String get fmSourceChanged => 'el original cambió entretanto';

  @override
  String get fmSpace => 'Análisis de espacio';

  @override
  String get fmSpaceCut => 'Demasiadas entradas: solo se contó una parte. Empieza en una subcarpeta.';

  @override
  String get fmSpaceDirect => 'Archivos directamente aquí';

  @override
  String get fmSpaceFolders => 'Carpetas por tamaño';

  @override
  String get fmSpaceLargestFiles => 'Archivos más grandes';

  @override
  String get fmSpaceLargestFolders => 'Carpetas más grandes';

  @override
  String get fmSpaceMountsUnknown =>
      'El servidor no dice qué hay montado. Puede haber recursos u otros discos incluidos.';

  @override
  String get fmSpaceNote =>
      'Se cuentan los tamaños que informa SFTP. Los archivos con huecos, como discos de VM, parecen más grandes de lo que ocupan, y los enlaces duros cuentan cada vez. No se cambia ni se borra nada.';

  @override
  String get fmSpacePartly => 'en parte';

  @override
  String get fmSpaceSkipped => 'No contado';

  @override
  String fmSpaceSoFar(String files, String size) {
    return 'Hasta ahora $files, $size';
  }

  @override
  String get fmSpaceUpTo => 'Un nivel arriba';

  @override
  String fmSpaceUsedBy(String path, String size) {
    return '$size en $path';
  }

  @override
  String get fmSpaceVirtual => 'Esta carpeta es del kernel y no ocupa espacio.';

  @override
  String get fmStateConnected => 'conectado';

  @override
  String get fmStateOff => 'apagado';

  @override
  String fmStorageMounted(String path) {
    return 'Está en el almacenamiento montado $path. Puede que otros sistemas también lo usen.';
  }

  @override
  String fmStorageShared(String path) {
    return 'Está en el almacenamiento de red $path. Cualquier cambio lo ven todos los que lo usan.';
  }

  @override
  String fmSwitchServer(String name) {
    return 'Cambiar a $name';
  }

  @override
  String get fmSwitchServerBody =>
      'Este sistema pertenece a otro servidor Proxmox. Al cambiar se cierran las carpetas abiertas, las transferencias y las sesiones de terminal.';

  @override
  String fmSwitchServerTitle(String name) {
    return '¿Cambiar a $name?';
  }

  @override
  String get fmSystemsUnknown => 'Los sistemas aparecerán aquí cuando la app se haya conectado a este servidor.';

  @override
  String fmTabCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count pestañas', one: '$count pestaña');
    return '$_temp0';
  }

  @override
  String fmTabOf(String folder, String host) {
    return '$folder en $host';
  }

  @override
  String get fmTabs => 'Carpetas abiertas';

  @override
  String get fmTarget => 'Apunta a';

  @override
  String get fmTerminalHere => 'Terminal en esta carpeta';

  @override
  String get fmTerminalHereNot =>
      'El nombre de esta carpeta no es seguro para un comando. Abre el terminal y ve allí a mano.';

  @override
  String fmTerminalOf(String name) {
    return 'Terminal de $name';
  }

  @override
  String fmTimeLeft(String time) {
    return 'quedan $time';
  }

  @override
  String get fmTitle => 'Archivos';

  @override
  String get fmToTrash => 'Mover a la papelera';

  @override
  String get fmToTrashHint => 'Se puede restaurar. Ocupa el mismo espacio hasta que vacíes la papelera.';

  @override
  String fmTooLargeToSave(String size) {
    return 'Aquí solo se editan archivos de hasta $size';
  }

  @override
  String get fmTransfers => 'Transferencias';

  @override
  String fmTransfersDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transferencias terminadas',
      one: '$count transferencia terminada',
    );
    return '$_temp0';
  }

  @override
  String fmTransfersFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count con error',
      one: '$count con error',
    );
    return '$_temp0';
  }

  @override
  String get fmTransfersHint =>
      'Mantén la app abierta durante la transferencia. Lo interrumpido puede seguir después, también tras reiniciar.';

  @override
  String get fmTransfersOk => 'Sin errores';

  @override
  String fmTransfersOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transferencias abiertas',
      one: '$count transferencia abierta',
    );
    return '$_temp0';
  }

  @override
  String get fmTrash => 'Papelera';

  @override
  String fmTrashAbout(String host) {
    return 'Papelera del usuario conectado en $host, compartida con el escritorio si lo hay. Nada se borra por sí solo.';
  }

  @override
  String get fmTrashEmpty => 'La papelera está vacía';

  @override
  String get fmTrashEmptyDo => 'Vaciar papelera';

  @override
  String get fmTrashEmptyTitle => '¿Vaciar la papelera?';

  @override
  String fmTrashFrom(String folder) {
    return 'de $folder';
  }

  @override
  String get fmTrashNoTitle => 'Aquí no es posible la papelera';

  @override
  String get fmTrashNotPrivate =>
      'La app no puede mantener allí una papelera a salvo de otros usuarios del sistema. Solo puedes borrar definitivamente.';

  @override
  String get fmTrashOtherDisk =>
      'Está en un recurso de red o en un sistema de archivos sin papelera propia. Moverlo supondría copiarlo todo. Solo puedes borrar definitivamente.';

  @override
  String get fmTrashPurgeBody => 'Se borra definitivamente y no se puede deshacer.';

  @override
  String get fmTrashRestore => 'Restaurar';

  @override
  String fmTrashRestored(String folder, String name) {
    return '$name vuelve a estar en $folder';
  }

  @override
  String fmTrashStays(int count) {
    return 'Se queda, no se puede eliminar desde aquí: $count';
  }

  @override
  String fmTrashed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entradas movidas a la papelera',
      one: '$count entrada movida a la papelera',
    );
    return '$_temp0';
  }

  @override
  String get fmTwoPanes => 'Dos ventanas';

  @override
  String get fmType => 'Tipo';

  @override
  String get fmUndo => 'Deshacer';

  @override
  String fmUnfit(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n nombres no son posibles allí y se omitieron',
      one: '1 nombre no es posible allí y se omitió',
    );
    return '$_temp0';
  }

  @override
  String get fmUnpin => 'No fijar';

  @override
  String get fmUnreadableName =>
      'La app no puede representar este nombre con exactitud. Por seguridad no cambia nada aquí; usa el terminal.';

  @override
  String get fmUnsaved => 'Sin guardar';

  @override
  String get fmUnsavedBody => 'Tus cambios en este archivo no están guardados.';

  @override
  String get fmUnsavedTitle => '¿Descartar cambios?';

  @override
  String get fmUpload => 'Subir desde el teléfono';

  @override
  String get fmVerified => 'comprobado';

  @override
  String get fmVerifyUploads => 'Releer lo subido';

  @override
  String get fmVerifyUploadsHint => 'Compara lo que llegó con el archivo. Consume los mismos datos otra vez.';

  @override
  String fmVerifying(String amount) {
    return 'Comprobando $amount';
  }

  @override
  String get fmVersionLoad => 'Cargar en el editor';

  @override
  String get fmVersionLoaded => 'Cargada en el editor. Guarda para usarla.';

  @override
  String get fmVersions => 'Versiones anteriores';

  @override
  String get fmVersionsHint =>
      'Están como archivos ocultos junto al original y solo su propietario puede leerlos. La app nunca los elimina por su cuenta.';

  @override
  String fmVersionsOf(String name) {
    return 'Versiones anteriores de $name';
  }

  @override
  String get fmView => 'Vista';

  @override
  String get fmWaiting => 'En espera';

  @override
  String fmWaitingAt(int n) {
    return 'En espera, puesto $n';
  }

  @override
  String get fmWorldWritable => 'Cualquier usuario del sistema podría cambiarlo.';

  @override
  String get fmWrapLines => 'Ajustar líneas largas';

  @override
  String get fmWrite => 'Escribir';

  @override
  String get forget => 'Olvidar';

  @override
  String get forgetCertificateBody => 'En la próxima conexión se te pedirá que revises el certificado de nuevo.';

  @override
  String get forgetCertificateTitle => '¿Olvidar el certificado?';

  @override
  String fragmentation(String value) {
    return 'Fragmentación: $value';
  }

  @override
  String freeOf(String free, String total) {
    return '$free libres de $total';
  }

  @override
  String freeRam(String free) {
    return '$free de RAM libres';
  }

  @override
  String get fromUrlTab => 'Desde URL';

  @override
  String get fullClone => 'Completo';

  @override
  String get fullCloneHint => 'Duplicado independiente de todos los discos; necesita todo el espacio en disco.';

  @override
  String get gatewayOptional => 'Puerta de enlace (opcional)';

  @override
  String get general => 'General';

  @override
  String growDisk(String disk) {
    return 'Ampliar $disk';
  }

  @override
  String get growDiskAction => 'Ampliar disco';

  @override
  String get guestAgent => 'Agente invitado de QEMU';

  @override
  String get guestAgentHint => 'Actívalo si instalas qemu-guest-agent en la VM';

  @override
  String guestDeleted(String name) {
    return 'Se eliminó $name';
  }

  @override
  String get guideHint =>
      'La app solo escribe el comando. Tú lo envías con Enter y respondes a las preguntas que aparezcan.';

  @override
  String get guideInsert => 'Insertar';

  @override
  String get guideNext => 'Paso siguiente';

  @override
  String get guidePrevious => 'Paso anterior';

  @override
  String get hapticsHint => 'Vibraciones cortas en acciones y confirmaciones';

  @override
  String get hapticsTitle => 'Respuesta háptica';

  @override
  String get hardware => 'Hardware';

  @override
  String get healthCritical => 'Crítico';

  @override
  String get healthGood => 'Bien';

  @override
  String get healthUnknown => 'Desconocido';

  @override
  String get healthWarning => 'Advertencia';

  @override
  String get healthy => 'Correcto';

  @override
  String get hidePassword => 'Ocultar';

  @override
  String get historyAverage => 'Promedio';

  @override
  String historyClusterSource(String step) {
    return 'Datos RRD de Proxmox de todos los nodos en línea, en promedios de $step.';
  }

  @override
  String get historyCpu => 'Uso de CPU';

  @override
  String get historyDay => 'Día';

  @override
  String get historyHour => 'Hora';

  @override
  String get historyIn => 'Entrada';

  @override
  String get historyLatest => 'Último';

  @override
  String get historyMemory => 'Uso de memoria';

  @override
  String historyMemoryOf(String used, String total) {
    return '$used de $total';
  }

  @override
  String get historyMonth => 'Mes';

  @override
  String get historyNetwork => 'Tráfico de red';

  @override
  String get historyNoData => 'Proxmox aún no tiene datos de este periodo.';

  @override
  String get historyOpen => 'Abrir historial';

  @override
  String get historyOut => 'Salida';

  @override
  String get historyPeak => 'Pico';

  @override
  String historySource(String node, String step) {
    return 'Datos RRD de Proxmox de $node, en promedios de $step.';
  }

  @override
  String get historyTitle => 'Historial';

  @override
  String get historyWeek => 'Semana';

  @override
  String get historyYear => 'Año';

  @override
  String get hostname => 'Nombre de host';

  @override
  String get hostnameHint => 'p. ej. web-01';

  @override
  String get ifaceBond => 'Bond';

  @override
  String get ifaceBridge => 'Puente';

  @override
  String get ifaceBridgeVlanAware => 'Puente compatible con VLAN';

  @override
  String ifaceGateway(String address) {
    return 'puerta de enlace $address';
  }

  @override
  String get ifaceInactive => 'Inactiva';

  @override
  String ifaceOn(String device) {
    return 'en $device';
  }

  @override
  String get ifacePending => 'Pendiente';

  @override
  String get ifacePort => 'Puerto de red';

  @override
  String ifacePorts(String ports) {
    return 'puertos $ports';
  }

  @override
  String get ifaceThisApp => 'Esta app';

  @override
  String ifaceVlan(String id) {
    return 'VLAN $id';
  }

  @override
  String get inactive => 'Inactivo';

  @override
  String get includeRam => 'Incluir RAM';

  @override
  String get includeRamHint => 'Guarda el estado en ejecución; tarda más y necesita espacio para la RAM';

  @override
  String get increase => 'Aumentar';

  @override
  String get instance => 'Instancia';

  @override
  String instanceNotFound(int vmid) {
    return 'No se encontró la instancia $vmid';
  }

  @override
  String get instances => 'Instancias';

  @override
  String interfaceRemoved(String key) {
    return 'Interfaz $key eliminada';
  }

  @override
  String interfaceSaved(String key) {
    return 'Interfaz $key guardada';
  }

  @override
  String get invalidNumber => 'Número no válido';

  @override
  String ioWait(String value) {
    return 'Espera de E/S: $value';
  }

  @override
  String get ipAddressCidr => 'Dirección/prefijo';

  @override
  String ipNone(String family) {
    return 'sin $family';
  }

  @override
  String get ipOff => 'Ninguna';

  @override
  String get ipStatic => 'Estática';

  @override
  String get isoImage => 'Imagen ISO';

  @override
  String get jobRunNotFound => 'Ninguna encontrada';

  @override
  String get jobRunUnknown => 'No asignable';

  @override
  String get jobRunUnknownHint =>
      'La última ejecución solo se muestra cuando se puede asignar sin duda a este trabajo (programaciones diarias o semanales).';

  @override
  String get keepDaily => 'Diarias';

  @override
  String get keepHourly => 'Por hora';

  @override
  String get keepLast => 'Últimas';

  @override
  String get keepMonthly => 'Mensuales';

  @override
  String get keepSecretHint => 'Déjalo vacío para conservar el valor guardado';

  @override
  String get keepWeekly => 'Semanales';

  @override
  String get keepYearly => 'Anuales';

  @override
  String get languageSystem => 'Idioma del sistema';

  @override
  String get languageTitle => 'Idioma';

  @override
  String lastBackupAt(String time) {
    return 'Última copia: $time';
  }

  @override
  String get legalese => '© Colaboradores de GATGET · Apache License 2.0';

  @override
  String get licenses => 'Licencias de código abierto';

  @override
  String get linkedClone => 'Vinculado';

  @override
  String get linkedCloneHint =>
      'Comparte los discos de la plantilla; rápido y pequeño, pero la plantilla debe conservarse.';

  @override
  String get linkedCloneOnlyTemplates => 'Los clones vinculados solo son posibles a partir de plantillas.';

  @override
  String get load => 'Uso de recursos';

  @override
  String loadAverage(String values) {
    return 'Carga: $values';
  }

  @override
  String get loadFailed => 'No se pudieron cargar los datos del servidor.';

  @override
  String get lockAfterTitle => 'Bloquear después de';

  @override
  String get lockFailed => 'No se desbloqueó. Inténtalo de nuevo.';

  @override
  String get lockImmediately => 'Inmediatamente';

  @override
  String get lockReason => 'Desbloquear GATGET Node';

  @override
  String get lockReasonDisable => 'Confirma para desactivar el bloqueo de la app';

  @override
  String get lockReasonEnable => 'Confirma para activar el bloqueo de la app';

  @override
  String get lockSubtitle => 'Desbloquea con huella, rostro o PIN del dispositivo.';

  @override
  String get lockTitle => 'GATGET Node está bloqueado';

  @override
  String get lockUnlock => 'Desbloquear';

  @override
  String locked(String lock) {
    return 'Bloqueada: $lock';
  }

  @override
  String lockedAs(String lock) {
    return 'bloqueada: $lock';
  }

  @override
  String get login => 'Iniciar sesión';

  @override
  String loginTitle(String name) {
    return 'Iniciar sesión en $name';
  }

  @override
  String get lxcNetLiveHint => 'Los cambios de red en contenedores en ejecución se aplican de inmediato.';

  @override
  String get lxcSnapshotHint =>
      'Las instantáneas de contenedores necesitan un almacenamiento compatible (p. ej. ZFS, LVM-thin, Ceph). Las instantáneas no sustituyen a las copias de seguridad.';

  @override
  String get machine => 'Tipo de máquina';

  @override
  String get manageServers => 'Gestionar servidores';

  @override
  String get memory => 'Memoria';

  @override
  String minutesLong(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count minutos', one: '1 minuto');
    return '$_temp0';
  }

  @override
  String missingPrivilege(String privilege) {
    return 'A tu cuenta le falta el permiso $privilege.';
  }

  @override
  String mntAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sistemas necesitan mantenimiento',
      one: '1 sistema necesita mantenimiento',
    );
    return '$_temp0';
  }

  @override
  String get mntAvailable => 'Actualizaciones disponibles';

  @override
  String get mntBackupChecking => 'Buscando la última copia de seguridad…';

  @override
  String get mntBackupFirst => 'Hacer copia primero';

  @override
  String get mntBackupLastFailed => 'La última copia de seguridad falló.';

  @override
  String get mntBackupNone => 'No se encontró ninguna copia.';

  @override
  String mntBackupOld(String when) {
    return 'Última copia: $when – no muy reciente';
  }

  @override
  String mntBackupRecent(String when) {
    return 'Última copia: $when';
  }

  @override
  String get mntBackupSpace => 'El almacenamiento de copias se está llenando. Puede que no quepa otra copia.';

  @override
  String get mntBackupUnknown => 'No se pudo leer el estado de las copias de seguridad.';

  @override
  String get mntBrokenBlock => 'Una instalación anterior no se completó. Termínala primero.';

  @override
  String get mntBrokenPackages => 'Paquetes no instalados por completo';

  @override
  String get mntBrokenPackagesHint =>
      'Algunos paquetes están instalados a medias o sin configurar. Hay que corregirlo antes de instalar más actualizaciones.';

  @override
  String mntBusy(String program) {
    return 'El gestor de paquetes está en uso ($program). La app espera a que termine y nunca elimina su bloqueo.';
  }

  @override
  String get mntCertAutoHint =>
      'Normalmente, Proxmox renueva este certificado por sí solo. Si no ocurre, consulta la lista de tareas del nodo.';

  @override
  String get mntCertCustomHint =>
      'Este es tu propio certificado. Renuévalo de la misma forma en que lo instalaste (por ejemplo, ACME); después, esta app te pedirá que confirmes el nuevo.';

  @override
  String mntCertExpired(String date) {
    return 'Caducó el $date';
  }

  @override
  String get mntCertUnknown => 'Validez desconocida';

  @override
  String mntCertValid(String date) {
    return 'Válido hasta el $date';
  }

  @override
  String get mntCertificate => 'Certificado de la interfaz web';

  @override
  String get mntCertificates => 'Certificados de los nodos';

  @override
  String get mntCertificatesHint => 'Comprueba hasta cuándo son válidos';

  @override
  String get mntCertificatesIntro =>
      'Proxmox renueva sus propios certificados a tiempo. Solo debes actuar si alguno está a punto de caducar.';

  @override
  String get mntCertificatesTrusted => 'Huellas que acepta esta app';

  @override
  String get mntChangelog => 'Ver registro de cambios';

  @override
  String get mntChangelogUnavailable => 'No hay registro de cambios disponible para este paquete.';

  @override
  String get mntCheck => 'Buscar actualizaciones';

  @override
  String get mntCheckAgain => 'Volver a comprobar';

  @override
  String mntCheckAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Comprobar $count sistemas',
      one: 'Comprobar 1 sistema',
    );
    return '$_temp0';
  }

  @override
  String get mntCheckFailed => 'La última comprobación falló';

  @override
  String get mntCheckFailedHint => 'Vuelve a comprobar para ver el motivo.';

  @override
  String mntCheckedAt(String when) {
    return 'Comprobado: $when';
  }

  @override
  String get mntChecking => 'Buscando actualizaciones…';

  @override
  String mntCheckingAll(int done, int total) {
    return '$done de $total comprobados';
  }

  @override
  String mntChecksBlocked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count puntos impiden el cambio de versión',
      one: '1 punto impide el cambio de versión',
    );
    return '$_temp0';
  }

  @override
  String mntChecksOk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comprobaciones superadas',
      one: '1 comprobación superada',
    );
    return '$_temp0';
  }

  @override
  String get mntChecksPassed => 'Todas las comprobaciones superadas';

  @override
  String mntChecksWarnings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count puntos a tener en cuenta',
      one: '1 punto a tener en cuenta',
    );
    return '$_temp0';
  }

  @override
  String get mntCkBackports => 'Backports activos';

  @override
  String get mntCkBackportsHint =>
      'Los paquetes de backports pueden interferir. Desactiva ese repositorio para el cambio de versión.';

  @override
  String get mntCkBackup => 'Copia de seguridad de las últimas 24 horas';

  @override
  String get mntCkBackupHint => 'Sin una copia de seguridad reciente y correcta no hay vuelta atrás.';

  @override
  String get mntCkBootSpace => 'Espacio libre en /boot';

  @override
  String get mntCkBusy => 'Gestor de paquetes en uso';

  @override
  String get mntCkContainer => 'Proxmox puede ejecutar la nueva versión como contenedor';

  @override
  String mntCkContainerBad(String version) {
    return 'El pve-container $version de tu nodo todavía no conoce esta versión. Es posible que el contenedor no arranque después. Actualiza primero el nodo.';
  }

  @override
  String get mntCkContainerUnknown =>
      'No se pudo leer la versión de pve-container. Asegúrate de que el nodo esté al día.';

  @override
  String get mntCkExcluded => 'Datos fuera de la copia de seguridad';

  @override
  String get mntCkExcludedHint =>
      'Estos volúmenes no están en ninguna copia de seguridad. Guarda por separado los datos importantes que contengan.';

  @override
  String mntCkFailedUnits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count servicios fallidos',
      one: '1 servicio fallido',
    );
    return '$_temp0';
  }

  @override
  String mntCkForeign(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paquetes sin repositorio',
      one: '1 paquete sin repositorio',
    );
    return '$_temp0';
  }

  @override
  String get mntCkForeignHint => 'Se instalaron a mano o son restos de antes. No se actualizan a la nueva versión.';

  @override
  String mntCkHeld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paquetes retenidos',
      one: '1 paquete retenido',
    );
    return '$_temp0';
  }

  @override
  String get mntCkHeldHint =>
      'Los paquetes retenidos se quedan en la versión antigua y pueden bloquear el cambio de versión.';

  @override
  String get mntCkNesting => 'Opción de contenedor “Nesting”';

  @override
  String get mntCkNestingHint =>
      'Las versiones más recientes necesitan “Nesting” en los contenedores sin privilegios; de lo contrario, algunos servicios no arrancan. Actívalo en las opciones del contenedor.';

  @override
  String get mntCkNoBroken => 'Ningún paquete incompleto';

  @override
  String get mntCkNoHeld => 'Ningún paquete retenido';

  @override
  String get mntCkNoThirdParty => 'Ningún repositorio de terceros';

  @override
  String get mntCkNotVerified => 'Copia de seguridad no verificada';

  @override
  String get mntCkNotVerifiedHint =>
      'Solo Proxmox Backup Server puede verificar copias. Una restauración de prueba da certeza.';

  @override
  String mntCkPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actualizaciones normales pendientes',
      one: '1 actualización normal pendiente',
    );
    return '$_temp0';
  }

  @override
  String get mntCkPendingHint => 'Instala primero las actualizaciones normales.';

  @override
  String get mntCkRebootHint => 'Reinicia el sistema antes del cambio de versión.';

  @override
  String get mntCkRoot => 'Permisos de root';

  @override
  String get mntCkServices => 'Programas con sus propios pasos de actualización';

  @override
  String get mntCkServicesHint =>
      'Las bases de datos y los entornos de ejecución suelen cambiar de versión principal. Lee antes sus notas de actualización.';

  @override
  String get mntCkSources => 'Repositorios de la distribución';

  @override
  String mntCkSourcesMixed(String names) {
    return 'Hay repositorios activos de otra versión: $names';
  }

  @override
  String get mntCkSourcesNone => 'No hay ningún repositorio de la distribución activo.';

  @override
  String get mntCkSpace => 'Espacio libre en disco';

  @override
  String get mntCkSpaceUnknown => 'No se pudo determinar.';

  @override
  String mntCkSpaceValue(String free, String needed) {
    return '$free libres, $needed recomendados';
  }

  @override
  String get mntCkSystem => 'Versión de partida compatible';

  @override
  String get mntCkSystemBad => 'El sistema ya no tiene la versión de la que parte este cambio.';

  @override
  String mntCkThirdParty(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count repositorios de terceros',
      one: '1 repositorio de terceros',
    );
    return '$_temp0';
  }

  @override
  String get mntCkThirdPartyHint =>
      'Averigua si ya ofrecen paquetes para la nueva versión. Si no, desactívalos antes del cambio de versión.';

  @override
  String get mntCkUpToDate => 'Todas las actualizaciones normales instaladas';

  @override
  String get mntCkVerified => 'Copia de seguridad verificada';

  @override
  String get mntCkVerifyFailed => 'La verificación de la copia de seguridad falló';

  @override
  String get mntConsoleOnlyHint =>
      'En este sistema, solo el propio gestor de paquetes muestra todo lo que va a cambiar, incluidos los paquetes eliminados y las nuevas claves de firma. Lo confirmas en la consola:';

  @override
  String get mntConsoleOnlyTitle => 'Instalar en la consola';

  @override
  String mntConsoleTab(String name) {
    return 'Actualizar $name';
  }

  @override
  String get mntDetails => 'Detalles';

  @override
  String mntDownloadSize(String size) {
    return '$size de descarga';
  }

  @override
  String mntDuration(String duration) {
    return 'Duración: $duration';
  }

  @override
  String get mntFailInterruptedBefore => 'Una instalación anterior se interrumpió y hay que terminarla primero.';

  @override
  String get mntFailLocked => 'Otro programa estaba usando el gestor de paquetes. Inténtalo de nuevo cuando termine.';

  @override
  String get mntFailNetwork =>
      'No se pudieron descargar los paquetes. Comprueba la red y los repositorios del sistema.';

  @override
  String get mntFailNoSpace => 'El disco está lleno. Libera espacio y vuelve a comprobar.';

  @override
  String get mntFailPackage => 'No se pudo instalar un paquete. La salida muestra cuál.';

  @override
  String get mntFilterAll => 'Todos';

  @override
  String get mntFilterEmpty => 'Ningún sistema coincide.';

  @override
  String get mntFilterKind => 'Filtrar por tipo';

  @override
  String get mntFilterOutdated => 'Versión antigua';

  @override
  String get mntFilterProblems => 'Problemas';

  @override
  String get mntFilterRestart => 'Reinicio';

  @override
  String get mntFilterUpdates => 'Actualizaciones';

  @override
  String mntFreeSpaceOn(String mount) {
    return 'Libre en $mount';
  }

  @override
  String get mntGiveUp => 'Dejar de consultar';

  @override
  String get mntGiveUpHint =>
      'Esto no cambia nada en el sistema: una instalación en curso continúa. Úsalo si el sistema se restauró, se sustituyó o se eliminó.';

  @override
  String get mntGiveUpTitle => '¿Dejar de consultar el resultado?';

  @override
  String get mntGuided => 'Actualizar varios seguidos';

  @override
  String get mntGuidedContinue => 'Continuar igualmente';

  @override
  String get mntGuidedDone => 'Recorrido completado';

  @override
  String get mntGuidedDoneHint =>
      'Los reinicios nunca se hacen automáticamente. El resumen muestra qué sistemas necesitan uno.';

  @override
  String get mntGuidedFinish => 'Finalizar';

  @override
  String get mntGuidedHint =>
      'La app recorre los sistemas uno por uno. Tú confirmas cada instalación; si una falla, la app se detiene ahí.';

  @override
  String mntGuidedInstall(String name) {
    return 'Comprobar y actualizar $name';
  }

  @override
  String mntGuidedNext(String name) {
    return 'Continuar con $name';
  }

  @override
  String get mntGuidedSkip => 'Omitir';

  @override
  String get mntGuidedSkipped => 'Omitido';

  @override
  String mntGuidedStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Empezar con $count sistemas',
      one: 'Empezar con 1 sistema',
    );
    return '$_temp0';
  }

  @override
  String get mntGuidedStopped =>
      'Esta actualización no se completó correctamente. Revísala antes de seguir con el siguiente sistema.';

  @override
  String get mntGuidedTitle => 'Mantenimiento guiado';

  @override
  String get mntGuidedWaiting => 'Esperando el resultado…';

  @override
  String get mntHeld => 'Retenidos por ti';

  @override
  String get mntHistory => 'Historial de actualizaciones';

  @override
  String get mntHistoryEmpty => 'Aún no has instalado actualizaciones con la app.';

  @override
  String get mntHistoryNote => 'Muestra las actualizaciones iniciadas con esta app en este dispositivo.';

  @override
  String get mntImpact => 'Qué puedes esperar';

  @override
  String get mntImpactDuration => 'Normalmente entre 15 y 60 minutos; más en discos lentos.';

  @override
  String get mntImpactLxc => 'El contenedor comparte el kernel del nodo; no se sustituye ningún kernel.';

  @override
  String get mntImpactNoWayBack => 'Solo se puede volver atrás restaurando la copia de seguridad.';

  @override
  String get mntImpactQuestions =>
      'El gestor de paquetes hace preguntas, por ejemplo sobre archivos de configuración modificados. Tú decides en la consola.';

  @override
  String get mntImpactServices => 'Los servicios se detienen y se reinician durante el cambio de versión.';

  @override
  String get mntImpactVm => 'Se instala un nuevo kernel, que necesita un reinicio al final.';

  @override
  String get mntIncomplete => 'Respuesta incompleta';

  @override
  String get mntIncompleteHint =>
      'La respuesta del sistema llegó cortada. Por eso no se muestra nada como al día. Inténtalo de nuevo.';

  @override
  String get mntIndexAge => 'Fecha de las listas de paquetes';

  @override
  String get mntInstall => 'Instalar actualizaciones…';

  @override
  String get mntInstallConfigNote => 'Los archivos de configuración que hayas modificado se quedan como están.';

  @override
  String get mntInstallNodeNote => 'Tus instancias siguen en ejecución. El nodo no se reinicia automáticamente.';

  @override
  String get mntInstallNow => 'Instalar ahora';

  @override
  String get mntInstallServicesNote =>
      'Es posible que algunos servicios se reinicien brevemente. El sistema en sí no se reinicia.';

  @override
  String mntInstallTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Instalar $count actualizaciones?',
      one: '¿Instalar 1 actualización?',
    );
    return '$_temp0';
  }

  @override
  String get mntInstalledVersion => 'Versión instalada';

  @override
  String get mntJobFailed => 'La instalación falló';

  @override
  String get mntJobInterrupted => 'Instalación interrumpida';

  @override
  String get mntJobInterruptedHint =>
      'El sistema se reinició o la instalación se detuvo antes de terminar. Comprueba el sistema.';

  @override
  String get mntJobLost => 'No se pudo determinar el resultado';

  @override
  String get mntJobLostHint =>
      'Puede que la instalación se haya realizado por completo, en parte o nada. Comprueba el sistema antes de volver a instalar.';

  @override
  String get mntJobNotStarted => 'La instalación no se inició';

  @override
  String get mntJobNotStartedHint => 'La solicitud nunca llegó al sistema. No se instaló nada.';

  @override
  String get mntJobOtherServer => 'Esto pertenece a un servidor distinto del activo.';

  @override
  String get mntJobPlanChanged => 'Las actualizaciones han cambiado';

  @override
  String get mntJobPlanChangedHint =>
      'Aparecieron nuevas versiones de paquetes después de tu confirmación. No se instaló nada. Vuelve a comprobar.';

  @override
  String get mntJobRunning => 'Instalando actualizaciones';

  @override
  String get mntJobRunningHint =>
      'La instalación se ejecuta en el propio sistema. Continúa aunque cierres la app o pierdas la conexión.';

  @override
  String get mntJobSucceeded => 'Actualizaciones instaladas';

  @override
  String get mntJobSucceededHint => 'El gestor de paquetes terminó sin errores.';

  @override
  String get mntJobUnknown => 'Resultado aún desconocido';

  @override
  String get mntJobUnknownHint =>
      'No está claro si la instalación llegó a iniciarse. La app lo consultará en cuanto el sistema responda y no la iniciará de nuevo.';

  @override
  String get mntJobWrongSystem => 'Sistema equivocado';

  @override
  String get mntJobWrongSystemHint => 'El sistema no es el que comprobaste. No se instaló nada.';

  @override
  String get mntKeptBack => 'No se instalan por ahora';

  @override
  String mntKeptConfigs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos de configuración conservados',
      one: '1 archivo de configuración conservado',
    );
    return '$_temp0';
  }

  @override
  String get mntKeptConfigsHint =>
      'Los paquetes traían versiones nuevas, pero las tuyas estaban modificadas y siguen activas. Las nuevas están junto a ellas:';

  @override
  String get mntKindNode => 'Nodo Proxmox';

  @override
  String get mntKindSsh => 'Host SSH';

  @override
  String mntLastContact(String time) {
    return 'último contacto: $time';
  }

  @override
  String get mntLinkFailed => 'No asignado';

  @override
  String get mntLinkVerifying => 'Comprobando si es la máquina correcta…';

  @override
  String mntLinked(String host, String name) {
    return '$host asignado a $name';
  }

  @override
  String mntMinutes(int count) {
    return '$count min';
  }

  @override
  String get mntMore => 'Más mantenimiento';

  @override
  String get mntNewVersion => 'Nueva versión';

  @override
  String get mntNoConsole => 'La app no tiene consola para este sistema. Ejecuta los pasos en otro terminal.';

  @override
  String get mntNoContact => 'Sin conexión con el sistema';

  @override
  String get mntNoContactHint =>
      'Eso no dice nada sobre la actualización: sigue ejecutándose en el sistema. La información se reanuda en cuanto vuelva la conexión.';

  @override
  String get mntNoSpaceBlock => 'No hay suficiente espacio libre en disco para estas actualizaciones.';

  @override
  String get mntNotStarted => 'No se instaló nada';

  @override
  String get mntNotStartedCheckAgain => 'La lista de actualizaciones está desactualizada. Vuelve a comprobar primero.';

  @override
  String get mntNotStartedInProgress => 'Todavía hay otra actualización o comprobación en curso en este sistema.';

  @override
  String get mntNotStartedRefused =>
      'El sistema no pudo iniciar la instalación, por ejemplo porque su disco está lleno o es de solo lectura.';

  @override
  String get mntNotStartedWrongSystem =>
      'El sistema que respondió no es el que comprobaste. Vuelve a comprobar antes de instalar.';

  @override
  String get mntNothingToInstall => 'Todo está al día.';

  @override
  String get mntOpenConsole => 'Abrir consola';

  @override
  String get mntOrigin => 'Origen';

  @override
  String get mntOutput => 'Salida';

  @override
  String get mntPackageManager => 'Gestor de paquetes';

  @override
  String mntPackageNew(String version) {
    return 'Nuevo: $version';
  }

  @override
  String get mntPackageRemoved => 'Se eliminará';

  @override
  String mntPackages(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count paquetes', one: '1 paquete');
    return '$_temp0';
  }

  @override
  String get mntPhaseChecking => 'Comprobando el resultado';

  @override
  String get mntPhaseDownloading => 'Descargando';

  @override
  String get mntPhaseInstalling => 'Instalando';

  @override
  String get mntPhaseStarting => 'Iniciando';

  @override
  String get mntPhaseVerifying => 'Verificando el sistema y las actualizaciones';

  @override
  String get mntPlanFailed =>
      'El gestor de paquetes no pudo calcular las actualizaciones, así que aquí no se puede instalar nada.';

  @override
  String get mntProblemAgentDisabled => 'Agente invitado desactivado';

  @override
  String get mntProblemAgentDisabledHint =>
      'La app accede a una VM a través del agente invitado de QEMU. Instálalo en la VM, actívalo en las opciones de la VM y reinicia la VM – o asigna un host SSH.';

  @override
  String get mntProblemAgentExec => 'El agente invitado no permite comandos';

  @override
  String get mntProblemAgentExecHint =>
      'El agente invitado de la VM está configurado para rechazar comandos. Cámbialo en la VM o asigna un host SSH.';

  @override
  String get mntProblemAgentForbidden => 'Falta el permiso para el agente invitado';

  @override
  String get mntProblemAgentForbiddenHint =>
      'Tus credenciales no permiten ejecutar comandos a través del agente invitado. Proxmox VE 9 necesita VM.GuestAgent.Unrestricted; la versión 8, VM.Monitor. Como alternativa, asigna un host SSH.';

  @override
  String get mntProblemAgentNotRunning => 'El agente invitado no responde';

  @override
  String get mntProblemAgentNotRunningHint =>
      'El agente invitado está activado, pero no se está ejecutando en la VM. Instálalo o inícialo allí (paquete qemu-guest-agent) – o asigna un host SSH.';

  @override
  String get mntProblemMissing => 'Instancia no encontrada';

  @override
  String get mntProblemMissingHint => 'El nodo no conoce esta instancia. Es posible que se haya movido o eliminado.';

  @override
  String get mntProblemNoShell => 'Ninguna shell utilizable';

  @override
  String get mntProblemNoShellHint =>
      'El sistema no tiene una shell de Linux que la app pueda usar. Es normal en Windows y en sistemas cerrados.';

  @override
  String get mntProblemNotLinked => 'Falta el acceso al nodo';

  @override
  String get mntProblemNotLinkedHint =>
      'Los contenedores se actualizan a través de su nodo. Configura el acceso una vez y valdrá para todos.';

  @override
  String get mntProblemNotRoot => 'Faltan permisos de root';

  @override
  String get mntProblemNotRootHint =>
      'Las actualizaciones necesitan permisos de root. Inicia sesión como root o permite al usuario usar sudo sin contraseña en el sistema.';

  @override
  String get mntProblemSignIn => 'Hay que iniciar sesión';

  @override
  String get mntProblemSignInHint =>
      'La contraseña o la frase de contraseña del host SSH no está guardada. Inicia sesión para continuar.';

  @override
  String get mntProblemStopped => 'No está en ejecución';

  @override
  String get mntProblemStoppedHint =>
      'Las actualizaciones solo se pueden comprobar mientras la instancia está en ejecución. La app no la inicia por su cuenta.';

  @override
  String get mntProblemWindows => 'Windows no es compatible';

  @override
  String get mntProblemWindowsHint =>
      'Windows no tiene una forma oficial y fiable de instalar actualizaciones a través del agente invitado. Usa Windows Update en la VM.';

  @override
  String get mntProblemWrongMachine => 'Es una máquina distinta';

  @override
  String get mntProblemWrongMachineHint =>
      'El host SSH no demuestra ser este sistema, así que no se hace nada en él. Elige el host correcto.';

  @override
  String get mntPveAllBackedUp => 'Todas las instancias tienen copia de seguridad';

  @override
  String get mntPveChecking => 'El nodo está ejecutando la lista de comprobación oficial…';

  @override
  String get mntPveGuide => 'Guía oficial';

  @override
  String get mntPveIncomplete =>
      'La lista de comprobación no se ejecutó hasta el final. Que no aparezcan problemas no demuestra nada.';

  @override
  String mntPveNoBackup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instancias sin copia de seguridad',
      one: '1 instancia sin copia de seguridad',
    );
    return '$_temp0';
  }

  @override
  String get mntPveNoTool =>
      'Tu versión de Proxmox no incluye una lista de comprobación para una próxima versión principal. Así que ahora mismo no hay nada que preparar.';

  @override
  String get mntPveNotAutomated =>
      'La app no ejecuta este cambio de versión, y es una decisión deliberada: si falla, todas las instancias quedan sin conexión. Sigue la guía oficial, preferiblemente con acceso directo a la máquina.';

  @override
  String get mntPveReadiness => 'Próxima versión de Proxmox';

  @override
  String get mntPveReadinessHint => 'Ejecuta la lista de comprobación oficial, no cambia nada';

  @override
  String mntPveResult(String tool) {
    return 'Resultado de $tool';
  }

  @override
  String get mntRecovery => 'Si algo sale mal';

  @override
  String get mntRecoveryGuest =>
      'Si el cambio de versión se detiene, vuelve a iniciar sesión en la consola y repite el último paso. Si el sistema ya no funciona, restaura la copia de seguridad desde la página de copias de la instancia.';

  @override
  String get mntRecoverySsh =>
      'Si el cambio de versión se detiene, conéctate de nuevo y repite el último paso. Proxmox no hace copias de seguridad de este sistema: usa la tuya propia si deja de funcionar.';

  @override
  String get mntRefreshFailed =>
      'Las listas de paquetes no se pudieron actualizar por completo. Las actualizaciones mostradas pueden estar desactualizadas.';

  @override
  String mntRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Quedan $count actualizaciones pendientes',
      one: 'Queda 1 actualización pendiente',
    );
    return '$_temp0';
  }

  @override
  String mntRemovals(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se eliminan $count paquetes: $names',
      one: 'Se elimina 1 paquete: $names',
    );
    return '$_temp0';
  }

  @override
  String get mntRepairConfigure => 'Configurar los paquetes pendientes';

  @override
  String get mntRepairFix => 'Instalar las dependencias que faltan';

  @override
  String get mntRepairOpen => 'Corregir en la consola';

  @override
  String get mntRepairTitle => 'Terminar la instalación';

  @override
  String get mntRestartBecause => 'Reinicio debido a';

  @override
  String get mntRestartFlagged => 'Algunas actualizaciones solo surten efecto tras un reinicio.';

  @override
  String get mntRestartKernel => 'Un nuevo kernel solo se activa tras un reinicio.';

  @override
  String get mntRestartKernelListed =>
      'Hay un kernel más reciente instalado. Normalmente se usa tras el próximo reinicio.';

  @override
  String get mntRestartNeeded => 'Reinicio necesario';

  @override
  String get mntRestartNotNeeded => 'No hace falta reiniciar';

  @override
  String get mntRestartRecommended => 'Reinicio recomendado';

  @override
  String get mntRestartServices =>
      'Algunos programas aún usan archivos reemplazados. Un reinicio los renueva todos a la vez.';

  @override
  String get mntRestartUnknown => 'No se sabe si hace falta reiniciar';

  @override
  String get mntSafety => 'Red de seguridad';

  @override
  String mntSeconds(int count) {
    return '$count s';
  }

  @override
  String get mntSecurity => 'Seguridad';

  @override
  String mntSecurityCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actualizaciones de seguridad',
      one: '1 actualización de seguridad',
    );
    return '$_temp0';
  }

  @override
  String get mntSecurityNone => 'Sin actualizaciones de seguridad';

  @override
  String get mntSecurityUnknown => 'Actualizaciones de seguridad: no se sabe';

  @override
  String mntShowAllPackages(int count) {
    return 'Mostrar los $count';
  }

  @override
  String get mntSignIn => 'Iniciar sesión';

  @override
  String get mntSnapshotNote =>
      'Una instantánea es una vía rápida adicional para volver atrás, pero no sustituye a una copia de seguridad: está en el mismo almacenamiento y se pierde con él.';

  @override
  String get mntSources => 'Repositorios de paquetes';

  @override
  String get mntSourcesEnterprise =>
      'El repositorio enterprise está activo sin una suscripción. Sus actualizaciones no se pueden cargar.';

  @override
  String get mntSourcesNoProxmox =>
      'No hay ningún repositorio de Proxmox activo: este nodo no recibe actualizaciones de Proxmox.';

  @override
  String mntSourcesOk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count repositorios activos',
      one: '1 repositorio activo',
    );
    return '$_temp0';
  }

  @override
  String mntSpaceFreed(String size) {
    return 'se liberan $size';
  }

  @override
  String mntSpaceUsed(String size) {
    return '$size más de espacio en disco';
  }

  @override
  String get mntStale => 'Comprobado hace más de una semana';

  @override
  String get mntStaleServices => 'Servicios con archivos antiguos';

  @override
  String mntStaleServicesHint(String names) {
    return 'Estos programas siguen usando archivos ya sustituidos hasta que se reinicien: $names';
  }

  @override
  String mntStartedAt(String when) {
    return 'Inicio: $when';
  }

  @override
  String get mntStarting => 'Iniciando…';

  @override
  String get mntStatusFailed => 'Actualización fallida';

  @override
  String get mntStatusNotChecked => 'Sin comprobar';

  @override
  String get mntStatusProblem => 'Comprobación fallida';

  @override
  String get mntStatusRestart => 'Reinicio necesario';

  @override
  String get mntStatusRunning => 'Instalando';

  @override
  String get mntStatusUnknownJob => 'Resultado incierto';

  @override
  String get mntStatusUnsupported => 'No compatible';

  @override
  String get mntStatusUpToDate => 'Al día';

  @override
  String get mntStepFull => 'Actualización completa';

  @override
  String get mntStepHold => 'Proteger la sesión';

  @override
  String get mntStepHoldHint => 'Si pierdes la conexión, ejecuta de nuevo este comando para volver a la misma sesión.';

  @override
  String get mntStepInstallUpgrader => 'Instalar la herramienta de actualización de Ubuntu';

  @override
  String get mntStepMinimal => 'Primero, actualización mínima';

  @override
  String get mntStepRefresh => 'Actualizar las listas de paquetes';

  @override
  String get mntStepRelease => 'Iniciar el cambio de versión';

  @override
  String get mntStepSaveSources => 'Guardar los repositorios de paquetes';

  @override
  String get mntStepSwitchSources => 'Pasar los repositorios a la nueva versión';

  @override
  String get mntSteps => 'Pasos del cambio de versión';

  @override
  String get mntStepsConsoleHint =>
      'Inicia sesión como root en la consola del contenedor. La consola sigue ejecutándose en el nodo aunque tu teléfono pierda la conexión.';

  @override
  String get mntStepsSshHint =>
      'Sin el primer paso, una sesión SSH termina junto con tu conexión – en pleno cambio de versión.';

  @override
  String mntSumChecked(int checked, int total) {
    return '$checked de $total sistemas comprobados';
  }

  @override
  String mntSumFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actualizaciones fallidas',
      one: '1 actualización fallida',
    );
    return '$_temp0';
  }

  @override
  String get mntSumNone => 'Aún no se ha comprobado ningún sistema';

  @override
  String get mntSumOk => 'Todos los sistemas comprobados están al día';

  @override
  String mntSumRestart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reinicios necesarios',
      one: '1 reinicio necesario',
    );
    return '$_temp0';
  }

  @override
  String mntSumRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actualizaciones en curso',
      one: '1 actualización en curso',
    );
    return '$_temp0';
  }

  @override
  String mntSumSecurity(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count con actualizaciones de seguridad',
      one: '1 con actualizaciones de seguridad',
    );
    return '$_temp0';
  }

  @override
  String mntSumUpdates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sistemas con actualizaciones',
      one: '1 sistema con actualizaciones',
    );
    return '$_temp0';
  }

  @override
  String mntSupportEnded(String date) {
    return 'Sin actualizaciones de seguridad desde $date';
  }

  @override
  String get mntSupportEndedShort => 'Versión sin soporte';

  @override
  String mntSupportEnding(String date) {
    return 'Fin del soporte: $date';
  }

  @override
  String get mntSupportEndingShort => 'El soporte termina pronto';

  @override
  String mntSupportLts(String date) {
    return 'Soporte a largo plazo hasta $date';
  }

  @override
  String get mntSupportUnknown => 'No se conocen las fechas de soporte';

  @override
  String mntSupportedUntil(String date) {
    return 'Con soporte hasta $date';
  }

  @override
  String get mntSystemGone => 'Este sistema ya no existe en el servidor activo.';

  @override
  String get mntSystems => 'Sistemas';

  @override
  String get mntTechnicalDetails => 'Detalles técnicos';

  @override
  String get mntTemplateDownload => 'Descargar la nueva versión';

  @override
  String mntTemplateNewer(String version) {
    return 'Versión $version disponible';
  }

  @override
  String get mntTemplates => 'Plantillas de contenedor';

  @override
  String get mntTemplatesCurrent => 'Tus plantillas están al día';

  @override
  String get mntTemplatesHint => 'Buscar versiones más nuevas';

  @override
  String get mntTemplatesIntro =>
      'Compara tus plantillas descargadas con el catálogo de Proxmox. Los contenedores existentes no cambian.';

  @override
  String get mntUnlink => 'Quitar asignación';

  @override
  String get mntUnmanagedConsoleHint =>
      'La app no puede mostrar ni instalar estos paquetes por sí misma. Puedes actualizar en la consola con el comando habitual:';

  @override
  String get mntUnmanagedHint => 'Este sistema se actualiza solo o no tiene un gestor de paquetes que la app conozca.';

  @override
  String mntUnmanagedTitle(String os) {
    return '$os: sin actualizaciones directas';
  }

  @override
  String get mntUpdates => 'Actualizaciones';

  @override
  String mntUpdatesOf(String name) {
    return 'Actualizaciones · $name';
  }

  @override
  String get mntUpgradeBlocked => 'Corrige primero los puntos marcados en rojo.';

  @override
  String get mntUpgradeChecking => 'Comprobando el sistema…';

  @override
  String get mntUpgradeConfirmBody =>
      'No hay vuelta atrás, salvo restaurar la copia de seguridad. Los servicios de este sistema se interrumpirán.';

  @override
  String mntUpgradeConfirmTitle(String name, String os, String version) {
    return '¿Pasar $name a $os $version?';
  }

  @override
  String mntUpgradeDone(String os) {
    return 'Ya funciona con $os';
  }

  @override
  String get mntUpgradeDoneHint =>
      'Todos los paquetes están instalados. Reinicia el sistema y comprueba tus servicios. Conserva la copia de seguridad hasta que todo funcione.';

  @override
  String get mntUpgradeIntro =>
      'Esto no es una actualización normal: todo el sistema pasa a una nueva versión. La app lo comprueba y lo prepara; el cambio de versión en sí lo ejecutas tú en la consola.';

  @override
  String get mntUpgradeNone => 'No hay ninguna versión más nueva para la que la app conozca un camino seguro.';

  @override
  String get mntUpgradeStart => 'Iniciar cambio de versión guiado';

  @override
  String get mntUpgradeSubtitle => 'Nueva versión con comprobaciones y guía paso a paso';

  @override
  String mntUpgradeTo(String os, String version) {
    return 'Pasar a $os $version';
  }

  @override
  String get mntUpgradeUnfinished =>
      'El cambio de versión ha empezado, pero no ha terminado. Continúa con los pasos en la consola; repetir un paso no causa daños.';

  @override
  String get mntUpgradeVerify => 'Comprobar el resultado';

  @override
  String get mntUpgrades => 'Actualizaciones de versión';

  @override
  String mntUpgradesEnded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sistemas sin soporte',
      one: '1 sistema sin soporte',
    );
    return '$_temp0';
  }

  @override
  String get mntUpgradesHint => 'Nuevas versiones principales de Proxmox y de tus sistemas';

  @override
  String get mntUpgradesNone =>
      'Nada pendiente. Los sistemas comprobados usan una versión con soporte y la app no conoce ninguna versión superior para ellos.';

  @override
  String mntUpgradesReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Versión más nueva para $count sistemas',
      one: 'Versión más nueva para 1 sistema',
    );
    return '$_temp0';
  }

  @override
  String get mntUpgradesSystems => 'Sistemas operativos';

  @override
  String mntUpgradesUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sistemas aún no se han comprobado y faltan aquí.',
      one: '1 sistema aún no se ha comprobado y falta aquí.',
    );
    return '$_temp0';
  }

  @override
  String get mode => 'Modo';

  @override
  String get more => 'Más';

  @override
  String get moveUp => 'Subir';

  @override
  String get name => 'Nombre';

  @override
  String get navData => 'Datos';

  @override
  String get navMaintenance => 'Mantenimiento';

  @override
  String get navOverview => 'Resumen';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get navSystems => 'Sistemas';

  @override
  String get navTerminal => 'Terminal';

  @override
  String get nesting => 'Nesting';

  @override
  String get nestingHint =>
      'Necesario para las distribuciones actuales con systemd y para Docker dentro del contenedor';

  @override
  String get netChangeRunningHint =>
      'El invitado está en ejecución. Cambiar la red puede interrumpir tu conexión con él.';

  @override
  String get network => 'Red';

  @override
  String get networkDevices => 'Dispositivos de red';

  @override
  String networkSemantics(String down, String up) {
    return 'Red: descarga $down, subida $up';
  }

  @override
  String get newContainer => 'Nuevo contenedor';

  @override
  String get newContainerHint => 'Contenedor Linux ligero (LXC)';

  @override
  String newSize(String size) {
    return 'Nuevo tamaño: $size';
  }

  @override
  String get newVm => 'Nueva máquina virtual';

  @override
  String get newVmHint => 'VM completa (QEMU/KVM) a partir de una imagen ISO';

  @override
  String get newVmid => 'Nuevo ID (VMID)';

  @override
  String get next => 'Siguiente';

  @override
  String get no => 'No';

  @override
  String get noAlerts => 'No se detectaron problemas';

  @override
  String get noBackups => 'Aún no hay copias de seguridad de esta instancia';

  @override
  String get noBackupsYet => 'No se encontraron copias';

  @override
  String get noBridges => 'No se encontró ningún puente de red en este nodo.';

  @override
  String get noDisks => 'No hay discos ampliables';

  @override
  String get noInstances => 'Aún no hay instancias en este servidor';

  @override
  String get noMatches => 'Ninguna instancia coincide con el filtro';

  @override
  String get noMedium => 'Sin medio';

  @override
  String get noMediumHint => 'Conecta una ISO más tarde o arranca desde la red';

  @override
  String get noNetworkDevices => 'Sin dispositivos de red';

  @override
  String get noOnlineNode => 'No hay ningún nodo en línea.';

  @override
  String get noOnlineNodes => 'No hay ningún nodo en línea';

  @override
  String get noServer => 'Sin servidor';

  @override
  String get noServerHint => 'Esta sección es de Proxmox VE. Conecta tu servidor para usarla.';

  @override
  String get noSnapshots => 'Aún no hay instantáneas.';

  @override
  String noStorageFor(String content) {
    return 'Ningún almacenamiento activo de este nodo admite “$content”.';
  }

  @override
  String get noStorages => 'No se encontró ningún almacenamiento';

  @override
  String get noTasks => 'No hay tareas recientes';

  @override
  String get noTemplates => 'Aún no hay plantillas de contenedor en este nodo.';

  @override
  String get node => 'Nodo';

  @override
  String get nodeActions => 'Acciones';

  @override
  String get nodeConnectionLost => 'Esta app pierde la conexión hasta que el nodo vuelva a estar disponible.';

  @override
  String get nodeCpuModel => 'Procesador';

  @override
  String get nodeDisks => 'Discos y ZFS';

  @override
  String nodeFailedTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas fallidas en 7 días',
      one: '1 tarea fallida en 7 días',
    );
    return '$_temp0';
  }

  @override
  String get nodeKernel => 'Kernel';

  @override
  String get nodeNeedsPowerOn =>
      'El nodo no vuelve a encenderse por sí solo (solo con el botón de encendido, Wake-on-LAN o IPMI).';

  @override
  String get nodeNetwork => 'Interfaces de red';

  @override
  String get nodeNetworkReadOnly =>
      'Solo lectura. Los cambios en la red – sobre todo en la interfaz por la que se conecta esta app – pueden cortar la conexión con el servidor; hazlos en la interfaz web de Proxmox, con acceso a la consola a mano.';

  @override
  String get nodeNoDiskData => 'No constan datos de los discos.';

  @override
  String get nodeNoInterfaces => 'No consta ninguna interfaz.';

  @override
  String get nodeOffline => 'Sin conexión';

  @override
  String get nodePveVersion => 'Proxmox VE';

  @override
  String get nodeReboot => 'Reiniciar nodo';

  @override
  String get nodeRebootHint => 'Reinicia el host y todas las instancias que se ejecutan en él.';

  @override
  String get nodeRootFs => 'Disco del sistema';

  @override
  String nodeRunningGuests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se apagan $count instancias en ejecución',
      one: 'Se apaga 1 instancia en ejecución',
      zero: 'Ninguna instancia en ejecución',
    );
    return '$_temp0';
  }

  @override
  String get nodeSectionUnavailable => 'No disponible en este momento.';

  @override
  String get nodeShell => 'Shell del nodo';

  @override
  String get nodeShutdown => 'Apagar nodo';

  @override
  String get nodeShutdownBody =>
      'Proxmox apaga las instancias en ejecución y después el host. Las que no se apaguen a tiempo (normalmente 3 minutos) las detiene Proxmox por la fuerza. Escribe el nombre del nodo para confirmar.';

  @override
  String get nodeShutdownHint => 'Apaga el host. Alguien tendrá que volver a encenderlo.';

  @override
  String nodeShutdownRequested(String node) {
    return 'Apagado de $node solicitado';
  }

  @override
  String nodeShutdownTitle(String node) {
    return '¿Apagar $node?';
  }

  @override
  String nodeSockets(int count) {
    return '$count sockets';
  }

  @override
  String get nodeSystem => 'Sistema';

  @override
  String get nodeTasks => 'Tareas en este nodo';

  @override
  String get nodeUpdates => 'Actualizaciones del sistema';

  @override
  String nodeUpdatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actualizaciones disponibles',
      one: '1 actualización disponible',
    );
    return '$_temp0';
  }

  @override
  String get nodes => 'Nodos';

  @override
  String get notes => 'Notas';

  @override
  String get notesEdit => 'Editar notas';

  @override
  String get notesEmpty => 'Aún no hay notas.';

  @override
  String get notesHint => 'Qué se ejecuta aquí, cómo acceder, a qué prestar atención…';

  @override
  String get notesSaved => 'Notas guardadas';

  @override
  String get online => 'En línea';

  @override
  String get openInBrowser => 'Abrir en el navegador';

  @override
  String get openInBrowserHint => 'Interfaz web de Proxmox';

  @override
  String get openInBrowserVmHint => 'Consola gráfica (noVNC) en la interfaz web de Proxmox';

  @override
  String get operatingSystem => 'Sistema operativo';

  @override
  String get optional => 'Opcional';

  @override
  String get os => 'Sistema operativo';

  @override
  String get osOther => 'Otro';

  @override
  String get osUnmanaged => 'No gestionado';

  @override
  String get outcomeFailed => 'Con error';

  @override
  String get outcomeOk => 'Con éxito';

  @override
  String get outcomeRunning => 'En curso';

  @override
  String get outcomeUnknown => 'Desconocido';

  @override
  String get outcomeWarning => 'Con advertencias';

  @override
  String get password => 'Contraseña';

  @override
  String get passwordOrKeyRequired => 'Define una contraseña o al menos una clave SSH.';

  @override
  String get passwordRequired => 'Introduce la contraseña';

  @override
  String get paste => 'Pegar';

  @override
  String get pasteMultilineBody =>
      'Cada salto de línea puede ejecutar un comando de inmediato. Revisa el texto antes de pegarlo.';

  @override
  String pasteMultilineTitle(int count) {
    return '¿Pegar $count líneas?';
  }

  @override
  String get pendingBackup => 'Haciendo copia…';

  @override
  String get pendingClone => 'Clonando…';

  @override
  String get pendingDelete => 'Eliminando…';

  @override
  String get pendingGeneric => 'En curso…';

  @override
  String get pendingReboot => 'Reiniciando…';

  @override
  String pendingRestart(String keys) {
    return 'Pendiente de un reinicio para aplicarse: $keys';
  }

  @override
  String get pendingRestore => 'Restaurando…';

  @override
  String get pendingResume => 'Reanudando…';

  @override
  String get pendingShutdown => 'Apagando…';

  @override
  String get pendingStart => 'Iniciando…';

  @override
  String get pendingStop => 'Deteniendo…';

  @override
  String get pendingSuspend => 'Pausando…';

  @override
  String get period24Hours => '24 horas';

  @override
  String get period30Days => '30 días';

  @override
  String get period7Days => '7 días';

  @override
  String get permissionUnknownNote => 'No se pudieron comprobar tus permisos. Proxmox decide al ejecutar la acción.';

  @override
  String get physicalDisks => 'Discos físicos';

  @override
  String get pressBackAgainToExit => 'Pulsa atrás otra vez para salir';

  @override
  String get privacyPoint1 => 'Sin telemetría, sin analíticas, sin anuncios, sin rastreadores.';

  @override
  String get privacyPoint2 =>
      'La app solo se comunica con los servidores Proxmox que tú añades y, si lo configuras, con tu propio servidor VPN. No hay nube de GATGET ni cuenta.';

  @override
  String get privacyPoint3 =>
      'Los secretos de los tokens, las contraseñas y las claves VPN se guardan cifrados en el Keystore de Android o el llavero de iOS y se excluyen de las copias de seguridad.';

  @override
  String get privacyPoint4 => 'El código fuente completo es público y cualquiera puede auditarlo.';

  @override
  String get privacyPoint5 =>
      'Solo si la activas, la búsqueda de actualizaciones consulta en GitHub la última versión, sin cuenta. El registro de diagnóstico se queda en el dispositivo hasta que lo compartas.';

  @override
  String get privacySubtitle => 'Sin telemetría, sin nube';

  @override
  String get privacyTitle => 'Privacidad';

  @override
  String get privileged => 'Con privilegios';

  @override
  String get privilegedNeedsSysModify => 'Los contenedores con privilegios necesitan el permiso Sys.Modify en /.';

  @override
  String get privilegedWarning =>
      'Los contenedores con privilegios pueden poner en peligro el host si se ven comprometidos. Úsalos solo cuando los necesites.';

  @override
  String get pruneChanged =>
      'La lista de copias cambió desde la vista previa. No se eliminó nada – revisa la vista previa de nuevo.';

  @override
  String get pruneConfirmBody =>
      'Se eliminan de forma definitiva exactamente las copias de la vista previa. Si la lista ha cambiado mientras tanto, no se elimina nada. Escribe el número de copias para confirmar.';

  @override
  String pruneConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Eliminar $count copias?',
      one: '¿Eliminar 1 copia?',
    );
    return '$_temp0';
  }

  @override
  String pruneDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count copias eliminadas',
      one: '1 copia eliminada',
    );
    return '$_temp0';
  }

  @override
  String get pruneExplained =>
      'Solo vista previa: no se elimina nada hasta que confirmes. Las copias protegidas nunca se eliminan.';

  @override
  String get pruneKeep => 'Se conserva';

  @override
  String get prunePickStorage => 'Elige un almacenamiento para ver una vista previa de la limpieza.';

  @override
  String get prunePreview => 'Limpiar';

  @override
  String get pruneRemove => 'Se eliminaría';

  @override
  String pruneRun(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eliminar $count copias',
      one: 'Eliminar 1 copia',
      zero: 'Nada que eliminar',
    );
    return '$_temp0';
  }

  @override
  String pruneSummary(int remove, int keep) {
    return 'Se eliminarían: $remove · se conservan: $keep';
  }

  @override
  String get pruneUntouched => 'Sin tocar (el nombre no tiene formato vzdump)';

  @override
  String get quietCauseConsoleGetty =>
      'Si Enter no ayuda: el modo de consola “console” necesita un servicio de inicio de sesión (getty) en /dev/console dentro del contenedor.';

  @override
  String get quietCauseConsoleOff => 'El dispositivo de consola del contenedor está desactivado (console: 0).';

  @override
  String get quietCauseLoginPrompt =>
      'Una solicitud de inicio de sesión mostrada antes de conectarte no vuelve a aparecer. Pulsa Enter para verla.';

  @override
  String get quietCauseNoTty =>
      'El contenedor no tiene terminales (tty: 0). Configura tty con un valor de al menos 1 o usa el modo de consola “shell”.';

  @override
  String get quietCauseNotConfirmed =>
      'El servidor todavía no ha confirmado el inicio de sesión en la consola. Esto apunta a la conexión, no al contenedor. Intenta reconectar.';

  @override
  String get quietCauseShell =>
      'El modo de consola “shell” suele mostrar un prompt enseguida. Puede que la shell esté ocupada o esperando una entrada.';

  @override
  String get quietCauseTtyGetty =>
      'Si Enter no ayuda: el modo de consola “tty” necesita un servicio de inicio de sesión (getty) en tty1 dentro del contenedor. Algunas plantillas mínimas no lo tienen.';

  @override
  String quietConsoleSettings(String mode, int tty, int console) {
    return 'Modo de consola: $mode · tty: $tty · console: $console';
  }

  @override
  String get ram => 'RAM';

  @override
  String get ramLastHour => 'RAM · última hora';

  @override
  String get recentActivity => 'Actividad reciente';

  @override
  String get refresh => 'Recargar';

  @override
  String get refreshHint => 'Con qué frecuencia se recargan las pantallas abiertas';

  @override
  String get refreshOff => 'Desactivada';

  @override
  String get refreshTitle => 'Recarga automática';

  @override
  String get rememberPassword => 'Recordar contraseña';

  @override
  String get rememberPasswordHint =>
      'Se guarda cifrada en este dispositivo. Consejo: los tokens de API son la opción más segura.';

  @override
  String get remove => 'Quitar';

  @override
  String get removeFavorite => 'Quitar de favoritos';

  @override
  String get removeInterfaceBody => 'El invitado pierde esta conexión de red de inmediato o tras el próximo reinicio.';

  @override
  String removeInterfaceTitle(String key) {
    return '¿Quitar $key?';
  }

  @override
  String get repeatPassword => 'Repetir contraseña';

  @override
  String get required => 'Obligatorio';

  @override
  String resizeDiskTitle(String disk, String name) {
    return 'Ampliar $disk de $name';
  }

  @override
  String get resizeLxcHint =>
      'Los discos solo pueden crecer, nunca reducirse. Proxmox amplía automáticamente el sistema de archivos del contenedor.';

  @override
  String get resizeVmHint =>
      'Los discos solo pueden crecer, nunca reducirse. Después, amplía la partición y el sistema de archivos dentro de la VM.';

  @override
  String get resources => 'Recursos';

  @override
  String get restore => 'Restaurar';

  @override
  String get restoreAsNew => 'Nueva instancia';

  @override
  String get restoreBackup => 'Restaurar copia';

  @override
  String restoreDone(int vmid) {
    return 'Copia restaurada en $vmid';
  }

  @override
  String get restoreFromArchiveHint => 'Elige el destino y las opciones en la página siguiente.';

  @override
  String get restoreNeedsGuest => 'La instancia ya no existe. Restáurala desde la interfaz web de Proxmox.';

  @override
  String get restoreNeedsStop => 'La instancia debe estar detenida para poder reemplazarla.';

  @override
  String get restoreOverwriteAction => 'Reemplazar por la copia';

  @override
  String restoreOverwriteBody(String date) {
    return 'El estado actual se reemplaza por la copia de seguridad seleccionada ($date). Esta acción no se puede deshacer.';
  }

  @override
  String restoreOverwriteTitle(String name) {
    return '¿Reemplazar $name?';
  }

  @override
  String get restoreReplace => 'Reemplazar';

  @override
  String restoreReplaceHint(String code) {
    return '$code se sobrescribe con la copia de seguridad. Sus discos actuales se eliminan.';
  }

  @override
  String get restoreTarget => 'Restaurar como';

  @override
  String restoreTitle(int vmid) {
    return 'Restaurar copia en $vmid';
  }

  @override
  String get retention => 'Retención';

  @override
  String get retentionEmpty => 'Define al menos un valor o elige “Conservar todas”.';

  @override
  String get retentionFromStorage => 'Ajustes del almacenamiento';

  @override
  String get retentionHint =>
      'Las reglas de retención determinan qué copias antiguas elimina Proxmox después de cada ejecución.';

  @override
  String get retentionKeepAll => 'Conservar todas';

  @override
  String get retentionOwn => 'Retención propia para este trabajo';

  @override
  String get retry => 'Reintentar';

  @override
  String get rollback => 'Revertir';

  @override
  String get rollbackBody =>
      'Se pierden todos los cambios hechos desde esta instantánea. Si el invitado está en ejecución, se detiene para revertirlo.';

  @override
  String rollbackDone(String snapshot) {
    return 'Revertido a $snapshot';
  }

  @override
  String get rollbackHint => 'Volver a este estado';

  @override
  String rollbackTitle(String name, String snapshot) {
    return '¿Revertir $name a $snapshot?';
  }

  @override
  String get rootDisk => 'Almacenamiento del disco raíz';

  @override
  String get rootPassword => 'Contraseña de root';

  @override
  String get rstActive => 'Reiniciando…';

  @override
  String rstBlockAccess(String privilege, String path) {
    return 'Esta sesión no puede reiniciarlo. Un administrador puede conceder el privilegio $privilege para $path en Proxmox, en Datacenter → Permissions.';
  }

  @override
  String get rstBlockBusy =>
      'Se están instalando paquetes en él o un programa pide no apagar. Reiniciar ahora podría dañar el sistema.';

  @override
  String rstBlockLock(String lock) {
    return 'Bloqueado por Proxmox ($lock). Espera a que termine la operación.';
  }

  @override
  String get rstBlockOther => 'Aquí ya hay un reinicio en curso.';

  @override
  String get rstBlockStopped => 'No está en ejecución, así que no hay nada que reiniciar.';

  @override
  String rstBlockUpdate(String names) {
    return 'Se están instalando actualizaciones: $names. Espera a que termine.';
  }

  @override
  String get rstBody =>
      'El sistema se apaga de forma ordenada y vuelve a arrancar. Sus servicios no estarán disponibles durante un momento. No se fuerza nada.';

  @override
  String get rstBodyCt =>
      'El contenedor se apaga de forma ordenada y vuelve a arrancar. Sus servicios no estarán disponibles un momento. No se fuerza nada: si no se apaga, decides tú qué hacer.';

  @override
  String get rstCanClose => 'Puedes cerrar esto. El estado sigue visible en la página del sistema.';

  @override
  String get rstCheckAgain => 'Comprobar de nuevo';

  @override
  String get rstChecking => 'Comprobando qué está en ejecución…';

  @override
  String get rstConsent => 'Reiniciar de todos modos e interrumpirlo';

  @override
  String get rstDone => 'Reiniciado';

  @override
  String rstDoneHint(String name) {
    return '$name ha vuelto. El reinicio está confirmado.';
  }

  @override
  String get rstFailed => 'No reiniciado';

  @override
  String get rstFailedHint => 'El reinicio no ha funcionado.';

  @override
  String get rstForce => 'Forzar apagado y reiniciar…';

  @override
  String rstForceBody(String name) {
    return 'Es como desenchufarlo: se pierde lo que $name no haya guardado y las bases de datos pueden dañarse. Después Proxmox lo vuelve a arrancar.';
  }

  @override
  String get rstForceNow => 'Forzar apagado y reiniciar ahora';

  @override
  String get rstGuestsBusy =>
      'Se está instalando software en un contenedor que contiene. Un reinicio lo interrumpiría.';

  @override
  String get rstHangs => 'El contenedor no se apaga';

  @override
  String rstHangsHint(String name) {
    return '$name seguía en ejecución en la última comprobación; no se ha forzado nada. Mientras el reinicio espera, Proxmox bloquea el contenedor para otras operaciones, como las copias de seguridad.';
  }

  @override
  String rstInhibited(String name) {
    return '«$name» pide no apagar ahora mismo.';
  }

  @override
  String get rstKeepWaiting => 'Seguir esperando';

  @override
  String rstManaged(String names) {
    return 'Con alta disponibilidad. El clúster decide si se mueven o se reinician: $names';
  }

  @override
  String get rstNodeBody =>
      'Proxmox apaga las instancias en ejecución y reinicia el host. Las que no se apaguen a tiempo (normalmente 3 minutos) las detiene Proxmox por la fuerza. Después arranca las instancias marcadas para iniciar con el sistema. Hasta entonces, nada de lo que contiene estará disponible.';

  @override
  String get rstNotRestarted => 'Probablemente no reiniciado';

  @override
  String get rstNotRestartedHint =>
      'No hubo una respuesta clara y el sistema siguió funcionando. La solicitud no se volvió a enviar.';

  @override
  String get rstNow => 'Reiniciar ahora';

  @override
  String get rstOffline => 'Reiniciando…';

  @override
  String get rstOfflineHint =>
      'Se perdió la conexión. Es normal durante un reinicio. La app sigue comprobando y te avisa cuando el sistema vuelva.';

  @override
  String get rstOverdue =>
      'Está tardando más de lo normal. La app sigue comprobando. Si no pasa nada, revisa el propio equipo: pantalla, corriente, red.';

  @override
  String get rstQuorum =>
      'Sin este nodo, es probable que el clúster pierda su mayoría. Hasta que vuelva, los demás nodos no podrán iniciar ni cambiar nada.';

  @override
  String get rstRecheck => 'La situación ha cambiado desde la comprobación. Revísala de nuevo.';

  @override
  String get rstRequesting => 'Solicitando el reinicio…';

  @override
  String get rstSignIn => 'Inicia sesión para ver el resultado';

  @override
  String get rstSignInHint =>
      'La contraseña de este host SSH no está guardada, por lo que la app no puede comprobarlo por sí sola.';

  @override
  String get rstStayedOff => 'Se apagó, pero no volvió a arrancar';

  @override
  String rstStayedOffHint(String name) {
    return '$name está apagado. Sus últimas tareas en Proxmox muestran el motivo. Puedes iniciarlo en su página.';
  }

  @override
  String rstStaysOff(String names) {
    return 'Estas no volverán a arrancar por sí solas: $names';
  }

  @override
  String rstStaysOffUnknown(String names) {
    return 'No se pudo comprobar si estas volverán a arrancar: $names';
  }

  @override
  String get rstStopping => 'Apagándose…';

  @override
  String get rstStoppingHint => 'Los servicios se detienen de forma ordenada y después vuelve a arrancar.';

  @override
  String get rstStoppingNodeHint => 'Primero se apagan las instancias. Puede tardar varios minutos.';

  @override
  String rstTarget(String name) {
    return 'Se solicita el reinicio de $name.';
  }

  @override
  String rstTasks(String tasks) {
    return 'En ejecución ahora: $tasks';
  }

  @override
  String get rstTasksPartly =>
      'Es posible que esta sesión no vea todas las tareas en curso. Asegúrate de que no haya ninguna copia de seguridad ni migración en marcha.';

  @override
  String rstTitle(String name) {
    return '¿Reiniciar $name?';
  }

  @override
  String get rstUnreachable => 'Aún no está accesible';

  @override
  String get rstUnreachableHint =>
      'El sistema se desconectó y no volvió mientras la app comprobaba. Revisa el propio equipo: pantalla, corriente, red.';

  @override
  String get rstWithdraw => 'Cancelar el reinicio';

  @override
  String get rstWithdrawn => 'Reinicio cancelado';

  @override
  String rstWithdrawnHint(String name) {
    return 'Antes ya se pidió a $name que se apagara, por lo que aún podría apagarse más tarde. La app no volvería a arrancarlo por sí sola.';
  }

  @override
  String runningCount(int count) {
    return 'Activas: $count';
  }

  @override
  String get saConnections => 'Conexiones';

  @override
  String get saEmpty =>
      'Configura tu primera conexión: a un servidor, un NAS, una nube o una carpeta de este teléfono.';

  @override
  String get saProxmoxHint => 'Añade nodos, contenedores, VM, carga y copias de seguridad';

  @override
  String get saSystemsEmpty => 'Aquí aparecen los sistemas a los que accedes por SSH.';

  @override
  String get sameStorage => 'El mismo almacenamiento que el origen';

  @override
  String get save => 'Guardar';

  @override
  String get saveAndTest => 'Probar y guardar';

  @override
  String get saveChanges => 'Guardar cambios';

  @override
  String saveConfigTitle(String name) {
    return 'Guardar la configuración de $name';
  }

  @override
  String saveInterfaceTitle(String key, String name) {
    return 'Guardar $key de $name';
  }

  @override
  String get savedCommands => 'Comandos guardados';

  @override
  String get savedCommandsEmpty => 'Aún no hay comandos guardados.';

  @override
  String get savedCommandsHint => 'El comando solo se escribe, nunca se ejecuta. Revísalo; eres tú quien pulsa Enter.';

  @override
  String get schedulePresetDaily => 'Cada día 03:00';

  @override
  String get schedulePresetSixHours => 'Cada 6 h';

  @override
  String get schedulePresetWeekdays => 'Lun–vie 03:00';

  @override
  String get schedulePresetWeekly => 'Domingos 03:00';

  @override
  String get seabiosHint => 'BIOS clásica; funciona con casi cualquier sistema operativo';

  @override
  String get searchTemplates => 'Buscar plantillas';

  @override
  String secondsShort(int seconds) {
    return '$seconds s';
  }

  @override
  String get secretRequired => 'Introduce el secreto del token';

  @override
  String get secretsStoredLocally =>
      'Las credenciales se guardan cifradas solo en este dispositivo y se envían exclusivamente a este servidor.';

  @override
  String serverAdded(String name) {
    return 'Servidor $name añadido';
  }

  @override
  String get serverChangedAbort => 'El servidor activo ha cambiado. No se hizo nada.';

  @override
  String get serverNameHelper => 'Opcional – por defecto, el nombre del clúster o del nodo';

  @override
  String get serverNameLabel => 'Nombre visible';

  @override
  String get serverSaved => 'Servidor guardado';

  @override
  String get serversTitle => 'Servidores';

  @override
  String get sessionConnecting => 'Conectando…';

  @override
  String sessionConnectingTo(String name) {
    return 'Conectando con $name…';
  }

  @override
  String get sessionLoginRequired => 'Es necesario iniciar sesión';

  @override
  String get sessionOffline => 'Sin conexión';

  @override
  String get settingsAbout => 'Acerca de';

  @override
  String get settingsAppUpdates => 'Actualizaciones de la app';

  @override
  String get settingsAppearance => 'Apariencia';

  @override
  String get settingsData => 'Datos';

  @override
  String get settingsGeneral => 'General';

  @override
  String get settingsSecurity => 'Seguridad';

  @override
  String get shAdd => 'Añadir conexión';

  @override
  String get shAddressInvalid => 'Esta dirección no es válida';

  @override
  String get shAllGood => 'Todo funciona: la conexión, el inicio de sesión y los archivos.';

  @override
  String get shAppPassword => 'Contraseña de aplicación';

  @override
  String get shAppPasswordHelp => 'En Nextcloud, en Ajustes › Seguridad. Ahí puedes retirarla cuando quieras.';

  @override
  String get shBrowser => 'Iniciar sesión en el navegador';

  @override
  String get shBrowserHint =>
      'Nextcloud crea entonces una contraseña solo para esta app, también con doble factor. La app nunca ve tu contraseña real.';

  @override
  String get shBrowserPinned =>
      'Tu navegador no conoce este certificado y te avisará. Compáralo allí con la huella que confirmaste antes de escribir tu contraseña. O crea tú mismo una contraseña de aplicación en Nextcloud e introdúcela aquí.';

  @override
  String get shBrowserWaiting => 'Esperando a que permitas el acceso en el navegador…';

  @override
  String get shByHand => 'Introducir una contraseña de aplicación';

  @override
  String get shCertConfirmed => 'Certificado que confirmaste';

  @override
  String get shCertForget => 'Olvidar certificado';

  @override
  String get shConnectSave => 'Conectar y guardar';

  @override
  String get shDavAddress => 'Dirección';

  @override
  String get shDavAddressHelp => 'En Nextcloud basta con la dirección que abres en el navegador.';

  @override
  String get shDelete => 'Eliminar conexión';

  @override
  String get shDeleteBody =>
      'Solo desaparece la conexión guardada en esta app, con su contraseña. No se borra ningún archivo.';

  @override
  String get shDeleteDevice => 'Quitar carpeta';

  @override
  String get shDeleteDeviceBody => 'La app devuelve su acceso a esta carpeta. Los archivos se quedan donde están.';

  @override
  String get shDiagnose => 'Comprobar conexión';

  @override
  String get shDomain => 'Dominio';

  @override
  String get shDomainHelp => 'Solo para cuentas de un dominio de Windows';

  @override
  String get shEdit => 'Editar conexión';

  @override
  String get shEncrypted => 'Solo con cifrado';

  @override
  String get shEncryptedHint =>
      'Rechaza servidores sin cifrado SMB 3. Sin esta opción, el contenido siempre está protegido contra cambios y se cifra si el servidor puede.';

  @override
  String get shErrAccount => 'La cuenta no puede iniciar sesión';

  @override
  String get shErrAccountHint =>
      'Está bloqueada, desactivada o hay que cambiar antes la contraseña. Solo se arregla en el servidor.';

  @override
  String get shErrBusy => 'Demasiados intentos';

  @override
  String get shErrBusyHint => 'El servidor pide esperar. Inténtalo de nuevo en unos minutos.';

  @override
  String get shErrCert => 'Certificado no fiable';

  @override
  String get shErrCertHint =>
      'No es el que confirmaste, o nadie responde por él. Si no lo cambiaste tú, no te conectes. Puedes verlo en los ajustes de la conexión.';

  @override
  String get shErrFolder => 'No se puede acceder a la carpeta';

  @override
  String get shErrFolderHint =>
      'Se movió o eliminó, falta la tarjeta o Android retiró el permiso. Elige la carpeta de nuevo.';

  @override
  String get shErrForbidden => 'Sin acceso';

  @override
  String get shErrForbiddenHint => 'El inicio de sesión funcionó, pero este usuario no puede abrirlo.';

  @override
  String get shErrGuest => 'Solo como invitado';

  @override
  String get shErrGuestHint =>
      'El servidor no conoce a este usuario y te dejaría entrar como invitado, sin protección. Revisa el nombre.';

  @override
  String get shErrLostHint => 'La conexión se interrumpió. Inténtalo de nuevo.';

  @override
  String get shErrMaintenance => 'El servidor está en mantenimiento';

  @override
  String get shErrMaintenanceHint => 'Inténtalo de nuevo cuando termine.';

  @override
  String get shErrMissing => 'No encontrado en el servidor';

  @override
  String get shErrMissingHint => 'El recurso o la dirección no existe en el servidor. Revisa cómo está escrito.';

  @override
  String get shErrMoved => 'El servidor envía la app a otro sitio';

  @override
  String get shErrMovedHint =>
      'La app no lo sigue, para que tu contraseña solo llegue a la dirección que escribiste. Escribe la dirección final.';

  @override
  String get shErrOld => 'Solo SMB 1';

  @override
  String get shErrOldHint =>
      'Este servidor solo ofrece el antiguo SMB 1, que no es seguro. Activa SMB 2 o 3 en el servidor.';

  @override
  String get shErrPassword => 'Se necesita la contraseña';

  @override
  String get shErrPasswordHint => 'No hay contraseña guardada para esta conexión.';

  @override
  String get shErrPlain => 'El servidor no cifra';

  @override
  String get shErrPlainHint =>
      'Pediste cifrado, pero este servidor no lo ofrece. Actívalo allí o cámbialo en esta conexión.';

  @override
  String get shErrService => 'Allí responde otra cosa';

  @override
  String get shErrServiceHint =>
      'El servidor es accesible, pero no habla este protocolo. Revisa la dirección y el puerto.';

  @override
  String get shErrSignInHint => 'El servidor rechaza este usuario con esta contraseña.';

  @override
  String get shErrTampered => 'Algo se modificó por el camino';

  @override
  String get shErrTamperedHint =>
      'Una respuesta no llevaba la firma correcta. La app cerró la conexión. Si se repite, puede que alguien esté interfiriendo.';

  @override
  String get shErrUnsafe => 'No es posible una conexión segura';

  @override
  String get shErrUnsafeHint => 'La app y el servidor no acordaron un método seguro. La app no acepta menos.';

  @override
  String shExists(String name) {
    return '$name ya está configurado';
  }

  @override
  String shFactEncrypted(String dialect) {
    return '$dialect, cifrado';
  }

  @override
  String shFactOpen(String dialect) {
    return '$dialect, sin ninguna protección (invitado)';
  }

  @override
  String shFactSigned(String dialect) {
    return '$dialect, protegido contra cambios, pero sin cifrar';
  }

  @override
  String get shFindAgain => 'Buscar de nuevo';

  @override
  String get shFindAway =>
      'La app solo busca en tus sistemas Proxmox si llega a Proxmox por una dirección privada, en casa o por VPN.';

  @override
  String shFindCount(int count) {
    return '$count en Proxmox';
  }

  @override
  String get shFindKnown => 'ya configurado';

  @override
  String get shFindNone => 'Nada encontrado en Proxmox. Introduce tú la dirección.';

  @override
  String get shFindNoneCloud => 'Nada encontrado en Proxmox. Introduce la dirección que abres en el navegador.';

  @override
  String get shFindRunning => 'Comprobando tus sistemas Proxmox en marcha…';

  @override
  String get shFindUnsure => 'Sin confirmar: comprueba antes el certificado';

  @override
  String get shFolderAgain => 'Elegir la carpeta de nuevo';

  @override
  String get shFolderOther =>
      'Esta carpeta es de otra app. Elige una del almacenamiento interno, una tarjeta o una unidad USB.';

  @override
  String get shGroup => 'Recursos y nubes';

  @override
  String get shGroupDevice => 'Este teléfono';

  @override
  String get shGuest => 'Sin usuario (invitado)';

  @override
  String get shGuestHint =>
      'Los invitados no tienen protección: cualquiera en la misma red podría leer o cambiar lo que se envía. Solo para archivos que ya son públicos.';

  @override
  String get shHomeEmpty =>
      'Gestiona aquí los archivos de tus servidores, NAS y nube, y carpetas de este teléfono: por SSH, SMB, WebDAV o Proxmox.';

  @override
  String get shHttpsOnly => 'Solo https://; si no, cualquiera en el camino podría leer tu contraseña.';

  @override
  String get shKindDav => 'Nextcloud o WebDAV';

  @override
  String get shKindDavHint => 'Almacenamiento en la nube por HTTPS';

  @override
  String get shKindDevice => 'Carpeta de este teléfono';

  @override
  String get shKindDeviceHint => 'La eliges en Android. La app no ve nada más.';

  @override
  String get shKindProxmox => 'Sistema Proxmox (SSH)';

  @override
  String get shKindProxmoxHint => 'Nodo, máquina virtual o contenedor';

  @override
  String get shKindSmb => 'Recurso compartido (SMB)';

  @override
  String get shKindSmbHint => 'NAS, Samba o Windows';

  @override
  String get shKindSsh => 'Servidor SSH (manual)';

  @override
  String get shKindSshHint => 'Archivos y terminal de un servidor Linux, NAS o VPS';

  @override
  String get shMore => 'Más opciones';

  @override
  String shNameNotHere(String chars) {
    return 'No es posible en este sistema: $chars, nombres como CON, ni un punto o espacio al final';
  }

  @override
  String get shNeedsPassword => 'Sin contraseña guardada no es posible sincronizar en segundo plano.';

  @override
  String get shNoTrash => 'Aquí no hay una papelera que esta app pueda usar. Lo eliminado se pierde.';

  @override
  String get shNoTrashCloud =>
      'La app no puede saber si el servidor guarda lo eliminado en su propia papelera. No cuentes con ello.';

  @override
  String get shPassword => 'Contraseña';

  @override
  String get shPlaceRoot => 'Todos los archivos';

  @override
  String get shPlaceShares => 'Todos los recursos';

  @override
  String get shSaveAnyway => 'Guardar sin conexión';

  @override
  String get shSaved => 'Conexión guardada';

  @override
  String get shServer => 'Servidor';

  @override
  String get shShares => 'Otros recursos';

  @override
  String get shSharesHelp => 'Nombres separados por comas, si el servidor no los muestra';

  @override
  String get shSmbAddressHelp =>
      'Nombre o dirección, también como \\\\nas\\recurso. Tras iniciar sesión verás todos los recursos compartidos.';

  @override
  String get shStepCertificate => 'Certificado';

  @override
  String get shStepFiles => 'Se listan los archivos';

  @override
  String get shStepSafe => 'Conexión segura acordada';

  @override
  String get shStepService => 'WebDAV responde';

  @override
  String get shUser => 'Nombre de usuario';

  @override
  String get shWhat => '¿Qué quieres añadir?';

  @override
  String get sharedStorage => 'Almacenamiento compartido';

  @override
  String get showAll => 'Mostrar todo';

  @override
  String get showInstances => 'Mostrar instancias';

  @override
  String get showMore => 'Mostrar más';

  @override
  String get showPassword => 'Mostrar';

  @override
  String get size => 'Tamaño';

  @override
  String get smartFailing => 'Bajo el límite';

  @override
  String get smartNone => 'Esta unidad no ofrece valores SMART o la cuenta no puede leerlos.';

  @override
  String smartRow(String value, String worst, String limit) {
    return 'Valor $value · peor $worst · límite $limit';
  }

  @override
  String get smartTitle => 'Valores SMART';

  @override
  String get snapshotBase => 'base actual';

  @override
  String snapshotCreateTitle(String snapshot, String name) {
    return 'Instantánea $snapshot de $name';
  }

  @override
  String snapshotCreated(String snapshot) {
    return 'Instantánea $snapshot creada';
  }

  @override
  String snapshotDeleted(String snapshot) {
    return 'Instantánea $snapshot eliminada';
  }

  @override
  String get snapshots => 'Instantáneas';

  @override
  String get sockets => 'Sockets de CPU';

  @override
  String get socketsHint => 'Normalmente 1';

  @override
  String get sortBy => 'Ordenar';

  @override
  String get sortCpu => 'Uso de CPU';

  @override
  String get sortFavorites => 'Ordenar favoritos';

  @override
  String get sortFavoritesHint => 'Arrastra el tirador o usa la flecha para mover una entrada.';

  @override
  String get sortId => 'ID';

  @override
  String get sortMemory => 'Uso de memoria';

  @override
  String get sortName => 'Nombre';

  @override
  String get sourceCode => 'Código fuente';

  @override
  String get sourceCodeHint => 'GitHub · Apache-2.0';

  @override
  String get spaceFull => 'Casi lleno';

  @override
  String get spaceMayNotFit => 'Puede que la próxima no quepa';

  @override
  String get spaceNearlyFull => 'Queda poco espacio';

  @override
  String get sshAddHost => 'Añadir host SSH';

  @override
  String get sshAddHostHint => 'SSH directo con contraseña o clave';

  @override
  String get sshAddressManual => 'Introducir otra dirección';

  @override
  String get sshAuthFailedHint =>
      'El servidor rechazó el usuario, la contraseña o la clave. Muchos sistemas solo admiten «root» con clave: usa entonces una clave u otro usuario.';

  @override
  String get sshAuthentication => 'Inicio de sesión';

  @override
  String get sshConnect => 'Conectar';

  @override
  String get sshConnection => 'Conexión';

  @override
  String get sshConnectionHint =>
      'Comprueba el nombre de host, el puerto y la red. SSH debe ser accesible desde este teléfono (p. ej. por VPN).';

  @override
  String get sshDelete => 'Eliminar la conexión SSH';

  @override
  String sshDeleteContainers(String names) {
    return 'Estos contenedores se abren por ella y pierden esta vía: $names.';
  }

  @override
  String sshDeleteHostTitle(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String get sshDeleteOnly =>
      'Solo se elimina la conexión guardada en esta app. En el servidor no se borra nada: ni archivos, ni contenedores, ni máquinas virtuales.';

  @override
  String get sshDeleteSecrets =>
      'La contraseña, la clave y la clave de host recordada se eliminan de este dispositivo.';

  @override
  String sshDeleteSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Terminan $count sesiones de terminal.',
      one: 'Termina 1 sesión de terminal.',
    );
    return '$_temp0';
  }

  @override
  String sshDeleteSystems(String systems) {
    return 'Se usa para: $systems. La próxima vez elegirás allí una conexión nueva.';
  }

  @override
  String sshDeleteTabs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se cierran $count pestañas abiertas del gestor de archivos.',
      one: 'Se cierra 1 pestaña abierta del gestor de archivos.',
    );
    return '$_temp0';
  }

  @override
  String sshDeleteTransfers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transferencias no han terminado y se detienen.',
      one: '1 transferencia no ha terminado y se detiene.',
    );
    return '$_temp0';
  }

  @override
  String sshDeleted(String name) {
    return 'Conexión $name eliminada';
  }

  @override
  String get sshDemoOnlyHint => 'Tus propios hosts SSH estarán disponibles cuando cambies a un servidor real.';

  @override
  String get sshDemoOnlyTitle => 'Modo de demostración: solo host simulado';

  @override
  String get sshDisplayName => 'Nombre visible';

  @override
  String get sshEditHost => 'Editar host SSH';

  @override
  String get sshForgetHostKey => 'Olvidar clave de host';

  @override
  String get sshForgetHostKeyBody =>
      'Hazlo solo si sabes por qué cambió la clave, p. ej. después de reinstalar el servidor. En la próxima conexión confirmarás la nueva clave.';

  @override
  String get sshForgetHostKeyTitle => '¿Olvidar la clave de host?';

  @override
  String get sshHostAddress => 'Nombre de host o dirección IP';

  @override
  String sshHostExists(String name) {
    return 'Esta conexión ya existe: $name';
  }

  @override
  String get sshHostKey => 'Clave de host';

  @override
  String sshHostKeyMismatchHint(String fingerprint) {
    return 'El servidor presentó una clave ($fingerprint) distinta de la que confirmaste. Esto puede significar un ataque. La conexión se bloqueó. Si reinstalaste el servidor, olvida la clave antigua en los ajustes del host.';
  }

  @override
  String get sshHostKeyMismatchTitle => 'La clave de host ha cambiado';

  @override
  String get sshHostKeyNotPinned => 'Aún desconocida. La confirmas en la primera conexión.';

  @override
  String get sshHostKeyRejectedHint => 'No se abrió la conexión.';

  @override
  String get sshHostKeyRejectedTitle => 'Clave de host no confirmada';

  @override
  String get sshHostKeyUnknown => 'clave de host aún sin confirmar';

  @override
  String get sshHostSaved => 'Host SSH guardado';

  @override
  String get sshKeyInvalid => 'No se puede leer la clave';

  @override
  String get sshKeyInvalidHint => 'Comprueba la clave privada y su frase de contraseña en los ajustes del host.';

  @override
  String get sshKindNode => 'Host Proxmox';

  @override
  String sshNewHostKeyBody(String address) {
    return 'Es la primera conexión con $address. El servidor presenta esta clave:';
  }

  @override
  String get sshNewHostKeyHint =>
      'Compárala con la salida de “ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub” en el servidor. Se recuerda y se comprueba en cada conexión.';

  @override
  String get sshNewHostKeyTitle => 'Clave de host desconocida';

  @override
  String sshNoRouteHint(String host) {
    return 'Este teléfono no está en la misma red que $host. En casa usa la Wi-Fi, fuera la VPN, y comprueba si la VPN cubre esta dirección.';
  }

  @override
  String get sshNoRouteTitle => 'No hay ruta a esta dirección';

  @override
  String sshNotSshHint(String host) {
    return 'Algo responde en $host, pero no es SSH. Revisa el puerto: SSH suele usar el 22 y la interfaz web de Proxmox el 8006.';
  }

  @override
  String get sshNotSshTitle => 'Esto no es un servidor SSH';

  @override
  String get sshPassphrase => 'Frase de contraseña';

  @override
  String sshPassphraseFor(String name) {
    return 'Frase de contraseña para la clave de $name';
  }

  @override
  String get sshPassphraseHint => 'Solo para claves cifradas. Déjala vacía para que se te pida al conectar.';

  @override
  String get sshPassphraseNeeded => 'Esta clave necesita su frase de contraseña';

  @override
  String sshPasswordFor(String address) {
    return 'Contraseña para $address';
  }

  @override
  String get sshPort => 'Puerto';

  @override
  String get sshPrivateKey => 'Clave privada';

  @override
  String get sshPrivateKeyHint => 'Pega la clave en formato OpenSSH o PEM (Ed25519, ECDSA o RSA).';

  @override
  String get sshPublicKeys => 'Claves públicas SSH (opcional)';

  @override
  String get sshPublicKeysHint => 'Una clave por línea, p. ej. ssh-ed25519 AAAA…';

  @override
  String get sshRefusedHint =>
      'El sistema es accesible, pero nada escucha en este puerto. Revisa el puerto y, en el propio sistema, si el servidor SSH está instalado y en marcha («systemctl status ssh»). La app no lo activa por ti.';

  @override
  String get sshRefusedTitle => 'No responde ningún servicio SSH';

  @override
  String get sshRememberPassword => 'Recordar contraseña';

  @override
  String get sshRememberPasswordHint => 'Si no, se te pedirá en cada conexión.';

  @override
  String get sshSecretKeep => 'Ya guardado. Deja el campo vacío para conservarlo.';

  @override
  String get sshSecretsStored =>
      'Las contraseñas y las claves se guardan únicamente en el almacén de claves cifrado del dispositivo.';

  @override
  String sshTimeoutHint(String host) {
    return '$host no responde. Puede estar apagado, bloqueado por un cortafuegos o faltar la VPN.';
  }

  @override
  String get sshTrustAndConnect => 'Confiar y conectar';

  @override
  String sshUnknownNameHint(String host) {
    return 'No se encontró ninguna dirección para $host. Revisa cómo está escrito o introduce la IP. Algunos nombres solo existen en casa o en la VPN.';
  }

  @override
  String get sshUnknownNameTitle => 'Este nombre es desconocido';

  @override
  String sshWhichAddress(String name) {
    return '¿Qué dirección de $name?';
  }

  @override
  String get sshWhichAddressHint => 'Elige la que este teléfono puede alcanzar, por ejemplo por la VPN.';

  @override
  String get stageCertificate => 'Comprobando el certificado…';

  @override
  String get stageFinishing => 'Terminando…';

  @override
  String get stageLogin => 'Iniciando sesión…';

  @override
  String get staleData => 'Se muestran los últimos datos conocidos; pueden estar desactualizados.';

  @override
  String staleDataSince(String time) {
    return 'Últimos datos conocidos: $time; pueden estar desactualizados.';
  }

  @override
  String get startAfterCreate => 'Iniciar después de crear';

  @override
  String get startAfterRestore => 'Iniciar después de restaurar';

  @override
  String get startBackup => 'Iniciar copia';

  @override
  String get startDownload => 'Iniciar descarga';

  @override
  String get startOnBoot => 'Iniciar al arrancar';

  @override
  String get startOnBootHint => 'Iniciar automáticamente cuando arranque el nodo';

  @override
  String get statePaused => 'En pausa';

  @override
  String get stateRunning => 'En ejecución';

  @override
  String get stateStopped => 'Detenida';

  @override
  String get stateUnknown => 'Desconocido';

  @override
  String get stepAccess => 'Acceso';

  @override
  String get stepConfirm => 'Confirmar';

  @override
  String get stepGeneral => 'General';

  @override
  String get stepMedium => 'Medio de instalación';

  @override
  String get stepNetwork => 'Red';

  @override
  String stepOf(int current, int total) {
    return 'Paso $current de $total';
  }

  @override
  String get stepResources => 'Recursos';

  @override
  String get stepSystem => 'Sistema';

  @override
  String get stepTemplate => 'Plantilla';

  @override
  String stoppedCount(int count) {
    return 'Detenidas: $count';
  }

  @override
  String get storage => 'Almacenamiento';

  @override
  String storageFree(String free, String total) {
    return '$free libres de $total';
  }

  @override
  String get storageFromBackup => 'Almacenamiento como en la copia';

  @override
  String storageLocalKind(String type) {
    return 'Almacenamiento ($type)';
  }

  @override
  String get storageLocations => 'Ubicaciones de almacenamiento';

  @override
  String get storageOpen => 'Abrir almacenamiento';

  @override
  String get storagePbs => 'Proxmox Backup Server';

  @override
  String get storageShared => 'compartido';

  @override
  String get storageTypeDir => 'Directorio';

  @override
  String get swap => 'Swap';

  @override
  String get switchServer => 'Cambiar de servidor';

  @override
  String get syAccess => 'Conservar permisos';

  @override
  String get syAccessHint => 'Si no, solo tu usuario de allí puede leer los archivos nuevos.';

  @override
  String get syAdd => 'Nueva sincronización';

  @override
  String syAlarmEmpty(String name) {
    return '$name ya no tiene archivos. ¿Está conectado el disco?';
  }

  @override
  String get syAlarmMany => 'Se borrarían muchísimos archivos. Revisa primero la lista.';

  @override
  String get syBoth => 'Ambos';

  @override
  String get syBothWays => 'Ambos sentidos';

  @override
  String get syBothWaysHint => 'Los cambios de un lado pasan al otro.';

  @override
  String get syBusy => 'Hay otra sincronización en marcha. Inténtalo en un momento.';

  @override
  String get syCharging => 'Solo mientras se carga';

  @override
  String syComparing(String a, String b) {
    return 'Comparando: $a y $b entradas hasta ahora';
  }

  @override
  String get syConfAsk => 'Preguntarme';

  @override
  String get syConfBoth => 'Conservar ambos';

  @override
  String syConfFrom(String name) {
    return 'Queda el de $name';
  }

  @override
  String get syConfKept =>
      'La versión descartada se conserva en la carpeta «.gatget-removed», salvo que elijas borrar definitivamente.';

  @override
  String get syConfNewer => 'Queda el más nuevo';

  @override
  String get syConfirm => '¿Sincronizar de verdad?';

  @override
  String get syConfirmBody => 'Esto va más allá de copiar archivos nuevos y modificados:';

  @override
  String get syConflict => 'Si un archivo cambió en ambos lados';

  @override
  String get syConflictBody => 'Estos difieren en ambos lados. ¿Qué versión queda?';

  @override
  String syConflicts(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n conflictos', one: '1 conflicto');
    return '$_temp0';
  }

  @override
  String get syDaily => 'Una vez al día';

  @override
  String get syDelForever => 'Borrarlo allí definitivamente';

  @override
  String get syDelKeep => 'Moverlo allí a «.gatget-removed»';

  @override
  String get syDelNever => 'Dejarlo en el otro lado';

  @override
  String get syDelete => 'Eliminar sincronización';

  @override
  String get syDeleteBody =>
      'Los archivos de ambos lados se quedan como están. Solo se eliminan los ajustes y el historial.';

  @override
  String get syDeletion => 'Si un archivo se borró en un lado';

  @override
  String get syDirection => 'Dirección';

  @override
  String syDoneDeleted(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n borrados', one: '1 borrado');
    return '$_temp0';
  }

  @override
  String get syDoneNothing => 'Nada que hacer';

  @override
  String syDoneTo(int n, String name) {
    return '$n a $name';
  }

  @override
  String get syEdit => 'Editar sincronización';

  @override
  String get syEmpty =>
      'Mantén iguales dos carpetas: en este teléfono, un NAS, una nube o un servidor. No se borra nada salvo que lo elijas.';

  @override
  String syEveryHours(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: 'Cada $n horas', one: 'Cada hora');
    return '$_temp0';
  }

  @override
  String syEveryMinutes(int n) {
    return 'Cada $n minutos';
  }

  @override
  String get syExchange => 'Reemplazar archivos grandes modificados';

  @override
  String get syExchangeHint =>
      'Por encima de 8 MiB no se puede sobrescribir con seguridad. Uno nuevo ocupa su lugar: propietario y permisos se conservan, las listas de acceso (ACL) no.';

  @override
  String get syExclude => 'Omitir';

  @override
  String get syExcludeHelp => 'Uno por línea, p. ej. *.tmp, cache/ o fotos/raw/*';

  @override
  String get syFilter => 'Qué se incluye';

  @override
  String get syFolderA => 'Primera carpeta';

  @override
  String get syFolderB => 'Segunda carpeta';

  @override
  String get syForAll => 'Para todos';

  @override
  String get syHidden => 'Incluir archivos ocultos';

  @override
  String get syHistory => 'Historial';

  @override
  String get syLater => 'Después';

  @override
  String get syMaxSize => 'Archivo más grande (MiB)';

  @override
  String get syNested => 'Una carpeta está dentro de la otra. Elige dos separadas.';

  @override
  String get syNever => 'Solo cuando lo pida';

  @override
  String get syNeverRan => 'Aún sin sincronizar';

  @override
  String get syNoFolders => 'No hay carpetas aquí';

  @override
  String get syNoLimit => 'Vacío: sin límite';

  @override
  String get syNotWhole => 'Elige una carpeta, no todo el contenido.';

  @override
  String get syNothing => 'No hay nada que hacer.';

  @override
  String get syNow => 'Sincronizar';

  @override
  String syNowOf(String name) {
    return 'Sincronizar $name';
  }

  @override
  String get syOneWay => 'Un sentido';

  @override
  String get syOneWayHint => 'La primera carpeta es el original y nunca se modifica.';

  @override
  String syOnlyOpen(String name) {
    return 'Se accede a $name a través de su servidor Proxmox. Solo funciona con la app abierta y ese servidor activo.';
  }

  @override
  String syPairs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n pares de carpetas',
      one: '1 par de carpetas',
    );
    return '$_temp0';
  }

  @override
  String syPlanBoth(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n archivos se conservan en ambas versiones',
      one: '1 archivo se conserva en ambas versiones',
    );
    return '$_temp0';
  }

  @override
  String syPlanChanged(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n archivos modificados a $name',
      one: '1 archivo modificado a $name',
    );
    return '$_temp0';
  }

  @override
  String syPlanCompare(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Se comparan $n archivos del mismo tamaño',
      one: 'Se compara 1 archivo del mismo tamaño',
    );
    return '$_temp0';
  }

  @override
  String syPlanDeleted(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Se borrarán $n archivos en $name',
      one: 'Se borrará 1 archivo en $name',
    );
    return '$_temp0';
  }

  @override
  String syPlanMoved(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n archivos pasan a «.gatget-removed» en $name',
      one: '1 archivo pasa a «.gatget-removed» en $name',
    );
    return '$_temp0';
  }

  @override
  String syPlanNew(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n archivos nuevos a $name',
      one: '1 archivo nuevo a $name',
    );
    return '$_temp0';
  }

  @override
  String get syPreview => 'Vista previa';

  @override
  String syProgress(String done, String total) {
    return '$done de $total';
  }

  @override
  String get sySchedule => 'Automáticamente';

  @override
  String get syScheduleHint =>
      'Android decide cuándo exactamente. Una ejecución puede durar diez minutos; la siguiente continúa. Nada alarmante, ni conflictos ni contraseñas se deciden sin ti.';

  @override
  String get syScheduled => 'programada';

  @override
  String get syStop => 'Detener';

  @override
  String get syStopAlarm => 'Te espera: algo parece ir mal';

  @override
  String get syStopCancelled => 'Detenida';

  @override
  String get syStopGone => 'Falta una carpeta';

  @override
  String get syStopLost => 'Se cortó la conexión; la próxima vez continúa';

  @override
  String get syStopNoHost => 'Falta la conexión o su servidor no está activo';

  @override
  String get syStopOffline => 'No accesible';

  @override
  String get syStopSignIn => 'Hay que iniciar sesión';

  @override
  String get syStopTooMany => 'Más de 200 000 archivos; elige una carpeta menor';

  @override
  String get syStopTrust => 'El servidor se identifica de otra forma';

  @override
  String get sySwap => 'Intercambiar carpetas';

  @override
  String get syTBroken =>
      'Se sobrescribió solo en parte al interrumpirse una ejecución y ahora no se puede reparar. No se toca en ningún lado.';

  @override
  String get syTChanged => 'Cambió entretanto; la próxima vez';

  @override
  String get syTDamaged => 'No llegó intacto y se descartó';

  @override
  String get syTFailed => 'Falló';

  @override
  String get syTKind => 'Aquí un archivo, allí una carpeta';

  @override
  String get syTLarge => 'Modificado y de más de 8 MiB; véase «Reemplazar archivos grandes modificados»';

  @override
  String get syTLink => 'Un enlace; no se sigue ni se copia';

  @override
  String get syTName => 'El otro lado no permite este nombre';

  @override
  String get syTPermission => 'Sin permiso';

  @override
  String get syTSameName => 'Otro nombre solo difiere en mayúsculas y minúsculas';

  @override
  String get syTUnreadable => 'No se puede leer';

  @override
  String get syTab => 'Sincronizar';

  @override
  String syTrouble(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n omitidos', one: '1 omitido');
    return '$_temp0';
  }

  @override
  String get syUnmetered => 'No con datos móviles';

  @override
  String get syUseFolder => 'Usar esta carpeta';

  @override
  String syUsedBy(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n sincronizaciones dejarán de funcionar',
      one: '1 sincronización dejará de funcionar',
    );
    return '$_temp0';
  }

  @override
  String get syVerify => 'Comprobar cada archivo tras copiarlo';

  @override
  String get syVerifyHint => 'Vuelve a leer lo que llegó. Eso consume la misma cantidad de datos otra vez.';

  @override
  String get syVpnHint => 'Lo que solo se alcanza por la VPN de esta app se sincroniza mientras la app está abierta.';

  @override
  String get syWeekly => 'Una vez a la semana';

  @override
  String get syWhere => '¿Dónde está la carpeta?';

  @override
  String get systemsHint => 'Buscar nombre, ID, etiqueta o nodo';

  @override
  String get takeSnapshot => 'Crear instantánea';

  @override
  String takeSnapshotOf(String name) {
    return 'Instantánea de $name';
  }

  @override
  String get tapBackupToRestore => 'Toca una copia para restaurarla.';

  @override
  String get targetStorage => 'Almacenamiento de destino';

  @override
  String get taskAptUpdate => 'Actualizar listas de paquetes';

  @override
  String get taskBackup => 'Copia de seguridad';

  @override
  String get taskClone => 'Clonar';

  @override
  String get taskConsole => 'Consola';

  @override
  String get taskContinuesInBackground => 'La tarea sigue ejecutándose en el servidor aunque cierres esto.';

  @override
  String get taskCreate => 'Crear';

  @override
  String get taskDestroy => 'Eliminar';

  @override
  String get taskEndedUnknown => 'Terminó sin resultado – revisa el registro';

  @override
  String taskFailed(String title, String exit) {
    return '$title – error: $exit';
  }

  @override
  String taskFailedStatus(String status) {
    return 'Error: $status';
  }

  @override
  String taskFailedTitle(String title) {
    return '$title: error';
  }

  @override
  String get taskLog => 'Registro de la tarea';

  @override
  String get taskLogEmpty => 'El registro aún está vacío.';

  @override
  String get taskMigrate => 'Migrar';

  @override
  String get taskOk => 'Completada correctamente';

  @override
  String get taskReboot => 'Reiniciar';

  @override
  String get taskRestore => 'Restaurar';

  @override
  String get taskResult => 'Resultado';

  @override
  String get taskResume => 'Reanudar';

  @override
  String get taskRollback => 'Revertir a instantánea';

  @override
  String get taskRunning => 'En curso…';

  @override
  String get taskShutdown => 'Apagar';

  @override
  String get taskSnapshot => 'Instantánea';

  @override
  String get taskStart => 'Iniciar';

  @override
  String get taskStartAll => 'Iniciar todas';

  @override
  String taskStillRunning(String title) {
    return '$title: sigue en curso en el servidor';
  }

  @override
  String get taskStop => 'Detener';

  @override
  String get taskStopAll => 'Detener todas';

  @override
  String taskSucceeded(String title) {
    return '$title: listo';
  }

  @override
  String taskSucceededWithWarnings(String title) {
    return '$title: listo, con advertencias – revisa el registro de la tarea';
  }

  @override
  String get taskSuspend => 'Pausar';

  @override
  String get taskType => 'Tipo';

  @override
  String taskUnknown(String title) {
    return '$title: resultado desconocido, revisa el registro de la tarea';
  }

  @override
  String taskWarnings(String status) {
    return 'Completada con advertencias: $status';
  }

  @override
  String get tasksHistoryNote =>
      'Muestra las tareas que Proxmox conserva en su lista de tareas recientes (y, con un filtro de nodo, el historial de tareas de ese nodo).';

  @override
  String get tasksTitle => 'Tareas';

  @override
  String get template => 'Plantilla';

  @override
  String get templatesTab => 'Plantillas de contenedor';

  @override
  String get terminalCloseSession => 'Terminar sesión';

  @override
  String get terminalClosed => 'Sesión terminada';

  @override
  String terminalConnecting(String name) {
    return 'Conectando con $name…';
  }

  @override
  String get terminalCtrlHint => 'Ctrl se aplica a la siguiente tecla';

  @override
  String get terminalDuplicate => 'Abrir una segunda sesión';

  @override
  String get terminalExitFullscreen => 'Salir de pantalla completa';

  @override
  String get terminalFontBigger => 'Texto más grande';

  @override
  String get terminalFontSize => 'Tamaño de letra';

  @override
  String get terminalFontSmaller => 'Texto más pequeño';

  @override
  String get terminalFullscreen => 'Pantalla completa';

  @override
  String get terminalGaveUp => 'Conexión perdida. Se reconecta cuando vuelva la red.';

  @override
  String get terminalGraphical => 'Consola gráfica';

  @override
  String get terminalHelp => 'Ayuda del terminal';

  @override
  String get terminalHideHint => 'Ocultar';

  @override
  String get terminalInterrupt => 'Interrumpir (Ctrl+C)';

  @override
  String get terminalIntro =>
      'Abre una shell en un nodo o la consola de un contenedor en ejecución. Las VM abren su consola gráfica.';

  @override
  String get terminalIntroSessions =>
      'Las sesiones siguen abiertas mientras usas otras vistas. El gestor de archivos usa las mismas conexiones SSH.';

  @override
  String get terminalKeyDown => 'Flecha abajo';

  @override
  String get terminalKeyLeft => 'Flecha izquierda';

  @override
  String get terminalKeyRight => 'Flecha derecha';

  @override
  String get terminalKeyUp => 'Flecha arriba';

  @override
  String get terminalKeyboard => 'Mostrar u ocultar el teclado';

  @override
  String get terminalNewSession => 'Nueva sesión';

  @override
  String get terminalNewSessionNotice =>
      'Conexión restablecida. Esta es una sesión nueva; los programas de antes no se reanudaron.';

  @override
  String get terminalNoTargets => 'No hay ningún nodo ni contenedor en ejecución disponible';

  @override
  String terminalNodeShell(String node) {
    return 'Shell en $node';
  }

  @override
  String get terminalNodeShellHint => 'Shell del nodo';

  @override
  String get terminalQuietConfirmed => 'La conexión funciona. La consola simplemente aún no ha enviado nada.';

  @override
  String get terminalQuietGeneric => 'Algunos sistemas solo muestran su prompt después de pulsar Enter.';

  @override
  String get terminalQuietTitle => 'Conectado – aún sin salida';

  @override
  String get terminalReconnect => 'Reconectar';

  @override
  String terminalReconnecting(int attempt) {
    return 'Conexión perdida. Reconectando (intento $attempt, sesión nueva)…';
  }

  @override
  String get terminalRetryNow => 'Reintentar ahora';

  @override
  String get terminalSendEnter => 'Enviar Enter';

  @override
  String terminalSessionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count sesiones', one: '1 sesión');
    return '$_temp0';
  }

  @override
  String get terminalTitle => 'Terminal';

  @override
  String get terminalWaitingForNetwork => 'Conexión interrumpida, reconectando…';

  @override
  String get tfaInvalid => 'Código no aceptado';

  @override
  String get tfaRecoveryHint => 'Introduce una de tus claves de recuperación.';

  @override
  String get tfaTitle => 'Autenticación de dos factores';

  @override
  String get tfaTotpHint => 'Introduce el código de tu app de autenticación.';

  @override
  String get tfaUseRecovery => 'Usar una clave de recuperación';

  @override
  String get tfaUseTotp => 'Usar código de autenticación';

  @override
  String get tfaWebauthnUnsupported =>
      'Esta cuenta solo usa WebAuthn/passkeys como segundo factor, algo que la app aún no admite. Configura TOTP en la interfaz web de Proxmox o usa un token de API.';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeTitle => 'Tema';

  @override
  String todayAt(String time) {
    return 'Hoy, $time';
  }

  @override
  String get tokenHelpBody =>
      '1. En la interfaz web de Proxmox, abre Centro de datos → Permisos → Tokens de API → Añadir.\n2. Elige un usuario (p. ej. root@pam) y un ID de token (p. ej. gatget).\n3. Copia el secreto – solo se muestra una vez.\n4. Si la separación de privilegios está activada, asigna un rol al token en Centro de datos → Permisos, p. ej. PVEAuditor (solo lectura) o PVEVMUser (encendido, apagado y consola).\n\nEl ID del token tiene la forma usuario@realm!tokenid.';

  @override
  String get tokenHelpTitle => '¿Cómo creo un token de API?';

  @override
  String get tokenIdInvalid => 'Formato: usuario@realm!tokenid';

  @override
  String get tokenIdLabel => 'ID del token';

  @override
  String get tokenSecretLabel => 'Secreto';

  @override
  String get trademarkNote =>
      'Proxmox® es una marca registrada de Proxmox Server Solutions GmbH. GATGET Node es un proyecto independiente de código abierto y no está afiliado a dicha empresa.';

  @override
  String get tryDemo => 'Probar la demo';

  @override
  String get type => 'Tipo';

  @override
  String get typeContainer => 'Contenedor (LXC)';

  @override
  String typeToConfirm(String value) {
    return 'Escribe $value para confirmar';
  }

  @override
  String get typeVm => 'Máquina virtual (QEMU)';

  @override
  String get uefiHint => 'Firmware moderno; añade un disco EFI';

  @override
  String get uniqueMac => 'Nuevas direcciones MAC';

  @override
  String get uniqueMacHint => 'Evita conflictos si el original sigue en ejecución';

  @override
  String get unprivileged => 'Sin privilegios';

  @override
  String get unprivilegedContainer => 'Contenedor sin privilegios';

  @override
  String get unprivilegedHint => 'Recomendado: root en el contenedor no es root en el host';

  @override
  String updatedMinutesAgo(int minutes) {
    return 'Actualizado hace $minutes min';
  }

  @override
  String updatedSecondsAgo(int seconds) {
    return 'Actualizado hace $seconds s';
  }

  @override
  String get updatesAndroidOnly => 'Las actualizaciones solo se pueden instalar en la app de Android.';

  @override
  String get updatesAutoHint => 'Como máximo una vez al día, al iniciar la app. Desactivado por defecto.';

  @override
  String get updatesAutoTitle => 'Buscar automáticamente';

  @override
  String updatesAvailable(String version) {
    return 'La versión $version está disponible';
  }

  @override
  String updatesAvailableShort(String version) {
    return '$version disponible';
  }

  @override
  String updatesBuild(String code) {
    return 'Compilación $code';
  }

  @override
  String get updatesCertificate => 'Certificado de firma';

  @override
  String get updatesCheckNow => 'Buscar ahora';

  @override
  String get updatesCheckPackage => 'Mismo ID de app';

  @override
  String get updatesCheckSha => 'El SHA-256 coincide con la suma de verificación publicada';

  @override
  String get updatesCheckSignature => 'Firmada con el certificado instalado';

  @override
  String get updatesCheckVersion => 'Compilación más nueva (versionCode)';

  @override
  String get updatesChecking => 'Buscando…';

  @override
  String get updatesChecksTitle => 'Comprobaciones antes de instalar';

  @override
  String updatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actualizaciones',
      one: '1 actualización',
    );
    return '$_temp0';
  }

  @override
  String updatesDownload(String size) {
    return 'Descargar y verificar ($size)';
  }

  @override
  String get updatesDownloadFailed => 'La descarga falló. Inténtalo de nuevo.';

  @override
  String get updatesDownloading => 'Descargando…';

  @override
  String get updatesFailed => 'La búsqueda de actualizaciones falló. Comprueba la conexión e inténtalo de nuevo.';

  @override
  String get updatesInstall => 'Instalar';

  @override
  String get updatesInstallFailed => 'No se pudo abrir el instalador del sistema.';

  @override
  String get updatesInstallHint => 'Android pide confirmación. Los servidores y los ajustes se conservan.';

  @override
  String get updatesInstalled => 'Versión instalada';

  @override
  String get updatesIntro =>
      'La búsqueda de actualizaciones consulta en GitHub la última versión, sin cuenta ni token. GitHub ve tu dirección IP, como cualquier sitio web; no se envía nada más.';

  @override
  String updatesLastChecked(String time) {
    return 'Última búsqueda: $time';
  }

  @override
  String get updatesNeedsPermission =>
      'Permite que GATGET Node instale apps en los ajustes de Android y toca Instalar de nuevo.';

  @override
  String get updatesNoApk => 'Esta versión no contiene ningún APK.';

  @override
  String get updatesNoPublicRelease =>
      'No se encontró ninguna versión pública. Mientras el repositorio sea privado, la app no puede ver las versiones sin credenciales, y nunca guarda ninguna. Por ahora, instala manualmente las versiones de prueba.';

  @override
  String get updatesOpenRelease => 'Abrir página de la versión';

  @override
  String get updatesRateLimited =>
      'Se alcanzó el límite de GitHub para solicitudes anónimas. Inténtalo de nuevo en una hora.';

  @override
  String get updatesRejected => 'Este APK no se ofrece para su instalación.';

  @override
  String get updatesSignatureMismatch =>
      'El APK está firmado con un certificado distinto al de la app instalada. Android solo lo instalaría después de desinstalar la app, lo que elimina tus servidores y ajustes.';

  @override
  String get updatesSubtitle => 'Buscar una nueva versión en GitHub';

  @override
  String get updatesUnreadable => 'Android no puede leer el APK o su firma.';

  @override
  String get updatesUpToDate => 'GATGET Node está al día.';

  @override
  String get updatesVerified => 'Todas las comprobaciones superadas.';

  @override
  String get updatesVerifying => 'Verificando…';

  @override
  String get uptime => 'Tiempo activo';

  @override
  String uptimeLabel(String uptime) {
    return 'Tiempo activo: $uptime';
  }

  @override
  String usedOf(String used, String total) {
    return '$used de $total en uso';
  }

  @override
  String get usernameHelper => 'Con el realm, p. ej. root@pam o admin@pve';

  @override
  String get usernameLabel => 'Nombre de usuario';

  @override
  String get usernameRequired => 'Introduce el nombre de usuario';

  @override
  String get vChecksum => 'La suma de verificación no corresponde al algoritmo elegido';

  @override
  String get vCidr => 'Usa dirección/prefijo, p. ej. 192.168.1.20/24';

  @override
  String get vFileName => 'Nombre de archivo o extensión no válidos';

  @override
  String get vHostname => 'Solo letras, dígitos y guiones; sin guion al principio ni al final';

  @override
  String get vHttpsOnly => 'Solo se permiten URL HTTPS';

  @override
  String get vIp => 'No es una dirección IP válida';

  @override
  String get vNewline => 'No se permiten saltos de línea';

  @override
  String get vOutOfRange => 'Valor fuera del intervalo permitido';

  @override
  String get vPasswordMismatch => 'Las contraseñas no coinciden';

  @override
  String vPasswordShort(int min) {
    return 'Al menos $min caracteres';
  }

  @override
  String vRange(int min, int max) {
    return 'Permitido: $min – $max';
  }

  @override
  String get vRequired => 'Obligatorio';

  @override
  String get vSnapshotName => 'Empieza con una letra; solo letras, dígitos, - y _';

  @override
  String get vSshKey => 'No es una clave pública SSH válida (una por línea)';

  @override
  String get vTooLong => 'Demasiado largo';

  @override
  String get vUrl => 'No es una URL válida';

  @override
  String get vUserName => 'Sin espacios, caracteres de control ni @';

  @override
  String get vVmidTaken => 'Este ID ya está en uso';

  @override
  String get verified => 'Verificada';

  @override
  String get verifyFailed => 'Verificación fallida';

  @override
  String get verifyNone => 'Sin verificar';

  @override
  String get verifyNotSupported => 'Copia presente';

  @override
  String get vlanAware => 'Compatible con VLAN';

  @override
  String get vlanTag => 'Etiqueta VLAN (opcional)';

  @override
  String get vlanTagHint => 'Déjala vacía para tráfico sin etiquetar';

  @override
  String get vmConsoleDemo => 'La consola gráfica de la VM no está disponible en la demo.';

  @override
  String vmCreated(String name) {
    return 'VM $name creada';
  }

  @override
  String get vmDefaultsHint =>
      'Se usan el tipo de CPU x86-64-v2-AES y VirtIO SCSI single, como en la interfaz web de Proxmox.';

  @override
  String vmDiskHint(String bus) {
    return 'Bus: $bus';
  }

  @override
  String get vmHotplugHint =>
      'En las VM en ejecución, los cambios de CPU y memoria requieren compatibilidad con hotplug; si no, se aplican tras el próximo reinicio.';

  @override
  String get vmNameHint => 'p. ej. win11-test';

  @override
  String get vmNetworkHint => 'La VM configura su dirección IP por sí misma (DHCP o dentro del sistema invitado).';

  @override
  String get vmSnapshotHint =>
      'Las instantáneas necesitan discos qcow2 o un almacenamiento compatible con instantáneas. Las instantáneas no sustituyen a las copias de seguridad.';

  @override
  String get vmid => 'ID (VMID)';

  @override
  String get vmidHint => 'Sugerido por el servidor; debe ser único en el clúster';

  @override
  String vncConnecting(String name) {
    return 'Conectando con $name…';
  }

  @override
  String get vncCtrlAltDel => 'Enviar Ctrl+Alt+Supr';

  @override
  String get vncEnded => 'La consola se cerró';

  @override
  String get vncHelp =>
      'Toca para hacer clic, mantén pulsado para el clic derecho y mantén y mueve para arrastrar. Usa dos dedos para ampliar.';

  @override
  String get vncKeyboard => 'Teclado';

  @override
  String get vncLayout => 'Distribución del teclado en la VM';

  @override
  String get vncLayoutDe => 'Alemán';

  @override
  String get vncLayoutFr => 'Francés';

  @override
  String get vncLayoutUs => 'Inglés (EE. UU.)';

  @override
  String get vncPaste => 'Escribir el portapapeles';

  @override
  String get vncPasteDo => 'Escribir';

  @override
  String get vncPasteEmpty => 'El portapapeles no contiene texto.';

  @override
  String vncPasteEnters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Intro (⏎) se pulsa $count veces. En una consola esto ejecuta comandos.',
      one: 'Intro (⏎) se pulsa una vez. En una consola esto ejecuta comandos.',
    );
    return '$_temp0';
  }

  @override
  String vncPasteMissing(String chars) {
    return 'No está en el teclado elegido, se omitirá: $chars';
  }

  @override
  String get vncPasteTitle => '¿Escribir esto en la VM?';

  @override
  String vncPasteTooLong(int max) {
    return 'El texto es demasiado largo. Se pueden escribir como máximo $max caracteres.';
  }

  @override
  String vncScreen(String name) {
    return 'Pantalla de $name';
  }

  @override
  String get vncSkipped => 'Algunos caracteres no existen en el teclado elegido y se omitieron.';

  @override
  String get vpnAdd => 'Añadir perfil VPN';

  @override
  String get vpnAddFile => 'Importar de archivo o ZIP';

  @override
  String get vpnAddFileHint => 'Configuración (.conf) o ZIP';

  @override
  String get vpnAddManual => 'Crear manualmente';

  @override
  String get vpnAddManualHint => 'Con tus propias claves';

  @override
  String get vpnAddPeer => 'Añadir otro peer';

  @override
  String get vpnAddQr => 'Escanear código QR';

  @override
  String get vpnAddQrHint => 'Por ejemplo, de tu FRITZ!Box';

  @override
  String get vpnAddresses => 'Direcciones';

  @override
  String get vpnAddressesHint => 'Dirección de este dispositivo en la VPN. Separa varias con comas.';

  @override
  String get vpnAdvanced => 'Avanzado';

  @override
  String get vpnAllTraffic => 'Todo el tráfico de GATGET Node pasa por esta VPN.';

  @override
  String get vpnAllow => 'Continuar';

  @override
  String get vpnAllowedIps => 'Redes accesibles';

  @override
  String get vpnAllowedIpsHint => 'Solo estas pasan por la VPN, por ejemplo 192.168.178.0/24.';

  @override
  String get vpnAssignFirst => 'Asigna primero un servidor.';

  @override
  String get vpnAuto => 'Automático';

  @override
  String vpnAutoFor(String name) {
    return 'Automático para $name';
  }

  @override
  String get vpnAutoHint => 'Se conecta solo si no hay otra forma de llegar al servidor y se desconecta en casa.';

  @override
  String get vpnAutomaticValue => 'Automático';

  @override
  String get vpnByHandHint =>
      'Sin servidor Proxmox te conectas a mano. Entonces todas las conexiones de la app pasan por la VPN.';

  @override
  String get vpnChoose => '¿Qué conexión?';

  @override
  String get vpnConnect => 'Conectar';

  @override
  String get vpnConsentNote =>
      'Android pregunta una vez si GATGET Node puede crear una conexión VPN. Solo sirve para llegar a tus servidores.';

  @override
  String get vpnDeleteBody =>
      'El perfil y sus claves se borran de este dispositivo. La conexión de tu router se mantiene; bórrala también allí si ya no la necesitas.';

  @override
  String vpnDeleteTitle(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String get vpnDenied =>
      'Android no permitió la VPN. Si otra app tiene activada la «VPN siempre activada», desactívala antes en los ajustes de VPN.';

  @override
  String get vpnDisconnect => 'Desconectar';

  @override
  String get vpnDns => 'Servidores DNS';

  @override
  String get vpnEditTitle => 'Editar perfil VPN';

  @override
  String get vpnEmptyText =>
      'Añade la conexión WireGuard de tu router. Si no se llega al servidor directamente, GATGET Node se conecta solo.';

  @override
  String get vpnEmptyTitle => 'Tu red doméstica, estés donde estés';

  @override
  String get vpnEndpoint => 'Servidor VPN';

  @override
  String get vpnEndpointField => 'Dirección y puerto';

  @override
  String get vpnErAddress => 'Falta la dirección de este dispositivo o no es válida.';

  @override
  String get vpnErAllowedIps => 'Introduce redes como 192.168.178.0/24.';

  @override
  String get vpnErCameraDenied =>
      'GATGET Node no puede usar la cámara. Permítelo en los ajustes de la app o importa un archivo.';

  @override
  String get vpnErDamaged => 'El archivo ZIP está dañado.';

  @override
  String get vpnErDns => 'Un servidor DNS no es válido.';

  @override
  String get vpnErDuplicate => 'La misma clave pública aparece dos veces.';

  @override
  String get vpnErEmpty => 'No hay ninguna configuración de WireGuard en este archivo.';

  @override
  String get vpnErEndpoint => 'Introduce una dirección con puerto, por ejemplo home.example.net:51820.';

  @override
  String vpnErLine(String message, int line) {
    return '$message (línea $line)';
  }

  @override
  String get vpnErNoCamera => 'Este dispositivo no tiene una cámara utilizable.';

  @override
  String get vpnErNoPeer => 'Falta el servidor VPN con dirección y redes.';

  @override
  String get vpnErNotConfig => 'No es una configuración de WireGuard.';

  @override
  String get vpnErNumber => 'Un número está fuera de rango.';

  @override
  String get vpnErOwnKey =>
      'La clave del servidor VPN es la de este dispositivo. Introduce la clave pública del router.';

  @override
  String get vpnErPrivateKey => 'Falta la clave privada o no es válida.';

  @override
  String get vpnErPsk => 'La clave precompartida no es válida.';

  @override
  String get vpnErPublicKey => 'Falta la clave pública o no es válida.';

  @override
  String get vpnErSyntax => 'No se entiende una línea.';

  @override
  String get vpnErTooLarge => 'El archivo es demasiado grande.';

  @override
  String get vpnErUnreadable => 'No se pudo leer el archivo.';

  @override
  String get vpnErUnsupported => 'El archivo está cifrado o es de un tipo desconocido.';

  @override
  String get vpnForServers => 'Para estos servidores';

  @override
  String get vpnForServersHint => 'Cada servidor usa un solo perfil VPN.';

  @override
  String get vpnGenerate => 'Generar clave nueva';

  @override
  String get vpnGuide => 'Guía para FRITZ!Box';

  @override
  String get vpnGuide1 =>
      'En un ordenador, abre fritz.box y comprueba en Internet > Cuenta MyFRITZ! que el FRITZ!Box es accesible desde Internet.';

  @override
  String get vpnGuide2 => 'Abre Internet > Autorizaciones > VPN (WireGuard) y elige Añadir conexión.';

  @override
  String get vpnGuide3 => 'Elige Conectar un solo dispositivo, escribe un nombre como «GATGET Node» y confirma.';

  @override
  String get vpnGuide4 =>
      'El FRITZ!Box muestra un código QR. Escanéalo aquí. Usa esta conexión solo en este dispositivo.';

  @override
  String get vpnHandshake => 'Último handshake';

  @override
  String get vpnHomeOnly => 'Solo la red doméstica';

  @override
  String get vpnHomeOnlyHint => 'Todo lo demás queda fuera de la VPN. Recomendado.';

  @override
  String get vpnHowKeys => 'Tus claves se guardan cifradas en este dispositivo.';

  @override
  String get vpnHowOne =>
      'Android solo permite una VPN a la vez. GATGET Node nunca desconecta otra sin preguntar. Mientras esté activa, la VPN integrada espera.';

  @override
  String get vpnHowOnlyApp => 'Solo GATGET Node usa esta VPN. El navegador y otras apps no se ven afectados.';

  @override
  String get vpnHowTitle => 'Conviene saber';

  @override
  String vpnIgnored(String names) {
    return 'No se usa aquí: $names';
  }

  @override
  String get vpnImportTitle => 'Configurar VPN';

  @override
  String get vpnKeepSecret => 'Guardada. Déjalo vacío para conservarla.';

  @override
  String get vpnKeepalive => 'Keepalive persistente (segundos)';

  @override
  String get vpnListenPort => 'Puerto de escucha';

  @override
  String get vpnMtu => 'MTU';

  @override
  String get vpnName => 'Nombre';

  @override
  String get vpnNetworks => 'Redes';

  @override
  String get vpnNoServer => 'Sin servidor asignado';

  @override
  String get vpnNoServersYet => 'Aún no tienes servidores. Asigna la VPN cuando añadas uno.';

  @override
  String vpnNotCovered(String address) {
    return '$address no está en las redes de esta VPN. Así no se llega al servidor.';
  }

  @override
  String get vpnOpenSettings => 'Ajustes de VPN';

  @override
  String get vpnPeer => 'Servidor VPN (peer)';

  @override
  String get vpnPrAutoOff => 'La VPN no está conectada';

  @override
  String get vpnPrAutoOffHint => 'No se llega al servidor directamente y la conexión automática está desactivada.';

  @override
  String get vpnPrBehind => 'VPN activa, el servidor no responde';

  @override
  String get vpnPrBehindHint =>
      'Comprueba que el servidor está encendido y que su dirección pertenece a las redes del perfil VPN.';

  @override
  String get vpnPrConfig => 'El perfil VPN no es válido';

  @override
  String get vpnPrConfigHint => 'Revisa los ajustes de WireGuard del perfil.';

  @override
  String get vpnPrConsent => 'Android necesita tu aprobación';

  @override
  String get vpnPrConsentHint =>
      'Ahora mismo GATGET Node no puede crear una VPN. Android vuelve a preguntar cuando se ha usado otra app de VPN.';

  @override
  String get vpnPrDisplaced => 'Otra VPN ha tomado el control';

  @override
  String get vpnPrDns => 'Servidor VPN no encontrado';

  @override
  String get vpnPrDnsHint => 'La dirección de tu router no se resuelve. Revisa su DNS dinámico, por ejemplo MyFRITZ!.';

  @override
  String get vpnPrForeign => 'Otro dispositivo tiene esta dirección';

  @override
  String get vpnPrForeignHint =>
      'Lo que responde aquí no tiene el certificado de tu servidor. No se le ha enviado nada.';

  @override
  String get vpnPrHandshake => 'El servidor VPN no responde';

  @override
  String get vpnPrHandshakeHint =>
      'Puede que tu router esté sin conexión o que esta red bloquee WireGuard. Comprueba también que la conexión sigue en el router.';

  @override
  String get vpnPrKeys => 'Faltan las claves de la VPN';

  @override
  String get vpnPrKeysHint =>
      'Android ya no tiene las claves de este perfil. Impórtalo de nuevo o introdúcelas en el perfil.';

  @override
  String get vpnPrOffline => 'Sin red';

  @override
  String get vpnPrOfflineHint => 'Este dispositivo está sin conexión. GATGET Node se conectará en cuanto haya red.';

  @override
  String get vpnPrOther => 'Hay otra VPN activa';

  @override
  String get vpnPrOtherHint =>
      'No se puede acceder a tu servidor Proxmox por esa conexión. Desactiva la otra VPN para que GATGET Node pueda conectarse a tu red doméstica.';

  @override
  String get vpnPrOtherPlainHint =>
      'No se puede acceder a tu servidor Proxmox por esa conexión. Revisa la otra VPN o desactívala.';

  @override
  String get vpnPrPaused => 'La VPN está desconectada';

  @override
  String get vpnPrPausedHint => 'La has desconectado. Seguirá apagada hasta que te conectes de nuevo.';

  @override
  String get vpnPrService => 'No se pudo iniciar la VPN';

  @override
  String get vpnPrServiceHint => 'Android no inició el servicio VPN. Inténtalo de nuevo.';

  @override
  String get vpnPrUnreachable => 'Servidor inaccesible';

  @override
  String get vpnPrUnreachableHint => 'El servidor no responde en tu red doméstica. Comprueba que está encendido.';

  @override
  String get vpnPrivateKey => 'Clave privada';

  @override
  String get vpnProfile => 'Perfil VPN';

  @override
  String get vpnPsk => 'Clave precompartida';

  @override
  String get vpnPublicKey => 'Clave pública';

  @override
  String get vpnPublicKeyHint => 'Introduce esta en tu router.';

  @override
  String get vpnQrPrompt => 'Apunta la cámara al código QR de la conexión WireGuard';

  @override
  String get vpnRemoteAccess => 'Acceso remoto';

  @override
  String get vpnRemoteNone => 'Sin configurar';

  @override
  String get vpnRemovePeer => 'Quitar peer';

  @override
  String get vpnRemovePsk => 'Quitar la clave guardada';

  @override
  String get vpnReplaceBody =>
      'Android solo permite una VPN a la vez. Si te conectas ahora, la VPN de la otra app termina para todas las apps.';

  @override
  String get vpnReplaceDo => 'Desconectar y conectar';

  @override
  String get vpnReplaceTitle => '¿Desconectar la otra VPN?';

  @override
  String get vpnSaveTest => 'Guardar y probar';

  @override
  String get vpnSaved => 'Perfil VPN guardado';

  @override
  String vpnServerUses(String name) {
    return 'Ahora usa $name';
  }

  @override
  String get vpnSetUp => 'Configurar acceso remoto';

  @override
  String get vpnShareKeyNote =>
      'Guarda bien el archivo o el código QR: contiene la clave de tu red. No lo uses en otro dispositivo.';

  @override
  String get vpnStBlocked => 'Limitado por otra VPN';

  @override
  String get vpnStDirect => 'Conexión directa';

  @override
  String get vpnStLocal => 'Conexión local';

  @override
  String get vpnStOff => 'Sin conexión';

  @override
  String get vpnStOther => 'Conectado por la VPN existente';

  @override
  String get vpnStReady => 'Lista';

  @override
  String get vpnStStarting => 'Conectando la VPN';

  @override
  String get vpnStTunnel => 'VPN conectada';

  @override
  String get vpnStUnreachable => 'Inaccesible';

  @override
  String vpnStrayDns(String address) {
    return 'El servidor DNS $address no está en las redes de esta VPN. Puede que no se encuentren nombres.';
  }

  @override
  String get vpnSubtitle => 'Accede a tu red doméstica desde cualquier lugar';

  @override
  String vpnSwitches(String name) {
    return 'Cambia a $name';
  }

  @override
  String get vpnTest => 'Probar conexión';

  @override
  String get vpnTestAtHome =>
      'En casa esta prueba puede fallar aunque todo esté bien: algunos routers no responden desde dentro. Desactiva el wifi y prueba con datos móviles.';

  @override
  String get vpnTestOk => 'Funciona';

  @override
  String vpnTestOkHint(String name) {
    return 'Se llegó a $name por la VPN y se identificó por su certificado.';
  }

  @override
  String get vpnTesting => 'Probando la conexión…';

  @override
  String get vpnThisDevice => 'Este dispositivo';

  @override
  String get vpnTitle => 'Acceso remoto y VPN';

  @override
  String get vpnTraffic => 'Recibido / enviado';

  @override
  String get vpnUnsupported => 'La VPN integrada solo está disponible en Android.';

  @override
  String get vpnUpHint =>
      'Todas las conexiones de la app pasan por la VPN hasta que la desconectes o dejes la app un tiempo.';

  @override
  String vpnViaProfile(String name) {
    return 'Conectar por $name';
  }

  @override
  String get vpnWay => 'Camino al servidor';

  @override
  String get vpnWayDirect => 'Directo';

  @override
  String get vpnWayHint => 'Fuera de casa, se llega al servidor con un perfil VPN.';

  @override
  String get vpnWgSettings => 'Ajustes de WireGuard';

  @override
  String wearout(String value) {
    return 'Desgaste: $value';
  }

  @override
  String get welcomeAlone => 'Empezar sin Proxmox';

  @override
  String get welcomeAloneHint => 'Puedes añadir Proxmox VE cuando quieras.';

  @override
  String get welcomeFeature1 =>
      'Uso de recursos, instancias y copias de seguridad de un vistazo – inicia, detén o abre una consola con un toque.';

  @override
  String get welcomeFeature1Title => 'Tu homelab en el bolsillo';

  @override
  String get welcomeFeature2 =>
      'Conexión HTTPS directa con fijación de certificados. Los secretos se quedan en el almacenamiento seguro de tu dispositivo.';

  @override
  String get welcomeFeature2Title => 'Segura por diseño';

  @override
  String get welcomeFeature3 => 'Gratis y de código abierto. Sin cuenta, sin nube, sin telemetría, sin anuncios.';

  @override
  String get welcomeFeature3Title => 'Libre y privada';

  @override
  String get welcomeFiles =>
      'Servidores, NAS, Nextcloud y carpetas de este teléfono en un solo lugar: edita, copia y mantén sincronizado.';

  @override
  String get welcomeFilesTitle => 'Todos tus archivos';

  @override
  String get welcomeProxmox => 'Conectar Proxmox VE';

  @override
  String get welcomeSubtitle => 'Proxmox VE, archivos y terminal para tu servidor doméstico. De código abierto.';

  @override
  String get welcomeTitle => 'Te damos la bienvenida a GATGET Node';

  @override
  String get win11NeedsUefi => 'Windows 11 necesita UEFI y un TPM; ambos se añaden automáticamente.';

  @override
  String get windowsHint =>
      'Windows necesita controladores VirtIO para los dispositivos de disco y red predeterminados. Los valores predeterminados de Proxmox para Windows usan en su lugar dispositivos emulados.';

  @override
  String get withRam => 'con RAM';

  @override
  String get yes => 'Sí';

  @override
  String yesterdayAt(String time) {
    return 'Ayer, $time';
  }

  @override
  String get zfsPool => 'Pool ZFS';
}
