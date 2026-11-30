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

Par `dev`, le 2026-11-30.

- **Table** : `inst/extdata/essences/bdforet_v2_taxref_v18.csv` gagne `foret` et `source_foret`, écrites par `inst/scripts/essences-taxref.R` (relancé ; les trois autres CSV sont identiques à l'octet). Les postes `FF…` et `FO…` sont en forêt d'après leur intitulé dans le descriptif (pages à revérifier). `FP` est en forêt par la décision de Pascal du 2026-11-30. `LA4` (lande) et `LA6` (formation herbacée) ont d'abord été rendus hors forêt, « à vérifier » : aucune source n'avait pu être relue. **Pascal a décidé le 2026-11-30 qu'ils restent hors forêt** (définition IFN : couvert arboré ≥ 10 %). La page du descriptif BD Forêt V2 reste à citer.
- **Code** : `classer_bdforet()` lit `foret`, `groupe` et le drapeau `peupleraie` par `code_tfv`, sans `grepl` sur `TFV_G11`. Un code inconnu produit un avertissement qui le nomme (avec ses effectifs) et ses points sont classés hors forêt. Une formation sans code produit aussi un avertissement. Une couche sans colonne `code_tfv` est une erreur, sans repli sur le libellé. `lire_bdforet()` exige `code_tfv`. Le drapeau `peupleraie` est porté par `variables_structure_ifn()`, la carte, `confiance.tif`, `drapeaux.csv` du rapport, et une ligne de la fiche.
- **Couchey** (copie des données de `couchey-reel7`, `LC_ALL=C.UTF-8`) : `surface_par_type.csv`, `surface_classe_diametre.csv` et `correspondance_types.csv` sont identiques. `types.tif`, `composition.tif`, `variables.tif`, `classe_diametre.tif` et `hauteur_potentielle.tif` ont les mêmes valeurs. Les seuls écarts sont des ajouts :
  - `confiance.tif` gagne la couche `peupleraie`, à 0 partout (pas de `FP` à Couchey) ;
  - `carte_types.csv` gagne une colonne `peupleraie`, le reste est identique ;
  - la fiche gagne deux phrases (masque lu par code ; peupleraies 0,0 %) ;
  - `drapeaux.csv` gagne une ligne.
- **Conséquence connue** : une peupleraie entre désormais dans la couche de diamètre. `FP` (cd_ref 196579, *Populus*) correspond à « Populus spp. » de Fortin, mais ses covariables ne sont pas dans `generique-ifn.json`. `essence_hd()` le dit donc par un avertissement et prend l'essence par défaut des feuillus. C'est sans effet à Couchey.
- **ADR 0018** : une ligne ajoutée au tableau des écarts.
- **Tests** :
  - `.claude/test-command` sous `C.UTF-8`, avec `rlib-typo` puis `rlib-terra:rlib-typo` : `[ FAIL 0 | WARN 0 | SKIP 7 | PASS 1470 ]` et pytest `17 passed` ;
  - `pkgdown::check_pkgdown()` : « No problems found » ;
  - sous `LC_ALL=C` : 8 échecs (`test-commune-sans-onf.R` 154, 410, 616, 678 ; `test-dev-houppiers.R` 100, 104 ; `test-dev-strates-chaine.R` 207 ; `test-diametre-indicatif.R` 137, 147). Ce sont les mêmes échecs que sur `main` (`896031c`, relancé sous `C`), aux lignes près. Tous viennent de chaînes accentuées sous une locale non UTF-8 (mission 023). Aucun ne touche la mission 022, dont les tests passent sous `C`.
