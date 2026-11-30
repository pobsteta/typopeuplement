# Diamètre d'un arbre de hauteur H : inversion de la relation de Fortin et al. (2019)

Bissection sur le diamètre entre `dmin` et `dmax` (la courbe est
croissante sur ce domaine). Une hauteur sous celle de `dmin` rend `dmin`
avec `hors_domaine = "bas"` ; une hauteur au-dessus de celle de `dmax`
rend `dmax` avec `"haut"`. L'inversion est mal conditionnée en haut de
courbe : quelques mètres de hauteur valent 10 à 20 cm de diamètre
au-delà de 25 m.

## Usage

``` r
diametre_hd(
  H,
  essence,
  covariables,
  coef = coefficients_hd(),
  dmin = 7.5,
  dmax = 150
)
```

## Arguments

- H:

  Hauteurs, en m.

- essence:

  Nom latin d'une essence de
  [`coefficients_hd()`](https://pobsteta.github.io/typopeuplement/reference/coefficients_hd.md).

- covariables:

  Liste : `G_autres` (m²/ha), `pente` (%), `indice_social`, `coupe` (0
  ou 1), `temperature` (°C, mars à septembre), `precipitations` (mm,
  mars à septembre).

- coef:

  Coefficients
  ([`coefficients_hd()`](https://pobsteta.github.io/typopeuplement/reference/coefficients_hd.md)).

- dmin, dmax:

  Bornes du domaine, en cm. **Source** : 7,5 (diamètre minimal mesuré)
  et 150 (Fortin et al., tableau 1 : 149,6 cm pour *Quercus petraea*).

## Value

data.frame : `d` (cm), `hors_domaine` (`NA`, `"bas"` ou `"haut"`).
Erreur si la courbe n'est pas croissante.
