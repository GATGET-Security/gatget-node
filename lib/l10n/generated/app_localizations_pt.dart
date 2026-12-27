// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get aboutTagline => 'Cliente livre e de código aberto para Proxmox VE';

  @override
  String get accChange => 'Alterar';

  @override
  String get accConsole => 'Fazer você mesmo no console do Proxmox';

  @override
  String get accConsoleHint =>
      'Alternativa guiada: a atualização do próprio Proxmox começa ali e você responde às perguntas. O app não acompanha o resultado.';

  @override
  String accFirstTime(String node) {
    return 'Na primeira vez, o app pede acesso ao nó $node. Ele vale para todos os contêineres dele.';
  }

  @override
  String get accMatches => 'parece ser este sistema';

  @override
  String get accNewSsh => 'Nova conexão SSH';

  @override
  String get accNewSshHint => 'Endereço e nome já vêm preenchidos';

  @override
  String get accNoShell =>
      'Você entrou como root, mas o console do Proxmox deste nó não abriu agora um shell utilizável. Tente de novo em alguns minutos ou use SSH.';

  @override
  String get accNodeHint =>
      'Para instalar atualizações, o app precisa de direitos de root neste nó uma vez. Isso também cobre todos os contêineres nele.';

  @override
  String accNodeRow(String node) {
    return 'Configurar acesso a $node';
  }

  @override
  String accNodeRowHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Uma vez, para $count contêineres',
      one: 'Uma vez, para 1 contêiner',
    );
    return '$_temp0';
  }

  @override
  String get accOrSsh => 'Ou de forma permanente por SSH';

  @override
  String accOtherHosts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count outros hosts SSH',
      one: '1 outro host SSH',
    );
    return '$_temp0';
  }

  @override
  String get accRootHint =>
      'Enviada apenas ao seu servidor Proxmox e não armazenada. Vale até a sessão terminar; SSH não é necessário.';

  @override
  String get accRootPassword => 'Senha de root@pam';

  @override
  String get accSetUp => 'Configurar acesso';

  @override
  String accTitle(String name) {
    return 'Acesso a $name';
  }

  @override
  String get accVia => 'Acesso';

  @override
  String get accViaAgent => 'Agente convidado QEMU';

  @override
  String get accViaApi => 'API do Proxmox (apenas a lista de atualizações)';

  @override
  String accViaHost(String name, String address) {
    return 'SSH: $name ($address)';
  }

  @override
  String get accViaRoot => 'Sessão root do Proxmox, sem SSH';

  @override
  String get accViaSsh => 'SSH';

  @override
  String get accVmHint =>
      'Escolha a conexão SSH para esta VM. Antes de usá-la, o app compara os endereços de rede (MAC) com a configuração da VM.';

  @override
  String get accessHint => 'Defina uma senha de root, uma chave SSH ou ambas.';

  @override
  String actionDone(String action, String name) {
    return '$name: ação “$action” concluída';
  }

  @override
  String actionFailed(String action) {
    return 'A ação “$action” falhou';
  }

  @override
  String get actionReboot => 'Reiniciar';

  @override
  String get actionResume => 'Retomar';

  @override
  String get actionShutdown => 'Desligar';

  @override
  String get actionStart => 'Iniciar';

  @override
  String get actionStop => 'Parar à força';

  @override
  String get actionStopHint => 'É como tirar da tomada – dados não salvos podem ser perdidos.';

  @override
  String get actionSuspend => 'Pausar';

  @override
  String get actions => 'Ações';

  @override
  String activeServer(String name) {
    return 'Ativo: $name';
  }

  @override
  String get add => 'Adicionar';

  @override
  String get addCommandTitle => 'Salvar comando';

  @override
  String get addDemoServer => 'Adicionar servidor demo';

  @override
  String get addDemoServerHint => 'Homelab simulado com dados de exemplo';

  @override
  String get addFavorite => 'Adicionar aos favoritos';

  @override
  String get addGib => 'Adicionar';

  @override
  String get addInterface => 'Adicionar interface';

  @override
  String get addServer => 'Adicionar servidor';

  @override
  String get addServerIntro =>
      'Conecte-se diretamente ao seu servidor Proxmox VE. Sem nuvem, sem conta – seus dados ficam entre este dispositivo e o seu servidor.';

  @override
  String get addressHelper => 'Endereço IP ou nome do host, com porta opcional (padrão: 8006)';

  @override
  String get addressInsecure => 'HTTP sem criptografia não é aceito. O Proxmox sempre usa HTTPS.';

  @override
  String get addressInvalid => 'Endereço inválido';

  @override
  String get addressLabel => 'Endereço do servidor';

  @override
  String get addressRequired => 'Informe o endereço do servidor';

  @override
  String get addresses => 'Endereços IP';

  @override
  String get addressesNoAgent =>
      'Nenhum endereço informado. Instale e ative o QEMU Guest Agent para ver os endereços da VM.';

  @override
  String get addressesNone => 'Nenhum endereço IP informado';

  @override
  String get addressesStopped => 'Inicie a instância para ver os endereços dela';

  @override
  String alertBackupFailed(String name) {
    return 'O backup de $name falhou';
  }

  @override
  String alertBackupJobFailed(String node) {
    return 'O job de backup em $node falhou';
  }

  @override
  String alertBackupOverdue(String name) {
    return 'O backup de $name está atrasado';
  }

  @override
  String get alertConnection => 'Servidor inacessível';

  @override
  String alertDiskFailed(String disk) {
    return '$disk: falha na verificação SMART';
  }

  @override
  String alertDiskTemperature(String disk) {
    return '$disk está muito quente';
  }

  @override
  String alertDiskWear(String disk, int used) {
    return '$disk: $used% da vida útil consumida';
  }

  @override
  String alertNodeOffline(String node) {
    return 'O nó $node está offline';
  }

  @override
  String get alertNodeOfflineHint => 'As instâncias dele não estão acessíveis por este cluster';

  @override
  String alertStorageFull(String storage, String percent) {
    return '$storage está com $percent de uso';
  }

  @override
  String alertZfs(String pool, String health) {
    return 'O pool ZFS $pool está $health';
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
    return '$count em estado crítico';
  }

  @override
  String alertsSummaryInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count avisos', one: '1 aviso');
    return '$_temp0';
  }

  @override
  String alertsSummaryWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count alertas', one: '1 alerta');
    return '$_temp0';
  }

  @override
  String allocated(String size) {
    return '$size alocados';
  }

  @override
  String get alreadyDownloaded => 'Já está neste armazenamento';

  @override
  String andMore(int count) {
    return '… e mais $count';
  }

  @override
  String get appLockHint => 'Impressão digital, rosto ou PIN do dispositivo ao abrir o app';

  @override
  String get appLockTitle => 'Bloqueio do app';

  @override
  String get appLockUnsupported => 'Nenhum bloqueio de tela está configurado neste dispositivo.';

  @override
  String get architecture => 'Arquitetura';

  @override
  String archiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos',
      one: '1 arquivo',
      zero: 'nenhum arquivo',
    );
    return '$_temp0';
  }

  @override
  String get archiveDelete => 'Excluir arquivo';

  @override
  String get archiveDeleteBody =>
      'O arquivo de backup será excluído definitivamente. Depois disso, não será possível restaurá-lo.';

  @override
  String get archiveDeleteHint => 'Remove este arquivo de backup definitivamente.';

  @override
  String get archiveDeleteProtected => 'Arquivos protegidos não podem ser excluídos. Remova a proteção primeiro.';

  @override
  String archiveDeleteTitle(String name) {
    return 'Excluir o backup de $name?';
  }

  @override
  String get archiveDeleted => 'Arquivo excluído';

  @override
  String get archiveEncrypted => 'criptografado';

  @override
  String get archiveProtect => 'Proteger';

  @override
  String get archiveProtectHint => 'Nunca é removido por regras de retenção ou limpezas.';

  @override
  String get archiveProtected => 'Protegido';

  @override
  String get archiveProtectedDone => 'Arquivo protegido';

  @override
  String get archiveUnprotect => 'Remover proteção';

  @override
  String get archiveUnprotectBody =>
      'Sem a proteção, a próxima execução de backup ou uma limpeza pode excluir este arquivo de acordo com as regras de retenção.';

  @override
  String get archiveUnprotectHint => 'Depois disso, as regras de retenção podem removê-lo.';

  @override
  String get archiveUnprotectedDone => 'Proteção removida';

  @override
  String archivesSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count arquivos', one: '1 arquivo');
    return '$_temp0 · $size';
  }

  @override
  String get authApiToken => 'Token de API';

  @override
  String get authMethodLabel => 'Entrar com';

  @override
  String get authPassword => 'Senha';

  @override
  String get back => 'Voltar';

  @override
  String backupAllExcept(String ids) {
    return 'Todas, exceto $ids';
  }

  @override
  String get backupAllGuests => 'Todas as instâncias';

  @override
  String get backupAllNodes => 'Todos os nós';

  @override
  String get backupComment => 'Comentário';

  @override
  String get backupCoverageUnknown => 'job correspondente desconhecido';

  @override
  String backupDone(String name) {
    return 'Backup de $name concluído';
  }

  @override
  String get backupExcludeHint => 'Excluir do backup (opcional):';

  @override
  String get backupHealthFailed => 'Falha';

  @override
  String get backupHealthNoArchive => 'Sem arquivo';

  @override
  String get backupHealthNotCovered => 'Sem job';

  @override
  String get backupHealthOk => 'Em dia';

  @override
  String get backupHealthOverdue => 'Atrasado';

  @override
  String get backupHint => 'Modo snapshot com compressão zstd. A instância continua em execução.';

  @override
  String get backupIncludeHint => 'Fazer backup destas instâncias:';

  @override
  String get backupIncompleteNote =>
      'Não foi possível ler alguns dados de backup (faltam permissões ou um armazenamento está indisponível). Essas partes aparecem como desconhecidas – não como ausentes.';

  @override
  String backupJobDisable(String id) {
    return 'Desativar $id';
  }

  @override
  String get backupJobDisabled => 'desativado';

  @override
  String backupJobDisabledDone(String id) {
    return '$id desativado';
  }

  @override
  String get backupJobEdit => 'Editar job';

  @override
  String backupJobEnable(String id) {
    return 'Ativar $id';
  }

  @override
  String backupJobEnabled(String id) {
    return '$id ativado';
  }

  @override
  String get backupJobNew => 'Novo job';

  @override
  String get backupJobOptions => 'Opções';

  @override
  String get backupJobSaved => 'Job de backup salvo';

  @override
  String backupJobStartedOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Backup iniciado em $count nós',
      one: 'Backup iniciado em 1 nó',
    );
    return '$_temp0 – acompanhe na lista de tarefas.';
  }

  @override
  String get backupJobs => 'Jobs de backup';

  @override
  String get backupJobsUnreadable =>
      'Não foi possível ler os jobs de backup. Para isso, é necessária a permissão Sys.Audit em /.';

  @override
  String get backupLastRun => 'Última execução';

  @override
  String backupLastTaskFailed(String when) {
    return 'falha no backup: $when';
  }

  @override
  String backupLatestArchive(String when, String storage) {
    return 'Último: $when em $storage';
  }

  @override
  String get backupModeSnapshot => 'Snapshot';

  @override
  String get backupModeStop => 'Parar';

  @override
  String get backupModeSuspend => 'Suspender';

  @override
  String get backupNextRun => 'Próxima execução';

  @override
  String backupNextRuns(String times) {
    return 'Próximas: $times';
  }

  @override
  String get backupNoArchiveFound => 'Nenhum arquivo encontrado';

  @override
  String get backupNoJobs =>
      'Ainda não há jobs de backup. Sem um job, o Proxmox não faz nenhum backup automaticamente.';

  @override
  String get backupNoProblems => 'Nenhum problema de backup encontrado.';

  @override
  String get backupNoStorage => 'Não há armazenamento para backups disponível neste nó.';

  @override
  String get backupNoTargets => 'Nenhum armazenamento para backups encontrado.';

  @override
  String backupOnNode(String node) {
    return 'somente em $node';
  }

  @override
  String get backupPickAtLeastOne => 'Escolha pelo menos uma instância.';

  @override
  String get backupPickGuest => 'Fazer backup de qual instância?';

  @override
  String backupPool(String pool) {
    return 'Pool $pool';
  }

  @override
  String get backupPoolName => 'Nome do pool';

  @override
  String get backupProblemsOnly => 'Problemas';

  @override
  String get backupRecentRuns => 'Tarefas de backup recentes';

  @override
  String backupRunNodes(String nodes) {
    return 'Nós: $nodes';
  }

  @override
  String get backupRunNow => 'Executar agora';

  @override
  String get backupRunNowBody => 'Inicia o job uma única vez com as configurações salvas. O agendamento não muda.';

  @override
  String backupRunNowTitle(String name) {
    return 'Executar “$name” agora?';
  }

  @override
  String get backupScheduleCustom => 'Agendamento (formato do Proxmox)';

  @override
  String get backupScheduleHelp => 'ex.: 03:00 · mon..fri 22:30 · sat,sun 04:00';

  @override
  String get backupScheduleLabel => 'Agendamento';

  @override
  String get backupSchedulePreviewUnavailable => 'Sem prévia para este agendamento – o Proxmox o valida ao salvar.';

  @override
  String backupScheduleZone(String zone) {
    return 'O Proxmox o executa no fuso horário do servidor ($zone); os horários acima estão no horário do seu dispositivo.';
  }

  @override
  String get backupSelectAll => 'Todas';

  @override
  String get backupSelectInclude => 'Selecionadas';

  @override
  String get backupSelectPool => 'Pool';

  @override
  String get backupSelection => 'Instâncias';

  @override
  String get backupStatusExplained =>
      '“Em dia” significa que existe um arquivo de backup recente. Só há confirmação de que ele pode ser restaurado quando o arquivo foi verificado pelo Proxmox Backup Server. Uma falha só é atribuída a uma instância quando a tarefa pertence apenas a ela.';

  @override
  String get backupTabArchives => 'Arquivos';

  @override
  String get backupTabGuests => 'Instâncias';

  @override
  String get backupTabJobs => 'Jobs';

  @override
  String get backupTarget => 'Armazenamento de destino';

  @override
  String get backupTargets => 'Destinos de backup';

  @override
  String get backupTimezone => 'Fuso horário';

  @override
  String backupTitle(String name) {
    return 'Fazer backup de $name';
  }

  @override
  String get backups => 'Backups';

  @override
  String balloonAboveMemory(int balloon) {
    return 'A memória mínima (ballooning, $balloon MiB) é maior que o novo tamanho da memória. Reduza-a primeiro na interface web.';
  }

  @override
  String get bootCdFirst => 'CD/ISO primeiro';

  @override
  String get bootCdFirstHint => 'Sempre inicia pela ISO; altere após a instalação';

  @override
  String get bootDiskFirst => 'Disco primeiro';

  @override
  String get bootDiskFirstHint => 'Só inicia o instalador enquanto o disco estiver vazio';

  @override
  String get bootOrder => 'Ordem de boot';

  @override
  String bridge(String bridge) {
    return 'Bridge $bridge';
  }

  @override
  String get bridgeLabel => 'Bridge';

  @override
  String get browserVpnAnyway => 'Abrir o navegador mesmo assim';

  @override
  String get browserVpnBody =>
      'A VPN é só do GATGET Node. O navegador só acessa o servidor em casa ou por outra VPN. O console no app também funciona aqui.';

  @override
  String get browserVpnConsole => 'Abrir console no app';

  @override
  String get browserVpnTitle => 'O navegador não pode usar esta VPN';

  @override
  String get cancel => 'Cancelar';

  @override
  String certChangedBody(String host) {
    return 'O certificado de $host é diferente daquele em que você confiou antes. Isso acontece após a renovação do certificado – ou durante um ataque. Só continue se foi você quem trocou o certificado.';
  }

  @override
  String get certChangedTitle => 'Certificado alterado';

  @override
  String get certCompareHint =>
      'Compare a impressão digital com a da interface web do Proxmox: Nó → Sistema → Certificados.';

  @override
  String get certExpired => 'Expirado';

  @override
  String get certFingerprint => 'Impressão digital SHA-256';

  @override
  String get certIssuer => 'Emissor';

  @override
  String get certReviewAction => 'Conferir certificado';

  @override
  String certReviewBody(String host) {
    return '$host usa um certificado que não foi assinado por uma autoridade conhecida. Isso é normal no Proxmox, que cria um certificado autoassinado durante a instalação.';
  }

  @override
  String get certReviewTitle => 'Confiar neste certificado?';

  @override
  String get certSelfSigned => 'Autoassinado';

  @override
  String get certSubject => 'Emitido para';

  @override
  String get certTrust => 'Confiar e conectar';

  @override
  String get certTrustNew => 'Confiar no novo certificado';

  @override
  String get certType => 'Tipo';

  @override
  String certUnconfirmedBody(String host) {
    return '$host já está salvo, mas este certificado nunca foi confirmado e nenhuma autoridade conhecida o assinou. Se até agora o servidor tinha um certificado confiável, alguém pode estar interceptando a conexão. Compare a impressão digital antes de continuar.';
  }

  @override
  String get certValidUntil => 'Válido até';

  @override
  String get certificatePinned => 'Fixado – somente este certificado exato é aceito:';

  @override
  String get certificateSystemTrusted =>
      'Usa um certificado em que o sistema confia (ex.: Let’s Encrypt). Nada foi fixado.';

  @override
  String get certificatesEmpty => 'Nenhum servidor adicionado ainda';

  @override
  String get certificatesIntro =>
      'Certificados autoassinados são aceitos como confiáveis no primeiro uso e, depois, ficam fixados. Se mais tarde um servidor apresentar outro certificado, o GATGET Node recusa a conexão e pergunta a você.';

  @override
  String get certificatesSubtitle => 'Certificados de servidor confiáveis';

  @override
  String get certificatesTitle => 'Certificados';

  @override
  String get checksum => 'Checksum';

  @override
  String get checksumHint => 'O Proxmox verifica o arquivo após o download e o exclui se o checksum não corresponder.';

  @override
  String get checksumOptional => 'Checksum (recomendado)';

  @override
  String get chooseTemplate => 'Escolha um template';

  @override
  String get clear => 'Limpar';

  @override
  String get clearFilters => 'Limpar filtros';

  @override
  String get clone => 'Clonar';

  @override
  String cloneDone(String name, int vmid) {
    return 'Clone $name ($vmid) criado';
  }

  @override
  String get cloneHint => 'Criar uma cópia completa';

  @override
  String get cloneMode => 'Tipo de clone';

  @override
  String cloneOf(String name) {
    return 'Clonar $name';
  }

  @override
  String get cloneRunningHint =>
      'A instância está em execução. Contêineres só podem ser clonados em execução se o armazenamento deles for compatível com snapshots.';

  @override
  String get cloneTemplateHint => 'Criar uma instância a partir deste template';

  @override
  String cloneTitle(String name, int vmid) {
    return 'Clonar $name para $vmid';
  }

  @override
  String get close => 'Fechar';

  @override
  String get commandInserted => 'Inserido. Pressione Enter para executá-lo.';

  @override
  String get commandLabel => 'Nome';

  @override
  String get commandNoSecrets =>
      'Uma linha. Não guarde senhas nem tokens aqui; os comandos salvos não são criptografados.';

  @override
  String get commandText => 'Comando';

  @override
  String get configSaved => 'Configuração salva';

  @override
  String get configSavedRunning => 'Salvo. Algumas alterações podem só valer após um reinício.';

  @override
  String get configuration => 'Configuração';

  @override
  String get configurationHint => 'CPU, memória, discos, rede';

  @override
  String get confirm => 'Confirmar';

  @override
  String confirmActionTitle(String action, String name) {
    return '$action $name?';
  }

  @override
  String get confirmShutdownBody =>
      'O sistema convidado recebe o pedido para desligar corretamente. Os serviços dele ficarão indisponíveis.';

  @override
  String get confirmStopBody =>
      'A instância é desligada imediatamente, como se fosse tirada da tomada. Dados não salvos podem ser perdidos.';

  @override
  String get confirmSuspendBody =>
      'A VM é pausada e mantém a memória. Os serviços ficam indisponíveis até que ela seja retomada.';

  @override
  String confirmTarget(String server, String node) {
    return 'Servidor: $server · Nó: $node';
  }

  @override
  String get connect => 'Conectar';

  @override
  String get console => 'Console';

  @override
  String containerCreated(String name) {
    return 'Contêiner $name criado';
  }

  @override
  String get containerTemplate => 'Template de CT';

  @override
  String get copied => 'Copiado';

  @override
  String copiedValue(String value) {
    return '$value copiado';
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
  String get cpuAndMemory => 'CPU e memória';

  @override
  String get cpuLastHour => 'CPU · última hora';

  @override
  String get create => 'Criar';

  @override
  String get createBackup => 'Fazer backup agora';

  @override
  String createContainerTitle(int vmid, String name) {
    return 'Criar CT $vmid ($name)';
  }

  @override
  String get createInstance => 'Criar';

  @override
  String get createTaskHint =>
      'O Proxmox executa a criação como uma tarefa. Você pode acompanhar o progresso e o log; nada é dado como concluído antes da confirmação do Proxmox.';

  @override
  String createVmTitle(int vmid, String name) {
    return 'Criar VM $vmid ($name)';
  }

  @override
  String get created => 'Criado';

  @override
  String get credentialsIdentityChanged =>
      'O endereço, a porta, o usuário ou o método de login mudou: informe as credenciais novamente. As credenciais salvas só são usadas para o destino para o qual foram informadas.';

  @override
  String get ctAccessBody =>
      'Com a conexão SSH a um host Proxmox, você gerencia os arquivos dos contêineres sem configurar SSH em cada um. Leitura e gravação.';

  @override
  String get ctAccessSafe =>
      'Nada é instalado ou alterado nos contêineres, e nenhuma porta é aberta. O app permanece dentro do contêiner que você abriu.';

  @override
  String get ctAccessTitle => 'Arquivos de contêineres pelo Proxmox';

  @override
  String get ctConsole => 'Console do contêiner';

  @override
  String get ctErrChanged => 'Este é outro contêiner';

  @override
  String get ctErrChangedHint => 'O que tem este número não se parece com o que você abriu antes. Nada foi aberto.';

  @override
  String get ctErrFailed => 'Não foi possível abrir o contêiner';

  @override
  String get ctErrFailedHint => 'O host não informa o motivo. Tente de novo; o console do contêiner pode mostrar mais.';

  @override
  String get ctErrNoServer => 'Falta o acesso a arquivos no contêiner';

  @override
  String get ctErrNoServerHint =>
      'O programa necessário (sftp-server) não está instalado nele. Ele faz parte do OpenSSH, por exemplo no pacote openssh-sftp-server do Debian, Ubuntu e Alpine. Nenhum serviço SSH precisa estar em execução. O app não instala nada sozinho.';

  @override
  String get ctErrNotHere => 'O contêiner não está neste host';

  @override
  String get ctErrNotHereHint => 'Ele pode ter mudado para outro nó ou sido removido. Nada foi aberto.';

  @override
  String get ctErrStopped => 'O contêiner não está em execução';

  @override
  String get ctGone => 'Este contêiner não aparece mais no servidor.';

  @override
  String get ctLookAgain => 'Procurar de novo';

  @override
  String get ctNoConfig => 'Não foi possível verificar o contêiner';

  @override
  String get ctNoMarks =>
      'Nada distingue este contêiner dos outros. Ele não é aberto para que nada aconteça no errado.';

  @override
  String ctNoNodeBody(String node, String name) {
    return 'Para abrir os arquivos de $name pelo Proxmox, o app precisa de uma conexão SSH com o host $node.';
  }

  @override
  String ctNoNodeTitle(String node) {
    return 'Falta SSH para $node';
  }

  @override
  String get ctOff => 'Desativado';

  @override
  String get ctOffHint => 'Desativado, os contêineres abrem apenas por conexões SSH próprias. Nada muda neles.';

  @override
  String ctOffer(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contêineres poderiam abrir pelo Proxmox',
      one: '1 contêiner poderia abrir pelo Proxmox',
    );
    return '$_temp0';
  }

  @override
  String get ctOn => 'Ativado';

  @override
  String get ctOpenVia => 'Abrir arquivos pelo Proxmox';

  @override
  String get ctOwnSsh => 'Usar SSH próprio';

  @override
  String ctReplaced(int vmid) {
    return 'CT $vmid é um contêiner diferente da última vez. O histórico e os favoritos começam do zero.';
  }

  @override
  String get ctRiskBackup =>
      'A lixeira e as versões anteriores ajudam em muitos deslizes, mas não substituem um backup.';

  @override
  String get ctRiskLoss => 'O que você excluir ou substituir pode se perder para sempre.';

  @override
  String get ctRiskOutage => 'Alterações erradas podem quebrar serviços ou impedir que um contêiner inicie.';

  @override
  String get ctRiskRoot => 'Você trabalha como root: o contêiner não impede nada, nem mesmo com arquivos do sistema.';

  @override
  String get ctRiskTitle => 'O que você deve saber';

  @override
  String get ctStoppedBody =>
      'Os arquivos de um contêiner só podem ser abertos enquanto ele está em execução. O app não o inicia sozinho.';

  @override
  String ctStoppedTitle(String name) {
    return '$name está parado';
  }

  @override
  String get ctToContainer => 'Ir para o contêiner';

  @override
  String get ctTurnOff => 'Desativar';

  @override
  String get ctTurnOn => 'Ativar';

  @override
  String get ctUnderstood => 'Entendo e sou responsável pelas minhas alterações';

  @override
  String get ctVia => 'Pelo Proxmox';

  @override
  String ctViaHint(String node) {
    return 'Pela conexão SSH com $node, sem entrar no contêiner';
  }

  @override
  String get ctWeakBody =>
      'Ele não tem placa de rede pela qual o app possa reconhecê-lo. Se outro contêiner receber o número dele depois, o app pode não perceber.';

  @override
  String ctWeakTitle(String name) {
    return 'Este é o contêiner certo: $name?';
  }

  @override
  String ctWhere(int vmid, String node) {
    return 'CT $vmid em $node';
  }

  @override
  String get dashAllHidden => 'Todos os cartões estão ocultos.';

  @override
  String get dashCustomize => 'Personalizar o resumo';

  @override
  String get dashCustomizeHint =>
      'Arraste os cartões para a ordem desejada e oculte o que não precisa. Na própria visão geral, mantenha um cartão pressionado para movê-lo. Os avisos de problemas ficam sempre no topo.';

  @override
  String get dashReset => 'Restaurar layout padrão';

  @override
  String dashShowCard(String card) {
    return 'Mostrar $card';
  }

  @override
  String dataAsOf(String time) {
    return 'dados de $time';
  }

  @override
  String dateAt(String date, String time) {
    return '$date, $time';
  }

  @override
  String get decrease => 'Diminuir';

  @override
  String get delete => 'Excluir';

  @override
  String get deleteCommandTitle => 'Excluir este comando?';

  @override
  String get deleteGuest => 'Excluir';

  @override
  String get deleteGuestBackupsKept => 'Os backups existentes são mantidos.';

  @override
  String get deleteGuestBody => 'Esta ação não pode ser desfeita.';

  @override
  String get deleteGuestDisks => 'Todos os discos desta instância são excluídos, inclusive os não referenciados.';

  @override
  String get deleteGuestHint => 'Remove a instância e os discos dela';

  @override
  String get deleteGuestJobs => 'Ela é removida dos jobs de backup, da replicação e do HA.';

  @override
  String deleteGuestTitle(String name) {
    return 'Excluir $name?';
  }

  @override
  String get deleteNeedsStop => 'Só é possível excluir instâncias paradas. Desligue-a primeiro.';

  @override
  String get deleteNeedsStopShort => 'Pare a instância primeiro';

  @override
  String get deletePermanently => 'Excluir definitivamente';

  @override
  String get deleteServerBody =>
      'A conexão e as credenciais salvas são removidas deste dispositivo. Nada muda no servidor.';

  @override
  String deleteServerTitle(String name) {
    return 'Remover $name?';
  }

  @override
  String get deleteSnapshot => 'Excluir snapshot';

  @override
  String get deleteSnapshotBody => 'Você não poderá mais voltar a este estado.';

  @override
  String get deleteSnapshotHint => 'O estado atual não é afetado';

  @override
  String deleteSnapshotTitle(String snapshot) {
    return 'Excluir o snapshot $snapshot?';
  }

  @override
  String get demoBadge => 'Demo';

  @override
  String get demoServerSubtitle => 'Demo · homelab simulado';

  @override
  String get descriptionOptional => 'Descrição (opcional)';

  @override
  String get dgAgain => 'Verificar de novo';

  @override
  String get dgAllGood => 'Tudo funciona: a conexão, a entrada e o acesso aos arquivos.';

  @override
  String get dgCancelled => 'Não entrou';

  @override
  String get dgCancelledHint => 'Sem a senha, a verificação termina aqui. Até este ponto tudo funciona.';

  @override
  String get dgDisabled => 'O serviço SSH está desativado: não está em execução e não inicia com o sistema.';

  @override
  String get dgFailed => 'Falhou';

  @override
  String get dgInside => 'Olhar dentro do sistema';

  @override
  String get dgInsideFailed => 'Não foi possível olhar dentro.';

  @override
  String get dgInsideNoChange => 'O app só olhou e não alterou nada.';

  @override
  String get dgInsideNothing =>
      'O SSH está em execução lá e nada na configuração impede o acesso. Pode ser a rede, um firewall ou os dados de acesso.';

  @override
  String dgInsideTitle(String name) {
    return 'Visto em $name';
  }

  @override
  String get dgInsideUnknown => 'Há um servidor SSH. Não foi possível saber se está em execução.';

  @override
  String get dgNoKeys => 'O servidor não oferece login com chave';

  @override
  String get dgNoKeysHint =>
      'Ele indica só outras formas, como uma senha. Alguns servidores pedem várias etapas seguidas.';

  @override
  String get dgNoPasswords => 'O servidor não oferece login com senha';

  @override
  String get dgNoPasswordsHint =>
      'Ele indica só outras formas, como uma chave privada. Alguns servidores pedem várias etapas seguidas.';

  @override
  String get dgNoSftp => 'O acesso a arquivos por SFTP não está configurado no servidor SSH.';

  @override
  String get dgNotInstalled => 'Nenhum servidor SSH está instalado.';

  @override
  String get dgNotRunning => 'O serviço SSH não está em execução.';

  @override
  String get dgOk => 'OK';

  @override
  String dgOtherAddress(String name) {
    return '$name tem outro endereço';
  }

  @override
  String dgOtherAddressHint(String saved, String found) {
    return 'Esta conexão leva a $saved, mas o Proxmox informa $found para o sistema. O endereço pode ter mudado. Depois da alteração, você confirma a chave do host novamente.';
  }

  @override
  String dgOtherPort(String ports, int port) {
    return 'O SSH está configurado lá na porta $ports. A conexão usa a porta $port.';
  }

  @override
  String get dgRefused => 'O servidor recusa a entrada';

  @override
  String get dgRefusedKey => 'Ele aceita chaves, mas não esta para este usuário.';

  @override
  String get dgRefusedPassword => 'Ele aceita senhas, mas não este usuário com esta senha.';

  @override
  String get dgRefusedRoot =>
      'Muitos sistemas só permitem que root entre com uma chave. O servidor não diz se é o caso aqui.';

  @override
  String get dgRootKeysOnly => 'root só pode entrar com uma chave, não com senha.';

  @override
  String get dgRootNever => 'root não pode entrar por SSH.';

  @override
  String get dgStepFiles => 'Acesso a arquivos (SFTP)';

  @override
  String get dgStepGreeting => 'SSH responde';

  @override
  String get dgStepName => 'Endereço encontrado';

  @override
  String dgStepPort(int port) {
    return 'Porta $port acessível';
  }

  @override
  String dgStepSignIn(String user) {
    return 'Entrada como $user';
  }

  @override
  String get dgTitle => 'Verificar conexão SSH';

  @override
  String dgUseAddress(String address) {
    return 'Usar $address';
  }

  @override
  String get dgViaHint => 'Não precisa de SSH no contêiner.';

  @override
  String get diagnosticsClear => 'Limpar log';

  @override
  String get diagnosticsClearConfirm => 'Excluir todos os registros de diagnóstico deste dispositivo?';

  @override
  String get diagnosticsCleared => 'Log limpo';

  @override
  String get diagnosticsCopied => 'Relatório copiado para a área de transferência';

  @override
  String get diagnosticsCopy => 'Copiar relatório';

  @override
  String get diagnosticsEmpty => 'Nenhum registro ainda.';

  @override
  String diagnosticsErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erros',
      one: '1 erro',
      zero: 'nenhum erro',
    );
    return '$_temp0';
  }

  @override
  String diagnosticsEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count registros', one: '1 registro');
    return '$_temp0';
  }

  @override
  String get diagnosticsIntro =>
      'O app mantém um pequeno log de eventos de conexão, rede e terminal e de erros, somente neste dispositivo. Nada é enviado automaticamente: você decide se quer compartilhar o relatório.';

  @override
  String get diagnosticsPreview => 'Registros mais recentes';

  @override
  String get diagnosticsPrivacy =>
      'Filtrado antes de salvar: sem senhas, tokens, endereços, nomes de servidores, nós ou instâncias e sem nada do que é digitado ou exibido no terminal.';

  @override
  String get diagnosticsReportSubject => 'Diagnóstico do GATGET Node';

  @override
  String get diagnosticsShare => 'Compartilhar relatório';

  @override
  String get diagnosticsSubtitle => 'Log de erros local para relatar problemas';

  @override
  String get diagnosticsTitle => 'Diagnóstico';

  @override
  String get disabled => 'Desativado';

  @override
  String get disk => 'Disco';

  @override
  String get diskCapacity => 'Capacidade';

  @override
  String get diskDevice => 'Dispositivo';

  @override
  String diskResized(String disk) {
    return '$disk ampliado';
  }

  @override
  String get diskSerial => 'Número de série';

  @override
  String get diskSize => 'Tamanho do disco (GiB)';

  @override
  String get diskTemperature => 'Temperatura';

  @override
  String get diskUnknown => 'Desconhecido';

  @override
  String get diskUsedAs => 'Uso';

  @override
  String get diskWear => 'Desgaste';

  @override
  String get disks => 'Discos';

  @override
  String get dkActionBusy => 'Algo já está sendo alterado neste sistema. Aguarde até terminar.';

  @override
  String get dkActionFailed => 'O Docker não conseguiu fazer isso';

  @override
  String get dkActionUnknown => 'Sem resposta';

  @override
  String get dkActionUnknownHint =>
      'Não está claro se a ação foi executada. A lista mostra o estado atual assim que o sistema responder. Nada é enviado novamente.';

  @override
  String dkActionsFor(String name) {
    return 'Ações para $name';
  }

  @override
  String get dkAllCurrent => 'As imagens estão atualizadas';

  @override
  String get dkAnonymous => 'Sem nome';

  @override
  String get dkAreaHint => 'Contêineres e projetos do Compose';

  @override
  String get dkAreaNone => 'Nenhum sistema com Docker conhecido ainda';

  @override
  String get dkAskAuth => 'O registro exige login ou a imagem não existe mais lá';

  @override
  String get dkAskLimit => 'O registro está limitando as consultas. Tente mais tarde.';

  @override
  String get dkAskMissing => 'O registro não oferece mais esta tag';

  @override
  String get dkAskNetwork => 'O registro não respondeu';

  @override
  String get dkAskSkipped => 'Não verificado: demoraria demais. Verifique novamente.';

  @override
  String get dkAskTool => 'Para verificar, o sistema precisa de curl ou docker buildx';

  @override
  String get dkAsking => 'Consultando os registros …';

  @override
  String get dkBlockAutoRemove => 'Este contêiner se apaga ao parar (--rm). Não pode ser guardado para voltar atrás.';

  @override
  String get dkBlockCompose => 'Este contêiner pertence a um projeto do Compose. Atualize o projeto.';

  @override
  String get dkBlockConfig => 'O Docker Compose não consegue ler os arquivos deste projeto. Verifique-os no sistema.';

  @override
  String get dkBlockFilesDiffer =>
      'Os contêineres deste projeto foram iniciados com arquivos do Compose diferentes. Inicie-o uma vez com os mesmos arquivos.';

  @override
  String get dkBlockFilesMissing =>
      'Os arquivos do Compose não estão onde o projeto foi iniciado. Talvez uma ferramenta de gestão os guarde; nesse caso, atualize o projeto por lá.';

  @override
  String get dkBlockGone => 'Este contêiner ou projeto não existe mais.';

  @override
  String get dkBlockKept =>
      'A versão anterior à última atualização ainda está guardada. Se tudo funcionar, remova-a primeiro.';

  @override
  String get dkBlockLeftover =>
      'Uma alteração anterior foi interrompida, por exemplo por falta de energia, e deixou um segundo contêiner: o nome termina em .gatget-new ou .gatget-swap, ou começa com 12 caracteres e _ (Compose). Veja-o primeiro no sistema e remova-o.';

  @override
  String get dkBlockManaged => 'Outro programa cuida deste contêiner. Atualize-o por lá.';

  @override
  String get dkBlockName => 'O aplicativo não aceita o nome deste contêiner ou serviço.';

  @override
  String get dkBlockNetwork =>
      'Este contêiner compartilha sua rede ou seus processos com outros. Substituí-lo sozinho poderia desconectá-los.';

  @override
  String get dkBlockNoCompose => 'O Docker Compose não existe neste sistema ou é antigo demais.';

  @override
  String get dkBlockNoCurl => 'Isso requer curl no sistema. O aplicativo não instala nada por conta própria.';

  @override
  String get dkBlockNoPrevious => 'Não há versão anterior para a qual voltar.';

  @override
  String get dkBlockNothing => 'Tudo está atualizado.';

  @override
  String get dkBlockPreview =>
      'O Compose não consegue dizer antes o que esta atualização mudaria. Atualize este projeto diretamente no sistema.';

  @override
  String get dkBlockResources =>
      'Uma rede ou um volume deste projeto está definido nos arquivos do Compose de forma diferente de quando foi iniciado. O Compose o excluiria e recriaria. Verifique isso primeiro no sistema.';

  @override
  String get dkBlockSameImage =>
      'Vários serviços usam a mesma imagem, mas não na mesma versão. Voltar também daria aos outros uma versão mais antiga.';

  @override
  String get dkBlockServiceGone =>
      'Um serviço em execução não está mais nos arquivos do Compose. Resolva isso primeiro no sistema.';

  @override
  String get dkBlockSideEffects =>
      'A atualização também iniciaria ou substituiria contêineres que não estão em execução agora. Verifique primeiro este projeto no sistema.';

  @override
  String get dkBlockStopped =>
      'Não está em execução. Inicie primeiro para que o aplicativo saiba se a nova versão funciona.';

  @override
  String get dkBlockUntrusted =>
      'O aplicativo não tem certeza da origem dos arquivos do Compose deste projeto: um contêiner pode tê-los alterado. Ele não os executa.';

  @override
  String get dkBlockVolumes => 'Este contêiner usa um volume sem nome que não pode ser transferido com segurança.';

  @override
  String get dkCheckUpdates => 'Verificar atualizações de imagens';

  @override
  String get dkContainerId => 'ID do contêiner';

  @override
  String get dkContainers => 'Contêineres';

  @override
  String dkContainersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count contêineres', one: '1 contêiner');
    return '$_temp0';
  }

  @override
  String get dkCpuLimit => 'Limite de CPU';

  @override
  String get dkDenied => 'A conta usada não pode acessar o Docker neste sistema. É preciso root.';

  @override
  String get dkDown => 'O Docker está instalado, mas o serviço não responde.';

  @override
  String get dkEmpty => 'Nenhum contêiner';

  @override
  String dkExited(int code) {
    return 'Encerrado com erro $code';
  }

  @override
  String get dkFailDaemon => 'O Docker não respondeu. Nada foi alterado.';

  @override
  String get dkFailPull => 'Não foi possível baixar a nova imagem. Os contêineres continuam sem alteração.';

  @override
  String get dkFailRecreate =>
      'O Docker não conseguiu substituir um contêiner. A saída mostra o motivo. Verifique quais contêineres estão em execução.';

  @override
  String get dkFailUndone => 'O novo contêiner não iniciou. O anterior está em uso novamente.';

  @override
  String get dkFailUnhealthy =>
      'Os contêineres foram substituídos, mas pelo menos um não funciona direito. Veja os logs ou volte à versão anterior.';

  @override
  String get dkFiles => 'Arquivos do Compose';

  @override
  String get dkImageId => 'ID da imagem';

  @override
  String dkImageUpdates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atualizações de imagem',
      one: '1 atualização de imagem',
    );
    return '$_temp0';
  }

  @override
  String get dkImages => 'Imagens';

  @override
  String get dkImgLocal => 'Criada ou carregada neste sistema';

  @override
  String get dkImgPinned => 'Fixada em uma imagem exata';

  @override
  String get dkImgPulled => 'Imagem mais nova já baixada';

  @override
  String get dkInternal => 'Somente interna';

  @override
  String get dkJobGoBackHint => 'Veja os logs ou volte à versão anterior';

  @override
  String get dkJobPlanChanged => 'Algo mudou nesse meio-tempo';

  @override
  String get dkJobPlanChangedHint =>
      'As imagens, os contêineres ou os arquivos do Compose não são mais os que você confirmou. Os contêineres em execução não foram tocados. Comece de novo para ver o estado atual.';

  @override
  String get dkJobRestoreFailed => 'Falha ao voltar atrás';

  @override
  String get dkJobRestored => 'A versão anterior está em execução novamente';

  @override
  String get dkJobRestoredHint => 'A versão que você deixou fica guardada, caso queira voltar a ela.';

  @override
  String get dkJobRestoring => 'Voltando à versão anterior';

  @override
  String get dkJobStillStarting =>
      'Uma verificação de saúde não tinha terminado ao fim da espera. Olhe de novo em alguns minutos.';

  @override
  String get dkJobUpdated => 'Contêineres atualizados';

  @override
  String get dkJobUpdatedHint => 'Os novos contêineres estão em execução. A versão anterior foi guardada.';

  @override
  String get dkKept => 'Versão anterior';

  @override
  String get dkKeptHint => 'Guardada e parada, de antes da última atualização';

  @override
  String get dkKeptImage => 'guardada para voltar atrás';

  @override
  String get dkLoading => 'Consultando o Docker …';

  @override
  String get dkLogs => 'Logs';

  @override
  String get dkLogsEmpty => 'Este contêiner não escreveu nada';

  @override
  String get dkLogsFollow => 'Acompanhar';

  @override
  String get dkLogsMore => 'Mostrar mais';

  @override
  String dkLook(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Procurar Docker em $count sistemas',
      one: 'Procurar Docker em 1 sistema',
    );
    return '$_temp0';
  }

  @override
  String get dkLookHint => 'Verifica os sistemas ainda não consultados sobre o Docker. Nada é instalado ou alterado.';

  @override
  String dkManaged(String name) {
    return 'Gerenciado por $name';
  }

  @override
  String get dkMemoryLimit => 'Limite de memória';

  @override
  String get dkMounts => 'Dados';

  @override
  String get dkNetworks => 'Redes';

  @override
  String get dkNeverStarted => 'Nunca iniciado';

  @override
  String get dkNoCli => 'O Docker está em execução aqui, mas falta o comando “docker”. O aplicativo precisa dele.';

  @override
  String get dkNone => 'Não há Docker neste sistema. O aplicativo não o instala.';

  @override
  String get dkNotAsked => 'Atualizações de imagens ainda não verificadas';

  @override
  String dkNoteAlso(String names) {
    return 'O Compose também substitui ou reinicia: $names';
  }

  @override
  String get dkNoteData => 'Volumes e dados não são tocados. Nada é apagado.';

  @override
  String get dkNoteDowntime => 'Estes contêineres são substituídos e ficam indisponíveis por um momento.';

  @override
  String dkNoteDrift(String names) {
    return 'Alterado nos arquivos do Compose desde o último início e aplicado junto: $names';
  }

  @override
  String get dkNoteKeepContainer => 'O contêiner atual fica guardado e parado, para você poder voltar atrás.';

  @override
  String get dkNoteKeepImage => 'As imagens atuais ficam guardadas, para você poder voltar atrás.';

  @override
  String get dkNoteRelease =>
      'O aplicativo não sabe se uma nova versão exige passos manuais. Na dúvida, leia antes as notas da versão.';

  @override
  String get dkNoteRestoreData =>
      'Os dados não voltam junto. Se a versão nova converteu o banco de dados, a antiga pode não iniciar. Nesse caso, é preciso um backup.';

  @override
  String get dkNoteRestoreSwap => 'A versão em execução agora fica guardada, caso queira voltar a ela.';

  @override
  String dkNoteSpace(String free) {
    return 'Só há $free livres onde o Docker guarda as imagens';
  }

  @override
  String get dkNothingDeleted => 'O aplicativo nunca apaga imagens, volumes ou redes';

  @override
  String get dkNothingHere => 'Nada aqui';

  @override
  String get dkPhaseReplacing => 'Substituindo contêineres';

  @override
  String get dkPlanLoading => 'Verificando o que mudaria …';

  @override
  String get dkPodman => 'Aqui responde o Podman em vez do Docker. O aplicativo não o gerencia.';

  @override
  String get dkPortInside => 'Somente entre contêineres';

  @override
  String get dkPortLocal => 'Somente no próprio sistema';

  @override
  String get dkPortPublic => 'Acessível pela rede';

  @override
  String get dkPorts => 'Portas';

  @override
  String get dkPrivileged => 'Este contêiner tem plenos direitos sobre o sistema.';

  @override
  String dkProblems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count com problemas',
      one: '1 com problema',
    );
    return '$_temp0';
  }

  @override
  String get dkProject => 'Projeto do Compose';

  @override
  String get dkProjectAsWhole => 'Um projeto do Compose é atualizado por inteiro.';

  @override
  String get dkReadOnly => 'somente leitura';

  @override
  String get dkRemoveKept => 'Remover';

  @override
  String get dkRemoveKeptHint =>
      'Você não poderá mais voltar a ela por aqui. A imagem e os volumes permanecem no sistema.';

  @override
  String get dkRemoveKeptTitle => 'Remover a versão anterior?';

  @override
  String get dkRestart => 'Reiniciar';

  @override
  String get dkRestartHint => 'Fica indisponível por um momento.';

  @override
  String get dkRestartPolicy => 'Política de reinício';

  @override
  String dkRestartTitle(String name) {
    return 'Reiniciar $name?';
  }

  @override
  String get dkRestarting => 'Reinicia sem parar';

  @override
  String get dkRestarts => 'Reinícios automáticos';

  @override
  String get dkRestore => 'Versão anterior …';

  @override
  String get dkRestoreNow => 'Voltar agora';

  @override
  String dkRestoreTitle(String name) {
    return 'Voltar à versão anterior de $name?';
  }

  @override
  String get dkRootless => 'O Docker roda aqui sem root, para um único usuário. O app não o gerencia.';

  @override
  String dkRunningOf(int running, int total) {
    return '$running de $total em execução';
  }

  @override
  String get dkSingle => 'Contêineres independentes';

  @override
  String get dkSocket => 'Este contêiner pode controlar o Docker e, com isso, todo o sistema.';

  @override
  String get dkStartedAt => 'Iniciado';

  @override
  String get dkStarting => 'Iniciando';

  @override
  String get dkStop => 'Parar';

  @override
  String get dkStopHint => 'Fica parado até você iniciá-lo novamente. Os dados são mantidos.';

  @override
  String dkStopTitle(String name) {
    return 'Parar $name?';
  }

  @override
  String get dkStoppedAt => 'Parado';

  @override
  String dkSystems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sistemas com Docker',
      one: '1 sistema com Docker',
    );
    return '$_temp0';
  }

  @override
  String get dkUnavailable => 'O Docker não está disponível';

  @override
  String dkUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count não puderam ser verificados',
      one: '1 não pôde ser verificado',
    );
    return '$_temp0';
  }

  @override
  String get dkUnhealthy => 'Com falhas';

  @override
  String get dkUnused => 'Sem uso';

  @override
  String get dkUpdate => 'Atualizar …';

  @override
  String get dkUpdateAvailable => 'Atualização disponível';

  @override
  String dkUpdateNamed(String name) {
    return 'Atualizar $name …';
  }

  @override
  String get dkUpdateNow => 'Atualizar agora';

  @override
  String get dkUpdateShort => 'Nova';

  @override
  String dkUpdateTitle(String name) {
    return 'Atualizar $name?';
  }

  @override
  String get dkVolumes => 'Volumes';

  @override
  String get download => 'Baixar';

  @override
  String downloadDone(String file) {
    return '$file baixado';
  }

  @override
  String get downloadHint => 'O nó baixa o arquivo diretamente para um armazenamento';

  @override
  String get downloadIso => 'Baixar ISO';

  @override
  String get downloadSecurityHint =>
      'Só é usado HTTPS com verificação de certificado. Obtenha URLs e checksums no site oficial do fornecedor.';

  @override
  String get downloadTemplates => 'Baixar templates';

  @override
  String get downloadTitle => 'Baixar ISO / template';

  @override
  String get downloadUrl => 'URL HTTPS';

  @override
  String downloadingFile(String file) {
    return 'Baixar $file';
  }

  @override
  String durationDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(days, locale: localeName, other: '$days dias', one: '1 dia');
    return '$_temp0';
  }

  @override
  String durationDaysHours(int days, int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days dias $hours h',
      one: '1 dia $hours h',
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
  String get editConfiguration => 'Editar configuração';

  @override
  String get editServer => 'Editar servidor';

  @override
  String get enabled => 'Ativado';

  @override
  String get errorApiTitle => 'O Proxmox informou um erro';

  @override
  String get errorAuthHint => 'Verifique o nome de usuário, o token ou a senha e as permissões do usuário.';

  @override
  String get errorAuthTitle => 'Falha no login';

  @override
  String get errorCertificateChangedHint =>
      'O servidor apresentou um certificado diferente do que está fixado. Se você o renovou, confira o novo certificado e confie nele.';

  @override
  String get errorCertificateChangedTitle => 'O certificado mudou';

  @override
  String get errorCertificateHint =>
      'O certificado do servidor ainda não é confiável. Confira a impressão digital dele para continuar.';

  @override
  String get errorCertificateTitle => 'Certificado não confiável';

  @override
  String get errorConnectionHint =>
      'Verifique o endereço e se este dispositivo está na mesma rede ou VPN que o servidor.';

  @override
  String get errorConnectionTitle => 'Servidor inacessível';

  @override
  String get errorMissingSecretHint =>
      'As credenciais salvas não estão mais neste dispositivo. Edite o servidor e informe-as novamente.';

  @override
  String get errorMissingSecretTitle => 'Credenciais ausentes';

  @override
  String get errorPermissionHint => 'O usuário ou token não tem as permissões do Proxmox necessárias para esta ação.';

  @override
  String get errorPermissionTitle => 'Permissão negada';

  @override
  String get errorProtocolHint => 'O servidor enviou uma resposta inesperada. Este é um servidor Proxmox VE?';

  @override
  String get errorProtocolTitle => 'Resposta inesperada';

  @override
  String get errorTimeoutTitle => 'O tempo de conexão se esgotou';

  @override
  String get errorUnknownTitle => 'Algo deu errado';

  @override
  String get favoriteMissing => 'Não encontrada neste servidor';

  @override
  String get favorites => 'Favoritos';

  @override
  String get favoritesEmpty => 'Marque instâncias com a estrela para vê-las aqui.';

  @override
  String get fileName => 'Nome do arquivo';

  @override
  String get filterAll => 'Todos';

  @override
  String get filterRunning => 'Ativas';

  @override
  String get filterStopped => 'Paradas';

  @override
  String get firewall => 'Firewall';

  @override
  String get firewallHint => 'Aplicar as regras de firewall do Proxmox a esta interface';

  @override
  String get firmware => 'Firmware';

  @override
  String get fmAccessChange => 'Alterar conexão SSH';

  @override
  String fmAccessChanged(String name) {
    return '$name mudou desde que esta conexão foi escolhida. Pode ser outro sistema com o mesmo número ou nome.';
  }

  @override
  String get fmAccessDemo => 'A demonstração não tem conexão SSH para este sistema';

  @override
  String get fmAccessHint =>
      'Escolha a conexão SSH que leva a este sistema. O app verifica se é mesmo assim. Você vê e altera só o que o usuário conectado pode.';

  @override
  String get fmAccessNone => 'Escolher ou configurar uma conexão SSH';

  @override
  String fmAccessUnprovenBody(String address, String name) {
    return 'A conexão funciona, mas com este usuário o app não consegue saber qual máquina é. Se $address não for $name, depois você alteraria arquivos no sistema errado.';
  }

  @override
  String get fmAccessUnprovenDo => 'Sim, usar';

  @override
  String fmAccessUnprovenTitle(String name) {
    return 'Isto leva a $name?';
  }

  @override
  String fmActionsFor(String name) {
    return 'Ações para $name';
  }

  @override
  String get fmAdd => 'Enviar ou criar';

  @override
  String get fmArchiveDamaged => 'O arquivo compactado está danificado';

  @override
  String get fmArchiveDamagedHint =>
      'O conteúdo não corresponde às somas de verificação ou à estrutura. Nada foi extraído.';

  @override
  String get fmArchiveDuplicate => 'aparece duas vezes';

  @override
  String fmArchiveHolds(String files, String size) {
    return '$files, $size extraídos';
  }

  @override
  String get fmArchiveHostile => 'O arquivo compactado parece perigoso';

  @override
  String get fmArchiveHostileHint => 'Foi feito para inflar até um tamanho enorme. O app não o extrai.';

  @override
  String get fmArchiveIncompleteHint => 'Falta o final. Nada foi extraído.';

  @override
  String fmArchiveLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entradas serão omitidas por serem inseguras ou sem suporte',
      one: '$count entrada será omitida por ser insegura ou sem suporte',
    );
    return '$_temp0';
  }

  @override
  String get fmArchiveReading => 'Lendo o arquivo compactado …';

  @override
  String get fmArchiveUnsafeLink => 'link para fora';

  @override
  String get fmArchiveUnsafePath => 'leva para fora da pasta';

  @override
  String get fmArchiveUnsupported => 'criptografado ou método desconhecido';

  @override
  String get fmAscending => 'Crescente';

  @override
  String get fmBroken => 'destino ausente';

  @override
  String fmCancelTransfer(String name) {
    return 'Cancelar $name';
  }

  @override
  String get fmCancelled => 'Cancelado';

  @override
  String get fmChangedBody =>
      'Alguém ou algo alterou este arquivo depois que você o abriu. Sobrescrever substitui essas alterações; a versão do sistema fica como cópia. Recarregar descarta suas alterações.';

  @override
  String get fmChangedDeleted =>
      'Este arquivo não existe mais no sistema. Salvar o cria novamente. Então só o proprietário poderá abri-lo.';

  @override
  String get fmChangedLoad => 'Recarregar';

  @override
  String get fmChangedOutside => 'Este arquivo foi alterado no sistema enquanto estava aberto aqui.';

  @override
  String get fmChangedOverwrite => 'Salvar mesmo assim';

  @override
  String get fmClearTransfers => 'Limpar concluídas';

  @override
  String fmClipCopy(String host, String what) {
    return 'Copiar $what de $host';
  }

  @override
  String fmClipMove(String host, String what) {
    return 'Mover $what em $host';
  }

  @override
  String get fmClipWhere => 'Abra a pasta de destino, em qualquer sistema.';

  @override
  String fmCloseTab(String name) {
    return 'Fechar a aba $name';
  }

  @override
  String get fmCompareTitle => 'Desta versão para o seu texto';

  @override
  String get fmCompress => 'Compactar';

  @override
  String get fmCompressDo => 'Compactar';

  @override
  String get fmCompressHint =>
      'Só o usuário conectado pode abrir o arquivo compactado, seja qual for o conteúdo. O conteúdo passa por este telefone.';

  @override
  String get fmCompressTarHint => 'mantém permissões e links do Linux';

  @override
  String get fmCompressZipHint => 'abre em qualquer lugar, também no Windows';

  @override
  String get fmConfigFiles => 'Arquivos de configuração';

  @override
  String get fmConflictFolderHint => 'Pastas nunca são mescladas nem sobrescritas.';

  @override
  String get fmConflictHint =>
      'Sobrescrever grava definitivamente o novo conteúdo nos arquivos existentes. O proprietário, as permissões e as listas de acesso deles permanecem.';

  @override
  String fmConflictLargeHint(int mib) {
    return 'O app não sobrescreve arquivos com mais de $mib MiB: uma queda de conexão poderia deixar um pela metade. Mantenha ambos ou exclua o antigo antes.';
  }

  @override
  String get fmConflictMoveHint => 'Mover nunca substitui nada. Mantenha ambos ou exclua antes o que já existe.';

  @override
  String fmConflictTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nomes já existem',
      one: '$count nome já existe',
    );
    return '$_temp0';
  }

  @override
  String get fmCopyAccessBody =>
      'O app não consegue saber se um original é protegido por uma lista de acesso (ACL). Com as mesmas permissões, mais usuários poderiam ler a cópia do que o original.';

  @override
  String get fmCopyAccessPrivate => 'Só o proprietário';

  @override
  String get fmCopyAccessSame => 'Mesmas permissões do original';

  @override
  String get fmCopyAccessTitle => 'Quem pode abrir as cópias?';

  @override
  String get fmCopyHere => 'Copiar aqui';

  @override
  String fmCopyHereTo(String host) {
    return 'Copiar para $host';
  }

  @override
  String get fmCopyPath => 'Copiar caminho';

  @override
  String get fmCopyTo => 'Copiar para …';

  @override
  String get fmCounting => 'Verificando o conteúdo …';

  @override
  String get fmCriticalAdd => 'Colocar em uma pasta do sistema?';

  @override
  String get fmCriticalBody =>
      'O sistema ou a entrada depende disto. Um erro pode parar serviços, bloquear seu acesso ou impedir a inicialização.';

  @override
  String get fmCriticalDelete => 'O sistema ou a entrada depende disto.';

  @override
  String fmCriticalSave(String name) {
    return 'Salvar o arquivo de sistema $name?';
  }

  @override
  String get fmCrossFrom => 'De';

  @override
  String get fmCrossHint =>
      'Tudo passa criptografado por este telefone, sem ser salvo nele. Isso consome dados de download e upload. Proprietários, listas de acesso e permissões especiais não são copiados.';

  @override
  String get fmCrossMoveHint =>
      'O original permanece. O app não move entre sistemas; você pode excluí-lo depois de conferir a cópia.';

  @override
  String get fmCrossPrivate => 'Só o usuário conectado pode abri-los';

  @override
  String get fmCrossPrivateHint =>
      'Caso contrário, as cópias recebem as permissões dos originais, sem conhecer as listas de acesso.';

  @override
  String get fmCrossTitle => 'Copiar para outro sistema';

  @override
  String get fmCrossTo => 'Para';

  @override
  String get fmCrossVerify => 'Reler e comparar';

  @override
  String get fmCrossVerifyHint => 'Comprova que cada arquivo chegou sem alterações. Usa cerca do dobro de dados.';

  @override
  String get fmDeleteBody => 'Isto não pode ser desfeito.';

  @override
  String fmDeleteFolderBody(String files, String folders) {
    return 'Isto exclui $files em $folders permanentemente. Não pode ser desfeito.';
  }

  @override
  String fmDeleteMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Excluir $count itens?',
      one: 'Excluir $count item?',
    );
    return '$_temp0';
  }

  @override
  String fmDeleteSize(String size) {
    return 'Tamanho: $size';
  }

  @override
  String fmDeleteTitle(String name) {
    return 'Excluir $name?';
  }

  @override
  String fmDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens excluídos',
      one: '$count item excluído',
    );
    return '$_temp0';
  }

  @override
  String get fmDeleting => 'Excluindo …';

  @override
  String get fmDescending => 'Decrescente';

  @override
  String get fmDiscard => 'Descartar';

  @override
  String fmDone(String size) {
    return 'Concluído, $size';
  }

  @override
  String get fmDownload => 'Baixar';

  @override
  String get fmEmpty => 'Esta pasta está vazia';

  @override
  String get fmEnter => 'Abrir';

  @override
  String fmEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count itens', one: '$count item');
    return '$_temp0';
  }

  @override
  String get fmErrAttributes => 'Não é possível manter proprietário ou permissões';

  @override
  String get fmErrAttributesCopied => 'Tudo foi copiado, mas algumas pastas só podem ser abertas pelo proprietário.';

  @override
  String get fmErrAttributesHint => 'O usuário conectado não pode defini-los. Nada foi alterado.';

  @override
  String get fmErrChanged => 'Alterado nesse meio-tempo';

  @override
  String fmErrChangedHint(String path) {
    return '$path não é mais o que você viu. Nada mais foi alterado.';
  }

  @override
  String get fmErrCrossDevice => 'Em outro sistema de arquivos';

  @override
  String get fmErrCrossDeviceHint => 'Não pode ser simplesmente movido para lá.';

  @override
  String get fmErrDevice => 'O celular não consegue abrir isto';

  @override
  String get fmErrDeviceFull => 'Sem espaço no celular';

  @override
  String get fmErrDeviceHint => 'Escolha outro local ou arquivo.';

  @override
  String get fmErrExists => 'Já existe';

  @override
  String fmErrExistsHint(String name) {
    return '$name já existe lá. Nada foi sobrescrito.';
  }

  @override
  String get fmErrFailed => 'O servidor recusou';

  @override
  String get fmErrIncomplete => 'Transferência incompleta';

  @override
  String get fmErrIncompleteHint => 'O que chegou não corresponde ao original. O destino não foi substituído.';

  @override
  String get fmErrIntoItself => 'Uma pasta não cabe nela mesma';

  @override
  String get fmErrLost => 'Conexão perdida';

  @override
  String get fmErrLostHint => 'Não é certo se a última alteração teve efeito. Verifique a pasta antes de repetir.';

  @override
  String get fmErrMount => 'Há algo montado aqui';

  @override
  String fmErrMountHint(String path) {
    return '$path é outro sistema de arquivos, talvez um disco ou compartilhamento. Não é excluído daqui.';
  }

  @override
  String get fmErrNoSftp => 'Sem acesso a arquivos';

  @override
  String get fmErrNoSftpHint =>
      'O servidor SSH não oferece SFTP. O app não altera isso; o terminal continua funcionando.';

  @override
  String get fmErrNoSpace => 'Sem espaço';

  @override
  String get fmErrNoSpaceHint => 'O sistema de arquivos do servidor está cheio.';

  @override
  String get fmErrNotFound => 'Não existe mais';

  @override
  String fmErrNotFoundHint(String path) {
    return '$path não existe.';
  }

  @override
  String get fmErrPermission => 'Sem permissão';

  @override
  String fmErrPermissionHint(String path) {
    return 'O usuário conectado não pode fazer isso com $path.';
  }

  @override
  String get fmErrProtected => 'Parte do sistema';

  @override
  String fmErrProtectedHint(String path) {
    return 'Sem $path o sistema não funcionaria. O app não o exclui nem move.';
  }

  @override
  String get fmErrReadOnly => 'Sistema de arquivos somente leitura';

  @override
  String get fmErrTooMany => 'Grande demais para isto';

  @override
  String fmErrTooManyHint(int count) {
    return 'O app lida com no máximo $count itens de uma vez. Use o terminal para isso.';
  }

  @override
  String get fmErrUnsafe => 'Não pode ser sobrescrito com segurança';

  @override
  String get fmErrUnsupported => 'Não é possível com isto';

  @override
  String get fmExecute => 'Executar';

  @override
  String get fmExternal => 'Outros servidores SSH';

  @override
  String get fmExtract => 'Extrair';

  @override
  String get fmExtractFolder => 'Nome da nova pasta';

  @override
  String get fmExtractHint =>
      'A extração sempre cria uma nova pasta e nunca sobrescreve nada. O conteúdo passa por este telefone, porque o SFTP não extrai no servidor.';

  @override
  String get fmExtractInto => 'Pasta de destino';

  @override
  String get fmExtractKeep => 'Permissões do arquivo compactado';

  @override
  String get fmExtractKeepHint =>
      'Caso contrário, só o usuário conectado pode abrir os arquivos. Os outros nunca podem gravar.';

  @override
  String fmFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count arquivos', one: '$count arquivo');
    return '$_temp0';
  }

  @override
  String fmFilesOf(String name) {
    return 'Arquivos de $name';
  }

  @override
  String get fmFind => 'Localizar';

  @override
  String get fmFindSpace => 'O que ocupa o espaço?';

  @override
  String fmFirst(String name) {
    return '$name em seguida';
  }

  @override
  String fmFolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count pastas', one: '$count pasta');
    return '$_temp0';
  }

  @override
  String get fmForeverHint => 'Libera espaço. Não pode ser desfeito.';

  @override
  String fmFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count resultados nesta pasta',
      one: '$count resultado nesta pasta',
    );
    return '$_temp0';
  }

  @override
  String fmFoundMany(int count) {
    return 'Os primeiros $count resultados. Digite mais para refinar.';
  }

  @override
  String fmFree(String free, String size) {
    return '$free de $size livres';
  }

  @override
  String get fmGoTo => 'Ir para caminho';

  @override
  String get fmGroup => 'Grupo';

  @override
  String get fmGroupAclHint =>
      'Se esta entrada tiver uma lista de acesso (ACL), as permissões do grupo também valem para os usuários e grupos dela.';

  @override
  String get fmHidden => 'Arquivos ocultos';

  @override
  String get fmHiddenHint => 'Nomes que começam com ponto, também as cópias deste app';

  @override
  String get fmHomeFolder => 'Pasta pessoal';

  @override
  String get fmHomeSearch => 'Buscar sistemas';

  @override
  String get fmInPlaceDo => 'Gravar diretamente';

  @override
  String get fmInPlaceNoBackup =>
      'Você não pode criar arquivos nesta pasta, então não há cópia. Se a conexão cair durante a gravação, o arquivo pode ficar incompleto.';

  @override
  String get fmInPlaceTitle => 'Gravar diretamente no arquivo?';

  @override
  String fmInterrupted(String amount) {
    return 'Interrompido em $amount';
  }

  @override
  String get fmKeepBoth => 'Manter ambos';

  @override
  String get fmKeepEditing => 'Continuar editando';

  @override
  String get fmKindFile => 'Arquivo';

  @override
  String get fmKindFolder => 'Pasta';

  @override
  String get fmKindLink => 'Link';

  @override
  String get fmKindSpecial => 'Dispositivo ou socket';

  @override
  String get fmLineNumbers => 'Números de linha';

  @override
  String fmLinksOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count links omitidos porque levam para fora',
      one: '$count link omitido porque leva para fora',
    );
    return '$_temp0';
  }

  @override
  String get fmLogs => 'Ver os registros';

  @override
  String get fmMatchCase => 'Diferenciar maiúsculas';

  @override
  String fmMatchOf(int at, int count) {
    return '$at de $count';
  }

  @override
  String get fmModified => 'Modificado';

  @override
  String fmMorePlaces(int count) {
    return 'Mais locais ($count)';
  }

  @override
  String get fmMountsUnknown =>
      'O servidor não informa se há um disco ou compartilhamento montado dentro. Nesse caso, o conteúdo dele também seria excluído.';

  @override
  String get fmMove => 'Mover';

  @override
  String get fmMoveByCopy =>
      'O app só pode copiá-lo para lá, pelo celular e usando dados. Listas de acesso e atributos especiais não são copiados. Por isso o original fica. Exclua-o você mesmo depois de verificar a cópia.';

  @override
  String get fmMoveByCopyDo => 'Copiar em vez disso';

  @override
  String get fmMoveHere => 'Mover para cá';

  @override
  String get fmMoveTo => 'Mover para …';

  @override
  String get fmMoving => 'Movendo …';

  @override
  String get fmNameInvalid => 'Este nome não é possível';

  @override
  String get fmNameTaken => 'Este nome já existe aqui';

  @override
  String get fmNewFile => 'Novo arquivo de texto';

  @override
  String get fmNewFolder => 'Nova pasta';

  @override
  String get fmNewTab => 'Nova aba';

  @override
  String get fmNext => 'Próximo';

  @override
  String get fmNoHost => 'Este host SSH não existe mais.';

  @override
  String get fmNoTransfers => 'Nenhuma transferência';

  @override
  String get fmNoVersions => 'O app mantém a versão anterior a cada salvamento. Ainda não há nenhuma.';

  @override
  String fmNotSetUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sistemas sem conexão SSH',
      one: '$count sistema sem conexão SSH',
    );
    return '$_temp0';
  }

  @override
  String get fmNotText => 'Este não é um arquivo de texto. Você pode baixá-lo.';

  @override
  String get fmNothingFound => 'Nada encontrado';

  @override
  String get fmOnePane => 'Uma janela';

  @override
  String get fmOnlyHidden => 'Aqui só há arquivos ocultos. Você pode mostrá-los em “Exibição”.';

  @override
  String get fmOpenFolder => 'Abrir';

  @override
  String get fmOpenInTab => 'Abrir em nova aba';

  @override
  String get fmOpenText => 'Abrir como texto';

  @override
  String get fmOtherServerOpen => 'Sim, abrir';

  @override
  String fmOtherServerUnproven(String server, String address, String name) {
    return 'O app não está conectado a $server agora, então não pode verificar. $address ainda é $name? Se não for, você alteraria arquivos no sistema errado.';
  }

  @override
  String get fmOthers => 'Outros';

  @override
  String fmOverwrite(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sobrescrever $count arquivos',
      one: 'Sobrescrever $count arquivo',
    );
    return '$_temp0';
  }

  @override
  String fmOverwriteTitle(String name) {
    return 'Substituir $name?';
  }

  @override
  String get fmOwner => 'Proprietário';

  @override
  String get fmOwnerChange => 'Alterar proprietário';

  @override
  String get fmOwnerFolder => 'Só a pasta muda, não o conteúdo.';

  @override
  String fmOwnerOf(String name) {
    return 'Proprietário de $name';
  }

  @override
  String get fmOwnerSpecialBits => 'Um programa com permissões especiais (setuid, capabilities) as perde.';

  @override
  String get fmOwnerUnknown => 'Esse nome não existe aqui. Um número também serve.';

  @override
  String get fmPartEnd => 'Fim do arquivo';

  @override
  String fmPartHint(String size) {
    return 'Arquivos acima de $size são mostrados em partes e não podem ser editados aqui.';
  }

  @override
  String fmPartOf(String from, String to, String size) {
    return '$from a $to de $size';
  }

  @override
  String get fmPartStart => 'Início do arquivo';

  @override
  String get fmPath => 'Caminho';

  @override
  String get fmPathInvalid => 'Um caminho começa com /';

  @override
  String fmPause(String name) {
    return 'Pausar $name';
  }

  @override
  String get fmPauseAll => 'Pausar tudo';

  @override
  String fmPaused(String amount) {
    return 'Pausado em $amount';
  }

  @override
  String get fmPermissions => 'Permissões';

  @override
  String get fmPermissionsChange => 'Alterar permissões';

  @override
  String fmPermissionsOf(String name) {
    return 'Permissões de $name';
  }

  @override
  String get fmPictureFailed => 'Esta imagem não pode ser mostrada. Você pode baixá-la.';

  @override
  String fmPictureTooLarge(String size) {
    return 'Imagens acima de $size não são mostradas aqui. Você pode baixá-la.';
  }

  @override
  String get fmPin => 'Fixar';

  @override
  String get fmPlaceAdd => 'Adicionar pasta';

  @override
  String get fmPlaceDocker => 'Dados do Docker';

  @override
  String fmPlaceEdit(String name) {
    return 'Editar $name';
  }

  @override
  String get fmPlaceEtc => 'Configuração do sistema';

  @override
  String get fmPlaceLog => 'Registros do sistema';

  @override
  String get fmPlaceMnt => 'Armazenamento montado';

  @override
  String get fmPlaceName => 'Nome (opcional)';

  @override
  String get fmPlaceNas => 'Compartilhamentos do NAS';

  @override
  String get fmPlaceOpt => 'Software adicional';

  @override
  String get fmPlacePve => 'Configuração do Proxmox';

  @override
  String fmPlaceRemove(String name) {
    return 'Remover $name';
  }

  @override
  String get fmPlaceRoot => 'Todo o sistema de arquivos';

  @override
  String get fmPlaceSrv => 'Dados de serviços';

  @override
  String get fmPlaceUsers => 'Pastas de usuários';

  @override
  String get fmPlaceVz => 'Armazenamento local do Proxmox';

  @override
  String get fmPlaces => 'Acesso rápido';

  @override
  String get fmPlacesEdit => 'Editar acesso rápido';

  @override
  String get fmPlacesHint => 'Outras pastas importantes aparecem aqui depois que o app se conectar e as encontrar.';

  @override
  String get fmPlacesOn => 'Sistema';

  @override
  String fmPlacesOwn(String host) {
    return 'Suas pastas em $host';
  }

  @override
  String get fmPlacesOwnEmpty => 'Adicione pastas que você usa com frequência. A estrela em uma pasta faz o mesmo.';

  @override
  String get fmPrevious => 'Anterior';

  @override
  String fmProgressOf(int done, int total) {
    return '$done de $total';
  }

  @override
  String get fmRead => 'Ler';

  @override
  String get fmRecent => 'Abertos recentemente';

  @override
  String get fmRecentClear => 'Limpar histórico';

  @override
  String get fmRecentCleared => 'Histórico limpo';

  @override
  String get fmRecentEmpty =>
      'Os arquivos de texto que você abrir aparecem aqui. Só o local e a hora são guardados, só neste celular.';

  @override
  String get fmRecentKeep => 'Lembrar arquivos abertos';

  @override
  String get fmRecentOff => 'O histórico está desativado. O app não guarda quais arquivos você abre.';

  @override
  String get fmRecentOptions => 'Opções do histórico';

  @override
  String get fmRecentRemove => 'Remover do histórico';

  @override
  String get fmReconnecting => 'Conexão perdida, tentando de novo …';

  @override
  String get fmRedo => 'Refazer';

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
  String get fmRename => 'Renomear';

  @override
  String fmRenameTitle(String name) {
    return 'Renomear $name';
  }

  @override
  String get fmReplace => 'Substituir';

  @override
  String get fmReplaceAll => 'Substituir tudo';

  @override
  String get fmReplaceWith => 'Substituir por';

  @override
  String get fmResumeAll => 'Retomar tudo';

  @override
  String fmRetryTransfer(String name) {
    return 'Transferir $name novamente';
  }

  @override
  String get fmReview => 'Suas alterações';

  @override
  String fmReviewCount(int added, int removed) {
    return 'Linhas adicionadas: $added, removidas: $removed';
  }

  @override
  String get fmReviewFirst => 'Mostrar alterações antes de salvar';

  @override
  String get fmReviewNone => 'Não há diferenças';

  @override
  String get fmReviewRough => 'Os arquivos são diferentes demais para comparar linha por linha.';

  @override
  String get fmReviewShow => 'Mostrar alterações';

  @override
  String get fmRootHint => 'Você trabalha aqui com permissões de root';

  @override
  String get fmSaveUnknown =>
      'Conexão perdida. Não é certo se o arquivo foi salvo. Seu texto ainda está aqui; salve de novo para saber.';

  @override
  String get fmSaved => 'Salvo. A versão anterior foi mantida.';

  @override
  String get fmSavedNoBackup => 'Salvo, sem cópia';

  @override
  String get fmSearch => 'Pesquisar';

  @override
  String get fmSearchBelow => 'Pesquisar também em subpastas';

  @override
  String get fmSearchHint => 'Nome';

  @override
  String get fmSelectAll => 'Selecionar tudo';

  @override
  String fmSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selecionados',
      one: '$count selecionado',
    );
    return '$_temp0';
  }

  @override
  String get fmSetUp => 'Configurar';

  @override
  String get fmShowFolder => 'Abrir pasta';

  @override
  String get fmShowPicture => 'Mostrar imagem';

  @override
  String get fmShowRights => 'Mostrar permissões e proprietário';

  @override
  String get fmSkip => 'Ignorar';

  @override
  String get fmSkipDenied => 'sem permissão';

  @override
  String get fmSkipMount => 'outro disco';

  @override
  String get fmSkipNetwork => 'compartilhamento de rede';

  @override
  String get fmSkipVirtual => 'virtual, não ocupa espaço';

  @override
  String fmSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos especiais ignorados',
      one: '$count arquivo especial ignorado',
    );
    return '$_temp0';
  }

  @override
  String get fmSourceChanged => 'o original mudou nesse meio-tempo';

  @override
  String get fmSpace => 'Análise de espaço';

  @override
  String get fmSpaceCut => 'Entradas demais: só uma parte foi contada. Comece em uma subpasta.';

  @override
  String get fmSpaceDirect => 'Arquivos diretamente aqui';

  @override
  String get fmSpaceFolders => 'Pastas por tamanho';

  @override
  String get fmSpaceLargestFiles => 'Maiores arquivos';

  @override
  String get fmSpaceLargestFolders => 'Maiores pastas';

  @override
  String get fmSpaceMountsUnknown =>
      'O servidor não informa o que está montado. Compartilhamentos e outros discos podem estar incluídos.';

  @override
  String get fmSpaceNote =>
      'Contam os tamanhos informados pelo SFTP. Arquivos com lacunas, como discos de VM, parecem maiores do que o espaço que ocupam, e hard links contam todas as vezes. Nada é alterado ou excluído.';

  @override
  String get fmSpacePartly => 'em parte';

  @override
  String get fmSpaceSkipped => 'Não contado';

  @override
  String fmSpaceSoFar(String files, String size) {
    return 'Até agora $files, $size';
  }

  @override
  String get fmSpaceUpTo => 'Um nível acima';

  @override
  String fmSpaceUsedBy(String path, String size) {
    return '$size em $path';
  }

  @override
  String get fmSpaceVirtual => 'Esta pasta vem do kernel e não ocupa espaço.';

  @override
  String get fmStateConnected => 'conectado';

  @override
  String get fmStateOff => 'desligado';

  @override
  String fmStorageMounted(String path) {
    return 'Fica no armazenamento montado $path. Outros sistemas também podem usá-lo.';
  }

  @override
  String fmStorageShared(String path) {
    return 'Fica no armazenamento de rede $path. Uma alteração é vista por todos que o usam.';
  }

  @override
  String fmSwitchServer(String name) {
    return 'Mudar para $name';
  }

  @override
  String get fmSwitchServerBody =>
      'Este sistema pertence a outro servidor Proxmox. A mudança encerra pastas abertas, transferências e sessões de terminal.';

  @override
  String fmSwitchServerTitle(String name) {
    return 'Mudar para $name?';
  }

  @override
  String get fmSystemsUnknown => 'Os sistemas aparecem aqui depois que o app se conectar a este servidor.';

  @override
  String fmTabCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count abas', one: '$count aba');
    return '$_temp0';
  }

  @override
  String fmTabOf(String folder, String host) {
    return '$folder em $host';
  }

  @override
  String get fmTabs => 'Pastas abertas';

  @override
  String get fmTarget => 'Aponta para';

  @override
  String get fmTerminalHere => 'Terminal nesta pasta';

  @override
  String get fmTerminalHereNot =>
      'O nome desta pasta não é seguro para um comando. Abra o terminal e vá até lá manualmente.';

  @override
  String fmTerminalOf(String name) {
    return 'Terminal de $name';
  }

  @override
  String fmTimeLeft(String time) {
    return 'faltam $time';
  }

  @override
  String get fmTitle => 'Arquivos';

  @override
  String get fmToTrash => 'Mover para a lixeira';

  @override
  String get fmToTrashHint => 'Pode ser restaurado. Ocupa o mesmo espaço até você esvaziar a lixeira.';

  @override
  String fmTooLargeToSave(String size) {
    return 'Aqui só é possível editar arquivos de até $size';
  }

  @override
  String get fmTransfers => 'Transferências';

  @override
  String fmTransfersDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transferências concluídas',
      one: '$count transferência concluída',
    );
    return '$_temp0';
  }

  @override
  String fmTransfersFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count falharam', one: '$count falhou');
    return '$_temp0';
  }

  @override
  String get fmTransfersHint =>
      'Mantenha o app aberto durante a transferência. O que for interrompido pode continuar depois, mesmo após reiniciar.';

  @override
  String get fmTransfersOk => 'Sem erros';

  @override
  String fmTransfersOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transferências em aberto',
      one: '$count transferência em aberto',
    );
    return '$_temp0';
  }

  @override
  String get fmTrash => 'Lixeira';

  @override
  String fmTrashAbout(String host) {
    return 'Lixeira do usuário conectado em $host, compartilhada com o ambiente gráfico, se houver. Nada é excluído sozinho.';
  }

  @override
  String get fmTrashEmpty => 'A lixeira está vazia';

  @override
  String get fmTrashEmptyDo => 'Esvaziar lixeira';

  @override
  String get fmTrashEmptyTitle => 'Esvaziar a lixeira?';

  @override
  String fmTrashFrom(String folder) {
    return 'de $folder';
  }

  @override
  String get fmTrashNoTitle => 'Lixeira não é possível aqui';

  @override
  String get fmTrashNotPrivate =>
      'O app não consegue manter ali uma lixeira segura contra outros usuários. Você só pode excluir permanentemente.';

  @override
  String get fmTrashOtherDisk =>
      'Isto está em um compartilhamento de rede ou sistema de arquivos sem lixeira própria. Mover significaria copiar tudo. Você só pode excluir permanentemente.';

  @override
  String get fmTrashPurgeBody => 'Isto exclui permanentemente e não pode ser desfeito.';

  @override
  String get fmTrashRestore => 'Restaurar';

  @override
  String fmTrashRestored(String folder, String name) {
    return '$name está de volta em $folder';
  }

  @override
  String fmTrashStays(int count) {
    return 'Permanece, não pode ser excluído daqui: $count';
  }

  @override
  String fmTrashed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entradas movidas para a lixeira',
      one: '$count entrada movida para a lixeira',
    );
    return '$_temp0';
  }

  @override
  String get fmTwoPanes => 'Duas janelas';

  @override
  String get fmType => 'Tipo';

  @override
  String get fmUndo => 'Desfazer';

  @override
  String fmUnfit(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n nomes não são possíveis lá e foram ignorados',
      one: '1 nome não é possível lá e foi ignorado',
    );
    return '$_temp0';
  }

  @override
  String get fmUnpin => 'Desafixar';

  @override
  String get fmUnreadableName =>
      'O app não consegue representar este nome com exatidão. Por segurança, nada é alterado aqui; use o terminal.';

  @override
  String get fmUnsaved => 'Não salvo';

  @override
  String get fmUnsavedBody => 'Suas alterações neste arquivo não foram salvas.';

  @override
  String get fmUnsavedTitle => 'Descartar alterações?';

  @override
  String get fmUpload => 'Enviar do celular';

  @override
  String get fmVerified => 'verificado';

  @override
  String get fmVerifyUploads => 'Reler os envios';

  @override
  String get fmVerifyUploadsHint => 'Compara o que chegou com o arquivo. Usa a mesma quantidade de dados de novo.';

  @override
  String fmVerifying(String amount) {
    return 'Verificando $amount';
  }

  @override
  String get fmVersionLoad => 'Carregar no editor';

  @override
  String get fmVersionLoaded => 'Carregada no editor. Salve para usá-la.';

  @override
  String get fmVersions => 'Versões anteriores';

  @override
  String get fmVersionsHint =>
      'Ficam como arquivos ocultos ao lado do original, e só o proprietário dele pode lê-los. O app nunca os exclui sozinho.';

  @override
  String fmVersionsOf(String name) {
    return 'Versões anteriores de $name';
  }

  @override
  String get fmView => 'Exibição';

  @override
  String get fmWaiting => 'Aguardando';

  @override
  String fmWaitingAt(int n) {
    return 'Aguardando, posição $n';
  }

  @override
  String get fmWorldWritable => 'Qualquer usuário do sistema poderia alterar isto.';

  @override
  String get fmWrapLines => 'Quebrar linhas longas';

  @override
  String get fmWrite => 'Gravar';

  @override
  String get forget => 'Esquecer';

  @override
  String get forgetCertificateBody => 'Na próxima conexão, você terá de conferir o certificado novamente.';

  @override
  String get forgetCertificateTitle => 'Esquecer o certificado?';

  @override
  String fragmentation(String value) {
    return 'Fragmentação $value';
  }

  @override
  String freeOf(String free, String total) {
    return '$free livres de $total';
  }

  @override
  String freeRam(String free) {
    return '$free de RAM livre';
  }

  @override
  String get fromUrlTab => 'Por URL';

  @override
  String get fullClone => 'Completo';

  @override
  String get fullCloneHint => 'Cópia independente de todos os discos; ocupa o espaço total em disco.';

  @override
  String get gatewayOptional => 'Gateway (opcional)';

  @override
  String get general => 'Geral';

  @override
  String growDisk(String disk) {
    return 'Ampliar $disk';
  }

  @override
  String get growDiskAction => 'Ampliar disco';

  @override
  String get guestAgent => 'QEMU Guest Agent';

  @override
  String get guestAgentHint => 'Ative se você instalar o qemu-guest-agent na VM';

  @override
  String guestDeleted(String name) {
    return 'Instância $name excluída';
  }

  @override
  String get guideHint => 'O app apenas digita o comando. É você quem o envia com Enter e responde às perguntas.';

  @override
  String get guideInsert => 'Inserir';

  @override
  String get guideNext => 'Próxima etapa';

  @override
  String get guidePrevious => 'Etapa anterior';

  @override
  String get hapticsHint => 'Vibrações curtas em ações e confirmações';

  @override
  String get hapticsTitle => 'Resposta tátil';

  @override
  String get hardware => 'Hardware';

  @override
  String get healthCritical => 'Crítico';

  @override
  String get healthGood => 'Bom';

  @override
  String get healthUnknown => 'Desconhecido';

  @override
  String get healthWarning => 'Alerta';

  @override
  String get healthy => 'Íntegro';

  @override
  String get hidePassword => 'Ocultar';

  @override
  String get historyAverage => 'Média';

  @override
  String historyClusterSource(String step) {
    return 'Dados RRD do Proxmox de todos os nós online, com média a cada $step.';
  }

  @override
  String get historyCpu => 'Uso de CPU';

  @override
  String get historyDay => 'Dia';

  @override
  String get historyHour => 'Hora';

  @override
  String get historyIn => 'Entrada';

  @override
  String get historyLatest => 'Atual';

  @override
  String get historyMemory => 'Uso de memória';

  @override
  String historyMemoryOf(String used, String total) {
    return '$used de $total';
  }

  @override
  String get historyMonth => 'Mês';

  @override
  String get historyNetwork => 'Tráfego de rede';

  @override
  String get historyNoData => 'O Proxmox ainda não tem dados para este período.';

  @override
  String get historyOpen => 'Abrir histórico';

  @override
  String get historyOut => 'Saída';

  @override
  String get historyPeak => 'Pico';

  @override
  String historySource(String node, String step) {
    return 'Dados RRD do Proxmox de $node, com média a cada $step.';
  }

  @override
  String get historyTitle => 'Histórico';

  @override
  String get historyWeek => 'Semana';

  @override
  String get historyYear => 'Ano';

  @override
  String get hostname => 'Nome do host';

  @override
  String get hostnameHint => 'ex.: web-01';

  @override
  String get ifaceBond => 'Bond';

  @override
  String get ifaceBridge => 'Bridge';

  @override
  String get ifaceBridgeVlanAware => 'Bridge com suporte a VLAN';

  @override
  String ifaceGateway(String address) {
    return 'gateway $address';
  }

  @override
  String get ifaceInactive => 'Inativa';

  @override
  String ifaceOn(String device) {
    return 'em $device';
  }

  @override
  String get ifacePending => 'Pendente';

  @override
  String get ifacePort => 'Porta de rede';

  @override
  String ifacePorts(String ports) {
    return 'portas $ports';
  }

  @override
  String get ifaceThisApp => 'Este app';

  @override
  String ifaceVlan(String id) {
    return 'VLAN $id';
  }

  @override
  String get inactive => 'Inativo';

  @override
  String get includeRam => 'Incluir RAM';

  @override
  String get includeRamHint => 'Salva o estado em execução; demora mais e precisa de espaço para a RAM';

  @override
  String get increase => 'Aumentar';

  @override
  String get instance => 'Instância';

  @override
  String instanceNotFound(int vmid) {
    return 'Instância $vmid não encontrada';
  }

  @override
  String get instances => 'Instâncias';

  @override
  String interfaceRemoved(String key) {
    return 'Interface $key removida';
  }

  @override
  String interfaceSaved(String key) {
    return 'Interface $key salva';
  }

  @override
  String get invalidNumber => 'Número inválido';

  @override
  String ioWait(String value) {
    return 'Espera de E/S $value';
  }

  @override
  String get ipAddressCidr => 'Endereço/prefixo';

  @override
  String ipNone(String family) {
    return 'sem $family';
  }

  @override
  String get ipOff => 'Nenhum';

  @override
  String get ipStatic => 'Estático';

  @override
  String get isoImage => 'Imagem ISO';

  @override
  String get jobRunNotFound => 'Nenhuma encontrada';

  @override
  String get jobRunUnknown => 'Indeterminada';

  @override
  String get jobRunUnknownHint =>
      'A última execução só é exibida quando pode ser atribuída a este job sem dúvida (agendamentos diários ou semanais).';

  @override
  String get keepDaily => 'Diários';

  @override
  String get keepHourly => 'Horários';

  @override
  String get keepLast => 'Últimos';

  @override
  String get keepMonthly => 'Mensais';

  @override
  String get keepSecretHint => 'Deixe em branco para manter o valor salvo';

  @override
  String get keepWeekly => 'Semanais';

  @override
  String get keepYearly => 'Anuais';

  @override
  String get languageSystem => 'Idioma do sistema';

  @override
  String get languageTitle => 'Idioma';

  @override
  String lastBackupAt(String time) {
    return 'Último backup: $time';
  }

  @override
  String get legalese => '© Colaboradores do GATGET · Apache License 2.0';

  @override
  String get licenses => 'Licenças de código aberto';

  @override
  String get linkedClone => 'Vinculado';

  @override
  String get linkedCloneHint =>
      'Compartilha os discos do template; rápido e pequeno, mas o template precisa continuar existindo.';

  @override
  String get linkedCloneOnlyTemplates => 'Clones vinculados só são possíveis a partir de templates.';

  @override
  String get load => 'Utilização';

  @override
  String loadAverage(String values) {
    return 'Carga $values';
  }

  @override
  String get loadFailed => 'Não foi possível carregar os dados do servidor.';

  @override
  String get lockAfterTitle => 'Bloquear após';

  @override
  String get lockFailed => 'Não foi desbloqueado. Tente novamente.';

  @override
  String get lockImmediately => 'Imediatamente';

  @override
  String get lockReason => 'Desbloquear o GATGET Node';

  @override
  String get lockReasonDisable => 'Confirme para desativar o bloqueio do app';

  @override
  String get lockReasonEnable => 'Confirme para ativar o bloqueio do app';

  @override
  String get lockSubtitle => 'Desbloqueie com impressão digital, rosto ou PIN do dispositivo.';

  @override
  String get lockTitle => 'O GATGET Node está bloqueado';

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
  String get login => 'Entrar';

  @override
  String loginTitle(String name) {
    return 'Entrar em $name';
  }

  @override
  String get lxcNetLiveHint => 'Alterações de rede em contêineres em execução valem imediatamente.';

  @override
  String get lxcSnapshotHint =>
      'Snapshots de contêineres exigem um armazenamento compatível com snapshots (ex.: ZFS, LVM-thin, Ceph). Snapshots não substituem backups.';

  @override
  String get machine => 'Tipo de máquina';

  @override
  String get manageServers => 'Gerenciar servidores';

  @override
  String get memory => 'Memória';

  @override
  String minutesLong(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count minutos', one: '1 minuto');
    return '$_temp0';
  }

  @override
  String missingPrivilege(String privilege) {
    return 'Sua conta não tem a permissão $privilege.';
  }

  @override
  String mntAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sistemas precisam de manutenção',
      one: '1 sistema precisa de manutenção',
    );
    return '$_temp0';
  }

  @override
  String get mntAvailable => 'Atualizações disponíveis';

  @override
  String get mntBackupChecking => 'Procurando o último backup…';

  @override
  String get mntBackupFirst => 'Fazer backup antes';

  @override
  String get mntBackupLastFailed => 'O último backup falhou.';

  @override
  String get mntBackupNone => 'Nenhum backup encontrado.';

  @override
  String mntBackupOld(String when) {
    return 'Último backup: $when – não é muito recente';
  }

  @override
  String mntBackupRecent(String when) {
    return 'Último backup: $when';
  }

  @override
  String get mntBackupSpace => 'O armazenamento de backups está ficando cheio. Talvez não caiba mais um backup.';

  @override
  String get mntBackupUnknown => 'Não foi possível ler o status do backup.';

  @override
  String get mntBrokenBlock => 'Uma instalação anterior não foi concluída. Conclua-a primeiro.';

  @override
  String get mntBrokenPackages => 'Pacotes com instalação incompleta';

  @override
  String get mntBrokenPackagesHint =>
      'Alguns pacotes estão instalados só pela metade ou não foram configurados. Isso precisa ser corrigido antes de novas atualizações.';

  @override
  String mntBusy(String program) {
    return 'O gerenciador de pacotes está em uso ($program). O app espera por ele e nunca remove o bloqueio.';
  }

  @override
  String get mntCertAutoHint =>
      'Normalmente, o próprio Proxmox renova este certificado. Se isso não acontecer, confira a lista de tarefas do nó.';

  @override
  String get mntCertCustomHint =>
      'Este é o seu próprio certificado. Renove-o da mesma forma que o instalou (por exemplo, via ACME); depois, este app pede que você confirme o novo.';

  @override
  String mntCertExpired(String date) {
    return 'Expirou em $date';
  }

  @override
  String get mntCertUnknown => 'Validade desconhecida';

  @override
  String mntCertValid(String date) {
    return 'Válido até $date';
  }

  @override
  String get mntCertificate => 'Certificado da interface web';

  @override
  String get mntCertificates => 'Certificados dos nós';

  @override
  String get mntCertificatesHint => 'Veja até quando são válidos';

  @override
  String get mntCertificatesIntro =>
      'O Proxmox renova os próprios certificados a tempo. Você só precisa agir se algum estiver prestes a expirar.';

  @override
  String get mntCertificatesTrusted => 'Impressões digitais aceitas por este app';

  @override
  String get mntChangelog => 'Mostrar changelog';

  @override
  String get mntChangelogUnavailable => 'Não há changelog disponível para este pacote.';

  @override
  String get mntCheck => 'Buscar atualizações';

  @override
  String get mntCheckAgain => 'Verificar novamente';

  @override
  String mntCheckAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Verificar $count sistemas',
      one: 'Verificar 1 sistema',
    );
    return '$_temp0';
  }

  @override
  String get mntCheckFailed => 'A última verificação falhou';

  @override
  String get mntCheckFailedHint => 'Verifique novamente para ver o motivo.';

  @override
  String mntCheckedAt(String when) {
    return 'Verificado: $when';
  }

  @override
  String get mntChecking => 'Buscando atualizações…';

  @override
  String mntCheckingAll(int done, int total) {
    return '$done de $total verificados';
  }

  @override
  String mntChecksBlocked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pontos impedem o upgrade',
      one: '1 ponto impede o upgrade',
    );
    return '$_temp0';
  }

  @override
  String mntChecksOk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count verificações aprovadas',
      one: '1 verificação aprovada',
    );
    return '$_temp0';
  }

  @override
  String get mntChecksPassed => 'Todas as verificações aprovadas';

  @override
  String mntChecksWarnings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pontos de atenção',
      one: '1 ponto de atenção',
    );
    return '$_temp0';
  }

  @override
  String get mntCkBackports => 'Os backports estão ativos';

  @override
  String get mntCkBackportsHint => 'Pacotes dos backports podem atrapalhar. Desative esse repositório para o upgrade.';

  @override
  String get mntCkBackup => 'Backup das últimas 24 horas';

  @override
  String get mntCkBackupHint => 'Sem um backup recente e bem-sucedido, não há como voltar atrás.';

  @override
  String get mntCkBootSpace => 'Espaço livre em /boot';

  @override
  String get mntCkBusy => 'Gerenciador de pacotes em uso';

  @override
  String get mntCkContainer => 'O Proxmox consegue executar a nova versão como contêiner';

  @override
  String mntCkContainerBad(String version) {
    return 'O pve-container $version do seu nó ainda não conhece esta versão. Depois do upgrade, o contêiner pode não iniciar. Atualize o nó primeiro.';
  }

  @override
  String get mntCkContainerUnknown =>
      'Não foi possível ler a versão do pve-container. Confira se o nó está atualizado.';

  @override
  String get mntCkExcluded => 'Dados fora do backup';

  @override
  String get mntCkExcludedHint =>
      'Estes volumes não estão em nenhum backup. Salve os dados importantes deles separadamente.';

  @override
  String mntCkFailedUnits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count serviços com falha',
      one: '1 serviço com falha',
    );
    return '$_temp0';
  }

  @override
  String mntCkForeign(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pacotes sem repositório',
      one: '1 pacote sem repositório',
    );
    return '$_temp0';
  }

  @override
  String get mntCkForeignHint => 'Instalados manualmente ou remanescentes. Eles não são atualizados no upgrade.';

  @override
  String mntCkHeld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pacotes retidos',
      one: '1 pacote retido',
    );
    return '$_temp0';
  }

  @override
  String get mntCkHeldHint => 'Pacotes retidos continuam na versão antiga e podem bloquear o upgrade.';

  @override
  String get mntCkNesting => 'Opção “Nesting” do contêiner';

  @override
  String get mntCkNestingHint =>
      'Versões mais novas precisam de “Nesting” em contêineres não privilegiados; sem isso, alguns serviços não iniciam. Ative-o nas opções do contêiner.';

  @override
  String get mntCkNoBroken => 'Nenhum pacote incompleto';

  @override
  String get mntCkNoHeld => 'Nenhum pacote retido';

  @override
  String get mntCkNoThirdParty => 'Nenhum repositório de terceiros';

  @override
  String get mntCkNotVerified => 'Backup não verificado';

  @override
  String get mntCkNotVerifiedHint =>
      'Só o Proxmox Backup Server consegue verificar arquivos de backup. Uma restauração de teste dá certeza.';

  @override
  String mntCkPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atualizações normais pendentes',
      one: '1 atualização normal pendente',
    );
    return '$_temp0';
  }

  @override
  String get mntCkPendingHint => 'Instale primeiro as atualizações normais.';

  @override
  String get mntCkRebootHint => 'Reinicie o sistema antes do upgrade.';

  @override
  String get mntCkRoot => 'Privilégios de root';

  @override
  String get mntCkServices => 'Programas com etapas próprias de upgrade';

  @override
  String get mntCkServicesHint =>
      'Bancos de dados e ambientes de execução costumam mudar de versão principal. Leia antes as notas de upgrade deles.';

  @override
  String get mntCkSources => 'Repositórios da distribuição';

  @override
  String mntCkSourcesMixed(String names) {
    return 'Há repositórios de outra versão ativos: $names';
  }

  @override
  String get mntCkSourcesNone => 'Nenhum repositório da distribuição está ativo.';

  @override
  String get mntCkSpace => 'Espaço livre em disco';

  @override
  String get mntCkSpaceUnknown => 'Não foi possível determinar.';

  @override
  String mntCkSpaceValue(String free, String needed) {
    return '$free livres, $needed recomendados';
  }

  @override
  String get mntCkSystem => 'Versão de partida compatível';

  @override
  String get mntCkSystemBad => 'O sistema não está mais na versão da qual este upgrade parte.';

  @override
  String mntCkThirdParty(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count repositórios de terceiros',
      one: '1 repositório de terceiros',
    );
    return '$_temp0';
  }

  @override
  String get mntCkThirdPartyHint =>
      'Descubra se eles já oferecem pacotes para a nova versão. Se não, desative-os antes do upgrade.';

  @override
  String get mntCkUpToDate => 'Todas as atualizações normais instaladas';

  @override
  String get mntCkVerified => 'Backup verificado';

  @override
  String get mntCkVerifyFailed => 'O backup não passou na verificação';

  @override
  String get mntConsoleOnlyHint =>
      'Neste sistema, só o próprio gerenciador de pacotes mostra tudo o que vai mudar, incluindo pacotes removidos e novas chaves de assinatura. Você confirma no console:';

  @override
  String get mntConsoleOnlyTitle => 'Instalar no console';

  @override
  String mntConsoleTab(String name) {
    return 'Upgrade de $name';
  }

  @override
  String get mntDetails => 'Detalhes';

  @override
  String mntDownloadSize(String size) {
    return '$size para baixar';
  }

  @override
  String mntDuration(String duration) {
    return 'Duração: $duration';
  }

  @override
  String get mntFailInterruptedBefore => 'Uma instalação anterior foi interrompida e precisa ser concluída primeiro.';

  @override
  String get mntFailLocked =>
      'Outro programa estava usando o gerenciador de pacotes. Tente novamente quando ele terminar.';

  @override
  String get mntFailNetwork => 'Não foi possível baixar os pacotes. Verifique a rede e os repositórios do sistema.';

  @override
  String get mntFailNoSpace => 'O disco está cheio. Libere espaço e verifique novamente.';

  @override
  String get mntFailPackage => 'Não foi possível instalar um pacote. A saída mostra qual.';

  @override
  String get mntFilterAll => 'Todos';

  @override
  String get mntFilterEmpty => 'Nenhum sistema correspondente.';

  @override
  String get mntFilterKind => 'Filtrar por tipo';

  @override
  String get mntFilterOutdated => 'Versão antiga';

  @override
  String get mntFilterProblems => 'Problemas';

  @override
  String get mntFilterRestart => 'Reinício';

  @override
  String get mntFilterUpdates => 'Atualizações';

  @override
  String mntFreeSpaceOn(String mount) {
    return 'Livre em $mount';
  }

  @override
  String get mntGiveUp => 'Parar de consultar';

  @override
  String get mntGiveUpHint =>
      'Isso não altera nada no sistema: uma instalação em andamento continua. Use quando o sistema tiver sido restaurado, substituído ou removido.';

  @override
  String get mntGiveUpTitle => 'Parar de consultar o resultado?';

  @override
  String get mntGuided => 'Atualizar vários em sequência';

  @override
  String get mntGuidedContinue => 'Continuar assim mesmo';

  @override
  String get mntGuidedDone => 'Todos os sistemas concluídos';

  @override
  String get mntGuidedDoneHint =>
      'Nenhum reinício é feito automaticamente. A visão geral mostra quais sistemas precisam reiniciar.';

  @override
  String get mntGuidedFinish => 'Concluir';

  @override
  String get mntGuidedHint =>
      'O app passa pelos sistemas um a um. Você confirma cada instalação; se uma falhar, o app para ali.';

  @override
  String mntGuidedInstall(String name) {
    return 'Verificar e atualizar $name';
  }

  @override
  String mntGuidedNext(String name) {
    return 'Continuar com $name';
  }

  @override
  String get mntGuidedSkip => 'Pular';

  @override
  String get mntGuidedSkipped => 'Pulado';

  @override
  String mntGuidedStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Começar com $count sistemas',
      one: 'Começar com 1 sistema',
    );
    return '$_temp0';
  }

  @override
  String get mntGuidedStopped =>
      'Esta atualização não foi bem-sucedida. Veja o que aconteceu antes de seguir para o próximo sistema.';

  @override
  String get mntGuidedTitle => 'Manutenção guiada';

  @override
  String get mntGuidedWaiting => 'Aguardando o resultado…';

  @override
  String get mntHeld => 'Retidos por você';

  @override
  String get mntHistory => 'Histórico de atualizações';

  @override
  String get mntHistoryEmpty => 'Nenhuma atualização instalada pelo app ainda.';

  @override
  String get mntHistoryNote => 'Mostra as atualizações iniciadas com este app neste dispositivo.';

  @override
  String get mntImpact => 'O que esperar';

  @override
  String get mntImpactDuration => 'Geralmente de 15 a 60 minutos; mais em discos lentos.';

  @override
  String get mntImpactLxc => 'O contêiner compartilha o kernel do nó; nenhum kernel é substituído.';

  @override
  String get mntImpactNoWayBack => 'Só é possível voltar atrás restaurando o backup.';

  @override
  String get mntImpactQuestions =>
      'O gerenciador de pacotes faz perguntas, por exemplo sobre arquivos de configuração alterados. Você decide no console.';

  @override
  String get mntImpactServices => 'Os serviços param e reiniciam durante o upgrade.';

  @override
  String get mntImpactVm => 'Um novo kernel é instalado e exige um reinício no final.';

  @override
  String get mntIncomplete => 'Resposta incompleta';

  @override
  String get mntIncompleteHint =>
      'A resposta do sistema foi cortada. Por isso, nada é mostrado como atualizado. Tente novamente.';

  @override
  String get mntIndexAge => 'Listas de pacotes de';

  @override
  String get mntInstall => 'Instalar atualizações…';

  @override
  String get mntInstallConfigNote => 'Os arquivos de configuração que você alterou permanecem como estão.';

  @override
  String get mntInstallNodeNote => 'Suas instâncias continuam em execução. O nó não é reiniciado automaticamente.';

  @override
  String get mntInstallNow => 'Instalar agora';

  @override
  String get mntInstallServicesNote => 'Os serviços podem reiniciar brevemente. O sistema em si não é reiniciado.';

  @override
  String mntInstallTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Instalar $count atualizações?',
      one: 'Instalar 1 atualização?',
    );
    return '$_temp0';
  }

  @override
  String get mntInstalledVersion => 'Versão instalada';

  @override
  String get mntJobFailed => 'A instalação falhou';

  @override
  String get mntJobInterrupted => 'Instalação interrompida';

  @override
  String get mntJobInterruptedHint =>
      'O sistema reiniciou ou a instalação foi encerrada antes de terminar. Verifique o sistema.';

  @override
  String get mntJobLost => 'Não foi possível determinar o resultado';

  @override
  String get mntJobLostHint =>
      'A instalação pode ter sido feita por completo, em parte ou não ter ocorrido. Verifique o sistema antes de instalar de novo.';

  @override
  String get mntJobNotStarted => 'A instalação não começou';

  @override
  String get mntJobNotStartedHint => 'A solicitação nunca chegou ao sistema. Nada foi instalado.';

  @override
  String get mntJobOtherServer => 'Isto pertence a um servidor diferente do que está ativo.';

  @override
  String get mntJobPlanChanged => 'As atualizações mudaram';

  @override
  String get mntJobPlanChangedHint =>
      'Surgiram novas versões de pacotes depois da sua confirmação. Nada foi instalado. Verifique novamente.';

  @override
  String get mntJobRunning => 'Instalando atualizações';

  @override
  String get mntJobRunningHint =>
      'A instalação roda no próprio sistema. Ela continua se você fechar o app ou perder a conexão.';

  @override
  String get mntJobSucceeded => 'Atualizações instaladas';

  @override
  String get mntJobSucceededHint => 'O gerenciador de pacotes terminou sem erros.';

  @override
  String get mntJobUnknown => 'Resultado ainda desconhecido';

  @override
  String get mntJobUnknownHint =>
      'Não está claro se a instalação começou. O app consulta isso assim que o sistema responder e não a inicia de novo.';

  @override
  String get mntJobWrongSystem => 'Sistema errado';

  @override
  String get mntJobWrongSystemHint => 'O sistema não é o que você verificou. Nada foi instalado.';

  @override
  String get mntKeptBack => 'Não instalados por enquanto';

  @override
  String mntKeptConfigs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos de configuração mantidos',
      one: '1 arquivo de configuração mantido',
    );
    return '$_temp0';
  }

  @override
  String get mntKeptConfigsHint =>
      'Os pacotes trouxeram versões novas, mas os seus arquivos tinham sido alterados e continuam ativos. Os novos estão ao lado deles:';

  @override
  String get mntKindNode => 'Nó Proxmox';

  @override
  String get mntKindSsh => 'Host SSH';

  @override
  String mntLastContact(String time) {
    return 'último contato $time';
  }

  @override
  String get mntLinkFailed => 'Não associado';

  @override
  String get mntLinkVerifying => 'Verificando se é a máquina certa…';

  @override
  String mntLinked(String host, String name) {
    return '$host associado a $name';
  }

  @override
  String mntMinutes(int count) {
    return '$count min';
  }

  @override
  String get mntMore => 'Mais manutenção';

  @override
  String get mntNewVersion => 'Nova versão';

  @override
  String get mntNoConsole => 'O app não tem console para este sistema. Execute as etapas em outro terminal.';

  @override
  String get mntNoContact => 'Sem conexão com o sistema';

  @override
  String get mntNoContactHint =>
      'Isso não diz nada sobre a atualização: ela continua rodando no sistema. O acompanhamento é retomado assim que a conexão voltar.';

  @override
  String get mntNoSpaceBlock => 'Não há espaço livre em disco suficiente para estas atualizações.';

  @override
  String get mntNotStarted => 'Nada foi instalado';

  @override
  String get mntNotStartedCheckAgain => 'A lista de atualizações está desatualizada. Primeiro, verifique novamente.';

  @override
  String get mntNotStartedInProgress => 'Outra atualização ou verificação deste sistema ainda está em andamento.';

  @override
  String get mntNotStartedRefused =>
      'O sistema não conseguiu iniciar a instalação, por exemplo porque o disco está cheio ou é somente leitura.';

  @override
  String get mntNotStartedWrongSystem =>
      'O sistema que respondeu não é o que você verificou. Verifique novamente antes de instalar.';

  @override
  String get mntNothingToInstall => 'Está tudo atualizado.';

  @override
  String get mntOpenConsole => 'Abrir console';

  @override
  String get mntOrigin => 'Origem';

  @override
  String get mntOutput => 'Saída';

  @override
  String get mntPackageManager => 'Gerenciador de pacotes';

  @override
  String mntPackageNew(String version) {
    return 'Novo: $version';
  }

  @override
  String get mntPackageRemoved => 'Será removido';

  @override
  String mntPackages(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count pacotes', one: '1 pacote');
    return '$_temp0';
  }

  @override
  String get mntPhaseChecking => 'Verificando o resultado';

  @override
  String get mntPhaseDownloading => 'Baixando';

  @override
  String get mntPhaseInstalling => 'Instalando';

  @override
  String get mntPhaseStarting => 'Iniciando';

  @override
  String get mntPhaseVerifying => 'Verificando o sistema e as atualizações';

  @override
  String get mntPlanFailed =>
      'O gerenciador de pacotes não conseguiu calcular as atualizações, por isso nada pode ser instalado aqui.';

  @override
  String get mntProblemAgentDisabled => 'Guest agent desativado';

  @override
  String get mntProblemAgentDisabledHint =>
      'O app acessa uma VM pelo QEMU Guest Agent. Instale-o na VM, ative-o nas opções da VM e reinicie a VM – ou associe um host SSH.';

  @override
  String get mntProblemAgentExec => 'O guest agent não permite comandos';

  @override
  String get mntProblemAgentExecHint =>
      'O guest agent da VM está configurado para recusar comandos. Altere isso na VM ou associe um host SSH.';

  @override
  String get mntProblemAgentForbidden => 'Falta permissão para o guest agent';

  @override
  String get mntProblemAgentForbiddenHint =>
      'Seu login não tem permissão para executar comandos pelo guest agent. O Proxmox VE 9 exige VM.GuestAgent.Unrestricted; a versão 8, VM.Monitor. Como alternativa, associe um host SSH.';

  @override
  String get mntProblemAgentNotRunning => 'O guest agent não responde';

  @override
  String get mntProblemAgentNotRunningHint =>
      'O guest agent está ativado, mas não está em execução na VM. Instale-o ou inicie-o nela (pacote qemu-guest-agent) – ou associe um host SSH.';

  @override
  String get mntProblemMissing => 'Instância não encontrada';

  @override
  String get mntProblemMissingHint => 'O nó não conhece esta instância. Talvez ela tenha sido movida ou excluída.';

  @override
  String get mntProblemNoShell => 'Nenhum shell utilizável';

  @override
  String get mntProblemNoShellHint =>
      'O sistema não tem um shell Linux que o app possa usar. Isso é normal no Windows e em appliances fechados.';

  @override
  String get mntProblemNotLinked => 'Falta acesso ao nó';

  @override
  String get mntProblemNotLinkedHint =>
      'Os contêineres são atualizados pelo nó. Configure o acesso uma vez; ele vale para todos.';

  @override
  String get mntProblemNotRoot => 'Faltam privilégios de root';

  @override
  String get mntProblemNotRootHint =>
      'As atualizações exigem privilégios de root. Entre como root ou permita que o usuário use sudo sem senha no sistema.';

  @override
  String get mntProblemSignIn => 'Login necessário';

  @override
  String get mntProblemSignInHint =>
      'A senha ou a frase secreta do host SSH não está salva. Faça login para continuar.';

  @override
  String get mntProblemStopped => 'Não está em execução';

  @override
  String get mntProblemStoppedHint =>
      'Só é possível verificar atualizações com a instância em execução. O app não a inicia por conta própria.';

  @override
  String get mntProblemWindows => 'O Windows não é compatível';

  @override
  String get mntProblemWindowsHint =>
      'O Windows não tem um meio oficial confiável de instalar atualizações pelo guest agent. Use o Windows Update na VM.';

  @override
  String get mntProblemWrongMachine => 'Esta é outra máquina';

  @override
  String get mntProblemWrongMachineHint =>
      'O host SSH não comprova ser este sistema, por isso nada é feito nele. Escolha o host certo.';

  @override
  String get mntPveAllBackedUp => 'Todas as instâncias têm backup';

  @override
  String get mntPveChecking => 'O nó está executando o checklist oficial…';

  @override
  String get mntPveGuide => 'Guia oficial';

  @override
  String get mntPveIncomplete => 'O checklist não foi executado até o fim. A ausência de problemas não prova nada.';

  @override
  String mntPveNoBackup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instâncias sem backup',
      one: '1 instância sem backup',
    );
    return '$_temp0';
  }

  @override
  String get mntPveNoTool =>
      'Sua versão do Proxmox não traz um checklist para uma próxima versão principal. Portanto, não há nada a preparar agora.';

  @override
  String get mntPveNotAutomated =>
      'De propósito, o app não executa este upgrade: se algo der errado, todas as instâncias ficam offline. Siga o guia oficial, de preferência com acesso direto à máquina.';

  @override
  String get mntPveReadiness => 'Próxima versão do Proxmox';

  @override
  String get mntPveReadinessHint => 'Executa o checklist oficial, não altera nada';

  @override
  String mntPveResult(String tool) {
    return 'Resultado de $tool';
  }

  @override
  String get mntRecovery => 'Se algo der errado';

  @override
  String get mntRecoveryGuest =>
      'Se o upgrade parar, entre novamente no console e repita a última etapa. Se o sistema não funcionar mais, restaure o backup na página de backups da instância.';

  @override
  String get mntRecoverySsh =>
      'Se o upgrade parar, conecte-se novamente e repita a última etapa. O Proxmox não faz backup deste sistema: use o seu próprio backup se ele não funcionar mais.';

  @override
  String get mntRefreshFailed =>
      'Não foi possível atualizar as listas de pacotes por completo. As atualizações exibidas podem estar desatualizadas.';

  @override
  String mntRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atualizações ainda estão pendentes',
      one: '1 atualização ainda está pendente',
    );
    return '$_temp0';
  }

  @override
  String mntRemovals(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pacotes serão removidos: $names',
      one: '1 pacote será removido: $names',
    );
    return '$_temp0';
  }

  @override
  String get mntRepairConfigure => 'Configurar pacotes pendentes';

  @override
  String get mntRepairFix => 'Instalar dependências ausentes';

  @override
  String get mntRepairOpen => 'Corrigir no console';

  @override
  String get mntRepairTitle => 'Concluir a instalação';

  @override
  String get mntRestartBecause => 'Reinício por causa de';

  @override
  String get mntRestartFlagged => 'Algumas atualizações só têm efeito após um reinício.';

  @override
  String get mntRestartKernel => 'Um novo kernel só fica ativo após um reinício.';

  @override
  String get mntRestartKernelListed =>
      'Há um kernel mais novo instalado. Normalmente ele é usado após a próxima reinicialização.';

  @override
  String get mntRestartNeeded => 'Reinício necessário';

  @override
  String get mntRestartNotNeeded => 'Não é preciso reiniciar';

  @override
  String get mntRestartRecommended => 'Reinicialização recomendada';

  @override
  String get mntRestartServices =>
      'Alguns programas ainda usam arquivos substituídos. Uma reinicialização renova todos de uma vez.';

  @override
  String get mntRestartUnknown => 'Não se sabe se é preciso reiniciar';

  @override
  String get mntSafety => 'Precauções';

  @override
  String mntSeconds(int count) {
    return '$count s';
  }

  @override
  String get mntSecurity => 'Segurança';

  @override
  String mntSecurityCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atualizações de segurança',
      one: '1 atualização de segurança',
    );
    return '$_temp0';
  }

  @override
  String get mntSecurityNone => 'Sem atualizações de segurança';

  @override
  String get mntSecurityUnknown => 'Atualizações de segurança: não se sabe';

  @override
  String mntShowAllPackages(int count) {
    return 'Mostrar todos ($count)';
  }

  @override
  String get mntSignIn => 'Entrar';

  @override
  String get mntSnapshotNote =>
      'Um snapshot é uma forma extra e rápida de voltar atrás, mas não substitui um backup: ele fica no mesmo armazenamento e se perde junto com ele.';

  @override
  String get mntSources => 'Repositórios de pacotes';

  @override
  String get mntSourcesEnterprise =>
      'O repositório enterprise está ativo sem uma assinatura. As atualizações dele não podem ser carregadas.';

  @override
  String get mntSourcesNoProxmox =>
      'Nenhum repositório do Proxmox está ativo: este nó não recebe atualizações do Proxmox.';

  @override
  String mntSourcesOk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count repositórios ativos',
      one: '1 repositório ativo',
    );
    return '$_temp0';
  }

  @override
  String mntSpaceFreed(String size) {
    return 'libera $size em disco';
  }

  @override
  String mntSpaceUsed(String size) {
    return '$size a mais em disco';
  }

  @override
  String get mntStale => 'Verificado há mais de uma semana';

  @override
  String get mntStaleServices => 'Serviços com arquivos antigos';

  @override
  String mntStaleServicesHint(String names) {
    return 'Até serem reiniciados, estes programas continuam usando arquivos já substituídos: $names';
  }

  @override
  String mntStartedAt(String when) {
    return 'Início: $when';
  }

  @override
  String get mntStarting => 'Iniciando…';

  @override
  String get mntStatusFailed => 'A atualização falhou';

  @override
  String get mntStatusNotChecked => 'Não verificado';

  @override
  String get mntStatusProblem => 'Falha na verificação';

  @override
  String get mntStatusRestart => 'Reinício necessário';

  @override
  String get mntStatusRunning => 'Instalando';

  @override
  String get mntStatusUnknownJob => 'Resultado em aberto';

  @override
  String get mntStatusUnsupported => 'Não compatível';

  @override
  String get mntStatusUpToDate => 'Atualizado';

  @override
  String get mntStepFull => 'Upgrade completo';

  @override
  String get mntStepHold => 'Proteger a sessão';

  @override
  String get mntStepHoldHint => 'Se a conexão cair, execute este comando novamente para voltar à mesma sessão.';

  @override
  String get mntStepInstallUpgrader => 'Instalar a ferramenta de upgrade do Ubuntu';

  @override
  String get mntStepMinimal => 'Primeiro, o upgrade mínimo';

  @override
  String get mntStepRefresh => 'Atualizar as listas de pacotes';

  @override
  String get mntStepRelease => 'Iniciar o upgrade de versão';

  @override
  String get mntStepSaveSources => 'Salvar cópia da lista de repositórios';

  @override
  String get mntStepSwitchSources => 'Mudar os repositórios para a nova versão';

  @override
  String get mntSteps => 'Etapas do upgrade';

  @override
  String get mntStepsConsoleHint =>
      'Entre como root no console do contêiner. O console continua rodando no nó quando o celular perde a conexão.';

  @override
  String get mntStepsSshHint =>
      'Sem a primeira etapa, uma sessão SSH termina junto com a sua conexão – no meio do upgrade.';

  @override
  String mntSumChecked(int checked, int total) {
    return '$checked de $total sistemas verificados';
  }

  @override
  String mntSumFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atualizações com falha',
      one: '1 atualização com falha',
    );
    return '$_temp0';
  }

  @override
  String get mntSumNone => 'Nenhum sistema verificado ainda';

  @override
  String get mntSumOk => 'Todos os sistemas verificados estão atualizados';

  @override
  String mntSumRestart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reinícios necessários',
      one: '1 reinício necessário',
    );
    return '$_temp0';
  }

  @override
  String mntSumRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atualizações em andamento',
      one: '1 atualização em andamento',
    );
    return '$_temp0';
  }

  @override
  String mntSumSecurity(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count com atualizações de segurança',
      one: '1 com atualizações de segurança',
    );
    return '$_temp0';
  }

  @override
  String mntSumUpdates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sistemas com atualizações',
      one: '1 sistema com atualizações',
    );
    return '$_temp0';
  }

  @override
  String mntSupportEnded(String date) {
    return 'Sem atualizações de segurança desde $date';
  }

  @override
  String get mntSupportEndedShort => 'Versão já sem suporte';

  @override
  String mntSupportEnding(String date) {
    return 'O suporte termina em $date';
  }

  @override
  String get mntSupportEndingShort => 'O suporte termina em breve';

  @override
  String mntSupportLts(String date) {
    return 'Suporte de longo prazo até $date';
  }

  @override
  String get mntSupportUnknown => 'Datas de suporte desconhecidas';

  @override
  String mntSupportedUntil(String date) {
    return 'Com suporte até $date';
  }

  @override
  String get mntSystemGone => 'Este sistema não existe mais no servidor ativo.';

  @override
  String get mntSystems => 'Sistemas';

  @override
  String get mntTechnicalDetails => 'Detalhes técnicos';

  @override
  String get mntTemplateDownload => 'Baixar a nova versão';

  @override
  String mntTemplateNewer(String version) {
    return 'Versão $version disponível';
  }

  @override
  String get mntTemplates => 'Templates de contêiner';

  @override
  String get mntTemplatesCurrent => 'Seus templates estão atualizados';

  @override
  String get mntTemplatesHint => 'Procurar versões mais novas';

  @override
  String get mntTemplatesIntro =>
      'Compara os modelos baixados com o catálogo do Proxmox. Os contêineres existentes não mudam.';

  @override
  String get mntUnlink => 'Remover associação';

  @override
  String get mntUnmanagedConsoleHint =>
      'O próprio app não consegue mostrar nem instalar esses pacotes. Você pode atualizar pelo console com o comando habitual:';

  @override
  String get mntUnmanagedHint =>
      'Este sistema se atualiza sozinho ou não tem um gerenciador de pacotes que o app conheça.';

  @override
  String mntUnmanagedTitle(String os) {
    return '$os: sem atualizações diretas';
  }

  @override
  String get mntUpdates => 'Atualizações';

  @override
  String mntUpdatesOf(String name) {
    return 'Atualizações · $name';
  }

  @override
  String get mntUpgradeBlocked => 'Corrija primeiro os pontos marcados em vermelho.';

  @override
  String get mntUpgradeChecking => 'Verificando o sistema…';

  @override
  String get mntUpgradeConfirmBody =>
      'Não há como voltar atrás, a não ser restaurando o backup. Os serviços deste sistema serão interrompidos.';

  @override
  String mntUpgradeConfirmTitle(String name, String os, String version) {
    return 'Fazer upgrade de $name para $os $version?';
  }

  @override
  String mntUpgradeDone(String os) {
    return 'O sistema agora roda $os';
  }

  @override
  String get mntUpgradeDoneHint =>
      'Todos os pacotes estão instalados. Reinicie o sistema e verifique seus serviços. Guarde o backup até que tudo esteja funcionando.';

  @override
  String get mntUpgradeIntro =>
      'Esta não é uma atualização normal: o sistema inteiro passa para uma nova versão. O app verifica e prepara; o upgrade em si é você quem executa no console.';

  @override
  String get mntUpgradeNone => 'Nenhuma versão mais nova para a qual o app conheça um caminho seguro.';

  @override
  String get mntUpgradeStart => 'Iniciar upgrade guiado';

  @override
  String get mntUpgradeSubtitle => 'Nova versão com verificações e guia passo a passo';

  @override
  String mntUpgradeTo(String os, String version) {
    return 'Upgrade para $os $version';
  }

  @override
  String get mntUpgradeUnfinished =>
      'O upgrade começou, mas não terminou. Continue com as etapas no console; repetir uma etapa não causa problemas.';

  @override
  String get mntUpgradeVerify => 'Verificar o resultado';

  @override
  String get mntUpgrades => 'Upgrades de versão';

  @override
  String mntUpgradesEnded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sistemas sem suporte',
      one: '1 sistema sem suporte',
    );
    return '$_temp0';
  }

  @override
  String get mntUpgradesHint => 'Novas versões principais do Proxmox e dos seus sistemas';

  @override
  String get mntUpgradesNone =>
      'Nada pendente. Os sistemas verificados usam uma versão com suporte e o app não conhece upgrade para eles.';

  @override
  String mntUpgradesReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Versão mais nova para $count sistemas',
      one: 'Versão mais nova para 1 sistema',
    );
    return '$_temp0';
  }

  @override
  String get mntUpgradesSystems => 'Sistemas operacionais';

  @override
  String mntUpgradesUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sistemas ainda não foram verificados e faltam aqui.',
      one: '1 sistema ainda não foi verificado e falta aqui.',
    );
    return '$_temp0';
  }

  @override
  String get mode => 'Modo';

  @override
  String get more => 'Mais';

  @override
  String get moveUp => 'Mover para cima';

  @override
  String get name => 'Nome';

  @override
  String get navData => 'Dados';

  @override
  String get navMaintenance => 'Manutenção';

  @override
  String get navOverview => 'Resumo';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get navSystems => 'Sistemas';

  @override
  String get navTerminal => 'Terminal';

  @override
  String get nesting => 'Nesting';

  @override
  String get nestingHint => 'Necessário para distribuições atuais com systemd e para usar Docker dentro do contêiner';

  @override
  String get netChangeRunningHint =>
      'O sistema convidado está em execução. Alterar a rede pode interromper a sua conexão com ele.';

  @override
  String get network => 'Rede';

  @override
  String get networkDevices => 'Dispositivos de rede';

  @override
  String networkSemantics(String down, String up) {
    return 'Rede: download $down, upload $up';
  }

  @override
  String get newContainer => 'Novo contêiner';

  @override
  String get newContainerHint => 'Contêiner Linux leve (LXC)';

  @override
  String newSize(String size) {
    return 'Novo tamanho: $size';
  }

  @override
  String get newVm => 'Nova máquina virtual';

  @override
  String get newVmHint => 'VM completa (QEMU/KVM) a partir de uma imagem ISO';

  @override
  String get newVmid => 'Novo ID (VMID)';

  @override
  String get next => 'Avançar';

  @override
  String get no => 'Não';

  @override
  String get noAlerts => 'Nenhum problema detectado';

  @override
  String get noBackups => 'Ainda não há backups desta instância';

  @override
  String get noBackupsYet => 'Nenhum backup encontrado';

  @override
  String get noBridges => 'Nenhuma bridge de rede encontrada neste nó.';

  @override
  String get noDisks => 'Nenhum disco redimensionável';

  @override
  String get noInstances => 'Ainda não há instâncias neste servidor';

  @override
  String get noMatches => 'Nenhuma instância corresponde ao filtro';

  @override
  String get noMedium => 'Sem mídia';

  @override
  String get noMediumHint => 'Anexe uma ISO depois ou inicie pela rede';

  @override
  String get noNetworkDevices => 'Nenhum dispositivo de rede';

  @override
  String get noOnlineNode => 'Nenhum nó está online.';

  @override
  String get noOnlineNodes => 'Nenhum nó está online';

  @override
  String get noServer => 'Nenhum servidor';

  @override
  String get noServerHint => 'Esta área pertence ao Proxmox VE. Conecte seu servidor para usá-la.';

  @override
  String get noSnapshots => 'Nenhum snapshot ainda.';

  @override
  String noStorageFor(String content) {
    return 'Nenhum armazenamento ativo neste nó aceita “$content”.';
  }

  @override
  String get noStorages => 'Nenhum armazenamento encontrado';

  @override
  String get noTasks => 'Nenhuma tarefa recente';

  @override
  String get noTemplates => 'Ainda não há templates de contêiner neste nó.';

  @override
  String get node => 'Nó';

  @override
  String get nodeActions => 'Ações';

  @override
  String get nodeConnectionLost => 'Este app perde a conexão até o nó voltar.';

  @override
  String get nodeCpuModel => 'Processador';

  @override
  String get nodeDisks => 'Discos e ZFS';

  @override
  String nodeFailedTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tarefas com falha em 7 dias',
      one: '1 tarefa com falha em 7 dias',
    );
    return '$_temp0';
  }

  @override
  String get nodeKernel => 'Kernel';

  @override
  String get nodeNeedsPowerOn =>
      'O nó não volta a ligar sozinho (somente pelo botão liga/desliga, Wake-on-LAN ou IPMI).';

  @override
  String get nodeNetwork => 'Interfaces de rede';

  @override
  String get nodeNetworkReadOnly =>
      'Somente leitura. Alterações na rede – principalmente na interface pela qual este app se conecta – podem cortar a conexão com o servidor; faça-as na interface web do Proxmox, com acesso ao console à mão.';

  @override
  String get nodeNoDiskData => 'Nenhum dado de disco informado.';

  @override
  String get nodeNoInterfaces => 'Nenhuma interface informada.';

  @override
  String get nodeOffline => 'Offline';

  @override
  String get nodePveVersion => 'Proxmox VE';

  @override
  String get nodeReboot => 'Reiniciar nó';

  @override
  String get nodeRebootHint => 'Reinicia o host e todas as instâncias em execução nele.';

  @override
  String get nodeRootFs => 'Disco do sistema';

  @override
  String nodeRunningGuests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instâncias em execução serão desligadas',
      one: '1 instância em execução será desligada',
      zero: 'Nenhuma instância em execução',
    );
    return '$_temp0';
  }

  @override
  String get nodeSectionUnavailable => 'Indisponível no momento.';

  @override
  String get nodeShell => 'Shell do nó';

  @override
  String get nodeShutdown => 'Desligar nó';

  @override
  String get nodeShutdownBody =>
      'O Proxmox desliga as instâncias em execução e, em seguida, o host. As que não desligarem a tempo (normalmente 3 minutos) são desligadas à força pelo Proxmox. Digite o nome do nó para confirmar.';

  @override
  String get nodeShutdownHint => 'Desliga o host. Alguém precisará ligá-lo novamente.';

  @override
  String nodeShutdownRequested(String node) {
    return 'Desligamento de $node solicitado';
  }

  @override
  String nodeShutdownTitle(String node) {
    return 'Desligar $node?';
  }

  @override
  String nodeSockets(int count) {
    return '$count sockets';
  }

  @override
  String get nodeSystem => 'Sistema';

  @override
  String get nodeTasks => 'Tarefas neste nó';

  @override
  String get nodeUpdates => 'Atualizações do sistema';

  @override
  String nodeUpdatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atualizações disponíveis',
      one: '1 atualização disponível',
    );
    return '$_temp0';
  }

  @override
  String get nodes => 'Nós';

  @override
  String get notes => 'Notas';

  @override
  String get notesEdit => 'Editar notas';

  @override
  String get notesEmpty => 'Nenhuma nota ainda.';

  @override
  String get notesHint => 'O que roda aqui, como acessar, a que prestar atenção…';

  @override
  String get notesSaved => 'Notas salvas';

  @override
  String get online => 'Online';

  @override
  String get openInBrowser => 'Abrir no navegador';

  @override
  String get openInBrowserHint => 'Interface web do Proxmox';

  @override
  String get openInBrowserVmHint => 'Console gráfico (noVNC) na interface web do Proxmox';

  @override
  String get operatingSystem => 'Sistema operacional';

  @override
  String get optional => 'Opcional';

  @override
  String get os => 'Sistema operacional';

  @override
  String get osOther => 'Outro';

  @override
  String get osUnmanaged => 'Não gerenciado';

  @override
  String get outcomeFailed => 'Falha';

  @override
  String get outcomeOk => 'Sucesso';

  @override
  String get outcomeRunning => 'Em execução';

  @override
  String get outcomeUnknown => 'Desconhecido';

  @override
  String get outcomeWarning => 'Com avisos';

  @override
  String get password => 'Senha';

  @override
  String get passwordOrKeyRequired => 'Defina uma senha ou pelo menos uma chave SSH.';

  @override
  String get passwordRequired => 'Informe a senha';

  @override
  String get paste => 'Colar';

  @override
  String get pasteMultilineBody =>
      'Cada quebra de linha pode executar um comando imediatamente. Confira o texto antes de colar.';

  @override
  String pasteMultilineTitle(int count) {
    return 'Colar $count linhas?';
  }

  @override
  String get pendingBackup => 'Fazendo backup…';

  @override
  String get pendingClone => 'Clonando…';

  @override
  String get pendingDelete => 'Excluindo…';

  @override
  String get pendingGeneric => 'Processando…';

  @override
  String get pendingReboot => 'Reiniciando…';

  @override
  String pendingRestart(String keys) {
    return 'Aguardando um reinício para valer: $keys';
  }

  @override
  String get pendingRestore => 'Restaurando…';

  @override
  String get pendingResume => 'Retomando…';

  @override
  String get pendingShutdown => 'Desligando…';

  @override
  String get pendingStart => 'Iniciando…';

  @override
  String get pendingStop => 'Parando…';

  @override
  String get pendingSuspend => 'Pausando…';

  @override
  String get period24Hours => '24 horas';

  @override
  String get period30Days => '30 dias';

  @override
  String get period7Days => '7 dias';

  @override
  String get permissionUnknownNote =>
      'Não foi possível verificar suas permissões. Quem decide é o Proxmox, no momento em que a ação é executada.';

  @override
  String get physicalDisks => 'Discos físicos';

  @override
  String get pressBackAgainToExit => 'Pressione voltar novamente para sair';

  @override
  String get privacyPoint1 => 'Sem telemetria, sem análise de uso, sem anúncios, sem rastreadores.';

  @override
  String get privacyPoint2 =>
      'O app só se comunica com os servidores Proxmox que você adiciona e, se você configurar, com o seu próprio servidor VPN. Não existe nuvem do GATGET nem conta.';

  @override
  String get privacyPoint3 =>
      'Os segredos dos tokens, as senhas e as chaves VPN são armazenados com criptografia no Android Keystore ou no Keychain do iOS e não são incluídos em backups.';

  @override
  String get privacyPoint4 => 'O código-fonte completo é público e pode ser auditado por qualquer pessoa.';

  @override
  String get privacyPoint5 =>
      'Somente se você a ativar, a verificação de atualizações consulta a versão mais recente no GitHub, sem conta. O log de diagnóstico fica no dispositivo até você compartilhá-lo.';

  @override
  String get privacySubtitle => 'Sem telemetria, sem nuvem';

  @override
  String get privacyTitle => 'Privacidade';

  @override
  String get privileged => 'Privilegiado';

  @override
  String get privilegedNeedsSysModify => 'Contêineres privilegiados exigem a permissão Sys.Modify em /.';

  @override
  String get privilegedWarning =>
      'Contêineres privilegiados podem colocar o host em risco se forem comprometidos. Use-os somente quando necessário.';

  @override
  String get pruneChanged =>
      'A lista de arquivos mudou desde a prévia. Nada foi excluído – confira a prévia novamente.';

  @override
  String get pruneConfirmBody =>
      'Exatamente os arquivos da prévia serão excluídos definitivamente. Se a lista tiver mudado nesse meio-tempo, nada será excluído. Digite a quantidade de arquivos para confirmar.';

  @override
  String pruneConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remover $count arquivos?',
      one: 'Remover 1 arquivo?',
    );
    return '$_temp0';
  }

  @override
  String pruneDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos removidos',
      one: '1 arquivo removido',
    );
    return '$_temp0';
  }

  @override
  String get pruneExplained =>
      'Apenas prévia: nada é excluído até você confirmar. Arquivos protegidos nunca são removidos.';

  @override
  String get pruneKeep => 'Mantido';

  @override
  String get prunePickStorage => 'Escolha um armazenamento para ver a prévia de uma limpeza.';

  @override
  String get prunePreview => 'Fazer limpeza';

  @override
  String get pruneRemove => 'Seria removido';

  @override
  String pruneRun(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remover $count arquivos',
      one: 'Remover 1 arquivo',
      zero: 'Nada para remover',
    );
    return '$_temp0';
  }

  @override
  String pruneSummary(int remove, int keep) {
    return 'Seriam removidos: $remove · mantidos: $keep';
  }

  @override
  String get pruneUntouched => 'Não é alterado (nome fora do formato vzdump)';

  @override
  String get quietCauseConsoleGetty =>
      'Se o Enter não ajudar: o modo de console “console” precisa de um serviço de login (getty) em /dev/console dentro do contêiner.';

  @override
  String get quietCauseConsoleOff => 'O dispositivo de console do contêiner está desativado (console: 0).';

  @override
  String get quietCauseLoginPrompt =>
      'Um prompt de login emitido antes da sua conexão não é mostrado de novo. Pressione Enter para exibi-lo.';

  @override
  String get quietCauseNoTty =>
      'O contêiner não tem terminais (tty: 0). Defina tty como pelo menos 1 ou use o modo de console “shell”.';

  @override
  String get quietCauseNotConfirmed =>
      'O servidor ainda não confirmou o login no console. Isso aponta para a conexão, não para o contêiner. Tente reconectar.';

  @override
  String get quietCauseShell =>
      'O modo de console “shell” normalmente mostra um prompt na hora. O shell pode estar ocupado ou aguardando uma entrada.';

  @override
  String get quietCauseTtyGetty =>
      'Se o Enter não ajudar: o modo de console “tty” precisa de um serviço de login (getty) em tty1 dentro do contêiner. Alguns templates mínimos não têm esse serviço.';

  @override
  String quietConsoleSettings(String mode, int tty, int console) {
    return 'Modo de console: $mode · tty: $tty · console: $console';
  }

  @override
  String get ram => 'RAM';

  @override
  String get ramLastHour => 'RAM · última hora';

  @override
  String get recentActivity => 'Atividade recente';

  @override
  String get refresh => 'Atualizar';

  @override
  String get refreshHint => 'Com que frequência as telas abertas são atualizadas';

  @override
  String get refreshOff => 'Desativada';

  @override
  String get refreshTitle => 'Atualização das telas';

  @override
  String get rememberPassword => 'Lembrar senha';

  @override
  String get rememberPasswordHint =>
      'Armazenada com criptografia neste dispositivo. Dica: tokens de API são a opção mais segura.';

  @override
  String get remove => 'Remover';

  @override
  String get removeFavorite => 'Remover dos favoritos';

  @override
  String get removeInterfaceBody =>
      'O sistema convidado perde esta conexão de rede imediatamente ou após o próximo reinício.';

  @override
  String removeInterfaceTitle(String key) {
    return 'Remover $key?';
  }

  @override
  String get repeatPassword => 'Repetir a senha';

  @override
  String get required => 'Obrigatório';

  @override
  String resizeDiskTitle(String disk, String name) {
    return 'Ampliar $disk de $name';
  }

  @override
  String get resizeLxcHint =>
      'Os discos só podem crescer, nunca diminuir. O Proxmox amplia o sistema de arquivos do contêiner automaticamente.';

  @override
  String get resizeVmHint =>
      'Os discos só podem crescer, nunca diminuir. Depois, amplie a partição e o sistema de arquivos dentro da VM.';

  @override
  String get resources => 'Recursos';

  @override
  String get restore => 'Restaurar';

  @override
  String get restoreAsNew => 'Nova instância';

  @override
  String get restoreBackup => 'Restaurar backup';

  @override
  String restoreDone(int vmid) {
    return 'Backup restaurado em $vmid';
  }

  @override
  String get restoreFromArchiveHint => 'Escolha o destino e as opções na próxima página.';

  @override
  String get restoreNeedsGuest => 'A instância não existe mais. Restaure-a pela interface web do Proxmox.';

  @override
  String get restoreNeedsStop => 'A instância precisa estar parada para ser substituída.';

  @override
  String get restoreOverwriteAction => 'Substituir pelo backup';

  @override
  String restoreOverwriteBody(String date) {
    return 'O estado atual é substituído pelo backup de $date. Esta ação não pode ser desfeita.';
  }

  @override
  String restoreOverwriteTitle(String name) {
    return 'Substituir $name?';
  }

  @override
  String get restoreReplace => 'Substituir';

  @override
  String restoreReplaceHint(String code) {
    return 'O backup sobrescreve $code. Os discos atuais dessa instância são excluídos.';
  }

  @override
  String get restoreTarget => 'Restaurar como';

  @override
  String restoreTitle(int vmid) {
    return 'Restaurar backup em $vmid';
  }

  @override
  String get retention => 'Retenção';

  @override
  String get retentionEmpty => 'Defina pelo menos um valor ou escolha “Manter todos”.';

  @override
  String get retentionFromStorage => 'Configuração do armazenamento';

  @override
  String get retentionHint =>
      'As regras de retenção definem quais arquivos mais antigos o Proxmox remove após cada execução.';

  @override
  String get retentionKeepAll => 'Manter todos';

  @override
  String get retentionOwn => 'Retenção própria para este job';

  @override
  String get retry => 'Tentar novamente';

  @override
  String get rollback => 'Reverter';

  @override
  String get rollbackBody =>
      'Todas as alterações feitas desde este snapshot serão perdidas. Uma instância em execução é parada para a reversão.';

  @override
  String rollbackDone(String snapshot) {
    return 'Revertido para $snapshot';
  }

  @override
  String get rollbackHint => 'Voltar a este estado';

  @override
  String rollbackTitle(String name, String snapshot) {
    return 'Reverter $name para $snapshot?';
  }

  @override
  String get rootDisk => 'Armazenamento do disco root';

  @override
  String get rootPassword => 'Senha de root';

  @override
  String get rstActive => 'Reiniciando…';

  @override
  String rstBlockAccess(String privilege, String path) {
    return 'Este login não pode reiniciar. Um administrador pode conceder o privilégio $privilege para $path no Proxmox em Datacenter → Permissions.';
  }

  @override
  String get rstBlockBusy =>
      'Pacotes estão sendo instalados nele, ou um programa pede para não desligar. Reiniciar agora pode danificar o sistema.';

  @override
  String rstBlockLock(String lock) {
    return 'Bloqueado pelo Proxmox ($lock). Aguarde a conclusão da operação.';
  }

  @override
  String get rstBlockOther => 'Já há uma reinicialização em andamento aqui.';

  @override
  String get rstBlockStopped => 'Não está em execução, portanto não há nada para reiniciar.';

  @override
  String rstBlockUpdate(String names) {
    return 'Atualizações estão sendo instaladas: $names. Aguarde a conclusão.';
  }

  @override
  String get rstBody =>
      'O sistema é desligado de forma ordenada e inicia novamente. Os serviços nele ficam indisponíveis por um momento. Nada é forçado.';

  @override
  String get rstBodyCt =>
      'O contêiner é desligado de forma ordenada e inicia de novo. Os serviços dele ficam indisponíveis por um momento. Nada é forçado: se ele não desligar, você decide o que fazer.';

  @override
  String get rstCanClose => 'Você pode fechar. O estado continua visível na página do sistema.';

  @override
  String get rstCheckAgain => 'Verificar novamente';

  @override
  String get rstChecking => 'Verificando o que está em execução…';

  @override
  String get rstConsent => 'Reiniciar mesmo assim e interromper isso';

  @override
  String get rstDone => 'Reiniciado';

  @override
  String rstDoneHint(String name) {
    return '$name voltou. A reinicialização foi confirmada.';
  }

  @override
  String get rstFailed => 'Não reiniciado';

  @override
  String get rstFailedHint => 'A reinicialização não funcionou.';

  @override
  String get rstForce => 'Forçar desligamento e reiniciar…';

  @override
  String rstForceBody(String name) {
    return 'É como puxar o fio da tomada: o que $name não salvou se perde, e bancos de dados podem ser danificados. Depois o Proxmox o inicia de novo.';
  }

  @override
  String get rstForceNow => 'Forçar desligamento e reiniciar agora';

  @override
  String get rstGuestsBusy =>
      'Há software sendo instalado em um contêiner nele. Uma reinicialização interromperia isso.';

  @override
  String get rstHangs => 'O contêiner não desliga';

  @override
  String rstHangsHint(String name) {
    return '$name ainda estava em execução na última verificação; nada foi forçado. Enquanto a reinicialização espera, o Proxmox bloqueia o contêiner para outras operações, como backups.';
  }

  @override
  String rstInhibited(String name) {
    return '“$name” pede para não desligar agora.';
  }

  @override
  String get rstKeepWaiting => 'Continuar esperando';

  @override
  String rstManaged(String names) {
    return 'Em alta disponibilidade. O cluster decide se são movidas ou reiniciadas: $names';
  }

  @override
  String get rstNodeBody =>
      'O Proxmox desliga as instâncias em execução e reinicia o host. As que não desligarem a tempo (normalmente 3 minutos) são desligadas à força pelo Proxmox. Depois inicia as instâncias marcadas para “iniciar no boot”. Até lá, tudo nele fica indisponível.';

  @override
  String get rstNotRestarted => 'Provavelmente não reiniciado';

  @override
  String get rstNotRestartedHint =>
      'Não houve resposta clara e o sistema continuou funcionando. A solicitação não foi reenviada.';

  @override
  String get rstNow => 'Reiniciar agora';

  @override
  String get rstOffline => 'Reiniciando…';

  @override
  String get rstOfflineHint =>
      'A conexão caiu. Isso é normal durante uma reinicialização. O app continua verificando e avisa quando o sistema voltar.';

  @override
  String get rstOverdue =>
      'Está demorando mais que o normal. O app continua verificando. Se nada acontecer, confira a própria máquina: tela, energia, rede.';

  @override
  String get rstQuorum =>
      'Sem este nó, o cluster provavelmente perde a maioria. Até ele voltar, os outros nós não podem iniciar nem alterar nada.';

  @override
  String get rstRecheck => 'A situação mudou desde a verificação. Confira novamente.';

  @override
  String get rstRequesting => 'Solicitando a reinicialização…';

  @override
  String get rstSignIn => 'Entre para ver o resultado';

  @override
  String get rstSignInHint => 'A senha deste host SSH não está salva, por isso o app não pode verificar sozinho.';

  @override
  String get rstStayedOff => 'Desligou, mas não iniciou de novo';

  @override
  String rstStayedOffHint(String name) {
    return '$name está desligado. As últimas tarefas no Proxmox mostram o motivo. Você pode iniciá-lo na página dele.';
  }

  @override
  String rstStaysOff(String names) {
    return 'Estas não voltam a iniciar sozinhas: $names';
  }

  @override
  String rstStaysOffUnknown(String names) {
    return 'Não foi possível verificar se estas voltam a iniciar: $names';
  }

  @override
  String get rstStopping => 'Desligando…';

  @override
  String get rstStoppingHint => 'Os serviços são encerrados de forma ordenada e depois ele inicia de novo.';

  @override
  String get rstStoppingNodeHint => 'Primeiro as instâncias são desligadas. Isso pode levar vários minutos.';

  @override
  String rstTarget(String name) {
    return 'A reinicialização de $name está sendo solicitada.';
  }

  @override
  String rstTasks(String tasks) {
    return 'Em execução agora: $tasks';
  }

  @override
  String get rstTasksPartly =>
      'Este login pode não ver todas as tarefas em execução. Verifique se não há backup ou migração em andamento.';

  @override
  String rstTitle(String name) {
    return 'Reiniciar $name?';
  }

  @override
  String get rstUnreachable => 'Ainda não está acessível';

  @override
  String get rstUnreachableHint =>
      'O sistema ficou offline e não voltou enquanto o app verificava. Confira a própria máquina: tela, energia, rede.';

  @override
  String get rstWithdraw => 'Cancelar a reinicialização';

  @override
  String get rstWithdrawn => 'Reinicialização cancelada';

  @override
  String rstWithdrawnHint(String name) {
    return '$name já tinha recebido o pedido para desligar, por isso ainda pode desligar mais tarde. O app não o iniciaria de novo sozinho.';
  }

  @override
  String runningCount(int count) {
    return 'Ativas: $count';
  }

  @override
  String get saConnections => 'Conexões';

  @override
  String get saEmpty =>
      'Configure sua primeira conexão: com um servidor, um NAS, uma nuvem ou uma pasta deste celular.';

  @override
  String get saProxmoxHint => 'Adiciona nós, contêineres, VMs, carga e backups';

  @override
  String get saSystemsEmpty => 'Os sistemas que você acessa por SSH aparecem aqui.';

  @override
  String get sameStorage => 'Mesmo armazenamento da origem';

  @override
  String get save => 'Salvar';

  @override
  String get saveAndTest => 'Testar e salvar';

  @override
  String get saveChanges => 'Salvar alterações';

  @override
  String saveConfigTitle(String name) {
    return 'Salvar a configuração de $name';
  }

  @override
  String saveInterfaceTitle(String key, String name) {
    return 'Salvar $key de $name';
  }

  @override
  String get savedCommands => 'Comandos salvos';

  @override
  String get savedCommandsEmpty => 'Nenhum comando salvo ainda.';

  @override
  String get savedCommandsHint =>
      'Um comando é apenas digitado, nunca executado. É você quem o confere e pressiona Enter.';

  @override
  String get schedulePresetDaily => 'Todo dia às 03:00';

  @override
  String get schedulePresetSixHours => 'A cada 6 h';

  @override
  String get schedulePresetWeekdays => 'Seg–Sex às 03:00';

  @override
  String get schedulePresetWeekly => 'Domingos às 03:00';

  @override
  String get seabiosHint => 'BIOS clássica; funciona com quase todos os sistemas operacionais';

  @override
  String get searchTemplates => 'Buscar templates';

  @override
  String secondsShort(int seconds) {
    return '$seconds s';
  }

  @override
  String get secretRequired => 'Informe o segredo do token';

  @override
  String get secretsStoredLocally =>
      'As credenciais são armazenadas com criptografia somente neste dispositivo e enviadas exclusivamente a este servidor.';

  @override
  String serverAdded(String name) {
    return '$name adicionado';
  }

  @override
  String get serverChangedAbort => 'O servidor ativo mudou. Nada foi feito.';

  @override
  String get serverNameHelper => 'Opcional – o padrão é o nome do cluster ou do nó';

  @override
  String get serverNameLabel => 'Nome de exibição';

  @override
  String get serverSaved => 'Servidor salvo';

  @override
  String get serversTitle => 'Servidores';

  @override
  String get sessionConnecting => 'Conectando…';

  @override
  String sessionConnectingTo(String name) {
    return 'Conectando a $name…';
  }

  @override
  String get sessionLoginRequired => 'Login necessário';

  @override
  String get sessionOffline => 'Sem conexão';

  @override
  String get settingsAbout => 'Sobre';

  @override
  String get settingsAppUpdates => 'Atualizações do app';

  @override
  String get settingsAppearance => 'Aparência';

  @override
  String get settingsData => 'Dados';

  @override
  String get settingsGeneral => 'Geral';

  @override
  String get settingsSecurity => 'Segurança';

  @override
  String get shAdd => 'Adicionar conexão';

  @override
  String get shAddressInvalid => 'Este endereço não é válido';

  @override
  String get shAllGood => 'Tudo funciona: a conexão, o login e os arquivos.';

  @override
  String get shAppPassword => 'Senha de app';

  @override
  String get shAppPasswordHelp =>
      'No Nextcloud em Configurações › Segurança. Lá você pode revogá-la a qualquer momento.';

  @override
  String get shBrowser => 'Entrar pelo navegador';

  @override
  String get shBrowserHint =>
      'O Nextcloud cria então uma senha só para este app, também com dois fatores. O app nunca vê sua senha real.';

  @override
  String get shBrowserPinned =>
      'Seu navegador não conhece este certificado e vai avisar. Compare-o lá com a impressão digital que você confirmou antes de digitar sua senha. Ou crie você mesmo uma senha de aplicativo no Nextcloud e digite-a aqui.';

  @override
  String get shBrowserWaiting => 'Aguardando você permitir o acesso no navegador…';

  @override
  String get shByHand => 'Digitar uma senha de app';

  @override
  String get shCertConfirmed => 'Certificado que você confirmou';

  @override
  String get shCertForget => 'Esquecer certificado';

  @override
  String get shConnectSave => 'Conectar e salvar';

  @override
  String get shDavAddress => 'Endereço';

  @override
  String get shDavAddressHelp => 'No Nextcloud basta o endereço que você abre no navegador.';

  @override
  String get shDelete => 'Excluir conexão';

  @override
  String get shDeleteBody => 'Só some a conexão salva neste app, com a senha. Nenhum arquivo é excluído.';

  @override
  String get shDeleteDevice => 'Remover pasta';

  @override
  String get shDeleteDeviceBody => 'O app devolve o acesso a esta pasta. Os arquivos ficam onde estão.';

  @override
  String get shDiagnose => 'Verificar conexão';

  @override
  String get shDomain => 'Domínio';

  @override
  String get shDomainHelp => 'Só para contas de um domínio Windows';

  @override
  String get shEdit => 'Editar conexão';

  @override
  String get shEncrypted => 'Só com criptografia';

  @override
  String get shEncryptedHint =>
      'Recusa servidores sem criptografia SMB 3. Sem esta opção, o conteúdo sempre fica protegido contra alterações e é criptografado se o servidor puder.';

  @override
  String get shErrAccount => 'A conta não pode entrar';

  @override
  String get shErrAccountHint =>
      'Está bloqueada, desativada ou precisa trocar a senha antes. Isso só se resolve no servidor.';

  @override
  String get shErrBusy => 'Tentativas demais';

  @override
  String get shErrBusyHint => 'O servidor pede para esperar. Tente de novo em alguns minutos.';

  @override
  String get shErrCert => 'Certificado não confiável';

  @override
  String get shErrCertHint =>
      'Não é o que você confirmou, ou ninguém responde por ele. Se não foi você que trocou, não conecte. Você pode vê-lo nas configurações da conexão.';

  @override
  String get shErrFolder => 'A pasta não está acessível';

  @override
  String get shErrFolderHint =>
      'Foi movida ou excluída, falta o cartão ou o Android retirou a permissão. Escolha a pasta de novo.';

  @override
  String get shErrForbidden => 'Sem acesso';

  @override
  String get shErrForbiddenHint => 'O login funcionou, mas este usuário não pode abrir isso.';

  @override
  String get shErrGuest => 'Entrou só como convidado';

  @override
  String get shErrGuestHint =>
      'O servidor não conhece este usuário e deixaria você entrar como convidado, sem proteção. Verifique o nome.';

  @override
  String get shErrLostHint => 'A conexão caiu. Tente de novo.';

  @override
  String get shErrMaintenance => 'O servidor está em manutenção';

  @override
  String get shErrMaintenanceHint => 'Tente de novo quando terminar.';

  @override
  String get shErrMissing => 'Não encontrado no servidor';

  @override
  String get shErrMissingHint => 'O compartilhamento ou endereço não existe no servidor. Verifique a grafia.';

  @override
  String get shErrMoved => 'O servidor manda o app para outro lugar';

  @override
  String get shErrMovedHint =>
      'O app não segue, para que sua senha chegue só ao endereço digitado. Digite o endereço final.';

  @override
  String get shErrOld => 'Só SMB 1';

  @override
  String get shErrOldHint => 'Este servidor só oferece o antigo SMB 1, que não é seguro. Ative SMB 2 ou 3 no servidor.';

  @override
  String get shErrPassword => 'Senha necessária';

  @override
  String get shErrPasswordHint => 'Não há senha salva para esta conexão.';

  @override
  String get shErrPlain => 'O servidor não criptografa';

  @override
  String get shErrPlainHint =>
      'Você pediu criptografia, mas este servidor não oferece. Ative lá ou altere nesta conexão.';

  @override
  String get shErrService => 'Outra coisa responde ali';

  @override
  String get shErrServiceHint => 'O servidor está acessível, mas não fala este protocolo. Verifique endereço e porta.';

  @override
  String get shErrSignInHint => 'O servidor recusa este usuário com esta senha.';

  @override
  String get shErrTampered => 'Algo foi alterado no caminho';

  @override
  String get shErrTamperedHint =>
      'Uma resposta não tinha a assinatura correta. O app encerrou a conexão. Se acontecer de novo, alguém pode estar interferindo.';

  @override
  String get shErrUnsafe => 'Nenhuma conexão segura possível';

  @override
  String get shErrUnsafeHint => 'O app e o servidor não chegaram a um método seguro. O app não aceita menos que isso.';

  @override
  String shExists(String name) {
    return '$name já está configurado';
  }

  @override
  String shFactEncrypted(String dialect) {
    return '$dialect, criptografado';
  }

  @override
  String shFactOpen(String dialect) {
    return '$dialect, sem nenhuma proteção (convidado)';
  }

  @override
  String shFactSigned(String dialect) {
    return '$dialect, protegido contra alterações, mas sem criptografia';
  }

  @override
  String get shFindAgain => 'Procurar de novo';

  @override
  String get shFindAway =>
      'O app só procura nos seus sistemas Proxmox se acessar o Proxmox por um endereço privado, em casa ou por VPN.';

  @override
  String shFindCount(int count) {
    return '$count no Proxmox';
  }

  @override
  String get shFindKnown => 'já configurado';

  @override
  String get shFindNone => 'Nada encontrado no Proxmox. Digite o endereço.';

  @override
  String get shFindNoneCloud => 'Nada encontrado no Proxmox. Digite o endereço que você abre no navegador.';

  @override
  String get shFindRunning => 'Verificando seus sistemas Proxmox em execução…';

  @override
  String get shFindUnsure => 'Não confirmado: verifique antes o certificado';

  @override
  String get shFolderAgain => 'Escolher a pasta de novo';

  @override
  String get shFolderOther =>
      'Esta pasta é de outro app. Escolha uma do armazenamento interno, de um cartão ou de um pendrive.';

  @override
  String get shGroup => 'Compartilhamentos e nuvens';

  @override
  String get shGroupDevice => 'Este telefone';

  @override
  String get shGuest => 'Sem usuário (convidado)';

  @override
  String get shGuestHint =>
      'Convidados não têm proteção: qualquer um na mesma rede poderia ler ou alterar o que é enviado. Só para arquivos que já são públicos.';

  @override
  String get shHomeEmpty =>
      'Gerencie aqui os arquivos dos seus servidores, NAS e nuvem, e pastas deste telefone: por SSH, SMB, WebDAV ou Proxmox.';

  @override
  String get shHttpsOnly => 'Só https:// – senão qualquer um no caminho poderia ler sua senha.';

  @override
  String get shKindDav => 'Nextcloud ou WebDAV';

  @override
  String get shKindDavHint => 'Armazenamento em nuvem via HTTPS';

  @override
  String get shKindDevice => 'Pasta deste telefone';

  @override
  String get shKindDeviceHint => 'Você escolhe no Android. O app não vê mais nada.';

  @override
  String get shKindProxmox => 'Sistema Proxmox (SSH)';

  @override
  String get shKindProxmoxHint => 'Nó, máquina virtual ou contêiner';

  @override
  String get shKindSmb => 'Compartilhamento de rede (SMB)';

  @override
  String get shKindSmbHint => 'NAS, Samba ou Windows';

  @override
  String get shKindSsh => 'Servidor SSH (manual)';

  @override
  String get shKindSshHint => 'Arquivos e terminal de um servidor Linux, NAS ou VPS';

  @override
  String get shMore => 'Mais opções';

  @override
  String shNameNotHere(String chars) {
    return 'Não é possível neste sistema: $chars, nomes como CON, nem ponto ou espaço no final';
  }

  @override
  String get shNeedsPassword => 'Sem senha salva, não há sincronização em segundo plano.';

  @override
  String get shNoTrash => 'Aqui não há lixeira que este app possa usar. O que for excluído se perde.';

  @override
  String get shNoTrashCloud =>
      'O app não consegue saber se o servidor guarda o que foi excluído em uma lixeira própria. Não conte com isso.';

  @override
  String get shPassword => 'Senha';

  @override
  String get shPlaceRoot => 'Todos os arquivos';

  @override
  String get shPlaceShares => 'Todos os compartilhamentos';

  @override
  String get shSaveAnyway => 'Salvar sem conexão';

  @override
  String get shSaved => 'Conexão salva';

  @override
  String get shServer => 'Servidor';

  @override
  String get shShares => 'Outros compartilhamentos';

  @override
  String get shSharesHelp => 'Nomes separados por vírgula, se o servidor não os listar';

  @override
  String get shSmbAddressHelp =>
      'Nome ou endereço, também como \\\\nas\\pasta. Depois de entrar, você vê todos os compartilhamentos.';

  @override
  String get shStepCertificate => 'Certificado';

  @override
  String get shStepFiles => 'Os arquivos são listados';

  @override
  String get shStepSafe => 'Conexão segura acertada';

  @override
  String get shStepService => 'WebDAV responde';

  @override
  String get shUser => 'Nome de usuário';

  @override
  String get shWhat => 'O que você quer adicionar?';

  @override
  String get sharedStorage => 'Armazenamento compartilhado';

  @override
  String get showAll => 'Mostrar tudo';

  @override
  String get showInstances => 'Mostrar instâncias';

  @override
  String get showMore => 'Mostrar mais';

  @override
  String get showPassword => 'Mostrar';

  @override
  String get size => 'Tamanho';

  @override
  String get smartFailing => 'Abaixo do limite';

  @override
  String get smartNone => 'Esta unidade não fornece valores SMART ou a conta não pode lê-los.';

  @override
  String smartRow(String value, String worst, String limit) {
    return 'Valor $value · pior $worst · limite $limit';
  }

  @override
  String get smartTitle => 'Valores SMART';

  @override
  String get snapshotBase => 'base atual';

  @override
  String snapshotCreateTitle(String snapshot, String name) {
    return 'Snapshot $snapshot de $name';
  }

  @override
  String snapshotCreated(String snapshot) {
    return 'Snapshot $snapshot criado';
  }

  @override
  String snapshotDeleted(String snapshot) {
    return 'Snapshot $snapshot excluído';
  }

  @override
  String get snapshots => 'Snapshots';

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
  String get sortFavoritesHint => 'Arraste pela alça ou use a seta para mover um item.';

  @override
  String get sortId => 'ID';

  @override
  String get sortMemory => 'Uso de memória';

  @override
  String get sortName => 'Nome';

  @override
  String get sourceCode => 'Código-fonte';

  @override
  String get sourceCodeHint => 'GitHub · Apache-2.0';

  @override
  String get spaceFull => 'Quase cheio';

  @override
  String get spaceMayNotFit => 'O próximo pode não caber';

  @override
  String get spaceNearlyFull => 'Ficando cheio';

  @override
  String get sshAddHost => 'Adicionar host SSH';

  @override
  String get sshAddHostHint => 'SSH direto com senha ou chave';

  @override
  String get sshAddressManual => 'Informar outro endereço';

  @override
  String get sshAuthFailedHint =>
      'O servidor recusou o usuário, a senha ou a chave. Muitos sistemas só aceitam “root” com chave: use então uma chave ou outro usuário.';

  @override
  String get sshAuthentication => 'Login';

  @override
  String get sshConnect => 'Conectar';

  @override
  String get sshConnection => 'Conexão';

  @override
  String get sshConnectionHint =>
      'Verifique o nome do host, a porta e a rede. O SSH precisa estar acessível a partir deste celular (ex.: via VPN).';

  @override
  String get sshDelete => 'Excluir conexão SSH';

  @override
  String sshDeleteContainers(String names) {
    return 'Estes contêineres abrem por ela e perdem este acesso: $names.';
  }

  @override
  String sshDeleteHostTitle(String name) {
    return 'Excluir $name?';
  }

  @override
  String get sshDeleteOnly =>
      'Só a conexão salva neste app é removida. Nada é excluído no servidor: nem arquivos, nem contêineres, nem máquinas virtuais.';

  @override
  String get sshDeleteSecrets => 'A senha, a chave e a chave de host lembrada são removidas deste dispositivo.';

  @override
  String sshDeleteSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessões de terminal serão encerradas.',
      one: '1 sessão de terminal será encerrada.',
    );
    return '$_temp0';
  }

  @override
  String sshDeleteSystems(String systems) {
    return 'Usada para: $systems. Na próxima vez você escolhe uma nova conexão lá.';
  }

  @override
  String sshDeleteTabs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count abas abertas do gerenciador de arquivos serão fechadas.',
      one: '1 aba aberta do gerenciador de arquivos será fechada.',
    );
    return '$_temp0';
  }

  @override
  String sshDeleteTransfers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transferências não terminaram e serão interrompidas.',
      one: '1 transferência não terminou e será interrompida.',
    );
    return '$_temp0';
  }

  @override
  String sshDeleted(String name) {
    return 'Conexão $name removida';
  }

  @override
  String get sshDemoOnlyHint => 'Seus próprios hosts SSH ficam disponíveis quando você muda para um servidor real.';

  @override
  String get sshDemoOnlyTitle => 'Modo demo: somente host simulado';

  @override
  String get sshDisplayName => 'Nome de exibição';

  @override
  String get sshEditHost => 'Editar host SSH';

  @override
  String get sshForgetHostKey => 'Esquecer chave do host';

  @override
  String get sshForgetHostKeyBody =>
      'Só faça isso se você souber por que a chave mudou, por exemplo, após reinstalar o servidor. Você confirmará a nova chave na próxima conexão.';

  @override
  String get sshForgetHostKeyTitle => 'Esquecer a chave do host?';

  @override
  String get sshHostAddress => 'Nome do host ou endereço IP';

  @override
  String sshHostExists(String name) {
    return 'Esta conexão já existe: $name';
  }

  @override
  String get sshHostKey => 'Chave do host';

  @override
  String sshHostKeyMismatchHint(String fingerprint) {
    return 'O servidor apresentou uma chave ($fingerprint) diferente da que você confirmou. Isso pode indicar um ataque. A conexão foi bloqueada. Se você reinstalou o servidor, esqueça a chave antiga nas configurações do host.';
  }

  @override
  String get sshHostKeyMismatchTitle => 'A chave do host mudou';

  @override
  String get sshHostKeyNotPinned => 'Ainda desconhecida. Você a confirma na primeira conexão.';

  @override
  String get sshHostKeyRejectedHint => 'A conexão não foi aberta.';

  @override
  String get sshHostKeyRejectedTitle => 'Chave do host não confirmada';

  @override
  String get sshHostKeyUnknown => 'chave do host ainda não confirmada';

  @override
  String get sshHostSaved => 'Host SSH salvo';

  @override
  String get sshKeyInvalid => 'Não foi possível ler a chave';

  @override
  String get sshKeyInvalidHint => 'Verifique a chave privada e a frase secreta dela nas configurações do host.';

  @override
  String get sshKindNode => 'Host Proxmox';

  @override
  String sshNewHostKeyBody(String address) {
    return 'Esta é a primeira conexão com $address. O servidor apresenta esta chave:';
  }

  @override
  String get sshNewHostKeyHint =>
      'Compare-a com a saída de “ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub” no servidor. Ela fica salva e é verificada a cada conexão.';

  @override
  String get sshNewHostKeyTitle => 'Chave do host desconhecida';

  @override
  String sshNoRouteHint(String host) {
    return 'Este telefone não está na mesma rede que $host. Em casa use o Wi-Fi, fora a VPN, e verifique se a VPN cobre este endereço.';
  }

  @override
  String get sshNoRouteTitle => 'Sem rota para este endereço';

  @override
  String sshNotSshHint(String host) {
    return 'Algo responde em $host, mas não é SSH. Verifique a porta: SSH costuma usar 22, a interface web do Proxmox 8006.';
  }

  @override
  String get sshNotSshTitle => 'Isto não é um servidor SSH';

  @override
  String get sshPassphrase => 'Frase secreta';

  @override
  String sshPassphraseFor(String name) {
    return 'Frase secreta da chave de $name';
  }

  @override
  String get sshPassphraseHint =>
      'Somente para chaves criptografadas. Deixe em branco para que ela seja solicitada ao conectar.';

  @override
  String get sshPassphraseNeeded => 'Esta chave precisa da frase secreta';

  @override
  String sshPasswordFor(String address) {
    return 'Senha para $address';
  }

  @override
  String get sshPort => 'Porta';

  @override
  String get sshPrivateKey => 'Chave privada';

  @override
  String get sshPrivateKeyHint => 'Cole a chave no formato OpenSSH ou PEM (Ed25519, ECDSA ou RSA).';

  @override
  String get sshPublicKeys => 'Chaves públicas SSH (opcional)';

  @override
  String get sshPublicKeysHint => 'Uma chave por linha, ex.: ssh-ed25519 AAAA…';

  @override
  String get sshRefusedHint =>
      'O sistema está acessível, mas nada escuta nesta porta. Verifique a porta e, no próprio sistema, se o servidor SSH está instalado e em execução (“systemctl status ssh”). O app não o ativa por você.';

  @override
  String get sshRefusedTitle => 'Nenhum serviço SSH responde';

  @override
  String get sshRememberPassword => 'Lembrar senha';

  @override
  String get sshRememberPasswordHint => 'Caso contrário, ela será solicitada a cada conexão.';

  @override
  String get sshSecretKeep => 'Já armazenada. Deixe em branco para mantê-la.';

  @override
  String get sshSecretsStored =>
      'Senhas e chaves ficam somente no armazenamento de chaves criptografado do dispositivo.';

  @override
  String sshTimeoutHint(String host) {
    return '$host não responde. Pode estar desligado, bloqueado por um firewall ou faltar a VPN.';
  }

  @override
  String get sshTrustAndConnect => 'Confiar e conectar';

  @override
  String sshUnknownNameHint(String host) {
    return 'Nenhum endereço encontrado para $host. Verifique a grafia ou informe o IP. Alguns nomes só existem em casa ou na VPN.';
  }

  @override
  String get sshUnknownNameTitle => 'Este nome é desconhecido';

  @override
  String sshWhichAddress(String name) {
    return 'Qual endereço de $name?';
  }

  @override
  String get sshWhichAddressHint => 'Escolha o que este telefone alcança, por exemplo pela VPN.';

  @override
  String get stageCertificate => 'Verificando o certificado…';

  @override
  String get stageFinishing => 'Finalizando…';

  @override
  String get stageLogin => 'Entrando…';

  @override
  String get staleData => 'Exibindo os últimos dados conhecidos; eles podem estar desatualizados.';

  @override
  String staleDataSince(String time) {
    return 'Últimos dados conhecidos de $time; eles podem estar desatualizados.';
  }

  @override
  String get startAfterCreate => 'Iniciar após a criação';

  @override
  String get startAfterRestore => 'Iniciar após a restauração';

  @override
  String get startBackup => 'Iniciar backup';

  @override
  String get startDownload => 'Iniciar download';

  @override
  String get startOnBoot => 'Iniciar no boot';

  @override
  String get startOnBootHint => 'Iniciar automaticamente quando o nó for ligado';

  @override
  String get statePaused => 'Pausada';

  @override
  String get stateRunning => 'Em execução';

  @override
  String get stateStopped => 'Parada';

  @override
  String get stateUnknown => 'Desconhecido';

  @override
  String get stepAccess => 'Acesso';

  @override
  String get stepConfirm => 'Confirmar';

  @override
  String get stepGeneral => 'Geral';

  @override
  String get stepMedium => 'Mídia de instalação';

  @override
  String get stepNetwork => 'Rede';

  @override
  String stepOf(int current, int total) {
    return 'Etapa $current de $total';
  }

  @override
  String get stepResources => 'Recursos';

  @override
  String get stepSystem => 'Sistema';

  @override
  String get stepTemplate => 'Template';

  @override
  String stoppedCount(int count) {
    return 'Paradas: $count';
  }

  @override
  String get storage => 'Armazenamento';

  @override
  String storageFree(String free, String total) {
    return '$free livres de $total';
  }

  @override
  String get storageFromBackup => 'Armazenamento conforme o backup';

  @override
  String storageLocalKind(String type) {
    return 'Armazenamento ($type)';
  }

  @override
  String get storageLocations => 'Locais de armazenamento';

  @override
  String get storageOpen => 'Abrir armazenamento';

  @override
  String get storagePbs => 'Proxmox Backup Server';

  @override
  String get storageShared => 'compartilhado';

  @override
  String get storageTypeDir => 'Diretório';

  @override
  String get swap => 'Swap';

  @override
  String get switchServer => 'Trocar de servidor';

  @override
  String get syAccess => 'Manter permissões';

  @override
  String get syAccessHint => 'Caso contrário, só o seu usuário lá pode ler os novos arquivos.';

  @override
  String get syAdd => 'Nova sincronização';

  @override
  String syAlarmEmpty(String name) {
    return '$name não tem mais arquivos. O disco está conectado?';
  }

  @override
  String get syAlarmMany => 'Um número incomum de arquivos seria apagado. Veja a lista primeiro.';

  @override
  String get syBoth => 'Ambos';

  @override
  String get syBothWays => 'Dois sentidos';

  @override
  String get syBothWaysHint => 'As alterações de um lado vão para o outro.';

  @override
  String get syBusy => 'Outra sincronização está em andamento. Tente de novo em instantes.';

  @override
  String get syCharging => 'Só durante o carregamento';

  @override
  String syComparing(String a, String b) {
    return 'Comparando: $a e $b entradas até agora';
  }

  @override
  String get syConfAsk => 'Perguntar';

  @override
  String get syConfBoth => 'Manter os dois';

  @override
  String syConfFrom(String name) {
    return 'Fica o de $name';
  }

  @override
  String get syConfKept => 'A versão preterida fica na pasta “.gatget-removed”, a menos que você apague de vez.';

  @override
  String get syConfNewer => 'Fica o mais novo';

  @override
  String get syConfirm => 'Sincronizar mesmo?';

  @override
  String get syConfirmBody => 'Isso vai além de copiar arquivos novos e alterados:';

  @override
  String get syConflict => 'Se um arquivo mudou nos dois lados';

  @override
  String get syConflictBody => 'Estes diferem nos dois lados. Qual versão fica?';

  @override
  String syConflicts(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n conflitos', one: '1 conflito');
    return '$_temp0';
  }

  @override
  String get syDaily => 'Uma vez por dia';

  @override
  String get syDelForever => 'Apagar de vez lá';

  @override
  String get syDelKeep => 'Mover para “.gatget-removed” lá';

  @override
  String get syDelNever => 'Deixar no outro lado';

  @override
  String get syDelete => 'Excluir sincronização';

  @override
  String get syDeleteBody =>
      'Os arquivos dos dois lados ficam como estão. Só as configurações e o histórico são removidos.';

  @override
  String get syDeletion => 'Se um arquivo foi apagado em um lado';

  @override
  String get syDirection => 'Direção';

  @override
  String syDoneDeleted(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n apagados', one: '1 apagado');
    return '$_temp0';
  }

  @override
  String get syDoneNothing => 'Nada a fazer';

  @override
  String syDoneTo(int n, String name) {
    return '$n para $name';
  }

  @override
  String get syEdit => 'Editar sincronização';

  @override
  String get syEmpty =>
      'Mantenha duas pastas iguais: neste telefone, em um NAS, na nuvem ou em um servidor. Nada é apagado, a menos que você escolha.';

  @override
  String syEveryHours(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: 'A cada $n horas', one: 'A cada hora');
    return '$_temp0';
  }

  @override
  String syEveryMinutes(int n) {
    return 'A cada $n minutos';
  }

  @override
  String get syExchange => 'Substituir arquivos grandes alterados';

  @override
  String get syExchangeHint =>
      'Acima de 8 MiB não dá para sobrescrever com segurança. Um novo toma o lugar: dono e permissões ficam, listas de acesso (ACL) não.';

  @override
  String get syExclude => 'Ignorar';

  @override
  String get syExcludeHelp => 'Um por linha, como *.tmp, cache/ ou fotos/raw/*';

  @override
  String get syFilter => 'O que participa';

  @override
  String get syFolderA => 'Primeira pasta';

  @override
  String get syFolderB => 'Segunda pasta';

  @override
  String get syForAll => 'Para todos';

  @override
  String get syHidden => 'Incluir arquivos ocultos';

  @override
  String get syHistory => 'Histórico';

  @override
  String get syLater => 'Depois';

  @override
  String get syMaxSize => 'Maior arquivo (MiB)';

  @override
  String get syNested => 'Uma pasta está dentro da outra. Escolha duas separadas.';

  @override
  String get syNever => 'Só quando eu tocar';

  @override
  String get syNeverRan => 'Ainda não sincronizado';

  @override
  String get syNoFolders => 'Nenhuma pasta aqui';

  @override
  String get syNoLimit => 'Vazio: sem limite';

  @override
  String get syNotWhole => 'Escolha uma pasta, não tudo.';

  @override
  String get syNothing => 'Não há nada a fazer.';

  @override
  String get syNow => 'Sincronizar';

  @override
  String syNowOf(String name) {
    return 'Sincronizar $name';
  }

  @override
  String get syOneWay => 'Um sentido';

  @override
  String get syOneWayHint => 'A primeira pasta é a original e nunca é alterada.';

  @override
  String syOnlyOpen(String name) {
    return '$name é acessado pelo servidor Proxmox. Só funciona com o app aberto e esse servidor ativo.';
  }

  @override
  String syPairs(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n pares de pastas', one: '1 par de pastas');
    return '$_temp0';
  }

  @override
  String syPlanBoth(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n arquivos ficam nas duas versões',
      one: '1 arquivo fica nas duas versões',
    );
    return '$_temp0';
  }

  @override
  String syPlanChanged(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n arquivos alterados para $name',
      one: '1 arquivo alterado para $name',
    );
    return '$_temp0';
  }

  @override
  String syPlanCompare(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n arquivos do mesmo tamanho são comparados',
      one: '1 arquivo do mesmo tamanho é comparado',
    );
    return '$_temp0';
  }

  @override
  String syPlanDeleted(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n arquivos serão apagados em $name',
      one: '1 arquivo será apagado em $name',
    );
    return '$_temp0';
  }

  @override
  String syPlanMoved(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n arquivos vão para “.gatget-removed” em $name',
      one: '1 arquivo vai para “.gatget-removed” em $name',
    );
    return '$_temp0';
  }

  @override
  String syPlanNew(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n arquivos novos para $name',
      one: '1 arquivo novo para $name',
    );
    return '$_temp0';
  }

  @override
  String get syPreview => 'Prévia';

  @override
  String syProgress(String done, String total) {
    return '$done de $total';
  }

  @override
  String get sySchedule => 'Automaticamente';

  @override
  String get syScheduleHint =>
      'O Android decide quando exatamente. Uma execução pode durar dez minutos; a próxima continua. Nada alarmante, conflitos nem senhas são decididos sem você.';

  @override
  String get syScheduled => 'agendada';

  @override
  String get syStop => 'Parar';

  @override
  String get syStopAlarm => 'Esperando você: algo parece errado';

  @override
  String get syStopCancelled => 'Parada';

  @override
  String get syStopGone => 'Uma pasta não está lá';

  @override
  String get syStopLost => 'A conexão caiu; a próxima execução continua';

  @override
  String get syStopNoHost => 'A conexão não existe ou o servidor não está ativo';

  @override
  String get syStopOffline => 'Inacessível';

  @override
  String get syStopSignIn => 'É preciso entrar';

  @override
  String get syStopTooMany => 'Mais de 200.000 arquivos; escolha uma pasta menor';

  @override
  String get syStopTrust => 'O servidor se identifica de outra forma';

  @override
  String get sySwap => 'Trocar pastas';

  @override
  String get syTBroken =>
      'Só foi substituído em parte quando uma execução foi interrompida e não pode ser reparado agora. Fica intocado nos dois lados.';

  @override
  String get syTChanged => 'Mudou nesse meio-tempo; na próxima vez';

  @override
  String get syTDamaged => 'Não chegou intacto e foi descartado';

  @override
  String get syTFailed => 'Falhou';

  @override
  String get syTKind => 'Aqui um arquivo, lá uma pasta';

  @override
  String get syTLarge => 'Alterado e acima de 8 MiB; veja “Substituir arquivos grandes alterados”';

  @override
  String get syTLink => 'Um link; não é seguido nem copiado';

  @override
  String get syTName => 'O outro lado não permite este nome';

  @override
  String get syTPermission => 'Sem permissão';

  @override
  String get syTSameName => 'Outro nome só difere em maiúsculas e minúsculas';

  @override
  String get syTUnreadable => 'Não pode ser lido';

  @override
  String get syTab => 'Sincronizar';

  @override
  String syTrouble(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n deixados de fora',
      one: '1 deixado de fora',
    );
    return '$_temp0';
  }

  @override
  String get syUnmetered => 'Não com dados móveis';

  @override
  String get syUseFolder => 'Usar esta pasta';

  @override
  String syUsedBy(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n sincronizações deixarão de funcionar',
      one: '1 sincronização deixará de funcionar',
    );
    return '$_temp0';
  }

  @override
  String get syVerify => 'Verificar cada arquivo após copiar';

  @override
  String get syVerifyHint => 'Lê de volta o que chegou. Isso usa a mesma quantidade de dados outra vez.';

  @override
  String get syVpnHint => 'O que só é alcançado pela VPN deste app é sincronizado enquanto o app está aberto.';

  @override
  String get syWeekly => 'Uma vez por semana';

  @override
  String get syWhere => 'Onde está a pasta?';

  @override
  String get systemsHint => 'Buscar nome, ID, tag ou nó';

  @override
  String get takeSnapshot => 'Criar snapshot';

  @override
  String takeSnapshotOf(String name) {
    return 'Snapshot de $name';
  }

  @override
  String get tapBackupToRestore => 'Toque em um backup para restaurá-lo.';

  @override
  String get targetStorage => 'Armazenamento de destino';

  @override
  String get taskAptUpdate => 'Atualizar listas de pacotes';

  @override
  String get taskBackup => 'Backup';

  @override
  String get taskClone => 'Clonar';

  @override
  String get taskConsole => 'Console';

  @override
  String get taskContinuesInBackground => 'A tarefa continua em execução no servidor se você fechar esta tela.';

  @override
  String get taskCreate => 'Criar';

  @override
  String get taskDestroy => 'Excluir';

  @override
  String get taskEndedUnknown => 'Encerrada sem resultado – confira o log';

  @override
  String taskFailed(String title, String exit) {
    return 'Falha em “$title”: $exit';
  }

  @override
  String taskFailedStatus(String status) {
    return 'Falhou: $status';
  }

  @override
  String taskFailedTitle(String title) {
    return 'Falha em “$title”';
  }

  @override
  String get taskLog => 'Log da tarefa';

  @override
  String get taskLogEmpty => 'Nenhuma saída no log ainda.';

  @override
  String get taskMigrate => 'Migrar';

  @override
  String get taskOk => 'Concluída com sucesso';

  @override
  String get taskReboot => 'Reiniciar';

  @override
  String get taskRestore => 'Restaurar';

  @override
  String get taskResult => 'Resultado';

  @override
  String get taskResume => 'Retomar';

  @override
  String get taskRollback => 'Reverter para snapshot';

  @override
  String get taskRunning => 'Em execução…';

  @override
  String get taskShutdown => 'Desligar';

  @override
  String get taskSnapshot => 'Snapshot';

  @override
  String get taskStart => 'Iniciar';

  @override
  String get taskStartAll => 'Iniciar todas';

  @override
  String taskStillRunning(String title) {
    return '$title: ainda em execução no servidor';
  }

  @override
  String get taskStop => 'Parar';

  @override
  String get taskStopAll => 'Parar todas';

  @override
  String taskSucceeded(String title) {
    return '$title: concluído';
  }

  @override
  String taskSucceededWithWarnings(String title) {
    return '$title: concluído, com avisos – confira o log da tarefa';
  }

  @override
  String get taskSuspend => 'Pausar';

  @override
  String get taskType => 'Tipo';

  @override
  String taskUnknown(String title) {
    return '$title: resultado desconhecido, confira o log da tarefa';
  }

  @override
  String taskWarnings(String status) {
    return 'Concluída com avisos: $status';
  }

  @override
  String get tasksHistoryNote =>
      'Mostra as tarefas que o Proxmox mantém na lista de tarefas recentes (e, com um filtro de nó, o histórico de tarefas desse nó).';

  @override
  String get tasksTitle => 'Tarefas';

  @override
  String get template => 'Template';

  @override
  String get templatesTab => 'Templates de contêiner';

  @override
  String get terminalCloseSession => 'Fechar sessão';

  @override
  String get terminalClosed => 'Sessão encerrada';

  @override
  String terminalConnecting(String name) {
    return 'Conectando a $name…';
  }

  @override
  String get terminalCtrlHint => 'Ctrl vale para a próxima tecla';

  @override
  String get terminalDuplicate => 'Abrir segunda sessão';

  @override
  String get terminalExitFullscreen => 'Sair da tela cheia';

  @override
  String get terminalFontBigger => 'Texto maior';

  @override
  String get terminalFontSize => 'Tamanho da fonte';

  @override
  String get terminalFontSmaller => 'Texto menor';

  @override
  String get terminalFullscreen => 'Tela cheia';

  @override
  String get terminalGaveUp => 'Conexão perdida. Reconecta quando a rede voltar.';

  @override
  String get terminalGraphical => 'Console gráfico';

  @override
  String get terminalHelp => 'Ajuda do terminal';

  @override
  String get terminalHideHint => 'Ocultar';

  @override
  String get terminalInterrupt => 'Interromper (Ctrl+C)';

  @override
  String get terminalIntro =>
      'Abra um shell em um nó ou o console de um contêiner em execução. As VMs abrem o console gráfico.';

  @override
  String get terminalIntroSessions =>
      'As sessões continuam abertas enquanto você usa outras telas. O gerenciador de arquivos usa as mesmas conexões SSH.';

  @override
  String get terminalKeyDown => 'Seta para baixo';

  @override
  String get terminalKeyLeft => 'Seta para a esquerda';

  @override
  String get terminalKeyRight => 'Seta para a direita';

  @override
  String get terminalKeyUp => 'Seta para cima';

  @override
  String get terminalKeyboard => 'Mostrar ou ocultar o teclado';

  @override
  String get terminalNewSession => 'Nova sessão';

  @override
  String get terminalNewSessionNotice =>
      'Reconectado. Esta é uma nova sessão; os programas de antes não foram retomados.';

  @override
  String get terminalNoTargets => 'Nenhum nó ou contêiner em execução disponível';

  @override
  String terminalNodeShell(String node) {
    return 'Shell em $node';
  }

  @override
  String get terminalNodeShellHint => 'Shell do nó';

  @override
  String get terminalQuietConfirmed => 'A conexão funciona. O console só não enviou nada ainda.';

  @override
  String get terminalQuietGeneric => 'Alguns sistemas só exibem o prompt depois que você pressiona Enter.';

  @override
  String get terminalQuietTitle => 'Conectado – nenhuma saída ainda';

  @override
  String get terminalReconnect => 'Reconectar';

  @override
  String terminalReconnecting(int attempt) {
    return 'Conexão perdida. Reconectando (tentativa $attempt, nova sessão)…';
  }

  @override
  String get terminalRetryNow => 'Tentar agora';

  @override
  String get terminalSendEnter => 'Enviar Enter';

  @override
  String terminalSessionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count sessões', one: '1 sessão');
    return '$_temp0';
  }

  @override
  String get terminalTitle => 'Terminal';

  @override
  String get terminalWaitingForNetwork => 'Conexão interrompida, reconectando…';

  @override
  String get tfaInvalid => 'Código não aceito';

  @override
  String get tfaRecoveryHint => 'Digite uma das suas chaves de recuperação.';

  @override
  String get tfaTitle => 'Autenticação em dois fatores';

  @override
  String get tfaTotpHint => 'Digite o código do seu app autenticador.';

  @override
  String get tfaUseRecovery => 'Usar uma chave de recuperação';

  @override
  String get tfaUseTotp => 'Usar código do autenticador';

  @override
  String get tfaWebauthnUnsupported =>
      'Esta conta só usa WebAuthn/passkeys como segundo fator, o que o app ainda não aceita. Configure o TOTP na interface web do Proxmox ou use um token de API.';

  @override
  String get themeDark => 'Escuro';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeTitle => 'Tema';

  @override
  String todayAt(String time) {
    return 'Hoje, $time';
  }

  @override
  String get tokenHelpBody =>
      '1. Na interface web do Proxmox, abra Datacenter → Permissões → Tokens de API → Adicionar.\n2. Escolha um usuário (ex.: root@pam) e um ID do token (ex.: gatget).\n3. Copie o segredo – ele é exibido apenas uma vez.\n4. Com a separação de privilégios ativada, atribua ao token um papel (role) em Datacenter → Permissões, por exemplo PVEAuditor (somente leitura) ou PVEVMUser (ligar/desligar e console).\n\nO ID do token tem o formato usuario@realm!tokenid.';

  @override
  String get tokenHelpTitle => 'Como criar um token de API?';

  @override
  String get tokenIdInvalid => 'Formato: usuario@realm!tokenid';

  @override
  String get tokenIdLabel => 'ID do token';

  @override
  String get tokenSecretLabel => 'Segredo';

  @override
  String get trademarkNote =>
      'Proxmox® é uma marca registrada da Proxmox Server Solutions GmbH. O GATGET Node é um projeto independente de código aberto, sem vínculo com ela.';

  @override
  String get tryDemo => 'Experimentar a demo';

  @override
  String get type => 'Tipo';

  @override
  String get typeContainer => 'Contêiner (LXC)';

  @override
  String typeToConfirm(String value) {
    return 'Digite $value para confirmar';
  }

  @override
  String get typeVm => 'Máquina virtual (QEMU)';

  @override
  String get uefiHint => 'Firmware moderno; adiciona um disco EFI';

  @override
  String get uniqueMac => 'Novos endereços MAC';

  @override
  String get uniqueMacHint => 'Evita conflitos se a instância original continuar em execução';

  @override
  String get unprivileged => 'Não privilegiado';

  @override
  String get unprivilegedContainer => 'Contêiner não privilegiado';

  @override
  String get unprivilegedHint => 'Recomendado: o root do contêiner não é root no host';

  @override
  String updatedMinutesAgo(int minutes) {
    return 'Atualizado há $minutes min';
  }

  @override
  String updatedSecondsAgo(int seconds) {
    return 'Atualizado há $seconds s';
  }

  @override
  String get updatesAndroidOnly => 'As atualizações só podem ser instaladas no app para Android.';

  @override
  String get updatesAutoHint => 'No máximo uma vez por dia, ao abrir o app. Desativado por padrão.';

  @override
  String get updatesAutoTitle => 'Verificar automaticamente';

  @override
  String updatesAvailable(String version) {
    return 'A versão $version está disponível';
  }

  @override
  String updatesAvailableShort(String version) {
    return '$version disponível';
  }

  @override
  String updatesBuild(String code) {
    return 'Build $code';
  }

  @override
  String get updatesCertificate => 'Certificado de assinatura';

  @override
  String get updatesCheckNow => 'Verificar agora';

  @override
  String get updatesCheckPackage => 'Mesmo ID do app';

  @override
  String get updatesCheckSha => 'O SHA-256 corresponde ao checksum publicado';

  @override
  String get updatesCheckSignature => 'Assinado com o certificado instalado';

  @override
  String get updatesCheckVersion => 'Build mais novo (versionCode)';

  @override
  String get updatesChecking => 'Verificando…';

  @override
  String get updatesChecksTitle => 'Verificações antes da instalação';

  @override
  String updatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atualizações',
      one: '1 atualização',
    );
    return '$_temp0';
  }

  @override
  String updatesDownload(String size) {
    return 'Baixar e verificar ($size)';
  }

  @override
  String get updatesDownloadFailed => 'O download falhou. Tente novamente.';

  @override
  String get updatesDownloading => 'Baixando…';

  @override
  String get updatesFailed => 'A verificação de atualizações falhou. Confira a conexão e tente novamente.';

  @override
  String get updatesInstall => 'Instalar';

  @override
  String get updatesInstallFailed => 'Não foi possível abrir o instalador do sistema.';

  @override
  String get updatesInstallHint => 'O Android pede uma confirmação. Os servidores e os ajustes são mantidos.';

  @override
  String get updatesInstalled => 'Instalada';

  @override
  String get updatesIntro =>
      'A verificação de atualizações consulta a versão mais recente no GitHub, sem conta nem token. O GitHub vê o seu endereço IP, como qualquer site; nada mais é enviado.';

  @override
  String updatesLastChecked(String time) {
    return 'Última verificação: $time';
  }

  @override
  String get updatesNeedsPermission =>
      'Permita que o GATGET Node instale apps nas configurações do Android e depois toque em Instalar novamente.';

  @override
  String get updatesNoApk => 'Esta versão não contém um APK.';

  @override
  String get updatesNoPublicRelease =>
      'Nenhuma versão pública encontrada. Enquanto o repositório for privado, o app não consegue ver as versões sem credenciais, e ele nunca armazena nenhuma. Por enquanto, instale as versões de teste manualmente.';

  @override
  String get updatesOpenRelease => 'Abrir página da versão';

  @override
  String get updatesRateLimited =>
      'O limite do GitHub para consultas anônimas foi atingido. Tente novamente em uma hora.';

  @override
  String get updatesRejected => 'Este APK não é oferecido para instalação.';

  @override
  String get updatesSignatureMismatch =>
      'O APK está assinado com um certificado diferente do usado no app instalado. O Android só o instalaria depois de desinstalar o app, o que apaga seus servidores e ajustes.';

  @override
  String get updatesSubtitle => 'Buscar uma nova versão no GitHub';

  @override
  String get updatesUnreadable => 'O Android não consegue ler o APK ou a assinatura dele.';

  @override
  String get updatesUpToDate => 'O GATGET Node está atualizado.';

  @override
  String get updatesVerified => 'Todas as verificações aprovadas.';

  @override
  String get updatesVerifying => 'Verificando…';

  @override
  String get uptime => 'Tempo de atividade';

  @override
  String uptimeLabel(String uptime) {
    return 'Ativo há $uptime';
  }

  @override
  String usedOf(String used, String total) {
    return '$used de $total em uso';
  }

  @override
  String get usernameHelper => 'Com o realm (domínio), ex.: root@pam ou admin@pve';

  @override
  String get usernameLabel => 'Nome de usuário';

  @override
  String get usernameRequired => 'Informe o nome de usuário';

  @override
  String get vChecksum => 'O checksum não corresponde ao algoritmo selecionado';

  @override
  String get vCidr => 'Use endereço/prefixo, ex.: 192.168.1.20/24';

  @override
  String get vFileName => 'Nome ou extensão de arquivo inválidos';

  @override
  String get vHostname => 'Somente letras, dígitos e hifens; sem hífen no início ou no fim';

  @override
  String get vHttpsOnly => 'Somente URLs HTTPS são permitidas';

  @override
  String get vIp => 'Endereço IP inválido';

  @override
  String get vNewline => 'Quebras de linha não são permitidas';

  @override
  String get vOutOfRange => 'Valor fora do intervalo permitido';

  @override
  String get vPasswordMismatch => 'As senhas não coincidem';

  @override
  String vPasswordShort(int min) {
    return 'Pelo menos $min caracteres';
  }

  @override
  String vRange(int min, int max) {
    return 'Permitido: $min – $max';
  }

  @override
  String get vRequired => 'Obrigatório';

  @override
  String get vSnapshotName => 'Comece com uma letra; use só letras, dígitos, - e _';

  @override
  String get vSshKey => 'Chave pública SSH inválida (uma por linha)';

  @override
  String get vTooLong => 'Longo demais';

  @override
  String get vUrl => 'URL inválida';

  @override
  String get vUserName => 'Sem espaços, caracteres de controle ou @';

  @override
  String get vVmidTaken => 'Este ID já está em uso';

  @override
  String get verified => 'Verificado';

  @override
  String get verifyFailed => 'A verificação falhou';

  @override
  String get verifyNone => 'Não verificado';

  @override
  String get verifyNotSupported => 'Arquivo presente';

  @override
  String get vlanAware => 'Com suporte a VLAN';

  @override
  String get vlanTag => 'Tag de VLAN (opcional)';

  @override
  String get vlanTagHint => 'Deixe em branco para tráfego sem tag';

  @override
  String get vmConsoleDemo => 'O console gráfico da VM não está disponível na demonstração.';

  @override
  String vmCreated(String name) {
    return 'VM $name criada';
  }

  @override
  String get vmDefaultsHint =>
      'São usados o tipo de CPU x86-64-v2-AES e o VirtIO SCSI single, como na interface web do Proxmox.';

  @override
  String vmDiskHint(String bus) {
    return 'Barramento: $bus';
  }

  @override
  String get vmHotplugHint =>
      'Em VMs em execução, alterações de CPU e memória exigem suporte a hotplug; caso contrário, só valem após o próximo reinício.';

  @override
  String get vmNameHint => 'ex.: win11-test';

  @override
  String get vmNetworkHint => 'A própria VM configura o endereço IP dela (por DHCP ou dentro do sistema convidado).';

  @override
  String get vmSnapshotHint =>
      'Snapshots exigem discos qcow2 ou um armazenamento compatível com snapshots. Snapshots não substituem backups.';

  @override
  String get vmid => 'ID (VMID)';

  @override
  String get vmidHint => 'Sugerido pelo servidor; precisa ser único no cluster';

  @override
  String vncConnecting(String name) {
    return 'Conectando a $name…';
  }

  @override
  String get vncCtrlAltDel => 'Enviar Ctrl+Alt+Del';

  @override
  String get vncEnded => 'O console foi encerrado';

  @override
  String get vncHelp =>
      'Toque para clicar, segure para clicar com o botão direito, segure e mova para arrastar. Use dois dedos para ampliar.';

  @override
  String get vncKeyboard => 'Teclado';

  @override
  String get vncLayout => 'Layout do teclado na VM';

  @override
  String get vncLayoutDe => 'Alemão';

  @override
  String get vncLayoutFr => 'Francês';

  @override
  String get vncLayoutUs => 'Inglês (EUA)';

  @override
  String get vncPaste => 'Digitar a área de transferência';

  @override
  String get vncPasteDo => 'Digitar';

  @override
  String get vncPasteEmpty => 'A área de transferência não tem texto.';

  @override
  String vncPasteEnters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Enter (⏎) é pressionado $count vezes. Em um console, isso executa comandos.',
      one: 'Enter (⏎) é pressionado uma vez. Em um console, isso executa comandos.',
    );
    return '$_temp0';
  }

  @override
  String vncPasteMissing(String chars) {
    return 'Não existe no teclado escolhido, será omitido: $chars';
  }

  @override
  String get vncPasteTitle => 'Digitar isto na VM?';

  @override
  String vncPasteTooLong(int max) {
    return 'O texto é longo demais. É possível digitar no máximo $max caracteres.';
  }

  @override
  String vncScreen(String name) {
    return 'Tela de $name';
  }

  @override
  String get vncSkipped => 'Alguns caracteres não existem no teclado escolhido e foram omitidos.';

  @override
  String get vpnAdd => 'Adicionar perfil VPN';

  @override
  String get vpnAddFile => 'Importar de arquivo ou ZIP';

  @override
  String get vpnAddFileHint => 'Configuração (.conf) ou ZIP';

  @override
  String get vpnAddManual => 'Criar manualmente';

  @override
  String get vpnAddManualHint => 'Com suas próprias chaves';

  @override
  String get vpnAddPeer => 'Adicionar outro peer';

  @override
  String get vpnAddQr => 'Escanear código QR';

  @override
  String get vpnAddQrHint => 'Por exemplo, do seu FRITZ!Box';

  @override
  String get vpnAddresses => 'Endereços';

  @override
  String get vpnAddressesHint => 'Endereço deste aparelho na VPN. Separe vários com vírgulas.';

  @override
  String get vpnAdvanced => 'Avançado';

  @override
  String get vpnAllTraffic => 'Todo o tráfego do GATGET Node passa por esta VPN.';

  @override
  String get vpnAllow => 'Continuar';

  @override
  String get vpnAllowedIps => 'Redes atrás dela';

  @override
  String get vpnAllowedIpsHint => 'Só estas passam pela VPN, por exemplo 192.168.178.0/24.';

  @override
  String get vpnAssignFirst => 'Atribua um servidor primeiro.';

  @override
  String get vpnAuto => 'Automático';

  @override
  String vpnAutoFor(String name) {
    return 'Automático para $name';
  }

  @override
  String get vpnAutoHint => 'Conecta só quando não há outro caminho até o servidor e desconecta em casa.';

  @override
  String get vpnAutomaticValue => 'Automático';

  @override
  String get vpnByHandHint =>
      'Sem um servidor Proxmox, você conecta manualmente. Todas as conexões do app passam então pela VPN.';

  @override
  String get vpnChoose => 'Qual conexão?';

  @override
  String get vpnConnect => 'Conectar';

  @override
  String get vpnConsentNote =>
      'O Android pergunta uma vez se o GATGET Node pode criar uma conexão VPN. Ela serve só para chegar aos seus servidores.';

  @override
  String get vpnDeleteBody =>
      'O perfil e suas chaves são removidos deste aparelho. A conexão no roteador permanece; remova-a lá também se não precisar mais.';

  @override
  String vpnDeleteTitle(String name) {
    return 'Excluir $name?';
  }

  @override
  String get vpnDenied =>
      'O Android não permitiu a VPN. Se outro app estiver com “VPN sempre ativa”, desative isso primeiro nas configurações de VPN.';

  @override
  String get vpnDisconnect => 'Desconectar';

  @override
  String get vpnDns => 'Servidores DNS';

  @override
  String get vpnEditTitle => 'Editar perfil VPN';

  @override
  String get vpnEmptyText =>
      'Adicione a conexão WireGuard do seu roteador. Quando o servidor não puder ser acessado diretamente, o GATGET Node se conecta sozinho.';

  @override
  String get vpnEmptyTitle => 'Sua rede doméstica, onde você estiver';

  @override
  String get vpnEndpoint => 'Servidor VPN';

  @override
  String get vpnEndpointField => 'Endereço e porta';

  @override
  String get vpnErAddress => 'O endereço deste aparelho falta ou é inválido.';

  @override
  String get vpnErAllowedIps => 'Digite redes como 192.168.178.0/24.';

  @override
  String get vpnErCameraDenied =>
      'O GATGET Node não pode usar a câmera. Permita nas configurações do app ou importe um arquivo.';

  @override
  String get vpnErDamaged => 'O arquivo ZIP está danificado.';

  @override
  String get vpnErDns => 'Um servidor DNS é inválido.';

  @override
  String get vpnErDuplicate => 'A mesma chave pública aparece duas vezes.';

  @override
  String get vpnErEmpty => 'Não há configuração do WireGuard neste arquivo.';

  @override
  String get vpnErEndpoint => 'Digite um endereço com porta, por exemplo home.example.net:51820.';

  @override
  String vpnErLine(String message, int line) {
    return '$message (linha $line)';
  }

  @override
  String get vpnErNoCamera => 'Este aparelho não tem câmera utilizável.';

  @override
  String get vpnErNoPeer => 'Falta o servidor VPN com endereço e redes.';

  @override
  String get vpnErNotConfig => 'Não é uma configuração do WireGuard.';

  @override
  String get vpnErNumber => 'Um número está fora do intervalo.';

  @override
  String get vpnErOwnKey => 'A chave do servidor VPN é a deste aparelho. Digite a chave pública do roteador.';

  @override
  String get vpnErPrivateKey => 'A chave privada falta ou é inválida.';

  @override
  String get vpnErPsk => 'A chave pré-compartilhada é inválida.';

  @override
  String get vpnErPublicKey => 'A chave pública falta ou é inválida.';

  @override
  String get vpnErSyntax => 'Uma linha não foi entendida.';

  @override
  String get vpnErTooLarge => 'O arquivo é grande demais.';

  @override
  String get vpnErUnreadable => 'Não foi possível ler o arquivo.';

  @override
  String get vpnErUnsupported => 'Este arquivo está criptografado ou é de tipo desconhecido.';

  @override
  String get vpnForServers => 'Para estes servidores';

  @override
  String get vpnForServersHint => 'Cada servidor usa um único perfil VPN.';

  @override
  String get vpnGenerate => 'Gerar nova chave';

  @override
  String get vpnGuide => 'Guia para FRITZ!Box';

  @override
  String get vpnGuide1 =>
      'No computador, abra fritz.box e verifique em Internet > Conta MyFRITZ! se o FRITZ!Box pode ser acessado pela internet.';

  @override
  String get vpnGuide2 => 'Abra Internet > Permissões > VPN (WireGuard) e escolha Adicionar conexão.';

  @override
  String get vpnGuide3 => 'Escolha Conectar um único dispositivo, digite um nome como “GATGET Node” e confirme.';

  @override
  String get vpnGuide4 => 'O FRITZ!Box mostra um código QR. Escaneie-o aqui. Use esta conexão só neste aparelho.';

  @override
  String get vpnHandshake => 'Último handshake';

  @override
  String get vpnHomeOnly => 'Somente a rede doméstica';

  @override
  String get vpnHomeOnlyHint => 'Todo o resto fica fora da VPN. Recomendado.';

  @override
  String get vpnHowKeys => 'Suas chaves ficam criptografadas neste aparelho.';

  @override
  String get vpnHowOne =>
      'O Android permite uma VPN por vez. O GATGET Node nunca desconecta outra sem perguntar. Enquanto ela estiver ativa, a VPN integrada aguarda.';

  @override
  String get vpnHowOnlyApp => 'Somente o GATGET Node usa esta VPN. O navegador e outros apps não são afetados.';

  @override
  String get vpnHowTitle => 'Bom saber';

  @override
  String vpnIgnored(String names) {
    return 'Não usado aqui: $names';
  }

  @override
  String get vpnImportTitle => 'Configurar VPN';

  @override
  String get vpnKeepSecret => 'Salva. Deixe vazio para mantê-la.';

  @override
  String get vpnKeepalive => 'Keepalive persistente (segundos)';

  @override
  String get vpnListenPort => 'Porta de escuta';

  @override
  String get vpnMtu => 'MTU';

  @override
  String get vpnName => 'Nome';

  @override
  String get vpnNetworks => 'Redes';

  @override
  String get vpnNoServer => 'Nenhum servidor atribuído';

  @override
  String get vpnNoServersYet => 'Você ainda não tem servidor. Atribua a VPN ao adicionar um.';

  @override
  String vpnNotCovered(String address) {
    return '$address não está nas redes desta VPN. O servidor não pode ser acessado assim.';
  }

  @override
  String get vpnOpenSettings => 'Configurações de VPN';

  @override
  String get vpnPeer => 'Servidor VPN (peer)';

  @override
  String get vpnPrAutoOff => 'A VPN não está conectada';

  @override
  String get vpnPrAutoOffHint => 'O servidor não pode ser acessado diretamente e a conexão automática está desligada.';

  @override
  String get vpnPrBehind => 'VPN ativa, o servidor não responde';

  @override
  String get vpnPrBehindHint =>
      'Verifique se o servidor está ligado e se o endereço dele pertence às redes do perfil VPN.';

  @override
  String get vpnPrConfig => 'Perfil VPN inválido';

  @override
  String get vpnPrConfigHint => 'Verifique as configurações do WireGuard no perfil.';

  @override
  String get vpnPrConsent => 'O Android precisa da sua aprovação';

  @override
  String get vpnPrConsentHint =>
      'No momento o GATGET Node não pode criar uma VPN. O Android pergunta de novo depois que outro app de VPN foi usado.';

  @override
  String get vpnPrDisplaced => 'Outra VPN assumiu';

  @override
  String get vpnPrDns => 'Servidor VPN não encontrado';

  @override
  String get vpnPrDnsHint =>
      'O endereço do roteador não é resolvido. Verifique o DNS dinâmico dele, por exemplo MyFRITZ!.';

  @override
  String get vpnPrForeign => 'Outro dispositivo tem este endereço';

  @override
  String get vpnPrForeignHint => 'O que responde aqui não tem o certificado do seu servidor. Nada foi enviado a ele.';

  @override
  String get vpnPrHandshake => 'O servidor VPN não responde';

  @override
  String get vpnPrHandshakeHint =>
      'Seu roteador pode estar offline ou esta rede bloqueia o WireGuard. Verifique também se a conexão ainda existe no roteador.';

  @override
  String get vpnPrKeys => 'Faltam as chaves da VPN';

  @override
  String get vpnPrKeysHint =>
      'O Android não tem mais as chaves deste perfil. Importe-o de novo ou digite-as no perfil.';

  @override
  String get vpnPrOffline => 'Sem rede';

  @override
  String get vpnPrOfflineHint => 'Este aparelho está offline. O GATGET Node se reconecta assim que houver rede.';

  @override
  String get vpnPrOther => 'Outra VPN está ativa';

  @override
  String get vpnPrOtherHint =>
      'Seu servidor Proxmox não pode ser acessado por essa conexão. Desative a outra VPN para que o GATGET Node se conecte à sua rede doméstica.';

  @override
  String get vpnPrOtherPlainHint =>
      'Seu servidor Proxmox não pode ser acessado por essa conexão. Verifique a outra VPN ou desative-a.';

  @override
  String get vpnPrPaused => 'A VPN está desconectada';

  @override
  String get vpnPrPausedHint => 'Você a desconectou. Ela fica desligada até você conectar de novo.';

  @override
  String get vpnPrService => 'A VPN não pôde ser iniciada';

  @override
  String get vpnPrServiceHint => 'O Android não iniciou o serviço de VPN. Tente novamente.';

  @override
  String get vpnPrUnreachable => 'Servidor inacessível';

  @override
  String get vpnPrUnreachableHint => 'O servidor não responde na sua rede doméstica. Verifique se está ligado.';

  @override
  String get vpnPrivateKey => 'Chave privada';

  @override
  String get vpnProfile => 'Perfil VPN';

  @override
  String get vpnPsk => 'Chave pré-compartilhada';

  @override
  String get vpnPublicKey => 'Chave pública';

  @override
  String get vpnPublicKeyHint => 'Digite esta no seu roteador.';

  @override
  String get vpnQrPrompt => 'Aponte a câmera para o código QR da conexão WireGuard';

  @override
  String get vpnRemoteAccess => 'Acesso remoto';

  @override
  String get vpnRemoteNone => 'Não configurado';

  @override
  String get vpnRemovePeer => 'Remover peer';

  @override
  String get vpnRemovePsk => 'Remover a chave salva';

  @override
  String get vpnReplaceBody =>
      'O Android permite uma VPN por vez. Se você conectar agora, a VPN do outro app termina para todos os apps.';

  @override
  String get vpnReplaceDo => 'Desconectar e conectar';

  @override
  String get vpnReplaceTitle => 'Desconectar a outra VPN?';

  @override
  String get vpnSaveTest => 'Salvar e testar';

  @override
  String get vpnSaved => 'Perfil VPN salvo';

  @override
  String vpnServerUses(String name) {
    return 'Usa atualmente $name';
  }

  @override
  String get vpnSetUp => 'Configurar acesso remoto';

  @override
  String get vpnShareKeyNote =>
      'Guarde bem o arquivo ou o código QR: ele contém a chave da sua rede. Não o use em outro aparelho.';

  @override
  String get vpnStBlocked => 'Limitado por outra VPN';

  @override
  String get vpnStDirect => 'Conectado diretamente';

  @override
  String get vpnStLocal => 'Conectado localmente';

  @override
  String get vpnStOff => 'Não conectado';

  @override
  String get vpnStOther => 'Conectado pela VPN existente';

  @override
  String get vpnStReady => 'Pronta';

  @override
  String get vpnStStarting => 'Conectando a VPN';

  @override
  String get vpnStTunnel => 'VPN conectada';

  @override
  String get vpnStUnreachable => 'Inacessível';

  @override
  String vpnStrayDns(String address) {
    return 'O servidor DNS $address não está nas redes desta VPN. Nomes podem não ser encontrados.';
  }

  @override
  String get vpnSubtitle => 'Acesse sua rede doméstica de qualquer lugar';

  @override
  String vpnSwitches(String name) {
    return 'Muda para $name';
  }

  @override
  String get vpnTest => 'Testar conexão';

  @override
  String get vpnTestAtHome =>
      'Em casa este teste pode falhar mesmo estando tudo certo: alguns roteadores não respondem de dentro. Desligue o Wi-Fi e teste com dados móveis.';

  @override
  String get vpnTestOk => 'Funciona';

  @override
  String vpnTestOkHint(String name) {
    return '$name foi acessado pela VPN e identificado pelo certificado.';
  }

  @override
  String get vpnTesting => 'Testando a conexão…';

  @override
  String get vpnThisDevice => 'Este aparelho';

  @override
  String get vpnTitle => 'Acesso remoto e VPN';

  @override
  String get vpnTraffic => 'Recebido / enviado';

  @override
  String get vpnUnsupported => 'A VPN integrada está disponível apenas no Android.';

  @override
  String get vpnUpHint =>
      'Todas as conexões do app passam pela VPN até você desconectar ou deixar o app por mais tempo.';

  @override
  String vpnViaProfile(String name) {
    return 'Conectar por $name';
  }

  @override
  String get vpnWay => 'Caminho até o servidor';

  @override
  String get vpnWayDirect => 'Direto';

  @override
  String get vpnWayHint => 'Fora de casa, o servidor é acessado por um perfil VPN.';

  @override
  String get vpnWgSettings => 'Configurações do WireGuard';

  @override
  String wearout(String value) {
    return 'Desgaste $value';
  }

  @override
  String get welcomeAlone => 'Começar sem o Proxmox';

  @override
  String get welcomeAloneHint => 'Você pode adicionar o Proxmox VE depois.';

  @override
  String get welcomeFeature1 =>
      'Veja a carga, as instâncias e os backups de relance – inicie, pare ou abra um console com um toque.';

  @override
  String get welcomeFeature1Title => 'Seu homelab no bolso';

  @override
  String get welcomeFeature2 =>
      'Conexão HTTPS direta com fixação de certificado. Os segredos ficam no armazenamento seguro do seu dispositivo.';

  @override
  String get welcomeFeature2Title => 'Seguro desde a base';

  @override
  String get welcomeFeature3 => 'Gratuito e de código aberto. Sem conta, sem nuvem, sem telemetria, sem anúncios.';

  @override
  String get welcomeFeature3Title => 'Gratuito e privado';

  @override
  String get welcomeFiles =>
      'Servidores, NAS, Nextcloud e pastas deste celular em um só lugar: edite, copie e mantenha sincronizado.';

  @override
  String get welcomeFilesTitle => 'Todos os seus arquivos';

  @override
  String get welcomeProxmox => 'Conectar o Proxmox VE';

  @override
  String get welcomeSubtitle => 'Proxmox VE, arquivos e terminal para o seu servidor doméstico. Código aberto.';

  @override
  String get welcomeTitle => 'Boas-vindas ao GATGET Node';

  @override
  String get win11NeedsUefi => 'O Windows 11 precisa de UEFI e de um TPM; ambos são adicionados automaticamente.';

  @override
  String get windowsHint =>
      'O Windows precisa de drivers VirtIO para os dispositivos de disco e de rede usados por padrão. Já os padrões do Proxmox para Windows usam dispositivos emulados.';

  @override
  String get withRam => 'com RAM';

  @override
  String get yes => 'Sim';

  @override
  String yesterdayAt(String time) {
    return 'Ontem, $time';
  }

  @override
  String get zfsPool => 'Pool ZFS';
}
