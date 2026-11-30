# Filtres de qualité des placettes PSDRF (garde-fous de l'ADR 0020)

Ajoute une colonne logique par filtre et compte les placettes qui
restent après chacun, dans l'ordre : dans la zone (SER puis GRECO) ; vol
LiDAR daté ; écart entre le vol et le relevé d'au plus `ecart_max_ans` ;
MNH présent sur tous les disques ; pas de coupe suspectée.

## Usage

``` r
filtrer_placettes_psdrf(
  p,
  ser,
  ecart_max_ans,
  g_min_coupe = 10,
  couvert_min_coupe = 0.3
)
```

## Arguments

- p:

  data.frame des placettes : `ser`, `annee_releve`, `lidar_debut`,
  `g_total`, `couvert_5_centre` (couvert ≥ 5 m du seul disque centré),
  `mnh_ok`.

- ser:

  Code de la SER (« C20 »).

- ecart_max_ans:

  Écart maximal vol − relevé, en années. **Provisoire** (ADR 0010 : «
  fixé au pilote »).

- g_min_coupe, couvert_min_coupe:

  Critère de coupe. **Provisoires** : 10 m²/ha et 0,3.

## Value

Liste : `placettes` (avec les colonnes `f_*` et `garde_ser`,
`garde_greco`) et `comptes` (data.frame : filtre, effectif en SER,
effectif en GRECO).

## Details

**Coupe suspectée** (relevé sans hauteur d'arbre : critère sur le
couvert) : la placette porte au moins `g_min_coupe` m²/ha au relevé,
mais moins de `couvert_min_coupe` de la surface du disque centré dépasse
5 m dans le MNH. Une coupe (ou un centre très décalé) fait tomber le
couvert ; la croissance ne le fait pas. Les deux seuils sont
**provisoires**, sans source.
