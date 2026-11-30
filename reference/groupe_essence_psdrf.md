# Groupe d'essences (feuillus ou résineux) d'un nom latin

Classement botanique par le genre (premier mot du nom latin) : conifères
(gymnospermes) en `"resineux"`, le reste en `"feuillus"`. L'if (*Taxus*)
et le genévrier (*Juniperus*) sont des conifères. Depuis la mission 021,
[`lire_psdrf()`](https://pobsteta.github.io/typopeuplement/reference/lire_psdrf.md)
ne s'en sert plus (le groupe vient de la table de correspondance TAXREF,
[`table_essences()`](https://pobsteta.github.io/typopeuplement/reference/table_essences.md))
: elle sert de contrôle à la construction de la table.

## Usage

``` r
groupe_essence_psdrf(nom_latin)
```

## Arguments

- nom_latin:

  Noms latins (« Quercus petraea », « Pinus nigra »...).

## Value

`"feuillus"` ou `"resineux"` ; `NA` pour un nom absent.
