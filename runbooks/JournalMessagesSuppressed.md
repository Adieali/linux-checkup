# JournalMessagesSuppressed

## Ce que dit l'alerte

Dans les 5 dernières minutes, journald a jeté des lignes de journal sur `instance` : un service a écrit plus vite que la limitation de débit ne l'autorise (`Suppressed N messages from <unité>`).

## Impact

Les lignes jetées sont perdues, souvent les plus utiles : la rafale d'erreurs d'un batch de nuit. Et la trace elle-même n'apparaît que si le service écrit de nouveau après la fenêtre : un batch qui se termine juste après sa rafale ne laisse rien.

## Premières commandes

```bash
journalctl -u systemd-journald --since -1h | grep -i suppressed
systemd-analyze cat-config systemd/journald.conf | grep -iE 'RateLimit|Storage|SystemMax|SystemKeepFree'
systemctl show -p LogRateLimitIntervalUSec,LogRateLimitBurst <unité>
journalctl --disk-usage; ls -ld /var/log/journal
```

## Causes probables

- Un service qui écrit beaucoup en peu de temps : batch, mode debug, boucle d'erreurs.
- Une limite calibrée sur un autre serveur : journald module `RateLimitBurst=` selon l'espace libre du disque, la même configuration garde plus de lignes sur un gros disque.

## Réparation sûre

Donner une exception à l'unité qui doit tout garder, plutôt que lever la limite pour tout le monde : `LogRateLimitIntervalSec=` et `LogRateLimitBurst=` dans l'unité (systemd 240 et plus), avec une valeur explicite, car 0 n'y désactive pas la limite. Contre le disque plein, `SystemMaxUse=` et `SystemKeepFree=` (rôle `base`), pas un journal en mémoire qui disparaît après l'incident. `Storage=persistent` recrée `/var/log/journal` si un nettoyage l'a supprimé.

## Scénario linux-doctor

[27. Les erreurs de la nuit ont disparu](https://github.com/Adieali/linux-doctor/tree/main/scenarios/27-les-erreurs-de-la-nuit-ont-disparu)
