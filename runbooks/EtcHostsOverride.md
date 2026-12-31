# EtcHostsOverride

## Ce que dit l'alerte

`/etc/hosts` contient, depuis une heure, des entrées en plus du socle : boucle locale, adresses IPv6 réservées et le nom de la machine elle-même.

## Impact

`/etc/nsswitch.conf` met en général `files` avant `dns` : une entrée de `/etc/hosts` passe avant tout ce que dit le DNS. Le jour où le service visé change d'adresse (bascule, migration), cette machine continue de parler à l'ancienne, et `dig` ne le montre pas, puisqu'il interroge le DNS directement.

## Premières commandes

```bash
grep -vE '^\s*(#|$)' /etc/hosts
getent ahosts <nom>              # ce qu'obtient un programme
dig +search <nom>                # ce que dit le DNS
grep '^hosts' /etc/nsswitch.conf
ls -l --time-style=long-iso /etc/hosts
```

## Causes probables

Une entrée posée « temporairement » pendant une migration, un test ou un incident, puis oubliée.

## Réparation sûre

Vérifier d'abord que le DNS donne bien la bonne adresse (`dig +search <nom>`), puis retirer l'entrée et contrôler avec `getent ahosts <nom>`. Une entrée vraiment nécessaire mérite une date, un propriétaire et un ticket de retrait, en commentaire juste au-dessus. Garder `ndots` à sa valeur par défaut (1) sur un serveur : la plateforme ne le change pas dans `resolv.conf`.

## Scénario linux-doctor

[21. Le nom résout vers le mauvais serveur](https://github.com/Adieali/linux-doctor/tree/main/scenarios/21-le-nom-resout-vers-le-mauvais-serveur)
