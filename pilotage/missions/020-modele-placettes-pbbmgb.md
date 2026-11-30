# Mission 020 — modele-placettes-pbbmgb

> Ouverte le 2026-11-30 par l'orchestrateur de nemetonplateforme, à la demande de Pascal :
> - « Les deux : estimation tout de suite, modèle ensuite » (2026-11-29) ;
> - « lance la mission 020 du modèle sur placettes » (2026-11-30).
>
> Constat de départ :
> - la mission 019 a livré à Couchey (SER C20) une classe de diamètre **indicative** de l'arbre dominant, par l'inversion de la relation hauteur-diamètre de Fortin et al. (2019) (ADR 0019) ;
> - cette couche ne donne pas la répartition PB/BM/GB du peuplement, car les petits bois sous le couvert sont invisibles ;
> - l'ADR 0007 prévoit des modèles qui prédisent la surface terrière par classe de diamètre de 5 cm et par groupe d'essences.
> - l'ADR 0010 n'admet pour la calibration que des placettes de 15 m géolocalisées au mètre et issues de sources publiques ; les placettes IFN, publiées au kilomètre, ne servent qu'à valider des agrégats.

## Mission

**En une phrase :** établir s'il existe, près de Couchey (SER C20, puis GRECO C), des placettes publiques utilisables selon l'ADR 0010 pour apprendre la surface terrière par classe de diamètre et par groupe d'essences à partir des métriques LiDAR HD. Si elles existent, ajuster et valider ce modèle (ADR 0007, ADR 0006) et en tirer les parts PB/BM/GB aux bornes de Pascal. Sinon, s'arrêter et dire ce qui manque.

## Attendu

1. **Inventaire des placettes (`acquereur`, sans code).** Pour chaque source :
   - le détenteur, la licence, le format (rayon fixe, relascope, concentrique), la précision de localisation, la date, la présence de l'essence et du diamètre par tige, et le nombre de placettes dans C20 et dans la GRECO C ;
   - pistes : réseaux publics de placettes permanentes ; données ouvertes des réserves (protocole PSDRF) ; RENECOFOR ; jeux de lidaRtRee ; dépôts ouverts (data.gouv.fr, Zenodo, Recherche Data Gouv) ; publications ;
   - l'IFN au kilomètre seulement pour valider des agrégats (ADR 0010) ;
   - aucune donnée ONF par contact ; aucune source non publique.
2. **Décision de faisabilité.** Elle est **posée à Pascal** avec l'inventaire, avant toute modélisation. On ne passe à la suite qu'avec son accord.
3. **Modèle, si 2 est accordé.**
   - Prédire la surface terrière par classe de 5 cm et par groupe (feuillus, résineux), plus la part de taillis si la donnée existe, à partir des métriques LiDAR HD au pixel de 26,6 m (placette de 15 m centrée, ADR 0006).
   - Valider par validation croisée spatiale.
   - Écrire une ADR proposée pour le choix du modèle.
4. **Parts PB/BM/GB.** Bornes de Pascal du 2026-11-30 : feuillus PB 17,5–27,5, BM 27,5–47,5, GB ≥ 47,5 cm ; résineux GB ≥ 42,5 cm. Les bornes viennent du référentiel, paramètres JSON (ADR 0007).
5. **Carte de Couchey** avec ces parts, chacune avec son incertitude, et une comparaison à la couche indicative de la mission 019. La carte porte « non validée » tant que le critère n'est pas atteint.

## Moyens

- Dépôt typopeuplement, worktree `/home/user/wt-typo-020`, branche `travail-020`.
- Tests : `.claude/test-command`, avec `LC_ALL=C.UTF-8`.
- Cache LiDAR de Couchey : `scratchpad/couchey-reel7/donnees`.
- Pas de push par les agents.

## Temps de la main

**Tenir** : Pascal tranche la faisabilité (point 2) avant que le moindre modèle soit écrit.

## Rendu

**Décision de Pascal (2026-11-30) : « PSDRF d'abord, Groma ensuite ».** Points 3 à 5 faits par `dev` sur le PSDRF, par dérogation provisoire à l'ADR 0010 ([ADR 0020](../../docs/adr/0020-psdrf-derogation-provisoire-adr-0010.md), proposée).

- **Code** : `R/placettes_psdrf.R` (lecture, poids vérifiés contre la notice, G par classe de 5 cm et par groupe, part de taillis, parts PB/BM/GB, métriques du MNH sur disque moyennées sur l'incertitude du centre, saison du vol, filtres, blocs spatiaux, validation croisée) ; tests sur placettes construites à la main (`tests/testthat/test-placettes-psdrf.R`) ; paramètres dans `generique-ifn.json`, bloc `modele_placettes` (provisoires marqués) ; script `inst/scripts/psdrf-couchey.R`.
- **Poids** : 37 244 tiges de la GRECO C sur 37 244 conformes à la règle du jeu (cercle de 10 m sous 30 cm, angle fixe au-delà). Angles relus par site : dans la GRECO C, 2 % (sites 1 et 79) et 3 % ; sur le jeu entier, aussi 1 % et 4 %. **Écart à la notice** : sur les sites à 2 %, le jeu compte les tiges de 20 à 30 cm avec `R = max(10, D/2)`, au-delà du cercle de 10 m du § 4.4 (726 tiges, 2,3 % de la surface terrière de la GRECO C) ; la vérification suit le jeu.
- **Effectif minimal** de 100 placettes : provisoire, choisi par l'orchestrateur pour la mission 020, sans source.
- **Effectifs** (C20 / GRECO C) : zone 880 / 1 358 ; vol daté 880 / 1 347 ; écart ≤ 10 ans 225 / 564 (≤ 8 ans : 113 / 258) ; MNH 225 / 564 ; sans coupe 225 / 560. Retenu N = 10 : **560 placettes, 10 sites**.
- **Téléchargé** : MNH LiDAR HD par WMS-Raster, 1 358 fenêtres de 50 m (56 Mo, 2 min 43 s) et 21 blocs de 1 km pour Couchey (370 Mo) ; aucun nuage de points.
- **Validation croisée spatiale** (9 blocs de 20 km) : G total RMSE 12,8 m²/ha (nul 13,5) ; classes de 5 cm pas mieux que la moyenne ; parts PB RMSE 0,20 (nul 0,27), BM 0,23 (0,23), GB 0,25 (0,32) ; part de taillis 0,20 (0,23). Catégorie dominante : modèle 47,5 %, couche 019 48,6 %, base triviale 35,4 %.
- **Carte d'étude de Couchey** (`scratchpad/couchey-reel8/`, hors du dépôt) : parts pondérées PB 0,50, BM 0,37, GB 0,13 ; G total moyen 14,4 m²/ha ; part de taillis 0,45 ; 35 % des pixels hors du domaine des placettes. **Non livrée** (décision ci-dessous).
- **Décision de Pascal (2026-11-30) : « pas de carte, garder l'outil ».** La carte des parts PB/BM/GB n'est pas livrée : elle fait moins bien que la couche indicative de la mission 019, qui reste la référence pour la classe de diamètre. L'outil (`R/placettes_psdrf.R`, tests, bloc `modele_placettes`, script d'étude `inst/scripts/psdrf-couchey.R`) est gardé, **non branché dans la chaîne de carte** (vérifié : aucune de ses fonctions n'est appelée hors de son fichier, de ses tests et du script d'étude), pour réapprendre le modèle sur les placettes Groma (ADR 0010). Pour réessayer : plus de sites, des placettes au protocole, le nuage de points, la croissance corrigée (ADR 0020).
- **Hypothèse provisoire** (dite dans le code, `CODES_HORS_TABLE_PSDRF`) : `F.D`, `R.D`, `FRU`, `SAP` et `IND` sont dans `SpeciesCode.csv` mais sans nom latin ; `CORM` et `Het` sont absents de la table. Ils reçoivent le groupe que suggère leur abréviation : `F.D` feuillus (feuillu divers), `R.D` résineux (résineux divers), `FRU` feuillus (fruitier), `CORM` feuillus (cormier), `Het` feuillus (hêtre), `SAP` résineux (sapin) ; `IND` (indéterminé) sans groupe, écarté (4 tiges en GRECO C). Non sourcée, à confirmer. `COR` figure deux fois dans la table (Sorbus domestica, Cornus sp) : la première ligne est prise, deux feuillus.
- **Lecture de la table des essences** (relecture, M1) : en ISO-8859-1, elle est lue en octets puis convertie en UTF-8, indépendamment de la locale ; sous `LC_ALL=C`, l'ancienne lecture ne gardait que 91 lignes sur 128 (9,4 % des tiges sans groupe, sans alerte). Une lecture incomplète arrête maintenant la fonction ; test sous locale `C`.
- **Écart-type infinitesimal jackknife** de G : non reproductible (moyenne sur Couchey de 2,714 à 2,787 m²/ha sur trois exécutions) ; la RMSE de validation croisée fait foi.
- **Essai linéaire et corrélations** : ajoutés au script d'étude (« Essai de comparaison ») : G total R² 0,12, part PB 0,47 ; corrélations de 0,54 à 0,69 en valeur absolue.
- **Non fait** : nuage de points (métriques de pénétration), recalage arbres–MNH, correction de croissance, critère de l'ADR 0006 ; résineux non appris (presque absents).
