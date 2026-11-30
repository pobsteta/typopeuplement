# Blocs spatiaux pour la validation croisée

Range chaque groupe de placettes (un site, par exemple) dans la maille
carrée de `cote_m` qui contient son centroïde : toutes les placettes
d'un groupe tombent dans le même bloc, de sorte qu'aucun pli ne mêle des
placettes voisines d'un même site (ADR 0006, arbitrage C11).

## Usage

``` r
blocs_spatiaux(x, y, groupe = NULL, cote_m = 20000)
```

## Arguments

- x, y:

  Coordonnées (m).

- groupe:

  Groupe de chaque placette (site) ; `NULL` : chaque placette seule.

- cote_m:

  Côté de la maille. **Provisoire** : 20 000 m.

## Value

Entiers : numéro de bloc (1, 2, ...).
