# PostgresReplayPaused

## Ce que dit l'alerte

Le rejeu des WAL est en pause sur la réplique `instance` depuis 5 minutes (`pg_get_wal_replay_pause_state()` vaut `paused` ou `pause requested`).

## Impact

La réplique continue de recevoir les WAL : la connexion au primaire reste établie, `pg_stat_replication` montre une réplique en `streaming`, et une sonde qui ne regarde que la connexion reste verte. Mais plus rien n'est rejoué. Les lectures servies par la réplique se figent à l'instant de la pause, et le retard grandit sans limite ([PostgresReplicaLagging](PostgresReplicaLagging.md)).

## Premières commandes

Sur la réplique :

```sql
select pg_get_wal_replay_pause_state(), now() - pg_last_xact_replay_timestamp() as age_dernier_rejeu;
```

```bash
journalctl -u postgresql@17-main --since -1d | grep -i pause
grep -rn 'pg_wal_replay_pause' /usr/local/bin /etc/systemd/system /etc/cron* 2>/dev/null
```

## Causes probables

Quelqu'un ou un script a appelé `pg_wal_replay_pause()`, souvent pour figer la réplique le temps d'une extraction cohérente, puis n'a jamais appelé `pg_wal_replay_resume()` : le script a échoué au milieu (montage absent, erreur), et rien ne remet la réplique en état.

## Réparation sûre

```sql
select pg_wal_replay_resume();
```

La réplique rattrape seule son retard. Puis corriger le script : tout script qui met un système dans un état anormal (pause, maintenance, verrou) le remet en état dans un `trap … EXIT`, et un job qui a besoin d'un montage le déclare (`RequiresMountsFor=`), pour échouer avant de commencer plutôt qu'au milieu.

## Scénario linux-doctor

[11. Les clients ne voient pas leurs commandes](https://github.com/Adieali/linux-doctor/tree/main/scenarios/11-les-clients-ne-voient-pas-leurs-commandes)
