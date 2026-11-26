# LogFileSparse

## Ce que dit l'alerte

Un fichier `*.log` de `/var/log` a une taille apparente supérieure de plus de 16 Mio à ce qu'il occupe sur le disque depuis 15 minutes. Le label `path` donne le fichier. Un journal ne devrait jamais avoir de trous : il ne fait que grandir par la fin.

## Impact

Rien ne casse tout de suite, et c'est ce qui rend l'alerte précieuse. À la prochaine rotation, `copytruncate` lira le trou comme des zéros et les écrira pour de vrai dans le fichier tourné. La partition gagne un palier à chaque rotation, jusqu'à saturer et faire tomber le service qui écrit dedans. Les sauvegardes copient aussi ces zéros, et leurs fenêtres s'allongent.

## Premières commandes

```bash
ls -lsh <path>                                  # à gauche les blocs occupés, à droite la taille apparente
du -h --apparent-size <path>; du -h <path>
fuser -v <path>                                 # qui écrit dans ce fichier
pid=<PID>; grep -E 'pos|flags' /proc/$pid/fdinfo/1   # O_APPEND = 02000 dans flags
systemctl cat <unité>                           # StandardOutput=file: ou append: ?
cat /etc/logrotate.d/*                          # copytruncate ?
```

## Causes probables

- L'unité ouvre son journal avec `StandardOutput=file:`. systemd ouvre alors le fichier sans `O_APPEND` : après la troncature de `copytruncate`, le service continue d'écrire à son ancienne position.
- Une application ouvre elle-même son fichier en écriture simple (`open(..., O_WRONLY)` sans `O_APPEND`, `>` au lieu de `>>` dans un script).

## Réparation sûre

1. Passer l'unité en `StandardOutput=append:` (surcharge dans `/etc/systemd/system/<unité>.d/`), puis `systemctl daemon-reload`.
2. Récupérer la place prise par les zéros dans les fichiers déjà tournés, sans changer leur contenu : `fallocate --dig-holes <fichier>.1`.
3. Redémarrer le service à une heure annoncée, pour qu'il rouvre son journal en mode ajout.
4. Forcer une rotation pour sortir le fichier creux de la circulation, puis repasser `fallocate --dig-holes` sur le fichier tourné.

L'ordre compte : la rotation forcée recopie une dernière fois toute la taille apparente. Lancée avant d'avoir libéré de la place, elle peut elle-même remplir la partition.

Les outils de sauvegarde doivent gérer les fichiers creux (`tar -S`, `rsync -S`).

## Scénario linux-doctor

[02. Chaque rotation de logs remplit un peu plus le disque](https://github.com/Adieali/linux-doctor/tree/main/scenarios/02-chaque-rotation-remplit-le-disque)
