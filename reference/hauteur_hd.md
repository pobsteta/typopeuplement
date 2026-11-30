# Hauteur d'un arbre de diamètre D (relation de Fortin et al., 2019)

Hauteur d'un arbre de diamètre D (relation de Fortin et al., 2019)

## Usage

``` r
hauteur_hd(D, essence, covariables, coef = coefficients_hd())
```

## Arguments

- D:

  Diamètre à 1,30 m, en cm (7,5 à 150 : domaine des données).

- essence:

  Nom latin d'une essence de
  [`coefficients_hd()`](https://pobsteta.github.io/typopeuplement/reference/coefficients_hd.md).

- covariables:

  Liste : `G_autres` (m²/ha), `pente` (%), `indice_social`, `coupe` (0
  ou 1), `temperature` (°C, mars à septembre), `precipitations` (mm,
  mars à septembre).

- coef:

  Coefficients
  ([`coefficients_hd()`](https://pobsteta.github.io/typopeuplement/reference/coefficients_hd.md)).

## Value

Hauteur en m (effet aléatoire de placette nul).
