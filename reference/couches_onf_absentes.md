# Couches de l'ONF absentes, et ce qui les remplace

Couches de l'ONF absentes, et ce qui les remplace

## Usage

``` r
couches_onf_absentes(couches = couches_onf())
```

## Arguments

- couches:

  Table de branchement
  ([`couches_onf()`](https://pobsteta.github.io/typopeuplement/reference/couches_onf.md)).

## Value

data.frame : `fichier`, `variable`, `remplacement` (texte ; `NA` : rien
ne la remplace, la variable est absente de la chaîne).
