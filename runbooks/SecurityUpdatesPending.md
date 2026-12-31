# SecurityUpdatesPending

## Ce que dit l'alerte

Des mises à jour issues du dépôt de sécurité attendent depuis plus de 3 jours sur `instance`. Le compte vient d'une simulation (`apt-get -s dist-upgrade`) sur les listes de paquets du serveur.

## Impact

Des vulnérabilités corrigées par Debian restent ouvertes sur ce serveur. « Pas d'erreur » ne veut pas dire « à jour » : unattended-upgrades peut ne rien faire pendant des mois sans jamais échouer.

## Premières commandes

```bash
apt-get -s dist-upgrade | grep '^Inst' | grep -i security
apt-cache policy <paquet>                         # origine et étiquette du dépôt
systemctl list-timers apt-daily.timer apt-daily-upgrade.timer
unattended-upgrade --dry-run -d 2>&1 | grep -iE 'origin|allowed|pkgs that look like they should be upgraded'
apt-mark showhold
dpkg --audit
```

## Causes probables

- unattended-upgrades filtre par origine, telle que la donne le fichier `Release` du dépôt. Un miroir interne qui réécrit l'origine rend la configuration par défaut inutile : rien ne correspond.
- Un paquet bloqué par `apt-mark hold`, sans date ni raison, devenu permanent.
- Un paquet à moitié configuré qui bloque tout ([DpkgBrokenPackages](DpkgBrokenPackages.md)).
- Les timers d'apt arrêtés.

## Réparation sûre

Comparer l'origine affichée par `apt-cache policy` à celles autorisées dans `/etc/apt/apt.conf.d/50unattended-upgrades`, puis lancer `unattended-upgrade -d` et lire ce qu'il installe. Tenir la liste des paquets bloqués avec leur ticket, et la revoir à chaque version. Configurer `Unattended-Upgrade::Mail` pour être prévenu d'un échec.

## Scénario linux-doctor

[24. Le serveur n'est plus patché depuis trois mois](https://github.com/Adieali/linux-doctor/tree/main/scenarios/24-plus-patche-depuis-trois-mois)
