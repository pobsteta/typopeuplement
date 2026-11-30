# Écart-type de prédiction de la hauteur (Fortin et al., 2019, éq. 3)

`sqrt(sigma2_residu + sigma2_placette * ln(D+1)^2)`, en m.

## Usage

``` r
sigma_hauteur_hd(D, essence, coef = coefficients_hd())
```

## Arguments

- D:

  Diamètre à 1,30 m, en cm (7,5 à 150 : domaine des données).

- essence:

  Nom latin d'une essence de
  [`coefficients_hd()`](https://pobsteta.github.io/typopeuplement/reference/coefficients_hd.md).

- coef:

  Coefficients
  ([`coefficients_hd()`](https://pobsteta.github.io/typopeuplement/reference/coefficients_hd.md)).

## Value

Écart-type, en m.
