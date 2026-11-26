# BackupRestoreTestStale

## Ce que dit l'alerte

Aucun exercice de restauration n'a réussi depuis plus de 8 jours sur la machine des sauvegardes. L'exercice tourne chaque semaine (`checkup-restore-test.timer`) et date `/srv/backup/restore-test.ok` quand il réussit.

## Impact

Rien ne prouve plus que les sauvegardes se restaurent. Une sauvegarde qu'on n'a jamais restaurée n'est pas une sauvegarde : copie de fichiers d'une base en service, archive tronquée, WAL manquants, tout ça passe inaperçu tant qu'on ne restaure pas.

## Premières commandes

```bash
systemctl list-timers checkup-restore-test.timer
journalctl -u checkup-restore-test -n 50
cat /var/lib/checkup-restore/postgres.log        # s'il reste, le journal du cluster restauré
ls -l /srv/backup/base/ /srv/backup/wal/ | tail
```

## Causes probables

L'exercice enchaîne les étapes et s'arrête à la première qui échoue. Son journal dit laquelle :

1. `pg_verifybackup` : la sauvegarde ne correspond plus à son `backup_manifest` (fichier manquant, modifié, tronqué).
2. Le démarrage : la copie n'est pas cohérente, ou un segment de WAL manque dans l'archive (`could not open file … No such file`).
3. Le rejeu des WAL ne se termine pas en 2 minutes.
4. `pg_amcheck` : une table ou un index corrompus dans la sauvegarde.
5. La requête métier sur `commandes` échoue.

Autre cause : le timer est arrêté, ou le disque des sauvegardes absent (voir [BackupMissingOnDisk](BackupMissingOnDisk.md)).

## Réparation sûre

Ne jamais réparer la sauvegarde elle-même. Corriger la cause (archive des WAL interrompue, sauvegarde faite autrement que par `pg_basebackup`), lancer une nouvelle sauvegarde (`systemctl start checkup-backup`), puis l'exercice (`systemctl start checkup-restore-test`). Un code de sortie qu'on ignore « parce que c'est normal » mérite une explication écrite : c'était le symptôme dans le scénario.

L'exercice ne touche jamais à la prod : il restaure dans `/var/lib/checkup-restore`, sur le port 5433, sans écouter sur le réseau.

## Scénario linux-doctor

[13. La sauvegarde existe mais ne se restaure pas](https://github.com/Adieali/linux-doctor/tree/main/scenarios/13-la-sauvegarde-ne-se-restaure-pas)
