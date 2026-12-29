# Ajouter le contrat `station-gradients-v1` à un livrable

Écrit `station-gradients.json` à côté de `variables.tif`, au schéma
`station-gradients-v1` de nemeton. Aucun recalcul : le raster est
seulement lu, ce qui vaut aussi pour un livrable déjà calculé. La
grille, l'emprise et les bandes viennent du raster ; le reste est donné
par l'appelant. **Rien n'est deviné** : un champ obligatoire absent ou
mal formé arrête la fonction, qui le nomme, et aucun fichier n'est
écrit.

## Usage

``` r
ajouter_contrat_station(
  dossier,
  ser = NULL,
  masque = NULL,
  part_extrapolee = NULL,
  version = NULL,
  commit = NULL,
  date_calcul = NULL
)
```

## Arguments

- dossier:

  Dossier du livrable (décompressé), qui contient `variables.tif`.

- ser:

  Code de la sylvoécorégion (un seul, par exemple `"C20"`).

- masque:

  Chemin du fichier masque utilisé au calcul ; son empreinte SHA-256 est
  calculée ici.

- part_extrapolee:

  Part des cellules extrapolées, de 0 à 1, mesurée par l'appelant.

- version, commit:

  Version et commit (7 à 40 caractères hexadécimaux) de typopeuplement
  **qui a calculé** le raster.

- date_calcul:

  Date du calcul, UTC, `"AAAA-MM-JJTHH:MM:SSZ"`.

## Value

Le chemin du contrat, invisible.

## Details

Aucune clé de types n'est validée : `accord_cle` vaut `null`, avec sa
raison, et le statut est `non_valide`. Toutes les bandes portent
`avant_traitement: "non"`.

L'empreinte du masque demande R 4.5.0 ou plus récent
([`tools::sha256sum()`](https://rdrr.io/r/tools/sha256sum.html)).
