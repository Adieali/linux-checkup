# PostgresConnectionsNearLimit

## Ce que dit l'alerte

Deux règles portent ce nom, depuis 5 minutes :

- avec un label `role` : ce rôle utilise plus de 80 % de son `CONNECTION LIMIT` ;
- sans label `role` : la base entière utilise plus de 80 % de `max_connections`.

## Impact

Un rôle à son plafond voit ses nouvelles connexions refusées (`too many connections for role`), les autres composants continuent. Sans plafond par rôle, c'est toute la base qui sature : `FATAL: remaining connection slots are reserved for roles with the SUPERUSER attribute`, et l'application entière tombe pour la fuite d'un seul worker. Le DBA, superutilisateur, se connecte encore, ce qui trompe sur l'état réel.

## Premières commandes

```sql
select usename, state, count(*) from pg_stat_activity group by 1, 2 order by 3 desc;
select rolname, rolconnlimit, rolconfig from pg_roles where rolconnlimit >= 0;
select pid, usename, application_name, state, now() - state_change as depuis
from pg_stat_activity where usename = '<rôle>' order by state_change;
show max_connections;
```

## Causes probables

- Une fuite de connexions : des dizaines de sessions `idle` pour un worker qui traite une chose à la fois. Le plus souvent après une mise en production du composant.
- Un pool de connexions mal dimensionné, ou un pool par processus multiplié par le nombre de processus.
- Beaucoup de connexions courtes sans pooler.

## Réparation sûre

Ne pas monter `max_connections` : il est dimensionné sur la mémoire (chaque connexion a sa mémoire de travail). Pour rendre la main tout de suite, couper les sessions inactives du rôle en cause : `select pg_terminate_backend(pid) from pg_stat_activity where usename = '<rôle>' and state = 'idle' and state_change < now() - interval '5 minutes';`.

Sur la plateforme, chaque composant a son rôle avec son `CONNECTION LIMIT` (`postgresql_app_roles` dans le rôle `postgresql`), et les rôles des batchs et des workers ont un `idle_session_timeout`. Pas les rôles derrière un pool, qui garde exprès ses sessions ouvertes. Devant une application qui ouvre beaucoup de connexions courtes, un pooler comme PgBouncer.

## Scénario linux-doctor

[10. « remaining connection slots are reserved »](https://github.com/Adieali/linux-doctor/tree/main/scenarios/10-remaining-connection-slots-are-reserved)
