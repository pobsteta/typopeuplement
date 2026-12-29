# Écrire la couche de classe de diamètre indicative

Écrit dans `dossier` : `classe_diametre.tif` (couches `classe`, 0 non
classé, 1 PB, 2 BM, 3 GB, et `appartenance_classe`, l'incertitude, non
calibrée), `correspondance_classe_diametre.csv`,
`surface_classe_diametre.csv` (pixels et hectares par classe). Le titre
« indicatif, non validé » est dans les métadonnées. Ne touche ni
`type_peuplement.tif` ni `confiance.tif`.

## Usage

``` r
ecrire_classe_diametre(
  cd,
  resultat,
  dossier,
  titre = "classe de diamètre estimée de l'arbre dominant, indicative, non validée"
)
```

## Arguments

- cd:

  data.frame de
  [`classe_diametre_indicative()`](https://pobsteta.github.io/typopeuplement/reference/classe_diametre_indicative.md)
  (une ligne par ligne de `carte`).

- resultat:

  `typo_resultat`
  ([`executer_chaine_fournie()`](https://pobsteta.github.io/typopeuplement/reference/executer_chaine_fournie.md)).

- dossier:

  Dossier des livrables.

- titre:

  Titre porté par les métadonnées et la légende.

## Value

Table des surfaces, invisible.
