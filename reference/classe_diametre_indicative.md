# Classe de diamètre indicative de l'arbre dominant, par pixel

Inverse la relation de Fortin et al. (2019) à partir de `h_dom` (hauteur
de référence LiDAR du pixel,
[`structure_ifn_pixels()`](https://pobsteta.github.io/typopeuplement/reference/structure_ifn_pixels.md))
avec l'essence de substitution de la BD Forêt, les covariables
documentées du JSON et le climat du point le plus proche du centre de
l'AOI. Rend, par pixel : le diamètre estimé, sa classe (0 non classé, 1
PB, 2 BM, 3 GB) et l'**appartenance à la classe** (arbitrage C12 : pas
une probabilité tant qu'elle n'est pas calibrée) compte tenu de
l'écart-type de prédiction de la hauteur :
`P(h(D) ∈ [h(borne basse), h(borne haute)[)` avec `H ~ N(h_dom, sigma)`,
`sigma` de
[`sigma_hauteur_hd()`](https://pobsteta.github.io/typopeuplement/reference/sigma_hauteur_hd.md)
au diamètre estimé. Elle plafonne pour une classe étroite : PB couvre
environ 4,6 m de hauteur pour un écart-type d'environ 3,6 m, son maximum
est d'environ 0,58 ; une valeur faible ne dit « près d'une borne » que
pour les classes larges (non classé, BM, GB).

## Usage

``` r
classe_diametre_indicative(v, conf, climat = NULL, coef = coefficients_hd())
```

## Arguments

- v:

  data.frame de
  [`variables_structure_ifn()`](https://pobsteta.github.io/typopeuplement/reference/variables_structure_ifn.md)
  (colonnes `x`, `y`, `h_dom`, `composition`, `code_tfv`, `hors_foret`,
  `sans_lidar`, `sans_structure`).

- conf:

  Configuration effective
  ([`lire_configuration()`](https://pobsteta.github.io/typopeuplement/reference/lire_configuration.md)
  de `generique-ifn.json`).

- climat:

  Liste de
  [`climat_hd()`](https://pobsteta.github.io/typopeuplement/reference/climat_hd.md)
  ; `NULL` : lue au point le plus proche du centre de `v`.

- coef:

  Coefficients
  ([`coefficients_hd()`](https://pobsteta.github.io/typopeuplement/reference/coefficients_hd.md)).

## Value

data.frame, une ligne par ligne de `v` : `essence_hd`, `d_est`,
`classe`, `appartenance_classe`, `hors_domaine`. Attributs `climat`,
`declarations` (les hypothèses, pour la fiche), `n_peupleraie` (pixels
de peupleraie exclus), `inconnus` et `sans_essence_modele` (codes et
effectifs, voir
[`essence_hd()`](https://pobsteta.github.io/typopeuplement/reference/essence_hd.md)).

## Details

**Indicatif, non validé.** C'est la classe de l'arbre dominant, pas la
répartition PB/BM/GB du peuplement : les petits bois sous couvert
restent invisibles. La limite BM/GB est très incertaine. Ne change pas
le type de peuplement.
