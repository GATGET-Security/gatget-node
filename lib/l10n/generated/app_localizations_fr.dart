// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get aboutTagline => 'Client Proxmox VE gratuit et open source';

  @override
  String get accChange => 'Modifier';

  @override
  String get accConsole => 'Le faire vous-même dans la console Proxmox';

  @override
  String get accConsoleHint =>
      'Alternative guidée : la mise à niveau de Proxmox y démarre et vous répondez à ses questions. L’app ne suit pas le résultat.';

  @override
  String accFirstTime(String node) {
    return 'La première fois, l’app demande l’accès au nœud $node. Il vaut pour tous ses conteneurs.';
  }

  @override
  String get accMatches => 'semble correspondre';

  @override
  String get accNewSsh => 'Nouvelle connexion SSH';

  @override
  String get accNewSshHint => 'L’adresse et le nom sont déjà remplis';

  @override
  String get accNoShell =>
      'Vous êtes connecté en tant que root, mais la console Proxmox de ce nœud n’a pas ouvert de shell utilisable. Réessayez dans quelques minutes ou utilisez SSH.';

  @override
  String get accNodeHint =>
      'Pour installer des mises à jour, l’app a besoin une fois des droits root sur ce nœud. Cela couvre aussi tous ses conteneurs.';

  @override
  String accNodeRow(String node) {
    return 'Configurer l’accès à $node';
  }

  @override
  String accNodeRowHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Une fois, pour $count conteneurs',
      one: 'Une fois, pour 1 conteneur',
    );
    return '$_temp0';
  }

  @override
  String get accOrSsh => 'Ou durablement via SSH';

  @override
  String accOtherHosts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count autres hôtes SSH',
      one: '1 autre hôte SSH',
    );
    return '$_temp0';
  }

  @override
  String get accRootHint =>
      'Envoyé uniquement à votre serveur Proxmox et non enregistré. Valable jusqu’à la fin de la session ; SSH n’est pas nécessaire.';

  @override
  String get accRootPassword => 'Mot de passe de root@pam';

  @override
  String get accSetUp => 'Configurer l’accès';

  @override
  String accTitle(String name) {
    return 'Accès à $name';
  }

  @override
  String get accVia => 'Accès';

  @override
  String get accViaAgent => 'Agent invité QEMU';

  @override
  String get accViaApi => 'API Proxmox (liste des mises à jour uniquement)';

  @override
  String accViaHost(String name, String address) {
    return 'SSH : $name ($address)';
  }

  @override
  String get accViaRoot => 'Session root de Proxmox, sans SSH';

  @override
  String get accViaSsh => 'SSH';

  @override
  String get accVmHint =>
      'Choisissez la connexion SSH vers cette VM. Avant de l’utiliser, l’app compare ses adresses réseau (MAC) à la configuration de la VM.';

  @override
  String get accessHint => 'Définissez un mot de passe root, une clé SSH ou les deux.';

  @override
  String actionDone(String action, String name) {
    return '$name : action « $action » terminée';
  }

  @override
  String actionFailed(String action) {
    return 'Échec de l’action « $action »';
  }

  @override
  String get actionReboot => 'Redémarrer';

  @override
  String get actionResume => 'Reprendre';

  @override
  String get actionShutdown => 'Arrêter';

  @override
  String get actionStart => 'Démarrer';

  @override
  String get actionStop => 'Arrêter de force';

  @override
  String get actionStopHint => 'Comme débrancher la prise – les données non enregistrées peuvent être perdues.';

  @override
  String get actionSuspend => 'Mettre en pause';

  @override
  String get actions => 'Actions';

  @override
  String activeServer(String name) {
    return 'Actif : $name';
  }

  @override
  String get add => 'Ajouter';

  @override
  String get addCommandTitle => 'Enregistrer une commande';

  @override
  String get addDemoServer => 'Ajouter le serveur de démo';

  @override
  String get addDemoServerHint => 'Homelab simulé avec des données d’exemple';

  @override
  String get addFavorite => 'Ajouter aux favoris';

  @override
  String get addGib => 'Ajouter';

  @override
  String get addInterface => 'Ajouter une interface';

  @override
  String get addServer => 'Ajouter un serveur';

  @override
  String get addServerIntro =>
      'Connectez-vous directement à votre serveur Proxmox VE. Pas de cloud, pas de compte – vos données restent entre cet appareil et votre serveur.';

  @override
  String get addressHelper => 'Adresse IP ou nom d’hôte, avec port facultatif (8006 par défaut)';

  @override
  String get addressInsecure => 'Le HTTP non chiffré n’est pas pris en charge. Proxmox utilise toujours HTTPS.';

  @override
  String get addressInvalid => 'Adresse invalide';

  @override
  String get addressLabel => 'Adresse du serveur';

  @override
  String get addressRequired => 'Veuillez saisir l’adresse du serveur';

  @override
  String get addresses => 'Adresses IP';

  @override
  String get addressesNoAgent =>
      'Aucune adresse signalée. Installez et activez l’agent invité QEMU pour voir les adresses de la VM.';

  @override
  String get addressesNone => 'Aucune adresse IP signalée';

  @override
  String get addressesStopped => 'Démarrez l’instance pour voir ses adresses';

  @override
  String alertBackupFailed(String name) {
    return 'Échec de la sauvegarde de $name';
  }

  @override
  String alertBackupJobFailed(String node) {
    return 'Échec du job de sauvegarde sur $node';
  }

  @override
  String alertBackupOverdue(String name) {
    return 'Sauvegarde de $name en retard';
  }

  @override
  String get alertConnection => 'Serveur injoignable';

  @override
  String alertDiskFailed(String disk) {
    return '$disk : échec du contrôle SMART';
  }

  @override
  String alertDiskTemperature(String disk) {
    return '$disk : température élevée';
  }

  @override
  String alertDiskWear(String disk, int used) {
    return '$disk : $used % de la durée de vie nominale consommés';
  }

  @override
  String alertNodeOffline(String node) {
    return 'Le nœud $node est hors ligne';
  }

  @override
  String get alertNodeOfflineHint => 'Ses instances sont injoignables via ce cluster';

  @override
  String alertStorageFull(String storage, String percent) {
    return '$storage est plein à $percent';
  }

  @override
  String alertZfs(String pool, String health) {
    return 'Pool ZFS $pool : $health';
  }

  @override
  String get alertsCollapse => 'Masquer les alertes';

  @override
  String alertsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count remarques', one: '$count remarque');
    return '$_temp0';
  }

  @override
  String alertsCritical(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count alertes', one: '$count alerte');
    return '$_temp0';
  }

  @override
  String get alertsExpand => 'Afficher les alertes';

  @override
  String alertsSummaryCritical(int count) {
    return '$count de niveau critique';
  }

  @override
  String alertsSummaryInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count remarques', one: '$count remarque');
    return '$_temp0';
  }

  @override
  String alertsSummaryWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count avertissements',
      one: '$count avertissement',
    );
    return '$_temp0';
  }

  @override
  String allocated(String size) {
    return '$size alloués';
  }

  @override
  String get alreadyDownloaded => 'Déjà sur ce stockage';

  @override
  String andMore(int count) {
    return '… et $count de plus';
  }

  @override
  String get appLockHint => 'Empreinte, visage ou code de l’appareil à l’ouverture de l’app';

  @override
  String get appLockTitle => 'Verrouiller l’app';

  @override
  String get appLockUnsupported => 'Aucun verrouillage d’écran n’est configuré sur cet appareil.';

  @override
  String get architecture => 'Architecture';

  @override
  String archiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archives',
      one: '$count archive',
      zero: 'aucune archive',
    );
    return '$_temp0';
  }

  @override
  String get archiveDelete => 'Supprimer l’archive';

  @override
  String get archiveDeleteBody =>
      'L’archive sera supprimée définitivement. Elle ne pourra plus être restaurée ensuite.';

  @override
  String get archiveDeleteHint => 'Supprime définitivement cette archive.';

  @override
  String get archiveDeleteProtected =>
      'Les archives protégées ne peuvent pas être supprimées. Retirez d’abord la protection.';

  @override
  String archiveDeleteTitle(String name) {
    return 'Supprimer la sauvegarde de $name ?';
  }

  @override
  String get archiveDeleted => 'Archive supprimée';

  @override
  String get archiveEncrypted => 'chiffrée';

  @override
  String get archiveProtect => 'Protéger';

  @override
  String get archiveProtectHint => 'Jamais supprimée par les règles de rétention ni par un nettoyage.';

  @override
  String get archiveProtected => 'Protégée';

  @override
  String get archiveProtectedDone => 'Archive protégée';

  @override
  String get archiveUnprotect => 'Retirer la protection';

  @override
  String get archiveUnprotectBody =>
      'Sans protection, la prochaine sauvegarde ou un nettoyage peut supprimer cette archive selon les règles de rétention.';

  @override
  String get archiveUnprotectHint => 'Les règles de rétention pourront ensuite la supprimer.';

  @override
  String get archiveUnprotectedDone => 'Protection retirée';

  @override
  String archivesSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count archives', one: '$count archive');
    return '$_temp0 · $size';
  }

  @override
  String get authApiToken => 'Jeton d’API';

  @override
  String get authMethodLabel => 'S’identifier avec';

  @override
  String get authPassword => 'Mot de passe';

  @override
  String get back => 'Retour';

  @override
  String backupAllExcept(String ids) {
    return 'Toutes sauf $ids';
  }

  @override
  String get backupAllGuests => 'Toutes les instances';

  @override
  String get backupAllNodes => 'Tous les nœuds';

  @override
  String get backupComment => 'Commentaire';

  @override
  String get backupCoverageUnknown => 'affectation aux jobs inconnue';

  @override
  String backupDone(String name) {
    return 'Sauvegarde de $name terminée';
  }

  @override
  String get backupExcludeHint => 'Exclure (facultatif) :';

  @override
  String get backupHealthFailed => 'Échec';

  @override
  String get backupHealthNoArchive => 'Aucune archive';

  @override
  String get backupHealthNotCovered => 'Aucun job';

  @override
  String get backupHealthOk => 'À jour';

  @override
  String get backupHealthOverdue => 'En retard';

  @override
  String get backupHint => 'Mode instantané avec compression zstd. L’instance reste en marche.';

  @override
  String get backupIncludeHint => 'Sauvegarder ces instances :';

  @override
  String get backupIncompleteNote =>
      'Certaines données de sauvegarde n’ont pas pu être lues (permissions manquantes ou stockage indisponible). Ces éléments sont indiqués comme inconnus – et non comme manquants.';

  @override
  String backupJobDisable(String id) {
    return 'Désactiver $id';
  }

  @override
  String get backupJobDisabled => 'désactivé';

  @override
  String backupJobDisabledDone(String id) {
    return '$id désactivé';
  }

  @override
  String get backupJobEdit => 'Modifier le job';

  @override
  String backupJobEnable(String id) {
    return 'Activer $id';
  }

  @override
  String backupJobEnabled(String id) {
    return '$id activé';
  }

  @override
  String get backupJobNew => 'Nouveau job';

  @override
  String get backupJobOptions => 'Options';

  @override
  String get backupJobSaved => 'Job de sauvegarde enregistré';

  @override
  String backupJobStartedOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sauvegarde lancée sur $count nœuds',
      one: 'Sauvegarde lancée sur $count nœud',
    );
    return '$_temp0 – suivez-la dans la liste des tâches.';
  }

  @override
  String get backupJobs => 'Jobs de sauvegarde';

  @override
  String get backupJobsUnreadable =>
      'Impossible de lire les jobs de sauvegarde. Cette lecture nécessite Sys.Audit sur /.';

  @override
  String get backupLastRun => 'Dernière exécution';

  @override
  String backupLastTaskFailed(String when) {
    return 'échec de la sauvegarde : $when';
  }

  @override
  String backupLatestArchive(String when, String storage) {
    return 'Dernière : $when sur $storage';
  }

  @override
  String get backupModeSnapshot => 'Instantané';

  @override
  String get backupModeStop => 'Arrêt';

  @override
  String get backupModeSuspend => 'Suspension';

  @override
  String get backupNextRun => 'Prochaine exécution';

  @override
  String backupNextRuns(String times) {
    return 'Prochaines : $times';
  }

  @override
  String get backupNoArchiveFound => 'Aucune archive trouvée';

  @override
  String get backupNoJobs =>
      'Aucun job de sauvegarde pour l’instant. Sans job, Proxmox ne sauvegarde rien automatiquement.';

  @override
  String get backupNoProblems => 'Aucun problème de sauvegarde trouvé.';

  @override
  String get backupNoStorage => 'Aucun stockage de sauvegarde n’est disponible sur ce nœud.';

  @override
  String get backupNoTargets => 'Aucun stockage trouvé pour les sauvegardes.';

  @override
  String backupOnNode(String node) {
    return 'uniquement sur $node';
  }

  @override
  String get backupPickAtLeastOne => 'Choisissez au moins une instance.';

  @override
  String get backupPickGuest => 'Quelle instance sauvegarder ?';

  @override
  String backupPool(String pool) {
    return 'Pool $pool';
  }

  @override
  String get backupPoolName => 'Nom du pool';

  @override
  String get backupProblemsOnly => 'Problèmes';

  @override
  String get backupRecentRuns => 'Tâches de sauvegarde récentes';

  @override
  String backupRunNodes(String nodes) {
    return 'Nœuds : $nodes';
  }

  @override
  String get backupRunNow => 'Exécuter maintenant';

  @override
  String get backupRunNowBody =>
      'Lance le job une seule fois avec ses réglages enregistrés. La planification reste inchangée.';

  @override
  String backupRunNowTitle(String name) {
    return 'Exécuter « $name » maintenant ?';
  }

  @override
  String get backupScheduleCustom => 'Planification (format Proxmox)';

  @override
  String get backupScheduleHelp => 'par ex. 03:00 · mon..fri 22:30 · sat,sun 04:00';

  @override
  String get backupScheduleLabel => 'Planification';

  @override
  String get backupSchedulePreviewUnavailable =>
      'Pas d’aperçu pour cette planification – Proxmox la vérifie à l’enregistrement.';

  @override
  String backupScheduleZone(String zone) {
    return 'Proxmox l’exécute dans le fuseau horaire du serveur ($zone) ; les horaires ci-dessus sont affichés à l’heure de votre appareil.';
  }

  @override
  String get backupSelectAll => 'Toutes';

  @override
  String get backupSelectInclude => 'Sélection';

  @override
  String get backupSelectPool => 'Pool';

  @override
  String get backupSelection => 'Instances';

  @override
  String get backupStatusExplained =>
      '« À jour » signifie qu’une archive récente existe. Seules les archives vérifiées par Proxmox Backup Server sont confirmées comme restaurables. Un échec n’est attribué à une instance que si la tâche ne concerne qu’elle.';

  @override
  String get backupTabArchives => 'Archives';

  @override
  String get backupTabGuests => 'Instances';

  @override
  String get backupTabJobs => 'Jobs';

  @override
  String get backupTarget => 'Stockage cible';

  @override
  String get backupTargets => 'Destinations de sauvegarde';

  @override
  String get backupTimezone => 'Fuseau horaire';

  @override
  String backupTitle(String name) {
    return 'Sauvegarder $name';
  }

  @override
  String get backups => 'Sauvegardes';

  @override
  String balloonAboveMemory(int balloon) {
    return 'La mémoire minimale (ballooning, $balloon MiB) est supérieure à la nouvelle taille de mémoire. Réduisez-la d’abord dans l’interface web.';
  }

  @override
  String get bootCdFirst => 'CD/ISO d’abord';

  @override
  String get bootCdFirstHint => 'Démarre toujours sur l’ISO ; à modifier après l’installation';

  @override
  String get bootDiskFirst => 'Disque d’abord';

  @override
  String get bootDiskFirstHint => 'Ne lance l’installateur que tant que le disque est vide';

  @override
  String get bootOrder => 'Ordre de démarrage';

  @override
  String bridge(String bridge) {
    return 'Pont $bridge';
  }

  @override
  String get bridgeLabel => 'Pont (bridge)';

  @override
  String get browserVpnAnyway => 'Ouvrir quand même le navigateur';

  @override
  String get browserVpnBody =>
      'Le VPN est réservé à GATGET Node. Le navigateur ne joint le serveur qu’à la maison ou par un autre VPN. La console de l’appli fonctionne aussi ici.';

  @override
  String get browserVpnConsole => 'Ouvrir la console dans l’appli';

  @override
  String get browserVpnTitle => 'Le navigateur ne peut pas utiliser ce VPN';

  @override
  String get cancel => 'Annuler';

  @override
  String certChangedBody(String host) {
    return 'Le certificat de $host diffère de celui que vous aviez approuvé. Cela arrive après un renouvellement de certificat – ou lors d’une attaque. Ne continuez que si vous avez vous-même changé le certificat.';
  }

  @override
  String get certChangedTitle => 'Certificat modifié';

  @override
  String get certCompareHint =>
      'Comparez l’empreinte avec celle de l’interface web Proxmox : Nœud → Système → Certificats.';

  @override
  String get certExpired => 'Expiré';

  @override
  String get certFingerprint => 'Empreinte SHA-256';

  @override
  String get certIssuer => 'Émetteur';

  @override
  String get certReviewAction => 'Examiner le certificat';

  @override
  String certReviewBody(String host) {
    return '$host utilise un certificat qui n’est pas signé par une autorité connue. C’est normal pour Proxmox, qui crée un certificat auto-signé lors de l’installation.';
  }

  @override
  String get certReviewTitle => 'Approuver ce certificat ?';

  @override
  String get certSelfSigned => 'Auto-signé';

  @override
  String get certSubject => 'Délivré à';

  @override
  String get certTrust => 'Approuver et se connecter';

  @override
  String get certTrustNew => 'Approuver le nouveau certificat';

  @override
  String get certType => 'Type';

  @override
  String certUnconfirmedBody(String host) {
    return '$host est déjà enregistré, mais ce certificat n’a jamais été confirmé et aucune autorité connue ne l’a signé. Si le serveur avait jusqu’ici un certificat de confiance, quelqu’un intercepte peut-être la connexion. Comparez l’empreinte avant de continuer.';
  }

  @override
  String get certValidUntil => 'Valable jusqu’au';

  @override
  String get certificatePinned => 'Épinglé – seul ce certificat précis est accepté :';

  @override
  String get certificateSystemTrusted =>
      'Utilise un certificat approuvé par le système (par ex. Let’s Encrypt). Rien n’est épinglé.';

  @override
  String get certificatesEmpty => 'Aucun serveur ajouté pour l’instant';

  @override
  String get certificatesIntro =>
      'Les certificats auto-signés sont approuvés à la première connexion, puis épinglés. Si un serveur présente ensuite un autre certificat, GATGET Node refuse la connexion et vous demande quoi faire.';

  @override
  String get certificatesSubtitle => 'Certificats de serveur approuvés';

  @override
  String get certificatesTitle => 'Certificats';

  @override
  String get checksum => 'Somme de contrôle';

  @override
  String get checksumHint =>
      'Proxmox vérifie le fichier après le téléchargement et le supprime si la somme de contrôle ne correspond pas.';

  @override
  String get checksumOptional => 'Somme de contrôle (recommandée)';

  @override
  String get chooseTemplate => 'Choisissez un modèle';

  @override
  String get clear => 'Effacer';

  @override
  String get clearFilters => 'Effacer les filtres';

  @override
  String get clone => 'Cloner';

  @override
  String cloneDone(String name, int vmid) {
    return 'Clone créé : $name ($vmid)';
  }

  @override
  String get cloneHint => 'Créer une copie complète';

  @override
  String get cloneMode => 'Type de clone';

  @override
  String cloneOf(String name) {
    return 'Cloner $name';
  }

  @override
  String get cloneRunningHint =>
      'L’instance est en marche. Un conteneur en marche ne peut être cloné que si son stockage prend en charge les instantanés.';

  @override
  String get cloneTemplateHint => 'Créer une instance à partir de ce modèle';

  @override
  String cloneTitle(String name, int vmid) {
    return 'Cloner $name vers $vmid';
  }

  @override
  String get close => 'Fermer';

  @override
  String get commandInserted => 'Commande insérée. Appuyez sur Entrée pour l’exécuter.';

  @override
  String get commandLabel => 'Libellé';

  @override
  String get commandNoSecrets =>
      'Une seule ligne. N’enregistrez ici ni mots de passe ni jetons ; les commandes enregistrées ne sont pas chiffrées.';

  @override
  String get commandText => 'Commande';

  @override
  String get configSaved => 'Configuration enregistrée';

  @override
  String get configSavedRunning =>
      'Configuration enregistrée. Certaines modifications peuvent ne s’appliquer qu’après un redémarrage.';

  @override
  String get configuration => 'Configuration';

  @override
  String get configurationHint => 'CPU, mémoire, disques, réseau';

  @override
  String get confirm => 'Confirmer';

  @override
  String confirmActionTitle(String action, String name) {
    return '$action $name ?';
  }

  @override
  String get confirmShutdownBody =>
      'Une demande d’arrêt propre sera envoyée au système invité. Ses services seront indisponibles.';

  @override
  String get confirmStopBody =>
      'L’instance sera éteinte immédiatement, comme si l’on débranchait la prise. Les données non enregistrées peuvent être perdues.';

  @override
  String get confirmSuspendBody =>
      'La VM sera mise en pause et conservera le contenu de sa mémoire. Ses services seront indisponibles jusqu’à la reprise.';

  @override
  String confirmTarget(String server, String node) {
    return 'Serveur : $server · Nœud : $node';
  }

  @override
  String get connect => 'Se connecter';

  @override
  String get console => 'Console';

  @override
  String containerCreated(String name) {
    return 'Conteneur $name créé';
  }

  @override
  String get containerTemplate => 'Modèle CT';

  @override
  String get copied => 'Copié';

  @override
  String copiedValue(String value) {
    return 'Copié : $value';
  }

  @override
  String get copy => 'Copier';

  @override
  String get cores => 'Cœurs CPU';

  @override
  String coresCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count cœurs', one: '$count cœur');
    return '$_temp0';
  }

  @override
  String get cpu => 'CPU';

  @override
  String get cpuAndMemory => 'CPU et mémoire';

  @override
  String get cpuLastHour => 'CPU · dernière heure';

  @override
  String get create => 'Créer';

  @override
  String get createBackup => 'Sauvegarder maintenant';

  @override
  String createContainerTitle(int vmid, String name) {
    return 'Créer le CT $vmid ($name)';
  }

  @override
  String get createInstance => 'Créer';

  @override
  String get createTaskHint =>
      'Proxmox exécute la création sous forme de tâche. Vous pouvez suivre sa progression et son journal ; rien n’est annoncé comme terminé avant la confirmation de Proxmox.';

  @override
  String createVmTitle(int vmid, String name) {
    return 'Créer la VM $vmid ($name)';
  }

  @override
  String get created => 'Création';

  @override
  String get credentialsIdentityChanged =>
      'L’adresse, le port, l’utilisateur ou la méthode d’authentification a changé : saisissez de nouveau les identifiants. Les identifiants enregistrés ne sont utilisés que pour la cible pour laquelle ils ont été saisis.';

  @override
  String get ctAccessBody =>
      'Avec la connexion SSH à un hôte Proxmox, vous gérez les fichiers de ses conteneurs sans configurer SSH dans chacun d’eux. En lecture et en écriture.';

  @override
  String get ctAccessSafe =>
      'Rien n’est installé ni modifié dans les conteneurs, et aucun port n’est ouvert. L’app reste dans le conteneur que vous avez ouvert.';

  @override
  String get ctAccessTitle => 'Fichiers des conteneurs via Proxmox';

  @override
  String get ctConsole => 'Console du conteneur';

  @override
  String get ctErrChanged => 'C’est un autre conteneur';

  @override
  String get ctErrChangedHint =>
      'Celui qui porte ce numéro ne ressemble pas à celui que vous aviez ouvert. Rien n’a été ouvert.';

  @override
  String get ctErrFailed => 'Impossible d’ouvrir le conteneur';

  @override
  String get ctErrFailedHint =>
      'L’hôte n’indique pas la raison. Réessayez ; la console du conteneur en dira peut-être plus.';

  @override
  String get ctErrNoServer => 'L’accès aux fichiers manque dans le conteneur';

  @override
  String get ctErrNoServerHint =>
      'Le programme nécessaire (sftp-server) n’y est pas installé. Il fait partie d’OpenSSH, par exemple dans le paquet openssh-sftp-server de Debian, Ubuntu et Alpine. Aucun service SSH n’a besoin de tourner. L’app n’installe rien d’elle-même.';

  @override
  String get ctErrNotHere => 'Le conteneur n’est pas sur cet hôte';

  @override
  String get ctErrNotHereHint => 'Il a peut-être été déplacé vers un autre nœud ou supprimé. Rien n’a été ouvert.';

  @override
  String get ctErrStopped => 'Le conteneur n’est pas en marche';

  @override
  String get ctGone => 'Ce conteneur ne figure plus sur le serveur.';

  @override
  String get ctLookAgain => 'Chercher à nouveau';

  @override
  String get ctNoConfig => 'Impossible de vérifier le conteneur';

  @override
  String get ctNoMarks =>
      'Rien ne distingue ce conteneur des autres. Il n’est pas ouvert, pour que rien ne se passe dans le mauvais.';

  @override
  String ctNoNodeBody(String node, String name) {
    return 'Pour ouvrir les fichiers de $name via Proxmox, l’app a besoin d’une connexion SSH à son hôte $node.';
  }

  @override
  String ctNoNodeTitle(String node) {
    return 'SSH vers $node manquant';
  }

  @override
  String get ctOff => 'Désactivé';

  @override
  String get ctOffHint =>
      'Désactivé, les conteneurs ne s’ouvrent plus que par leurs propres connexions SSH. Rien ne change dans les conteneurs.';

  @override
  String ctOffer(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count conteneurs pourraient s’ouvrir via Proxmox',
      one: '1 conteneur pourrait s’ouvrir via Proxmox',
    );
    return '$_temp0';
  }

  @override
  String get ctOn => 'Activé';

  @override
  String get ctOpenVia => 'Ouvrir les fichiers via Proxmox';

  @override
  String get ctOwnSsh => 'Utiliser son propre SSH';

  @override
  String ctReplaced(int vmid) {
    return 'CT $vmid est un autre conteneur que la dernière fois. Son historique et ses favoris repartent de zéro.';
  }

  @override
  String get ctRiskBackup =>
      'La corbeille et les versions précédentes aident pour bien des erreurs, mais ne remplacent pas une sauvegarde.';

  @override
  String get ctRiskLoss => 'Ce que vous supprimez ou remplacez peut être perdu définitivement.';

  @override
  String get ctRiskOutage =>
      'De mauvaises modifications peuvent casser des services ou empêcher un conteneur de démarrer.';

  @override
  String get ctRiskRoot =>
      'Vous travaillez en tant que root : le conteneur ne vous empêche de rien, même pour les fichiers système.';

  @override
  String get ctRiskTitle => 'Ce qu’il faut savoir';

  @override
  String get ctStoppedBody =>
      'Les fichiers d’un conteneur ne s’ouvrent que lorsqu’il est en marche. L’app ne le démarre pas d’elle-même.';

  @override
  String ctStoppedTitle(String name) {
    return '$name est arrêté';
  }

  @override
  String get ctToContainer => 'Aller au conteneur';

  @override
  String get ctTurnOff => 'Désactiver';

  @override
  String get ctTurnOn => 'Activer';

  @override
  String get ctUnderstood => 'J’ai compris et je suis responsable de mes modifications';

  @override
  String get ctVia => 'Via Proxmox';

  @override
  String ctViaHint(String node) {
    return 'Par la connexion SSH à $node, sans se connecter au conteneur';
  }

  @override
  String get ctWeakBody =>
      'Il n’a pas de carte réseau permettant à l’app de le reconnaître. Si un autre conteneur reçoit son numéro plus tard, l’app pourrait ne pas le remarquer.';

  @override
  String ctWeakTitle(String name) {
    return 'Est-ce le bon conteneur : $name ?';
  }

  @override
  String ctWhere(int vmid, String node) {
    return 'CT $vmid sur $node';
  }

  @override
  String get dashAllHidden => 'Toutes les cartes sont masquées.';

  @override
  String get dashCustomize => 'Personnaliser l’aperçu';

  @override
  String get dashCustomizeHint =>
      'Faites glisser les cartes dans l’ordre voulu et masquez ce dont vous n’avez pas besoin. Dans l’aperçu même, maintenez une carte appuyée pour la déplacer. Les problèmes restent toujours en haut.';

  @override
  String get dashReset => 'Rétablir la disposition par défaut';

  @override
  String dashShowCard(String card) {
    return 'Afficher $card';
  }

  @override
  String dataAsOf(String time) {
    return 'dernières données : $time';
  }

  @override
  String dateAt(String date, String time) {
    return '$date, $time';
  }

  @override
  String get decrease => 'Diminuer';

  @override
  String get delete => 'Supprimer';

  @override
  String get deleteCommandTitle => 'Supprimer cette commande ?';

  @override
  String get deleteGuest => 'Supprimer';

  @override
  String get deleteGuestBackupsKept => 'Les sauvegardes existantes seront conservées.';

  @override
  String get deleteGuestBody => 'Cette action est irréversible.';

  @override
  String get deleteGuestDisks =>
      'Tous les disques de cette instance seront supprimés, y compris ceux qui ne sont pas référencés.';

  @override
  String get deleteGuestHint => 'Supprime l’instance et ses disques';

  @override
  String get deleteGuestJobs => 'Elle sera retirée des jobs de sauvegarde, de la réplication et de la HA.';

  @override
  String deleteGuestTitle(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String get deleteNeedsStop => 'Seules les instances à l’arrêt peuvent être supprimées. Arrêtez-la d’abord.';

  @override
  String get deleteNeedsStopShort => 'Arrêtez d’abord l’instance';

  @override
  String get deletePermanently => 'Supprimer définitivement';

  @override
  String get deleteServerBody =>
      'La connexion et ses identifiants enregistrés seront supprimés de cet appareil. Rien ne change sur le serveur.';

  @override
  String deleteServerTitle(String name) {
    return 'Retirer $name ?';
  }

  @override
  String get deleteSnapshot => 'Supprimer l’instantané';

  @override
  String get deleteSnapshotBody => 'Vous ne pourrez plus revenir à cet état.';

  @override
  String get deleteSnapshotHint => 'L’état actuel n’est pas affecté';

  @override
  String deleteSnapshotTitle(String snapshot) {
    return 'Supprimer l’instantané $snapshot ?';
  }

  @override
  String get demoBadge => 'Démo';

  @override
  String get demoServerSubtitle => 'Démo · homelab simulé';

  @override
  String get descriptionOptional => 'Description (facultative)';

  @override
  String get dgAgain => 'Vérifier à nouveau';

  @override
  String get dgAllGood => 'Tout fonctionne : la connexion, l’authentification et l’accès aux fichiers.';

  @override
  String get dgCancelled => 'Non connecté';

  @override
  String get dgCancelledHint => 'Sans le mot de passe, la vérification s’arrête ici. Jusque-là, tout fonctionne.';

  @override
  String get dgDisabled => 'Le service SSH est désactivé : il ne tourne pas et ne démarre pas avec le système.';

  @override
  String get dgFailed => 'Échec';

  @override
  String get dgInside => 'Regarder dans le système';

  @override
  String get dgInsideFailed => 'Impossible de regarder à l’intérieur.';

  @override
  String get dgInsideNoChange => 'L’app a seulement regardé et n’a rien modifié.';

  @override
  String get dgInsideNothing =>
      'SSH y tourne et rien dans ses réglages ne s’y oppose. Cela peut venir du réseau, d’un pare-feu ou des identifiants.';

  @override
  String dgInsideTitle(String name) {
    return 'Constaté dans $name';
  }

  @override
  String get dgInsideUnknown => 'Un serveur SSH est présent. Impossible de savoir s’il tourne.';

  @override
  String get dgNoKeys => 'Le serveur ne propose pas la connexion par clé';

  @override
  String get dgNoKeysHint =>
      'Il n’indique que d’autres moyens, par exemple un mot de passe. Certains serveurs demandent plusieurs étapes à la suite.';

  @override
  String get dgNoPasswords => 'Le serveur ne propose pas la connexion par mot de passe';

  @override
  String get dgNoPasswordsHint =>
      'Il n’indique que d’autres moyens, par exemple une clé privée. Certains serveurs demandent plusieurs étapes à la suite.';

  @override
  String get dgNoSftp => 'L’accès aux fichiers par SFTP n’est pas configuré dans le serveur SSH.';

  @override
  String get dgNotInstalled => 'Aucun serveur SSH n’est installé.';

  @override
  String get dgNotRunning => 'Le service SSH ne tourne pas.';

  @override
  String get dgOk => 'OK';

  @override
  String dgOtherAddress(String name) {
    return '$name a une autre adresse';
  }

  @override
  String dgOtherAddressHint(String saved, String found) {
    return 'Cette connexion mène à $saved, mais Proxmox indique $found pour ce système. L’adresse a peut-être changé. Après la modification, vous confirmez à nouveau la clé d’hôte.';
  }

  @override
  String dgOtherPort(String ports, int port) {
    return 'SSH y est réglé sur le port $ports. La connexion utilise le port $port.';
  }

  @override
  String get dgRefused => 'Le serveur refuse la connexion';

  @override
  String get dgRefusedKey => 'Il accepte les clés, mais pas celle-ci pour cet utilisateur.';

  @override
  String get dgRefusedPassword => 'Il accepte les mots de passe, mais pas ce nom d’utilisateur avec ce mot de passe.';

  @override
  String get dgRefusedRoot =>
      'Beaucoup de systèmes n’acceptent root qu’avec une clé. Le serveur ne dit pas si c’est le cas ici.';

  @override
  String get dgRootKeysOnly => 'root ne peut se connecter qu’avec une clé, pas avec un mot de passe.';

  @override
  String get dgRootNever => 'root ne peut pas se connecter par SSH.';

  @override
  String get dgStepFiles => 'Accès aux fichiers (SFTP)';

  @override
  String get dgStepGreeting => 'SSH répond';

  @override
  String get dgStepName => 'Adresse trouvée';

  @override
  String dgStepPort(int port) {
    return 'Port $port joignable';
  }

  @override
  String dgStepSignIn(String user) {
    return 'Connexion en tant que $user';
  }

  @override
  String get dgTitle => 'Vérifier la connexion SSH';

  @override
  String dgUseAddress(String address) {
    return 'Utiliser $address';
  }

  @override
  String get dgViaHint => 'Ne nécessite pas SSH dans le conteneur.';

  @override
  String get diagnosticsClear => 'Effacer le journal';

  @override
  String get diagnosticsClearConfirm => 'Supprimer toutes les entrées de diagnostic de cet appareil ?';

  @override
  String get diagnosticsCleared => 'Journal effacé';

  @override
  String get diagnosticsCopied => 'Rapport copié dans le presse-papiers';

  @override
  String get diagnosticsCopy => 'Copier le rapport';

  @override
  String get diagnosticsEmpty => 'Aucune entrée pour l’instant.';

  @override
  String diagnosticsErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erreurs',
      one: '$count erreur',
      zero: 'aucune erreur',
    );
    return '$_temp0';
  }

  @override
  String diagnosticsEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count entrées', one: '$count entrée');
    return '$_temp0';
  }

  @override
  String get diagnosticsIntro =>
      'L’app tient, sur cet appareil uniquement, un petit journal des événements de connexion, de réseau et de terminal ainsi que des erreurs. Rien n’est envoyé automatiquement : c’est vous qui décidez de partager ou non le rapport.';

  @override
  String get diagnosticsPreview => 'Dernières entrées';

  @override
  String get diagnosticsPrivacy =>
      'Nettoyé avant l’enregistrement : aucun mot de passe, jeton, adresse, nom de serveur, de nœud ou d’invité, et aucune entrée ou sortie de terminal.';

  @override
  String get diagnosticsReportSubject => 'Diagnostic GATGET Node';

  @override
  String get diagnosticsShare => 'Partager le rapport';

  @override
  String get diagnosticsSubtitle => 'Journal d’erreurs local pour les rapports de bug';

  @override
  String get diagnosticsTitle => 'Diagnostic';

  @override
  String get disabled => 'Désactivé';

  @override
  String get disk => 'Disque';

  @override
  String get diskCapacity => 'Capacité';

  @override
  String get diskDevice => 'Périphérique';

  @override
  String diskResized(String disk) {
    return '$disk agrandi';
  }

  @override
  String get diskSerial => 'Numéro de série';

  @override
  String get diskSize => 'Taille du disque (GiB)';

  @override
  String get diskTemperature => 'Température';

  @override
  String get diskUnknown => 'Inconnu';

  @override
  String get diskUsedAs => 'Utilisation';

  @override
  String get diskWear => 'Usure';

  @override
  String get disks => 'Disques';

  @override
  String get dkActionBusy => 'Une modification est déjà en cours sur ce système. Attendez qu’elle soit terminée.';

  @override
  String get dkActionFailed => 'Docker n’a pas pu le faire';

  @override
  String get dkActionUnknown => 'Pas de réponse';

  @override
  String get dkActionUnknownHint =>
      'On ignore si l’action a été effectuée. La liste affichera l’état actuel dès que le système répondra. Rien n’est renvoyé.';

  @override
  String dkActionsFor(String name) {
    return 'Actions pour $name';
  }

  @override
  String get dkAllCurrent => 'Les images sont à jour';

  @override
  String get dkAnonymous => 'Sans nom';

  @override
  String get dkAreaHint => 'Conteneurs et projets Compose';

  @override
  String get dkAreaNone => 'Aucun système avec Docker connu pour l’instant';

  @override
  String get dkAskAuth => 'Le registre exige une connexion, ou l’image n’y existe plus';

  @override
  String get dkAskLimit => 'Le registre limite les requêtes. Réessayez plus tard.';

  @override
  String get dkAskMissing => 'Le registre ne propose plus ce tag';

  @override
  String get dkAskNetwork => 'Le registre n’a pas répondu';

  @override
  String get dkAskSkipped => 'Non vérifié : cela aurait pris trop de temps. Vérifiez à nouveau.';

  @override
  String get dkAskTool => 'La vérification nécessite curl ou docker buildx sur le système';

  @override
  String get dkAsking => 'Interrogation des registres …';

  @override
  String get dkBlockAutoRemove =>
      'Ce conteneur se supprime lui-même à l’arrêt (--rm). Il ne peut pas être conservé pour revenir en arrière.';

  @override
  String get dkBlockCompose => 'Ce conteneur appartient à un projet Compose. Mettez à jour le projet.';

  @override
  String get dkBlockConfig => 'Docker Compose ne peut pas lire les fichiers de ce projet. Vérifiez-les sur le système.';

  @override
  String get dkBlockFilesDiffer =>
      'Les conteneurs de ce projet ont été démarrés avec des fichiers Compose différents. Démarrez-le une fois avec les mêmes fichiers.';

  @override
  String get dkBlockFilesMissing =>
      'Les fichiers Compose ne se trouvent pas là où le projet a été démarré. Un outil de gestion les conserve peut-être ; mettez alors le projet à jour dans cet outil.';

  @override
  String get dkBlockGone => 'Ce conteneur ou ce projet n’existe plus.';

  @override
  String get dkBlockKept =>
      'La version précédant la dernière mise à jour est encore conservée. Si tout fonctionne, supprimez-la d’abord.';

  @override
  String get dkBlockLeftover =>
      'Une modification précédente a été interrompue, par exemple par une coupure de courant, et a laissé un second conteneur : son nom se termine par .gatget-new ou .gatget-swap, ou commence par 12 caractères et _ (Compose). Examinez-le d’abord sur le système et supprimez-le.';

  @override
  String get dkBlockManaged => 'Un autre programme gère ce conteneur. Mettez-le à jour dans ce programme.';

  @override
  String get dkBlockName => 'L’app ne prend pas en charge le nom de ce conteneur ou service.';

  @override
  String get dkBlockNetwork =>
      'Ce conteneur partage son réseau ou ses processus avec d’autres. Le remplacer seul pourrait les couper.';

  @override
  String get dkBlockNoCompose => 'Docker Compose est absent de ce système ou trop ancien.';

  @override
  String get dkBlockNoCurl => 'Cela nécessite curl sur le système. L’app n’installe rien d’elle-même.';

  @override
  String get dkBlockNoPrevious => 'Il n’y a pas de version précédente à laquelle revenir.';

  @override
  String get dkBlockNothing => 'Tout est à jour.';

  @override
  String get dkBlockPreview =>
      'Compose ne peut pas dire à l’avance ce que cette mise à jour changerait. Mettez ce projet à jour directement sur le système.';

  @override
  String get dkBlockResources =>
      'Un réseau ou un volume de ce projet est défini autrement dans les fichiers Compose qu’au démarrage. Compose le supprimerait et le recréerait. Vérifiez-le d’abord sur le système.';

  @override
  String get dkBlockSameImage =>
      'Plusieurs services utilisent la même image, mais pas dans la même version. Revenir en arrière donnerait aussi une version plus ancienne aux autres.';

  @override
  String get dkBlockServiceGone =>
      'Un service en marche ne figure plus dans les fichiers Compose. Réglez cela d’abord sur le système.';

  @override
  String get dkBlockSideEffects =>
      'La mise à jour démarrerait ou remplacerait aussi des conteneurs qui ne tournent pas actuellement. Vérifiez d’abord ce projet sur le système.';

  @override
  String get dkBlockStopped =>
      'À l’arrêt. Démarrez d’abord, pour que l’app puisse voir si la nouvelle version fonctionne.';

  @override
  String get dkBlockUntrusted =>
      'L’app ne peut pas garantir l’origine des fichiers Compose de ce projet : un conteneur a pu les modifier. Elle ne les exécute pas.';

  @override
  String get dkBlockVolumes => 'Ce conteneur utilise un volume sans nom qui ne peut pas être repris en toute sécurité.';

  @override
  String get dkCheckUpdates => 'Rechercher des mises à jour d’images';

  @override
  String get dkContainerId => 'ID du conteneur';

  @override
  String get dkContainers => 'Conteneurs';

  @override
  String dkContainersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count conteneurs',
      one: '$count conteneur',
    );
    return '$_temp0';
  }

  @override
  String get dkCpuLimit => 'Limite CPU';

  @override
  String get dkDenied => 'Le compte utilisé ne peut pas accéder à Docker sur ce système. Il faut être root.';

  @override
  String get dkDown => 'Docker est installé, mais son service ne répond pas.';

  @override
  String get dkEmpty => 'Aucun conteneur';

  @override
  String dkExited(int code) {
    return 'Terminé avec l’erreur $code';
  }

  @override
  String get dkFailDaemon => 'Docker n’a pas répondu. Rien n’a été modifié.';

  @override
  String get dkFailPull => 'La nouvelle image n’a pas pu être téléchargée. Les conteneurs continuent sans changement.';

  @override
  String get dkFailRecreate =>
      'Docker n’a pas pu remplacer un conteneur. La sortie indique pourquoi. Vérifiez quels conteneurs tournent.';

  @override
  String get dkFailUndone => 'Le nouveau conteneur n’a pas démarré. Le précédent est de nouveau utilisé.';

  @override
  String get dkFailUnhealthy =>
      'Les conteneurs ont été remplacés, mais au moins un ne fonctionne pas correctement. Consultez ses journaux ou revenez à la version précédente.';

  @override
  String get dkFiles => 'Fichiers Compose';

  @override
  String get dkImageId => 'ID de l’image';

  @override
  String dkImageUpdates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mises à jour d’images',
      one: '$count mise à jour d’image',
    );
    return '$_temp0';
  }

  @override
  String get dkImages => 'Images';

  @override
  String get dkImgLocal => 'Construite ou chargée sur ce système';

  @override
  String get dkImgPinned => 'Épinglée à une image précise';

  @override
  String get dkImgPulled => 'Image plus récente déjà téléchargée';

  @override
  String get dkInternal => 'Interne uniquement';

  @override
  String get dkJobGoBackHint => 'Consulter les journaux ou revenir à la version précédente';

  @override
  String get dkJobPlanChanged => 'Quelque chose a changé entre-temps';

  @override
  String get dkJobPlanChangedHint =>
      'Les images, conteneurs ou fichiers Compose ne sont plus ceux que vous avez confirmés. Les conteneurs en marche n’ont pas été touchés. Recommencez pour voir l’état actuel.';

  @override
  String get dkJobRestoreFailed => 'Échec du retour en arrière';

  @override
  String get dkJobRestored => 'La version précédente tourne à nouveau';

  @override
  String get dkJobRestoredHint => 'La version quittée est conservée, vous pouvez y revenir.';

  @override
  String get dkJobRestoring => 'Retour à la version précédente';

  @override
  String get dkJobStillStarting =>
      'Un contrôle de santé n’était pas terminé à la fin de l’attente. Regardez à nouveau dans quelques minutes.';

  @override
  String get dkJobUpdated => 'Conteneurs mis à jour';

  @override
  String get dkJobUpdatedHint => 'Les nouveaux conteneurs tournent. La version précédente est conservée.';

  @override
  String get dkKept => 'Version précédente';

  @override
  String get dkKeptHint => 'Conservée à l’arrêt, d’avant la dernière mise à jour';

  @override
  String get dkKeptImage => 'conservée pour revenir en arrière';

  @override
  String get dkLoading => 'Lecture de Docker …';

  @override
  String get dkLogs => 'Journaux';

  @override
  String get dkLogsEmpty => 'Ce conteneur n’a rien écrit';

  @override
  String get dkLogsFollow => 'Suivre';

  @override
  String get dkLogsMore => 'Afficher plus';

  @override
  String dkLook(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rechercher Docker sur $count systèmes',
      one: 'Rechercher Docker sur $count système',
    );
    return '$_temp0';
  }

  @override
  String get dkLookHint =>
      'Regarde sur les systèmes pas encore interrogés au sujet de Docker. Rien n’est installé ni modifié.';

  @override
  String dkManaged(String name) {
    return 'Géré par $name';
  }

  @override
  String get dkMemoryLimit => 'Limite de mémoire';

  @override
  String get dkMounts => 'Données';

  @override
  String get dkNetworks => 'Réseaux';

  @override
  String get dkNeverStarted => 'Jamais démarré';

  @override
  String get dkNoCli => 'Docker fonctionne ici, mais la commande « docker » est absente. L’app en a besoin.';

  @override
  String get dkNone => 'Il n’y a pas de Docker sur ce système. L’app ne l’installe pas.';

  @override
  String get dkNotAsked => 'Mises à jour d’images pas encore vérifiées';

  @override
  String dkNoteAlso(String names) {
    return 'Compose remplace ou redémarre aussi : $names';
  }

  @override
  String get dkNoteData => 'Les volumes et les données ne sont pas touchés. Rien n’est supprimé.';

  @override
  String get dkNoteDowntime => 'Ces conteneurs sont remplacés et brièvement indisponibles.';

  @override
  String dkNoteDrift(String names) {
    return 'Modifié dans les fichiers Compose depuis le dernier démarrage et appliqué en même temps : $names';
  }

  @override
  String get dkNoteKeepContainer => 'Le conteneur actuel est conservé à l’arrêt, pour pouvoir revenir en arrière.';

  @override
  String get dkNoteKeepImage => 'Les images actuelles sont conservées, pour pouvoir revenir en arrière.';

  @override
  String get dkNoteRelease =>
      'L’app ne peut pas savoir si une nouvelle version exige des étapes manuelles. Dans le doute, lisez d’abord ses notes de version.';

  @override
  String get dkNoteRestoreData =>
      'Les données ne reviennent pas en arrière. Si la nouvelle version a converti sa base de données, l’ancienne pourrait ne pas démarrer. Il faut alors une sauvegarde.';

  @override
  String get dkNoteRestoreSwap => 'La version actuelle est conservée, vous pourrez y revenir.';

  @override
  String dkNoteSpace(String free) {
    return 'Seulement $free libres là où Docker stocke ses images';
  }

  @override
  String get dkNothingDeleted => 'L’app ne supprime jamais d’images, de volumes ni de réseaux';

  @override
  String get dkNothingHere => 'Rien ici';

  @override
  String get dkPhaseReplacing => 'Remplacement des conteneurs';

  @override
  String get dkPlanLoading => 'Vérification de ce qui changerait …';

  @override
  String get dkPodman => 'Ici, c’est Podman qui répond, pas Docker. L’app ne le gère pas.';

  @override
  String get dkPortInside => 'Entre conteneurs uniquement';

  @override
  String get dkPortLocal => 'Sur le système lui-même uniquement';

  @override
  String get dkPortPublic => 'Accessible depuis le réseau';

  @override
  String get dkPorts => 'Ports';

  @override
  String get dkPrivileged => 'Ce conteneur dispose de tous les droits sur le système.';

  @override
  String dkProblems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count avec un problème',
      one: '$count avec un problème',
    );
    return '$_temp0';
  }

  @override
  String get dkProject => 'Projet Compose';

  @override
  String get dkProjectAsWhole => 'Un projet Compose est mis à jour en entier.';

  @override
  String get dkReadOnly => 'lecture seule';

  @override
  String get dkRemoveKept => 'Supprimer';

  @override
  String get dkRemoveKeptHint =>
      'Vous ne pourrez plus y revenir d’ici. Son image et ses volumes restent sur le système.';

  @override
  String get dkRemoveKeptTitle => 'Supprimer la version précédente ?';

  @override
  String get dkRestart => 'Redémarrer';

  @override
  String get dkRestartHint => 'Brève indisponibilité.';

  @override
  String get dkRestartPolicy => 'Politique de redémarrage';

  @override
  String dkRestartTitle(String name) {
    return 'Redémarrer $name ?';
  }

  @override
  String get dkRestarting => 'Redémarre en boucle';

  @override
  String get dkRestarts => 'Redémarrages automatiques';

  @override
  String get dkRestore => 'Version précédente …';

  @override
  String get dkRestoreNow => 'Revenir maintenant';

  @override
  String dkRestoreTitle(String name) {
    return 'Revenir à la version précédente de $name ?';
  }

  @override
  String get dkRootless => 'Docker fonctionne ici sans root, pour un seul utilisateur. L’app ne le gère pas.';

  @override
  String dkRunningOf(int running, int total) {
    return '$running sur $total en marche';
  }

  @override
  String get dkSingle => 'Conteneurs indépendants';

  @override
  String get dkSocket => 'Ce conteneur peut contrôler Docker, et donc tout le système.';

  @override
  String get dkStartedAt => 'Démarré';

  @override
  String get dkStarting => 'Démarrage';

  @override
  String get dkStop => 'Arrêter';

  @override
  String get dkStopHint => 'L’arrêt dure jusqu’au prochain démarrage par vos soins. Les données sont conservées.';

  @override
  String dkStopTitle(String name) {
    return 'Arrêter $name ?';
  }

  @override
  String get dkStoppedAt => 'Arrêté';

  @override
  String dkSystems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count systèmes avec Docker',
      one: '$count système avec Docker',
    );
    return '$_temp0';
  }

  @override
  String get dkUnavailable => 'Docker n’est pas disponible';

  @override
  String dkUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count non vérifiables',
      one: '$count non vérifiable',
    );
    return '$_temp0';
  }

  @override
  String get dkUnhealthy => 'En mauvais état';

  @override
  String get dkUnused => 'Inutilisé';

  @override
  String get dkUpdate => 'Mettre à jour …';

  @override
  String get dkUpdateAvailable => 'Mise à jour disponible';

  @override
  String dkUpdateNamed(String name) {
    return 'Mettre à jour $name …';
  }

  @override
  String get dkUpdateNow => 'Mettre à jour maintenant';

  @override
  String get dkUpdateShort => 'MàJ';

  @override
  String dkUpdateTitle(String name) {
    return 'Mettre à jour $name ?';
  }

  @override
  String get dkVolumes => 'Volumes';

  @override
  String get download => 'Télécharger';

  @override
  String downloadDone(String file) {
    return '$file téléchargé';
  }

  @override
  String get downloadHint => 'Le nœud télécharge le fichier directement sur un stockage';

  @override
  String get downloadIso => 'Télécharger une ISO';

  @override
  String get downloadSecurityHint =>
      'Seul HTTPS avec vérification du certificat est utilisé. Prenez les URL et les sommes de contrôle sur le site officiel de l’éditeur.';

  @override
  String get downloadTemplates => 'Télécharger des modèles';

  @override
  String get downloadTitle => 'Télécharger ISO / modèle';

  @override
  String get downloadUrl => 'URL HTTPS';

  @override
  String downloadingFile(String file) {
    return 'Télécharger $file';
  }

  @override
  String durationDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(days, locale: localeName, other: '$days jours', one: '$days jour');
    return '$_temp0';
  }

  @override
  String durationDaysHours(int days, int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours $hours h',
      one: '$days jour $hours h',
    );
    return '$_temp0';
  }

  @override
  String durationHours(int hours) {
    return '$hours h';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get edit => 'Modifier';

  @override
  String get editCommandTitle => 'Modifier la commande';

  @override
  String get editConfiguration => 'Modifier la configuration';

  @override
  String get editServer => 'Modifier le serveur';

  @override
  String get enabled => 'Activé';

  @override
  String get errorApiTitle => 'Proxmox a signalé une erreur';

  @override
  String get errorAuthHint =>
      'Vérifiez le nom d’utilisateur, le jeton ou le mot de passe, ainsi que les permissions de l’utilisateur.';

  @override
  String get errorAuthTitle => 'Échec de l’authentification';

  @override
  String get errorCertificateChangedHint =>
      'Le serveur présente un certificat différent de celui qui est épinglé. Si vous l’avez renouvelé, examinez le nouveau certificat et approuvez-le.';

  @override
  String get errorCertificateChangedTitle => 'Le certificat a changé';

  @override
  String get errorCertificateHint =>
      'Le certificat du serveur n’est pas encore approuvé. Vérifiez son empreinte pour continuer.';

  @override
  String get errorCertificateTitle => 'Certificat non approuvé';

  @override
  String get errorConnectionHint =>
      'Vérifiez l’adresse et assurez-vous que cet appareil est sur le même réseau ou VPN que le serveur.';

  @override
  String get errorConnectionTitle => 'Serveur injoignable';

  @override
  String get errorMissingSecretHint =>
      'Les identifiants enregistrés sont absents de cet appareil. Modifiez le serveur et saisissez-les de nouveau.';

  @override
  String get errorMissingSecretTitle => 'Identifiants manquants';

  @override
  String get errorPermissionHint =>
      'L’utilisateur ou le jeton n’a pas les permissions Proxmox requises pour cette action.';

  @override
  String get errorPermissionTitle => 'Permission refusée';

  @override
  String get errorProtocolHint =>
      'Le serveur a envoyé une réponse inattendue. S’agit-il bien d’un serveur Proxmox VE ?';

  @override
  String get errorProtocolTitle => 'Réponse inattendue';

  @override
  String get errorTimeoutTitle => 'Délai de connexion dépassé';

  @override
  String get errorUnknownTitle => 'Une erreur est survenue';

  @override
  String get favoriteMissing => 'Introuvable sur ce serveur';

  @override
  String get favorites => 'Favoris';

  @override
  String get favoritesEmpty => 'Marquez des instances d’une étoile pour les voir ici.';

  @override
  String get fileName => 'Nom du fichier';

  @override
  String get filterAll => 'Toutes';

  @override
  String get filterRunning => 'En marche';

  @override
  String get filterStopped => 'À l’arrêt';

  @override
  String get firewall => 'Pare-feu';

  @override
  String get firewallHint => 'Appliquer les règles du pare-feu Proxmox à cette interface';

  @override
  String get firmware => 'Firmware';

  @override
  String get fmAccessChange => 'Changer de connexion SSH';

  @override
  String fmAccessChanged(String name) {
    return '$name a changé depuis le choix de cette connexion. Il peut s’agir d’un autre système portant le même numéro ou le même nom.';
  }

  @override
  String get fmAccessDemo => 'La démo n’a pas de connexion SSH pour ce système';

  @override
  String get fmAccessHint =>
      'Choisissez la connexion SSH qui mène à ce système. L’app vérifie que c’est bien le cas. Vous voyez et modifiez seulement ce que l’utilisateur connecté peut.';

  @override
  String get fmAccessNone => 'Choisir ou configurer une connexion SSH';

  @override
  String fmAccessUnprovenBody(String address, String name) {
    return 'La connexion fonctionne, mais avec cet utilisateur l’app ne peut pas savoir de quelle machine il s’agit. Si $address n’est pas $name, vous modifieriez ensuite des fichiers sur le mauvais système.';
  }

  @override
  String get fmAccessUnprovenDo => 'Oui, l’utiliser';

  @override
  String fmAccessUnprovenTitle(String name) {
    return 'Est-ce que cela mène à $name ?';
  }

  @override
  String fmActionsFor(String name) {
    return 'Actions pour $name';
  }

  @override
  String get fmAdd => 'Importer ou créer';

  @override
  String get fmArchiveDamaged => 'L’archive est endommagée';

  @override
  String get fmArchiveDamagedHint =>
      'Le contenu ne correspond pas aux sommes de contrôle ou à la structure. Rien n’a été extrait.';

  @override
  String get fmArchiveDuplicate => 'présent deux fois';

  @override
  String fmArchiveHolds(String files, String size) {
    return '$files, $size une fois extraits';
  }

  @override
  String get fmArchiveHostile => 'L’archive semble dangereuse';

  @override
  String get fmArchiveHostileHint => 'Elle est conçue pour gonfler démesurément. L’app ne l’extrait pas.';

  @override
  String get fmArchiveIncompleteHint => 'La fin manque. Rien n’a été extrait.';

  @override
  String fmArchiveLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entrées seront omises car dangereuses ou non prises en charge',
      one: '$count entrée sera omise car dangereuse ou non prise en charge',
    );
    return '$_temp0';
  }

  @override
  String get fmArchiveReading => 'Lecture de l’archive …';

  @override
  String get fmArchiveUnsafeLink => 'lien vers l’extérieur';

  @override
  String get fmArchiveUnsafePath => 'mène hors du dossier';

  @override
  String get fmArchiveUnsupported => 'chiffré ou méthode inconnue';

  @override
  String get fmAscending => 'Croissant';

  @override
  String get fmBroken => 'cible absente';

  @override
  String fmCancelTransfer(String name) {
    return 'Annuler $name';
  }

  @override
  String get fmCancelled => 'Annulé';

  @override
  String get fmChangedBody =>
      'Quelqu’un ou quelque chose a modifié ce fichier depuis son ouverture. L’écraser remplace ces modifications ; la version du système est gardée en sauvegarde. Le recharger abandonne vos modifications.';

  @override
  String get fmChangedDeleted =>
      'Ce fichier n’existe plus sur le système. L’enregistrer le recrée. Seul son propriétaire pourra alors l’ouvrir.';

  @override
  String get fmChangedLoad => 'Recharger';

  @override
  String get fmChangedOutside => 'Ce fichier a été modifié sur le système pendant qu’il était ouvert ici.';

  @override
  String get fmChangedOverwrite => 'Enregistrer quand même';

  @override
  String get fmClearTransfers => 'Effacer les terminés';

  @override
  String fmClipCopy(String host, String what) {
    return 'Copier $what depuis $host';
  }

  @override
  String fmClipMove(String host, String what) {
    return 'Déplacer $what sur $host';
  }

  @override
  String get fmClipWhere => 'Ouvrez le dossier de destination, sur n’importe quel système.';

  @override
  String fmCloseTab(String name) {
    return 'Fermer l’onglet $name';
  }

  @override
  String get fmCompareTitle => 'De cette version à votre texte';

  @override
  String get fmCompress => 'Créer une archive';

  @override
  String get fmCompressDo => 'Compresser';

  @override
  String get fmCompressHint =>
      'Seul l’utilisateur connecté peut ouvrir l’archive, quel qu’en soit le contenu. Le contenu passe par ce téléphone.';

  @override
  String get fmCompressTarHint => 'conserve les droits et liens Linux';

  @override
  String get fmCompressZipHint => 's’ouvre partout, aussi sous Windows';

  @override
  String get fmConfigFiles => 'Fichiers de configuration';

  @override
  String get fmConflictFolderHint => 'Les dossiers ne sont jamais fusionnés ni écrasés.';

  @override
  String get fmConflictHint =>
      'Écraser écrit définitivement le nouveau contenu dans les fichiers existants. Leur propriétaire, leurs droits et leurs listes d’accès restent.';

  @override
  String fmConflictLargeHint(int mib) {
    return 'L’app n’écrase pas les fichiers de plus de $mib Mio : une coupure pourrait en laisser un incomplet. Gardez les deux, ou supprimez d’abord l’ancien.';
  }

  @override
  String get fmConflictMoveHint =>
      'Un déplacement ne remplace jamais rien. Gardez les deux, ou supprimez d’abord ce qui existe.';

  @override
  String fmConflictTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count noms existent déjà',
      one: '$count nom existe déjà',
    );
    return '$_temp0';
  }

  @override
  String get fmCopyAccessBody =>
      'L’app ne peut pas savoir si un original est protégé par une liste d’accès (ACL). Avec les mêmes droits, plus d’utilisateurs pourraient lire la copie que l’original.';

  @override
  String get fmCopyAccessPrivate => 'Seulement le propriétaire';

  @override
  String get fmCopyAccessSame => 'Mêmes droits que l’original';

  @override
  String get fmCopyAccessTitle => 'Qui peut ouvrir les copies ?';

  @override
  String get fmCopyHere => 'Copier ici';

  @override
  String fmCopyHereTo(String host) {
    return 'Copier vers $host';
  }

  @override
  String get fmCopyPath => 'Copier le chemin';

  @override
  String get fmCopyTo => 'Copier vers …';

  @override
  String get fmCounting => 'Examen du contenu …';

  @override
  String get fmCriticalAdd => 'Placer dans un dossier système ?';

  @override
  String get fmCriticalBody =>
      'Le système ou la connexion en dépend. Une erreur peut arrêter des services, vous bloquer l’accès ou empêcher le démarrage.';

  @override
  String get fmCriticalDelete => 'Le système ou la connexion en dépend.';

  @override
  String fmCriticalSave(String name) {
    return 'Enregistrer le fichier système $name ?';
  }

  @override
  String get fmCrossFrom => 'De';

  @override
  String get fmCrossHint =>
      'Tout passe chiffré par ce téléphone, sans y être enregistré. Cela consomme des données en réception et en envoi. Les propriétaires, listes d’accès et droits spéciaux ne sont pas repris.';

  @override
  String get fmCrossMoveHint =>
      'L’original reste. L’app ne déplace rien entre systèmes ; vous pourrez le supprimer après avoir vérifié la copie.';

  @override
  String get fmCrossPrivate => 'Seul l’utilisateur connecté peut les ouvrir';

  @override
  String get fmCrossPrivateHint =>
      'Sinon, les copies reçoivent les droits des originaux, sans connaître leurs listes d’accès.';

  @override
  String get fmCrossTitle => 'Copier vers un autre système';

  @override
  String get fmCrossTo => 'Vers';

  @override
  String get fmCrossVerify => 'Relire et comparer';

  @override
  String get fmCrossVerifyHint =>
      'Prouve que chaque fichier est arrivé intact. Utilise environ deux fois plus de données.';

  @override
  String get fmDeleteBody => 'Impossible à annuler.';

  @override
  String fmDeleteFolderBody(String files, String folders) {
    return 'Cela supprime définitivement $files dans $folders. Impossible à annuler.';
  }

  @override
  String fmDeleteMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer $count éléments ?',
      one: 'Supprimer $count élément ?',
    );
    return '$_temp0';
  }

  @override
  String fmDeleteSize(String size) {
    return 'Taille : $size';
  }

  @override
  String fmDeleteTitle(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String fmDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments supprimés',
      one: '$count élément supprimé',
    );
    return '$_temp0';
  }

  @override
  String get fmDeleting => 'Suppression …';

  @override
  String get fmDescending => 'Décroissant';

  @override
  String get fmDiscard => 'Abandonner';

  @override
  String fmDone(String size) {
    return 'Terminé, $size';
  }

  @override
  String get fmDownload => 'Télécharger';

  @override
  String get fmEmpty => 'Ce dossier est vide';

  @override
  String get fmEnter => 'Ouvrir';

  @override
  String fmEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count éléments', one: '$count élément');
    return '$_temp0';
  }

  @override
  String get fmErrAttributes => 'Propriétaire ou droits impossibles à conserver';

  @override
  String get fmErrAttributesCopied => 'Tout a été copié, mais seul leur propriétaire peut ouvrir certains dossiers.';

  @override
  String get fmErrAttributesHint => 'L’utilisateur connecté ne peut pas les définir. Rien n’a été modifié.';

  @override
  String get fmErrChanged => 'Modifié entre-temps';

  @override
  String fmErrChangedHint(String path) {
    return '$path n’est plus ce que vous aviez vu. Rien d’autre n’a été modifié.';
  }

  @override
  String get fmErrCrossDevice => 'Sur un autre système de fichiers';

  @override
  String get fmErrCrossDeviceHint => 'Impossible de le déplacer directement.';

  @override
  String get fmErrDevice => 'Le téléphone ne peut pas ouvrir cet élément';

  @override
  String get fmErrDeviceFull => 'Plus d’espace sur le téléphone';

  @override
  String get fmErrDeviceHint => 'Choisissez un autre emplacement ou fichier.';

  @override
  String get fmErrExists => 'Existe déjà';

  @override
  String fmErrExistsHint(String name) {
    return '$name existe déjà à cet endroit. Rien n’a été écrasé.';
  }

  @override
  String get fmErrFailed => 'Le serveur a refusé';

  @override
  String get fmErrIncomplete => 'Transfert incomplet';

  @override
  String get fmErrIncompleteHint => 'Le contenu reçu ne correspond pas à l’original. La cible n’a pas été remplacée.';

  @override
  String get fmErrIntoItself => 'Un dossier ne peut pas aller dans lui-même';

  @override
  String get fmErrLost => 'Connexion perdue';

  @override
  String get fmErrLostHint =>
      'Il n’est pas certain que la dernière modification ait été appliquée. Vérifiez le dossier avant de la répéter.';

  @override
  String get fmErrMount => 'Un volume est monté ici';

  @override
  String fmErrMountHint(String path) {
    return '$path est un autre système de fichiers, peut-être un disque ou un partage. Il n’est pas supprimé d’ici.';
  }

  @override
  String get fmErrNoSftp => 'Pas d’accès aux fichiers';

  @override
  String get fmErrNoSftpHint =>
      'Le serveur SSH ne propose pas SFTP. L’app n’y change rien ; le terminal fonctionne toujours.';

  @override
  String get fmErrNoSpace => 'Plus d’espace';

  @override
  String get fmErrNoSpaceHint => 'Le système de fichiers du serveur est plein.';

  @override
  String get fmErrNotFound => 'N’existe plus';

  @override
  String fmErrNotFoundHint(String path) {
    return '$path n’existe pas.';
  }

  @override
  String get fmErrPermission => 'Droits insuffisants';

  @override
  String fmErrPermissionHint(String path) {
    return 'L’utilisateur connecté ne peut pas faire cela avec $path.';
  }

  @override
  String get fmErrProtected => 'Élément du système';

  @override
  String fmErrProtectedHint(String path) {
    return 'Sans $path, le système ne fonctionnerait plus. L’app ne le supprime ni ne le déplace.';
  }

  @override
  String get fmErrReadOnly => 'Système de fichiers en lecture seule';

  @override
  String get fmErrTooMany => 'Trop volumineux ici';

  @override
  String fmErrTooManyHint(int count) {
    return 'L’app traite au plus $count éléments à la fois. Utilisez le terminal pour cela.';
  }

  @override
  String get fmErrUnsafe => 'Impossible à écraser sans risque';

  @override
  String get fmErrUnsupported => 'Impossible avec cet élément';

  @override
  String get fmExecute => 'Exécuter';

  @override
  String get fmExternal => 'Autres serveurs SSH';

  @override
  String get fmExtract => 'Extraire';

  @override
  String get fmExtractFolder => 'Nom du nouveau dossier';

  @override
  String get fmExtractHint =>
      'L’extraction crée toujours un nouveau dossier et n’écrase jamais rien. Le contenu passe par ce téléphone, car SFTP ne peut pas extraire sur le serveur.';

  @override
  String get fmExtractInto => 'Dossier de destination';

  @override
  String get fmExtractKeep => 'Droits de l’archive';

  @override
  String get fmExtractKeepHint =>
      'Sinon, seul l’utilisateur connecté peut ouvrir les fichiers. Les autres ne peuvent jamais écrire.';

  @override
  String fmFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count fichiers', one: '$count fichier');
    return '$_temp0';
  }

  @override
  String fmFilesOf(String name) {
    return 'Fichiers de $name';
  }

  @override
  String get fmFind => 'Rechercher';

  @override
  String get fmFindSpace => 'Qu’est-ce qui prend la place ?';

  @override
  String fmFirst(String name) {
    return '$name ensuite';
  }

  @override
  String fmFolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count dossiers', one: '$count dossier');
    return '$_temp0';
  }

  @override
  String get fmForeverHint => 'Libère la place. Irréversible.';

  @override
  String fmFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count résultats dans ce dossier',
      one: '$count résultat dans ce dossier',
    );
    return '$_temp0';
  }

  @override
  String fmFoundMany(int count) {
    return 'Les $count premiers résultats. Précisez la recherche.';
  }

  @override
  String fmFree(String free, String size) {
    return '$free libres sur $size';
  }

  @override
  String get fmGoTo => 'Aller au chemin';

  @override
  String get fmGroup => 'Groupe';

  @override
  String get fmGroupAclHint =>
      'Si cette entrée a une liste d’accès (ACL), les droits du groupe valent aussi pour les utilisateurs et groupes qui y figurent.';

  @override
  String get fmHidden => 'Fichiers cachés';

  @override
  String get fmHiddenHint => 'Noms commençant par un point, dont les sauvegardes de cette app';

  @override
  String get fmHomeFolder => 'Dossier personnel';

  @override
  String get fmHomeSearch => 'Rechercher des systèmes';

  @override
  String get fmInPlaceDo => 'Écrire directement';

  @override
  String get fmInPlaceNoBackup =>
      'Vous ne pouvez pas créer de fichiers dans ce dossier : il n’y a donc pas de sauvegarde. Si la connexion se coupe pendant l’écriture, le fichier peut rester incomplet.';

  @override
  String get fmInPlaceTitle => 'Écrire directement dans le fichier ?';

  @override
  String fmInterrupted(String amount) {
    return 'Interrompu à $amount';
  }

  @override
  String get fmKeepBoth => 'Garder les deux';

  @override
  String get fmKeepEditing => 'Continuer';

  @override
  String get fmKindFile => 'Fichier';

  @override
  String get fmKindFolder => 'Dossier';

  @override
  String get fmKindLink => 'Lien';

  @override
  String get fmKindSpecial => 'Périphérique ou socket';

  @override
  String get fmLineNumbers => 'Numéros de ligne';

  @override
  String fmLinksOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count liens omis car ils mènent ailleurs',
      one: '$count lien omis car il mène ailleurs',
    );
    return '$_temp0';
  }

  @override
  String get fmLogs => 'Voir les journaux';

  @override
  String get fmMatchCase => 'Respecter la casse';

  @override
  String fmMatchOf(int at, int count) {
    return '$at sur $count';
  }

  @override
  String get fmModified => 'Modifié';

  @override
  String fmMorePlaces(int count) {
    return 'Autres emplacements ($count)';
  }

  @override
  String get fmMountsUnknown =>
      'Le serveur n’indique pas si un disque ou un partage est monté à l’intérieur. Son contenu serait alors aussi supprimé.';

  @override
  String get fmMove => 'Déplacer';

  @override
  String get fmMoveByCopy =>
      'L’app peut seulement le copier là-bas, via le téléphone et en consommant des données. Les listes d’accès et attributs spéciaux ne sont pas copiés. L’original reste donc. Supprimez-le vous-même après avoir vérifié la copie.';

  @override
  String get fmMoveByCopyDo => 'Copier à la place';

  @override
  String get fmMoveHere => 'Déplacer ici';

  @override
  String get fmMoveTo => 'Déplacer vers …';

  @override
  String get fmMoving => 'Déplacement …';

  @override
  String get fmNameInvalid => 'Ce nom n’est pas possible';

  @override
  String get fmNameTaken => 'Ce nom existe déjà ici';

  @override
  String get fmNewFile => 'Nouveau fichier texte';

  @override
  String get fmNewFolder => 'Nouveau dossier';

  @override
  String get fmNewTab => 'Nouvel onglet';

  @override
  String get fmNext => 'Suivant';

  @override
  String get fmNoHost => 'Cet hôte SSH n’existe plus.';

  @override
  String get fmNoTransfers => 'Aucun transfert';

  @override
  String get fmNoVersions => 'L’app garde la version précédente à chaque enregistrement. Il n’y en a pas encore.';

  @override
  String fmNotSetUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count systèmes sans connexion SSH',
      one: '$count système sans connexion SSH',
    );
    return '$_temp0';
  }

  @override
  String get fmNotText => 'Ce n’est pas un fichier texte. Vous pouvez le télécharger.';

  @override
  String get fmNothingFound => 'Aucun résultat';

  @override
  String get fmOnePane => 'Une fenêtre';

  @override
  String get fmOnlyHidden => 'Il n’y a ici que des fichiers cachés. Vous pouvez les afficher sous « Affichage ».';

  @override
  String get fmOpenFolder => 'Ouvrir';

  @override
  String get fmOpenInTab => 'Ouvrir dans un nouvel onglet';

  @override
  String get fmOpenText => 'Ouvrir comme texte';

  @override
  String get fmOtherServerOpen => 'Oui, ouvrir';

  @override
  String fmOtherServerUnproven(String server, String address, String name) {
    return 'L’app n’est pas connectée à $server en ce moment et ne peut donc pas le vérifier. $address est-il toujours $name ? Sinon, vous modifieriez des fichiers sur le mauvais système.';
  }

  @override
  String get fmOthers => 'Autres';

  @override
  String fmOverwrite(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Écraser $count fichiers',
      one: 'Écraser $count fichier',
    );
    return '$_temp0';
  }

  @override
  String fmOverwriteTitle(String name) {
    return 'Écraser $name ?';
  }

  @override
  String get fmOwner => 'Propriétaire';

  @override
  String get fmOwnerChange => 'Changer le propriétaire';

  @override
  String get fmOwnerFolder => 'Seul le dossier change, pas son contenu.';

  @override
  String fmOwnerOf(String name) {
    return 'Propriétaire de $name';
  }

  @override
  String get fmOwnerSpecialBits => 'Un programme doté de droits spéciaux (setuid, capabilities) les perd.';

  @override
  String get fmOwnerUnknown => 'Ce nom n’existe pas ici. Un numéro convient aussi.';

  @override
  String get fmPartEnd => 'Fin du fichier';

  @override
  String fmPartHint(String size) {
    return 'Les fichiers de plus de $size s’affichent par parties et ne sont pas modifiables ici.';
  }

  @override
  String fmPartOf(String from, String to, String size) {
    return '$from à $to sur $size';
  }

  @override
  String get fmPartStart => 'Début du fichier';

  @override
  String get fmPath => 'Chemin';

  @override
  String get fmPathInvalid => 'Un chemin commence par /';

  @override
  String fmPause(String name) {
    return 'Mettre $name en pause';
  }

  @override
  String get fmPauseAll => 'Tout mettre en pause';

  @override
  String fmPaused(String amount) {
    return 'En pause à $amount';
  }

  @override
  String get fmPermissions => 'Droits';

  @override
  String get fmPermissionsChange => 'Modifier les droits';

  @override
  String fmPermissionsOf(String name) {
    return 'Droits de $name';
  }

  @override
  String get fmPictureFailed => 'Cette image ne peut pas être affichée. Vous pouvez la télécharger.';

  @override
  String fmPictureTooLarge(String size) {
    return 'Les images de plus de $size ne s’affichent pas ici. Vous pouvez la télécharger.';
  }

  @override
  String get fmPin => 'Épingler';

  @override
  String get fmPlaceAdd => 'Ajouter un dossier';

  @override
  String get fmPlaceDocker => 'Données Docker';

  @override
  String fmPlaceEdit(String name) {
    return 'Modifier $name';
  }

  @override
  String get fmPlaceEtc => 'Configuration du système';

  @override
  String get fmPlaceLog => 'Journaux système';

  @override
  String get fmPlaceMnt => 'Stockages montés';

  @override
  String get fmPlaceName => 'Nom (facultatif)';

  @override
  String get fmPlaceNas => 'Partages du NAS';

  @override
  String get fmPlaceOpt => 'Logiciels supplémentaires';

  @override
  String get fmPlacePve => 'Configuration de Proxmox';

  @override
  String fmPlaceRemove(String name) {
    return 'Retirer $name';
  }

  @override
  String get fmPlaceRoot => 'Tout le système de fichiers';

  @override
  String get fmPlaceSrv => 'Données des services';

  @override
  String get fmPlaceUsers => 'Dossiers des utilisateurs';

  @override
  String get fmPlaceVz => 'Stockage local de Proxmox';

  @override
  String get fmPlaces => 'Accès rapide';

  @override
  String get fmPlacesEdit => 'Modifier l’accès rapide';

  @override
  String get fmPlacesHint =>
      'D’autres dossiers importants apparaissent ici dès que l’app s’est connectée et les a trouvés.';

  @override
  String get fmPlacesOn => 'Système';

  @override
  String fmPlacesOwn(String host) {
    return 'Vos dossiers sur $host';
  }

  @override
  String get fmPlacesOwnEmpty =>
      'Ajoutez les dossiers dont vous avez souvent besoin. L’étoile dans un dossier fait la même chose.';

  @override
  String get fmPrevious => 'Précédent';

  @override
  String fmProgressOf(int done, int total) {
    return '$done sur $total';
  }

  @override
  String get fmRead => 'Lire';

  @override
  String get fmRecent => 'Ouverts récemment';

  @override
  String get fmRecentClear => 'Effacer l’historique';

  @override
  String get fmRecentCleared => 'Historique effacé';

  @override
  String get fmRecentEmpty =>
      'Les fichiers texte que vous ouvrez apparaissent ici. Seuls leur emplacement et l’heure sont gardés, uniquement sur ce téléphone.';

  @override
  String get fmRecentKeep => 'Mémoriser les fichiers ouverts';

  @override
  String get fmRecentOff => 'L’historique est désactivé. L’app ne retient pas les fichiers que vous ouvrez.';

  @override
  String get fmRecentOptions => 'Options de l’historique';

  @override
  String get fmRecentRemove => 'Retirer de l’historique';

  @override
  String get fmReconnecting => 'Connexion perdue, nouvelle tentative …';

  @override
  String get fmRedo => 'Rétablir';

  @override
  String fmRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entrées dangereuses omises',
      one: '$count entrée dangereuse omise',
    );
    return '$_temp0';
  }

  @override
  String get fmRename => 'Renommer';

  @override
  String fmRenameTitle(String name) {
    return 'Renommer $name';
  }

  @override
  String get fmReplace => 'Remplacer';

  @override
  String get fmReplaceAll => 'Tout remplacer';

  @override
  String get fmReplaceWith => 'Remplacer par';

  @override
  String get fmResumeAll => 'Tout reprendre';

  @override
  String fmRetryTransfer(String name) {
    return 'Transférer $name à nouveau';
  }

  @override
  String get fmReview => 'Vos modifications';

  @override
  String fmReviewCount(int added, int removed) {
    return 'Lignes ajoutées : $added, supprimées : $removed';
  }

  @override
  String get fmReviewFirst => 'Afficher les modifications avant d’enregistrer';

  @override
  String get fmReviewNone => 'Aucune différence';

  @override
  String get fmReviewRough => 'Les fichiers sont trop différents pour être comparés ligne par ligne.';

  @override
  String get fmReviewShow => 'Afficher les modifications';

  @override
  String get fmRootHint => 'Vous travaillez ici avec les droits root';

  @override
  String get fmSaveUnknown =>
      'Connexion perdue. Il n’est pas certain que le fichier ait été enregistré. Votre texte est toujours là ; enregistrez à nouveau pour vérifier.';

  @override
  String get fmSaved => 'Enregistré. La version précédente est conservée.';

  @override
  String get fmSavedNoBackup => 'Enregistré, sans sauvegarde';

  @override
  String get fmSearch => 'Rechercher';

  @override
  String get fmSearchBelow => 'Chercher aussi dans les sous-dossiers';

  @override
  String get fmSearchHint => 'Nom';

  @override
  String get fmSelectAll => 'Tout sélectionner';

  @override
  String fmSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sélectionnés',
      one: '$count sélectionné',
    );
    return '$_temp0';
  }

  @override
  String get fmSetUp => 'Configurer';

  @override
  String get fmShowFolder => 'Ouvrir le dossier';

  @override
  String get fmShowPicture => 'Afficher l’image';

  @override
  String get fmShowRights => 'Afficher les droits et le propriétaire';

  @override
  String get fmSkip => 'Ignorer';

  @override
  String get fmSkipDenied => 'pas d’autorisation';

  @override
  String get fmSkipMount => 'autre disque';

  @override
  String get fmSkipNetwork => 'partage réseau';

  @override
  String get fmSkipVirtual => 'virtuel, n’occupe rien';

  @override
  String fmSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers spéciaux ignorés',
      one: '$count fichier spécial ignoré',
    );
    return '$_temp0';
  }

  @override
  String get fmSourceChanged => 'l’original a changé entre-temps';

  @override
  String get fmSpace => 'Analyse de l’espace';

  @override
  String get fmSpaceCut => 'Trop d’éléments : seule une partie a été comptée. Commencez dans un sous-dossier.';

  @override
  String get fmSpaceDirect => 'Fichiers directement ici';

  @override
  String get fmSpaceFolders => 'Dossiers par taille';

  @override
  String get fmSpaceLargestFiles => 'Plus gros fichiers';

  @override
  String get fmSpaceLargestFolders => 'Plus gros dossiers';

  @override
  String get fmSpaceMountsUnknown =>
      'Le serveur n’indique pas ce qui est monté. Des partages ou d’autres disques peuvent être inclus.';

  @override
  String get fmSpaceNote =>
      'On compte la taille des fichiers indiquée par SFTP. Les fichiers à trous, comme les disques de VM, semblent plus gros que la place qu’ils prennent, et les liens physiques comptent à chaque fois. Rien n’est modifié ni supprimé.';

  @override
  String get fmSpacePartly => 'en partie';

  @override
  String get fmSpaceSkipped => 'Non compté';

  @override
  String fmSpaceSoFar(String files, String size) {
    return 'Jusqu’ici $files, $size';
  }

  @override
  String get fmSpaceUpTo => 'Un niveau plus haut';

  @override
  String fmSpaceUsedBy(String path, String size) {
    return '$size dans $path';
  }

  @override
  String get fmSpaceVirtual => 'Ce dossier vient du noyau et n’occupe pas de place.';

  @override
  String get fmStateConnected => 'connecté';

  @override
  String get fmStateOff => 'éteint';

  @override
  String fmStorageMounted(String path) {
    return 'Se trouve sur le stockage monté $path. D’autres systèmes l’utilisent peut-être aussi.';
  }

  @override
  String fmStorageShared(String path) {
    return 'Se trouve sur le stockage réseau $path. Toute modification est visible par tous ceux qui l’utilisent.';
  }

  @override
  String fmSwitchServer(String name) {
    return 'Passer à $name';
  }

  @override
  String get fmSwitchServerBody =>
      'Ce système appartient à un autre serveur Proxmox. Le changement ferme les dossiers ouverts, les transferts et les sessions de terminal.';

  @override
  String fmSwitchServerTitle(String name) {
    return 'Passer à $name ?';
  }

  @override
  String get fmSystemsUnknown => 'Les systèmes apparaissent ici dès que l’app s’est connectée à ce serveur.';

  @override
  String fmTabCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count onglets', one: '$count onglet');
    return '$_temp0';
  }

  @override
  String fmTabOf(String folder, String host) {
    return '$folder sur $host';
  }

  @override
  String get fmTabs => 'Dossiers ouverts';

  @override
  String get fmTarget => 'Pointe vers';

  @override
  String get fmTerminalHere => 'Terminal dans ce dossier';

  @override
  String get fmTerminalHereNot =>
      'Le nom de ce dossier n’est pas sûr pour une commande. Ouvrez le terminal et allez-y à la main.';

  @override
  String fmTerminalOf(String name) {
    return 'Terminal de $name';
  }

  @override
  String fmTimeLeft(String time) {
    return 'reste $time';
  }

  @override
  String get fmTitle => 'Fichiers';

  @override
  String get fmToTrash => 'Mettre à la corbeille';

  @override
  String get fmToTrashHint => 'Peut être restauré. Occupe la même place jusqu’à ce que vous vidiez la corbeille.';

  @override
  String fmTooLargeToSave(String size) {
    return 'Seuls les fichiers jusqu’à $size sont modifiables ici';
  }

  @override
  String get fmTransfers => 'Transferts';

  @override
  String fmTransfersDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transferts terminés',
      one: '$count transfert terminé',
    );
    return '$_temp0';
  }

  @override
  String fmTransfersFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count échecs', one: '$count échec');
    return '$_temp0';
  }

  @override
  String get fmTransfersHint =>
      'Gardez l’app ouverte pendant un transfert. Ce qui est interrompu peut reprendre plus tard, même après un redémarrage.';

  @override
  String get fmTransfersOk => 'Sans erreur';

  @override
  String fmTransfersOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transferts en cours',
      one: '$count transfert en cours',
    );
    return '$_temp0';
  }

  @override
  String get fmTrash => 'Corbeille';

  @override
  String fmTrashAbout(String host) {
    return 'Corbeille de l’utilisateur connecté sur $host, partagée avec le bureau s’il y en a un. Rien n’y est supprimé tout seul.';
  }

  @override
  String get fmTrashEmpty => 'La corbeille est vide';

  @override
  String get fmTrashEmptyDo => 'Vider la corbeille';

  @override
  String get fmTrashEmptyTitle => 'Vider la corbeille ?';

  @override
  String fmTrashFrom(String folder) {
    return 'de $folder';
  }

  @override
  String get fmTrashNoTitle => 'Pas de corbeille possible ici';

  @override
  String get fmTrashNotPrivate =>
      'L’app ne peut pas y tenir une corbeille à l’abri des autres utilisateurs. Vous pouvez seulement supprimer définitivement.';

  @override
  String get fmTrashOtherDisk =>
      'Cela se trouve sur un partage réseau ou un système de fichiers sans corbeille. Le déplacer reviendrait à tout copier. Vous pouvez seulement supprimer définitivement.';

  @override
  String get fmTrashPurgeBody => 'Suppression définitive, impossible à annuler.';

  @override
  String get fmTrashRestore => 'Restaurer';

  @override
  String fmTrashRestored(String folder, String name) {
    return '$name est de retour dans $folder';
  }

  @override
  String fmTrashStays(int count) {
    return 'Restent, impossibles à supprimer d’ici : $count';
  }

  @override
  String fmTrashed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments mis à la corbeille',
      one: '$count élément mis à la corbeille',
    );
    return '$_temp0';
  }

  @override
  String get fmTwoPanes => 'Deux fenêtres';

  @override
  String get fmType => 'Type';

  @override
  String get fmUndo => 'Annuler la saisie';

  @override
  String fmUnfit(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n noms sont impossibles là-bas et ont été ignorés',
      one: '1 nom est impossible là-bas et a été ignoré',
    );
    return '$_temp0';
  }

  @override
  String get fmUnpin => 'Désépingler';

  @override
  String get fmUnreadableName =>
      'L’app ne peut pas représenter ce nom exactement. Par sécurité, elle ne change rien ici ; utilisez le terminal.';

  @override
  String get fmUnsaved => 'Non enregistré';

  @override
  String get fmUnsavedBody => 'Vos modifications de ce fichier ne sont pas enregistrées.';

  @override
  String get fmUnsavedTitle => 'Abandonner les modifications ?';

  @override
  String get fmUpload => 'Importer depuis le téléphone';

  @override
  String get fmVerified => 'vérifié';

  @override
  String get fmVerifyUploads => 'Relire les envois';

  @override
  String get fmVerifyUploadsHint => 'Compare ce qui est arrivé avec le fichier. Consomme encore autant de données.';

  @override
  String fmVerifying(String amount) {
    return 'Vérification de $amount';
  }

  @override
  String get fmVersionLoad => 'Charger dans l’éditeur';

  @override
  String get fmVersionLoaded => 'Chargée dans l’éditeur. Enregistrez pour l’utiliser.';

  @override
  String get fmVersions => 'Versions précédentes';

  @override
  String get fmVersionsHint =>
      'Ce sont des fichiers cachés à côté de l’original, lisibles seulement par son propriétaire. L’app ne les supprime jamais d’elle-même.';

  @override
  String fmVersionsOf(String name) {
    return 'Versions précédentes de $name';
  }

  @override
  String get fmView => 'Affichage';

  @override
  String get fmWaiting => 'En attente';

  @override
  String fmWaitingAt(int n) {
    return 'En attente, place $n';
  }

  @override
  String get fmWorldWritable => 'Tout utilisateur du système pourrait le modifier.';

  @override
  String get fmWrapLines => 'Renvoyer les longues lignes à la ligne';

  @override
  String get fmWrite => 'Écrire';

  @override
  String get forget => 'Oublier';

  @override
  String get forgetCertificateBody =>
      'À la prochaine connexion, il vous sera de nouveau demandé d’examiner le certificat.';

  @override
  String get forgetCertificateTitle => 'Oublier le certificat ?';

  @override
  String fragmentation(String value) {
    return 'Fragmentation $value';
  }

  @override
  String freeOf(String free, String total) {
    return '$free libres sur $total';
  }

  @override
  String freeRam(String free) {
    return '$free de RAM libre';
  }

  @override
  String get fromUrlTab => 'Par URL';

  @override
  String get fullClone => 'Complet';

  @override
  String get fullCloneHint => 'Copie indépendante de tous les disques ; nécessite tout l’espace disque.';

  @override
  String get gatewayOptional => 'Passerelle (facultative)';

  @override
  String get general => 'Général';

  @override
  String growDisk(String disk) {
    return 'Agrandir $disk';
  }

  @override
  String get growDiskAction => 'Agrandir le disque';

  @override
  String get guestAgent => 'Agent invité QEMU';

  @override
  String get guestAgentHint => 'À activer si vous installez qemu-guest-agent dans la VM';

  @override
  String guestDeleted(String name) {
    return 'Instance $name supprimée';
  }

  @override
  String get guideHint =>
      'L’app ne fait que saisir la commande. C’est vous qui la validez avec Entrée et qui répondez aux éventuelles questions.';

  @override
  String get guideInsert => 'Insérer';

  @override
  String get guideNext => 'Étape suivante';

  @override
  String get guidePrevious => 'Étape précédente';

  @override
  String get hapticsHint => 'Brèves vibrations lors des actions et des confirmations';

  @override
  String get hapticsTitle => 'Retour haptique';

  @override
  String get hardware => 'Matériel';

  @override
  String get healthCritical => 'Critique';

  @override
  String get healthGood => 'Bon';

  @override
  String get healthUnknown => 'Inconnu';

  @override
  String get healthWarning => 'Avertissement';

  @override
  String get healthy => 'Sain';

  @override
  String get hidePassword => 'Masquer';

  @override
  String get historyAverage => 'Moyenne';

  @override
  String historyClusterSource(String step) {
    return 'Données RRD Proxmox de tous les nœuds en ligne, moyennées sur $step.';
  }

  @override
  String get historyCpu => 'Utilisation CPU';

  @override
  String get historyDay => 'Jour';

  @override
  String get historyHour => 'Heure';

  @override
  String get historyIn => 'Entrant';

  @override
  String get historyLatest => 'Actuel';

  @override
  String get historyMemory => 'Utilisation mémoire';

  @override
  String historyMemoryOf(String used, String total) {
    return '$used sur $total';
  }

  @override
  String get historyMonth => 'Mois';

  @override
  String get historyNetwork => 'Trafic réseau';

  @override
  String get historyNoData => 'Proxmox n’a pas encore de données pour cette période.';

  @override
  String get historyOpen => 'Ouvrir l’historique';

  @override
  String get historyOut => 'Sortant';

  @override
  String get historyPeak => 'Pic';

  @override
  String historySource(String node, String step) {
    return 'Données RRD Proxmox de $node, moyennées sur $step.';
  }

  @override
  String get historyTitle => 'Historique';

  @override
  String get historyWeek => 'Semaine';

  @override
  String get historyYear => 'Année';

  @override
  String get hostname => 'Nom d’hôte';

  @override
  String get hostnameHint => 'par ex. web-01';

  @override
  String get ifaceBond => 'Bond';

  @override
  String get ifaceBridge => 'Pont';

  @override
  String get ifaceBridgeVlanAware => 'Pont, gère les VLAN';

  @override
  String ifaceGateway(String address) {
    return 'passerelle $address';
  }

  @override
  String get ifaceInactive => 'Inactive';

  @override
  String ifaceOn(String device) {
    return 'sur $device';
  }

  @override
  String get ifacePending => 'En attente';

  @override
  String get ifacePort => 'Port réseau';

  @override
  String ifacePorts(String ports) {
    return 'ports $ports';
  }

  @override
  String get ifaceThisApp => 'Cette application';

  @override
  String ifaceVlan(String id) {
    return 'VLAN $id';
  }

  @override
  String get inactive => 'Inactif';

  @override
  String get includeRam => 'Inclure la RAM';

  @override
  String get includeRamHint =>
      'Enregistre l’état en cours d’exécution ; plus long et nécessite de l’espace pour la RAM';

  @override
  String get increase => 'Augmenter';

  @override
  String get instance => 'Instance';

  @override
  String instanceNotFound(int vmid) {
    return 'Instance $vmid introuvable';
  }

  @override
  String get instances => 'Instances';

  @override
  String interfaceRemoved(String key) {
    return '$key retirée';
  }

  @override
  String interfaceSaved(String key) {
    return '$key enregistrée';
  }

  @override
  String get invalidNumber => 'Nombre invalide';

  @override
  String ioWait(String value) {
    return 'Attente E/S $value';
  }

  @override
  String get ipAddressCidr => 'Adresse/préfixe';

  @override
  String ipNone(String family) {
    return 'sans $family';
  }

  @override
  String get ipOff => 'Aucune';

  @override
  String get ipStatic => 'Statique';

  @override
  String get isoImage => 'Image ISO';

  @override
  String get jobRunNotFound => 'Aucune exécution trouvée';

  @override
  String get jobRunUnknown => 'Non attribuable';

  @override
  String get jobRunUnknownHint =>
      'La dernière exécution n’est affichée que si elle peut être attribuée à ce job sans ambiguïté (planification quotidienne ou hebdomadaire).';

  @override
  String get keepDaily => 'Quotidiennes';

  @override
  String get keepHourly => 'Horaires';

  @override
  String get keepLast => 'Dernières';

  @override
  String get keepMonthly => 'Mensuelles';

  @override
  String get keepSecretHint => 'Laissez vide pour conserver la valeur enregistrée';

  @override
  String get keepWeekly => 'Hebdomadaires';

  @override
  String get keepYearly => 'Annuelles';

  @override
  String get languageSystem => 'Langue du système';

  @override
  String get languageTitle => 'Langue';

  @override
  String lastBackupAt(String time) {
    return 'Dernière sauvegarde : $time';
  }

  @override
  String get legalese => '© Contributeurs GATGET · Apache License 2.0';

  @override
  String get licenses => 'Licences open source';

  @override
  String get linkedClone => 'Lié';

  @override
  String get linkedCloneHint =>
      'Partage les disques du modèle ; rapide et peu volumineux, mais le modèle doit être conservé.';

  @override
  String get linkedCloneOnlyTemplates => 'Les clones liés ne sont possibles qu’à partir de modèles.';

  @override
  String get load => 'Utilisation';

  @override
  String loadAverage(String values) {
    return 'Charge $values';
  }

  @override
  String get loadFailed => 'Impossible de charger les données depuis le serveur.';

  @override
  String get lockAfterTitle => 'Verrouiller après';

  @override
  String get lockFailed => 'Non déverrouillé. Veuillez réessayer.';

  @override
  String get lockImmediately => 'Immédiatement';

  @override
  String get lockReason => 'Déverrouiller GATGET Node';

  @override
  String get lockReasonDisable => 'Confirmez pour désactiver le verrouillage de l’app';

  @override
  String get lockReasonEnable => 'Confirmez pour activer le verrouillage de l’app';

  @override
  String get lockSubtitle => 'Déverrouillez avec l’empreinte, le visage ou le code de l’appareil.';

  @override
  String get lockTitle => 'GATGET Node est verrouillé';

  @override
  String get lockUnlock => 'Déverrouiller';

  @override
  String locked(String lock) {
    return 'Verrouillée : $lock';
  }

  @override
  String lockedAs(String lock) {
    return 'verrouillée : $lock';
  }

  @override
  String get login => 'S’identifier';

  @override
  String loginTitle(String name) {
    return 'S’identifier sur $name';
  }

  @override
  String get lxcNetLiveHint => 'Les modifications réseau des conteneurs en marche s’appliquent immédiatement.';

  @override
  String get lxcSnapshotHint =>
      'Les instantanés de conteneurs nécessitent un stockage qui les prend en charge (par ex. ZFS, LVM-thin, Ceph). Les instantanés ne remplacent pas les sauvegardes.';

  @override
  String get machine => 'Type de machine';

  @override
  String get manageServers => 'Gérer les serveurs';

  @override
  String get memory => 'Mémoire';

  @override
  String minutesLong(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count minutes', one: '$count minute');
    return '$_temp0';
  }

  @override
  String missingPrivilege(String privilege) {
    return 'Votre compte n’a pas la permission $privilege.';
  }

  @override
  String mntAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count systèmes nécessitent une maintenance',
      one: '1 système nécessite une maintenance',
    );
    return '$_temp0';
  }

  @override
  String get mntAvailable => 'Mises à jour disponibles';

  @override
  String get mntBackupChecking => 'Recherche de la dernière sauvegarde…';

  @override
  String get mntBackupFirst => 'Sauvegarder d’abord';

  @override
  String get mntBackupLastFailed => 'La dernière sauvegarde a échoué.';

  @override
  String get mntBackupNone => 'Aucune sauvegarde trouvée.';

  @override
  String mntBackupOld(String when) {
    return 'Dernière sauvegarde : $when – pas très récente';
  }

  @override
  String mntBackupRecent(String when) {
    return 'Dernière sauvegarde : $when';
  }

  @override
  String get mntBackupSpace =>
      'Le stockage de sauvegarde est bientôt plein. Une sauvegarde de plus risque de ne pas tenir.';

  @override
  String get mntBackupUnknown => 'L’état des sauvegardes n’a pas pu être lu.';

  @override
  String get mntBrokenBlock => 'Une installation précédente n’a pas été menée à terme. Terminez-la d’abord.';

  @override
  String get mntBrokenPackages => 'Paquets incomplètement installés';

  @override
  String get mntBrokenPackagesHint =>
      'Certains paquets ne sont installés qu’à moitié ou ne sont pas configurés. Il faut corriger cela avant toute autre mise à jour.';

  @override
  String mntBusy(String program) {
    return 'Le gestionnaire de paquets est occupé ($program). L’app attend qu’il se libère et ne supprime jamais son verrou.';
  }

  @override
  String get mntCertAutoHint =>
      'Proxmox renouvelle normalement ce certificat lui-même. Si ce n’est pas le cas, consultez la liste des tâches du nœud.';

  @override
  String get mntCertCustomHint =>
      'Il s’agit de votre propre certificat. Renouvelez-le de la même façon que vous l’avez installé (par exemple via ACME) ; cette application vous demandera ensuite de confirmer le nouveau.';

  @override
  String mntCertExpired(String date) {
    return 'Expiré le $date';
  }

  @override
  String get mntCertUnknown => 'Validité inconnue';

  @override
  String mntCertValid(String date) {
    return 'Valable jusqu’au $date';
  }

  @override
  String get mntCertificate => 'Certificat de l’interface web';

  @override
  String get mntCertificates => 'Certificats des nœuds';

  @override
  String get mntCertificatesHint => 'Vérifiez leur durée de validité';

  @override
  String get mntCertificatesIntro =>
      'Proxmox renouvelle ses propres certificats à temps. N’intervenez que si l’un d’eux va bientôt expirer.';

  @override
  String get mntCertificatesTrusted => 'Empreintes acceptées par cette application';

  @override
  String get mntChangelog => 'Voir les modifications';

  @override
  String get mntChangelogUnavailable => 'Aucun journal des modifications disponible pour ce paquet.';

  @override
  String get mntCheck => 'Rechercher des mises à jour';

  @override
  String get mntCheckAgain => 'Vérifier à nouveau';

  @override
  String mntCheckAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vérifier $count systèmes',
      one: 'Vérifier $count système',
    );
    return '$_temp0';
  }

  @override
  String get mntCheckFailed => 'La dernière vérification a échoué';

  @override
  String get mntCheckFailedHint => 'Vérifiez à nouveau pour en voir la raison.';

  @override
  String mntCheckedAt(String when) {
    return 'Vérifié : $when';
  }

  @override
  String get mntChecking => 'Recherche de mises à jour…';

  @override
  String mntCheckingAll(int done, int total) {
    return 'Vérifiés : $done sur $total';
  }

  @override
  String mntChecksBlocked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count points empêchent la mise à niveau',
      one: '$count point empêche la mise à niveau',
    );
    return '$_temp0';
  }

  @override
  String mntChecksOk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contrôles réussis',
      one: '$count contrôle réussi',
    );
    return '$_temp0';
  }

  @override
  String get mntChecksPassed => 'Tous les contrôles sont réussis';

  @override
  String mntChecksWarnings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count points à noter',
      one: '$count point à noter',
    );
    return '$_temp0';
  }

  @override
  String get mntCkBackports => 'Les backports sont actifs';

  @override
  String get mntCkBackportsHint =>
      'Les paquets issus des backports peuvent gêner. Désactivez ce dépôt pour la mise à niveau.';

  @override
  String get mntCkBackup => 'Sauvegarde des dernières 24 heures';

  @override
  String get mntCkBackupHint => 'Sans sauvegarde récente et réussie, aucun retour en arrière n’est possible.';

  @override
  String get mntCkBootSpace => 'Espace libre sur /boot';

  @override
  String get mntCkBusy => 'Gestionnaire de paquets occupé';

  @override
  String get mntCkContainer => 'Proxmox peut faire tourner la nouvelle version en conteneur';

  @override
  String mntCkContainerBad(String version) {
    return 'Le paquet pve-container $version de votre nœud ne connaît pas encore cette version. Le conteneur risque de ne plus démarrer ensuite. Mettez d’abord le nœud à jour.';
  }

  @override
  String get mntCkContainerUnknown =>
      'La version de pve-container n’a pas pu être lue. Assurez-vous que le nœud est à jour.';

  @override
  String get mntCkExcluded => 'Données hors sauvegarde';

  @override
  String get mntCkExcludedHint =>
      'Ces volumes ne figurent dans aucune sauvegarde. Sauvegardez séparément les données importantes qu’ils contiennent.';

  @override
  String mntCkFailedUnits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count services en échec',
      one: '$count service en échec',
    );
    return '$_temp0';
  }

  @override
  String mntCkForeign(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paquets sans dépôt',
      one: '$count paquet sans dépôt',
    );
    return '$_temp0';
  }

  @override
  String get mntCkForeignHint => 'Installés à la main ou résiduels. Ils ne sont pas mis à niveau.';

  @override
  String mntCkHeld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paquets figés',
      one: '$count paquet figé',
    );
    return '$_temp0';
  }

  @override
  String get mntCkHeldHint => 'Les paquets figés restent à l’ancienne version et peuvent bloquer la mise à niveau.';

  @override
  String get mntCkNesting => 'Option de conteneur « Nesting »';

  @override
  String get mntCkNestingHint =>
      'Les versions récentes ont besoin de « Nesting » dans les conteneurs non privilégiés, sinon certains services ne démarrent pas. Activez-le dans les options du conteneur.';

  @override
  String get mntCkNoBroken => 'Aucun paquet incomplet';

  @override
  String get mntCkNoHeld => 'Aucun paquet figé';

  @override
  String get mntCkNoThirdParty => 'Aucun dépôt tiers';

  @override
  String get mntCkNotVerified => 'Sauvegarde non vérifiée';

  @override
  String get mntCkNotVerifiedHint =>
      'Seul Proxmox Backup Server peut vérifier les archives. Une restauration de test permet d’en avoir la certitude.';

  @override
  String mntCkPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mises à jour normales en attente',
      one: '$count mise à jour normale en attente',
    );
    return '$_temp0';
  }

  @override
  String get mntCkPendingHint => 'Installez d’abord les mises à jour normales.';

  @override
  String get mntCkRebootHint => 'Redémarrez le système avant la mise à niveau.';

  @override
  String get mntCkRoot => 'Droits root';

  @override
  String get mntCkServices => 'Programmes ayant leur propre procédure de mise à niveau';

  @override
  String get mntCkServicesHint =>
      'Les bases de données et les environnements d’exécution changent souvent de version majeure. Lisez d’abord leurs notes de mise à niveau.';

  @override
  String get mntCkSources => 'Dépôts de la distribution';

  @override
  String mntCkSourcesMixed(String names) {
    return 'Des dépôts d’une autre version sont actifs : $names';
  }

  @override
  String get mntCkSourcesNone => 'Aucun dépôt de la distribution n’est actif.';

  @override
  String get mntCkSpace => 'Espace disque libre';

  @override
  String get mntCkSpaceUnknown => 'Impossible à déterminer.';

  @override
  String mntCkSpaceValue(String free, String needed) {
    return '$free libres, $needed recommandés';
  }

  @override
  String get mntCkSystem => 'Version de départ prise en charge';

  @override
  String get mntCkSystemBad => 'Le système n’est plus à la version dont part cette mise à niveau.';

  @override
  String mntCkThirdParty(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dépôts tiers',
      one: '$count dépôt tiers',
    );
    return '$_temp0';
  }

  @override
  String get mntCkThirdPartyHint =>
      'Vérifiez s’ils proposent déjà des paquets pour la nouvelle version. Sinon, désactivez-les avant la mise à niveau.';

  @override
  String get mntCkUpToDate => 'Toutes les mises à jour normales sont installées';

  @override
  String get mntCkVerified => 'Sauvegarde vérifiée';

  @override
  String get mntCkVerifyFailed => 'La vérification de la sauvegarde a échoué';

  @override
  String get mntConsoleOnlyHint =>
      'Sur ce système, seul le gestionnaire de paquets affiche tout ce qui va changer, y compris les paquets supprimés et les nouvelles clés de signature. Vous confirmez dans la console :';

  @override
  String get mntConsoleOnlyTitle => 'Installer dans la console';

  @override
  String mntConsoleTab(String name) {
    return 'Mise à niveau $name';
  }

  @override
  String get mntDetails => 'Détails';

  @override
  String mntDownloadSize(String size) {
    return '$size à télécharger';
  }

  @override
  String mntDuration(String duration) {
    return 'Durée : $duration';
  }

  @override
  String get mntFailInterruptedBefore => 'Une installation précédente a été interrompue et doit d’abord être terminée.';

  @override
  String get mntFailLocked =>
      'Un autre programme utilisait le gestionnaire de paquets. Réessayez quand il aura terminé.';

  @override
  String get mntFailNetwork =>
      'Les paquets n’ont pas pu être téléchargés. Vérifiez le réseau et les dépôts de paquets du système.';

  @override
  String get mntFailNoSpace => 'Le disque est plein. Libérez de l’espace, puis vérifiez à nouveau.';

  @override
  String get mntFailPackage => 'Un paquet n’a pas pu être installé. La sortie indique lequel.';

  @override
  String get mntFilterAll => 'Tous';

  @override
  String get mntFilterEmpty => 'Aucun système correspondant.';

  @override
  String get mntFilterKind => 'Filtrer par type';

  @override
  String get mntFilterOutdated => 'Ancienne version';

  @override
  String get mntFilterProblems => 'Problèmes';

  @override
  String get mntFilterRestart => 'Redémarrage';

  @override
  String get mntFilterUpdates => 'Mises à jour';

  @override
  String mntFreeSpaceOn(String mount) {
    return 'Libre sur $mount';
  }

  @override
  String get mntGiveUp => 'Ne plus vérifier';

  @override
  String get mntGiveUpHint =>
      'Cela ne change rien sur le système : une installation en cours se poursuit. À utiliser si le système a été restauré, remplacé ou supprimé.';

  @override
  String get mntGiveUpTitle => 'Ne plus vérifier le résultat ?';

  @override
  String get mntGuided => 'Mettre à jour en série';

  @override
  String get mntGuidedContinue => 'Continuer quand même';

  @override
  String get mntGuidedDone => 'Tous les systèmes sont traités';

  @override
  String get mntGuidedDoneHint =>
      'Les redémarrages ne sont jamais automatiques. La vue d’ensemble indique quels systèmes en ont besoin.';

  @override
  String get mntGuidedFinish => 'Terminer';

  @override
  String get mntGuidedHint =>
      'L’app traite les systèmes un par un. Vous confirmez chaque installation ; si l’une échoue, l’app s’arrête là.';

  @override
  String mntGuidedInstall(String name) {
    return 'Vérifier et mettre à jour $name';
  }

  @override
  String mntGuidedNext(String name) {
    return 'Continuer avec $name';
  }

  @override
  String get mntGuidedSkip => 'Ignorer';

  @override
  String get mntGuidedSkipped => 'Ignoré';

  @override
  String mntGuidedStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Commencer avec $count systèmes',
      one: 'Commencer avec $count système',
    );
    return '$_temp0';
  }

  @override
  String get mntGuidedStopped =>
      'Cette mise à jour n’a pas abouti. Examinez le problème avant de passer au système suivant.';

  @override
  String get mntGuidedTitle => 'Maintenance guidée';

  @override
  String get mntGuidedWaiting => 'En attente du résultat…';

  @override
  String get mntHeld => 'Figés par vous';

  @override
  String get mntHistory => 'Historique des mises à jour';

  @override
  String get mntHistoryEmpty => 'Aucune mise à jour installée avec l’app pour l’instant.';

  @override
  String get mntHistoryNote => 'Affiche les mises à jour lancées avec cette application sur cet appareil.';

  @override
  String get mntImpact => 'À quoi s’attendre';

  @override
  String get mntImpactDuration => 'En général de 15 à 60 minutes, davantage sur des disques lents.';

  @override
  String get mntImpactLxc => 'Le conteneur partage le noyau du nœud ; aucun noyau n’est remplacé.';

  @override
  String get mntImpactNoWayBack => 'Le seul retour en arrière possible est de restaurer la sauvegarde.';

  @override
  String get mntImpactQuestions =>
      'Le gestionnaire de paquets pose des questions, par exemple sur les fichiers de configuration modifiés. Vous décidez dans la console.';

  @override
  String get mntImpactServices => 'Des services s’arrêtent et redémarrent pendant la mise à niveau.';

  @override
  String get mntImpactVm => 'Un nouveau noyau est installé et nécessite un redémarrage à la fin.';

  @override
  String get mntIncomplete => 'Réponse incomplète';

  @override
  String get mntIncompleteHint =>
      'La réponse du système a été tronquée. C’est pourquoi rien n’est indiqué comme étant à jour. Réessayez.';

  @override
  String get mntIndexAge => 'Date des listes de paquets';

  @override
  String get mntInstall => 'Installer les mises à jour…';

  @override
  String get mntInstallConfigNote => 'Les fichiers de configuration que vous avez modifiés restent inchangés.';

  @override
  String get mntInstallNodeNote => 'Vos instances restent en marche. Le nœud n’est pas redémarré automatiquement.';

  @override
  String get mntInstallNow => 'Installer maintenant';

  @override
  String get mntInstallServicesNote =>
      'Des services peuvent redémarrer brièvement. Le système lui-même n’est pas redémarré.';

  @override
  String mntInstallTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Installer $count mises à jour ?',
      one: 'Installer $count mise à jour ?',
    );
    return '$_temp0';
  }

  @override
  String get mntInstalledVersion => 'Version installée';

  @override
  String get mntJobFailed => 'Échec de l’installation';

  @override
  String get mntJobInterrupted => 'Installation interrompue';

  @override
  String get mntJobInterruptedHint =>
      'Le système a redémarré ou l’installation a été arrêtée avant la fin. Vérifiez le système.';

  @override
  String get mntJobLost => 'Résultat impossible à déterminer';

  @override
  String get mntJobLostHint =>
      'L’installation a pu s’exécuter entièrement, partiellement ou pas du tout. Vérifiez le système avant de relancer une installation.';

  @override
  String get mntJobNotStarted => 'L’installation n’a pas démarré';

  @override
  String get mntJobNotStartedHint => 'La demande n’est jamais parvenue au système. Rien n’a été installé.';

  @override
  String get mntJobOtherServer => 'Cela concerne un autre serveur que le serveur actif.';

  @override
  String get mntJobPlanChanged => 'Les mises à jour ont changé';

  @override
  String get mntJobPlanChangedHint =>
      'De nouvelles versions de paquets sont apparues après votre confirmation. Rien n’a été installé. Vérifiez à nouveau.';

  @override
  String get mntJobRunning => 'Installation des mises à jour en cours';

  @override
  String get mntJobRunningHint =>
      'L’installation s’exécute sur le système lui-même. Elle se poursuit si vous fermez l’app ou perdez la connexion.';

  @override
  String get mntJobSucceeded => 'Mises à jour installées';

  @override
  String get mntJobSucceededHint => 'Le gestionnaire de paquets a terminé sans erreur.';

  @override
  String get mntJobUnknown => 'Résultat encore inconnu';

  @override
  String get mntJobUnknownHint =>
      'On ne sait pas si l’installation a démarré. L’app vérifiera dès que le système répondra et ne la relancera pas.';

  @override
  String get mntJobWrongSystem => 'Mauvais système';

  @override
  String get mntJobWrongSystemHint => 'Ce système n’est pas celui que vous avez vérifié. Rien n’a été installé.';

  @override
  String get mntKeptBack => 'Non installés pour l’instant';

  @override
  String mntKeptConfigs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers de configuration conservés',
      one: '$count fichier de configuration conservé',
    );
    return '$_temp0';
  }

  @override
  String get mntKeptConfigsHint =>
      'Les paquets contenaient de nouvelles versions, mais vos fichiers avaient été modifiés et restent actifs. Les nouveaux se trouvent à côté :';

  @override
  String get mntKindNode => 'Nœud Proxmox';

  @override
  String get mntKindSsh => 'Hôte SSH';

  @override
  String mntLastContact(String time) {
    return 'dernier contact à $time';
  }

  @override
  String get mntLinkFailed => 'Non associé';

  @override
  String get mntLinkVerifying => 'Vérification de l’identité de la machine…';

  @override
  String mntLinked(String host, String name) {
    return '$host associé à $name';
  }

  @override
  String mntMinutes(int count) {
    return '$count min';
  }

  @override
  String get mntMore => 'Autres opérations';

  @override
  String get mntNewVersion => 'Nouvelle version';

  @override
  String get mntNoConsole => 'L’app n’a pas de console pour ce système. Exécutez les étapes dans un autre terminal.';

  @override
  String get mntNoContact => 'Pas de connexion au système';

  @override
  String get mntNoContactHint =>
      'Cela ne dit rien de la mise à jour : elle continue sur le système. L’affichage reprendra dès que la connexion sera rétablie.';

  @override
  String get mntNoSpaceBlock => 'Pas assez d’espace disque libre pour ces mises à jour.';

  @override
  String get mntNotStarted => 'Rien n’a été installé';

  @override
  String get mntNotStartedCheckAgain => 'La liste des mises à jour est obsolète. Vérifiez d’abord à nouveau.';

  @override
  String get mntNotStartedInProgress => 'Une autre mise à jour ou vérification de ce système est encore en cours.';

  @override
  String get mntNotStartedRefused =>
      'Le système n’a pas pu lancer l’installation, par exemple parce que son disque est plein ou en lecture seule.';

  @override
  String get mntNotStartedWrongSystem =>
      'Le système qui a répondu n’est pas celui que vous avez vérifié. Vérifiez à nouveau avant d’installer.';

  @override
  String get mntNothingToInstall => 'Tout est à jour.';

  @override
  String get mntOpenConsole => 'Ouvrir la console';

  @override
  String get mntOrigin => 'Origine';

  @override
  String get mntOutput => 'Sortie';

  @override
  String get mntPackageManager => 'Gestionnaire de paquets';

  @override
  String mntPackageNew(String version) {
    return 'Nouveau : $version';
  }

  @override
  String get mntPackageRemoved => 'Sera supprimé';

  @override
  String mntPackages(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count paquets', one: '$count paquet');
    return '$_temp0';
  }

  @override
  String get mntPhaseChecking => 'Vérification du résultat';

  @override
  String get mntPhaseDownloading => 'Téléchargement';

  @override
  String get mntPhaseInstalling => 'Installation';

  @override
  String get mntPhaseStarting => 'Démarrage';

  @override
  String get mntPhaseVerifying => 'Vérification du système et des mises à jour';

  @override
  String get mntPlanFailed =>
      'Le gestionnaire de paquets n’a pas pu calculer les mises à jour ; rien ne peut donc être installé ici.';

  @override
  String get mntProblemAgentDisabled => 'Agent invité désactivé';

  @override
  String get mntProblemAgentDisabledHint =>
      'L’app accède aux VM via l’agent invité QEMU. Installez-le dans la VM, activez-le dans les options de la VM et redémarrez-la – ou associez un hôte SSH.';

  @override
  String get mntProblemAgentExec => 'L’agent invité n’autorise pas les commandes';

  @override
  String get mntProblemAgentExecHint =>
      'L’agent invité de la VM est configuré pour refuser les commandes. Modifiez ce réglage dans la VM ou associez un hôte SSH.';

  @override
  String get mntProblemAgentForbidden => 'Permission manquante pour l’agent invité';

  @override
  String get mntProblemAgentForbiddenHint =>
      'Votre compte n’est pas autorisé à exécuter des commandes via l’agent invité. Proxmox VE 9 exige VM.GuestAgent.Unrestricted, la version 8 VM.Monitor. Vous pouvez aussi associer un hôte SSH.';

  @override
  String get mntProblemAgentNotRunning => 'L’agent invité ne répond pas';

  @override
  String get mntProblemAgentNotRunningHint =>
      'L’agent invité est activé, mais il ne tourne pas dans la VM. Installez-le ou démarrez-le dans celle-ci (paquet qemu-guest-agent) – ou associez un hôte SSH.';

  @override
  String get mntProblemMissing => 'Instance introuvable';

  @override
  String get mntProblemMissingHint =>
      'Le nœud ne connaît pas cette instance. Elle a peut-être été déplacée ou supprimée.';

  @override
  String get mntProblemNoShell => 'Aucun shell utilisable';

  @override
  String get mntProblemNoShellHint =>
      'Le système n’a pas de shell Linux utilisable par l’app. C’est normal pour Windows et les appliances fermées.';

  @override
  String get mntProblemNotLinked => 'Accès au nœud manquant';

  @override
  String get mntProblemNotLinkedHint =>
      'Les conteneurs sont mis à jour via leur nœud. Configurez l’accès une fois, il vaut pour tous.';

  @override
  String get mntProblemNotRoot => 'Droits root manquants';

  @override
  String get mntProblemNotRootHint =>
      'Les mises à jour nécessitent les droits root. Connectez-vous en tant que root ou autorisez l’utilisateur à employer sudo sans mot de passe sur le système.';

  @override
  String get mntProblemSignIn => 'Authentification requise';

  @override
  String get mntProblemSignInHint =>
      'Le mot de passe ou la phrase secrète de l’hôte SSH n’est pas enregistré. Identifiez-vous pour continuer.';

  @override
  String get mntProblemStopped => 'À l’arrêt';

  @override
  String get mntProblemStoppedHint =>
      'Les mises à jour ne peuvent être vérifiées que lorsque l’instance est en marche. L’app ne la démarre pas d’elle-même.';

  @override
  String get mntProblemWindows => 'Windows n’est pas pris en charge';

  @override
  String get mntProblemWindowsHint =>
      'Windows n’offre aucun moyen officiel fiable d’installer des mises à jour via l’agent invité. Utilisez Windows Update dans la VM.';

  @override
  String get mntProblemWrongMachine => 'C’est une autre machine';

  @override
  String get mntProblemWrongMachineHint =>
      'Rien ne prouve que l’hôte SSH est bien ce système ; aucune action n’y est donc effectuée. Choisissez le bon hôte.';

  @override
  String get mntPveAllBackedUp => 'Chaque instance a une sauvegarde';

  @override
  String get mntPveChecking => 'Le nœud exécute la liste de contrôle officielle…';

  @override
  String get mntPveGuide => 'Guide officiel';

  @override
  String get mntPveIncomplete =>
      'La liste de contrôle n’est pas allée jusqu’au bout. L’absence de problèmes ne prouve donc rien.';

  @override
  String mntPveNoBackup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instances sans sauvegarde',
      one: '$count instance sans sauvegarde',
    );
    return '$_temp0';
  }

  @override
  String get mntPveNoTool =>
      'Votre version de Proxmox ne contient pas de liste de contrôle pour une prochaine version majeure. Il n’y a donc rien à préparer pour le moment.';

  @override
  String get mntPveNotAutomated =>
      'L’app n’effectue volontairement pas cette mise à niveau : si elle échoue, toutes les instances sont hors ligne. Suivez le guide officiel, de préférence avec un accès direct à la machine.';

  @override
  String get mntPveReadiness => 'Prochaine version de Proxmox';

  @override
  String get mntPveReadinessHint => 'Exécute la liste de contrôle officielle, ne modifie rien';

  @override
  String mntPveResult(String tool) {
    return 'Résultat de $tool';
  }

  @override
  String get mntRecovery => 'En cas de problème';

  @override
  String get mntRecoveryGuest =>
      'Si la mise à niveau s’interrompt, identifiez-vous de nouveau dans la console et répétez la dernière étape. Si le système ne fonctionne plus, restaurez la sauvegarde depuis la page des sauvegardes de l’instance.';

  @override
  String get mntRecoverySsh =>
      'Si la mise à niveau s’interrompt, reconnectez-vous et répétez la dernière étape. Ce système n’est pas sauvegardé par Proxmox : utilisez votre propre sauvegarde s’il ne fonctionne plus.';

  @override
  String get mntRefreshFailed =>
      'Les listes de paquets n’ont pas pu être entièrement actualisées. Les mises à jour affichées peuvent être obsolètes.';

  @override
  String mntRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mises à jour sont encore en attente',
      one: '$count mise à jour est encore en attente',
    );
    return '$_temp0';
  }

  @override
  String mntRemovals(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paquets seront supprimés : $names',
      one: '$count paquet sera supprimé : $names',
    );
    return '$_temp0';
  }

  @override
  String get mntRepairConfigure => 'Configurer les paquets en attente';

  @override
  String get mntRepairFix => 'Installer les dépendances manquantes';

  @override
  String get mntRepairOpen => 'Corriger dans la console';

  @override
  String get mntRepairTitle => 'Terminer l’installation';

  @override
  String get mntRestartBecause => 'Redémarrage dû à';

  @override
  String get mntRestartFlagged => 'Certaines mises à jour ne prennent effet qu’après un redémarrage.';

  @override
  String get mntRestartKernel => 'Un nouveau noyau ne devient actif qu’après un redémarrage.';

  @override
  String get mntRestartKernelListed =>
      'Un noyau plus récent est installé. Il est normalement utilisé après le prochain redémarrage.';

  @override
  String get mntRestartNeeded => 'Redémarrage nécessaire';

  @override
  String get mntRestartNotNeeded => 'Aucun redémarrage nécessaire';

  @override
  String get mntRestartRecommended => 'Redémarrage recommandé';

  @override
  String get mntRestartServices =>
      'Certains programmes utilisent encore des fichiers remplacés. Un redémarrage les renouvelle tous d’un coup.';

  @override
  String get mntRestartUnknown => 'Besoin de redémarrage inconnu';

  @override
  String get mntSafety => 'Filet de sécurité';

  @override
  String mntSeconds(int count) {
    return '$count s';
  }

  @override
  String get mntSecurity => 'Sécurité';

  @override
  String mntSecurityCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mises à jour de sécurité',
      one: '$count mise à jour de sécurité',
    );
    return '$_temp0';
  }

  @override
  String get mntSecurityNone => 'Aucune mise à jour de sécurité';

  @override
  String get mntSecurityUnknown => 'Mises à jour de sécurité : non déterminées';

  @override
  String mntShowAllPackages(int count) {
    return 'Tout afficher ($count)';
  }

  @override
  String get mntSignIn => 'S’identifier';

  @override
  String get mntSnapshotNote =>
      'Un instantané est un moyen supplémentaire et rapide de revenir en arrière, mais il ne remplace pas une sauvegarde : il se trouve sur le même stockage et disparaît avec lui.';

  @override
  String get mntSources => 'Dépôts de paquets';

  @override
  String get mntSourcesEnterprise =>
      'Le dépôt Enterprise est actif sans abonnement. Ses mises à jour ne peuvent pas être chargées.';

  @override
  String get mntSourcesNoProxmox => 'Aucun dépôt Proxmox n’est actif : ce nœud ne reçoit aucune mise à jour Proxmox.';

  @override
  String mntSourcesOk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dépôts actifs',
      one: '$count dépôt actif',
    );
    return '$_temp0';
  }

  @override
  String mntSpaceFreed(String size) {
    return '$size libérés';
  }

  @override
  String mntSpaceUsed(String size) {
    return '$size d’espace disque en plus';
  }

  @override
  String get mntStale => 'Vérifié il y a plus d’une semaine';

  @override
  String get mntStaleServices => 'Services avec d’anciens fichiers';

  @override
  String mntStaleServicesHint(String names) {
    return 'Ces programmes utilisent encore des fichiers remplacés, jusqu’à leur redémarrage : $names';
  }

  @override
  String mntStartedAt(String when) {
    return 'Début : $when';
  }

  @override
  String get mntStarting => 'Démarrage…';

  @override
  String get mntStatusFailed => 'Échec de la mise à jour';

  @override
  String get mntStatusNotChecked => 'Non vérifié';

  @override
  String get mntStatusProblem => 'Échec de la vérification';

  @override
  String get mntStatusRestart => 'Redémarrage nécessaire';

  @override
  String get mntStatusRunning => 'Installation en cours';

  @override
  String get mntStatusUnknownJob => 'Résultat inconnu';

  @override
  String get mntStatusUnsupported => 'Non pris en charge';

  @override
  String get mntStatusUpToDate => 'À jour';

  @override
  String get mntStepFull => 'Mise à niveau complète';

  @override
  String get mntStepHold => 'Protéger la session';

  @override
  String get mntStepHoldHint =>
      'Après une perte de connexion, exécutez de nouveau cette commande pour revenir à la même session.';

  @override
  String get mntStepInstallUpgrader => 'Installer l’outil de mise à niveau d’Ubuntu';

  @override
  String get mntStepMinimal => 'Mise à niveau minimale d’abord';

  @override
  String get mntStepRefresh => 'Actualiser les listes de paquets';

  @override
  String get mntStepRelease => 'Lancer la mise à niveau de version';

  @override
  String get mntStepSaveSources => 'Sauvegarder la liste des dépôts';

  @override
  String get mntStepSwitchSources => 'Basculer les dépôts vers la nouvelle version';

  @override
  String get mntSteps => 'Étapes de la mise à niveau';

  @override
  String get mntStepsConsoleHint =>
      'Identifiez-vous en tant que root dans la console du conteneur. La console continue de tourner sur le nœud si votre téléphone perd la connexion.';

  @override
  String get mntStepsSshHint =>
      'Sans la première étape, une session SSH se termine en même temps que votre connexion – en pleine mise à niveau.';

  @override
  String mntSumChecked(int checked, int total) {
    return 'Systèmes vérifiés : $checked sur $total';
  }

  @override
  String mntSumFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mises à jour en échec',
      one: '$count mise à jour en échec',
    );
    return '$_temp0';
  }

  @override
  String get mntSumNone => 'Aucun système vérifié pour l’instant';

  @override
  String get mntSumOk => 'Tous les systèmes vérifiés sont à jour';

  @override
  String mntSumRestart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count redémarrages nécessaires',
      one: '$count redémarrage nécessaire',
    );
    return '$_temp0';
  }

  @override
  String mntSumRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mises à jour en cours',
      one: '$count mise à jour en cours',
    );
    return '$_temp0';
  }

  @override
  String mntSumSecurity(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count avec mises à jour de sécurité',
      one: '$count avec mises à jour de sécurité',
    );
    return '$_temp0';
  }

  @override
  String mntSumUpdates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count systèmes avec mises à jour',
      one: '$count système avec mises à jour',
    );
    return '$_temp0';
  }

  @override
  String mntSupportEnded(String date) {
    return 'Plus de mises à jour de sécurité depuis $date';
  }

  @override
  String get mntSupportEndedShort => 'Prise en charge terminée';

  @override
  String mntSupportEnding(String date) {
    return 'Fin de prise en charge : $date';
  }

  @override
  String get mntSupportEndingShort => 'Fin de prise en charge proche';

  @override
  String mntSupportLts(String date) {
    return 'Prise en charge longue durée jusqu’en $date';
  }

  @override
  String get mntSupportUnknown => 'Dates de prise en charge inconnues';

  @override
  String mntSupportedUntil(String date) {
    return 'Prise en charge jusqu’en $date';
  }

  @override
  String get mntSystemGone => 'Ce système n’existe plus sur le serveur actif.';

  @override
  String get mntSystems => 'Systèmes';

  @override
  String get mntTechnicalDetails => 'Détails techniques';

  @override
  String get mntTemplateDownload => 'Télécharger la nouvelle version';

  @override
  String mntTemplateNewer(String version) {
    return 'Version $version disponible';
  }

  @override
  String get mntTemplates => 'Modèles de conteneurs';

  @override
  String get mntTemplatesCurrent => 'Vos modèles sont à jour';

  @override
  String get mntTemplatesHint => 'Rechercher des versions plus récentes';

  @override
  String get mntTemplatesIntro =>
      'Compare vos modèles téléchargés au catalogue Proxmox. Les conteneurs existants ne sont pas modifiés.';

  @override
  String get mntUnlink => 'Supprimer l’association';

  @override
  String get mntUnmanagedConsoleHint =>
      'L’app ne peut ni afficher ni installer elle-même ces paquets. Vous pouvez faire la mise à jour dans la console avec la commande habituelle :';

  @override
  String get mntUnmanagedHint =>
      'Ce système se met à jour lui-même ou n’a pas de gestionnaire de paquets connu de l’app.';

  @override
  String mntUnmanagedTitle(String os) {
    return '$os : pas de mises à jour directes';
  }

  @override
  String get mntUpdates => 'Mises à jour';

  @override
  String mntUpdatesOf(String name) {
    return 'Mises à jour · $name';
  }

  @override
  String get mntUpgradeBlocked => 'Corrigez d’abord les points marqués en rouge.';

  @override
  String get mntUpgradeChecking => 'Vérification du système…';

  @override
  String get mntUpgradeConfirmBody =>
      'Aucun retour en arrière n’est possible, sauf en restaurant la sauvegarde. Les services de ce système seront interrompus.';

  @override
  String mntUpgradeConfirmTitle(String name, String os, String version) {
    return 'Mettre $name à niveau vers $os $version ?';
  }

  @override
  String mntUpgradeDone(String os) {
    return 'Vous utilisez maintenant $os';
  }

  @override
  String get mntUpgradeDoneHint =>
      'Tous les paquets sont installés. Redémarrez le système et vérifiez vos services. Conservez la sauvegarde jusqu’à ce que tout fonctionne.';

  @override
  String get mntUpgradeIntro =>
      'Ce n’est pas une mise à jour normale : tout le système passe à une nouvelle version. L’app le vérifie et le prépare ; vous effectuez vous-même la mise à niveau dans la console.';

  @override
  String get mntUpgradeNone => 'Aucune version plus récente vers laquelle l’app connaisse un chemin sûr.';

  @override
  String get mntUpgradeStart => 'Lancer la mise à niveau guidée';

  @override
  String get mntUpgradeSubtitle => 'Nouvelle version avec contrôles et guide pas à pas';

  @override
  String mntUpgradeTo(String os, String version) {
    return 'Mise à niveau vers $os $version';
  }

  @override
  String get mntUpgradeUnfinished =>
      'La mise à niveau a commencé, mais n’est pas terminée. Poursuivez les étapes dans la console ; répéter une étape ne pose pas de problème.';

  @override
  String get mntUpgradeVerify => 'Vérifier le résultat';

  @override
  String get mntUpgrades => 'Montées de version';

  @override
  String mntUpgradesEnded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count systèmes sans prise en charge',
      one: '1 système sans prise en charge',
    );
    return '$_temp0';
  }

  @override
  String get mntUpgradesHint => 'Nouvelles versions majeures de Proxmox et de vos systèmes';

  @override
  String get mntUpgradesNone =>
      'Rien à faire. Les systèmes vérifiés utilisent une version prise en charge et l’app ne connaît pas de montée de version pour eux.';

  @override
  String mntUpgradesReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Version plus récente pour $count systèmes',
      one: 'Version plus récente pour 1 système',
    );
    return '$_temp0';
  }

  @override
  String get mntUpgradesSystems => 'Systèmes d’exploitation';

  @override
  String mntUpgradesUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count systèmes n’ont pas encore été vérifiés et manquent ici.',
      one: '1 système n’a pas encore été vérifié et manque ici.',
    );
    return '$_temp0';
  }

  @override
  String get mode => 'Mode';

  @override
  String get more => 'Plus';

  @override
  String get moveUp => 'Monter';

  @override
  String get name => 'Nom';

  @override
  String get navData => 'Données';

  @override
  String get navMaintenance => 'Maintenance';

  @override
  String get navOverview => 'Aperçu';

  @override
  String get navSettings => 'Réglages';

  @override
  String get navSystems => 'Systèmes';

  @override
  String get navTerminal => 'Terminal';

  @override
  String get nesting => 'Nesting';

  @override
  String get nestingHint => 'Nécessaire pour les distributions systemd actuelles et pour Docker dans le conteneur';

  @override
  String get netChangeRunningHint =>
      'L’invité est en marche. Modifier le réseau peut interrompre votre connexion avec lui.';

  @override
  String get network => 'Réseau';

  @override
  String get networkDevices => 'Périphériques réseau';

  @override
  String networkSemantics(String down, String up) {
    return 'Réseau : réception $down, envoi $up';
  }

  @override
  String get newContainer => 'Nouveau conteneur';

  @override
  String get newContainerHint => 'Conteneur Linux léger (LXC)';

  @override
  String newSize(String size) {
    return 'Nouvelle taille : $size';
  }

  @override
  String get newVm => 'Nouvelle machine virtuelle';

  @override
  String get newVmHint => 'VM complète (QEMU/KVM) à partir d’une image ISO';

  @override
  String get newVmid => 'Nouvel ID (VMID)';

  @override
  String get next => 'Suivant';

  @override
  String get no => 'Non';

  @override
  String get noAlerts => 'Aucun problème détecté';

  @override
  String get noBackups => 'Aucune sauvegarde de cette instance pour l’instant';

  @override
  String get noBackupsYet => 'Aucune sauvegarde trouvée';

  @override
  String get noBridges => 'Aucun pont réseau (bridge) trouvé sur ce nœud.';

  @override
  String get noDisks => 'Aucun disque à agrandir';

  @override
  String get noInstances => 'Aucune instance sur ce serveur pour l’instant';

  @override
  String get noMatches => 'Aucune instance ne correspond au filtre';

  @override
  String get noMedium => 'Aucun support';

  @override
  String get noMediumHint => 'Ajoutez une ISO plus tard ou démarrez depuis le réseau';

  @override
  String get noNetworkDevices => 'Aucun périphérique réseau';

  @override
  String get noOnlineNode => 'Aucun nœud n’est en ligne.';

  @override
  String get noOnlineNodes => 'Aucun nœud n’est en ligne';

  @override
  String get noServer => 'Aucun serveur';

  @override
  String get noServerHint => 'Cette partie concerne Proxmox VE. Connectez votre serveur pour l’utiliser.';

  @override
  String get noSnapshots => 'Aucun instantané pour l’instant.';

  @override
  String noStorageFor(String content) {
    return 'Aucun stockage actif de ce nœud n’accepte « $content ».';
  }

  @override
  String get noStorages => 'Aucun stockage trouvé';

  @override
  String get noTasks => 'Aucune tâche récente';

  @override
  String get noTemplates => 'Aucun modèle de conteneur sur ce nœud pour l’instant.';

  @override
  String get node => 'Nœud';

  @override
  String get nodeActions => 'Actions';

  @override
  String get nodeConnectionLost => 'Cette application perdra la connexion jusqu’au retour du nœud.';

  @override
  String get nodeCpuModel => 'Processeur';

  @override
  String get nodeDisks => 'Disques et ZFS';

  @override
  String nodeFailedTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tâches en échec sur 7 jours',
      one: '$count tâche en échec sur 7 jours',
    );
    return '$_temp0';
  }

  @override
  String get nodeKernel => 'Noyau';

  @override
  String get nodeNeedsPowerOn =>
      'Le nœud ne redémarrera pas tout seul (uniquement via le bouton d’alimentation, Wake-on-LAN ou IPMI).';

  @override
  String get nodeNetwork => 'Interfaces réseau';

  @override
  String get nodeNetworkReadOnly =>
      'Lecture seule. Modifier le réseau – en particulier l’interface par laquelle passe cette application – peut couper la connexion au serveur ; faites-le dans l’interface web Proxmox, avec un accès console à portée de main.';

  @override
  String get nodeNoDiskData => 'Aucune donnée de disque signalée.';

  @override
  String get nodeNoInterfaces => 'Aucune interface signalée.';

  @override
  String get nodeOffline => 'Hors ligne';

  @override
  String get nodePveVersion => 'Proxmox VE';

  @override
  String get nodeReboot => 'Redémarrer le nœud';

  @override
  String get nodeRebootHint => 'Redémarre l’hôte et toutes ses instances en marche.';

  @override
  String get nodeRootFs => 'Disque système';

  @override
  String nodeRunningGuests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instances en marche seront arrêtées',
      one: '$count instance en marche sera arrêtée',
      zero: 'Aucune instance en marche',
    );
    return '$_temp0';
  }

  @override
  String get nodeSectionUnavailable => 'Indisponible pour le moment.';

  @override
  String get nodeShell => 'Shell du nœud';

  @override
  String get nodeShutdown => 'Arrêter le nœud';

  @override
  String get nodeShutdownBody =>
      'Proxmox arrêtera les instances en marche et éteindra l’hôte. Celles qui ne s’arrêtent pas à temps (3 minutes en général) sont éteintes de force par Proxmox. Saisissez le nom du nœud pour confirmer.';

  @override
  String get nodeShutdownHint => 'Éteint l’hôte. Quelqu’un devra le rallumer.';

  @override
  String nodeShutdownRequested(String node) {
    return 'Arrêt de $node demandé';
  }

  @override
  String nodeShutdownTitle(String node) {
    return 'Arrêter $node ?';
  }

  @override
  String nodeSockets(int count) {
    return '$count sockets';
  }

  @override
  String get nodeSystem => 'Système';

  @override
  String get nodeTasks => 'Tâches sur ce nœud';

  @override
  String get nodeUpdates => 'Mises à jour du système';

  @override
  String nodeUpdatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mises à jour disponibles',
      one: '$count mise à jour disponible',
    );
    return '$_temp0';
  }

  @override
  String get nodes => 'Nœuds';

  @override
  String get notes => 'Notes';

  @override
  String get notesEdit => 'Modifier les notes';

  @override
  String get notesEmpty => 'Aucune note pour l’instant.';

  @override
  String get notesHint => 'Ce qui tourne ici, comment y accéder, à quoi faire attention…';

  @override
  String get notesSaved => 'Notes enregistrées';

  @override
  String get online => 'En ligne';

  @override
  String get openInBrowser => 'Ouvrir dans le navigateur';

  @override
  String get openInBrowserHint => 'Interface web Proxmox';

  @override
  String get openInBrowserVmHint => 'Console graphique (noVNC) dans l’interface web Proxmox';

  @override
  String get operatingSystem => 'Système d’exploitation';

  @override
  String get optional => 'Facultatif';

  @override
  String get os => 'Système d’exploitation';

  @override
  String get osOther => 'Autre';

  @override
  String get osUnmanaged => 'Non géré';

  @override
  String get outcomeFailed => 'Échec';

  @override
  String get outcomeOk => 'Succès';

  @override
  String get outcomeRunning => 'En cours';

  @override
  String get outcomeUnknown => 'Inconnu';

  @override
  String get outcomeWarning => 'Avec avertissements';

  @override
  String get password => 'Mot de passe';

  @override
  String get passwordOrKeyRequired => 'Définissez un mot de passe ou au moins une clé SSH.';

  @override
  String get passwordRequired => 'Veuillez saisir le mot de passe';

  @override
  String get paste => 'Coller';

  @override
  String get pasteMultilineBody =>
      'Chaque retour à la ligne peut exécuter immédiatement une commande. Vérifiez le texte avant de le coller.';

  @override
  String pasteMultilineTitle(int count) {
    return 'Coller $count lignes ?';
  }

  @override
  String get pendingBackup => 'Sauvegarde…';

  @override
  String get pendingClone => 'Clonage…';

  @override
  String get pendingDelete => 'Suppression…';

  @override
  String get pendingGeneric => 'En cours…';

  @override
  String get pendingReboot => 'Redémarrage…';

  @override
  String pendingRestart(String keys) {
    return 'En attente d’un redémarrage pour s’appliquer : $keys';
  }

  @override
  String get pendingRestore => 'Restauration…';

  @override
  String get pendingResume => 'Reprise…';

  @override
  String get pendingShutdown => 'Arrêt…';

  @override
  String get pendingStart => 'Démarrage…';

  @override
  String get pendingStop => 'Arrêt forcé…';

  @override
  String get pendingSuspend => 'Mise en pause…';

  @override
  String get period24Hours => '24 heures';

  @override
  String get period30Days => '30 jours';

  @override
  String get period7Days => '7 jours';

  @override
  String get permissionUnknownNote =>
      'Vos permissions n’ont pas pu être vérifiées. Proxmox décidera au moment de l’exécution.';

  @override
  String get physicalDisks => 'Disques physiques';

  @override
  String get pressBackAgainToExit => 'Appuyez de nouveau sur Retour pour quitter';

  @override
  String get privacyPoint1 => 'Pas de télémétrie, pas d’outils d’analyse, pas de publicité, pas de traqueurs.';

  @override
  String get privacyPoint2 =>
      'L’app ne communique qu’avec les serveurs Proxmox que vous ajoutez et, si vous en configurez un, avec votre propre serveur VPN. Il n’y a ni cloud GATGET ni compte.';

  @override
  String get privacyPoint3 =>
      'Les secrets des jetons, les mots de passe et les clés VPN sont stockés chiffrés dans l’Android Keystore ou le trousseau iOS et sont exclus des sauvegardes.';

  @override
  String get privacyPoint4 => 'Le code source complet est public et peut être audité par tous.';

  @override
  String get privacyPoint5 =>
      'Si et seulement si vous l’activez, la recherche de mises à jour demande à GitHub quelle est la dernière version, sans compte. Le journal de diagnostic reste sur l’appareil jusqu’à ce que vous le partagiez.';

  @override
  String get privacySubtitle => 'Pas de télémétrie, pas de cloud';

  @override
  String get privacyTitle => 'Confidentialité';

  @override
  String get privileged => 'Privilégié';

  @override
  String get privilegedNeedsSysModify => 'Les conteneurs privilégiés nécessitent la permission Sys.Modify sur /.';

  @override
  String get privilegedWarning =>
      'Un conteneur privilégié compromis peut mettre l’hôte en danger. N’en utilisez que si c’est nécessaire.';

  @override
  String get pruneChanged =>
      'La liste des archives a changé depuis l’aperçu. Rien n’a été supprimé – vérifiez de nouveau l’aperçu.';

  @override
  String get pruneConfirmBody =>
      'Les archives de l’aperçu, et elles seules, seront supprimées définitivement. Si la liste a changé entre-temps, rien ne sera supprimé. Saisissez le nombre d’archives pour confirmer.';

  @override
  String pruneConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer $count archives ?',
      one: 'Supprimer $count archive ?',
    );
    return '$_temp0';
  }

  @override
  String pruneDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archives supprimées',
      one: '$count archive supprimée',
    );
    return '$_temp0';
  }

  @override
  String get pruneExplained =>
      'Simple aperçu : rien n’est supprimé tant que vous n’avez pas confirmé. Les archives protégées ne sont jamais supprimées.';

  @override
  String get pruneKeep => 'Conservée';

  @override
  String get prunePickStorage => 'Choisissez un stockage pour prévisualiser un nettoyage.';

  @override
  String get prunePreview => 'Nettoyer';

  @override
  String get pruneRemove => 'Serait supprimée';

  @override
  String pruneRun(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer $count archives',
      one: 'Supprimer $count archive',
      zero: 'Rien à supprimer',
    );
    return '$_temp0';
  }

  @override
  String pruneSummary(int remove, int keep) {
    return 'À supprimer : $remove · à conserver : $keep';
  }

  @override
  String get pruneUntouched => 'Non concernée (nom hors format vzdump)';

  @override
  String get quietCauseConsoleGetty =>
      'Si Entrée ne suffit pas : le mode console « console » nécessite un service de connexion (getty) sur /dev/console dans le conteneur.';

  @override
  String get quietCauseConsoleOff => 'Le périphérique console du conteneur est désactivé (console: 0).';

  @override
  String get quietCauseLoginPrompt =>
      'Une invite de connexion affichée avant votre connexion n’est pas réaffichée. Appuyez sur Entrée pour la faire apparaître.';

  @override
  String get quietCauseNoTty =>
      'Le conteneur n’a aucun terminal (tty: 0). Réglez tty sur 1 au moins ou utilisez le mode console « shell ».';

  @override
  String get quietCauseNotConfirmed =>
      'Le serveur n’a pas encore confirmé l’authentification à la console. Le problème semble venir de la connexion, et non du conteneur. Essayez de vous reconnecter.';

  @override
  String get quietCauseShell =>
      'Le mode console « shell » affiche normalement une invite immédiatement. Le shell est peut-être occupé ou attend une saisie.';

  @override
  String get quietCauseTtyGetty =>
      'Si Entrée ne suffit pas : le mode console « tty » nécessite un service de connexion (getty) sur tty1 dans le conteneur. Certains modèles minimaux n’en ont pas.';

  @override
  String quietConsoleSettings(String mode, int tty, int console) {
    return 'Mode console : $mode · tty: $tty · console: $console';
  }

  @override
  String get ram => 'RAM';

  @override
  String get ramLastHour => 'RAM · dernière heure';

  @override
  String get recentActivity => 'Activité récente';

  @override
  String get refresh => 'Actualiser';

  @override
  String get refreshHint => 'Fréquence d’actualisation des écrans ouverts';

  @override
  String get refreshOff => 'Désactivée';

  @override
  String get refreshTitle => 'Actualisation automatique';

  @override
  String get rememberPassword => 'Mémoriser le mot de passe';

  @override
  String get rememberPasswordHint => 'Stocké chiffré sur cet appareil. Conseil : les jetons d’API sont plus sûrs.';

  @override
  String get remove => 'Retirer';

  @override
  String get removeFavorite => 'Retirer des favoris';

  @override
  String get removeInterfaceBody =>
      'L’invité perdra cette connexion réseau immédiatement ou après le prochain redémarrage.';

  @override
  String removeInterfaceTitle(String key) {
    return 'Retirer $key ?';
  }

  @override
  String get repeatPassword => 'Répéter le mot de passe';

  @override
  String get required => 'Obligatoire';

  @override
  String resizeDiskTitle(String disk, String name) {
    return 'Agrandir $disk de $name';
  }

  @override
  String get resizeLxcHint =>
      'Les disques peuvent seulement être agrandis, jamais réduits. Proxmox agrandit automatiquement le système de fichiers du conteneur.';

  @override
  String get resizeVmHint =>
      'Les disques peuvent seulement être agrandis, jamais réduits. Agrandissez ensuite la partition et le système de fichiers dans la VM.';

  @override
  String get resources => 'Ressources';

  @override
  String get restore => 'Restaurer';

  @override
  String get restoreAsNew => 'Nouvelle instance';

  @override
  String get restoreBackup => 'Restaurer la sauvegarde';

  @override
  String restoreDone(int vmid) {
    return 'Sauvegarde restaurée vers $vmid';
  }

  @override
  String get restoreFromArchiveHint => 'Choisissez la cible et les options à la page suivante.';

  @override
  String get restoreNeedsGuest => 'L’instance n’existe plus. Restaurez-la depuis l’interface web Proxmox.';

  @override
  String get restoreNeedsStop => 'L’instance doit être à l’arrêt avant de pouvoir être remplacée.';

  @override
  String get restoreOverwriteAction => 'Remplacer par la sauvegarde';

  @override
  String restoreOverwriteBody(String date) {
    return 'L’état actuel sera remplacé par la sauvegarde ($date). Cette action est irréversible.';
  }

  @override
  String restoreOverwriteTitle(String name) {
    return 'Remplacer $name ?';
  }

  @override
  String get restoreReplace => 'Remplacer';

  @override
  String restoreReplaceHint(String code) {
    return 'La sauvegarde écrasera $code. Les disques actuels de l’instance seront supprimés.';
  }

  @override
  String get restoreTarget => 'Restaurer en tant que';

  @override
  String restoreTitle(int vmid) {
    return 'Restaurer la sauvegarde vers $vmid';
  }

  @override
  String get retention => 'Rétention';

  @override
  String get retentionEmpty => 'Définissez au moins une valeur ou choisissez « Tout conserver ».';

  @override
  String get retentionFromStorage => 'Réglages du stockage';

  @override
  String get retentionHint =>
      'Les règles de rétention déterminent quelles anciennes archives Proxmox supprime après chaque exécution.';

  @override
  String get retentionKeepAll => 'Tout conserver';

  @override
  String get retentionOwn => 'Rétention propre à ce job';

  @override
  String get retry => 'Réessayer';

  @override
  String get rollback => 'Rétablir';

  @override
  String get rollbackBody =>
      'Toutes les modifications effectuées depuis cet instantané seront perdues. Un invité en marche sera arrêté pour l’opération.';

  @override
  String rollbackDone(String snapshot) {
    return 'Instantané $snapshot rétabli';
  }

  @override
  String get rollbackHint => 'Revenir à cet état';

  @override
  String rollbackTitle(String name, String snapshot) {
    return 'Rétablir l’instantané $snapshot de $name ?';
  }

  @override
  String get rootDisk => 'Stockage du disque racine';

  @override
  String get rootPassword => 'Mot de passe root';

  @override
  String get rstActive => 'Redémarrage…';

  @override
  String rstBlockAccess(String privilege, String path) {
    return 'Cette connexion n’a pas le droit de redémarrer. Un administrateur peut accorder le privilège $privilege pour $path dans Proxmox, sous Datacenter → Permissions.';
  }

  @override
  String get rstBlockBusy =>
      'Des paquets y sont en cours d’installation, ou un programme demande de ne pas arrêter. Un redémarrage pourrait endommager le système.';

  @override
  String rstBlockLock(String lock) {
    return 'Verrouillé par Proxmox ($lock). Attendez la fin de l’opération.';
  }

  @override
  String get rstBlockOther => 'Un redémarrage est déjà en cours ici.';

  @override
  String get rstBlockStopped => 'Il n’est pas en cours d’exécution, il n’y a donc rien à redémarrer.';

  @override
  String rstBlockUpdate(String names) {
    return 'Des mises à jour sont en cours d’installation : $names. Attendez la fin.';
  }

  @override
  String get rstBody =>
      'Le système s’arrête proprement puis redémarre. Ses services sont brièvement indisponibles. Rien n’est forcé.';

  @override
  String get rstBodyCt =>
      'Le conteneur s’arrête proprement puis redémarre. Ses services sont brièvement indisponibles. Rien n’est forcé : s’il ne s’arrête pas, c’est vous qui décidez de la suite.';

  @override
  String get rstCanClose => 'Vous pouvez fermer. L’état reste visible sur la page du système.';

  @override
  String get rstCheckAgain => 'Vérifier à nouveau';

  @override
  String get rstChecking => 'Vérification de ce qui est en cours…';

  @override
  String get rstConsent => 'Redémarrer quand même et l’interrompre';

  @override
  String get rstDone => 'Redémarré';

  @override
  String rstDoneHint(String name) {
    return '$name est de retour. Le redémarrage est confirmé.';
  }

  @override
  String get rstFailed => 'Pas redémarré';

  @override
  String get rstFailedHint => 'Le redémarrage n’a pas fonctionné.';

  @override
  String get rstForce => 'Forcer l’arrêt et redémarrer…';

  @override
  String rstForceBody(String name) {
    return 'C’est comme débrancher la prise : ce que $name n’a pas enregistré est perdu et des bases de données peuvent être endommagées. Ensuite, Proxmox le redémarre.';
  }

  @override
  String get rstForceNow => 'Forcer l’arrêt et redémarrer maintenant';

  @override
  String get rstGuestsBusy =>
      'Des logiciels sont en cours d’installation dans un de ses conteneurs. Un redémarrage interromprait l’opération.';

  @override
  String get rstHangs => 'Le conteneur ne s’arrête pas';

  @override
  String rstHangsHint(String name) {
    return '$name fonctionnait encore lors de la dernière vérification ; rien n’a été forcé. Tant que le redémarrage attend, Proxmox verrouille le conteneur pour les autres opérations, comme les sauvegardes.';
  }

  @override
  String rstInhibited(String name) {
    return '« $name » demande de ne pas arrêter maintenant.';
  }

  @override
  String get rstKeepWaiting => 'Continuer d’attendre';

  @override
  String rstManaged(String names) {
    return 'En haute disponibilité. Le cluster décide si elles migrent ou redémarrent : $names';
  }

  @override
  String get rstNodeBody =>
      'Proxmox arrête les instances en cours et redémarre l’hôte. Celles qui ne s’arrêtent pas à temps (3 minutes en général) sont éteintes de force par Proxmox. Il démarre ensuite les instances marquées « démarrer au boot ». D’ici là, tout ce qui s’y trouve est indisponible.';

  @override
  String get rstNotRestarted => 'Probablement pas redémarré';

  @override
  String get rstNotRestartedHint =>
      'Il n’y a pas eu de réponse claire et le système a continué de fonctionner. La demande n’a pas été renvoyée.';

  @override
  String get rstNow => 'Redémarrer maintenant';

  @override
  String get rstOffline => 'Redémarrage…';

  @override
  String get rstOfflineHint =>
      'La connexion est coupée. C’est normal pendant un redémarrage. L’app continue de vérifier et vous prévient quand le système est de retour.';

  @override
  String get rstOverdue =>
      'Cela prend plus de temps que d’habitude. L’app continue de vérifier. Si rien ne se passe, contrôlez la machine : écran, alimentation, réseau.';

  @override
  String get rstQuorum =>
      'Sans ce nœud, le cluster perd probablement sa majorité. Jusqu’à son retour, les autres nœuds ne peuvent rien démarrer ni modifier.';

  @override
  String get rstRecheck => 'La situation a changé depuis la vérification. Merci de la revoir.';

  @override
  String get rstRequesting => 'Demande de redémarrage…';

  @override
  String get rstSignIn => 'Connectez-vous pour voir le résultat';

  @override
  String get rstSignInHint =>
      'Le mot de passe de cet hôte SSH n’est pas enregistré, l’app ne peut donc pas vérifier seule.';

  @override
  String get rstStayedOff => 'Arrêté, mais pas redémarré';

  @override
  String rstStayedOffHint(String name) {
    return '$name est arrêté. Ses dernières tâches dans Proxmox indiquent pourquoi. Vous pouvez le démarrer sur sa page.';
  }

  @override
  String rstStaysOff(String names) {
    return 'Celles-ci ne redémarrent pas d’elles-mêmes : $names';
  }

  @override
  String rstStaysOffUnknown(String names) {
    return 'Impossible de vérifier si celles-ci redémarreront : $names';
  }

  @override
  String get rstStopping => 'Arrêt en cours…';

  @override
  String get rstStoppingHint => 'Les services s’arrêtent proprement, puis le système redémarre.';

  @override
  String get rstStoppingNodeHint => 'Les instances sont d’abord arrêtées. Cela peut prendre plusieurs minutes.';

  @override
  String rstTarget(String name) {
    return 'Le redémarrage de $name est demandé.';
  }

  @override
  String rstTasks(String tasks) {
    return 'En cours : $tasks';
  }

  @override
  String get rstTasksPartly =>
      'Cette connexion ne voit peut-être pas toutes les tâches en cours. Vérifiez qu’aucune sauvegarde ni migration n’est en cours.';

  @override
  String rstTitle(String name) {
    return 'Redémarrer $name ?';
  }

  @override
  String get rstUnreachable => 'Toujours injoignable';

  @override
  String get rstUnreachableHint =>
      'Le système s’est déconnecté et n’est pas revenu pendant la surveillance. Contrôlez la machine : écran, alimentation, réseau.';

  @override
  String get rstWithdraw => 'Annuler le redémarrage';

  @override
  String get rstWithdrawn => 'Redémarrage annulé';

  @override
  String rstWithdrawnHint(String name) {
    return '$name avait déjà reçu la demande d’arrêt et peut donc encore s’éteindre plus tard. L’app ne le redémarrerait pas d’elle-même.';
  }

  @override
  String runningCount(int count) {
    return '$count en marche';
  }

  @override
  String get saConnections => 'Connexions';

  @override
  String get saEmpty =>
      'Configurez votre première connexion : à un serveur, un NAS, un cloud ou un dossier de ce téléphone.';

  @override
  String get saProxmoxHint => 'Ajoute nœuds, conteneurs, VM, charge et sauvegardes';

  @override
  String get saSystemsEmpty => 'Les systèmes que vous joignez via SSH apparaissent ici.';

  @override
  String get sameStorage => 'Même stockage que la source';

  @override
  String get save => 'Enregistrer';

  @override
  String get saveAndTest => 'Tester et enregistrer';

  @override
  String get saveChanges => 'Enregistrer';

  @override
  String saveConfigTitle(String name) {
    return 'Enregistrer la configuration de $name';
  }

  @override
  String saveInterfaceTitle(String key, String name) {
    return 'Enregistrer $key de $name';
  }

  @override
  String get savedCommands => 'Commandes enregistrées';

  @override
  String get savedCommandsEmpty => 'Aucune commande enregistrée pour l’instant.';

  @override
  String get savedCommandsHint =>
      'Une commande est seulement saisie, jamais exécutée. Vérifiez-la, puis appuyez vous-même sur Entrée.';

  @override
  String get schedulePresetDaily => 'Chaque jour 03:00';

  @override
  String get schedulePresetSixHours => 'Toutes les 6 h';

  @override
  String get schedulePresetWeekdays => 'Lun–ven 03:00';

  @override
  String get schedulePresetWeekly => 'Dimanche 03:00';

  @override
  String get seabiosHint => 'BIOS classique ; fonctionne avec presque tous les systèmes';

  @override
  String get searchTemplates => 'Rechercher un modèle';

  @override
  String secondsShort(int seconds) {
    return '$seconds s';
  }

  @override
  String get secretRequired => 'Veuillez saisir le secret du jeton';

  @override
  String get secretsStoredLocally =>
      'Les identifiants sont stockés chiffrés sur cet appareil uniquement et envoyés exclusivement à ce serveur.';

  @override
  String serverAdded(String name) {
    return '$name ajouté';
  }

  @override
  String get serverChangedAbort => 'Le serveur actif a changé. Rien n’a été fait.';

  @override
  String get serverNameHelper => 'Facultatif – par défaut, le nom du cluster ou du nœud';

  @override
  String get serverNameLabel => 'Nom affiché';

  @override
  String get serverSaved => 'Serveur enregistré';

  @override
  String get serversTitle => 'Serveurs';

  @override
  String get sessionConnecting => 'Connexion…';

  @override
  String sessionConnectingTo(String name) {
    return 'Connexion à $name…';
  }

  @override
  String get sessionLoginRequired => 'Authentification requise';

  @override
  String get sessionOffline => 'Non connecté';

  @override
  String get settingsAbout => 'À propos';

  @override
  String get settingsAppUpdates => 'Mises à jour de l’app';

  @override
  String get settingsAppearance => 'Apparence';

  @override
  String get settingsData => 'Données';

  @override
  String get settingsGeneral => 'Général';

  @override
  String get settingsSecurity => 'Sécurité';

  @override
  String get shAdd => 'Ajouter une connexion';

  @override
  String get shAddressInvalid => 'Cette adresse n’est pas valide';

  @override
  String get shAllGood => 'Tout fonctionne : la connexion, l’authentification et les fichiers.';

  @override
  String get shAppPassword => 'Mot de passe d’application';

  @override
  String get shAppPasswordHelp => 'Dans Nextcloud sous Paramètres › Sécurité. Vous pouvez l’y révoquer à tout moment.';

  @override
  String get shBrowser => 'Se connecter dans le navigateur';

  @override
  String get shBrowserHint =>
      'Nextcloud crée alors un mot de passe réservé à cette app, même avec la double authentification. L’app ne voit jamais votre vrai mot de passe.';

  @override
  String get shBrowserPinned =>
      'Votre navigateur ne connaît pas ce certificat et affichera un avertissement. Comparez-le avec l\'empreinte que vous avez confirmée avant de saisir votre mot de passe. Ou créez vous-même un mot de passe d\'application dans Nextcloud et saisissez-le ici.';

  @override
  String get shBrowserWaiting => 'En attente de votre autorisation dans le navigateur…';

  @override
  String get shByHand => 'Saisir un mot de passe d’application';

  @override
  String get shCertConfirmed => 'Certificat que vous avez confirmé';

  @override
  String get shCertForget => 'Oublier le certificat';

  @override
  String get shConnectSave => 'Connecter et enregistrer';

  @override
  String get shDavAddress => 'Adresse';

  @override
  String get shDavAddressHelp => 'Pour Nextcloud, l’adresse que vous ouvrez dans le navigateur suffit.';

  @override
  String get shDelete => 'Supprimer la connexion';

  @override
  String get shDeleteBody =>
      'Seule la connexion enregistrée dans cette app disparaît, avec son mot de passe. Aucun fichier n’est supprimé.';

  @override
  String get shDeleteDevice => 'Retirer le dossier';

  @override
  String get shDeleteDeviceBody => 'L’app rend son accès à ce dossier. Les fichiers restent où ils sont.';

  @override
  String get shDiagnose => 'Vérifier la connexion';

  @override
  String get shDomain => 'Domaine';

  @override
  String get shDomainHelp => 'Seulement pour les comptes d’un domaine Windows';

  @override
  String get shEdit => 'Modifier la connexion';

  @override
  String get shEncrypted => 'Uniquement chiffré';

  @override
  String get shEncryptedHint =>
      'Refuse les serveurs sans chiffrement SMB 3. Sans cette option, le contenu est toujours protégé contre les modifications, et chiffré si le serveur le peut.';

  @override
  String get shErrAccount => 'Le compte ne peut pas se connecter';

  @override
  String get shErrAccountHint =>
      'Il est verrouillé, désactivé, ou son mot de passe doit d’abord être changé. Cela ne se règle que sur le serveur.';

  @override
  String get shErrBusy => 'Trop de tentatives';

  @override
  String get shErrBusyHint => 'Le serveur demande de patienter. Réessayez dans quelques minutes.';

  @override
  String get shErrCert => 'Certificat non approuvé';

  @override
  String get shErrCertHint =>
      'Ce n’est pas celui que vous avez confirmé, ou personne ne s’en porte garant. Si vous ne l’avez pas changé vous-même, ne vous connectez pas. Vous pouvez le voir dans les réglages de la connexion.';

  @override
  String get shErrFolder => 'Le dossier n’est pas accessible';

  @override
  String get shErrFolderHint =>
      'Il a été déplacé ou supprimé, la carte manque, ou Android a retiré l’autorisation. Choisissez à nouveau le dossier.';

  @override
  String get shErrForbidden => 'Pas d’accès';

  @override
  String get shErrForbiddenHint => 'La connexion a réussi, mais cet utilisateur ne peut pas l’ouvrir.';

  @override
  String get shErrGuest => 'Connecté seulement comme invité';

  @override
  String get shErrGuestHint =>
      'Le serveur ne connaît pas cet utilisateur et vous laisserait entrer comme invité, sans protection. Vérifiez le nom.';

  @override
  String get shErrLostHint => 'La connexion a été coupée. Réessayez.';

  @override
  String get shErrMaintenance => 'Le serveur est en maintenance';

  @override
  String get shErrMaintenanceHint => 'Réessayez quand ce sera terminé.';

  @override
  String get shErrMissing => 'Introuvable sur le serveur';

  @override
  String get shErrMissingHint => 'Le partage ou l’adresse n’existe pas sur le serveur. Vérifiez l’orthographe.';

  @override
  String get shErrMoved => 'Le serveur renvoie l’app ailleurs';

  @override
  String get shErrMovedHint =>
      'L’app ne suit pas, pour que votre mot de passe n’aille qu’à l’adresse saisie. Saisissez l’adresse finale.';

  @override
  String get shErrOld => 'Uniquement SMB 1';

  @override
  String get shErrOldHint =>
      'Ce serveur ne propose que l’ancien SMB 1, qui n’est pas sûr. Activez SMB 2 ou 3 sur le serveur.';

  @override
  String get shErrPassword => 'Mot de passe nécessaire';

  @override
  String get shErrPasswordHint => 'Aucun mot de passe n’est enregistré pour cette connexion.';

  @override
  String get shErrPlain => 'Le serveur ne chiffre pas';

  @override
  String get shErrPlainHint =>
      'Vous exigez le chiffrement, mais ce serveur n’en propose pas. Activez-le là-bas ou changez-le dans cette connexion.';

  @override
  String get shErrService => 'Autre chose répond à cette adresse';

  @override
  String get shErrServiceHint =>
      'Le serveur est joignable mais ne parle pas ce protocole. Vérifiez l’adresse et le port.';

  @override
  String get shErrSignInHint => 'Le serveur refuse ce nom d’utilisateur avec ce mot de passe.';

  @override
  String get shErrTampered => 'Quelque chose a été modifié en chemin';

  @override
  String get shErrTamperedHint =>
      'Une réponse ne portait pas la bonne signature. L’app a coupé la connexion. Si cela se répète, quelqu’un intervient peut-être.';

  @override
  String get shErrUnsafe => 'Aucune connexion sûre possible';

  @override
  String get shErrUnsafeHint =>
      'L’app et le serveur ne se sont pas accordés sur une méthode sûre. L’app n’accepte pas moins.';

  @override
  String shExists(String name) {
    return '$name est déjà configuré';
  }

  @override
  String shFactEncrypted(String dialect) {
    return '$dialect, chiffré';
  }

  @override
  String shFactOpen(String dialect) {
    return '$dialect, sans aucune protection (invité)';
  }

  @override
  String shFactSigned(String dialect) {
    return '$dialect, protégé contre les modifications, mais non chiffré';
  }

  @override
  String get shFindAgain => 'Chercher à nouveau';

  @override
  String get shFindAway =>
      'L’app ne cherche sur vos systèmes Proxmox que si elle atteint Proxmox par une adresse privée, chez vous ou par VPN.';

  @override
  String shFindCount(int count) {
    return '$count dans Proxmox';
  }

  @override
  String get shFindKnown => 'déjà configuré';

  @override
  String get shFindNone => 'Rien trouvé dans Proxmox. Saisissez l’adresse vous-même.';

  @override
  String get shFindNoneCloud => 'Rien trouvé dans Proxmox. Saisissez l’adresse que vous ouvrez dans le navigateur.';

  @override
  String get shFindRunning => 'Vérification de vos systèmes Proxmox en marche…';

  @override
  String get shFindUnsure => 'Non confirmé : vérifiez d’abord le certificat';

  @override
  String get shFolderAgain => 'Choisir à nouveau le dossier';

  @override
  String get shFolderOther =>
      'Ce dossier appartient à une autre app. Choisissez-en un dans la mémoire interne, sur une carte ou une clé USB.';

  @override
  String get shGroup => 'Partages et nuages';

  @override
  String get shGroupDevice => 'Ce téléphone';

  @override
  String get shGuest => 'Sans utilisateur (invité)';

  @override
  String get shGuestHint =>
      'Les invités n’ont aucune protection : toute personne du même réseau pourrait lire ou modifier ce qui est transmis. Seulement pour des fichiers publics de toute façon.';

  @override
  String get shHomeEmpty =>
      'Gérez ici les fichiers de vos serveurs, de votre NAS et de votre nuage, ainsi que des dossiers de ce téléphone : via SSH, SMB, WebDAV ou Proxmox.';

  @override
  String get shHttpsOnly => 'Uniquement https:// – sinon n’importe qui en chemin pourrait lire votre mot de passe.';

  @override
  String get shKindDav => 'Nextcloud ou WebDAV';

  @override
  String get shKindDavHint => 'Stockage en nuage via HTTPS';

  @override
  String get shKindDevice => 'Dossier de ce téléphone';

  @override
  String get shKindDeviceHint => 'Vous le choisissez dans Android. L’app ne voit rien d’autre.';

  @override
  String get shKindProxmox => 'Système Proxmox (SSH)';

  @override
  String get shKindProxmoxHint => 'Nœud, machine virtuelle ou conteneur';

  @override
  String get shKindSmb => 'Partage réseau (SMB)';

  @override
  String get shKindSmbHint => 'NAS, Samba ou Windows';

  @override
  String get shKindSsh => 'Serveur SSH (manuel)';

  @override
  String get shKindSshHint => 'Fichiers et terminal d’un serveur Linux, NAS ou VPS';

  @override
  String get shMore => 'Plus d’options';

  @override
  String shNameNotHere(String chars) {
    return 'Impossible sur ce système : $chars, des noms comme CON, ni un point ou une espace à la fin';
  }

  @override
  String get shNeedsPassword => 'Sans mot de passe enregistré, pas de synchronisation en arrière-plan.';

  @override
  String get shNoTrash => 'Il n’y a pas ici de corbeille utilisable par cette app. Ce qui est supprimé est perdu.';

  @override
  String get shNoTrashCloud =>
      'L’app ne peut pas savoir si le serveur garde ce qui est supprimé dans sa propre corbeille. N’y comptez pas.';

  @override
  String get shPassword => 'Mot de passe';

  @override
  String get shPlaceRoot => 'Tous les fichiers';

  @override
  String get shPlaceShares => 'Tous les partages';

  @override
  String get shSaveAnyway => 'Enregistrer sans connexion';

  @override
  String get shSaved => 'Connexion enregistrée';

  @override
  String get shServer => 'Serveur';

  @override
  String get shShares => 'Autres partages';

  @override
  String get shSharesHelp => 'Noms séparés par des virgules, si le serveur ne les liste pas lui-même';

  @override
  String get shSmbAddressHelp =>
      'Nom ou adresse, aussi sous la forme \\\\nas\\partage. Une fois connecté, vous voyez tous les partages.';

  @override
  String get shStepCertificate => 'Certificat';

  @override
  String get shStepFiles => 'Les fichiers sont listés';

  @override
  String get shStepSafe => 'Connexion sûre établie';

  @override
  String get shStepService => 'WebDAV répond';

  @override
  String get shUser => 'Nom d’utilisateur';

  @override
  String get shWhat => 'Que voulez-vous ajouter ?';

  @override
  String get sharedStorage => 'Stockage partagé';

  @override
  String get showAll => 'Tout afficher';

  @override
  String get showInstances => 'Afficher les instances';

  @override
  String get showMore => 'Afficher plus';

  @override
  String get showPassword => 'Afficher';

  @override
  String get size => 'Taille';

  @override
  String get smartFailing => 'Sous le seuil';

  @override
  String get smartNone => 'Ce disque ne fournit pas de valeurs SMART, ou le compte ne peut pas les lire.';

  @override
  String smartRow(String value, String worst, String limit) {
    return 'Valeur $value · pire $worst · seuil $limit';
  }

  @override
  String get smartTitle => 'Valeurs SMART';

  @override
  String get snapshotBase => 'base actuelle';

  @override
  String snapshotCreateTitle(String snapshot, String name) {
    return 'Instantané $snapshot de $name';
  }

  @override
  String snapshotCreated(String snapshot) {
    return 'Instantané $snapshot créé';
  }

  @override
  String snapshotDeleted(String snapshot) {
    return 'Instantané $snapshot supprimé';
  }

  @override
  String get snapshots => 'Instantanés';

  @override
  String get sockets => 'Sockets CPU';

  @override
  String get socketsHint => 'En général 1';

  @override
  String get sortBy => 'Trier';

  @override
  String get sortCpu => 'Utilisation CPU';

  @override
  String get sortFavorites => 'Trier les favoris';

  @override
  String get sortFavoritesHint => 'Faites glisser la poignée ou utilisez la flèche pour déplacer une entrée.';

  @override
  String get sortId => 'ID';

  @override
  String get sortMemory => 'Utilisation mémoire';

  @override
  String get sortName => 'Nom';

  @override
  String get sourceCode => 'Code source';

  @override
  String get sourceCodeHint => 'GitHub · Apache-2.0';

  @override
  String get spaceFull => 'Presque plein';

  @override
  String get spaceMayNotFit => 'Risque de manquer de place';

  @override
  String get spaceNearlyFull => 'Se remplit';

  @override
  String get sshAddHost => 'Ajouter un hôte SSH';

  @override
  String get sshAddHostHint => 'SSH direct avec mot de passe ou clé';

  @override
  String get sshAddressManual => 'Saisir une autre adresse';

  @override
  String get sshAuthFailedHint =>
      'Le serveur a refusé le nom d’utilisateur, le mot de passe ou la clé. Beaucoup de systèmes n’acceptent « root » qu’avec une clé : utilisez alors une clé ou un autre utilisateur.';

  @override
  String get sshAuthentication => 'Authentification';

  @override
  String get sshConnect => 'Se connecter';

  @override
  String get sshConnection => 'Connexion';

  @override
  String get sshConnectionHint =>
      'Vérifiez le nom d’hôte, le port et le réseau. SSH doit être joignable depuis ce téléphone (par ex. via VPN).';

  @override
  String get sshDelete => 'Supprimer la connexion SSH';

  @override
  String sshDeleteContainers(String names) {
    return 'Ces conteneurs s’ouvrent par elle et perdent cet accès : $names.';
  }

  @override
  String sshDeleteHostTitle(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String get sshDeleteOnly =>
      'Seule la connexion enregistrée dans cette app est retirée. Rien n’est supprimé sur le serveur : ni fichiers, ni conteneurs, ni machines virtuelles.';

  @override
  String get sshDeleteSecrets => 'Le mot de passe, la clé et la clé d’hôte mémorisée sont retirés de cet appareil.';

  @override
  String sshDeleteSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions de terminal se terminent.',
      one: '1 session de terminal se termine.',
    );
    return '$_temp0';
  }

  @override
  String sshDeleteSystems(String systems) {
    return 'Utilisée pour : $systems. Vous y choisirez une nouvelle connexion la prochaine fois.';
  }

  @override
  String sshDeleteTabs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count onglets ouverts du gestionnaire de fichiers se ferment.',
      one: '1 onglet ouvert du gestionnaire de fichiers se ferme.',
    );
    return '$_temp0';
  }

  @override
  String sshDeleteTransfers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transferts ne sont pas terminés et s’arrêtent.',
      one: '1 transfert n’est pas terminé et s’arrête.',
    );
    return '$_temp0';
  }

  @override
  String sshDeleted(String name) {
    return 'Connexion $name retirée';
  }

  @override
  String get sshDemoOnlyHint => 'Vos propres hôtes SSH seront disponibles dès que vous passerez à un vrai serveur.';

  @override
  String get sshDemoOnlyTitle => 'Mode démo : hôte simulé uniquement';

  @override
  String get sshDisplayName => 'Nom affiché';

  @override
  String get sshEditHost => 'Modifier l’hôte SSH';

  @override
  String get sshForgetHostKey => 'Oublier la clé d’hôte';

  @override
  String get sshForgetHostKeyBody =>
      'Ne le faites que si vous savez pourquoi la clé a changé, par ex. après une réinstallation du serveur. Vous confirmerez la nouvelle clé à la prochaine connexion.';

  @override
  String get sshForgetHostKeyTitle => 'Oublier la clé d’hôte ?';

  @override
  String get sshHostAddress => 'Nom d’hôte ou adresse IP';

  @override
  String sshHostExists(String name) {
    return 'Cette connexion existe déjà : $name';
  }

  @override
  String get sshHostKey => 'Clé d’hôte';

  @override
  String sshHostKeyMismatchHint(String fingerprint) {
    return 'Le serveur a présenté une clé ($fingerprint) différente de celle que vous avez confirmée. Cela peut indiquer une attaque. La connexion a été bloquée. Si vous avez réinstallé le serveur, oubliez l’ancienne clé dans les réglages de l’hôte.';
  }

  @override
  String get sshHostKeyMismatchTitle => 'La clé d’hôte a changé';

  @override
  String get sshHostKeyNotPinned => 'Pas encore connue. Vous la confirmerez à la première connexion.';

  @override
  String get sshHostKeyRejectedHint => 'La connexion n’a pas été ouverte.';

  @override
  String get sshHostKeyRejectedTitle => 'Clé d’hôte non confirmée';

  @override
  String get sshHostKeyUnknown => 'clé d’hôte pas encore confirmée';

  @override
  String get sshHostSaved => 'Hôte SSH enregistré';

  @override
  String get sshKeyInvalid => 'Clé illisible';

  @override
  String get sshKeyInvalidHint => 'Vérifiez la clé privée et sa phrase secrète dans les réglages de l’hôte.';

  @override
  String get sshKindNode => 'Hôte Proxmox';

  @override
  String sshNewHostKeyBody(String address) {
    return 'C’est la première connexion à $address. Le serveur présente cette clé :';
  }

  @override
  String get sshNewHostKeyHint =>
      'Comparez-la avec la sortie de « ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub » sur le serveur. Elle est mémorisée et vérifiée à chaque connexion.';

  @override
  String get sshNewHostKeyTitle => 'Clé d’hôte inconnue';

  @override
  String sshNoRouteHint(String host) {
    return 'Ce téléphone n’est pas sur le même réseau que $host. Chez vous, utilisez le Wi-Fi, ailleurs le VPN, et vérifiez que le VPN couvre cette adresse.';
  }

  @override
  String get sshNoRouteTitle => 'Aucun chemin vers cette adresse';

  @override
  String sshNotSshHint(String host) {
    return 'Quelque chose répond sur $host, mais pas en SSH. Vérifiez le port : SSH utilise en général 22, l’interface web de Proxmox 8006.';
  }

  @override
  String get sshNotSshTitle => 'Ce n’est pas un serveur SSH';

  @override
  String get sshPassphrase => 'Phrase secrète';

  @override
  String sshPassphraseFor(String name) {
    return 'Phrase secrète de la clé de $name';
  }

  @override
  String get sshPassphraseHint =>
      'Uniquement pour les clés chiffrées. Laissez vide pour qu’elle vous soit demandée à la connexion.';

  @override
  String get sshPassphraseNeeded => 'Cette clé nécessite sa phrase secrète';

  @override
  String sshPasswordFor(String address) {
    return 'Mot de passe pour $address';
  }

  @override
  String get sshPort => 'Port';

  @override
  String get sshPrivateKey => 'Clé privée';

  @override
  String get sshPrivateKeyHint => 'Collez la clé au format OpenSSH ou PEM (Ed25519, ECDSA ou RSA).';

  @override
  String get sshPublicKeys => 'Clés publiques SSH (facultatives)';

  @override
  String get sshPublicKeysHint => 'Une clé par ligne, par ex. ssh-ed25519 AAAA…';

  @override
  String get sshRefusedHint =>
      'Le système est joignable, mais rien n’écoute sur ce port. Vérifiez le port et, sur le système lui-même, si le serveur SSH est installé et démarré (« systemctl status ssh »). L’app ne l’active pas à votre place.';

  @override
  String get sshRefusedTitle => 'Aucun service SSH ne répond';

  @override
  String get sshRememberPassword => 'Mémoriser le mot de passe';

  @override
  String get sshRememberPasswordHint => 'Sinon, il vous est demandé à chaque connexion.';

  @override
  String get sshSecretKeep => 'Déjà enregistré. Laissez vide pour ne rien changer.';

  @override
  String get sshSecretsStored =>
      'Les mots de passe et les clés sont conservés uniquement dans le trousseau chiffré de l’appareil.';

  @override
  String sshTimeoutHint(String host) {
    return '$host ne répond pas. Il est peut-être éteint, bloqué par un pare-feu, ou le VPN manque.';
  }

  @override
  String get sshTrustAndConnect => 'Approuver et se connecter';

  @override
  String sshUnknownNameHint(String host) {
    return 'Aucune adresse trouvée pour $host. Vérifiez l’orthographe ou saisissez l’adresse IP. Certains noms n’existent que chez vous ou dans le VPN.';
  }

  @override
  String get sshUnknownNameTitle => 'Ce nom est inconnu';

  @override
  String sshWhichAddress(String name) {
    return 'Quelle adresse de $name ?';
  }

  @override
  String get sshWhichAddressHint => 'Choisissez celle que ce téléphone peut joindre, par exemple via le VPN.';

  @override
  String get stageCertificate => 'Vérification du certificat…';

  @override
  String get stageFinishing => 'Finalisation…';

  @override
  String get stageLogin => 'Authentification…';

  @override
  String get staleData => 'Affichage des dernières données connues ; elles peuvent être obsolètes.';

  @override
  String staleDataSince(String time) {
    return 'Dernières données connues : $time ; elles peuvent être obsolètes.';
  }

  @override
  String get startAfterCreate => 'Démarrer après la création';

  @override
  String get startAfterRestore => 'Démarrer après la restauration';

  @override
  String get startBackup => 'Lancer la sauvegarde';

  @override
  String get startDownload => 'Lancer le téléchargement';

  @override
  String get startOnBoot => 'Démarrer au boot';

  @override
  String get startOnBootHint => 'Démarrer automatiquement avec le nœud';

  @override
  String get statePaused => 'En pause';

  @override
  String get stateRunning => 'En marche';

  @override
  String get stateStopped => 'À l’arrêt';

  @override
  String get stateUnknown => 'Inconnu';

  @override
  String get stepAccess => 'Accès';

  @override
  String get stepConfirm => 'Confirmation';

  @override
  String get stepGeneral => 'Général';

  @override
  String get stepMedium => 'Support d’installation';

  @override
  String get stepNetwork => 'Réseau';

  @override
  String stepOf(int current, int total) {
    return 'Étape $current sur $total';
  }

  @override
  String get stepResources => 'Ressources';

  @override
  String get stepSystem => 'Système';

  @override
  String get stepTemplate => 'Modèle';

  @override
  String stoppedCount(int count) {
    return '$count à l’arrêt';
  }

  @override
  String get storage => 'Stockage';

  @override
  String storageFree(String free, String total) {
    return '$free libres sur $total';
  }

  @override
  String get storageFromBackup => 'Stockage indiqué dans la sauvegarde';

  @override
  String storageLocalKind(String type) {
    return 'Stockage ($type)';
  }

  @override
  String get storageLocations => 'Emplacements de stockage';

  @override
  String get storageOpen => 'Ouvrir le stockage';

  @override
  String get storagePbs => 'Proxmox Backup Server';

  @override
  String get storageShared => 'partagé';

  @override
  String get storageTypeDir => 'Répertoire';

  @override
  String get swap => 'Swap';

  @override
  String get switchServer => 'Changer de serveur';

  @override
  String get syAccess => 'Reprendre les droits';

  @override
  String get syAccessHint => 'Sinon, seul votre utilisateur là-bas peut lire les nouveaux fichiers.';

  @override
  String get syAdd => 'Nouvelle synchronisation';

  @override
  String syAlarmEmpty(String name) {
    return '$name ne contient plus de fichiers. Le disque est-il connecté ?';
  }

  @override
  String get syAlarmMany => 'Un nombre inhabituel de fichiers serait supprimé. Vérifiez d’abord la liste.';

  @override
  String get syBoth => 'Les deux';

  @override
  String get syBothWays => 'Deux sens';

  @override
  String get syBothWaysHint => 'Les modifications d’un côté passent à l’autre.';

  @override
  String get syBusy => 'Une autre synchronisation est en cours. Réessayez dans un instant.';

  @override
  String get syCharging => 'Seulement en charge';

  @override
  String syComparing(String a, String b) {
    return 'Comparaison : $a et $b entrées pour l’instant';
  }

  @override
  String get syConfAsk => 'Me demander';

  @override
  String get syConfBoth => 'Garder les deux';

  @override
  String syConfFrom(String name) {
    return 'Celui de $name reste';
  }

  @override
  String get syConfKept =>
      'La version écartée est conservée dans le dossier « .gatget-removed », sauf suppression définitive.';

  @override
  String get syConfNewer => 'Le plus récent reste';

  @override
  String get syConfirm => 'Vraiment synchroniser ?';

  @override
  String get syConfirmBody => 'Cela va au-delà de la copie de fichiers nouveaux et modifiés :';

  @override
  String get syConflict => 'Si un fichier a changé des deux côtés';

  @override
  String get syConflictBody => 'Ceux-ci diffèrent des deux côtés. Quelle version reste ?';

  @override
  String syConflicts(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n conflits', one: '1 conflit');
    return '$_temp0';
  }

  @override
  String get syDaily => 'Une fois par jour';

  @override
  String get syDelForever => 'Le supprimer définitivement là-bas';

  @override
  String get syDelKeep => 'Le déplacer là-bas dans « .gatget-removed »';

  @override
  String get syDelNever => 'Le laisser de l’autre côté';

  @override
  String get syDelete => 'Supprimer la synchronisation';

  @override
  String get syDeleteBody =>
      'Les fichiers des deux côtés restent tels quels. Seuls les réglages et l’historique disparaissent.';

  @override
  String get syDeletion => 'Si un fichier a été supprimé d’un côté';

  @override
  String get syDirection => 'Sens';

  @override
  String syDoneDeleted(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n supprimés', one: '1 supprimé');
    return '$_temp0';
  }

  @override
  String get syDoneNothing => 'Rien à faire';

  @override
  String syDoneTo(int n, String name) {
    return '$n vers $name';
  }

  @override
  String get syEdit => 'Modifier la synchronisation';

  @override
  String get syEmpty =>
      'Gardez deux dossiers identiques : sur ce téléphone, un NAS, un cloud ou un serveur. Rien n’est supprimé sans que vous le choisissiez.';

  @override
  String syEveryHours(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Toutes les $n heures',
      one: 'Toutes les heures',
    );
    return '$_temp0';
  }

  @override
  String syEveryMinutes(int n) {
    return 'Toutes les $n minutes';
  }

  @override
  String get syExchange => 'Remplacer les gros fichiers modifiés';

  @override
  String get syExchangeHint =>
      'Au-delà de 8 MiB, un fichier ne peut pas être écrasé sans risque. Un nouveau prend sa place : propriétaire et droits restent, pas les listes d’accès (ACL).';

  @override
  String get syExclude => 'Exclure';

  @override
  String get syExcludeHelp => 'Un par ligne, p. ex. *.tmp, cache/ ou photos/raw/*';

  @override
  String get syFilter => 'Ce qui est inclus';

  @override
  String get syFolderA => 'Premier dossier';

  @override
  String get syFolderB => 'Second dossier';

  @override
  String get syForAll => 'Pour tous';

  @override
  String get syHidden => 'Inclure les fichiers cachés';

  @override
  String get syHistory => 'Historique';

  @override
  String get syLater => 'Plus tard';

  @override
  String get syMaxSize => 'Plus gros fichier (MiB)';

  @override
  String get syNested => 'Un dossier se trouve dans l’autre. Choisissez-en deux distincts.';

  @override
  String get syNever => 'Seulement à la demande';

  @override
  String get syNeverRan => 'Pas encore synchronisé';

  @override
  String get syNoFolders => 'Aucun dossier ici';

  @override
  String get syNoLimit => 'Vide : aucune limite';

  @override
  String get syNotWhole => 'Choisissez un dossier, pas l’ensemble.';

  @override
  String get syNothing => 'Il n’y a rien à faire.';

  @override
  String get syNow => 'Synchroniser';

  @override
  String syNowOf(String name) {
    return 'Synchroniser $name';
  }

  @override
  String get syOneWay => 'Sens unique';

  @override
  String get syOneWayHint => 'Le premier dossier est l’original et n’est jamais modifié.';

  @override
  String syOnlyOpen(String name) {
    return '$name est joint via son serveur Proxmox. Cela ne marche que si l’app est ouverte et ce serveur actif.';
  }

  @override
  String syPairs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n paires de dossiers',
      one: '1 paire de dossiers',
    );
    return '$_temp0';
  }

  @override
  String syPlanBoth(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n fichiers sont gardés dans les deux versions',
      one: '1 fichier est gardé dans les deux versions',
    );
    return '$_temp0';
  }

  @override
  String syPlanChanged(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n fichiers modifiés vers $name',
      one: '1 fichier modifié vers $name',
    );
    return '$_temp0';
  }

  @override
  String syPlanCompare(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n fichiers de même taille sont comparés',
      one: '1 fichier de même taille est comparé',
    );
    return '$_temp0';
  }

  @override
  String syPlanDeleted(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n fichiers seront supprimés sur $name',
      one: '1 fichier sera supprimé sur $name',
    );
    return '$_temp0';
  }

  @override
  String syPlanMoved(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n fichiers vont dans « .gatget-removed » sur $name',
      one: '1 fichier va dans « .gatget-removed » sur $name',
    );
    return '$_temp0';
  }

  @override
  String syPlanNew(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n nouveaux fichiers vers $name',
      one: '1 nouveau fichier vers $name',
    );
    return '$_temp0';
  }

  @override
  String get syPreview => 'Aperçu';

  @override
  String syProgress(String done, String total) {
    return '$done sur $total';
  }

  @override
  String get sySchedule => 'Automatiquement';

  @override
  String get syScheduleHint =>
      'Android décide du moment exact. Une exécution peut durer dix minutes, la suivante reprend là. Rien d’alarmant, ni conflit ni mot de passe n’est décidé sans vous.';

  @override
  String get syScheduled => 'planifiée';

  @override
  String get syStop => 'Arrêter';

  @override
  String get syStopAlarm => 'Vous attend : quelque chose cloche';

  @override
  String get syStopCancelled => 'Arrêtée';

  @override
  String get syStopGone => 'Un dossier est absent';

  @override
  String get syStopLost => 'La connexion a été coupée ; la prochaine fois continue';

  @override
  String get syStopNoHost => 'La connexion manque ou son serveur n’est pas actif';

  @override
  String get syStopOffline => 'Injoignable';

  @override
  String get syStopSignIn => 'Connexion requise';

  @override
  String get syStopTooMany => 'Plus de 200 000 fichiers ; choisissez un dossier plus petit';

  @override
  String get syStopTrust => 'Le serveur s’identifie autrement qu’avant';

  @override
  String get sySwap => 'Inverser les dossiers';

  @override
  String get syTBroken =>
      'Écrasé seulement en partie lors d’une exécution interrompue et impossible à réparer pour l’instant. Il n’est modifié d’aucun des deux côtés.';

  @override
  String get syTChanged => 'A changé entre-temps ; la prochaine fois';

  @override
  String get syTDamaged => 'N’est pas arrivé intact et a été rejeté';

  @override
  String get syTFailed => 'Échec';

  @override
  String get syTKind => 'Ici un fichier, là un dossier';

  @override
  String get syTLarge => 'Modifié et de plus de 8 MiB ; voir « Remplacer les gros fichiers modifiés »';

  @override
  String get syTLink => 'Un lien ; ni suivi ni copié';

  @override
  String get syTName => 'L’autre côté n’accepte pas ce nom';

  @override
  String get syTPermission => 'Non autorisé';

  @override
  String get syTSameName => 'Un autre nom ne diffère que par la casse';

  @override
  String get syTUnreadable => 'Illisible';

  @override
  String get syTab => 'Synchro';

  @override
  String syTrouble(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$n laissés de côté', one: '1 laissé de côté');
    return '$_temp0';
  }

  @override
  String get syUnmetered => 'Pas en données mobiles';

  @override
  String get syUseFolder => 'Utiliser ce dossier';

  @override
  String syUsedBy(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n synchronisations ne marcheront plus',
      one: '1 synchronisation ne marchera plus',
    );
    return '$_temp0';
  }

  @override
  String get syVerify => 'Vérifier chaque fichier après la copie';

  @override
  String get syVerifyHint => 'Relit ce qui est arrivé. Cela consomme encore autant de données.';

  @override
  String get syVpnHint =>
      'Ce qui n’est joignable que par le VPN de cette app est synchronisé tant que l’app est ouverte.';

  @override
  String get syWeekly => 'Une fois par semaine';

  @override
  String get syWhere => 'Où se trouve le dossier ?';

  @override
  String get systemsHint => 'Rechercher nom, ID, tag ou nœud';

  @override
  String get takeSnapshot => 'Créer un instantané';

  @override
  String takeSnapshotOf(String name) {
    return 'Instantané de $name';
  }

  @override
  String get tapBackupToRestore => 'Touchez une sauvegarde pour la restaurer.';

  @override
  String get targetStorage => 'Stockage cible';

  @override
  String get taskAptUpdate => 'Actualisation des listes de paquets';

  @override
  String get taskBackup => 'Sauvegarde';

  @override
  String get taskClone => 'Clonage';

  @override
  String get taskConsole => 'Console';

  @override
  String get taskContinuesInBackground => 'La tâche continue sur le serveur si vous fermez cette fenêtre.';

  @override
  String get taskCreate => 'Création';

  @override
  String get taskDestroy => 'Suppression';

  @override
  String get taskEndedUnknown => 'Terminée sans résultat – consultez le journal';

  @override
  String taskFailed(String title, String exit) {
    return '$title – échec : $exit';
  }

  @override
  String taskFailedStatus(String status) {
    return 'Échec : $status';
  }

  @override
  String taskFailedTitle(String title) {
    return '$title – échec';
  }

  @override
  String get taskLog => 'Journal de la tâche';

  @override
  String get taskLogEmpty => 'Aucune sortie pour l’instant.';

  @override
  String get taskMigrate => 'Migration';

  @override
  String get taskOk => 'Terminée avec succès';

  @override
  String get taskReboot => 'Redémarrage';

  @override
  String get taskRestore => 'Restauration';

  @override
  String get taskResult => 'Résultat';

  @override
  String get taskResume => 'Reprise';

  @override
  String get taskRollback => 'Retour à l’instantané';

  @override
  String get taskRunning => 'En cours…';

  @override
  String get taskShutdown => 'Arrêt';

  @override
  String get taskSnapshot => 'Instantané';

  @override
  String get taskStart => 'Démarrage';

  @override
  String get taskStartAll => 'Tout démarrer';

  @override
  String taskStillRunning(String title) {
    return '$title – toujours en cours sur le serveur';
  }

  @override
  String get taskStop => 'Arrêt forcé';

  @override
  String get taskStopAll => 'Tout arrêter';

  @override
  String taskSucceeded(String title) {
    return '$title – terminé';
  }

  @override
  String taskSucceededWithWarnings(String title) {
    return '$title – terminé avec des avertissements : consultez le journal de la tâche';
  }

  @override
  String get taskSuspend => 'Mise en pause';

  @override
  String get taskType => 'Type';

  @override
  String taskUnknown(String title) {
    return '$title – résultat inconnu, consultez le journal de la tâche';
  }

  @override
  String taskWarnings(String status) {
    return 'Terminée avec des avertissements : $status';
  }

  @override
  String get tasksHistoryNote =>
      'Affiche les tâches que Proxmox conserve dans sa liste des tâches récentes (et, avec un filtre de nœud, l’historique des tâches de ce nœud).';

  @override
  String get tasksTitle => 'Tâches';

  @override
  String get template => 'Modèle';

  @override
  String get templatesTab => 'Modèles de conteneurs';

  @override
  String get terminalCloseSession => 'Fermer la session';

  @override
  String get terminalClosed => 'Session terminée';

  @override
  String terminalConnecting(String name) {
    return 'Connexion à $name…';
  }

  @override
  String get terminalCtrlHint => 'Ctrl s’applique à la touche suivante';

  @override
  String get terminalDuplicate => 'Ouvrir une deuxième session';

  @override
  String get terminalExitFullscreen => 'Quitter le plein écran';

  @override
  String get terminalFontBigger => 'Agrandir le texte';

  @override
  String get terminalFontSize => 'Taille du texte';

  @override
  String get terminalFontSmaller => 'Réduire le texte';

  @override
  String get terminalFullscreen => 'Plein écran';

  @override
  String get terminalGaveUp => 'Connexion perdue. Reconnexion au retour du réseau.';

  @override
  String get terminalGraphical => 'Console graphique';

  @override
  String get terminalHelp => 'Aide du terminal';

  @override
  String get terminalHideHint => 'Masquer';

  @override
  String get terminalInterrupt => 'Interrompre (Ctrl+C)';

  @override
  String get terminalIntro =>
      'Ouvrez un shell sur un nœud ou la console d’un conteneur en marche. Les VM ouvrent leur console graphique.';

  @override
  String get terminalIntroSessions =>
      'Les sessions restent ouvertes pendant que vous utilisez d’autres vues. Le gestionnaire de fichiers utilise les mêmes connexions SSH.';

  @override
  String get terminalKeyDown => 'Flèche bas';

  @override
  String get terminalKeyLeft => 'Flèche gauche';

  @override
  String get terminalKeyRight => 'Flèche droite';

  @override
  String get terminalKeyUp => 'Flèche haut';

  @override
  String get terminalKeyboard => 'Afficher ou masquer le clavier';

  @override
  String get terminalNewSession => 'Nouvelle session';

  @override
  String get terminalNewSessionNotice =>
      'Reconnecté. Il s’agit d’une nouvelle session ; les programmes lancés auparavant n’ont pas été repris.';

  @override
  String get terminalNoTargets => 'Aucun nœud ni conteneur en marche disponible';

  @override
  String terminalNodeShell(String node) {
    return 'Shell sur $node';
  }

  @override
  String get terminalNodeShellHint => 'Shell du nœud';

  @override
  String get terminalQuietConfirmed => 'La connexion fonctionne. La console n’a simplement encore rien envoyé.';

  @override
  String get terminalQuietGeneric => 'Certains systèmes n’affichent leur invite qu’après un appui sur Entrée.';

  @override
  String get terminalQuietTitle => 'Connecté – aucune sortie pour l’instant';

  @override
  String get terminalReconnect => 'Se reconnecter';

  @override
  String terminalReconnecting(int attempt) {
    return 'Connexion perdue. Reconnexion (tentative $attempt, nouvelle session)…';
  }

  @override
  String get terminalRetryNow => 'Réessayer maintenant';

  @override
  String get terminalSendEnter => 'Envoyer Entrée';

  @override
  String terminalSessionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count sessions', one: '$count session');
    return '$_temp0';
  }

  @override
  String get terminalTitle => 'Terminal';

  @override
  String get terminalWaitingForNetwork => 'Connexion interrompue, reconnexion…';

  @override
  String get tfaInvalid => 'Code refusé';

  @override
  String get tfaRecoveryHint => 'Saisissez l’une de vos clés de récupération.';

  @override
  String get tfaTitle => 'Authentification à deux facteurs';

  @override
  String get tfaTotpHint => 'Saisissez le code de votre application d’authentification.';

  @override
  String get tfaUseRecovery => 'Utiliser une clé de récupération';

  @override
  String get tfaUseTotp => 'Utiliser un code d’authentification';

  @override
  String get tfaWebauthnUnsupported =>
      'Ce compte utilise uniquement WebAuthn/passkeys comme second facteur, ce que l’app ne prend pas encore en charge. Configurez TOTP dans l’interface web Proxmox ou utilisez un jeton d’API.';

  @override
  String get themeDark => 'Sombre';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeSystem => 'Système';

  @override
  String get themeTitle => 'Thème';

  @override
  String todayAt(String time) {
    return 'Aujourd’hui, $time';
  }

  @override
  String get tokenHelpBody =>
      '1. Dans l’interface web Proxmox, ouvrez Centre de données → Permissions → Jetons d’API → Ajouter.\n2. Choisissez un utilisateur (par ex. root@pam) et un ID de jeton (par ex. gatget).\n3. Copiez le secret – il n’est affiché qu’une seule fois.\n4. Si la séparation des privilèges est activée, attribuez un rôle au jeton sous Centre de données → Permissions, par ex. PVEAuditor (lecture seule) ou PVEVMUser (marche/arrêt et console).\n\nL’ID du jeton a la forme utilisateur@realm!tokenid.';

  @override
  String get tokenHelpTitle => 'Comment créer un jeton d’API ?';

  @override
  String get tokenIdInvalid => 'Format : utilisateur@realm!tokenid';

  @override
  String get tokenIdLabel => 'ID du jeton';

  @override
  String get tokenSecretLabel => 'Secret';

  @override
  String get trademarkNote =>
      'Proxmox® est une marque déposée de Proxmox Server Solutions GmbH. GATGET Node est un projet open source indépendant, sans lien avec cette société.';

  @override
  String get tryDemo => 'Essayer la démo';

  @override
  String get type => 'Type';

  @override
  String get typeContainer => 'Conteneur (LXC)';

  @override
  String typeToConfirm(String value) {
    return 'Saisissez $value pour confirmer';
  }

  @override
  String get typeVm => 'Machine virtuelle (QEMU)';

  @override
  String get uefiHint => 'Firmware moderne ; ajoute un disque EFI';

  @override
  String get uniqueMac => 'Nouvelles adresses MAC';

  @override
  String get uniqueMacHint => 'Évite les conflits si l’original reste en marche';

  @override
  String get unprivileged => 'Non privilégié';

  @override
  String get unprivilegedContainer => 'Conteneur non privilégié';

  @override
  String get unprivilegedHint => 'Recommandé : root dans le conteneur n’est pas root sur l’hôte';

  @override
  String updatedMinutesAgo(int minutes) {
    return 'Actualisé il y a $minutes min';
  }

  @override
  String updatedSecondsAgo(int seconds) {
    return 'Actualisé il y a $seconds s';
  }

  @override
  String get updatesAndroidOnly => 'Les mises à jour ne peuvent être installées que dans l’app Android.';

  @override
  String get updatesAutoHint => 'Au plus une fois par jour au démarrage de l’app. Désactivé par défaut.';

  @override
  String get updatesAutoTitle => 'Rechercher automatiquement';

  @override
  String updatesAvailable(String version) {
    return 'La version $version est disponible';
  }

  @override
  String updatesAvailableShort(String version) {
    return '$version disponible';
  }

  @override
  String updatesBuild(String code) {
    return 'Build $code';
  }

  @override
  String get updatesCertificate => 'Certificat de signature';

  @override
  String get updatesCheckNow => 'Rechercher maintenant';

  @override
  String get updatesCheckPackage => 'Même ID d’application';

  @override
  String get updatesCheckSha => 'Le SHA-256 correspond à la somme de contrôle publiée';

  @override
  String get updatesCheckSignature => 'Signé avec le certificat installé';

  @override
  String get updatesCheckVersion => 'Build plus récent (versionCode)';

  @override
  String get updatesChecking => 'Recherche…';

  @override
  String get updatesChecksTitle => 'Contrôles avant l’installation';

  @override
  String updatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mises à jour',
      one: '$count mise à jour',
    );
    return '$_temp0';
  }

  @override
  String updatesDownload(String size) {
    return 'Télécharger et vérifier ($size)';
  }

  @override
  String get updatesDownloadFailed => 'Le téléchargement a échoué. Réessayez.';

  @override
  String get updatesDownloading => 'Téléchargement…';

  @override
  String get updatesFailed => 'La recherche de mises à jour a échoué. Vérifiez la connexion et réessayez.';

  @override
  String get updatesInstall => 'Installer';

  @override
  String get updatesInstallFailed => 'Le programme d’installation du système n’a pas pu être ouvert.';

  @override
  String get updatesInstallHint => 'Android demande une confirmation. Les serveurs et les réglages sont conservés.';

  @override
  String get updatesInstalled => 'Installée';

  @override
  String get updatesIntro =>
      'La recherche de mises à jour demande à GitHub quelle est la dernière version, sans compte ni jeton. GitHub voit votre adresse IP, comme n’importe quel site web ; rien d’autre n’est envoyé.';

  @override
  String updatesLastChecked(String time) {
    return 'Dernière recherche : $time';
  }

  @override
  String get updatesNeedsPermission =>
      'Autorisez GATGET Node à installer des applications dans les paramètres Android, puis touchez de nouveau Installer.';

  @override
  String get updatesNoApk => 'Cette version ne contient pas d’APK.';

  @override
  String get updatesNoPublicRelease =>
      'Aucune version publique trouvée. Tant que le dépôt est privé, l’app ne peut pas voir les versions sans identifiants, et elle n’en stocke jamais. Pour l’instant, installez les versions de test manuellement.';

  @override
  String get updatesOpenRelease => 'Ouvrir la page de la version';

  @override
  String get updatesRateLimited =>
      'La limite de GitHub pour les requêtes anonymes est atteinte. Réessayez dans une heure.';

  @override
  String get updatesRejected => 'Cet APK n’est pas proposé à l’installation.';

  @override
  String get updatesSignatureMismatch =>
      'L’APK est signé avec un autre certificat que l’app installée. Android ne l’installerait qu’après la désinstallation de l’app, ce qui supprime vos serveurs et vos réglages.';

  @override
  String get updatesSubtitle => 'Rechercher une nouvelle version sur GitHub';

  @override
  String get updatesUnreadable => 'Android ne peut pas lire l’APK ou sa signature.';

  @override
  String get updatesUpToDate => 'GATGET Node est à jour.';

  @override
  String get updatesVerified => 'Tous les contrôles sont réussis.';

  @override
  String get updatesVerifying => 'Vérification…';

  @override
  String get uptime => 'Actif depuis';

  @override
  String uptimeLabel(String uptime) {
    return 'Actif depuis $uptime';
  }

  @override
  String usedOf(String used, String total) {
    return '$used utilisés sur $total';
  }

  @override
  String get usernameHelper => 'Avec le realm, par ex. root@pam ou admin@pve';

  @override
  String get usernameLabel => 'Nom d’utilisateur';

  @override
  String get usernameRequired => 'Veuillez saisir le nom d’utilisateur';

  @override
  String get vChecksum => 'La somme de contrôle ne correspond pas à l’algorithme choisi';

  @override
  String get vCidr => 'Format adresse/préfixe, par ex. 192.168.1.20/24';

  @override
  String get vFileName => 'Nom de fichier ou extension invalide';

  @override
  String get vHostname => 'Lettres, chiffres et tirets uniquement ; pas de tiret au début ni à la fin';

  @override
  String get vHttpsOnly => 'Seules les URL HTTPS sont autorisées';

  @override
  String get vIp => 'Adresse IP invalide';

  @override
  String get vNewline => 'Retours à la ligne non autorisés';

  @override
  String get vOutOfRange => 'Valeur hors limites';

  @override
  String get vPasswordMismatch => 'Mots de passe différents';

  @override
  String vPasswordShort(int min) {
    return 'Au moins $min caractères';
  }

  @override
  String vRange(int min, int max) {
    return 'Autorisé : $min – $max';
  }

  @override
  String get vRequired => 'Obligatoire';

  @override
  String get vSnapshotName => 'Commencez par une lettre ; uniquement lettres, chiffres, - et _';

  @override
  String get vSshKey => 'Clé publique SSH invalide (une par ligne)';

  @override
  String get vTooLong => 'Trop long';

  @override
  String get vUrl => 'URL invalide';

  @override
  String get vUserName => 'Sans espaces, caractères de contrôle ni @';

  @override
  String get vVmidTaken => 'Cet ID est déjà utilisé';

  @override
  String get verified => 'Vérifiée';

  @override
  String get verifyFailed => 'Échec de la vérification';

  @override
  String get verifyNone => 'Non vérifiée';

  @override
  String get verifyNotSupported => 'Archive présente';

  @override
  String get vlanAware => 'Gère les VLAN';

  @override
  String get vlanTag => 'Tag VLAN (facultatif)';

  @override
  String get vlanTagHint => 'Laissez vide pour du trafic sans tag';

  @override
  String get vmConsoleDemo => 'La console graphique de la VM n’est pas disponible dans la démo.';

  @override
  String vmCreated(String name) {
    return 'VM $name créée';
  }

  @override
  String get vmDefaultsHint =>
      'Le type de CPU x86-64-v2-AES et VirtIO SCSI single sont utilisés, comme dans l’interface web Proxmox.';

  @override
  String vmDiskHint(String bus) {
    return 'Bus : $bus';
  }

  @override
  String get vmHotplugHint =>
      'Pour les VM en marche, les modifications du CPU et de la mémoire nécessitent la prise en charge du hotplug ; sinon, elles s’appliquent après le prochain redémarrage.';

  @override
  String get vmNameHint => 'par ex. win11-test';

  @override
  String get vmNetworkHint => 'La VM configure elle-même son adresse IP (DHCP ou dans l’invité).';

  @override
  String get vmSnapshotHint =>
      'Les instantanés nécessitent des disques qcow2 ou un stockage qui les prend en charge. Les instantanés ne remplacent pas les sauvegardes.';

  @override
  String get vmid => 'ID (VMID)';

  @override
  String get vmidHint => 'Suggéré par le serveur ; doit être unique dans le cluster';

  @override
  String vncConnecting(String name) {
    return 'Connexion à $name…';
  }

  @override
  String get vncCtrlAltDel => 'Envoyer Ctrl+Alt+Suppr';

  @override
  String get vncEnded => 'La console a été fermée';

  @override
  String get vncHelp =>
      'Touchez pour cliquer, maintenez pour un clic droit, maintenez et déplacez pour glisser. Zoomez avec deux doigts.';

  @override
  String get vncKeyboard => 'Clavier';

  @override
  String get vncLayout => 'Disposition du clavier dans la VM';

  @override
  String get vncLayoutDe => 'Allemand';

  @override
  String get vncLayoutFr => 'Français';

  @override
  String get vncLayoutUs => 'Anglais (US)';

  @override
  String get vncPaste => 'Saisir le presse-papiers';

  @override
  String get vncPasteDo => 'Saisir';

  @override
  String get vncPasteEmpty => 'Le presse-papiers ne contient pas de texte.';

  @override
  String vncPasteEnters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Entrée (⏎) est pressée $count fois. Dans une console, cela exécute des commandes.',
      one: 'Entrée (⏎) est pressée une fois. Dans une console, cela exécute des commandes.',
    );
    return '$_temp0';
  }

  @override
  String vncPasteMissing(String chars) {
    return 'Absent du clavier choisi, sera ignoré : $chars';
  }

  @override
  String get vncPasteTitle => 'Saisir ceci dans la VM ?';

  @override
  String vncPasteTooLong(int max) {
    return 'Le texte est trop long. Au maximum $max caractères peuvent être saisis.';
  }

  @override
  String vncScreen(String name) {
    return 'Écran de $name';
  }

  @override
  String get vncSkipped => 'Certains caractères n’existent pas sur le clavier choisi et ont été omis.';

  @override
  String get vpnAdd => 'Ajouter un profil VPN';

  @override
  String get vpnAddFile => 'Importer un fichier ou une archive';

  @override
  String get vpnAddFileHint => 'Configuration (.conf) ou ZIP';

  @override
  String get vpnAddManual => 'Créer manuellement';

  @override
  String get vpnAddManualHint => 'Avec vos propres clés';

  @override
  String get vpnAddPeer => 'Ajouter un autre pair';

  @override
  String get vpnAddQr => 'Scanner un code QR';

  @override
  String get vpnAddQrHint => 'Par exemple depuis votre FRITZ!Box';

  @override
  String get vpnAddresses => 'Adresses';

  @override
  String get vpnAddressesHint => 'Adresse de cet appareil dans le VPN. Séparez-en plusieurs par des virgules.';

  @override
  String get vpnAdvanced => 'Avancé';

  @override
  String get vpnAllTraffic => 'Tout le trafic de GATGET Node passe par ce VPN.';

  @override
  String get vpnAllow => 'Continuer';

  @override
  String get vpnAllowedIps => 'Réseaux derrière';

  @override
  String get vpnAllowedIpsHint => 'Seuls ceux-ci passent par le VPN, par exemple 192.168.178.0/24.';

  @override
  String get vpnAssignFirst => 'Associez d’abord un serveur.';

  @override
  String get vpnAuto => 'Automatique';

  @override
  String vpnAutoFor(String name) {
    return 'Automatique pour $name';
  }

  @override
  String get vpnAutoHint =>
      'Se connecte seulement si votre serveur est injoignable autrement, et se déconnecte à la maison.';

  @override
  String get vpnAutomaticValue => 'Automatique';

  @override
  String get vpnByHandHint =>
      'Sans serveur Proxmox, vous vous connectez à la main. Toutes les connexions de l’app passent alors par le VPN.';

  @override
  String get vpnChoose => 'Quelle connexion ?';

  @override
  String get vpnConnect => 'Connecter';

  @override
  String get vpnConsentNote =>
      'Android demande une fois si GATGET Node peut établir une connexion VPN. Elle ne sert qu’à joindre vos serveurs.';

  @override
  String get vpnDeleteBody =>
      'Le profil et ses clés sont supprimés de cet appareil. La connexion reste dans votre routeur ; supprimez-la aussi là-bas si elle ne sert plus.';

  @override
  String vpnDeleteTitle(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String get vpnDenied =>
      'Android n’a pas autorisé le VPN. Si une autre appli utilise le « VPN permanent », désactivez-le d’abord dans les réglages VPN.';

  @override
  String get vpnDisconnect => 'Déconnecter';

  @override
  String get vpnDns => 'Serveurs DNS';

  @override
  String get vpnEditTitle => 'Modifier le profil VPN';

  @override
  String get vpnEmptyText =>
      'Ajoutez la connexion WireGuard de votre routeur. Si votre serveur n’est pas joignable directement, GATGET Node se connecte alors tout seul.';

  @override
  String get vpnEmptyTitle => 'Votre réseau domestique, partout';

  @override
  String get vpnEndpoint => 'Serveur VPN';

  @override
  String get vpnEndpointField => 'Adresse et port';

  @override
  String get vpnErAddress => 'L’adresse de cet appareil manque ou n’est pas valide.';

  @override
  String get vpnErAllowedIps => 'Saisissez des réseaux comme 192.168.178.0/24.';

  @override
  String get vpnErCameraDenied =>
      'GATGET Node ne peut pas utiliser l’appareil photo. Autorisez-le dans les réglages de l’appli ou importez un fichier.';

  @override
  String get vpnErDamaged => 'L’archive est endommagée.';

  @override
  String get vpnErDns => 'Un serveur DNS n’est pas valide.';

  @override
  String get vpnErDuplicate => 'La même clé publique apparaît deux fois.';

  @override
  String get vpnErEmpty => 'Cette archive ne contient aucune configuration WireGuard.';

  @override
  String get vpnErEndpoint => 'Saisissez une adresse avec port, par exemple home.example.net:51820.';

  @override
  String vpnErLine(String message, int line) {
    return '$message (ligne $line)';
  }

  @override
  String get vpnErNoCamera => 'Cet appareil n’a pas d’appareil photo utilisable.';

  @override
  String get vpnErNoPeer => 'Le serveur VPN avec son adresse et ses réseaux manque.';

  @override
  String get vpnErNotConfig => 'Ce n’est pas une configuration WireGuard.';

  @override
  String get vpnErNumber => 'Un nombre est hors limites.';

  @override
  String get vpnErOwnKey => 'La clé du serveur VPN est celle de cet appareil. Saisissez la clé publique du routeur.';

  @override
  String get vpnErPrivateKey => 'La clé privée manque ou n’est pas valide.';

  @override
  String get vpnErPsk => 'La clé pré-partagée n’est pas valide.';

  @override
  String get vpnErPublicKey => 'La clé publique manque ou n’est pas valide.';

  @override
  String get vpnErSyntax => 'Une ligne est incompréhensible.';

  @override
  String get vpnErTooLarge => 'Le fichier est trop volumineux.';

  @override
  String get vpnErUnreadable => 'Le fichier n’a pas pu être lu.';

  @override
  String get vpnErUnsupported => 'Cette archive est chiffrée ou d’un type inconnu.';

  @override
  String get vpnForServers => 'Pour ces serveurs';

  @override
  String get vpnForServersHint => 'Chaque serveur utilise un seul profil VPN.';

  @override
  String get vpnGenerate => 'Générer une nouvelle clé';

  @override
  String get vpnGuide => 'Guide pour FRITZ!Box';

  @override
  String get vpnGuide1 =>
      'Sur un ordinateur, ouvrez fritz.box et vérifiez sous Internet > Compte MyFRITZ! que la FRITZ!Box est joignable depuis Internet.';

  @override
  String get vpnGuide2 => 'Ouvrez Internet > Autorisations > VPN (WireGuard) et choisissez Ajouter une connexion.';

  @override
  String get vpnGuide3 => 'Choisissez Connecter un seul appareil, saisissez un nom comme « GATGET Node » et confirmez.';

  @override
  String get vpnGuide4 =>
      'La FRITZ!Box affiche un code QR. Scannez-le ici. N’utilisez cette connexion que sur cet appareil.';

  @override
  String get vpnHandshake => 'Dernier handshake';

  @override
  String get vpnHomeOnly => 'Uniquement le réseau domestique';

  @override
  String get vpnHomeOnlyHint => 'Tout le reste passe hors du VPN. Recommandé.';

  @override
  String get vpnHowKeys => 'Vos clés restent chiffrées sur cet appareil.';

  @override
  String get vpnHowOne =>
      'Android n’autorise qu’un VPN à la fois. GATGET Node n’en déconnecte jamais un autre sans demander. Tant qu’il est actif, le VPN intégré attend.';

  @override
  String get vpnHowOnlyApp =>
      'Seul GATGET Node utilise ce VPN. Le navigateur et les autres applis ne sont pas concernés.';

  @override
  String get vpnHowTitle => 'Bon à savoir';

  @override
  String vpnIgnored(String names) {
    return 'Non utilisé ici : $names';
  }

  @override
  String get vpnImportTitle => 'Configurer le VPN';

  @override
  String get vpnKeepSecret => 'Enregistrée. Laissez vide pour la conserver.';

  @override
  String get vpnKeepalive => 'Keepalive persistant (secondes)';

  @override
  String get vpnListenPort => 'Port d’écoute';

  @override
  String get vpnMtu => 'MTU';

  @override
  String get vpnName => 'Nom';

  @override
  String get vpnNetworks => 'Réseaux';

  @override
  String get vpnNoServer => 'Aucun serveur associé';

  @override
  String get vpnNoServersYet => 'Vous n’avez pas encore de serveur. Associez le VPN quand vous en ajouterez un.';

  @override
  String vpnNotCovered(String address) {
    return '$address n’est pas dans les réseaux de ce VPN. Le serveur est injoignable ainsi.';
  }

  @override
  String get vpnOpenSettings => 'Réglages VPN';

  @override
  String get vpnPeer => 'Serveur VPN (pair)';

  @override
  String get vpnPrAutoOff => 'Le VPN n’est pas connecté';

  @override
  String get vpnPrAutoOffHint =>
      'Le serveur n’est pas joignable directement et la connexion automatique est désactivée.';

  @override
  String get vpnPrBehind => 'VPN établi, le serveur ne répond pas';

  @override
  String get vpnPrBehindHint =>
      'Vérifiez que le serveur fonctionne et que son adresse fait partie des réseaux du profil VPN.';

  @override
  String get vpnPrConfig => 'Profil VPN non valide';

  @override
  String get vpnPrConfigHint => 'Vérifiez les réglages WireGuard du profil.';

  @override
  String get vpnPrConsent => 'Android a besoin de votre accord';

  @override
  String get vpnPrConsentHint =>
      'GATGET Node ne peut pas établir de VPN pour l’instant. Android redemande après l’utilisation d’une autre appli VPN.';

  @override
  String get vpnPrDisplaced => 'Un autre VPN a pris le relais';

  @override
  String get vpnPrDns => 'Serveur VPN introuvable';

  @override
  String get vpnPrDnsHint =>
      'L’adresse de votre routeur est introuvable. Vérifiez son DNS dynamique, par exemple MyFRITZ!.';

  @override
  String get vpnPrForeign => 'Un autre appareil a cette adresse';

  @override
  String get vpnPrForeignHint => 'Ce qui répond ici n’a pas le certificat de votre serveur. Rien ne lui a été envoyé.';

  @override
  String get vpnPrHandshake => 'Le serveur VPN ne répond pas';

  @override
  String get vpnPrHandshakeHint =>
      'Votre routeur est peut-être hors ligne, ou ce réseau bloque WireGuard. Vérifiez aussi que la connexion existe encore dans le routeur.';

  @override
  String get vpnPrKeys => 'Clés du VPN manquantes';

  @override
  String get vpnPrKeysHint =>
      'Android n’a plus les clés de ce profil. Importez-le à nouveau ou saisissez-les dans le profil.';

  @override
  String get vpnPrOffline => 'Pas de réseau';

  @override
  String get vpnPrOfflineHint =>
      'Cet appareil est hors ligne. GATGET Node se reconnectera dès qu’un réseau sera disponible.';

  @override
  String get vpnPrOther => 'Un autre VPN est actif';

  @override
  String get vpnPrOtherHint =>
      'Votre serveur Proxmox est injoignable par cette connexion. Désactivez l’autre VPN pour que GATGET Node puisse se connecter à votre réseau domestique.';

  @override
  String get vpnPrOtherPlainHint =>
      'Votre serveur Proxmox est injoignable par cette connexion. Vérifiez l’autre VPN ou désactivez-le.';

  @override
  String get vpnPrPaused => 'Le VPN est déconnecté';

  @override
  String get vpnPrPausedHint => 'Vous l’avez déconnecté. Il reste arrêté jusqu’à votre prochaine connexion.';

  @override
  String get vpnPrService => 'Le VPN n’a pas pu démarrer';

  @override
  String get vpnPrServiceHint => 'Android n’a pas démarré le service VPN. Réessayez.';

  @override
  String get vpnPrUnreachable => 'Serveur injoignable';

  @override
  String get vpnPrUnreachableHint =>
      'Le serveur ne répond pas dans votre réseau domestique. Vérifiez qu’il fonctionne.';

  @override
  String get vpnPrivateKey => 'Clé privée';

  @override
  String get vpnProfile => 'Profil VPN';

  @override
  String get vpnPsk => 'Clé pré-partagée';

  @override
  String get vpnPublicKey => 'Clé publique';

  @override
  String get vpnPublicKeyHint => 'Saisissez celle-ci dans votre routeur.';

  @override
  String get vpnQrPrompt => 'Visez le code QR de la connexion WireGuard';

  @override
  String get vpnRemoteAccess => 'Accès à distance';

  @override
  String get vpnRemoteNone => 'Non configuré';

  @override
  String get vpnRemovePeer => 'Retirer le pair';

  @override
  String get vpnRemovePsk => 'Retirer la clé enregistrée';

  @override
  String get vpnReplaceBody =>
      'Android n’autorise qu’un VPN à la fois. Si vous vous connectez maintenant, le VPN de l’autre appli s’arrête, pour toutes les applis.';

  @override
  String get vpnReplaceDo => 'Déconnecter et connecter';

  @override
  String get vpnReplaceTitle => 'Déconnecter l’autre VPN ?';

  @override
  String get vpnSaveTest => 'Enregistrer et tester';

  @override
  String get vpnSaved => 'Profil VPN enregistré';

  @override
  String vpnServerUses(String name) {
    return 'Utilise actuellement $name';
  }

  @override
  String get vpnSetUp => 'Configurer l’accès à distance';

  @override
  String get vpnShareKeyNote =>
      'Gardez le fichier ou le code QR en lieu sûr : il contient la clé de votre réseau. Ne l’utilisez pas sur un second appareil.';

  @override
  String get vpnStBlocked => 'Limité par un autre VPN';

  @override
  String get vpnStDirect => 'Connecté directement';

  @override
  String get vpnStLocal => 'Connecté en local';

  @override
  String get vpnStOff => 'Non connecté';

  @override
  String get vpnStOther => 'Connecté via le VPN existant';

  @override
  String get vpnStReady => 'Prêt';

  @override
  String get vpnStStarting => 'Connexion du VPN';

  @override
  String get vpnStTunnel => 'VPN connecté';

  @override
  String get vpnStUnreachable => 'Injoignable';

  @override
  String vpnStrayDns(String address) {
    return 'Le serveur DNS $address n’est pas dans les réseaux de ce VPN. Des noms pourraient rester introuvables.';
  }

  @override
  String get vpnSubtitle => 'Accédez à votre réseau domestique de partout';

  @override
  String vpnSwitches(String name) {
    return 'Passe à $name';
  }

  @override
  String get vpnTest => 'Tester la connexion';

  @override
  String get vpnTestAtHome =>
      'À la maison, ce test peut échouer même si tout va bien : certains routeurs ne répondent pas de l’intérieur. Désactivez le Wi-Fi et testez en données mobiles.';

  @override
  String get vpnTestOk => 'Tout fonctionne';

  @override
  String vpnTestOkHint(String name) {
    return '$name a été joint par le VPN et reconnu à son certificat.';
  }

  @override
  String get vpnTesting => 'Test de la connexion…';

  @override
  String get vpnThisDevice => 'Cet appareil';

  @override
  String get vpnTitle => 'Accès à distance et VPN';

  @override
  String get vpnTraffic => 'Reçu / envoyé';

  @override
  String get vpnUnsupported => 'Le VPN intégré n’est disponible que sur Android.';

  @override
  String get vpnUpHint =>
      'Toutes les connexions de l’app passent par le VPN jusqu’à ce que vous le coupiez ou quittiez l’app plus longtemps.';

  @override
  String vpnViaProfile(String name) {
    return 'Se connecter via $name';
  }

  @override
  String get vpnWay => 'Accès au serveur';

  @override
  String get vpnWayDirect => 'Direct';

  @override
  String get vpnWayHint => 'Hors de chez vous, le serveur est joint par un profil VPN.';

  @override
  String get vpnWgSettings => 'Réglages WireGuard';

  @override
  String wearout(String value) {
    return 'Usure $value';
  }

  @override
  String get welcomeAlone => 'Commencer sans Proxmox';

  @override
  String get welcomeAloneHint => 'Proxmox VE peut être ajouté à tout moment.';

  @override
  String get welcomeFeature1 =>
      'Charge, instances et sauvegardes en un coup d’œil – démarrage, arrêt ou console d’une simple pression.';

  @override
  String get welcomeFeature1Title => 'Votre homelab dans la poche';

  @override
  String get welcomeFeature2 =>
      'Connexion HTTPS directe avec épinglage de certificat. Les secrets restent dans le stockage sécurisé de votre appareil.';

  @override
  String get welcomeFeature2Title => 'La sécurité dès la conception';

  @override
  String get welcomeFeature3 =>
      'Gratuite et open source. Pas de compte, pas de cloud, pas de télémétrie, pas de publicité.';

  @override
  String get welcomeFeature3Title => 'Libre et privée';

  @override
  String get welcomeFiles =>
      'Serveurs, NAS, Nextcloud et dossiers de ce téléphone au même endroit : modifiez, copiez et synchronisez.';

  @override
  String get welcomeFilesTitle => 'Tous vos fichiers';

  @override
  String get welcomeProxmox => 'Connecter Proxmox VE';

  @override
  String get welcomeSubtitle => 'Proxmox VE, fichiers et terminal pour votre serveur personnel. Open source.';

  @override
  String get welcomeTitle => 'Bienvenue dans GATGET Node';

  @override
  String get win11NeedsUefi => 'Windows 11 nécessite UEFI et un TPM ; les deux sont ajoutés automatiquement.';

  @override
  String get windowsHint =>
      'Windows a besoin des pilotes VirtIO pour les périphériques disque et réseau par défaut. Les réglages par défaut de Proxmox pour Windows utilisent à la place des périphériques émulés.';

  @override
  String get withRam => 'avec RAM';

  @override
  String get yes => 'Oui';

  @override
  String yesterdayAt(String time) {
    return 'Hier, $time';
  }

  @override
  String get zfsPool => 'Pool ZFS';
}
