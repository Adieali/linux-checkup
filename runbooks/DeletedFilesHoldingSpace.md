# DeletedFilesHoldingSpace

## Ce que dit l'alerte

Depuis 15 minutes, plus de 1 Gio de fichiers supprimés restent ouverts par des processus sur `instance`.

## Impact

Un fichier supprimé mais encore ouvert garde ses blocs : `df` les compte, `du` ne les trouve plus. Le disque se remplit sans fichier visible, et supprimer d'autres fichiers ne rend pas cette place.

## Premières commandes

```bash
lsof -nP +L1 | sort -k7 -n | tail          # fichiers supprimés encore ouverts, par taille
ls -l /proc/<pid>/fd | grep deleted
df -h; du -xsh /var/log /var/lib 2>/dev/null
```

## Causes probables

- Un journal supprimé à la main (`rm`) pendant que le programme écrit dedans, souvent pour libérer de la place en urgence.
- Une rotation sans signal au programme, qui garde l'ancien fichier ouvert.

## Réparation sûre

Pour rendre la place d'un fichier ouvert, sans arrêter le programme : `truncate -s 0 /proc/<pid>/fd/<n>`. Ou bien redémarrer le programme, qui ferme le fichier. Si le contenu compte, le copier d'abord depuis `/proc/<pid>/fd/<n>`.

Ne jamais supprimer à la main dans `pg_wal`, même en urgence : PostgreSQL recycle ses segments lui-même, une fois la place revenue et le checkpoint passé.

## Scénario linux-doctor

[30. Tout est tombé en même temps](https://github.com/Adieali/linux-doctor/tree/main/scenarios/30-tout-est-tombe-en-meme-temps)
