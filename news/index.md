# Changelog

## typopeuplement 2026.12.8.9000

### Ruptures

- Les cartes de types s’appellent `type_peuplement.tif` (clé de la SER)
  et `type_peuplement_srgs.tif` (SRGS) au lieu de `types.tif` et
  `types_srgs.tif`. L’ancien nom n’est plus lu.

### Nouveautés

- [`ajouter_contrat_station()`](https://pobsteta.github.io/typopeuplement/reference/ajouter_contrat_station.md)
  écrit le contrat `station-gradients.json` à côté de `variables.tif`, y
  compris pour un livrable déjà calculé.

### Versions

- Mêmes règles que nemeton : une release part seulement d’une version
  stable de `DESCRIPTION` ; entre deux versions, `AAAA.MM.N.9000`.
