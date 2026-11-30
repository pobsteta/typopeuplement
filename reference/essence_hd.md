# Essence du modèle pour un pixel

Passe par des **codes**, jamais par un libellé (mission 021) : poste
`CODE_TFV` de la BD Forêt V2 → `cd_ref` TAXREF v18 → essence de Fortin
et al. (2019) de même `cd_ref`. Pour chaque pixel :

1.  le `cd_ref` de substitution du code s'il y en a un
    (`essences_substitution`, par code ; hypothèse, pas une mesure),
    sinon le `cd_ref` du code dans la table de la BD Forêt
    ([`table_essences()`](https://pobsteta.github.io/typopeuplement/reference/table_essences.md))
    ;

2.  l'essence de la relation qui a ce `cd_ref`, si ses covariables sont
    dans la configuration (`covariables.par_essence`) ;

3.  à défaut, l'essence par défaut de la composition
    (`essence_par_composition`, un `cd_ref`).

## Usage

``` r
essence_hd(
  code_tfv,
  composition,
  conf,
  bdforet = table_essences("bdforet_v2"),
  fortin = table_essences("fortin2019")
)
```

## Arguments

- code_tfv:

  Code `CODE_TFV` de la BD Forêt V2 (un par pixel).

- composition:

  `"feuillu"`, `"conifere"`, `"mixte"` ou `NA`.

- conf:

  Bloc `diametre_indicatif` de la configuration.

- bdforet:

  Table de correspondance de la BD Forêt
  ([`table_essences()`](https://pobsteta.github.io/typopeuplement/reference/table_essences.md)
  `"bdforet_v2"`).

- fortin:

  Table de correspondance des essences de la relation
  ([`table_essences()`](https://pobsteta.github.io/typopeuplement/reference/table_essences.md)
  `"fortin2019"`).

## Value

Vecteur de noms latins de la relation (ceux de
[`coefficients_hd()`](https://pobsteta.github.io/typopeuplement/reference/coefficients_hd.md)).
Attributs `inconnus` (table des codes absents de la table de la BD
Forêt) et `sans_essence_modele` (codes connus sans essence du modèle
utilisable), avec leurs effectifs.

## Details

Rien n'est remplacé en silence : un code absent de la table de la BD
Forêt, ou un code connu sans essence du modèle utilisable, produit un
avertissement qui le nomme avec ses effectifs. Un code vide (`NA`) prend
l'essence par défaut de la composition, sans avertissement.
