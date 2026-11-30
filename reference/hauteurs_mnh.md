# Comptes de hauteurs d'un MNH

Alternative à
[`hauteurs_dalle()`](https://pobsteta.github.io/typopeuplement/reference/hauteurs_dalle.md)
quand on part du modèle numérique de hauteur de canopée (MNH) de l'IGN,
produit de son LiDAR HD, plutôt que du nuage : chaque cellule du MNH
compte comme un retour, à sa hauteur, dans le pixel de `gabarit` qui
contient son centre. Les cellules vides ou négatives sont ignorées ou
ramenées à 0. Le résultat a la forme de
[`comptes_hauteurs()`](https://pobsteta.github.io/typopeuplement/reference/comptes_hauteurs.md),
donc
[`metriques_hauteur()`](https://pobsteta.github.io/typopeuplement/reference/metriques_hauteur.md)
s'applique.

## Usage

``` r
hauteurs_mnh(fichier, gabarit, pas_m = 0.5, hmax_m = 60)
```

## Arguments

- fichier:

  Chemin d'un MNH (GeoTIFF).

- gabarit:

  Grille des pixels
  ([`grille_aoi()`](https://pobsteta.github.io/typopeuplement/reference/grille_aoi.md)).

- pas_m:

  Largeur d'une classe de hauteur, en m. **Provisoire** : 0,5.

- hmax_m:

  Hauteur au-delà de laquelle les retours sont ramenés dans la dernière
  classe, en m. **Provisoire** : 60.

## Value

data.frame de
[`comptes_hauteurs()`](https://pobsteta.github.io/typopeuplement/reference/comptes_hauteurs.md).

## Details

**Ce n'est pas la même mesure que
[`hauteurs_dalle()`](https://pobsteta.github.io/typopeuplement/reference/hauteurs_dalle.md)**
: le MNH est une surface (hauteur du sommet), pas des premiers retours ;
le couvert qui en sort est la part de la surface à `seuil_couvert_m` ou
plus. Le rapport le dit.
