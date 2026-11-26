# CgroupMemoryMaxHit

## Ce que dit l'alerte

Le cgroup `cgroup` (une unité ou une tranche systemd) a buté sur son plafond mémoire dans les 10 dernières minutes. Le label `event` précise :

- `max` : l'usage a atteint `MemoryMax=`, le noyau a dû récupérer de la mémoire dans ce cgroup. C'est l'avertissement.
- `oom_kill` : la récupération n'a pas suffi, l'OOM killer a tué un processus de ce cgroup.

Les compteurs viennent de `memory.events.local`, propres au cgroup et sans ceux de ses enfants.

## Impact

Le plafond d'une tranche vaut pour tout ce qu'elle contient. Si un batch tourne dans la même tranche que la base, c'est le plus gros processus qui est tué, souvent la base. `free -m` peut annoncer des gigaoctets libres pendant ce temps : la limite atteinte est celle du cgroup, pas celle de la machine.

## Premières commandes

```bash
systemd-cgls --no-pager -u <cgroup>                       # ce qui tourne dedans
systemctl show -p MemoryMax,MemoryHigh,MemoryLow,Slice <cgroup>
cat /sys/fs/cgroup/<chemin du cgroup>/memory.events.local
journalctl -k | grep -iE 'oom|memcg'                      # CONSTRAINT_MEMCG : limite d'un cgroup
systemctl show -p Slice <unité>                           # dans quelle tranche tourne chaque unité
```

## Causes probables

- Un batch qui charge tout en mémoire : une requête qui lit une table entière, un export qui grossit avec les données.
- Un batch placé dans la tranche d'un service critique, qui consomme le budget de ce service.
- Un plafond dimensionné il y a longtemps, sur des volumes plus petits.

## Réparation sûre

Donner au batch sa propre unité, hors de la tranche des services critiques, avec son `MemoryMax=`. La victime désignée de l'OOM killer doit être ce qui se relance sans dommage : ne jamais protéger un batch (`OOMScoreAdjust=` négatif). Côté base, `MemoryLow=` et un `OOMScoreAdjust=` négatif la protègent ; c'est ce que pose le rôle `postgresql`.

Pour que la mémoire ne grandisse plus avec les données, faire lire le batch par flux : `\set FETCH_COUNT` dans psql, un curseur côté serveur, `COPY`.

## Scénario linux-doctor

[05. L'OOM killer tue la base chaque nuit](https://github.com/Adieali/linux-doctor/tree/main/scenarios/05-la-base-tuee-chaque-nuit)
