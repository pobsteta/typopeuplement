# Pixels que la clé dure range en TNU

Règle de Pascal (2026-12-06, mission 018) : un pixel que la clé range en
TNU (terrain nu, couvert \< 0,1) échappe au lissage spatial et garde son
type, quelle que soit la majorité de la fenêtre. Sa confiance est celle
de la clé dure : ses probabilités ne sont pas modifiées, aucune
probabilité n'est inventée. Les pixels hors clé ne sont pas concernés
(ils restent sans type).

## Usage

``` r
pixels_tnu(probas, hors_cle = NULL, code = "TNU")
```

## Arguments

- probas:

  data.frame de probabilités avant lissage, une colonne par type.

- hors_cle:

  Logique, un par pixel, ou `NULL`.

- code:

  Code du type de terrain nu dans la clé.

## Value

Logique, un par ligne de `probas` ; tout `FALSE` si la clé n'a pas de
type `code`.
