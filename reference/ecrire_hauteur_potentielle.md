# Écrire la couche de hauteur potentielle (prototype)

Écrit `hauteur_potentielle.tif` (couches `h_pot`, `h_pot_sd`,
`rapport_h`, `hp_incertaine`, titre « hauteur potentielle, prototype ADR
0009, non validée ») et `hauteur_potentielle.csv` (résumé : RMSE de la
validation croisée par blocs, quantiles de `h_pot`, part de pixels
incertains).

## Usage

``` r
ecrire_hauteur_potentielle(resultat, dossier)
```

## Arguments

- resultat:

  `typo_resultat` d'une chaîne avec `milieu`.

- dossier:

  Dossier des livrables.

## Value

Le résumé, invisible.
