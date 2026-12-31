# UnmanagedCronJob

## Ce que dit l'alerte

Depuis une heure, `instance` a des lignes cron qui ne viennent d'aucun paquet : dans `/etc/crontab`, dans un fichier de `/etc/cron.d` que `dpkg -S` ne connaît pas, ou dans la crontab d'un compte. La plateforme planifie ses jobs avec des timers systemd.

## Impact

Une ligne cron restée après la migration d'un job vers un timer fait tourner le job deux fois, parfois en même temps. Deux exécutions qui écrivent le même fichier produisent un fichier corrompu, et chacune croit avoir réussi. Une ligne cron inconnue peut aussi être une persistance d'intrus ([PersistenceIndicator](PersistenceIndicator.md)).

## Premières commandes

```bash
cat /etc/crontab 2>/dev/null; ls -la /etc/cron.d/
for f in /etc/cron.d/*; do dpkg -S "$f" >/dev/null 2>&1 || echo "hors paquet : $f"; done
for u in $(cut -d: -f1 /etc/passwd); do crontab -l -u "$u" 2>/dev/null | sed "s/^/$u: /"; done
systemctl list-timers --all
```

## Causes probables

- Une migration de cron vers systemd inachevée : le timer est en place, l'ancienne ligne aussi.
- Un job ajouté à la main, en dehors du playbook.
- Une persistance posée par quelqu'un qui n'aurait pas dû.

## Réparation sûre

Identifier ce que fait la ligne et qui l'a posée avant de la retirer. Si elle double un timer, la supprimer et vérifier au prochain passage que le job ne tourne qu'une fois (`journalctl -u <job>`). Un job qui écrit un fichier lu par quelqu'un d'autre l'écrit à côté, dans le même système de fichiers, puis le renomme : la lecture voit l'ancien ou le nouveau, jamais un fichier à moitié écrit.

## Scénario linux-doctor

[28. L'export de nuit arrive corrompu chez le partenaire](https://github.com/Adieali/linux-doctor/tree/main/scenarios/28-l-export-arrive-corrompu)
