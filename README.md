# linux-checkup

[![CI](https://github.com/Adieali/linux-checkup/actions/workflows/ci.yml/badge.svg)](https://github.com/Adieali/linux-checkup/actions/workflows/ci.yml)

La plateforme Debian que [linux-doctor](https://github.com/Adieali/linux-doctor) aurait voulu trouver : chaque incident du défi devient un réglage Ansible, une alerte Prometheus testée et un runbook.

linux-doctor montre 30 pannes de production et leur réparation. linux-checkup reprend la section « En prod » de chaque scénario et la met en code : ce qui évite la panne est posé par le playbook et contrôlé par Molecule sur les machines, ce qui l'aurait annoncée est une règle d'alerte, testée avec promtool sur les métriques de la panne, et chaque alerte renvoie à son runbook.

## Ce que monte le dépôt

Cinq serveurs Debian 13, montés par un seul playbook (`site.yml`) :

| Machine | Contenu |
|---|---|
| `front1`, `front2` | HAProxy en HTTP et HTTPS, keepalived (VIP partagée, VRRP en unicast), nginx, un service de démo |
| `db1` | PostgreSQL primaire, Redis |
| `db2` | PostgreSQL réplique, en streaming sur un slot |
| `mon` | Prometheus, Alertmanager, blackbox_exporter, sauvegardes, archivage continu des WAL, exercice de restauration |

Sur chaque serveur : pare-feu nftables, cache DNS local, journal persistant, SSH durci, node_exporter, et des métriques maison publiées chaque minute pour ce qu'aucun exporter ne donne (`roles/base/files/textfile/`).

Les sauvegardes passent par `pg_basebackup`, contrôlées par `pg_verifybackup` avant d'être publiées. Les WAL sont archivés en continu par pg_receivewal, et chaque semaine un exercice restaure la dernière sauvegarde à part, rejoue les WAL, passe `pg_amcheck` et une requête métier.

## Démarrage

Prérequis : Docker (le démon natif, sous Linux ou WSL 2), Python 3 et rsync.

```bash
git clone https://github.com/Adieali/linux-checkup.git
cd linux-checkup
python3 -m venv ~/.venv-checkup && ~/.venv-checkup/bin/pip install -r requirements.txt
export PATH=~/.venv-checkup/bin:$PATH

molecule test        # crée les 5 serveurs, applique site.yml deux fois (idempotence), vérifie, détruit
```

Pour garder le lab et s'y promener :

```bash
molecule converge                                  # monte le lab, ou le met à jour
molecule verify                                    # les contrôles de molecule/default/verify.yml
docker exec -it db1 bash                           # un shell sur un serveur
docker exec mon curl -s localhost:9093/api/v2/alerts   # les alertes en cours, vues par Alertmanager
molecule destroy
```

Les alertes et leurs runbooks se testent sans lab :

```bash
docker run --rm -v "$PWD/prometheus:/p" --entrypoint sh prom/prometheus:v3.14.0 -c 'promtool test rules /p/tests/*.yml'
./scripts/check-runbooks.sh
```

Les mots de passe et la petite AC du lab sont générés au premier passage dans `.credentials/`, ignoré par git.

## Les 30 incidents

Le détail des réglages et ce que Molecule en vérifie : [docs/incidents.md](docs/incidents.md).

| # | Scénario linux-doctor | Alertes |
|---|---|---|
| 01 | [Le disque est plein, et rien ne l'explique](https://github.com/Adieali/linux-doctor/tree/main/scenarios/01-disque-plein-inexplique) | [BackupMissingOnDisk](runbooks/BackupMissingOnDisk.md) |
| 02 | [Chaque rotation de logs remplit un peu plus le disque](https://github.com/Adieali/linux-doctor/tree/main/scenarios/02-chaque-rotation-remplit-le-disque) | [LogFileSparse](runbooks/LogFileSparse.md) |
| 03 | [Certaines requêtes prennent 5 secondes pile](https://github.com/Adieali/linux-doctor/tree/main/scenarios/03-cinq-secondes-pile) | [DnsResolverDown](runbooks/DnsResolverDown.md), un par résolveur |
| 04 | [limits.conf a été augmenté, l'appli plafonne toujours](https://github.com/Adieali/linux-doctor/tree/main/scenarios/04-plafonne-malgre-limits-conf) | [ProcessFdNearLimit](runbooks/ProcessFdNearLimit.md), [UnitTasksNearLimit](runbooks/UnitTasksNearLimit.md), [TcpCloseWaitStuck](runbooks/TcpCloseWaitStuck.md) |
| 05 | [L'OOM killer tue la base chaque nuit](https://github.com/Adieali/linux-doctor/tree/main/scenarios/05-la-base-tuee-chaque-nuit) | [CgroupMemoryMaxHit](runbooks/CgroupMemoryMaxHit.md) |
| 06 | [« Cannot assign requested address » aux heures de pointe](https://github.com/Adieali/linux-doctor/tree/main/scenarios/06-cannot-assign-aux-heures-de-pointe) | [EphemeralPortsNearExhaustion](runbooks/EphemeralPortsNearExhaustion.md) |
| 07 | [Les gros transferts se figent, les petits passent](https://github.com/Adieali/linux-doctor/tree/main/scenarios/07-les-gros-transferts-se-figent) | [PathMtuReduced](runbooks/PathMtuReduced.md) |
| 08 | [Le disque de la base primaire se remplit](https://github.com/Adieali/linux-doctor/tree/main/scenarios/08-le-disque-de-la-base-se-remplit) | [PostgresReplicationSlotInactive](runbooks/PostgresReplicationSlotInactive.md), [PostgresWalVolumeFilling](runbooks/PostgresWalVolumeFilling.md) |
| 09 | [Une migration fige toute la prod](https://github.com/Adieali/linux-doctor/tree/main/scenarios/09-une-migration-fige-la-prod) | [PostgresLongTransaction](runbooks/PostgresLongTransaction.md) |
| 10 | [« remaining connection slots are reserved »](https://github.com/Adieali/linux-doctor/tree/main/scenarios/10-remaining-connection-slots-are-reserved) | [PostgresConnectionsNearLimit](runbooks/PostgresConnectionsNearLimit.md), par rôle et pour la base |
| 11 | [Les clients ne voient pas leurs commandes](https://github.com/Adieali/linux-doctor/tree/main/scenarios/11-les-clients-ne-voient-pas-leurs-commandes) | [PostgresReplicaLagging](runbooks/PostgresReplicaLagging.md), [PostgresReplayPaused](runbooks/PostgresReplayPaused.md) |
| 12 | [Un DELETE sans WHERE, et les commandes continuent d'arriver](https://github.com/Adieali/linux-doctor/tree/main/scenarios/12-un-delete-sans-where) | [PostgresReplicationSlotInactive](runbooks/PostgresReplicationSlotInactive.md) (slot de l'archive) |
| 13 | [La sauvegarde existe mais ne se restaure pas](https://github.com/Adieali/linux-doctor/tree/main/scenarios/13-la-sauvegarde-ne-se-restaure-pas) | [BackupRestoreTestStale](runbooks/BackupRestoreTestStale.md) |
| 14 | [Redis refuse les écritures](https://github.com/Adieali/linux-doctor/tree/main/scenarios/14-redis-refuse-les-ecritures) | [RedisBgsaveFailing](runbooks/RedisBgsaveFailing.md), [RedisEvicting](runbooks/RedisEvicting.md) |
| 15 | [Le certificat est valide, les partenaires ne passent plus](https://github.com/Adieali/linux-doctor/tree/main/scenarios/15-les-partenaires-ne-passent-plus) | [TlsChainInvalid](runbooks/TlsChainInvalid.md), [TlsCertificateExpiring](runbooks/TlsCertificateExpiring.md) |
| 16 | [Le serveur répond au réseau d'admin, mais plus à la prod](https://github.com/Adieali/linux-doctor/tree/main/scenarios/16-repond-a-l-admin-pas-a-la-prod) | [ReversePathFilterDrops](runbooks/ReversePathFilterDrops.md) |
| 17 | [Une commande sur trois échoue, et tous les serveurs sont verts](https://github.com/Adieali/linux-doctor/tree/main/scenarios/17-une-commande-sur-trois-echoue) | [HaproxyServerDown](runbooks/HaproxyServerDown.md), [HaproxyServerErrors](runbooks/HaproxyServerErrors.md) |
| 18 | [Deux serveurs ont la VIP en même temps](https://github.com/Adieali/linux-doctor/tree/main/scenarios/18-deux-serveurs-ont-la-vip) | [VipSplitBrain](runbooks/VipSplitBrain.md), [VipMissing](runbooks/VipMissing.md) |
| 19 | [La première commande du matin échoue](https://github.com/Adieali/linux-doctor/tree/main/scenarios/19-la-premiere-commande-du-matin-echoue) | aucune, raison dans [docs/incidents.md](docs/incidents.md) |
| 20 | [Le transporteur répond à curl, pas au service](https://github.com/Adieali/linux-doctor/tree/main/scenarios/20-le-transporteur-repond-a-curl) | aucune, raison dans [docs/incidents.md](docs/incidents.md) |
| 21 | [Le nom résout vers le mauvais serveur](https://github.com/Adieali/linux-doctor/tree/main/scenarios/21-le-nom-resout-vers-le-mauvais-serveur) | [EtcHostsOverride](runbooks/EtcHostsOverride.md) |
| 22 | [Le serveur ne redémarre plus](https://github.com/Adieali/linux-doctor/tree/main/scenarios/22-le-serveur-ne-redemarre-plus) | [FstabInvalid](runbooks/FstabInvalid.md), [NotRebootedRecently](runbooks/NotRebootedRecently.md) |
| 23 | [Le service tombe seulement au boot](https://github.com/Adieali/linux-doctor/tree/main/scenarios/23-le-service-tombe-seulement-au-boot) | [SystemdUnitFailed](runbooks/SystemdUnitFailed.md) |
| 24 | [Le serveur n'est plus patché depuis trois mois](https://github.com/Adieali/linux-doctor/tree/main/scenarios/24-plus-patche-depuis-trois-mois) | [DpkgBrokenPackages](runbooks/DpkgBrokenPackages.md), [SecurityUpdatesPending](runbooks/SecurityUpdatesPending.md) |
| 25 | [L'audit SSH doit passer, sans couper le transporteur](https://github.com/Adieali/linux-doctor/tree/main/scenarios/25-l-audit-ssh-sans-couper-le-transporteur) | aucune, raison dans [docs/incidents.md](docs/incidents.md) |
| 26 | [Plus personne ne peut se connecter](https://github.com/Adieali/linux-doctor/tree/main/scenarios/26-plus-personne-ne-peut-se-connecter) | [SshAccountDenied](runbooks/SshAccountDenied.md) |
| 27 | [Les erreurs de la nuit ont disparu](https://github.com/Adieali/linux-doctor/tree/main/scenarios/27-les-erreurs-de-la-nuit-ont-disparu) | [JournalMessagesSuppressed](runbooks/JournalMessagesSuppressed.md) |
| 28 | [L'export de nuit arrive corrompu chez le partenaire](https://github.com/Adieali/linux-doctor/tree/main/scenarios/28-l-export-arrive-corrompu) | [UnmanagedCronJob](runbooks/UnmanagedCronJob.md) |
| 29 | [Le serveur parle à une adresse inconnue](https://github.com/Adieali/linux-doctor/tree/main/scenarios/29-le-serveur-parle-a-une-adresse-inconnue) | [PersistenceIndicator](runbooks/PersistenceIndicator.md) |
| 30 | [Tout est tombé en même temps](https://github.com/Adieali/linux-doctor/tree/main/scenarios/30-tout-est-tombe-en-meme-temps) | [DeletedFilesHoldingSpace](runbooks/DeletedFilesHoldingSpace.md), [FilesystemAlmostFull](runbooks/FilesystemAlmostFull.md), [PostgresVerboseLogging](runbooks/PostgresVerboseLogging.md) |

Deux alertes surveillent la supervision elle-même : [ScrapeTargetDown](runbooks/ScrapeTargetDown.md) et [TextfileStale](runbooks/TextfileStale.md).

## Organisation

```
site.yml                  playbook unique
group_vars/               variables de la plateforme (all, monitoring)
roles/base                socle de chaque serveur, pare-feu, métriques maison
roles/front               HAProxy, keepalived, nginx, service de démo, AC du lab
roles/postgresql          primaire, réplique, slots, rôles par composant
roles/redis
roles/backup              sauvegardes, archivage des WAL, exercice de restauration
prometheus/rules          règles d'alerte, par domaine
prometheus/tests          tests promtool, un fichier par scénario
runbooks                  un fichier par alerte
molecule/default          le lab : 5 conteneurs, verify.yml
```

## Ce que le lab ne couvre pas

- auditd : l'audit du noyau n'est pas isolé par conteneur.
- Des disques séparés : journaux et données partagent le disque du conteneur, le disque des sauvegardes est un dossier monté.
- L'envoi des alertes : Alertmanager a un récepteur vide, les alertes se lisent dans son interface.
- Un proxy sortant (incident 20) : le réglage n'est posé que si `http_proxy_url` est défini.
- D'autres distributions que Debian 13.

Licence MIT.
