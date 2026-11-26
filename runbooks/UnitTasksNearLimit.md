# UnitTasksNearLimit

## Ce que dit l'alerte

L'unité `name` compte plus de 80 % des tâches (processus et threads) que lui autorise son `TasksMax=`, depuis 5 minutes.

## Impact

À la limite, le noyau refuse toute nouvelle tâche dans le cgroup : `can't start new thread`, `fork: Resource temporarily unavailable`. Un service qui lance un thread par requête ne sert plus rien de neuf, même les requêtes les plus simples.

## Premières commandes

```bash
systemctl show -p TasksCurrent,TasksMax <name>
systemctl status <name>                              # la ligne Tasks: montre l'usage et la limite
pid=$(systemctl show -p MainPID --value <name>)
ls /proc/$pid/task | wc -l                           # threads du processus principal
journalctl -u <name> --since -1h | grep -iE 'thread|fork|resource'
```

## Causes probables

- Un modèle « un thread par requête » face à une pointe : le nombre de threads suit le nombre de requêtes en cours, et `TasksMax` devient la capacité du service.
- Des threads qui ne se terminent pas : appels sans délai d'expiration vers un service lent, verrous.
- Un `TasksMax=` posé par un durcissement, sans calcul de la charge réelle.

## Réparation sûre

Comparer le nombre de requêtes en cours à la pointe (le répartiteur de charge le donne) au `TasksMax`. Si la limite est trop basse pour une charge normale, la relever dans l'unité, puis repasser le playbook. Si les threads s'accumulent sans requêtes en face, c'est un blocage applicatif : relever la limite ne ferait que le retarder.

Côté application, un pool de taille fixe rend la limite prévisible.

## Scénario linux-doctor

[04. limits.conf a été augmenté, l'appli plafonne toujours](https://github.com/Adieali/linux-doctor/tree/main/scenarios/04-plafonne-malgre-limits-conf)
