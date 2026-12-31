# FilesystemAlmostFull

## Ce que dit l'alerte

Le système de fichiers monté sur `mountpoint` a moins de 10 % de place libre depuis 15 minutes. Les systèmes de fichiers en mémoire (`tmpfs`) et en lecture seule ne comptent pas.

## Impact

Selon ce qui vit dessus : une application qui ne peut plus écrire son journal plante ou se bloque ; PostgreSQL s'arrête net si c'est `pg_wal` ; journald et les sauvegardes échouent. Quand journaux et données partagent un disque, un journal qui déborde fait tomber la base : la panne en cascade.

## Premières commandes

```bash
df -h <mountpoint>; df -i <mountpoint>
du -xh --max-depth=2 <mountpoint> 2>/dev/null | sort -h | tail -15
lsof -nP +L1 <mountpoint>              # fichiers supprimés encore ouverts
findmnt -R <mountpoint>                # un disque monté par-dessus cache-t-il des fichiers ?
journalctl --disk-usage
```

## Causes probables

- Des journaux qui grossissent : niveau de debug oublié, rotation absente ou cassée ([LogFileSparse](LogFileSparse.md)).
- Des fichiers supprimés mais encore ouverts ([DeletedFilesHoldingSpace](DeletedFilesHoldingSpace.md)).
- Des fichiers écrits sous un point de montage pendant que le disque était absent ([BackupMissingOnDisk](BackupMissingOnDisk.md)).
- Des WAL retenus par un slot ([PostgresReplicationSlotInactive](PostgresReplicationSlotInactive.md)).

## Réparation sûre

Une panne en cascade se lit dans l'ordre des horodatages, pas dans l'ordre des alertes : chercher ce qui a commencé à grossir en premier. Libérer de la place sans détruire de preuves ni de données : compresser ou déplacer des journaux tournés, vider un fichier ouvert avec `truncate` plutôt que `rm`. Jamais de suppression dans `pg_wal`. Ensuite, séparer journaux et données sur des disques différents.

## Scénarios linux-doctor

- [01. Le disque est plein, et rien ne l'explique](https://github.com/Adieali/linux-doctor/tree/main/scenarios/01-disque-plein-inexplique)
- [08. Le disque de la base primaire se remplit](https://github.com/Adieali/linux-doctor/tree/main/scenarios/08-le-disque-de-la-base-se-remplit)
- [30. Tout est tombé en même temps](https://github.com/Adieali/linux-doctor/tree/main/scenarios/30-tout-est-tombe-en-meme-temps)
