# Structure verticale à la manière de l'IFN, par pixel

Calcule, pour chaque pixel de `gabarit` qui porte des cellules
([`cellules_dalle_lidar()`](https://pobsteta.github.io/typopeuplement/reference/cellules_dalle_lidar.md))
:

- `h_ref` : hauteur de référence, moyenne des `n_arbres` plus hautes
  cellules de 1 m, en écartant celles de moins de 2/3 de la plus haute
  (IFN, p. 28 : « moyenne des 10 plus hauts arbres en excluant les
  arbres de hauteur inférieure aux 2/3 de l'arbre le plus haut ») ;
  **approchée** : une cellule de 1 m n'est pas un arbre ;

- `couvert_absolu` : part de la surface vue du pixel dont la hauteur
  maximale atteint `bas_m` (0 à 1 ; **approchée** : la surface vue du
  dessus, arbustes compris) ;

- `couvert_haute` : part de la surface dont le sommet vu du dessus
  dépasse les 2/3 de `h_ref` (strate haute) ; `couvert_basse` : part
  dont le sommet est entre `bas_m` et les 2/3 de `h_ref` (strate basse,
  sous-étage). Les deux sont du couvert **libre** (IFN, p. 32 :
  houppiers qui accèdent à la lumière) : un sous-étage caché sous un
  houppier plus haut n'est pas compté, et les branches basses d'un grand
  arbre ne le sont pas non plus ;

- `sous_etage_rel` : `couvert_basse / (couvert_haute + couvert_basse)`,
  couvert relatif du sous-étage (IFN, p. 28 : seuil de 25 %).

## Usage

``` r
structure_ifn_pixels(
  cellules,
  gabarit,
  n_arbres = 10L,
  ratio = 2/3,
  bas_m = 2,
  part_lidar = NULL
)
```

## Arguments

- cellules:

  data.frame de
  [`cellules_dalle_lidar()`](https://pobsteta.github.io/typopeuplement/reference/cellules_dalle_lidar.md)
  (plusieurs dalles liées par `rbind`).

- gabarit:

  Grille des pixels
  ([`grille_aoi()`](https://pobsteta.github.io/typopeuplement/reference/grille_aoi.md)).

- n_arbres:

  Nombre de plus hauts « arbres ». **Source** : 10 (IFN, p. 28).

- ratio:

  Rapport des hauteurs : strate haute et exclusion des bas. **Source** :
  2/3 (IFN, p. 28).

- bas_m:

  Début de la strate basse, en m. **Source** : 2 (IFN, p. 28).

- part_lidar:

  Vecteur nommé (noms : numéros de pixel) de la part de chaque pixel
  couverte par le LiDAR (0 à 1) ; `NULL` : 1 partout. Un pixel absent du
  vecteur compte 1.

## Value

data.frame, une ligne par pixel touché : `cellule`, `h_ref`,
`couvert_absolu`, `couvert_haute`, `couvert_basse`, `sous_etage_rel`.

## Details

Une cellule vue par deux dalles est gardée une fois, à la plus grande
hauteur et avec l'union de ses classes occupées. Les couverts sont
rapportés au nombre de cellules de 1 m réellement vues dans le pixel
(`part_lidar`).
