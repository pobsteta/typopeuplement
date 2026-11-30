# Table de correspondance des essences vers TAXREF

Lit une table de `inst/extdata/essences/` : une ligne par code de la
source, colonnes `code_source`, `libelle_source`, `cd_ref` (TAXREF,
texte), `nom_latin` (nom de référence TAXREF), `groupe` (`"feuillus"`,
`"resineux"`, `"mixte"` pour un mélange de la BD Forêt, ou `NA`),
`source`, `remarque`. Un code sans correspondance sûre n'a pas de
`cd_ref` ; un rattachement provisoire le dit dans `remarque` («
provisoire », « à vérifier »). La lecture ne dépend ni de la locale ni
de l'encodage de la session.

## Usage

``` r
table_essences(
  source = c("bdforet_v2", "psdrf", "fortin2019"),
  version = VERSION_TAXREF
)
```

## Arguments

- source:

  `"bdforet_v2"` (postes CODE_TFV du descriptif de contenu, IGN 2016),
  `"psdrf"` (codes de `SpeciesCode.csv` du PSDRF, et `CORM`, `Het` de
  `Trees.csv`) ou `"fortin2019"` (44 essences de la relation
  hauteur-diamètre, codes de la bibliothèque `lerfobforesttools`).

- version:

  Version de TAXREF ; seule la v18 a des tables.

## Value

data.frame (toutes les colonnes en texte).
