# Validation croisée spatiale par blocs d'une forêt aléatoire, avec modèle nul

Pour chaque bloc, apprend une forêt aléatoire de régression (ranger) par
cible sur les autres blocs et prédit le bloc ; le **modèle nul** prédit
la moyenne de la cible sur les autres blocs.

## Usage

``` r
validation_croisee_blocs(
  donnees,
  predicteurs,
  cibles,
  blocs,
  nombre_arbres = 300,
  feuille_min = 5,
  graine = 0
)
```

## Arguments

- donnees:

  data.frame des placettes.

- predicteurs, cibles:

  Noms de colonnes.

- blocs:

  Bloc de chaque ligne
  ([`blocs_spatiaux()`](https://pobsteta.github.io/typopeuplement/reference/blocs_spatiaux.md)).

- nombre_arbres, feuille_min, graine:

  Paramètres des forêts. **Provisoires** : 300, 5, 0.

## Value

Liste : `predit`, `nul` (data.frame des prédictions hors bloc, une
colonne par cible).
