# BackupMissingOnDisk

## Ce que dit l'alerte

Sur la machine des sauvegardes, depuis 10 minutes, l'un des deux :

- le disque des sauvegardes n'est pas monté sur `/srv/backup` (`checkup_backup_disk_mounted` à 0) ;
- il est monté, mais la dernière sauvegarde complète et vérifiée a plus de 26 heures.

Le collecteur regarde le résultat sur le disque (le `backup_manifest` du dernier dossier daté), pas le code de retour du job.

## Impact

Sans sauvegarde récente, une perte de données remonte au-delà d'une journée, sauf ce que l'archive des WAL permet de rejouer depuis la dernière sauvegarde. Si le disque est absent, un job mal protégé écrit sous le point de montage, sur le disque système : il « réussit », remplit `/`, et ses sauvegardes deviennent invisibles dès que le disque revient.

## Premières commandes

```bash
findmnt /srv/backup; findmnt --fstab /srv/backup
systemctl status srv-backup.mount
systemctl list-timers checkup-backup.timer
journalctl -u checkup-backup -n 30
ls -l /srv/backup/base/
df -h / /srv/backup
```

Pour voir ce qui aurait été écrit sous le point de montage, sans démonter le disque :

```bash
mkdir -p /mnt/racine && mount --bind / /mnt/racine && ls -la /mnt/racine/srv/backup && umount /mnt/racine
```

## Causes probables

- Le disque n'est pas remonté après un redémarrage : périphérique absent, `nofail` dans fstab (voulu, pour que la machine démarre quand même), puis personne ne l'a remonté.
- Le job échoue : base injoignable, mot de passe de réplication changé, `pg_verifybackup` qui refuse la copie. Le journal du job le dit.
- Le timer est arrêté.

## Réparation sûre

1. Si le disque manque, le remonter (`systemctl start srv-backup.mount`) et vérifier avec `findmnt` qu'il s'agit bien du bon périphérique. Les unités déclarent `RequiresMountsFor=/srv/backup` : systemd le monte avant chaque job, ou fait échouer le job.
2. Si des fichiers ont été écrits sous le point de montage, les copier sur le disque, comparer (`cmp`), puis seulement les supprimer.
3. Relancer une sauvegarde : `systemctl start checkup-backup`, et suivre son journal jusqu'à « sauvegarde … publiée ».

Un disque monté à la main après une panne de démarrage se corrige dans fstab dans la foulée : le module `ansible.posix.mount` du rôle `backup` le fait en `state: mounted`.

## Scénario linux-doctor

[01. Le disque est plein, et rien ne l'explique](https://github.com/Adieali/linux-doctor/tree/main/scenarios/01-disque-plein-inexplique)
