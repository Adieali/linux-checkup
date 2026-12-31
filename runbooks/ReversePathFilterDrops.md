# ReversePathFilterDrops

## Ce que dit l'alerte

Depuis 5 minutes, le noyau de `instance` jette des paquets entrants par le filtrage du chemin de retour (`rp_filter`) : le compteur `TcpExtIPReversePathFilter` augmente.

## Impact

Un paquet arrive par une interface, mais la réponse partirait par une autre : en mode strict, le noyau le jette avant toute application. Les requêtes se voient dans `tcpdump`, aucune réponse ne part, et rien n'apparaît dans les journaux du service. Typiquement : un serveur qui répond au réseau d'admin et plus à la prod après l'ajout d'une interface.

## Premières commandes

```bash
nstat -az TcpExtIPReversePathFilter
sysctl -a 2>/dev/null | grep '\.rp_filter'           # all, default, et chaque interface
ip route; ip rule
ip route get <client> from <adresse locale>           # par où partirait la réponse
sysctl -w net.ipv4.conf.all.log_martians=1 && dmesg -w | grep martian
```

## Causes probables

- Un serveur à plusieurs interfaces avec une seule table de routage : une deuxième route par défaut, ou des réponses qui partent toutes par la même interface.
- Une valeur de `rp_filter` différente sur une interface créée avant le chargement des réglages. Le noyau retient la plus grande des deux valeurs entre `conf.all` et celle de l'interface.

## Réparation sûre

Faire repartir les réponses par l'interface d'arrivée : une règle `ip rule add from <adresse> table <n>` et une table par réseau, avec sa route par défaut. Vérifier avec `ip route get <client> from <adresse>` avant et après. Passer `rp_filter` à 0 ou 2 fait disparaître le symptôme et la protection contre l'usurpation d'adresse avec lui.

La plateforme pose `rp_filter` à 1 et `log_martians` à 1 sur chaque serveur (rôle `base`), pour que ces rejets laissent une trace.

## Scénario linux-doctor

[16. Le serveur répond au réseau d'admin, mais plus à la prod](https://github.com/Adieali/linux-doctor/tree/main/scenarios/16-repond-a-l-admin-pas-a-la-prod)
