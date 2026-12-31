# TlsChainInvalid

## Ce que dit l'alerte

Depuis 5 minutes, la sonde HTTPS qui ne fait confiance qu'à l'autorité racine échoue sur `instance`, alors que la même sonde sans vérification du certificat passe. Le service répond : c'est la chaîne de certificats qu'il présente qui ne se vérifie pas.

## Impact

Les navigateurs ne voient souvent rien : ils complètent eux-mêmes une chaîne incomplète, avec un intermédiaire en cache ou téléchargé. Les clients stricts échouent : API des partenaires, `curl`, Java, Go, appareils embarqués. Côté support, « le certificat est valide » et « les partenaires ne passent plus » sont vrais en même temps.

## Premières commandes

```bash
# La chaîne telle qu'un client strict la voit : seulement la racine dans le magasin.
openssl s_client -connect <adresse>:443 -servername <nom> -CAfile racine.pem -verify_return_error </dev/null
# Ce que le serveur envoie vraiment : combien de certificats, émis par qui.
openssl s_client -connect <adresse>:443 -servername <nom> -showcerts </dev/null | grep -E '^ *[0-9] s:|i:'
```

Sur le front : `openssl crl2pkcs7 -nocrl -certfile /etc/haproxy/certs/site.pem | openssl pkcs7 -print_certs -noout`.

## Causes probables

- Le fichier servi ne contient que le certificat du site, sans son intermédiaire (`cert.pem` au lieu de `fullchain.pem`).
- Un intermédiaire figé dans un fichier, alors que l'autorité en a changé au dernier renouvellement.
- Un certificat ou une clé qui ne correspondent plus après un renouvellement partiel.

## Réparation sûre

Servir le certificat suivi de ses intermédiaires, dans l'ordre (feuille, puis intermédiaire) ; inutile d'ajouter la racine. Vérifier avant de recharger HAProxy : `haproxy -c -f /etc/haproxy/haproxy.cfg`, puis la commande `s_client` ci-dessus. Le rôle `front` assemble `site.pem` à partir de la feuille et de l'intermédiaire de l'AC.

La sonde ne doit jamais avoir d'intermédiaires dans son magasin : elle deviendrait aveugle exactement à cette panne. Après chaque renouvellement automatique, vérifier la chaîne, pas seulement la date d'expiration.

## Scénario linux-doctor

[15. Le certificat est valide, les partenaires ne passent plus](https://github.com/Adieali/linux-doctor/tree/main/scenarios/15-les-partenaires-ne-passent-plus)
