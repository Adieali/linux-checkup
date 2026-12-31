# HaproxyServerErrors

## Ce que dit l'alerte

Plus de 5 % des réponses du serveur `server`, vues par HAProxy, sont des erreurs 5xx depuis 5 minutes, alors que le serveur est toujours en service.

## Impact

Une requête sur N échoue, au hasard de la répartition : « une commande sur trois », avec trois serveurs dont un malade. Tous les serveurs sont verts dans HAProxy, parce que le contrôle de santé ne teste pas ce qui casse.

## Premières commandes

```bash
echo "show stat" | socat stdio /run/haproxy/admin.sock | cut -d, -f1,2,18,37,40-44 | column -s, -t
journalctl -u haproxy --since -15min | awk '$0 ~ / 50[0-9] /' | tail       # requêtes en erreur et leur serveur
curl -si http://<serveur>:8000/health; curl -si http://<serveur>:8000/<une page métier>
```

## Causes probables

- Le serveur a perdu une dépendance (base, cache, service distant) que son endpoint de santé ne vérifie pas.
- Un contrôle TCP ou un `/health` qui répond « ok » tant que le processus vit.
- Une version différente déployée sur ce seul serveur.

## Réparation sûre

Sortir le serveur de la répartition sans couper les requêtes en cours : `echo "set server <backend>/<serveur> state drain" | socat stdio /run/haproxy/admin.sock`. Puis réparer, et faire tester par l'endpoint de santé ce qui est nécessaire pour servir (« readiness ») : la base, les dépendances indispensables. Ne jamais rejouer automatiquement une requête non idempotente (`POST`, paiement) : une 500 ne dit pas si le travail a été fait.

## Scénario linux-doctor

[17. Une commande sur trois échoue, et tous les serveurs sont verts](https://github.com/Adieali/linux-doctor/tree/main/scenarios/17-une-commande-sur-trois-echoue)
