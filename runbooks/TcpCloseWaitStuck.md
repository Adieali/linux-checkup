# TcpCloseWaitStuck

## Ce que dit l'alerte

Depuis 15 minutes, la machine n'est jamais descendue sous ce nombre de connexions en `CLOSE_WAIT`.

## Impact

`CLOSE_WAIT` veut dire : l'autre côté a fermé la connexion, et le programme local ne l'a pas encore fait. Normalement, ça dure quelques millisecondes. Une connexion qui y reste est un descripteur perdu, et le service finit par atteindre sa limite ([ProcessFdNearLimit](ProcessFdNearLimit.md)).

## Premières commandes

```bash
ss -tanp state close-wait | head -30
ss -tanH state close-wait | awk '{print $4}' | sort | uniq -c | sort -rn | head   # par destination
```

La colonne `users:` donne le processus, la destination désigne le code en cause : une connexion vers la base, vers une API partenaire, vers un service interne.

## Causes probables

Toujours un bug de l'application qui ne ferme pas une connexion, le plus souvent sur un chemin d'erreur : réponse inattendue, exception, délai dépassé. Le système n'y est pour rien, et aucun réglage du noyau ne fermera ces sockets à la place du programme.

## Réparation sûre

Redémarrer le service libère les descripteurs et rend du temps. Transmettre aux développeurs la destination et le moment où le compteur a commencé à monter, qui coïncide souvent avec un déploiement ou une panne du service distant.

## Scénario linux-doctor

[04. limits.conf a été augmenté, l'appli plafonne toujours](https://github.com/Adieali/linux-doctor/tree/main/scenarios/04-plafonne-malgre-limits-conf)
