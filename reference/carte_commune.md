# Carte du type de peuplement d'une commune, de bout en bout

Refait la carte d'une commune depuis son code INSEE : contour Admin
Express
([`aoi_commune()`](https://pobsteta.github.io/typopeuplement/reference/aoi_commune.md)),
SER déduite, dalles LiDAR HD
([`dalles_lidar_hd()`](https://pobsteta.github.io/typopeuplement/reference/dalles_lidar_hd.md)),
nuage de points lu par lidR
([`cellules_dalle_lidar()`](https://pobsteta.github.io/typopeuplement/reference/cellules_dalle_lidar.md)),
structure IFN par pixel
([`structure_ifn_pixels()`](https://pobsteta.github.io/typopeuplement/reference/structure_ifn_pixels.md)),
BD Forêt V2
([`lire_bdforet()`](https://pobsteta.github.io/typopeuplement/reference/lire_bdforet.md)),
clé générique nationale (`generique-ifn.json`, **non calibrée**),
livrables
([`ecrire_livrables()`](https://pobsteta.github.io/typopeuplement/reference/ecrire_livrables.md))
et rapport Quarto. Les téléchargements vont dans `<sortie>/donnees`
(hors dépôt, plusieurs Go) ; les cellules de chaque dalle y sont
gardées, une reprise ne les recalcule pas.

## Usage

``` r
carte_commune(
  code_insee,
  sortie,
  tampon_m = 0,
  configuration = NULL,
  rapport = TRUE,
  max_dalles = NULL,
  lire = lire_wfs_sf,
  bas_m = 2,
  classes_lidar = c(2L, 3L, 4L, 5L),
  marge_seuil = 0.02,
  telecharger = function(d, dossier, champ) telecharger_mnh_lidar_hd(d, dossier, champ =
    champ),
  lire_cellules = cellules_dalle_lidar,
  milieu = TRUE
)
```

## Arguments

- code_insee:

  Code INSEE de la commune (chaîne de cinq caractères).

- sortie:

  Dossier de sortie : `livrables/`, `rapport/`, `donnees/`.

- tampon_m:

  Tampon autour de la commune, en m. **Provisoire** : 0.

- configuration:

  Fichier de la clé ; par défaut celui du paquet.

- rapport:

  `TRUE` : rend le rapport Quarto (il faut quarto).

- max_dalles:

  `NULL` ou nombre de dalles gardées, pour un essai (les autres pixels
  sont alors `sans_lidar`).

- lire:

  Voir
  [`contour_commune()`](https://pobsteta.github.io/typopeuplement/reference/contour_commune.md).

- bas_m, classes_lidar:

  Début de la strate basse et classes de points gardées
  ([`cellules_dalle_lidar()`](https://pobsteta.github.io/typopeuplement/reference/cellules_dalle_lidar.md))
  ; ils indexent le cache des cellules.

- marge_seuil:

  Marge de `pres_du_seuil`
  ([`variables_structure_ifn()`](https://pobsteta.github.io/typopeuplement/reference/variables_structure_ifn.md)).

- telecharger, lire_cellules:

  Fonctions injectables (essais sans réseau ni nuage) :
  `function(dalle, dossier, champ)` rend le chemin du fichier ;
  `function(npl, mnt, bas_m, classes)` rend les cellules.

- milieu:

  `TRUE` (défaut) : relief de la commune
  ([`mnt_lidar_hd()`](https://pobsteta.github.io/typopeuplement/reference/mnt_lidar_hd.md),
  [`calculer_relief()`](https://pobsteta.github.io/typopeuplement/reference/calculer_relief.md),
  [`milieu_pixels()`](https://pobsteta.github.io/typopeuplement/reference/milieu_pixels.md))
  donné à la chaîne, qui renseigne la hauteur potentielle `h_pot`
  (attribut, prototype ADR 0009, non validé ; ne change pas le type).
  `FALSE` : `h_pot` vide, `hp_incertaine` partout.

## Value

Liste : `aoi`, `resultat`, `livrables`, `rapport` (chemin ou `NULL`),
`surfaces` (data.frame : `categorie`, `libelle`, `pixels`, `ha`),
`surfaces_classes` et `classes_diametre` (classe de diamètre indicative,
[`classe_diametre_indicative()`](https://pobsteta.github.io/typopeuplement/reference/classe_diametre_indicative.md)),
`temps` (secondes).
