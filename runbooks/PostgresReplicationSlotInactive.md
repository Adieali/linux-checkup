# PostgresReplicationSlotInactive

## Ce que dit l'alerte

Le slot de réplication `slot_name` du primaire n'a plus de lecteur depuis 15 minutes. Sur cette plateforme, un slot par réplique, et le slot `mon` pour l'archivage continu des WAL (pg_receivewal sur la machine des sauvegardes).

## Impact

Un slot inactif empêche PostgreSQL de recycler les WAL que son lecteur n'a pas encore reçus :

- `pg_wal` grossit. `max_slot_wal_keep_size` borne ce qu'un slot peut retenir : au-delà, le slot est invalidé (`wal_status` passe à `lost`) et la base reste debout.
- Une réplique dont le slot est invalidé ne peut plus rattraper par le flux : il faut la reconstruire (`pg_basebackup`), ce qui peut prendre des heures sur un lien lent.
- Pour le slot `mon`, l'archive des WAL s'arrête : une restauration à l'instant précis n'est plus possible au-delà du moment de l'arrêt.

## Premières commandes

Sur le primaire :

```sql
select slot_name, active, wal_status, safe_wal_size,
       pg_size_pretty(pg_current_wal_lsn() - restart_lsn) as retenu
from pg_replication_slots;
select client_addr, state, sent_lsn, replay_lsn from pg_stat_replication;
```

Sur le lecteur : `systemctl status postgresql@17-main` (réplique) ou `systemctl status pg-receivewal` et `journalctl -u pg-receivewal -n 30` (archive).

## Causes probables

- La réplique est arrêtée (maintenance, mise à jour) ou ne joint plus le primaire.
- pg_receivewal est arrêté, ou le disque des sauvegardes a disparu (l'unité déclare `RequiresMountsFor=/srv/backup`).
- Un slot orphelin : une réplique décommissionnée dont personne n'a supprimé le slot.

## Réparation sûre

Relancer le lecteur s'il doit revenir : il reprend là où il s'était arrêté, tant que le slot n'est pas `lost`. Un slot orphelin se supprime sur le primaire, après avoir vérifié qu'aucune machine ne s'en sert : `select pg_drop_replication_slot('<nom>');`. Décommissionner une réplique, c'est aussi supprimer son slot : l'écrire dans la procédure.

Ne jamais supprimer de fichiers dans `pg_wal` à la main. PostgreSQL recycle ses segments une fois le slot avancé ou supprimé et le checkpoint passé.

## Scénarios linux-doctor

- [08. Le disque de la base primaire se remplit](https://github.com/Adieali/linux-doctor/tree/main/scenarios/08-le-disque-de-la-base-se-remplit)
- [12. Un DELETE sans WHERE, et les commandes continuent d'arriver](https://github.com/Adieali/linux-doctor/tree/main/scenarios/12-un-delete-sans-where)
