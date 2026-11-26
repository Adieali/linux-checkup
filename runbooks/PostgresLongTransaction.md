# PostgresLongTransaction

## Ce que dit l'alerte

Une transaction est ouverte depuis longtemps dans la base `datname` : plus d'une minute dans l'état `idle in transaction` (la session ne fait rien, mais n'a ni validé ni annulé), ou plus de 10 minutes dans l'état `active`.

## Impact

Une transaction ouverte garde ses verrous jusqu'à la fin. La moindre migration qui demande un verrou exclusif sur la même table (`ALTER TABLE … ADD COLUMN`, même « instantanée ») se met en file derrière elle, et toutes les requêtes suivantes sur cette table se mettent en file derrière la migration : la boutique se fige, sans erreur, CPU au repos. Une longue transaction empêche aussi `VACUUM` de nettoyer, et les tables gonflent.

## Premières commandes

```sql
select pid, usename, application_name, client_addr, state,
       now() - xact_start as duree, wait_event_type, left(query, 80)
from pg_stat_activity
where xact_start is not null
order by xact_start;

-- qui bloque qui
select pid, pg_blocking_pids(pid) as bloque_par, left(query, 60)
from pg_stat_activity where cardinality(pg_blocking_pids(pid)) > 0;
```

## Causes probables

- Un appel externe au milieu d'une transaction : le programme lit, puis appelle un ERP ou une API sans délai d'expiration, et la transaction reste ouverte pendant l'attente.
- Une session interactive (psql, outil d'admin) laissée ouverte après un `BEGIN`.
- Une requête lente qui n'aurait jamais dû tourner en heures ouvrées.

## Réparation sûre

Identifier la session et son programme avant d'agir. `pg_cancel_backend(<pid>)` annule la requête en cours ; pour une session `idle in transaction`, `pg_terminate_backend(<pid>)` la coupe et annule sa transaction. Ne pas redémarrer PostgreSQL : toutes les sessions tomberaient, pour un seul coupable.

Sur la plateforme, `idle_in_transaction_session_timeout` (15 minutes) coupe une session oubliée, et le rôle `migrations` a un `lock_timeout` de 2 secondes : une migration qui n'obtient pas son verrou échoue vite, et se relance, au lieu de figer la prod. Côté code : jamais d'appel externe dans une transaction (on lit, on valide, puis on appelle), et un délai d'expiration sur chaque appel réseau.

## Scénario linux-doctor

[09. Une migration fige toute la prod](https://github.com/Adieali/linux-doctor/tree/main/scenarios/09-une-migration-fige-la-prod)
