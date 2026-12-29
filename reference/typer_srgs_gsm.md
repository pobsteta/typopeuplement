# Carte des types SRGS et des types GSM d'une emprise

Branche la clé SRGS Auvergne-Rhône-Alpes (mission 016) dans la chaîne en
« variables fournies » et produit, sur une même emprise et avec les
mêmes variables, les deux cartes de l'AOI pilote (mission 018) : les **8
types SRGS** en légende prioritaire (forêts privées, ADR 0008), puis les
types de structure du GSM Alpes du Nord. Forêt publique et forêt privée
sont traitées de la même façon (arbitrage C14).

## Usage

``` r
typer_srgs_gsm(
  variables,
  ser = "H10",
  milieu = NULL,
  strates = NULL,
  sortie = NULL,
  aoi = NULL,
  graine = 0,
  configuration_srgs = system.file("extdata", "config", "srgs-aura.json", package =
    "typopeuplement"),
  configuration_gsm = system.file("extdata", "config", "vercors-h10.json", package =
    "typopeuplement"),
  reference_strates = "hpot",
  modele_hp = NULL,
  methode_strates = "hybride",
  nb_processus = nb_processus_defaut()
)
```

## Arguments

- variables:

  data.frame de pixels aux variables fournies
  ([`lire_parametres_lidar()`](https://pobsteta.github.io/typopeuplement/reference/lire_parametres_lidar.md))
  ; `NULL` : mode « pixels préparés ».

- ser:

  Nom de la SER dans la configuration.

- milieu:

  En mode « variables fournies », data.frame des variables de milieu
  (une ligne par ligne de `variables`) pour la hauteur potentielle, par
  exemple le relief tiré du MNT de l'IGN
  ([`milieu_pixels()`](https://pobsteta.github.io/typopeuplement/reference/milieu_pixels.md))
  ; ses attributs `variables_milieu` et `source` disent ce que voit la
  hauteur potentielle (sinon les `variables_milieu` de la configuration)
  ; `NULL` : hauteur potentielle vide et signalée partout.

- strates:

  En mode « variables fournies », couvert des strates du GSM pour la clé
  (colonnes `c1_<ref>` à `c4_<ref>`, `<ref>` étant `reference_strates`),
  calculé selon `methode_strates` :

  - `NULL` : pas de couvert ; une clé qui cite les strates les
    neutralise (groupe de types, drapeau `entre_deux`) et la fiche le
    dit ;

  - `list(tranches = ..., houppiers = ...)` : les deux sources du mode
    hybride ; `tranches` prend les formes ci-dessous (comptes, `.rds`,
    dalles) ; `houppiers` est une table de
    [`couvert_houppiers()`](https://pobsteta.github.io/typopeuplement/reference/couvert_houppiers.md)
    (ou son `.rds`), une segmentation de
    [`segmenter_houppiers()`](https://pobsteta.github.io/typopeuplement/reference/segmenter_houppiers.md)
    (le couvert est alors calculé avec la référence de la chaîne), ou
    des dalles ;

  - une table de
    [`couvert_houppiers()`](https://pobsteta.github.io/typopeuplement/reference/couvert_houppiers.md)
    ou une segmentation seule : source houppiers ;

  - un data.frame de
    [`couvert_depuis_comptes()`](https://pobsteta.github.io/typopeuplement/reference/couvert_depuis_comptes.md)
    (ou de
    [`comptes_strates()`](https://pobsteta.github.io/typopeuplement/reference/comptes_strates.md)
    avec `x`, `y`), ou les chemins de fichiers `.rds` qui en contiennent
    (par exemple les comptes de
    [`couvert_strates_dalle()`](https://pobsteta.github.io/typopeuplement/reference/couvert_strates_dalle.md),
    une dalle par fichier : ils sont additionnés) ; les lignes sont
    rattachées aux pixels par leurs coordonnées `x`, `y` (Lambert-93) ;
    ces couverts doivent avoir été calculés avec la même hauteur de
    référence que la chaîne (même milieu, même modèle de hauteur
    potentielle) ;

  - les chemins de dalles de nuage de points (`.las`, `.laz`,
    `.copc.laz`) : le couvert est calculé ici, avec la référence tirée
    de la chaîne (lasR requis ; choisir les dalles avec
    [`dalles_sur_aoi()`](https://pobsteta.github.io/typopeuplement/reference/dalles_sur_aoi.md))
    : tranches une dalle à la fois, houppiers en un seul `exec` avec
    tampon
    ([`segmenter_houppiers()`](https://pobsteta.github.io/typopeuplement/reference/segmenter_houppiers.md),
    paramètres par défaut) ; en hybride, la segmentation sert à retirer
    des tranches les retours des houppiers de la strate 1 ;

  - un data.frame de couverts déjà calculés (`c1_<ref>` à `c4_<ref>`,
    sans comptes ni `n_houppiers`) : pris tels quels, quelle que soit
    `methode_strates` (la fiche le dit).

- sortie:

  Dossier où écrire les livrables
  ([`ecrire_livrables()`](https://pobsteta.github.io/typopeuplement/reference/ecrire_livrables.md))
  ; `NULL` : rien n'est écrit.

- aoi:

  Emprise : data.frame de pixels préparés, objet `sf` ou chemin de
  GeoPackage (Lambert-93).

- graine:

  Graine du hasard ; remplace celle de la configuration.

- configuration_srgs:

  Chemin de la configuration de la clé SRGS ; par défaut
  `srgs-aura.json` du package.

- configuration_gsm:

  Chemin de la configuration de la clé GSM ; par défaut
  `vercors-h10.json` du package.

- reference_strates:

  Hauteur de référence des strates : `"hpot"` (hauteur potentielle sans
  enveloppe, h_pot / k ; **par défaut, provisoire**, décision du
  2026-11-22), `"hpot_k"` (h_pot) ou `"h0"` (h_dom). Voir
  [`references_strates()`](https://pobsteta.github.io/typopeuplement/reference/references_strates.md).

- modele_hp:

  En mode « variables fournies », modèle de hauteur potentielle déjà
  appris
  ([`apprendre_hauteur_potentielle()`](https://pobsteta.github.io/typopeuplement/reference/apprendre_hauteur_potentielle.md)),
  par exemple sur tout le massif, appliqué aux pixels de l'emprise ;
  `NULL` : appris sur les pixels de l'emprise. Demande `milieu`.

- methode_strates:

  Méthode du couvert des strates (mission 013, plan validé par Pascal le
  2026-11-23) : `"hybride"` (**par défaut**) : strate 1 par les
  houppiers, strates 2 à 4 par les tranches de hauteur corrigées de
  l'occlusion, sans les retours qui tombent dans les houppiers de la
  strate 1 (décision du 2026-11-23 ; il faut une segmentation unique et
  des tranches calculées depuis les dalles, ou des comptes de
  [`couvert_strates_dalle()`](https://pobsteta.github.io/typopeuplement/reference/couvert_strates_dalle.md)
  avec `houppiers`), déclarées estimées (`part_retours_sous_s1`) ;
  `"houppiers"` : les quatre strates par les houppiers vus du dessus ;
  `"tranches"` : les quatre par les tranches (mission 008). Les colonnes
  `c1_<ref>` à `c4_<ref>` gardent leurs noms. Une source manquante pour
  la méthode arrête la chaîne.

- nb_processus:

  Nombre de processus pour calculer le couvert des strates depuis des
  dalles (mission 211) : une dalle par processus pour les tranches
  (chaque processus donne un seul fil à lasR). La segmentation des
  houppiers garde le réglage de lasR. Par défaut `min(4, cœurs - 1)` ;
  le **plafond de 4 est une valeur provisoire** qui protège la mémoire
  (un calcul de Léoncel seul monte à 14 Go, et chaque processus de plus
  en ajoute). Avec `1`, le calcul est séquentiel. Les couverts sont les
  mêmes quel que soit ce nombre, à l'écart près de lasR, qui ne rend pas
  deux fois les mêmes comptes (environ 2e-4 en relatif, mesuré sur
  Léoncel, même sans parallélisme).

## Value

Liste `srgs` et `gsm` (objets `typo_resultat`), invisible si `sortie`
est donné.

## Details

Livrables dans `sortie` : ceux de la clé GSM
([`ecrire_livrables()`](https://pobsteta.github.io/typopeuplement/reference/ecrire_livrables.md)
: `type_peuplement.tif`, `variables.tif`, `confiance.tif`, fiche,
tables) ; pour la clé SRGS, `type_peuplement_srgs.tif`,
`confiance_srgs.tif`, `fiche_validation_srgs.md` et
`correspondance_types_srgs.csv` (noms que lit `legendes_livrables()`).
Un pixel que la clé SRGS ne décrit pas (types GSM R, L, C, CH, boisement
de hauteur potentielle \< 15 m) n'a pas de type SRGS : le drapeau
`hors_cle` de `confiance_srgs.tif` le porte, sans repli sur un autre
type.

Le couvert des strates est calculé **une seule fois** pour les deux
cartes (mission 211) : il ne dépend pas de la clé, seulement des nuages
et de la hauteur de référence, la même pour les deux. Si les deux
typages donnaient des hauteurs de référence différentes, le couvert
serait recalculé (jamais de résultat périmé).
