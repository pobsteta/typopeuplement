# Erreurs d'une prédiction continue : RMSE, biais, R²

Erreurs d'une prédiction continue : RMSE, biais, R²

## Usage

``` r
erreurs_continues(observe, predit)
```

## Arguments

- observe, predit:

  Vecteurs ; les paires avec un `NA` sont écartées.

## Value

Vecteur nommé : `n`, `rmse`, `biais` (moyenne de prédit − observé), `r2`
(1 − SCE / SCT, par rapport à la moyenne des observés : négatif si pire
que la moyenne).
