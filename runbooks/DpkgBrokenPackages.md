# DpkgBrokenPackages

## Ce que dit l'alerte

`dpkg --audit` signale des paquets dans un état incomplet (dépaquetés mais pas configurés, configuration en échec) sur `instance`, depuis une heure.

## Impact

Un paquet à moitié configuré bloque toutes les mises à jour suivantes : apt refuse de continuer tant que dpkg n'a pas fini. unattended-upgrades échoue chaque nuit, en silence si personne ne lit sa sortie, et le serveur cesse d'être patché.

## Premières commandes

```bash
dpkg --audit
dpkg -l | grep -vE '^(ii|rc)'
tail -50 /var/log/dpkg.log
less /var/log/unattended-upgrades/unattended-upgrades.log
apt-mark showhold
```

## Causes probables

- Une mise à jour interrompue (coupure, redémarrage, `kill`).
- Un script de configuration du paquet qui échoue : service qui ne redémarre pas, configuration locale modifiée et incompatible avec la nouvelle version.
- Une question interactive à laquelle personne n'a répondu.

## Réparation sûre

Lire l'erreur du script avant de forcer quoi que ce soit : `dpkg --configure -a` rejoue la configuration et affiche l'échec. Une configuration modifiée localement est gardée aux mises à jour : lire les `NEWS` et le changelog du paquet avant une mise à jour majeure. Une fois `dpkg --audit` vide, relancer `unattended-upgrade -d` et vérifier qu'il va au bout.

## Scénario linux-doctor

[24. Le serveur n'est plus patché depuis trois mois](https://github.com/Adieali/linux-doctor/tree/main/scenarios/24-plus-patche-depuis-trois-mois)
