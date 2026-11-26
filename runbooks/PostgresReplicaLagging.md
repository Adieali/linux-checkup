# PostgresReplicaLagging

## Ce que dit l'alerte

La réplique `instance` a plus de 10 secondes de retard sur le primaire depuis 2 minutes. Le retard vaut 0 quand la réplique a rejoué tout ce qu'elle a reçu ; sinon, c'est l'âge de la dernière transaction rejouée.

## Impact

Les lectures servies par la réplique voient le passé : un client passe commande, reçoit sa confirmation, et ne la voit pas dans « Mes commandes ». En cas de bascule, tout ce qui n'est pas rejoué doit l'être avant que la réplique serve en écriture.

## Premières commandes

Sur la réplique :

```sql
select pg_is_in_recovery(), pg_get_wal_replay_pause_state(),
       pg_last_wal_receive_lsn(), pg_last_wal_replay_lsn(),
       now() - pg_last_xact_replay_timestamp() as age_dernier_rejeu;
select status, sender_host, latest_end_time from pg_stat_wal_receiver;
```

Sur le primaire :

```sql
select client_addr, state, sent_lsn, write_lsn, flush_lsn, replay_lsn,
       write_lag, flush_lag, replay_lag
from pg_stat_replication;
```

`sent_lsn` loin devant `replay_lsn` : la réplique reçoit mais ne rejoue pas. `sent_lsn` lui-même en retard : le réseau ou l'envoi.

## Causes probables

- Le rejeu est en pause ([PostgresReplayPaused](PostgresReplayPaused.md)).
- Une longue requête de lecture sur la réplique bloque le rejeu (conflit de rejeu, `max_standby_streaming_delay`).
- La réplique manque de ressources (disque lent, CPU), ou une écriture massive sur le primaire.
- Le lien réseau entre les deux.

## Réparation sûre

Si le rejeu est en pause, le reprendre : `select pg_wal_replay_resume();`. Si une requête de lecture bloque, la trouver dans `pg_stat_activity` de la réplique et l'annuler. Côté application, lire sur une réplique demande un seuil de retard (routage applicatif, `delay_threshold` de Pgpool-II), et la lecture de ses propres écritures sur le primaire juste après les avoir faites.

## Scénario linux-doctor

[11. Les clients ne voient pas leurs commandes](https://github.com/Adieali/linux-doctor/tree/main/scenarios/11-les-clients-ne-voient-pas-leurs-commandes)
