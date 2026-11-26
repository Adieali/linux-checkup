# EphemeralPortsNearExhaustion

## Ce que dit l'alerte

La machine a plus de la moitié de sa plage de ports sources (`ip_local_port_range`) occupée par des connexions vers une seule destination (`destination`, adresse et port), depuis 2 minutes. `TIME_WAIT` compte : une connexion fermée garde son port 60 secondes.

## Impact

Quand la plage est pleine, `connect()` échoue avec `Cannot assign requested address`. nginx renvoie des 502 par rafales aux heures de pointe, alors que le service d'en face ne voit aucune erreur, et même moins de requêtes.

Sans réutilisation des connexions, le débit maximal vers une destination se calcule : nombre de ports de la plage divisé par 60. Avec la plage par défaut (28 232 ports), à peine 470 requêtes par seconde.

## Premières commandes

```bash
cat /proc/sys/net/ipv4/ip_local_port_range
ss -tanH | awk '$1 != "LISTEN" {print $5}' | sort | uniq -c | sort -rn | head
ss -tanH state time-wait dst <destination> | wc -l
nginx -T | grep -nE 'upstream|keepalive|proxy_http_version|Connection'
```

## Causes probables

- Un reverse proxy qui ouvre une connexion par requête vers l'amont : `keepalive` absent du bloc `upstream` de nginx, ou `proxy_http_version 1.1` et `proxy_set_header Connection ""` oubliés.
- Une application sans pool de connexions vers une base ou une API.
- Une plage de ports réduite pour libérer un port d'écoute.

## Réparation sûre

Faire réutiliser les connexions : `keepalive` dans le bloc `upstream` de nginx, avec `proxy_http_version 1.1` et `proxy_set_header Connection ""` (voir `roles/front/files/demo-nginx.conf`). Les connexions déjà en `TIME_WAIT` s'en vont seules en une minute.

Pour réserver un port d'écoute dans la plage éphémère, `net.ipv4.ip_local_reserved_ports`, jamais une plage réduite. Éviter `tcp_tw_recycle` (retiré du noyau) et les réglages qui raccourcissent `TIME_WAIT` : ils traitent le symptôme.

## Scénario linux-doctor

[06. « Cannot assign requested address » aux heures de pointe](https://github.com/Adieali/linux-doctor/tree/main/scenarios/06-cannot-assign-aux-heures-de-pointe)
