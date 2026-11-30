# Surface terrière par placette, par classe de diamètre et par groupe d'essences

Somme, par placette, la surface terrière à l'hectare de chaque tige
vivante (`Nha · π D1² / 40 000`, le poids publié porte le plan cercle de
10 m et angle fixe,
[`verifier_poids_psdrf()`](https://pobsteta.github.io/typopeuplement/reference/verifier_poids_psdrf.md))
par classe de diamètre de `largeur_cm` et par groupe (feuillus,
résineux) ; rend aussi la part de taillis (surface terrière des tiges
notées rejet, `Coppice = "t"`, sur la surface terrière totale). Le
diamètre de classe est `Diam1` (seul relevé sous 30 cm, notice § 4.4).

## Usage

``` r
surface_terriere_psdrf(
  arbres,
  placettes = NULL,
  largeur_cm = 5,
  dmin_cm = 7.5,
  classe_max_cm = 80
)
```

## Arguments

- arbres:

  data.frame des tiges : `NumSite`, `NumPlot`, `Diam1`, `Nha`, `groupe`,
  `Coppice`.

- placettes:

  Clés des placettes à rendre (data.frame `NumSite`, `NumPlot`) ; une
  placette sans tige rend des zéros. `NULL` : les placettes des tiges.

- largeur_cm:

  Largeur des classes. **Source** : 5 cm (ADR 0007).

- dmin_cm:

  Diamètre de précomptage. **Source** : 7,5 cm (notice PSDRF, § 4.4).

- classe_max_cm:

  Centre de la dernière classe (ouverte). **Provisoire** : 80.

## Value

data.frame, une ligne par placette : `NumSite`, `NumPlot`,
`g_feu_<centre>`, `g_res_<centre>` (m²/ha), `g_total`, `g_feuillus`,
`g_resineux`, `g_taillis`, `part_taillis` (`NA` si `g_total` est nul),
`n_tiges`. Les tiges sans groupe (essence indéterminée) sont écartées et
comptées dans les attributs `n_sans_groupe` et `g_sans_groupe` (somme
des m²/ha).

## Details

Classes : centrées sur `dmin + largeur/2`, `dmin + 3·largeur/2`... (10,
15, 20... pour 7,5 et 5 cm) ; la dernière, `classe_max_cm`, prend tous
les diamètres au-dessus.
