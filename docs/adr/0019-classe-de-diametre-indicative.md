# ADR 0019 — Classe de diamètre indicative de l'arbre dominant

- **Date :** 2026-11-30
- **Statut :** proposée par `dev` (mission 019) ; **à valider par Pascal**
- **Tranchée par :** Pascal pour la demande (« estimation tout de suite, modèle sur placettes ensuite », 2026-11-30) et pour les bornes ; les hypothèses ci-dessous sont proposées
- **Précise :** ADR 0007 (seuils par référentiel), ADR 0018 (clé générique)

## La décision en une phrase

La carte de Couchey porte, en plus de son type, une couche **« classe de diamètre estimée de l'arbre dominant, indicative, non validée »** : la relation hauteur-diamètre de Fortin et al. (2019), ajustée sur l'IFN, est inversée à partir de la hauteur de référence LiDAR du pixel. **Ce n'est pas la répartition PB/BM/GB du peuplement**, et la couche ne change pas le type.

## Ce que la couche est, et n'est pas

- C'est le diamètre d'un arbre de l'étage dominant. Les petits bois sous couvert restent invisibles ; en futaie irrégulière ou en taillis sous futaie, la couche surestime donc la grosseur du peuplement.
- Elle ne dit pas la part de PB, de BM ou de GB (« part en nombre d'arbres ») : cela demande un modèle ajusté sur placettes (étape suivante décidée par Pascal).

## Source de la relation

Fortin M., Van Couwenberghe R., Perez V., Piedallu C. (2019), *Evidence of climate effects on the height-diameter relationships of tree species*, Annals of Forest Science 76:1, doi:10.1007/s13595-018-0784-9 (HAL hal-02422713) : IFN 2005-2015, 44 essences ; équations 1 et 2, p. 5 : `h = 1,3 + A·ln(D+1) + B·ln²(D+1)`, A et B linéaires en G des autres arbres, pente, indice social, coupe, température et précipitations de mars à septembre. Écart-type de prédiction (éq. 3) : `sqrt(σ²_résidu + σ²_placette·ln²(D+1))`.

Coefficients : bibliothèque Java `lerfobforesttools` des auteurs (github.com/CWFC-CCFB/lerfobforesttools, commit 1875a4a, dossier `frenchgeneralhdrelationship2018`), copiés dans `inst/extdata/hd_fortin2019/` (`LISEZ-MOI.md`). **Licence LGPL-3.0** : compatible avec la GPL-3 du paquet (la LGPL v3 permet de combiner l'œuvre avec une œuvre sous GPL v3) ; la licence d'origine est rappelée avec les fichiers. Les coefficients n'ont pas été comparés aux tableaux SM1 et SM2 de l'article (accès réservé) ; le tableau 3 de l'article concorde avec les effets de chaque essence. Contrôle d'ordre de grandeur (test) : chêne sessile, D = 27,5 cm, G = 25, pente 0, T = 15 °C, P = 500 mm, IS = 1 : H = 20,3 m.

## Bornes (ADR 0007 : paramètres du référentiel, dans le JSON)

- Feuillus : PB de 17,5 à 27,5 cm exclu, BM de 27,5 à 47,5 cm exclu, GB à partir de 47,5 cm.
- Résineux : GB à partir de 42,5 cm (PB et BM comme les feuillus).
- Sous 17,5 cm : « non classé » (le capital ne compte que les diamètres de 17,5 cm et plus).
- Sources : CRPF Bourgogne et AFI, Mozziconacci et Vanstaevel (2006), *Le traitement irrégulier des chênaies de Bourgogne*, glossaire « Catégories de diamètre », p. 61 ; fiches CNPF et FORESPIR EFOROWN 13.d et 13.e ; décision de Pascal du 2026-11-30. **Ces bornes ne sont pas celles de l'IFN** (7,5 / 22,5 / 47,5 / 67,5 cm, méthodologie 2023, p. 23).

## Hypothèses (chacune est écrite dans la fiche)

| Hypothèse | Valeur | Origine |
|---|---|---|
| Hauteur d'entrée | `h_dom` = hauteur de référence LiDAR du pixel (moyenne des 10 plus hautes cellules de 1 m, ADR 0018) | proche de la hauteur dominante, pas d'un arbre moyen |
| Essence de substitution | BD Forêt V2, **par le code du poste** (`code_tfv`, puis `cd_ref` TAXREF v18 ; mission 021, `docs/referentiels/essences-taxref.md`), pas par le libellé `essence` : chênes décidus, feuillus, mixte → chêne sessile ; hêtre → hêtre ; pin sylvestre, pins mélangés, conifères → pin sylvestre ; pin laricio, pin noir → pin noir. À défaut : chêne sessile (feuillu, mixte), pin sylvestre (conifère) | choix de substitution, pas une mesure |
| Bornes des mixtes | celles des feuillus | hypothèse |
| Climat | température et précipitations de mars à septembre, 1961-1990, point du fichier de la bibliothèque le plus proche du centre de l'AOI, **lu** (Couchey : voir la fiche) | Piedallu et al. 2013 via Fortin et al. |
| Indice social | 1,3 | exemple « arbre dominant » du rapport de l'acquéreur (§ 2.6), non mesuré |
| Coupe récente | 0 | hypothèse |
| G des autres arbres, pente | moyennes de l'essence du tableau 2 de Fortin et al. (p. 4) : chêne sessile 25,7 m²/ha et 14 %, hêtre 28,8 et 26, pin sylvestre 25,9 et 25, pin noir 23,1 et 30 | non mesurées à Couchey |
| Effet aléatoire de placette | 0 | prédiction moyenne |

## Incertitude et limites

- Chaque pixel porte l'**appartenance à sa classe** (`appartenance_classe`, **non calibrée**, pas une probabilité : arbitrage C12) : `P(h(borne basse) ≤ H < h(borne haute))` avec `H ~ N(h_dom, σ)`, σ de l'éq. 3 au diamètre estimé (environ 3 à 4 m). Elle plafonne pour une classe étroite : PB couvre environ 4,6 m de hauteur pour σ ≈ 3,6 m, son maximum est d'environ 0,58 ; une valeur faible ne veut dire « près d'une borne » que pour les classes larges (non classé, BM, GB). C'est une approximation (elle suppose σ constant sur l'intervalle), non calibrée.
- **La limite BM/GB est très incertaine** : l'inversion est mal conditionnée en haut de courbe (quelques mètres de hauteur valent 10 à 20 cm de diamètre au-delà de 25 m).
- Hors du domaine (hauteur sous celle de 7,5 cm ou au-dessus de celle de 150 cm), le diamètre est ramené aux bornes et la fiche donne la part de pixels concernés.
- Les covariables du modèle (G des autres arbres, indice social, pente, coupe) ne sont pas connues par pixel : leurs valeurs fixées ajoutent une incertitude qu'on ne chiffre pas.
- Le climat du modèle est celui de 1961-1990.
- Aucune validation : pas de placette.

## Le crible FRANCE

| Lettre | Question | Réponse | Ce que ça coûte | Prêts à payer ? |
|---|---|---|---|---|
| **F**rugale | Plus simple qui tienne ? | une relation publiée inversée, quatre essences | classe d'un arbre dominant seulement | À trancher (Pascal) |
| **R**esponsable | Qui répond ? | `dev` propose, Pascal valide ; non validée, dite partout | pas de preuve de justesse | À trancher (Pascal) |
| **A**nticiper | Si on a des placettes ? | un modèle ajusté remplace la couche, mêmes sorties | — | Oui |
| **N**ovateur | Idées étranges ? | relation IFN d'inventaire appliquée à une hauteur de LiDAR | écart de définition de la hauteur | À trancher (Pascal) |
| **C**oût | Coût ? | un calcul par pixel, quelques secondes | — | Oui |
| **É**cologique | Réutilisation ? | coefficients LGPL, 44 essences, tout le territoire | — | Oui |

## Valeurs sacrifiées

La part de PB, BM, GB du peuplement (invisible sous couvert), la justesse de la limite BM/GB.

## Sources du relief et licences (ajout de la relecture n° 4)

- **MNT** : LiDAR HD de l'IGN, MNT 0,5 m issu de la classe sol, service WMS-Raster `https://data.geopf.fr/wms-r`, couche `IGNF_LIDAR-HD_MNT_ELEVATION.ELEVATIONGRIDCOVERAGE.LAMB93`, adresse `url_mnt` de l'index `IGNF_LIDAR-HD_METADONNEE:metadata` (WFS `data.geopf.fr`).
- **Licence du LiDAR HD** (nuage de points, MNT, MNH) : Licence Ouverte 2.0 (Etalab) d'après des pages tierces (data.gouv.fr, un cabinet d'avocats) ; **non confirmée sur la page officielle de l'IGN**, à vérifier avant diffusion (ADR 0014). Les zones interdites à la captation aérienne (ZICAD) sont exclues.
- **Confrontation aux indices de fertilité de l'IFN** (ADR 0009, point 2) : non faite.
- **G des autres arbres** : le tableau 2 de Fortin et al. donne la surface terrière de la placette, arbre compris ; elle est prise ici pour G des autres arbres.
