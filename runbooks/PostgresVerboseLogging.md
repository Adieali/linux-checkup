# PostgresVerboseLogging

## Ce que dit l'alerte

`log_min_duration_statement` vaut 0 sur `instance` depuis plus de 2 heures : PostgreSQL écrit chaque requête dans son journal, avec sa durée.

## Impact

Le volume de journal suit le trafic : des gigaoctets par heure sur une base chargée. Si le journal partage le disque des données, il finit par l'arrêter. Ce réglage se pose souvent « le temps de comprendre un incident », par `ALTER SYSTEM`, qui survit aux redémarrages et au playbook, puisque `postgresql.auto.conf` passe après les fichiers de configuration.

## Premières commandes

```sql
select name, setting, source, sourcefile from pg_settings
where name in ('log_min_duration_statement', 'log_statement', 'log_min_messages');
```

```bash
cat /var/lib/postgresql/17/main/postgresql.auto.conf
du -sh /var/log/postgresql/; df -h /var/log/postgresql
```

## Causes probables

Un changement « temporaire » sans date de fin, pendant un incident ou une analyse de performance.

## Réparation sûre

```sql
alter system reset log_min_duration_statement;
select pg_reload_conf();
```

Le réglage revient à la valeur de la configuration, sans redémarrage. Pour une analyse, préférer un seuil (`log_min_duration_statement = '500ms'`), ou un réglage limité à une session ou à un rôle (`alter role … set`), et noter une date de fin.

## Scénario linux-doctor

[30. Tout est tombé en même temps](https://github.com/Adieali/linux-doctor/tree/main/scenarios/30-tout-est-tombe-en-meme-temps)
