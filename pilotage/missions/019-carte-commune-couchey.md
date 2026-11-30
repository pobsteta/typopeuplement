# Mission 019 — carte-commune-couchey

> Ouverte le 2026-11-29 par l'orchestrateur de nemetonplateforme, à la demande de Pascal : « peux-tu lancer en parallèle le calcul de sylvostation et typopeuplement sur Couchey ? », puis « Préparer les deux pour Couchey ».
> Constat de départ :
> - la seule typologie réelle est celle de la SER pilote H10 (Léoncel) ;
> - Couchey (Côte-d'Or) n'est pas dans H10 ;
> - il n'existe que la clé d'exemple `config/exemple.json`, qui « n'est pas une typologie » ;
> - la chaîne réelle lit des rasters ONF, sans doute absents à Couchey.

## Mission

**En une phrase :** produire une carte des types de peuplement sur une AOI centrée sur la commune de Couchey (Côte-d'Or), donnée par son code INSEE. La chaîne réelle (IGN, LiDAR HD) tourne sans rasters ONF, et la carte sort avec la **clé générique nationale marquée « non calibrée »**. Elle ne prétend à aucune typologie locale.

**Redite par l'agent (dev, 2026-11-29) :** construire l'AOI de Couchey depuis son code INSEE, en déduire la SER, faire tourner la chaîne sans rasters ONF (hauteur et couvert du LiDAR HD, relief du RGE ALTI), puis typer avec la clé générique nationale « non calibrée » : **arrêt avant ce dernier point**, la clé générique n'existe pas dans `config/`.

## Attendu

1. **AOI par commune.**
   - Construire l'AOI depuis un code INSEE et un tampon. Le contour vient d'une source publique vérifiée (Admin Express de l'IGN, ou l'API géo de l'État) : la consigner. Le code INSEE de Couchey doit être vérifié, pas inventé.
   - La SER est déduite du contour (`docs/referentiels/ser.md`). Un code hors référentiel est une erreur.
2. **Chaîne réelle sans ONF.** La chaîne doit tourner quand `couches_onf()` ne trouve rien : la hauteur et le couvert viennent du LiDAR HD, le relief du RGE ALTI. Chaque couche absente est dite dans la couche de confiance et dans le rapport.
3. **Légende : uniquement la clé générique nationale** (ADR 0008).
   - Si cette clé n'existe pas encore dans `config/`, ne pas l'inventer : s'arrêter et le dire.
   - Ne jamais employer la clé SRGS AURA ni le GSM Alpes du Nord hors de leur aire.
   - Le mot est « appartenance », pas « probabilité » (C12).
   - La carte et le rapport portent en titre « non calibré pour la SER <code> ».
4. **Calcul.**
   - D'abord sur une petite emprise, puis l'AOI entière si le temps, le disque et le réseau le permettent.
   - Noter la durée, les volumes et les hôtes contactés. Si le réseau du conteneur refuse un hôte, s'arrêter et le dire.
   - Les livrables sont `types.tif`, `confiance.tif` et le rapport Quarto (`TYPO_AOI`), hors git.
5. **Sans placettes, pas de validation** : contrôle de cohérence seulement, et le dire.
6. **Tests** : AOI par commune et SER déduite, chaîne sans ONF, titre « non calibré ». Commande : `.claude/test-command`.
7. **PR vers `main`**, journal et kanban du projet à jour.

## L'Homme

`dev`, worktree de typopeuplement. L'orchestrateur de nemetonplateforme relit et prouve. Budget 5 $.
