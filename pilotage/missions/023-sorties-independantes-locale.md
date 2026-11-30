# Mission 023 — sorties-independantes-locale

> Ouverte le 2026-11-30 par l'orchestrateur de nemetonplateforme, à la demande de Pascal. Elle fait suite à la relecture de la mission 021 (constat M3).
> Constat de départ : sous `LC_ALL=C`, le rendu Quarto du rapport échoue, les CSV de libellés et la fiche portent des `<U+00E9>`, et l'ordre des lignes de `surface_par_type.csv` change. Douze tests échouent, dont « titre non calibré », « carte générique », « hauteur potentielle » et « rapport non calibré ». Le défaut existait déjà sur `main` avant la mission 021.

## Mission

**En une phrase :** les sorties de typopeuplement (CSV, fiche, rapport Quarto, métadonnées des TIF) doivent être identiques octet pour octet, quelle que soit la locale de la machine (UTF-8 ou C, Linux ou Windows). Toutes les écritures et lectures de texte doivent déclarer l'UTF-8, et tous les tris doivent être indépendants de la locale.

## Attendu

1. **Inventaire** des écritures et lectures de texte (`write.csv`, `writeLines`, `cat`, `readLines`, Quarto, `metags`) et des tris (`order`, `sort`).
2. **Encodage et tris** :
   - écritures en UTF-8 explicite (`fileEncoding = "UTF-8"`, ou `useBytes` selon le cas) ;
   - tris par `method = "radix"` ou dans une locale fixée ;
   - rendu Quarto lancé avec une locale UTF-8 forcée (variable d'environnement du sous-processus).
3. **Couchey** : identique octet pour octet sous `C.UTF-8` et sous `C`, hors `temps_etages.csv`.
4. **Tests** : les 12 tests en échec sous C passent ; la commande de tests passe sous les deux locales. Si la CI le permet, une tâche de CI sous `LC_ALL=C`.

## Dépend de

Mission 021 fusionnée. La mission 022 peut se faire en parallèle, mais ne touche pas aux mêmes fichiers de sortie.

## Temps de la main

Lâcher.

## Rendu

(à remplir)
