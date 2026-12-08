# Plan 018, partie 2 : carte SRGS et GSM de l'AOI pilote de Léoncel

> Mission 207 de l'orchestrateur nemetonplateforme, le 2026-12-08. **Un plan, pas un calcul** :
> aucune dalle LiDAR téléchargée, aucune carte calculée. Seuls les contours (forêts publiques
> ONF, BD Forêt V2, SER INRAE) ont été lus par les services de l'IGN et d'INRAE.
> Statut : à valider par l'orchestrateur (délégation n° 3) ; Pascal voit les trois pixels.

## 1. Emprise

**Choix : la forêt domaniale de Léoncel plus un tampon de 1 km, découpé à la SER H10.**
Fichier : `inst/extdata/config/leoncel-aoi-plan.gpkg` (EPSG:2154), trois couches :
`emprise` (le polygone), `foret_domaniale` (contour ONF), `pixels_terrain_provisoires`.
Le script qui l'a produit est `docs/plans/018-partie2-emprise.R` (rejouable ; il lit les
contours en ligne, sans rien enregistrer d'autre).

Pourquoi un tampon de 1 km : simple à redire, indépendant des limites cadastrales (non
disponibles), et il englobe les forêts privées contiguës sans aller chercher des massifs
éloignés. Les variantes comptées (forêt de la BD Forêt, hors landes et formations herbacées,
sur le tampon seul, avant découpe H10) :

| Tampon | Forêt (ha) | dont publique | dont privée | Dalles de 1 km |
|---|---|---|---|---|
| 1 km | 2 463,7 | 796,4 | 1 667,3 | 44 |
| 2 km | 4 365,4 | 965,5 | 3 399,9 | 73 |
| 3 km | 6 769,2 | 1 420,6 | 5 348,6 | 109 |

Le tampon de 1 km est le plus petit : il garde l'essentiel du lot privé voisin et le calcul
reste de l'ordre de la nuit. Il s'étend ensuite (2 km) sans rien refaire si Pascal le veut.

**Surfaces de l'emprise retenue (1 km, découpée à H10) :**

| | Surface (ha) |
|---|---|
| Emprise (polygone) | 2 634,7 (255 ha du tampon tombent en SER J22, écartés) |
| Forêt dans l'emprise (BD Forêt V2, formations fermées et ouvertes) | 2 244,6 |
| **Part publique** (couche ONF « forêts publiques ») | **795,8** |
| **Part privée** (forêt BD Forêt hors couche ONF) | **1 448,8** |
| Pour mémoire : domaniale de Léoncel seule (contour ONF) | 639,8 (636,7 dans la mission 009) |

La part « publique » regroupe la domaniale et les forêts communales ou départementales de la
couche ONF (Léoncel communale, Lente, Quint, etc.) ; « privée » est tout le reste, comme dit
dans l'ADR 0008. Aucun traitement différent n'est fait entre les deux (arbitrage C14) : la
séparation ne sert qu'à compter et à choisir les pixels de terrain.

Limites : la BD Forêt V2 n'est pas à jour des coupes récentes ; une forêt « privée » est ici
« non publique », sans cadastre (ADR 0014) ; la couche ONF peut omettre des forêts relevant
du régime forestier non encore cartographiées.

## 2. Dalles LiDAR HD

- **42 dalles de 1 km** (nom `LHD_FXX_XXXX_YYYY_PTS_…`, coin nord-ouest en km, Lambert-93)
  touchent la forêt de l'emprise : 0873-6424, 0874-6424, 0875-6424, 0876-6424, 0872-6425 à
  0877-6425, 0872-6426 à 0877-6426, 0872-6427 à 0878-6427, 0872-6428 à 0878-6428, 0872-6429 à
  0878-6429, 0873-6430, 0874-6430, 0873-6431, 0874-6431, 0873-6432 (liste exacte : rejouer le
  script, `dalles_sur_aoi()` la recalcule sur l'emprise).
- **Déjà présent en local : rien de ce périmètre.** Recherche limitée (`~` sur 5 à 6 niveaux et `/data`,
  par nom `*leoncel*`, `*.copc.laz`, `types.tif`) : aucune dalle de cette zone trouvée (le cache des 19 dalles de la mission 013
  n'existe plus sur cette machine ; seules les dalles de Couchey, du Jura et des Maures sont
  ailleurs). Les 42 sont donc à ajouter.
- **Source** : WFS `IGNF_LIDAR-HD_METADONNEE:metadata` (sa colonne d'URL donne le nuage COPC
  par dalle ; lu sur la dalle 0874-6425 : la notice y donne les URL du MNH, du MNS, du MNT et du nuage
  `LHD_FXX_0874_6425_PTS…` ; les liens n'ont pas été suivis). Le nombre de dalles réellement publiées sur les 42 n'est pas vérifié une à une ; la
  mission de calcul le fera avant de télécharger.
- **Volume estimé** : 233 Mo par dalle (6,3 Go pour les 27 dalles de Couchey, journal du
  2026-11-29) donc **environ 9,8 Go** pour 42 dalles, plus environ autant de cache des
  cellules de 1 m (les 14,2 millions de cellules de Couchey) : de l'ordre de **20 Go** au total.
- **Disque** : `df -h` du 2026-12-08, 117 Go libres sur 915 Go (87 % pris). **Le calcul tient**
  avec une marge de 5 fois ; le 2 km (73 dalles, environ 17 Go + cache) tiendrait aussi.

## 3. Coût de calcul

Estimation par **les temps mesurés à Couchey** (journal 2026-11-29), pas par un essai : aucune
dalle de l'emprise n'est présente et la mission interdit d'en télécharger.

- Calcul complet depuis le nuage (lidR, classes de points 2 à 5) : 91 min pour 27 dalles, soit
  3,4 min par dalle. **42 dalles : environ 2 h 20 de calcul**, auxquelles s'ajoutent le
  téléchargement (9,8 Go, de l'ordre de 20 à 40 min selon le débit, non mesuré ici).
- Rejeu avec le cache des cellules : 61 s à Couchey ; quelques minutes ici.
- Les 3,4 min par dalle dépendent de la densité de points : la zone de montagne à 23 pts/m² du
  Vercors (journal du 2026-11-22) est comparable ; prévoir **± 50 %**, soit 1 h 30 à 3 h 30.
- La carte SRGS et GSM ajoute `typer_srgs_gsm()` (mission 018, partie 1) sur 2 245 ha de
  forêt, soit environ 31 700 pixels de 26,6 m : négligeable devant le LiDAR.
- Le plafond de hauteur potentielle ADR 0009 est à recalculer sur l'emprise : minutes.

## 4. Les trois pixels de terrain (provisoires)

Règle de choix entérinée le 2026-12-06 : un pixel FRE franc, un pixel entre FRE et FIR, un
pixel hors clé ; tous en forêt privée à 2 pixels au moins de la domaniale. Je l'ai appliquée
ainsi, **sans LiDAR** : pour chaque rôle, le plus grand polygone BD Forêt de la forme voulue,
en forêt non publique, en SER H10, dont on retire une bande de 2 pixels (53,2 m) autour de la
forêt publique et autour du polygone ; le pixel est le centre de la cellule de 26,6 m de
l'origine (0, 0) provisoire de la mission 019 contenant le point à l'intérieur de ce polygone.
La grille réelle sera alignée sur celle de l'ONF au calcul (ADR 0005) : **les coordonnées
bougeront d'au plus un demi-pixel, 13,3 m, et il faudra les recaler**.

| N° | Rôle | X Lambert-93 (m) | Y Lambert-93 (m) | Longitude | Latitude | Distance à la forêt publique |
|---|---|---|---|---|---|---|
| 1 | FRE franc | 874 248,9 | 6 424 552,0 | 5,20758 | 44,89823 | 178 m |
| 2 | Entre FRE et FIR | 873 716,9 | 6 424 977,0 | 5,20099 | 44,90219 | 498 m |
| 3 | Hors clé | 872 732,7 | 6 426 520,0 | 5,18907 | 44,91633 | 672 m |

**Ce qui désigne chaque pixel déjà (BD Forêt V2, seule couche lue) :**

1. **FRE franc** : forêt fermée de **hêtre pur** (FF1-09-09), au cœur d'un grand polygone : une
   futaie de hêtre monostrate est le cas type de FRE (une strate, couvert ≥ 0,1,
   hauteur potentielle ≥ 15 m).
2. **Entre FRE et FIR** : forêt fermée **à mélange de feuillus prépondérants et conifères**
   (FF31) : un mélange d'essences sur deux étages est le cas des types 13 (FIR) et 12 (FRE), donc
   près de la limite entre les deux.
3. **Hors clé** : forêt **ouverte** de feuillus purs (FO1) : un couvert clair ou une hauteur
   potentielle sous 15 m le range hors clé (types R, L, C, CH ou pixel sans alternative).

**Ce qui n'est pas encore connu :** le couvert et la hauteur du MHC (aucune dalle ni MHC
lu : « rien télécharger »). Les trois rôles sont donc des **hypothèses de la BD Forêt**, que le
calcul peut démentir (c'est pour cela que les coordonnées sont provisoires). Le jour du calcul, on
relira le type réel de chaque pixel ; si l'un n'est pas du bon rôle, on prendra le pixel voisin
du bon type dans le même polygone (même règle) et on inscrira ses coordonnées au journal avec
sa date, comme exigé par la leçon du 2026-11-23.

La carte : `~/Téléchargements/leoncel-plan-emprise-2026-12-08.png` (emprise, forêt privée en
vert clair, forêt publique en vert foncé, trois points numérotés).

## 5. Choix tranchés par délégation (le plus prudent, réversible)

1. Tampon de 1 km plutôt que 2 ou 3 km (extensible sans rien défaire).
2. Emprise découpée à la SER H10 (pas de J22 : une clé H10 ne vaut pas hors H10).
3. « Public » = couche ONF « forêts publiques » entière (pas seulement la domaniale) ; « privé » = le reste de la forêt BD Forêt.
4. Landes (LA4) et formations herbacées (LA6) hors forêt (décision de Pascal, 2026-11-30).
5. Pixels : grille de 26,6 m d'origine (0, 0) provisoire, recalée au calcul.
6. Temps estimé à partir de Couchey, sans essai de dalle (rien à télécharger).

## 6. Suite

Mission suivante (après validation) : télécharger les 42 dalles, lancer le calcul (`carte_commune()`
et `typer_srgs_gsm()`), livrer `types_srgs.tif`, `types.tif`, `confiance_srgs.tif`,
`confiance.tif` sur l'emprise, relire le type des trois pixels et les recaler.
