# VipMissing

## Ce que dit l'alerte

Aucun front ne porte la VIP `vip` depuis trois minutes, alors que les fronts répondent à la supervision.

## Impact

Le site est injoignable par son adresse publique, même si chaque front fonctionne.

## Premières commandes

Sur chaque front :

```bash
systemctl status keepalived haproxy
journalctl -u keepalived --since -1h | tail -30
pgrep -x haproxy || echo "HAProxy arrêté : keepalived lâche la VIP"
ip -o -4 addr show
```

## Causes probables

- HAProxy est arrêté sur tous les fronts : le script de suivi de keepalived (`pgrep -x haproxy`) retire la VIP d'un nœud sans HAProxy, c'est voulu.
- keepalived arrêté ou en échec de configuration sur tous les fronts.
- Une priorité ou un `virtual_router_id` incohérents après une modification à la main.

## Réparation sûre

Relancer HAProxy sur un front (après `haproxy -c -f /etc/haproxy/haproxy.cfg`), puis keepalived s'il est arrêté. Le nœud prioritaire reprend la VIP en quelques secondes. Si la configuration a été modifiée à la main, repasser le playbook.

## Scénario linux-doctor

[18. Deux serveurs ont la VIP en même temps](https://github.com/Adieali/linux-doctor/tree/main/scenarios/18-deux-serveurs-ont-la-vip)
