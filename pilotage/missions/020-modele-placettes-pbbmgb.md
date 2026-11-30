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

(à remplir)
