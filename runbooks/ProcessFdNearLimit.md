# ProcessFdNearLimit

## Ce que dit l'alerte

Un processus de l'unité `unit` a ouvert plus de 80 % des descripteurs auxquels il a droit, depuis 5 minutes. La limite est lue sur le processus lui-même (`/proc/<pid>/limits`), pas dans une configuration.

## Impact

À 100 %, chaque nouvelle connexion, chaque fichier ouvert échoue avec `Too many open files`. Pour un service web, ce sont des 502 en rafales au moment où le trafic monte.

## Premières commandes

```bash
systemctl show -p MainPID,LimitNOFILE <unit>
pid=<PID>
grep 'Max open files' /proc/$pid/limits
ls /proc/$pid/fd | wc -l
ls -l /proc/$pid/fd | awk '{print $NF}' | sort | uniq -c | sort -rn | head   # sur quoi pointent-ils ?
ss -tanp | grep "pid=$pid," | awk '{print $1}' | sort | uniq -c             # sockets par état
```

## Causes probables

- Une fuite : la courbe monte sans jamais redescendre, quelle que soit la charge. Souvent des sockets que l'application ne ferme pas (voir aussi [TcpCloseWaitStuck](TcpCloseWaitStuck.md)).
- Une limite trop basse pour la charge réelle, par exemple les 1024 par défaut. Changer `/etc/security/limits.conf` n'y fait rien : ce fichier ne s'applique qu'aux sessions PAM, pas aux services systemd. `ulimit -n` dans un shell décrit ce shell, rien d'autre.

## Réparation sûre

Une fuite ne se répare pas en montant la limite : on ne fait que repousser l'heure de la panne. Redémarrer le service rend la main tout de suite, mais il faut transmettre aux développeurs ce que montrent `/proc/<pid>/fd` et `ss`.

Si la limite est vraiment trop basse, la mettre dans l'unité, déployée avec le service : `LimitNOFILE=` dans `roles/<rôle>/files/<unité>.service` ou une surcharge, puis repasser le playbook. Vérifier ensuite dans `/proc/<pid>/limits` que la valeur est bien appliquée.

## Scénario linux-doctor

[04. limits.conf a été augmenté, l'appli plafonne toujours](https://github.com/Adieali/linux-doctor/tree/main/scenarios/04-plafonne-malgre-limits-conf)
