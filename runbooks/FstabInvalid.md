# FstabInvalid

## Ce que dit l'alerte

`findmnt --verify` trouve au moins une erreur dans `/etc/fstab` de `instance`, depuis 10 minutes : une source introuvable, un type de système de fichiers inconnu, une option invalide.

## Impact

Aucun tant que la machine tourne : fstab n'est relu qu'au démarrage. Au prochain redémarrage, un montage sans `nofail` qui échoue fait tomber la machine en mode urgence, sans réseau ni SSH. La panne arrive des semaines plus tard, quand plus personne ne se souvient du changement.

## Premières commandes

```bash
findmnt --verify --verbose
lsblk -f                           # UUID et LABEL réels
systemctl list-units --type=mount --all
```

## Causes probables

- Un disque retiré ou remplacé, dont l'UUID est resté dans fstab.
- Une faute de frappe dans une ligne ajoutée à la main, jamais testée parce que le module Ansible était en `state: present` (écrit fstab sans monter).
- Un type de système de fichiers dont le module noyau ou les outils manquent.

## Réparation sûre

Corriger la ligne, puis `systemctl daemon-reload` et `mount -a` (ou `findmnt --verify`) pour vérifier tout de suite. Pour ce dont les services n'ont pas besoin pour démarrer (sauvegardes, partages) : `nofail` avec `x-systemd.device-timeout=`. Pas de `nofail` pour les données de la base : mieux vaut un serveur arrêté qu'une base qui démarre sur un dossier vide. Avec Ansible, `ansible.posix.mount` en `state: mounted` : une erreur se voit le jour même.

## Scénario linux-doctor

[22. Le serveur ne redémarre plus](https://github.com/Adieali/linux-doctor/tree/main/scenarios/22-le-serveur-ne-redemarre-plus)
