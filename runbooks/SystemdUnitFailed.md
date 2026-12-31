# SystemdUnitFailed

## Ce que dit l'alerte

L'unité `name` est dans l'état `failed` sur `instance` depuis une minute : systemd a cessé de la relancer.

## Impact

Le service est arrêté et le restera : une unité en échec ne repart pas seule. Si c'est un timer ou un job, la prochaine exécution n'aura pas lieu.

## Premières commandes

```bash
systemctl status <name>
journalctl -u <name> -b -o short-precise | tail -40
systemctl show -p Result,NRestarts,RestartUSec,After,Wants <name>
journalctl -b -o short-precise -u <name> -u <ce dont elle dépend>    # l'ordre réel au démarrage
```

## Causes probables

- Le service dépend de quelque chose qui n'est pas encore là au démarrage : une adresse (VIP), un montage, un autre service. Il démarre à la main, pas au boot.
- `Restart=on-failure` sans `RestartSec=` : relance toutes les 100 ms, cinq échecs en une demi-seconde, puis `start-limit-hit`.
- Une configuration invalide après une modification.

## Réparation sûre

Lire la cause dans le journal avant de relancer. Pour un service qui écoute sur une VIP : `net.ipv4.ip_nonlocal_bind = 1` (posé sur les fronts par le rôle `front`), ou l'option `transparent` de `bind` dans HAProxy. Pour une dépendance : `After=` et `Wants=` vers l'unité qui la fournit ; `network-online.target` veut dire « les interfaces ont leur adresse », ni VIP ni service distant. Donner un `RestartSec=` réaliste. Puis `systemctl reset-failed <name>` et `systemctl start <name>`.

## Scénario linux-doctor

[23. Le service tombe seulement au boot](https://github.com/Adieali/linux-doctor/tree/main/scenarios/23-le-service-tombe-seulement-au-boot)
