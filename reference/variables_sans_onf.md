# Variables de la chaîne sans les rasters de l'ONF

Met en forme, comme
[`lire_parametres_lidar()`](https://pobsteta.github.io/typopeuplement/reference/lire_parametres_lidar.md),
les pixels de l'AOI avec `h_dom` et `couvert` tirés du LiDAR HD
([`metriques_hauteur()`](https://pobsteta.github.io/typopeuplement/reference/metriques_hauteur.md)),
sans aucune couche de l'ONF. Les variables de l'ONF (`G`,
`part_resineux`, `part_gb`, `famille`, `typo_etage`, `N`) n'existent pas
: la chaîne les neutralise. Les pixels de l'AOI sans mesure (sous le
minimum de retours) sont écartés. **Pas de masque forestier** ici : tout
pixel mesuré est gardé, forêt ou non (la BD Forêt n'est pas branchée).

## Usage

``` r
variables_sans_onf(metriques, gabarit, aoi = NULL, couches = couches_onf())
```

## Arguments

- metriques:

  data.frame de
  [`metriques_hauteur()`](https://pobsteta.github.io/typopeuplement/reference/metriques_hauteur.md)
  (`cellule`, `h_dom`, `couvert`).

- gabarit:

  Grille des pixels
  ([`grille_aoi()`](https://pobsteta.github.io/typopeuplement/reference/grille_aoi.md)).

- aoi:

  `NULL` ou `sf` : seuls les pixels dont le centre tombe dedans sont
  gardés.

- couches:

  Table de branchement des couches de l'ONF qui n'ont pas été trouvées.

## Value

data.frame comme
[`lire_parametres_lidar()`](https://pobsteta.github.io/typopeuplement/reference/lire_parametres_lidar.md)
(`i`, `j`, `x`, `y`, `h_dom`, `couvert`, `non_precomptable`,
`part_pb_absente`), avec les attributs `gabarit`, `couches` (table vide
: aucun jeu de producteur) et `couches_absentes`
([`couches_onf_absentes()`](https://pobsteta.github.io/typopeuplement/reference/couches_onf_absentes.md)).
