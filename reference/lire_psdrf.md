# Lire le jeu PSDRF (premier cycle)

Lit `Trees.csv` (arbres vivants précomptables), `Plots.csv` et
`SpeciesCode.csv` de l'archive publique `PSDRF_C1_2023` (Zenodo
doi:10.5281/zenodo.11064978, CC BY 4.0), et ajoute à chaque arbre son
nom latin et son groupe
([`groupe_essence_psdrf()`](https://pobsteta.github.io/typopeuplement/reference/groupe_essence_psdrf.md)).
Les codes sans nom latin dans la table (`F.D`, `R.D`, `FRU`, `SAP`) ou
absents de la table (`CORM`, `Het`) reçoivent le groupe lu dans leur
abréviation (**hypothèse provisoire**, non sourcée) ; `IND`
(indéterminé) reste sans groupe. `COR` est deux fois dans la table : la
première ligne (Sorbus domestica) est prise. La table des essences, en
ISO-8859-1, est lue indépendamment de la locale ; une lecture incomplète
arrête la fonction.

## Usage

``` r
lire_psdrf(dossier)
```

## Arguments

- dossier:

  Dossier qui contient les fichiers extraits de l'archive.

## Value

Liste : `arbres`, `placettes`, `essences`.
