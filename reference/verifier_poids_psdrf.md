# Vérifier les poids par tige du PSDRF contre la notice

Recalcule le poids à l'hectare (`Nha`) de chaque tige à partir du plan
de la notice et le compare au poids publié :

- une tige de diamètre `D1` (cm) est vue dans un cercle de rayon
  `R = max(10 m si D1 < 30 cm, D1 / k)`, `k` étant l'angle fixe en %
  (notice, § 4.3 : « compté si son diamètre (cm) est supérieur à k fois
  la distance (m) ») ; le cercle de 10 m ne vaut que sous 30 cm (§ 4.4)
  ;

- `Nha = 10 000 / (π R²)`, et la surface terrière portée à l'hectare
  `Gha = Nha · π D1² / 40 000`.

## Usage

``` r
verifier_poids_psdrf(
  arbres,
  rayon_cercle_m = 10,
  seuil_cercle_cm = 30,
  tolerance = 0.01
)
```

## Arguments

- arbres:

  `arbres` de
  [`lire_psdrf()`](https://pobsteta.github.io/typopeuplement/reference/lire_psdrf.md).

- rayon_cercle_m:

  Rayon du cercle des petites tiges. **Source** : 10 m (notice, § 4.4).

- seuil_cercle_cm:

  Diamètre sous lequel le cercle s'applique. **Source** : 30 cm (§ 4.3,
  4.4).

- tolerance:

  Écart relatif admis entre poids recalculé et publié. **Provisoire** :
  1 %.

## Value

data.frame, une ligne par tige : `k` (angle, %), `nha_notice`,
`ecart_rel`, `poids_conforme`, `angle_fixe` (la tige est vue par l'angle
fixe). Attributs `n_conformes`, `n_tiges`, `angles` (table des angles
par placette), `placettes_angles_multiples`.

## Details

**Écart à la notice** : le § 4.4 réserve le cercle de 10 m aux tiges de
moins de 30 cm ; or, sur les sites à 2 % (sites 1 et 79 dans la GRECO
C), le jeu compte les tiges de 20 à 30 cm avec `R = max(10, D/2)`, donc
au-delà de 10 m. La règle vérifiée ici est celle du jeu ; « conforme »
veut dire conforme au jeu ainsi lu, qui suit la notice sauf sur ce
point.

L'angle `k` n'est pas toujours 3 % : la notice permet de l'adapter par
site (§ 4.3, remarque 2). Il est relu sur les tiges à angle fixe : `Gha`
y est le facteur de surface terrière, `k² / 4`. Une placette dont les
tiges à angle fixe ont plusieurs facteurs est signalée.
