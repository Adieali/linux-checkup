# HaproxyServerDown

## Ce que dit l'alerte

Le contrôle de santé de HAProxy a écarté le serveur `server` du backend `proxy` depuis une minute. Le contrôle est un `GET /health` qui traverse nginx jusqu'au service : il échoue dès que l'un des deux ne répond plus.

## Impact

Le site reste servi par les autres serveurs, avec moins de capacité. Si tous les serveurs d'un backend tombent, HAProxy répond 503 à tout le monde.

## Premières commandes

Sur le front qui porte la VIP :

```bash
echo "show servers state fronts" | socat stdio /run/haproxy/admin.sock
echo "show stat" | socat stdio /run/haproxy/admin.sock | cut -d, -f1,2,18,37 | column -s, -t   # status, check_status
journalctl -u haproxy --since -15min | grep -i 'is DOWN\|is UP'
```

Sur le serveur écarté :

```bash
curl -si http://127.0.0.1:8000/health
systemctl status nginx demo
```

## Causes probables

- Le service ou nginx est arrêté, ou renvoie une erreur sur `/health`.
- Le serveur ne répond plus assez vite (le contrôle a un délai).
- Une maintenance : le serveur a été mis en `drain` ou `maint` par l'API runtime, ce qui se voit dans `show servers state`.

## Réparation sûre

Réparer le serveur, pas le contrôle. Un contrôle de santé qui teste la capacité à servir est ce qui a écarté le serveur à temps ; le remplacer par un contrôle TCP (`L4OK`) le garderait en service pendant qu'il renvoie des erreurs ([HaproxyServerErrors](HaproxyServerErrors.md)). Pour une maintenance, `set server fronts/<serveur> state drain` laisse finir les requêtes en cours ; un rechargement de HAProxy oublie cet état, sauf avec `server-state-file`.

## Scénario linux-doctor

[17. Une commande sur trois échoue, et tous les serveurs sont verts](https://github.com/Adieali/linux-doctor/tree/main/scenarios/17-une-commande-sur-trois-echoue)
