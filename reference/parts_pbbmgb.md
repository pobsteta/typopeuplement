# Parts de petits, moyens et gros bois en surface terrière

Additionne les classes de diamètre (colonnes `g_feu_<centre>` et
`g_res_<centre>`) en catégories, aux bornes du référentiel (ADR 0007 :
un paramètre du référentiel, lu dans le JSON), et rend leurs parts dans
le capital (diamètres d'au moins `pb_min`). Les bornes doivent tomber
sur des limites de classes ; sinon, erreur.

## Usage

``` r
parts_pbbmgb(g, bornes, largeur_cm = 5, dmin_cm = 7.5)
```

## Arguments

- g:

  data.frame avec les colonnes de classes ; les valeurs négatives sont
  ramenées à 0.

- bornes:

  Liste `feuillus` et `resineux`, chacune `pb_min`, `bm_min`, `gb_min`
  (cm).

- largeur_cm, dmin_cm:

  Classes (voir
  [`surface_terriere_psdrf()`](https://pobsteta.github.io/typopeuplement/reference/surface_terriere_psdrf.md)).

## Value

data.frame : `g_pb`, `g_bm`, `g_gb`, `g_capital` (m²/ha), `part_pb`,
`part_bm`, `part_gb` (`NA` si le capital est nul).
