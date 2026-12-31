# TlsCertificateExpiring

## Ce que dit l'alerte

Un certificat de la chaîne servie par `instance` expire dans moins de 14 jours, depuis une heure. La sonde regarde le premier certificat à expirer, intermédiaire compris.

## Impact

À l'expiration, tous les clients refusent la connexion, navigateurs compris. Un intermédiaire qui expire avant la feuille surprend souvent : la feuille vient d'être renouvelée, le fichier contient toujours l'ancien intermédiaire.

## Premières commandes

```bash
openssl s_client -connect <adresse>:443 -servername <nom> -showcerts </dev/null 2>/dev/null \
  | awk '/BEGIN CERT/,/END CERT/' | csplit -s -z -f cert- - '/BEGIN CERT/' '{*}'
for c in cert-*; do openssl x509 -in "$c" -noout -subject -enddate; done
systemctl list-timers | grep -iE 'certbot|acme|cert'
journalctl -u certbot --since -30d | tail -20
```

## Causes probables

- Le renouvellement automatique échoue (défi ACME bloqué par le pare-feu, DNS, quota) et personne ne lit son journal.
- Le renouvellement réussit, mais le service n'a pas été rechargé : il sert toujours l'ancien certificat.
- Un intermédiaire figé dans le fichier, plus ancien que la feuille.

## Réparation sûre

Renouveler, assembler le fichier servi (feuille et intermédiaires actuels), vérifier avec `openssl s_client`, puis recharger le service. Le rechargement de HAProxy (`systemctl reload haproxy`) ne coupe pas les connexions en cours. Dans le lab, le certificat du site vaut 90 jours : le supprimer de `.credentials/ca/` et repasser le playbook en génère un nouveau.

## Scénario linux-doctor

[15. Le certificat est valide, les partenaires ne passent plus](https://github.com/Adieali/linux-doctor/tree/main/scenarios/15-les-partenaires-ne-passent-plus)
