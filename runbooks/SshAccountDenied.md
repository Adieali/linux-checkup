# SshAccountDenied

## Ce que dit l'alerte

Dans les 5 dernières minutes, des connexions SSH ont passé l'authentification (la clé est bonne) puis ont été refusées par la pile `account` de PAM sur `instance` : `Access denied for user … by PAM account configuration`.

## Impact

Ce ne sont pas des attaques : un attaquant ne passe pas l'authentification. Ce sont des personnes légitimes, avec leur clé, que la machine refuse. Si c'est tout le groupe des admins, plus personne ne peut se connecter, sauf par la console.

## Premières commandes

Depuis une session déjà ouverte, ou la console :

```bash
journalctl -u ssh --since -15min | grep -iE 'pam_access|access denied|account'
grep -vE '^\s*(#|$)' /etc/security/access.conf
grep -n pam_access /etc/pam.d/sshd
id <compte>                                  # ses groupes
```

## Causes probables

- Une règle de `access.conf` qui ne correspond plus à personne : avec `nodefgroup`, un groupe s'écrit entre parenthèses, `(admins)`. Sans parenthèses, le nom est cherché parmi les utilisateurs, ne correspond à rien, et ne déclenche aucune erreur : la ligne suivante, souvent `-:ALL:ALL`, s'applique.
- Un compte retiré du groupe autorisé, ou un groupe renommé.
- Un compte expiré (`chage -l <compte>`).

## Réparation sûre

Garder une session de secours ouverte pendant toute la correction. Corriger la ligne dans `access.conf` (rôle `base` sur la plateforme), puis tester une nouvelle connexion avant de fermer la session de secours. `pam_access` agit dans la pile `account`, que traverse aussi une connexion par clé ; `pam_faillock` agit dans la pile `auth` des mots de passe. Un verrouillage après N échecs sur un service qui accepte des mots de passe depuis Internet permet à n'importe qui de bloquer n'importe quel compte : la plateforme n'accepte pas de mot de passe en SSH, et n'a pas de faillock.

## Scénario linux-doctor

[26. Plus personne ne peut se connecter](https://github.com/Adieali/linux-doctor/tree/main/scenarios/26-plus-personne-ne-peut-se-connecter)
