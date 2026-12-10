# Livrer le plafond h_pot d'une zone sur la grille de sa carte de station

Meme modele que
[`hauteur_potentielle_aoi()`](https://pobsteta.github.io/typopeuplement/reference/hauteur_potentielle_aoi.md)
(mission 209) : la grille est lue sur `station_gradients.tif`, jamais
ecrite en dur. Les entrees (dossier `inputs` de sylvigenese) sont lues
seulement ; tout s'ecrit dans `sortie` : `variables.tif`,
`fiche_validation.md`, `cellules_foret_sans_plafond.csv`, `bilan.rds`.

## Usage

``` r
livrer_hpot_station(
  entrees,
  sortie,
  zone = "la zone",
  provenance = "non renseignee",
  ...
)
```

## Arguments

- entrees:

  Dossier des entrees : `chm.tif`, `aoi.gpkg`, `forest_mask.gpkg`,
  `station_gradients.tif`, `station_type.tif` (facultatif), `ser.gpkg`
  (facultatif).

- sortie:

  Dossier de sortie (cree).

- zone:

  Nom de la zone, pour la fiche.

- provenance:

  Texte de provenance de la carte de station, pour la fiche.

- ...:

  Passe a
  [`hauteur_potentielle_aoi()`](https://pobsteta.github.io/typopeuplement/reference/hauteur_potentielle_aoi.md).

## Value

Liste : `table`, `sans_plafond` (data.frame du CSV), `chiffres`
(decomptes), `fiche`.

## Details

La foret est celle du masque `forest_mask.gpkg` (centre de cellule dans
le masque), qui est celui que sylvigenese utilise. Les cellules du
masque sans `h_pot` (milieu absent de la carte de station) sont listees
(x, y du centre, ligne, colonne, motif) et jamais comblees.
