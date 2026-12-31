# PersistenceIndicator

## Ce que dit l'alerte

`instance` présente une trace de persistance classique, nommée par le label `indicator` :

- `ld_so_preload` : `/etc/ld.so.preload` charge une bibliothèque dans chaque programme lancé ;
- `uid0_extra` : un compte d'UID 0 en plus de root ;
- `proc_pid_mount` : un montage sur un `/proc/<pid>`, qui cache ce processus à `ps` et à `top`.

Aucune n'a de raison d'exister sur cette plateforme.

## Impact

À traiter comme une compromission jusqu'à preuve du contraire. Un intrus avec ces moyens peut aussi falsifier ce que montrent les outils de la machine elle-même : les preuves les plus fiables viennent d'ailleurs (connexions vues par le routeur, journaux centralisés).

## Premières commandes

Avant de toucher à quoi que ce soit, collecter, dans l'ordre (le plus volatil d'abord) :

```bash
cat /etc/ld.so.preload; ls -l $(cat /etc/ld.so.preload)
awk -F: '$3 == 0' /etc/passwd
findmnt -rn -o TARGET | grep -E '^/proc/[0-9]+$'
ss -tanp; ps -ef
cat /sys/fs/cgroup/system.slice/*/cgroup.procs        # processus par service, même cachés à ps
ls -l /proc/<pid>/exe /proc/<pid>/fd/                 # binaire et fichiers, même supprimés
sha256sum <chaque preuve> > SHA256SUMS
```

## Causes probables

Une intrusion, le plus souvent. Plus rarement un outil de débogage ou de profilage oublié (`ld.so.preload`), ou un compte de service mal créé.

## Réparation sûre

Contenir, préserver, éradiquer, puis reconstruire. Isoler la machine du réseau sans l'éteindre (la mémoire est une preuve), copier les preuves volatiles et leurs empreintes ailleurs, puis passer en revue toutes les persistances : unités systemd (`dpkg -S` pour savoir lesquelles viennent d'un paquet), cron ([UnmanagedCronJob](UnmanagedCronJob.md)), `authorized_keys` de chaque compte, `/etc/profile.d`, `rc.local`. Reconstruire la machine avec le playbook plutôt que la nettoyer, et changer les secrets qu'elle connaissait.

## Scénario linux-doctor

[29. Le serveur parle à une adresse inconnue](https://github.com/Adieali/linux-doctor/tree/main/scenarios/29-le-serveur-parle-a-une-adresse-inconnue)
