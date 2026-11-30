# Variables de la chaîne : structure IFN, masque forêt de la BD Forêt

Assemble les pixels de
[`structure_ifn_pixels()`](https://pobsteta.github.io/typopeuplement/reference/structure_ifn_pixels.md)
au format de
[`variables_sans_onf()`](https://pobsteta.github.io/typopeuplement/reference/variables_sans_onf.md)
: `h_dom` porte `h_ref`, `couvert` porte `couvert_absolu`, plus
`sous_etage_rel`. Quatre drapeaux, chacun sa couche de confiance, et
aucun ne passe par `non_precomptable` :

- `hors_foret` : le centre du pixel n'est pas dans une forêt de la BD
  Forêt V2
  ([`classer_bdforet()`](https://pobsteta.github.io/typopeuplement/reference/classer_bdforet.md))
  ; pas de type ;

- `sans_lidar` : aucune surface du pixel n'est couverte par les dalles
  LiDAR HD (`dalles`) ; pas de type, et ce n'est **pas** un couvert de 0
  ;

- `sans_structure` : en forêt, couvert absolu sous le seuil de la forêt
  ouverte (10 %, IFN p. 10 et 28 : terrain momentanément déboisé ou
  couvert \< 10 %) ; pas de type ;

- `couverture_partielle` : moins de la moitié du pixel est vue par le
  LiDAR ; le couvert est rapporté à la part vue ;

- `peupleraie` : le pixel est dans une peupleraie de la BD Forêt V2
  (poste `FP`) ; il est en forêt, composition feuillus, et typé comme
  les autres ;

- `pres_du_seuil` (pixels de forêt typables seulement) : couvert absolu
  à moins de `marge_seuil` d'un seuil de la clé (10 %, 40 %), ou couvert
  relatif du sous-étage à moins de `marge_seuil` de 25 %. Ce n'est pas
  une marge de la clé (sa souplesse est nulle, `entre_deux` ne se lève
  jamais) : elle signale les pixels dont le type tient à un point de
  pourcentage près.

## Usage

``` r
variables_structure_ifn(
  structure,
  gabarit,
  bdforet,
  aoi = NULL,
  dalles = NULL,
  conf = NULL,
  marge_seuil = 0.02,
  part_lidar = NULL,
  declarations = character(0)
)
```

## Arguments

- structure:

  data.frame de
  [`structure_ifn_pixels()`](https://pobsteta.github.io/typopeuplement/reference/structure_ifn_pixels.md).

- gabarit:

  Grille
  ([`grille_aoi()`](https://pobsteta.github.io/typopeuplement/reference/grille_aoi.md)).

- bdforet:

  `sf` de
  [`lire_bdforet()`](https://pobsteta.github.io/typopeuplement/reference/lire_bdforet.md).

- aoi:

  `NULL` ou `sf` : seuls les pixels dont le centre tombe dedans sont
  gardés, et un pixel de l'AOI sans cellule de 2 m ou plus, mais couvert
  par `dalles`, vaut couvert 0.

- dalles:

  `sf` des dalles LiDAR HD
  ([`dalles_lidar_hd()`](https://pobsteta.github.io/typopeuplement/reference/dalles_lidar_hd.md))
  : leur emprise dit où le nuage existe. `NULL` : tout pixel absent de
  `structure` est `sans_lidar` (voie prudente).

- conf:

  Configuration effective
  ([`lire_configuration()`](https://pobsteta.github.io/typopeuplement/reference/lire_configuration.md)
  de `generique-ifn.json`) ; `NULL` : les seuils du fichier du paquet,
  SER `C20`.

- marge_seuil:

  Largeur de la marque `pres_du_seuil`. **Provisoire** : 0,02 (deux
  points).

- part_lidar:

  Part de chaque pixel vue par le LiDAR
  ([`structure_ifn_pixels()`](https://pobsteta.github.io/typopeuplement/reference/structure_ifn_pixels.md))
  : sous 0,5, le pixel porte `couverture_partielle`.

- declarations:

  Phrases ajoutées à la fiche.

## Value

data.frame comme
[`variables_sans_onf()`](https://pobsteta.github.io/typopeuplement/reference/variables_sans_onf.md),
plus `couvert_absolu`, `sous_etage_rel`, `composition`,
`composition_code` (1 feuillu, 2 conifère, 3 mixte, 0 non classée),
`tfv_g11`, `essence` (libellé), `code_tfv` (code du poste de la BD Forêt
V2), `hors_foret`, `sans_lidar`, `sans_structure`, `pres_du_seuil`,
`couverture_partielle`, `peupleraie`.

## Details

La composition est rendue dans la colonne `composition`. Les
`declarations` (licences, parts de SER...) vont dans la fiche.
