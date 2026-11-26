# RedisBgsaveFailing

## Ce que dit l'alerte

La dernière sauvegarde RDB de Redis (`BGSAVE`) a échoué. Avec `stop-writes-on-bgsave-error yes`, le réglage par défaut, Redis refuse alors toutes les écritures jusqu'à la prochaine sauvegarde réussie.

## Impact

Les clients reçoivent `MISCONF Redis is configured to save RDB snapshots, but it's currently unable to persist to disk` sur chaque écriture : plus d'ajout au panier. Les lectures marchent toujours, et la panne vient par vagues, au rythme des tentatives de sauvegarde.

## Premières commandes

```bash
redis-cli info persistence | grep -E 'rdb_last_bgsave_status|rdb_last_cow_size|rdb_bgsave_in_progress|rdb_last_save_time'
redis-cli info memory | grep -E 'used_memory_human|used_memory_rss_human|maxmemory_human'
redis-cli config get maxmemory
systemctl show -p MemoryMax,MemoryCurrent,OOMPolicy redis-server
cat /sys/fs/cgroup/system.slice/redis-server.service/memory.events
journalctl -u redis-server -n 50 | grep -iE 'background|fork|oom|kill'
journalctl -k | grep -i oom
df -h /var/lib/redis
```

## Causes probables

- Le fork de la sauvegarde est tué par l'OOM killer du cgroup : pendant `BGSAVE`, chaque page modifiée est copiée (copy-on-write), et en pleine pointe d'écriture la mémoire peut presque doubler. Si `maxmemory` dépasse la moitié du `MemoryMax` de l'unité, le fork dépasse le plafond.
- Disque plein ou droits sur `/var/lib/redis`.
- `vm.overcommit_memory` à 0 refusant le fork (message `Can't save in background: fork`). C'est rarement la cause quand le fork démarre et meurt ensuite.

## Réparation sûre

Ne pas désactiver la persistance ni `stop-writes-on-bgsave-error` : ce sont eux qui protègent les données. Si la mémoire est en cause, baisser `maxmemory` pour laisser la place d'une copie complète sous le `MemoryMax` (rôle `redis` : 180 Mo sur 400), avec une `maxmemory-policy` qui colle au sens des données. Après une baisse, regarder `used_memory_rss` et pas seulement `used_memory` : `activedefrag yes` compacte sans redémarrage, plus lentement. Une sauvegarde manuelle réussie (`redis-cli bgsave`) rétablit les écritures.

Sur la plateforme, l'unité a `OOMPolicy=continue` : si le fork est tué, systemd n'arrête pas Redis avec lui.

## Scénario linux-doctor

[14. Redis refuse les écritures](https://github.com/Adieali/linux-doctor/tree/main/scenarios/14-redis-refuse-les-ecritures)
