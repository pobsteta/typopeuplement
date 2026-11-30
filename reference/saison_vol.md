# Saison du vol LiDAR : hors feuilles, en feuilles ou mixte

Saison du vol LiDAR : hors feuilles, en feuilles ou mixte

## Usage

``` r
saison_vol(debut, fin, mois_feuilles = 5:10)
```

## Arguments

- debut, fin:

  Dates de début et de fin d'acquisition de la dalle (`Date` ou
  `AAAA-MM-JJ`).

- mois_feuilles:

  Mois où les feuillus portent leurs feuilles. **Provisoire** : mai à
  octobre (5 à 10), sans source pour la SER.

## Value

`"hors_feuilles"` (début et fin hors de ces mois, et durée de moins d'un
an), `"en_feuilles"` (début et fin dans ces mois), `"mixte"`, ou `NA`.
