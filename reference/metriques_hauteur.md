# Hauteur dominante et couvert par pixel, depuis les comptes de hauteurs

Additionne les comptes de
[`comptes_hauteurs()`](https://pobsteta.github.io/typopeuplement/reference/comptes_hauteurs.md)
(plusieurs dalles) et rend, par pixel :

- `h_dom` : hauteur du quantile `quantile` des premiers retours, en m
  (milieu de la classe où le quantile tombe) ;

- `couvert` : part des premiers retours à `seuil_couvert_m` ou plus de
  hauteur (0 à 1) ;

- `n_premiers` : nombre de premiers retours.

## Usage

``` r
metriques_hauteur(
  comptes,
  pas_m = 0.5,
  quantile = 0.95,
  seuil_couvert_m = 2,
  min_retours = 20
)
```

## Arguments

- comptes:

  data.frame de
  [`comptes_hauteurs()`](https://pobsteta.github.io/typopeuplement/reference/comptes_hauteurs.md)
  (ou plusieurs, liés par `rbind`).

- pas_m:

  Largeur d'une classe de hauteur, celle de
  [`comptes_hauteurs()`](https://pobsteta.github.io/typopeuplement/reference/comptes_hauteurs.md).

- quantile:

  Quantile de `h_dom`. **Provisoire** : 0,95.

- seuil_couvert_m:

  Hauteur à partir de laquelle un retour compte comme couvert, en m.
  **Provisoire** : 2.

- min_retours:

  Minimum de premiers retours par pixel. **Provisoire** : 20.

## Value

data.frame : `cellule`, `h_dom`, `couvert`, `n_premiers`.

## Details

Ces deux variables sont **provisoires** et **ne sont pas** celles de
l'ONF : `h_dom` n'est pas la hauteur dominante au sens de l'inventaire
(arbres les plus hauts à l'hectare, que 707 m² ne permettent pas),
`couvert` n'est pas son taux de couvert. Un pixel sous `min_retours`
premiers retours reste vide.
