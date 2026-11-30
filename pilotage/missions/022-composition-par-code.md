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

Par `dev`, le 2026-11-30 (première remise, puis relecture).

- **Table** : `inst/extdata/essences/bdforet_v2_taxref_v18.csv` gagne trois colonnes, écrites par `inst/scripts/essences-taxref.R` (relancé ; les trois autres CSV sont identiques à l'octet) :
  - `foret` et sa source `source_foret` ;
  - `ouverte` (`TRUE` pour les postes « Forêt ouverte … »).

  Les statuts forêt :
  - `FF…` et `FO…` : en forêt d'après l'intitulé de leur poste dans le descriptif (pages à revérifier) ;
  - `FP` : en forêt par décision de Pascal du 2026-11-30 ; la page du descriptif est encore à citer ;
  - `LA4` (lande) et `LA6` (formation herbacée) : hors forêt par décision de Pascal du 2026-11-30 (définition IFN : couvert arboré ≥ 10 %) ; la page du descriptif est encore à citer.
- **Code** : `classer_bdforet()` lit `foret`, `groupe` et `ouverte` par `code_tfv`, et non plus par le libellé `TFV_G11`. Le drapeau `peupleraie` vient du code `FP`.
  - Un code inconnu produit un avertissement qui le nomme avec ses effectifs ; ses points sont hors forêt.
  - Une formation sans code produit un avertissement.
  - Une couche sans `code_tfv` est une erreur, sans repli sur le libellé.
  - Un `groupe` hors `feuillus`/`resineux`/`mixte`/vide, ou une valeur de `foret` ou `ouverte` hors `TRUE`/`FALSE`, est une erreur.
  - Le drapeau `peupleraie` est porté par la carte, `confiance.tif`, `drapeaux.csv` du rapport et la fiche.
  - Les chaînes accentuées ajoutées au code R et aux tests sont écrites en `\uXXXX`.
- **Peupleraies et classe de diamètre** (décision de Pascal du 2026-11-30) : les pixels `FP` sortent de la classe indicative de diamètre (classe vide, comme les `NC-…`) ; leur type reste calculé. La raison : aucune relation hauteur-diamètre pour *Populus* dans la configuration. La fiche donne :
  - le nombre de pixels exclus ;
  - les codes absents de la table et les codes sans essence du modèle, avec leurs effectifs (attributs `inconnus` et `sans_essence_modele` d'`essence_hd()`, cherchés désormais sur les seuls pixels classés).
- **Couchey**, sur le code final, dans un nouveau dossier (`scratchpad/couchey-022c`, copie des données de `couchey-reel7`, `LC_ALL=C.UTF-8`) :
  - `surface_par_type.csv`, `surface_classe_diametre.csv` et `correspondance_types.csv` sont identiques à `couchey-reel7` ;
  - `types.tif`, `composition.tif`, `variables.tif`, `classe_diametre.tif` et `hauteur_potentielle.tif` ont les mêmes valeurs ;
  - les seuls écarts sont des ajouts : la couche `peupleraie` de `confiance.tif` (0 partout, pas de `FP` à Couchey), la colonne `peupleraie` de `carte_types.csv`, une ligne de `drapeaux.csv`, et cinq phrases de la fiche ;
  - les cinq phrases de la fiche : le masque lu par code, LA4 et LA6 hors forêt selon la décision de Pascal, les peupleraies (0,0 %), les peupleraies exclues du diamètre (0 pixel), et les codes inconnus ou sans essence du modèle (aucun).
- **ADR 0018** : une ligne ajoutée au tableau des écarts.
- **Tests** :
  - `.claude/test-command` sous `C.UTF-8`, avec `rlib-typo` puis `rlib-terra:rlib-typo` : `[ FAIL 0 | WARN 0 | SKIP 7 | PASS 1493 ]` les deux fois, pytest `17 passed` ;
  - `pkgdown::check_pkgdown()` : « No problems found » ;
  - sous `LC_ALL=C`, suite complète sans arrêt au dixième échec : `[ FAIL 15 | WARN 40 | SKIP 7 | PASS 1452 ]`. Sur `main` (`896031c`) : `[ FAIL 15 | WARN 40 | SKIP 7 | PASS 1406 ]`, avec les mêmes tests en échec par fichier (11 échecs, 4 erreurs : `test-commune-sans-onf.R`, `test-rapport.R`, `test-dev-houppiers.R`, `test-dev-strates-chaine.R`, `test-diametre-indicatif.R`, `test-typer-peuplements.R`). Ils viennent de la locale non UTF-8 (mission 023). Le premier décompte, 8 échecs, était faux : il venait d'une suite arrêtée au dixième échec.
