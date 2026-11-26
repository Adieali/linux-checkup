# TextfileStale

## Ce que dit l'alerte

Sur `instance`, un fichier de métriques maison (`file`) n'a pas été réécrit depuis plus de 5 minutes, ou node_exporter n'arrive pas à lire l'un d'eux (`node_textfile_scrape_error`).

Ces fichiers sont produits chaque minute par `checkup-textfile.timer`, qui lance les collecteurs de `/usr/local/lib/checkup/textfile/` et écrit dans `/var/lib/node_exporter/`.

## Impact

Prometheus continue de lire les dernières valeurs publiées, qui ne bougent plus. Toutes les alertes qui reposent sur ces métriques (journaux creux, descripteurs, mémoire des cgroups, ports sources, sauvegardes) sont aveugles sur cette machine, sans le dire.

## Premières commandes

```bash
systemctl list-timers checkup-textfile.timer
systemctl status checkup-textfile.service
journalctl -u checkup-textfile.service -n 30      # « collecteur <nom> en échec »
ls -l --time-style=+%T /var/lib/node_exporter/
/usr/local/lib/checkup/textfile/<nom>              # lancer le collecteur à la main, en root
curl -s localhost:9100/metrics | grep textfile
```

## Causes probables

- Un collecteur échoue : commande absente, sortie inattendue après une mise à jour. Le lanceur garde alors l'ancien fichier, d'où son âge.
- Le timer est arrêté ou désactivé.
- Un fichier mal formé (ligne en double, label invalide) : node_exporter l'ignore et lève `node_textfile_scrape_error`.

## Réparation sûre

Corriger le collecteur dans `roles/base/files/textfile/` (ou le rôle qui le livre) et repasser le playbook. Ne pas supprimer les fichiers `.prom` pour faire taire l'alerte : les métriques disparaîtraient, et les alertes qui en dépendent avec elles.

## Scénario linux-doctor

Aucun : cette alerte surveille la supervision elle-même.
