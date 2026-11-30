# Référentiel : structure verticale, couvert et composition de l'IFN

- **Propriétaire :** Pascal Obstétar
- **Décision éclairée :** la clé générique nationale (`inst/extdata/config/generique-ifn.json`), décidée par Pascal le 2026-11-29 (« IFN maintenant, CNPF ensuite »), mission 019.
- **Rapport d'origine :** `docs/references/typologies-peuplements-couchey-2026-11.md`, § 2.B (dépôt nemetonplateforme, agent `acquereur`).

## Source

IGN, *Résultats d'inventaire forestier – Pour bien comprendre les résultats publiés 2018-2022*, « Méthodologie 2023 », octobre 2023, PDF `https://inventaire-forestier.ign.fr/IMG/pdf/methodologie-2023.pdf`, texte relu par page le 2026-11-29.

| Seuil ou définition | Valeur | Page |
|---|---|---|
| Hauteur de référence | moyenne des 10 plus hauts arbres, en excluant ceux de hauteur inférieure aux 2/3 de l'arbre le plus haut | 28 |
| Strate haute | arbres de hauteur supérieure aux 2/3 de la hauteur de référence | 28 |
| Strate basse | arbres et arbustes à partir de 2 m | 28 |
| Sous-étage | « avec » : couvert relatif supérieur à 25 % ; « sans » : inférieur à 25 % | 28 |
| Forêt fermée | taux de couvert absolu supérieur à 40 % (p. 28) ; « au moins égal à 40 % » (p. 10, avec 5 ares et 20 m de large au moins) | 10, 28 |
| Forêt ouverte | taux de couvert absolu d'au moins 10 % et strictement inférieur à 40 % ; modalité de structure « structure de boisement ouvert » | 10, 28 |
| Terrain momentanément déboisé | pas de structure (« pas de structure ») ; couvert absolu < 10 % : pas de forêt ouverte | 10, 28 |
| Composition | feuillu : feuillus ≥ 75 % du couvert libre relatif ; conifère : conifères ≥ 75 % ; sinon feuillus et conifères | 32 |

Les cinq modalités de la structure depuis 2014 (p. 28) : futaie régulière basse ; autre peuplement régulier bas ; structure verticale irrégulière ; structure verticale régulière haute avec sous-étage ; structure verticale régulière haute sans sous-étage.

**Ce que la source ne donne pas** : aucun seuil de hauteur pour « bas » et « haut », aucun critère chiffré de « régulier » et d'« irrégulier », et la distinction entre « futaie régulière basse » et « autre peuplement régulier bas » repose sur l'origine des tiges (franc pied ou rejet), que le LiDAR ne voit pas. Voir l'ADR 0018.

**Écart interne de la source** : la forêt fermée est à « supérieur à 40 % » en p. 28 et à « au moins égal à 40 % » en p. 10. La clé retient la p. 10 (40 % exactement : forêt fermée) ; l'écart ne joue que sur une valeur exacte.

## BD Forêt V2 (masque forêt et composition)

IGN, *BD Forêt version 2.0, descriptif de contenu*, janvier 2016 (sélection : zone homogène de 50 ares au moins et 20 m de large au moins, p. 8). Service : WFS `https://data.geopf.fr/wfs/ows`, couche `LANDCOVER.FORESTINVENTORY.V2:formation_vegetale`, attributs `code_tfv`, `tfv`, `tfv_g11`, `essence`. Les postes « forêt fermée feuillus / conifères / mixte » reprennent les mêmes taux de couvert libre relatif de 75 % que l'IFN (descriptif, p. 9-10).

## Licence

- **Publications IFN de l'IGN (la méthodologie 2023)** : la page 2 du PDF dit : « Ce document peut être reproduit ou diffusé **à des fins non commerciales** sans autorisation préalable spécifique de l'IGN, à condition que la mention « © IGN 2023 » soit indiquée de manière explicite. » **Ce n'est pas la Licence Ouverte Etalab** : l'usage commercial n'est pas couvert. La clé ne recopie pas le texte du document : elle en reprend des seuils chiffrés et les cite par page, avec la mention « © IGN 2023 ». Une réutilisation commerciale de la clé demande l'avis de l'IGN (à Pascal).
- **BD Forêt V2** : la licence n'est pas dans le descriptif de contenu lu (aucune occurrence de « licence » ni d'« Etalab ») et je ne l'ai pas vérifiée sur la fiche de la Géoplateforme. À vérifier avant la première diffusion (ADR 0014).

## Type combiné de la clé (décision de Pascal, 2026-11-29)

Le type d'un pixel croise la composition (p. 32) et la structure (p. 10 et 28) : feuillu, conifère ou mixte, chacun en forêt ouverte, fermée sans sous-étage ou fermée avec sous-étage : 9 types, plus 3 types de structure seule quand la composition n'est pas classée. Les pages de chaque type sont dans `inst/extdata/config/generique-ifn.json` (champ `source`).

## Classe de diamètre indicative (ADR 0019, proposée)

- **Relation hauteur-diamètre** : Fortin et al. (2019), Annals of Forest Science 76:1, doi:10.1007/s13595-018-0784-9, éq. 1 et 2 (p. 5), tableau 2 (p. 4) pour les valeurs moyennes de G et de pente ; coefficients de la bibliothèque `lerfobforesttools` (commit 1875a4a, LGPL-3.0) dans `inst/extdata/hd_fortin2019/`. L'article est © INRA/Springer : on le cite, on ne le recopie pas.
- **Bornes PB/BM/GB** (cm à 1,30 m) : feuillus 17,5 / 27,5 / 47,5 ; résineux GB à 42,5 ; sous 17,5 : non classé. CRPF Bourgogne et AFI, Mozziconacci et Vanstaevel (2006), *Le traitement irrégulier des chênaies de Bourgogne*, glossaire « Catégories de diamètre », p. 61 ; fiches CNPF et FORESPIR EFOROWN 13.d et 13.e ; décision de Pascal du 2026-11-30. Ce ne sont pas les catégories de l'IFN (méthodologie 2023, p. 23 : 7,5 / 22,5 / 47,5 / 67,5 cm, noms différents).
- **Licence** : coefficients LGPL-3.0, compatibles avec une GPL-3 ; la mention d'origine est dans `inst/extdata/hd_fortin2019/LISEZ-MOI.md`.

## LiDAR HD de l'IGN (nuage de points, MNT, MNH) : source et licence

- Index des dalles : WFS `https://data.geopf.fr/wfs/ows`, couche `IGNF_LIDAR-HD_METADONNEE:metadata` (adresses `url_npl`, `url_mnt`, `url_mnh`). MNT 0,5 m : WMS-Raster `https://data.geopf.fr/wms-r`, couche `IGNF_LIDAR-HD_MNT_ELEVATION.ELEVATIONGRIDCOVERAGE.LAMB93`.
- Licence : **Licence Ouverte 2.0 (Etalab)** d'après des pages tierces ; **non confirmée sur la page officielle de l'IGN** ; zones ZICAD exclues. À vérifier avant la première diffusion (ADR 0014).
