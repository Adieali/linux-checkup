# NotRebootedRecently

## Ce que dit l'alerte

`instance` n'a pas redémarré depuis plus de 90 jours.

## Impact

Rien de cassé aujourd'hui. Mais chaque changement fait depuis le dernier démarrage (fstab, unités systemd, réglages du noyau, mises à jour du noyau) n'a jamais été testé au démarrage. Le jour d'un redémarrage forcé, en pleine panne, ils se testent tous en même temps. Les correctifs du noyau installés depuis ne s'appliquent pas non plus.

## Premières commandes

```bash
uptime -s
uname -r; ls /boot/vmlinuz-*                  # noyau en cours contre noyaux installés
ls /var/run/reboot-required* 2>/dev/null
findmnt --verify                              # fstab relu comme au démarrage
systemctl list-unit-files --state=enabled | head -40
```

## Causes probables

Personne n'ose redémarrer une machine qui marche, et la fenêtre de maintenance est sans cesse repoussée.

## Réparation sûre

Planifier un redémarrage à une heure où quelqu'un regarde, sur un nœud à la fois pour un cluster. Avant : `findmnt --verify`, et la liste de ce qui a changé depuis le dernier démarrage. Après : vérifier que les services sont revenus d'eux-mêmes (`systemctl --failed`), sans intervention manuelle. Redémarrer régulièrement, c'est tester ces changements un par un.

## Scénario linux-doctor

[22. Le serveur ne redémarre plus](https://github.com/Adieali/linux-doctor/tree/main/scenarios/22-le-serveur-ne-redemarre-plus)
