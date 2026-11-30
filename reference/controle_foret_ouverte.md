# Contrôle de cohérence : « forêt ouverte » de la BD Forêt contre les types en forêt ouverte du LiDAR

Croise, sur les pixels de forêt typés, le poste « Forêt ouverte » de la
BD Forêt V2 (`ouverte_bdforet`) avec les types `*-FO` du LiDAR (couvert
absolu de 10 % à 40 %). Les deux sources sont indépendantes
(photo-interprétation de la BD Forêt, nuage de points) mais ne décrivent
pas la même date ni la même unité (50 ares contre 707 m²) : c'est un
**contrôle de cohérence, pas une validation**. Rend la table de
contingence, l'accord (part des pixels où les deux disent la même chose)
et le V de Cramér.

## Usage

``` r
controle_foret_ouverte(carte)
```

## Arguments

- carte:

  `carte` d'un résultat de
  [`executer_chaine_fournie()`](https://pobsteta.github.io/typopeuplement/reference/executer_chaine_fournie.md)
  (colonnes `type`, `ouverte_bdforet`).

## Value

Liste comme
[`controle_coherence()`](https://pobsteta.github.io/typopeuplement/reference/controle_coherence.md),
plus `accord` (0 à 1) et `n`.
