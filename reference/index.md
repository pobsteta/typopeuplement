# Package index

## Point d’entrée et démonstration

- [`typopeuplement`](https://pobsteta.github.io/typopeuplement/reference/typopeuplement-package.md)
  [`typopeuplement-package`](https://pobsteta.github.io/typopeuplement/reference/typopeuplement-package.md)
  : typopeuplement : carte du type de peuplement des forêts de France
  hexagonale
- [`typer_peuplements()`](https://pobsteta.github.io/typopeuplement/reference/typer_peuplements.md)
  : Typer les peuplements d'une emprise
- [`typer_srgs_gsm()`](https://pobsteta.github.io/typopeuplement/reference/typer_srgs_gsm.md)
  : Carte des types SRGS et des types GSM d'une emprise
- [`lancer_demo()`](https://pobsteta.github.io/typopeuplement/reference/lancer_demo.md)
  : Lancer la démonstration
- [`generer_jeu_synthetique()`](https://pobsteta.github.io/typopeuplement/reference/generer_jeu_synthetique.md)
  : Générer le jeu de données synthétique
- [`ecrire_livrables()`](https://pobsteta.github.io/typopeuplement/reference/ecrire_livrables.md)
  : Écrire les livrables d'une emprise

## Rapport de l’AOI (Quarto, targets)

Cartes des types, couche de confiance, état de preuve, limites.

- [`cibles_rapport()`](https://pobsteta.github.io/typopeuplement/reference/cibles_rapport.md)
  :

  Cibles `targets` du rapport

- [`rendre_rapport()`](https://pobsteta.github.io/typopeuplement/reference/rendre_rapport.md)
  : Rendre le rapport Quarto d'une AOI

- [`tables_rapport()`](https://pobsteta.github.io/typopeuplement/reference/tables_rapport.md)
  : Écrire les tables du rapport

- [`etat_de_preuve()`](https://pobsteta.github.io/typopeuplement/reference/etat_de_preuve.md)
  : Table « état de preuve » d'une carte

- [`limites_rapport()`](https://pobsteta.github.io/typopeuplement/reference/limites_rapport.md)
  : Section « Limites » d'une carte

- [`modele_rapport()`](https://pobsteta.github.io/typopeuplement/reference/modele_rapport.md)
  : Chemin du modèle de rapport Quarto

## AOI par commune, chaîne sans ONF et structure IFN

- [`aoi_commune()`](https://pobsteta.github.io/typopeuplement/reference/aoi_commune.md)
  : AOI centrée sur une commune

- [`carte_commune()`](https://pobsteta.github.io/typopeuplement/reference/carte_commune.md)
  : Carte du type de peuplement d'une commune, de bout en bout

- [`classe_diametre()`](https://pobsteta.github.io/typopeuplement/reference/classe_diametre.md)
  : Classe de grosseur d'un diamètre (PB, BM, GB)

- [`classe_diametre_indicative()`](https://pobsteta.github.io/typopeuplement/reference/classe_diametre_indicative.md)
  : Classe de diamètre indicative de l'arbre dominant, par pixel

- [`climat_hd()`](https://pobsteta.github.io/typopeuplement/reference/climat_hd.md)
  : Température et précipitations de mars à septembre au point
  climatique le plus proche

- [`coefficients_hd()`](https://pobsteta.github.io/typopeuplement/reference/coefficients_hd.md)
  : Coefficients de la relation hauteur-diamètre de Fortin et al. (2019)

- [`controle_foret_ouverte()`](https://pobsteta.github.io/typopeuplement/reference/controle_foret_ouverte.md)
  : Contrôle de cohérence : « forêt ouverte » de la BD Forêt contre les
  types en forêt ouverte du LiDAR

- [`diametre_hd()`](https://pobsteta.github.io/typopeuplement/reference/diametre_hd.md)
  : Diamètre d'un arbre de hauteur H : inversion de la relation de
  Fortin et al. (2019)

- [`ecrire_classe_diametre()`](https://pobsteta.github.io/typopeuplement/reference/ecrire_classe_diametre.md)
  : Écrire la couche de classe de diamètre indicative

- [`ecrire_hauteur_potentielle()`](https://pobsteta.github.io/typopeuplement/reference/ecrire_hauteur_potentielle.md)
  : Écrire la couche de hauteur potentielle (prototype)

- [`ecrire_variables_hpot()`](https://pobsteta.github.io/typopeuplement/reference/ecrire_variables_hpot.md)
  :

  Ecrire `variables.tif` (bande `h_pot`) et la liste des cellules de
  foret sans plafond

- [`livrer_hpot_station()`](https://pobsteta.github.io/typopeuplement/reference/livrer_hpot_station.md)
  : Livrer le plafond h_pot d'une zone sur la grille de sa carte de
  station

- [`ajouter_contrat_station()`](https://pobsteta.github.io/typopeuplement/reference/ajouter_contrat_station.md)
  :

  Ajouter le contrat `station-gradients-v1` à un livrable

- [`grille_depuis_emprise()`](https://pobsteta.github.io/typopeuplement/reference/grille_depuis_emprise.md)
  :

  Grille alignee sur la regle de sylvigenese (`grid_template()`)

- [`grille_depuis_station()`](https://pobsteta.github.io/typopeuplement/reference/grille_depuis_station.md)
  : Grille lue sur la carte de station (mission 209)

- [`hauteur_potentielle_aoi()`](https://pobsteta.github.io/typopeuplement/reference/hauteur_potentielle_aoi.md)
  :

  Plafond de hauteur `h_pot` sur toute l'emprise

- [`structure_chm_grille()`](https://pobsteta.github.io/typopeuplement/reference/structure_chm_grille.md)
  : Structure d'un MHC sur une grille : hauteur de reference et couvert

- [`mnt_lidar_hd()`](https://pobsteta.github.io/typopeuplement/reference/mnt_lidar_hd.md)
  : MNT du LiDAR HD d'une liste de dalles

- [`essence_hd()`](https://pobsteta.github.io/typopeuplement/reference/essence_hd.md)
  : Essence du modèle pour un pixel

- [`table_essences()`](https://pobsteta.github.io/typopeuplement/reference/table_essences.md)
  : Table de correspondance des essences vers TAXREF

- [`taxref_essences()`](https://pobsteta.github.io/typopeuplement/reference/taxref_essences.md)
  : Extrait de TAXREF des essences

- [`hauteur_hd()`](https://pobsteta.github.io/typopeuplement/reference/hauteur_hd.md)
  : Hauteur d'un arbre de diamètre D (relation de Fortin et al., 2019)

- [`sigma_hauteur_hd()`](https://pobsteta.github.io/typopeuplement/reference/sigma_hauteur_hd.md)
  : Écart-type de prédiction de la hauteur (Fortin et al., 2019, éq. 3)

- [`phrase_parts_ser()`](https://pobsteta.github.io/typopeuplement/reference/phrase_parts_ser.md)
  : Phrase des parts de SER d'une AOI, pour la fiche et le rapport

- [`contour_commune()`](https://pobsteta.github.io/typopeuplement/reference/contour_commune.md)
  : Contour d'une commune, depuis son code INSEE

- [`ser_de_aoi()`](https://pobsteta.github.io/typopeuplement/reference/ser_de_aoi.md)
  : SER d'une AOI, déduite de son contour

- [`grille_aoi()`](https://pobsteta.github.io/typopeuplement/reference/grille_aoi.md)
  : Grille de 26,6 m sur une AOI

- [`couches_onf_absentes()`](https://pobsteta.github.io/typopeuplement/reference/couches_onf_absentes.md)
  : Couches de l'ONF absentes, et ce qui les remplace

- [`dalles_lidar_hd()`](https://pobsteta.github.io/typopeuplement/reference/dalles_lidar_hd.md)
  : Dalles LiDAR HD de l'IGN sur une AOI

- [`telecharger_mnh_lidar_hd()`](https://pobsteta.github.io/typopeuplement/reference/telecharger_mnh_lidar_hd.md)
  : Télécharger les MNH LiDAR HD d'une liste de dalles

- [`hauteurs_mnh()`](https://pobsteta.github.io/typopeuplement/reference/hauteurs_mnh.md)
  : Comptes de hauteurs d'un MNH

- [`hauteurs_dalle()`](https://pobsteta.github.io/typopeuplement/reference/hauteurs_dalle.md)
  : Comptes de hauteurs d'une dalle LiDAR HD

- [`cellules_dalle_lidar()`](https://pobsteta.github.io/typopeuplement/reference/cellules_dalle_lidar.md)
  : Cellules de 1 m d'une dalle de nuage de points

- [`comptes_hauteurs()`](https://pobsteta.github.io/typopeuplement/reference/comptes_hauteurs.md)
  : Comptes de premiers retours par pixel et par classe de hauteur

- [`metriques_hauteur()`](https://pobsteta.github.io/typopeuplement/reference/metriques_hauteur.md)
  : Hauteur dominante et couvert par pixel, depuis les comptes de
  hauteurs

- [`variables_sans_onf()`](https://pobsteta.github.io/typopeuplement/reference/variables_sans_onf.md)
  : Variables de la chaîne sans les rasters de l'ONF

- [`lire_bdforet()`](https://pobsteta.github.io/typopeuplement/reference/lire_bdforet.md)
  : BD Forêt V2 de l'IGN sur une AOI

- [`classer_bdforet()`](https://pobsteta.github.io/typopeuplement/reference/classer_bdforet.md)
  : Masque forêt et composition d'après la BD Forêt V2

- [`structure_ifn_pixels()`](https://pobsteta.github.io/typopeuplement/reference/structure_ifn_pixels.md)
  : Structure verticale à la manière de l'IFN, par pixel

- [`variables_structure_ifn()`](https://pobsteta.github.io/typopeuplement/reference/variables_structure_ifn.md)
  : Variables de la chaîne : structure IFN, masque forêt de la BD Forêt

- [`titre_non_calibre()`](https://pobsteta.github.io/typopeuplement/reference/titre_non_calibre.md)
  : Titre d'un rapport ou d'une carte sans typologie locale

## Placettes PSDRF et modèle PB/BM/GB (provisoire, ADR 0020)

- [`lire_psdrf()`](https://pobsteta.github.io/typopeuplement/reference/lire_psdrf.md)
  : Lire le jeu PSDRF (premier cycle)
- [`groupe_essence_psdrf()`](https://pobsteta.github.io/typopeuplement/reference/groupe_essence_psdrf.md)
  : Groupe d'essences (feuillus ou résineux) d'un nom latin
- [`verifier_poids_psdrf()`](https://pobsteta.github.io/typopeuplement/reference/verifier_poids_psdrf.md)
  : Vérifier les poids par tige du PSDRF contre la notice
- [`surface_terriere_psdrf()`](https://pobsteta.github.io/typopeuplement/reference/surface_terriere_psdrf.md)
  : Surface terrière par placette, par classe de diamètre et par groupe
  d'essences
- [`parts_pbbmgb()`](https://pobsteta.github.io/typopeuplement/reference/parts_pbbmgb.md)
  : Parts de petits, moyens et gros bois en surface terrière
- [`metriques_mnh_placette()`](https://pobsteta.github.io/typopeuplement/reference/metriques_mnh_placette.md)
  : Métriques de hauteur d'un ensemble de cellules de MNH
- [`metriques_mnh_disque()`](https://pobsteta.github.io/typopeuplement/reference/metriques_mnh_disque.md)
  : Métriques du MNH sur un disque, moyennées sur l'incertitude du
  centre
- [`saison_vol()`](https://pobsteta.github.io/typopeuplement/reference/saison_vol.md)
  : Saison du vol LiDAR : hors feuilles, en feuilles ou mixte
- [`filtrer_placettes_psdrf()`](https://pobsteta.github.io/typopeuplement/reference/filtrer_placettes_psdrf.md)
  : Filtres de qualité des placettes PSDRF (garde-fous de l'ADR 0020)
- [`blocs_spatiaux()`](https://pobsteta.github.io/typopeuplement/reference/blocs_spatiaux.md)
  : Blocs spatiaux pour la validation croisée
- [`validation_croisee_blocs()`](https://pobsteta.github.io/typopeuplement/reference/validation_croisee_blocs.md)
  : Validation croisée spatiale par blocs d'une forêt aléatoire, avec
  modèle nul
- [`erreurs_continues()`](https://pobsteta.github.io/typopeuplement/reference/erreurs_continues.md)
  : Erreurs d'une prédiction continue : RMSE, biais, R²

## Autres fonctions

- [`agreger_grappes()`](https://pobsteta.github.io/typopeuplement/reference/agreger_grappes.md)
  : Agréger en grappes

- [`ajuster_hauteur_potentielle()`](https://pobsteta.github.io/typopeuplement/reference/ajuster_hauteur_potentielle.md)
  : Ajuster le modèle de hauteur potentielle

- [`ajuster_modeles_dendro()`](https://pobsteta.github.io/typopeuplement/reference/ajuster_modeles_dendro.md)
  : Ajuster les modèles dendrométriques

- [`appartenances_types()`](https://pobsteta.github.io/typopeuplement/reference/appartenances_types.md)
  : Probabilités d'appartenance aux types d'une clé floue

- [`apprendre_hauteur_potentielle()`](https://pobsteta.github.io/typopeuplement/reference/apprendre_hauteur_potentielle.md)
  : Apprendre la hauteur potentielle sur des variables fournies

- [`calculer_relief()`](https://pobsteta.github.io/typopeuplement/reference/calculer_relief.md)
  : Calculer le relief sur la grille d'un jeu

- [`classer_types()`](https://pobsteta.github.io/typopeuplement/reference/classer_types.md)
  : Classer avec la clé floue d'une SER

- [`comparer_classifieurs()`](https://pobsteta.github.io/typopeuplement/reference/comparer_classifieurs.md)
  : Comparer forêts aléatoires, SVM et analyse discriminante

- [`comptes_strates()`](https://pobsteta.github.io/typopeuplement/reference/comptes_strates.md)
  : Comptes de points par strate

- [`controle_coherence()`](https://pobsteta.github.io/typopeuplement/reference/controle_coherence.md)
  : Contrôle de cohérence avec une couche de référence du producteur

- [`correspondance_types()`](https://pobsteta.github.io/typopeuplement/reference/correspondance_types.md)
  : Table de correspondance des types

- [`couches_onf()`](https://pobsteta.github.io/typopeuplement/reference/couches_onf.md)
  : Couches du jeu ONF « Paramètres forestiers LiDAR » et leur
  branchement

- [`couvert_depuis_comptes()`](https://pobsteta.github.io/typopeuplement/reference/couvert_depuis_comptes.md)
  : Couvert des strates à partir des comptes

- [`couvert_houppiers()`](https://pobsteta.github.io/typopeuplement/reference/couvert_houppiers.md)
  : Couvert des strates par houppier

- [`couvert_strates()`](https://pobsteta.github.io/typopeuplement/reference/couvert_strates.md)
  : Couvert des strates d'un nuage de points

- [`couvert_strates_dalle()`](https://pobsteta.github.io/typopeuplement/reference/couvert_strates_dalle.md)
  : Couvert des strates d'une dalle LiDAR HD (comptes)

- [`dalles_mnt_ign()`](https://pobsteta.github.io/typopeuplement/reference/dalles_mnt_ign.md)
  : Requêtes WMS-Raster du MNT de l'IGN sur une grille

- [`dalles_sur_aoi()`](https://pobsteta.github.io/typopeuplement/reference/dalles_sur_aoi.md)
  : Dalles LiDAR HD sur le contour d'une emprise

- [`decider_type()`](https://pobsteta.github.io/typopeuplement/reference/decider_type.md)
  : Décider du type à partir des probabilités

- [`ecart_courbes_station()`](https://pobsteta.github.io/typopeuplement/reference/ecart_courbes_station.md)
  : Écart aux courbes de station de nemeton

- [`erreurs_dendro()`](https://pobsteta.github.io/typopeuplement/reference/erreurs_dendro.md)
  : Erreurs des modèles dendrométriques hors échantillon

- [`executer_chaine()`](https://pobsteta.github.io/typopeuplement/reference/executer_chaine.md)
  : Exécuter la chaîne sur des tableaux de placettes et de pixels

- [`executer_chaine_fournie()`](https://pobsteta.github.io/typopeuplement/reference/executer_chaine_fournie.md)
  : Exécuter la chaîne sur des variables fournies par un producteur

- [`fiche_en_markdown()`](https://pobsteta.github.io/typopeuplement/reference/fiche_en_markdown.md)
  : Fiche de validation en Markdown

- [`fiche_validation()`](https://pobsteta.github.io/typopeuplement/reference/fiche_validation.md)
  : Fiche de validation d'une SER

- [`grappes_par_maille()`](https://pobsteta.github.io/typopeuplement/reference/grappes_par_maille.md)
  : Grappes de placettes par maille carrée

- [`greco_de_ser()`](https://pobsteta.github.io/typopeuplement/reference/greco_de_ser.md)
  : Grande région écologique (GRECO) d'une SER

- [`indicateurs_confusion()`](https://pobsteta.github.io/typopeuplement/reference/indicateurs_confusion.md)
  : Indicateurs d'une matrice de confusion

- [`lire_configuration()`](https://pobsteta.github.io/typopeuplement/reference/lire_configuration.md)
  : Lire la configuration effective d'une SER

- [`lire_parametres_lidar()`](https://pobsteta.github.io/typopeuplement/reference/lire_parametres_lidar.md)
  : Lire les paramètres forestiers LiDAR d'un producteur sur une emprise

- [`lisser_probabilites()`](https://pobsteta.github.io/typopeuplement/reference/lisser_probabilites.md)
  : Lisser les probabilités à l'échelle de lecture

- [`pixels_tnu()`](https://pobsteta.github.io/typopeuplement/reference/pixels_tnu.md)
  : Pixels que la clé dure range en TNU

- [`matrice_confusion()`](https://pobsteta.github.io/typopeuplement/reference/matrice_confusion.md)
  : Matrice de confusion

- [`milieu_pixels()`](https://pobsteta.github.io/typopeuplement/reference/milieu_pixels.md)
  : Variables de milieu, pixel par pixel

- [`niveau_modele()`](https://pobsteta.github.io/typopeuplement/reference/niveau_modele.md)
  : Niveau du modèle : SER ou grande région

- [`peuplements_adultes()`](https://pobsteta.github.io/typopeuplement/reference/peuplements_adultes.md)
  : Peuplements adultes fermés

- [`poids_transition()`](https://pobsteta.github.io/typopeuplement/reference/poids_transition.md)
  : Poids du modèle de la SER du pixel dans la bande de transition

- [`predire_dendro()`](https://pobsteta.github.io/typopeuplement/reference/predire_dendro.md)
  : Prédire les variables dendrométriques

- [`predire_dendro_validation()`](https://pobsteta.github.io/typopeuplement/reference/predire_dendro_validation.md)
  : Prédictions dendrométriques hors échantillon (validation croisée)

- [`predire_hauteur_potentielle()`](https://pobsteta.github.io/typopeuplement/reference/predire_hauteur_potentielle.md)
  : Prédire la hauteur potentielle et le rapport des hauteurs

- [`raccorder_probabilites()`](https://pobsteta.github.io/typopeuplement/reference/raccorder_probabilites.md)
  : Raccorder les probabilités de deux modèles de SER

- [`references_strates()`](https://pobsteta.github.io/typopeuplement/reference/references_strates.md)
  : Hauteurs de référence des strates

- [`segmenter_houppiers()`](https://pobsteta.github.io/typopeuplement/reference/segmenter_houppiers.md)
  : Segmenter les houppiers d'un nuage de points LiDAR HD

- [`sommets_houppiers()`](https://pobsteta.github.io/typopeuplement/reference/sommets_houppiers.md)
  : Sommets des houppiers d'une segmentation

- [`surface_terriere_arbre()`](https://pobsteta.github.io/typopeuplement/reference/surface_terriere_arbre.md)
  : Surface terrière d'un arbre

- [`telecharger_mnt_ign()`](https://pobsteta.github.io/typopeuplement/reference/telecharger_mnt_ign.md)
  : Télécharger le MNT de l'IGN sur la grille d'un jeu

- [`types_observes()`](https://pobsteta.github.io/typopeuplement/reference/types_observes.md)
  : Type observé : la clé à seuils durs appliquée aux mesures

- [`variables_placette()`](https://pobsteta.github.io/typopeuplement/reference/variables_placette.md)
  : Variables dendrométriques d'une placette

- [`variables_relief()`](https://pobsteta.github.io/typopeuplement/reference/variables_relief.md)
  :

  Variables de relief calculées par
  [`calculer_relief()`](https://pobsteta.github.io/typopeuplement/reference/calculer_relief.md)
