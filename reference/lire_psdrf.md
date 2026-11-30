# Lire le jeu PSDRF (premier cycle)

Lit `Trees.csv` (arbres vivants précomptables), `Plots.csv` et
`SpeciesCode.csv` de l'archive publique `PSDRF_C1_2023` (Zenodo
doi:10.5281/zenodo.11064978, CC BY 4.0), et ajoute à chaque arbre son
`cd_ref` TAXREF, son nom latin de référence et son groupe, **par le code
d'essence** (`Species`) et la table de correspondance du paquet
([`table_essences()`](https://pobsteta.github.io/typopeuplement/reference/table_essences.md)
`"psdrf"`, mission 021), jamais par un libellé. Les codes sans nom latin
(`F.D`, `R.D`, `FRU`, `SAP`), absents de la table du jeu (`CORM`, `Het`)
ou en double (`COR`) ont un groupe **provisoire** et pas de `cd_ref` ;
`IND` (indéterminé) n'a pas de groupe. Un code de `Trees.csv` absent de
la table de correspondance produit un avertissement qui le nomme, avec
ses effectifs, et reste sans groupe. La table des essences du jeu, en
ISO-8859-1, est lue en octets, indépendamment de la locale ; une lecture
incomplète arrête la fonction.

## Usage

``` r
lire_psdrf(dossier, correspondance = table_essences("psdrf"))
```

## Arguments

- dossier:

  Dossier qui contient les fichiers extraits de l'archive.

- correspondance:

  Table de correspondance
  ([`table_essences()`](https://pobsteta.github.io/typopeuplement/reference/table_essences.md)
  `"psdrf"`).

## Value

Liste : `arbres` (plus `cd_ref`, `nom_latin`, `groupe`), `placettes`,
`essences`.
