# Mission 022 — composition-par-code

> Ouverte le 2026-11-30 par l'orchestrateur de nemetonplateforme, à la demande de Pascal. Elle fait suite à la relecture de la mission 021 (constat M2).
> Constat de départ : la composition feuillus / conifères / mixte et le masque forêt se tirent du **libellé** `TFV_G11` par `grepl` (`R/structure_ifn.R`, l. 225-235). Pourtant, la table `inst/extdata/essences/bdforet_v2_taxref_v18.csv` porte déjà le groupe par code (mission 021). La peupleraie (FP) tombe hors forêt.
> Décision de Pascal (2026-11-30) : **les peupleraies sont de la forêt, composition « feuillus »**. Elles reçoivent un type de structure comme le reste, et une mention « peupleraie » dans la couche de confiance.

## Mission

**En une phrase :** tirer la composition et le masque forêt du code de poste BD Forêt V2 (`code_tfv`, par la table de la mission 021), et non plus d'un libellé. Les peupleraies entrent en forêt comme feuillus, signalées dans la couche de confiance.

## Attendu

1. Le masque forêt et la composition viennent de la table par code.
   - Une colonne `foret` (TRUE ou FALSE) est ajoutée à la table, avec sa source dans le descriptif BD Forêt V2. Les landes et les formations herbacées sont tranchées une à une ; si la source manque, c'est « à vérifier ».
   - Un code inconnu produit un avertissement qui le nomme.
2. Peupleraie (FP) : forêt, feuillus, plus un drapeau `peupleraie` dans `confiance.tif` et la fiche.
3. Non-régression sur Couchey : surfaces par type identiques, **sauf** les éventuelles peupleraies et les écarts expliqués. Tout écart est listé dans la fiche.
4. Tests (sous `C.UTF-8` et sous `C`), puis ADR 0018, à compléter d'une ligne.

## Dépend de

Mission 021 fusionnée.

## Temps de la main

Appuyer.

## Rendu

(à remplir)
