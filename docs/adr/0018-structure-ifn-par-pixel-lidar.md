# ADR 0018 — Structure verticale de l'IFN déclinée en pixels LiDAR : ce qui est fidèle, ce qui est approché

- **Date :** 2026-11-29
- **Statut :** proposée par `dev` (mission 019) ; **à valider par Pascal** (l'IA propose, Pascal tranche)
- **Tranchée par :** Pascal pour le choix de la source (« IFN maintenant, CNPF ensuite », 2026-11-29) ; les approximations ci-dessous sont proposées, non tranchées
- **Précise :** ADR 0008 (type générique national, variables IFN « à confirmer ») ; ADR 0016 (nuage de points)

## La décision en une phrase

La clé générique nationale reprend les définitions de la méthodologie IFN 2023 (structure p. 28, couvert p. 10 et 28, composition p. 32) sans autre seuil ; **deux des cinq modalités de structure seulement sont produites**, les trois autres n'ayant pas de définition chiffrée ou dépendant de l'origine des tiges ; chaque approximation du passage de la placette de 25 m au pixel de 26,6 m est dite ici et dans la carte.

## Contexte

L'IFN décrit la structure sur une placette de 25 m de rayon (environ 20 ares), arbre par arbre. Le LiDAR HD donne un nuage de points ; le pixel de la chaîne fait 26,6 m de côté (707 m², ADR 0005). Les définitions sont reprises dans `docs/referentiels/ifn-structure-composition.md`, page par page.

## Ce qui est fidèle

- Les seuils : 2/3 de la hauteur de référence, 2 m pour la strate basse, 25 % de couvert relatif du sous-étage, 40 % de couvert absolu pour une forêt fermée, 75 % pour la composition.
- Les deux modalités « régulière haute avec sous-étage » et « sans sous-étage » ne dépendent que de ces seuils.
- La composition suit les trois classes de l'IFN (p. 32), lue dans la BD Forêt V2 (mêmes taux de couvert libre relatif).

## Ce qui est approché

| Définition IFN | Dans le pixel | Écart |
|---|---|---|
| Moyenne des 10 plus hauts **arbres** (p. 28) | moyenne des 10 plus hautes **cellules de 1 m** (hauteur maximale du nuage normalisé), celles sous les 2/3 de la plus haute écartées | une cellule n'est pas un arbre : un houppier large compte plusieurs fois ; sur 707 m² il y a peu d'arbres, la référence est bruitée |
| Taux de couvert absolu (projection des houppiers) | part des cellules de 1 m dont un retour atteint 2 m | arbustes compris ; une cellule vide est comptée sans couvert |
| Couvert relatif du sous-étage | part des cellules dont le sommet vu du dessus est entre 2 m et les 2/3 de la référence, rapportée à la somme des couverts de la strate haute et du sous-étage (couvert **libre**, p. 32 : houppiers accédant à la lumière) | le sous-étage caché sous un houppier plus haut n'est pas compté : il est sous-estimé. Essayé et écarté : compter tous les retours entre 2 m et les 2/3 de la référence, qui prend les branches basses des grands arbres pour un sous-étage (94 % des pixels de Couchey « avec sous-étage ») |
| Hauteur des arbres | hauteur du nuage au-dessus du modèle de terrain de l'IGN (0,5 m, même dalle) | pas de triangulation des sols propre à la chaîne |
| Classes de points | 2 (sol, pour la normalisation) et 3, 4, 5 (végétation) | la classe 1 (non classé : lignes électriques, bruit, objets divers), les bâtiments, l'eau et les ponts sont exclus ; un fil au-dessus d'un peuplement de 8 m ne change pas la hauteur de référence (test) |
| `h_ref` dans un pixel | calculée dans un pixel qui peut ne contenir qu'un seul houppier large, ou quelques arbres | la référence IFN porte sur 10 arbres d'une placette ; ici elle peut n'être que la hauteur d'un arbre |
| Placette de 25 m de rayon (1 963 m²) | pixel de 26,6 m (707 m²) | trois fois moins de surface : couverts et structure plus bruités, et un pixel peut tomber entre deux peuplements |
| BD Forêt V2 | unité de 50 ares, mise à jour à une autre date que le LiDAR | le masque forêt et la composition ne suivent pas le pixel de 26,6 m ni l'état du peuplement au passage du LiDAR |
| Forêt ouverte et déboisée (p. 10 ; p. 28 pour la modalité) | `FO` : couvert absolu de 10 % à 40 % (« structure de boisement ouvert ») ; en dessous de 10 % en forêt : aucun type, drapeau `sans_structure` (« pas de structure », p. 28) | on ne crée pas de type pour les terrains momentanément déboisés |
| Pixel sans LiDAR | aucun type, drapeau `sans_lidar` ; un pixel dans l'emprise du LiDAR sans cellule de 2 m ou plus vaut couvert 0 | l'emprise des dalles dit où le nuage existe |
| Pixels hors forêt | aucun type, drapeau `hors_foret` (BD Forêt V2), distinct de `non_precomptable` | |
| Masque forêt, composition, peupleraie (mission 022) | lus par le code du poste (`code_tfv`) dans `inst/extdata/essences/bdforet_v2_taxref_v18.csv` (colonnes `foret`, `groupe`, `ouverte`), et non plus par le libellé `TFV_G11` ; peupleraie (`FP`) en forêt, composition feuillu, typée, drapeau `peupleraie`, exclue de la classe de diamètre indicative faute de relation hauteur-diamètre pour *Populus* dans la configuration (décisions de Pascal, 2026-11-30) ; landes et formations herbacées hors forêt (décision de Pascal, 2026-11-30 ; définition IFN, couvert arboré ≥ 10 %) ; code inconnu : avertissement qui le nomme, hors forêt | la page du descriptif BD Forêt V2 qui range ces postes reste à citer |
| Marge de la clé | **aucune** : souplesse nulle, `entre_deux` ne se lève jamais ; les pixels à moins de 2 points d'un seuil (10 %, 40 % de couvert, 25 % de sous-étage) portent le drapeau `pres_du_seuil` | la marge (2 points, paramètre `marge_seuil`) n'est pas une valeur de l'IFN, c'est un repère de lecture ; voie la plus réversible, aucune marge inventée dans la clé |
| Bornes | forêt fermée : p. 10 « au moins égal à 40 % », p. 28 « supérieur à 40 % » (la source se contredit ; la p. 10 est suivie, sans effet sauf sur la valeur exacte) ; avec sous-étage : « supérieur à 25 % », sans : « inférieur à 25 % » (la valeur exacte 25 % n'est dans aucun des deux ; elle est rangée avec sous-étage par la clé) | |
| Couvert rapporté à la surface vue | nombre de cellules de 1 m réellement dans l'emprise du LiDAR, pas 26,6² | |

## Type combiné (décision de Pascal, 2026-11-29)

Le type de chaque pixel croise la composition (p. 32 : feuillu, conifère, mixte, à 75 %) et la structure (forêt ouverte, forêt fermée sans sous-étage, forêt fermée avec sous-étage) : 3 × 3 = **9 types** (`FEU-FO`, `FEU-SANS`, `FEU-AVEC`, `CON-…`, `MIX-…`). Un pixel dont la BD Forêt ne donne pas de composition (forêt sans couvert arboré) garde la structure seule : `NC-FO`, `NC-SANS`, `NC-AVEC`, avec la mention « composition non classée ». Chaque type porte ses pages dans le JSON. `composition.tif` reste en plus. La composition vient de la BD Forêt V2 et non du LiDAR : un type combiné hérite donc de l'écart de date et d'unité de la BD Forêt.

## Ce qui n'est pas produit

- **Futaie régulière basse** et **autre peuplement régulier bas** : la méthodologie les distingue par l'origine des tiges (franc pied ou rejet), invisible au LiDAR, et ne donne aucun seuil de hauteur pour « bas » (p. 28).
- **Structure verticale irrégulière** : aucun critère chiffré de régularité (p. 28).

Conséquence : les trois modalités non produites (futaie régulière basse, autre peuplement régulier bas, structure verticale irrégulière) ne sont pas distinguées, et **aucune n'a de traitement particulier** : un peuplement de l'une de ces modalités est rangé selon son seul sous-étage, dans le type `…-SANS` (sous-étage inférieur à 25 %) ou `…-AVEC` (sous-étage de 25 % ou plus), avec ou sans sous-étage de la même façon. Un jeune peuplement de 4 m sans sous-étage est donc « sans sous-étage », pas « bas ». Le JSON dit la même chose (`rangee_dans`).

## Outil de nuage : écart à l'ADR 0016

L'ADR 0016 retient lasR (isolé), PDAL en repli. lasR n'a pas pu être installé dans le conteneur (absent de CRAN pour cette version de R, build depuis r-universe non abouti) : le nuage est lu par **lidR** (CRAN), en Suggests de `DESCRIPTION`, avec un message clair s'il manque. lidR et lasR sont du même auteur ; `cellules_dalle_lidar()` reste la seule fonction qui touche au nuage, donc le remplacer par lasR ne change ni les tests ni la chaîne. La dalle est lue par bandes en x pour borner la mémoire (une dalle atteint 33 millions de points).

## Paramètres de la chaîne qui ne sont pas de l'IFN

`marge_entre_deux`, `lissage_fenetre`, `grappe_cote_m`, `placettes_min_par_type`, `transition_demi_largeur_m`, `graine` : paramètres de la chaîne, déclarés comme tels dans le JSON (`origine_parametres_hors_ifn`) ; aucun ne définit un type.

## Question ouverte

Les définitions opérationnelles complètes des modalités (seuils de hauteur, régularité) existent peut-être dans le protocole de relevé de l'IFN (documentation de la base de données) : à demander à l'`acquereur`. Avec elles, les trois modalités manquantes pourraient entrer dans la clé.

## Le crible FRANCE

| Lettre | Question | Réponse | Ce que ça coûte | Prêts à payer ? |
|---|---|---|---|---|
| **F**rugale | Plus simple qui tienne ? | trois types, deux variables, aucun seuil hors IFN | légende pauvre | À trancher (Pascal) |
| **R**esponsable | Qui répond de la carte ? | non calibrée, dite en titre ; aucune validation | pas de preuve de justesse | À trancher (Pascal) |
| **A**nticiper | Si l'IFN précise ses seuils ? | seuls le JSON et la clé changent | — | Oui |
| **N**ovateur | Idées étranges ? | structure vue en 3D au lieu de l'inventaire en placette | approximations ci-dessus | À trancher (Pascal) |
| **C**oût | Coût ? | 27 dalles de 100 à 270 Mo pour une commune | temps et disque | Oui |
| **É**cologique | Réutilisation ? | même clé pour toute SER | non calibrée partout | Oui |

## Valeurs sacrifiées

La justesse locale (aucune calibration), trois modalités de structure sur cinq, la distinction futaie / taillis.
