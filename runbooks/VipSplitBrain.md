# VipSplitBrain

## Ce que dit l'alerte

La VIP `vip` est présente sur plusieurs fronts à la fois, depuis trois minutes. Chaque front publie s'il porte la VIP (`ip addr`), et l'alerte les additionne.

## Impact

Les deux machines répondent aux requêtes ARP pour la même adresse. Selon le cache ARP des routeurs et des clients, les connexions arrivent sur l'une ou l'autre, et changent de côté en cours de route : sessions coupées, erreurs aléatoires, comportement impossible à reproduire.

## Premières commandes

Sur chaque front :

```bash
ip -o -4 addr show | grep <vip>
journalctl -u keepalived --since -1h | grep -iE 'state|master|backup'
tcpdump -ni <interface> -c 10 vrrp        # ce qui arrive, avant le pare-feu
nft list chain inet checkup input | grep -i vrrp
```

## Causes probables

Chaque nœud n'entend plus l'autre, et se croit seul :

- le pare-feu jette le VRRP (protocole 112) d'un pair, souvent après un réadressage : la règle vise l'ancienne adresse ;
- en multicast, un réseau qui ne le transporte pas (conteneurs, certains clouds) ; la plateforme est en unicast pour cette raison ;
- une configuration `unicast_peer` qui ne connaît plus l'adresse du pair.

## Réparation sûre

Rétablir l'écoute mutuelle d'abord : `tcpdump` doit montrer les annonces du pair sur chaque nœud. Les règles de pare-feu et les pairs de keepalived viennent de l'inventaire (`roles/base/templates/nftables.conf.j2`, `roles/front/templates/keepalived.conf.j2`) : corriger l'inventaire et repasser le playbook, plutôt que modifier une règle à la main. Une fois les annonces reçues, le nœud de plus basse priorité relâche la VIP tout seul.

## Scénario linux-doctor

[18. Deux serveurs ont la VIP en même temps](https://github.com/Adieali/linux-doctor/tree/main/scenarios/18-deux-serveurs-ont-la-vip)
