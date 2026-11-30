# Comptes de premiers retours par pixel et par classe de hauteur

Pour une dalle de nuage de points **déjà normalisée** (hauteur au-dessus
du sol), compte les premiers retours des classes gardées par pixel et
par classe de `pas_m` de hauteur. Les comptes de plusieurs dalles
s'additionnent exactement
([`metriques_hauteur()`](https://pobsteta.github.io/typopeuplement/reference/metriques_hauteur.md))
: un pixel coupé par la limite de deux dalles reçoit les comptes des
deux.

## Usage

``` r
comptes_hauteurs(points, pas_m = 0.5, hmax_m = 60, classes = 1:5)
```

## Arguments

- points:

  data.frame : `cellule` (numéro de pixel), `Z` (hauteur, m),
  `ReturnNumber`, `Classification`.

- pas_m:

  Largeur d'une classe de hauteur, en m. **Provisoire** : 0,5.

- hmax_m:

  Hauteur au-delà de laquelle les retours sont ramenés dans la dernière
  classe, en m. **Provisoire** : 60.

- classes:

  Classes de points gardées. **Provisoire** : 1 à 5 (sol compris : un
  pixel nu reste un pixel).

## Value

data.frame : `cellule`, `classe` (indice de la classe de hauteur, 0 pour
`[0, pas_m[`), `n`.
