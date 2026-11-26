# RedisEvicting

## Ce que dit l'alerte

Redis a évincé des clés dans les 15 dernières minutes : il a atteint `maxmemory` et supprime des données selon sa `maxmemory-policy` pour en accepter de nouvelles.

## Impact

Selon la politique, ce sont des données qui disparaissent avant leur expiration. Sur la plateforme, la politique est `volatile-ttl` : partent d'abord les paniers dont l'expiration est la plus proche, donc les moins récemment modifiés, jamais ceux qu'on vient de toucher et jamais une clé sans expiration. Un client inactif depuis des jours peut retrouver un panier vide. Si plus aucune clé n'est évinçable, les écritures sont refusées (`OOM command not allowed`).

## Premières commandes

```bash
redis-cli info stats | grep -E 'evicted_keys|expired_keys'
redis-cli info memory | grep -E 'used_memory_human|maxmemory_human|maxmemory_policy|mem_fragmentation_ratio'
redis-cli info keyspace
redis-cli --bigkeys
```

## Causes probables

- Le volume de données a grandi au-delà du budget : plus de clients, des valeurs plus grosses.
- Des clés sans expiration qui s'accumulent, et qui ne seront jamais évincées par une politique `volatile-*`.
- Une fragmentation élevée (`mem_fragmentation_ratio` loin au-dessus de 1).

## Réparation sûre

Une éviction occasionnelle peut être acceptable si la politique colle aux données ; une éviction continue est un problème de capacité. Ne pas monter `maxmemory` au-delà de la moitié du `MemoryMax` de l'unité : la sauvegarde RDB a besoin de la place d'une copie ([RedisBgsaveFailing](RedisBgsaveFailing.md)). Pour grandir, augmenter les deux ensemble, ou réduire les données (expiration, taille des valeurs).

## Scénario linux-doctor

[14. Redis refuse les écritures](https://github.com/Adieali/linux-doctor/tree/main/scenarios/14-redis-refuse-les-ecritures)
