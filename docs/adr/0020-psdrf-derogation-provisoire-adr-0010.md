# ADR 0020 — Placettes PSDRF : dérogation provisoire à l'ADR 0010 pour le modèle PB/BM/GB

- **Date :** 2026-11-30
- **Statut :** proposée par `dev` (mission 020) ; **à valider par Pascal**. Premier ajustement fait ; décision de Pascal du 2026-11-30 : « pas de carte, garder l'outil » (voir la section dédiée)
- **Tranchée par :** Pascal pour la voie (« PSDRF d'abord, Groma ensuite », 2026-11-30) ; les garde-fous et leurs seuils ci-dessous sont proposés, non tranchés
- **Complète, sans la modifier :** ADR 0010 (placettes), pour la durée du provisoire ; précise ADR 0006 (validation) et ADR 0007 (surface terrière par classe)

## La décision en une phrase

Un modèle de surface terrière par classe de 5 cm et par groupe d'essences, et de part de taillis, à partir du MNH LiDAR HD, a été ajusté à titre d'étude sur les placettes du premier cycle du PSDRF des réserves forestières (GRECO C), **par dérogation provisoire à l'ADR 0010** ; il fait moins bien que la couche indicative de la mission 019 : **pas de carte livrée** (décision de Pascal du 2026-11-30, « pas de carte, garder l'outil ») ; l'outil (lecture, filtres, métriques, validation par blocs) est gardé, non branché dans la chaîne, pour réapprendre le modèle sur les placettes Groma relevées au protocole de l'ADR 0010.

## Contexte

L'inventaire de l'`acquereur` (mission 020, point 1) n'a trouvé aucune source publique conforme à l'ADR 0010 en C20 ni dans la GRECO C. La seule source publique en zone est le PSDRF, premier cycle (Cateau et al. 2024, *Ecology* 105(7) e4324 ; Zenodo doi:10.5281/zenodo.11064978, **CC BY 4.0**) : 880 placettes en C20, 1 358 dans la GRECO C, dont 122 à 2 km de Couchey. Pascal a choisi le 2026-11-30 : « PSDRF d'abord, Groma ensuite ». Un brief a été déposé dans groma.

## Ce qui sort de l'ADR 0010

| Exigence de l'ADR 0010 | PSDRF, premier cycle | Conséquence |
|---|---|---|
| Placette de 15 m de rayon | **cercle de 10 m** pour les tiges vivantes de 7,5 à 30 cm, **angle fixe de 3 %** (relascope) au-delà : une tige de D cm compte jusqu'à D/3 m (notice du 22/02/2012, § 4.3 et 4.4). L'angle est adaptable par site (§ 4.3, remarque 2) : dans la GRECO C, 2 % (sites 1 et 79) et 3 % ; sur le jeu entier, aussi 1 % et 4 %. **Écart à la notice** : sur les sites à 2 %, le jeu compte les tiges de 20 à 30 cm avec `R = max(10, D/2)`, au-delà du cercle de 10 m du § 4.4 (726 tiges, 2,3 % de la surface terrière de la GRECO C) | la surface terrière est estimée sans biais (poids publiés `Nha`, vérifiés contre la règle du jeu : 37 244 tiges sur 37 244 en GRECO C, la notice étant suivie sauf l'écart ci-contre), mais sur une emprise qui dépend du diamètre : 314 m² pour les PB, contre 707 m² pour le disque du pixel ; les GB sont vus jusqu'à 16 à 25 m |
| Centre au GNSS de précision, au mètre | centre « connu à 5 m près » (notice, § 1.3), par cheminement ou GPS ; **aucune précision publiée** par placette | les métriques LiDAR sont moyennées sur l'incertitude du centre (voir les garde-fous) ; le recalage arbres–MNH n'est pas fait |
| Écart au vol LiDAR HD fixé au pilote, sans coupe | relevés 2005-2019, vols 2021-2025 : **3 à 19 ans d'écart** | filtre d'écart (paramètre) et filtre de coupe ; la croissance entre relevé et vol n'est pas corrigée |
| Couvert des strates | absent | sans effet ici (pas de clé GSM) |
| Groupes d'essences | groupe tiré du code d'essence par la table PSDRF → TAXREF v18 (mission 021, `docs/referentiels/essences-taxref.md` ; codes sans nom latin, absents ou en double : groupe provisoire, sans `cd_ref`) ; **presque aucun résineux** : 449 tiges sur 24 748 en C20, 53 placettes sur 880 avec un résineux autre que l'if ou le genévrier | le groupe résineux n'est appris que par catégorie (sous-PB, PB, BM, GB), pas par classe de 5 cm ; ses prédictions ne sont pas fiables |
| Origine des tiges | présente (`Coppice`, notée sous 30 cm surtout) | part de taillis calculable |

## Garde-fous (chacun paramétré dans `generique-ifn.json`, bloc `modele_placettes`, et compté)

1. **Zone** : placette dans la GRECO C (jointure GeoData INRAE de l'`acquereur`) ; effectifs rendus aussi pour C20.
2. **Écart vol − relevé** au plus N ans (année de début d'acquisition de la dalle moins année du relevé) ; N = 10 retenu, 8 essayé. **Provisoire**, sans source.
3. **Pas de coupe détectée** : le PSDRF ne publie pas de hauteur d'arbre ; le critère est le couvert. Une placette qui porte au moins 10 m²/ha au relevé mais dont moins de 30 % du disque centré de 15 m dépasse 5 m au MNH est écartée (coupe, ou centre très décalé). Une coupe fait tomber le couvert, la croissance non. **Seuils provisoires, sans source.**
4. **Vol hors feuilles signalé** : saison du vol de la dalle (hors feuilles, en feuilles, mixte ; mois de feuillaison provisoires : mai à octobre) ; les erreurs sont rendues par saison. La saison n'est pas un prédicteur.
5. **Incertitude du centre** : chaque métrique est la **moyenne** des métriques du disque de 15 m centré sur la placette et des 8 disques centrés à 5 m de lui (8 directions). C'est l'espérance de la métrique quand le centre est à environ 5 m près. Le **même opérateur** est appliqué au centre de chaque pixel de la carte : la variable a la même définition à l'apprentissage et à la prédiction, au prix d'un lissage (emprise effective d'environ 20 m de rayon). Écarté : un disque unique de 20 m (ne correspond plus à la référence de 15 m de l'ADR 0006) ; la métrique du seul disque centré (erreur sur la variable, qui atténue les pentes du modèle).
6. **Effectif minimal** : sous 100 placettes retenues en C20 ou dans la GRECO C, pas de modèle. **Provisoire, choisi par l'orchestrateur pour la mission 020, sans source.**

## Modèle essayé (étude)

- Métriques du **MNH LiDAR HD** de l'IGN (0,5 m), lues par fenêtres de 50 m au service WMS-Raster (`IGNF_LIDAR-HD_MNH_ELEVATION.ELEVATIONGRIDCOVERAGE.LAMB93`) : moyenne, écart-type, quantiles 10 à 99, maximum, parts de surface au-dessus de 2, 5, 10, 15, 20 et 25 m. Le nuage de points n'est pas lu (volume) : les métriques de pénétration sous le couvert manquent.
- Une forêt aléatoire `ranger` (ADR 0004) par cible : surface terrière des feuillus par classe de 5 cm (10 à 80, la dernière ouverte), des résineux par catégorie, part de taillis, et G total en modèle direct (pour l'écart-type par infinitesimal jackknife). G total et parts PB/BM/GB sont **sommés à partir des classes** (additifs par construction, méthode A de l'ADR 0007).
- Bornes : celles du référentiel (`diametre_indicatif.bornes_cm`, ADR 0007, décision de Pascal du 2026-11-30).
- **Validation croisée spatiale par blocs** de 20 km, un site entier par bloc (ADR 0006, C11) ; RMSE et biais par classe, sur G et sur les parts ; comparaison au modèle nul (moyenne des autres blocs) et à la couche indicative de la mission 019 (ADR 0019), aux placettes.
- Incertitude des parts : RMSE de validation croisée par tercile de capital prédit ; écart-type de G total par infinitesimal jackknife, **non reproductible** d'une exécution à l'autre (moyenne sur Couchey de 2,714 à 2,787 m²/ha sur trois exécutions, cause non élucidée) : la RMSE de validation croisée est le chiffre de référence.

## Résultat du premier ajustement et décision de Pascal (2026-11-30)

**Placettes** : 560 de la GRECO C après filtres (écart vol − relevé ≤ 10 ans, sans coupe), dont 225 en C20, **dans 10 sites seulement** (9 blocs de validation de 20 km). Écart ≤ 8 ans : 258 et 113.

**Validation croisée spatiale par blocs** (forêt `ranger` par cible, métriques du MNH) :

| Variable | RMSE | Biais | R² | RMSE du modèle nul |
|---|---|---|---|---|
| G total (m²/ha) | 12,8 | +0,2 | −0,01 | 13,5 |
| G capital (m²/ha) | 11,4 | 0,0 | 0,19 | 13,4 |
| Part PB | 0,20 | −0,01 | 0,42 | 0,27 |
| Part BM | 0,23 | +0,02 | −0,02 | 0,23 |
| Part GB | 0,25 | −0,01 | 0,29 | 0,32 |
| Part de taillis | 0,20 | 0,00 | 0,14 | 0,23 |
| G par classe de 5 cm (feuillus) | — | — | −0,05 à 0,11 | — |

Catégorie dominante (PB, BM, GB) sur 356 placettes : modèle 47,5 %, **couche indicative de la mission 019 48,6 %**, base triviale 35,4 %. En C20 seule, G total est biaisé de +6,9 m²/ha. Les résineux (4 catégories) font moins bien que la moyenne. Le filtre de coupe n'écarte que 4 placettes ; le site 29, à 2 km de Couchey, est écarté (13 à 17 ans d'écart). Couchey sort en partie du domaine des placettes (35 % des pixels sous le 5e centile de h_q95 : 15,0 m de médiane contre 26,2).

**Lecture.** Le signal existe dans les placettes : corrélations de 0,54 à 0,69 en valeur absolue entre h_moy ou h_q95 et G capital, part PB, part GB. Mais avec 10 sites, les écarts entre sites dominent et la forêt aléatoire n'apprend pas un niveau de G qui se transpose d'un site à l'autre. Un **modèle linéaire** à quatre métriques (h_moy, h_q95, couvert_20, h_sd), validé par les mêmes blocs, fait un peu mieux : G total RMSE 12,0 (R² 0,12), G capital 10,7 (0,28), part PB 0,19 (0,47), part GB 0,24 (0,33). Corrélations et modèle linéaire sont calculés par le script d'étude (`inst/scripts/psdrf-couchey.R`, section « Essai de comparaison ») ; ils ont d'abord été obtenus par un essai hors du dépôt, puis ajoutés au script et recalculés à l'identique.

**Indépendance des blocs.** Les sites 76 et 192 sont à 13,9 km l'un de l'autre, dans deux blocs différents : une autocorrélation spatiale entre eux est possible et rendrait la validation un peu optimiste pour ces deux sites ; la portée de l'autocorrélation n'a pas été mesurée (ADR 0006 : blocs « selon la portée de l'autocorrélation »).

**Décision de Pascal (2026-11-30) : « pas de carte, garder l'outil ».**
- **Pas de carte livrée** : le modèle fait moins bien que la couche 019 (ADR 0019), qui reste la référence pour la classe de diamètre. La carte d'étude de Couchey reste hors du dépôt.
- **L'outil est gardé** (`R/placettes_psdrf.R`, ses tests, le bloc `modele_placettes` du JSON, le script d'étude `inst/scripts/psdrf-couchey.R`), **non branché dans la chaîne de carte**, en attente des placettes Groma au protocole de l'ADR 0010.

**Ce qu'il faudrait pour réessayer :**
- **plus de sites** : avec 10 sites, les écarts entre sites dominent et ne se transposent pas d'un bloc à l'autre ;
- **des placettes au protocole de l'ADR 0010** : 15 m de rayon, centre au GNSS de précision, relevées à quelques années du vol (Groma) ;
- **le nuage de points** : métriques de pénétration et de distribution verticale, pour voir les petits bois sous le couvert ;
- **la croissance corrigée** entre le relevé et le vol (ou des relevés contemporains du vol) ;
- des blocs fondés sur la portée mesurée de l'autocorrélation ;
- et, à essayer sur ces données, un modèle plus simple (le modèle linéaire ci-dessus).

## Ce que la dérogation coûte

- La comparabilité avec le protocole : les cibles ne sont pas celles de la placette de 15 m de référence (emprises variables, centre à 5 m).
- La justesse temporelle : 3 à 10 ans de croissance non corrigée ; un biais vers le bas des classes est attendu (les arbres ont grossi depuis le relevé).
- Les résineux : le modèle n'en a presque pas vu ; leurs prédictions ne sont pas fiables.
- La finesse spatiale : métriques lissées sur environ 20 m.
- Le biais de sélection : des réserves (vieilles forêts, gestion extensive) ne représentent pas les forêts privées de la GRECO C.
- Aucune validation au sens de l'ADR 0006 : la validation croisée est faite sur les mêmes placettes hors protocole ; le critère de passage n'est pas évalué.

## Durée

Provisoire : jusqu'aux premières placettes Groma au protocole de l'ADR 0010 (brief déposé dans groma), sur lesquelles l'outil réapprend le modèle ; le PSDRF peut alors servir de comparaison. L'ADR 0010 reste la règle ; aucune autre source ne peut s'appuyer sur la présente dérogation.

## Le crible FRANCE

| Lettre | Question | Réponse (une ligne) | Ce que ça coûte | Prêts à payer ? |
|---|---|---|---|---|
| **F**rugale | Plus simple qui tienne ? | Un jeu public déjà là, le MNH par fenêtres (56 Mo pour 1 358 placettes), une forêt par classe | Pas de nuage de points | À trancher (Pascal) |
| **R**esponsable | Qui répond ? | `dev` propose ; Pascal a choisi la voie puis « pas de carte » ; aucune carte livrée, l'outil n'est pas branché dans la chaîne | Pas de preuve de justesse au sens de l'ADR 0006 | Oui (Pascal : pas de carte) |
| **A**nticiper | Si l'imprévu arrive ? | Garde-fous paramétrés ; l'outil est réutilisé sur les placettes Groma | Refaire le modèle | Oui |
| **N**ovateur | Idées étranges écoutées ? | Métriques moyennées sur l'incertitude du centre ; inventaire de réserves en calibration | Lissage | À trancher (Pascal) |
| **C**oût | Coût à l'ensemble ? | Quelques minutes de calcul, aucun terrain | Biais des réserves et du temps | À trancher (Pascal) |
| **É**cologique | Réutilisation ? | Jeu CC BY 4.0, cité ; code réutilisable pour les placettes Groma | — | Oui |

## Valeurs sacrifiées

Le protocole de l'ADR 0010 pendant le provisoire ; la justesse sur les résineux ; la finesse spatiale ; la représentativité des forêts privées.

## Sources

- Cateau E. et al. (2024), *Ecology* 105(7) e4324, doi:10.1002/ecy.4324 ; jeu : Zenodo doi:10.5281/zenodo.11064978 (CC BY 4.0), archive `PSDRF_C1_2023`.
- Notice d'utilisation du protocole de suivi des espaces forestiers (PSDRF), 22/02/2012, § 1.3, 4.3, 4.4 : https://www.cevennes-parcnational.fr/sites/cevennes-parcnational.fr/files/available_docs/notice_psdrf.pdf
- Inventaire de l'`acquereur`, mission 020, point 1 (2026-11-30).
- IGN, LiDAR HD, MNH 0,5 m, service WMS-Raster https://data.geopf.fr/wms-r ; dates de vol : index `IGNF_LIDAR-HD_METADONNEE:metadata` ; licence : voir ADR 0019 (non confirmée sur la page officielle de l'IGN).
- Code : `R/placettes_psdrf.R`, `inst/scripts/psdrf-couchey.R`, tests `tests/testthat/test-placettes-psdrf.R`.

## Question de contrôle

Cette décision tient-elle nos six valeurs, et que sommes-nous prêts à payer pour cela ?
