# Contour d'une commune, depuis son code INSEE

Interroge Admin Express (IGN, Géoplateforme, WFS `data.geopf.fr`, couche
`ADMINEXPRESS-COG-CARTO.LATEST:commune`, filtre sur `code_insee`) et
rend le contour en Lambert-93. Le code INSEE n'est jamais deviné : cinq
caractères, présents dans la source, sinon erreur. Les communes de Corse
ont un code `2A…` ou `2B…`.

## Usage

``` r
contour_commune(code_insee, lire = lire_wfs_sf)
```

## Arguments

- code_insee:

  Code INSEE à cinq caractères (chaîne ; `"21200"` pour Couchey).

- lire:

  Fonction `function(url, couche, cql_filter, bbox)` qui rend un `sf` ;
  par défaut la requête WFS (réseau). Les tests y mettent un lecteur
  local.

## Value

`sf` d'une ligne : `code_insee`, `nom`, `departement`, `superficie_ha`
(calculée sur le contour), `source`.

## Examples

``` r
if (FALSE) { # \dontrun{
contour_commune("21200")
} # }
```
