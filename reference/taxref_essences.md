# Extrait de TAXREF des essences

Les lignes de TAXREF v18 (MNHN/PatriNat) utiles aux tables de
[`table_essences()`](https://pobsteta.github.io/typopeuplement/reference/table_essences.md)
: colonnes `CD_NOM`, `CD_REF`, `LB_NOM`, `RANG`, `ORDRE` (l'ordre donne
le groupe : conifères = Pinales, Cupressales, Araucariales).

## Usage

``` r
taxref_essences(version = VERSION_TAXREF)
```

## Arguments

- version:

  Version de TAXREF ; seule la v18 a des tables.

## Value

data.frame (texte).
