# PathMtuReduced

## Ce que dit l'alerte

Depuis 5 minutes, un ping de 1500 octets marqué « ne pas fragmenter » n'arrive plus jusqu'à `instance`, alors qu'un ping normal passe. Un lien du chemin a un MTU plus petit que 1500 : tunnel, VPN, lien opérateur.

## Impact

Un MTU réduit n'est pas une panne en soi : la découverte du MTU du chemin (PMTUD) s'en accommode, à condition que les messages ICMP « fragmentation nécessaire » (IPv4) ou « packet too big » (IPv6) reviennent jusqu'à l'émetteur. Si un pare-feu les jette, les petits échanges passent et les gros se figent : pages légères normales, téléchargements qui ne démarrent jamais, sessions TLS qui pendent après le premier échange.

## Premières commandes

```bash
ping -M do -s 1472 -c 3 <instance>      # 1500 octets, ne pas fragmenter
ping -M do -s 1372 -c 3 <instance>      # 1400 : réduire jusqu'à trouver ce qui passe
tracepath -n <instance>                 # le MTU appris à chaque saut
ip route get <adresse>                  # « mtu » s'affiche quand le noyau en a appris un
nft list ruleset | grep -nE 'icmp|reject|drop'
```

## Causes probables

- Un tunnel ou un VPN mis en service sur le chemin, avec un MTU de 1400 ou moins.
- Un changement de lien chez l'opérateur.
- Combiné à un pare-feu qui filtre tout l'ICMP : le trou noir PMTU.

## Réparation sûre

Ne jamais filtrer tout l'ICMP. En IPv4, laisser passer au moins `destination-unreachable` et `time-exceeded`. En IPv6, `packet-too-big` est indispensable : les routeurs n'y fragmentent jamais. Le template `roles/base/templates/nftables.conf.j2` le fait, et la vérification Molecule le contrôle. Une politique « pas de réponse au ping » se respecte en refusant `echo-request` seulement.

Sur les routeurs du tunnel, clamper le MSS au MTU du tunnel protège aussi les machines dont on ne maîtrise pas le pare-feu. `tcpdump` montre ce qui arrive sur l'interface, pas ce que le pare-feu accepte ensuite.

## Scénario linux-doctor

[07. Les gros transferts se figent, les petits passent](https://github.com/Adieali/linux-doctor/tree/main/scenarios/07-les-gros-transferts-se-figent)
