# DnsResolverDown

## Ce que dit l'alerte

Le résolveur DNS `instance` ne répond plus depuis 2 minutes. La sonde l'interroge directement depuis la machine de supervision, sans passer par un cache.

## Impact

Souvent aucun symptôme franc, et c'est le piège. Un programme qui passe par la bibliothèque C reprend la liste de `/etc/resolv.conf` à chaque requête : il attend 5 secondes sur le résolveur mort, puis interroge le suivant, qui répond. Côté utilisateurs, ça donne des pages qui mettent 5 ou 10 secondes pile, des `sudo` et des connexions SSH qui traînent. Les serveurs de la plateforme passent par leur cache local (unbound), qui retient qu'un résolveur est mort et ne paie ce délai qu'une fois.

Si tous les résolveurs tombent, plus rien ne se résout, cache compris dès que ses entrées expirent.

## Premières commandes

```bash
dig @<instance> <nom interne> +time=2 +tries=1     # le résolveur lui-même
ping -c 3 <instance>                               # la machine répond-elle encore ?
```

Sur un serveur de la plateforme :

```bash
cat /etc/resolv.conf                               # doit ne contenir que nameserver 127.0.0.1
unbound-control list_forwards                      # résolveurs utilisés par le cache
time getent ahosts <nom interne>
```

## Causes probables

- Le service DNS est arrêté ou planté sur cette machine.
- La machine est injoignable : panne, réseau, pare-feu.
- Un résolveur retiré du service est resté dans la configuration (DHCP, `dns_resolvers` de l'inventaire).

## Réparation sûre

Relancer le résolveur, ou le retirer de la liste s'il ne reviendra pas : `dns_resolvers` dans `group_vars/all.yml`, puis repasser le playbook. Ne pas éditer `/etc/resolv.conf` à la main sur les serveurs : il ne doit pointer que vers le cache local, et c'est le cache qui connaît les résolveurs. Avant de modifier ce fichier ailleurs, regarder qui l'écrit (dhcpcd, NetworkManager, systemd-resolved, cloud-init) : c'est souvent une sortie, pas une configuration.

Dans les configurations d'applications, écrire les noms complets avec le point final (`paiement.interne.lan.`) : un nom court multiplie les requêtes par la liste de recherche.

## Scénario linux-doctor

[03. Certaines requêtes prennent 5 secondes pile](https://github.com/Adieali/linux-doctor/tree/main/scenarios/03-cinq-secondes-pile)
