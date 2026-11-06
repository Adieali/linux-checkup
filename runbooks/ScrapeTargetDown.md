# ScrapeTargetDown

## Ce que dit l'alerte

Prometheus n'arrive plus à lire les métriques d'une cible depuis 2 minutes. Le label `job` dit quel exporter, `instance` dit sur quelle machine.

## Impact

Toutes les alertes qui reposent sur cette cible sont aveugles : un disque qui se remplit ou une réplique qui décroche sur cette machine ne déclenchera rien. Si toutes les cibles d'une même machine tombent en même temps, c'est peut-être la machine elle-même.

## Premières commandes

Depuis la machine de supervision :

```bash
curl -s localhost:9090/api/v1/targets | python3 -m json.tool | grep -B3 -A3 lastError
curl -sS -m 5 http://<instance>/metrics | head
```

Sur la machine visée :

```bash
systemctl status <job>_exporter
journalctl -u <job>_exporter -n 50
ss -ltnp | grep <port>
nft list chain inet checkup input
```

## Causes probables

- L'exporter est arrêté ou redémarre en boucle (`systemctl status`).
- Le pare-feu ne laisse plus passer la machine de supervision : son adresse a changé, ou une règle a été ajoutée à la main.
- La machine est arrêtée ou injoignable sur le réseau.
- Pour `postgres` et `redis` : l'exporter tourne mais le service qu'il interroge est tombé. L'exporter répond alors, et c'est `pg_up` ou `redis_up` qui passe à 0, pas `up`.

## Réparation sûre

Relancer l'exporter ne répare rien si la cause est ailleurs. Lire d'abord `lastError` côté Prometheus : un `connection refused` désigne l'exporter, un `context deadline exceeded` désigne plutôt le réseau ou le pare-feu. Si le pare-feu a été modifié à la main, repasser le playbook remet la règle prévue.

## Scénario linux-doctor

Aucun : cette alerte surveille la supervision elle-même.
