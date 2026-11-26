# PostgresWalVolumeFilling

## Ce que dit l'alerte

Le système de fichiers qui porte `pg_wal` est plein à plus de 70 % depuis 10 minutes. La mesure suit `pg_wal` où qu'il soit monté (son propre volume, ou celui des données).

## Impact

À 100 %, PostgreSQL s'arrête net (`PANIC: could not write to file "pg_wal/…": No space left on device`) et ne redémarre pas tant qu'il n'a pas retrouvé de place. Les données ne sont pas perdues, mais la base est indisponible. Sur un volume dédié à `pg_wal`, rien d'autre ne le remplit : ce sont des WAL que PostgreSQL ne peut pas recycler.

## Premières commandes

```bash
df -h /var/lib/postgresql/17/main/pg_wal
du -sh /var/lib/postgresql/17/main/pg_wal
```

```sql
select slot_name, active, wal_status, pg_size_pretty(pg_current_wal_lsn() - restart_lsn) as retenu
from pg_replication_slots;
select archived_count, failed_count, last_failed_wal from pg_stat_archiver;
show max_slot_wal_keep_size; show max_wal_size; show wal_keep_size;
```

## Causes probables

- Un slot de réplication sans lecteur qui retient les WAL ([PostgresReplicationSlotInactive](PostgresReplicationSlotInactive.md)) : de loin la plus fréquente.
- `max_slot_wal_keep_size` à -1 (sans limite) ou plus grand que le volume.
- Un archivage par `archive_command` qui échoue : PostgreSQL garde chaque segment non archivé.
- Une écriture massive (import, `VACUUM FULL`) avec un `max_wal_size` élevé.

## Réparation sûre

Traiter la cause, pas le symptôme : relancer le lecteur du slot, ou supprimer un slot orphelin, puis lancer un `CHECKPOINT` pour que PostgreSQL recycle les segments libérés. Un `CHECKPOINT` seul ne libère rien tant qu'un slot retient les WAL.

Ne jamais supprimer de fichiers dans `pg_wal` à la main : on perd des WAL dont la base a besoin pour redémarrer. Dimensionner `max_slot_wal_keep_size` (rôle `postgresql`) avec le volume, et mettre `pg_wal` sur son propre volume : le jour où il se remplit, les données restent sur le leur.

## Scénario linux-doctor

[08. Le disque de la base primaire se remplit](https://github.com/Adieali/linux-doctor/tree/main/scenarios/08-le-disque-de-la-base-se-remplit)
