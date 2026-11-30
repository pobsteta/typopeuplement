# Température et précipitations de mars à septembre au point climatique le plus proche

Lit le fichier de points climatiques de la bibliothèque de Fortin et al.
(1961-1990, Piedallu et al. 2013) et rend le point le plus proche
(distance sur la sphère). Rien n'est supposé : une AOI plus loin que
`distance_max_km` d'un point du fichier est une erreur.

## Usage

``` r
climat_hd(
  lon,
  lat,
  fichier = file.path(dossier_hd(), "climat_points_bourgogne.csv"),
  distance_max_km = 100
)
```

## Arguments

- lon, lat:

  Position, en degrés (WGS84).

- fichier:

  Chemin du CSV (colonnes `XCOORD`, `YCOORD`, `meanTMoy`, `meanPrec`,
  `ser`).

- distance_max_km:

  Distance maximale au point. **Provisoire** : 100.

## Value

Liste : `temperature`, `precipitations`, `idp`, `ser`, `lon`, `lat`,
`distance_km`.
