# Mission 021 — essences-taxref

> Ouverte le 2026-11-30 par l'orchestrateur de nemetonplateforme, à la demande de Pascal (« Oui, ouvre la mission TAXREF »), après la relecture de la mission 020.
> Constat de départ :
> - Dans la couche de diamètre de la mission 019 (`essence_hd`, `R/diametre.R`), les essences se reconnaissent par leur **libellé français** (BD Forêt, « Hêtre »). Une lecture mal encodée les remplaçait sans le dire par le chêne sessile ; c'est corrigé par une normalisation et un avertissement (relecture n° 4, m6).
> - Dans l'outil PSDRF de la mission 020 (`R/placettes_psdrf.R`), les groupes se tirent de `SpeciesCode.csv` (latin1). Plusieurs codes n'y ont pas de nom latin (`F.D`, `R.D`, `FRU`, `SAP`, `IND`). `CORM` et `Het` sont absents, et `COR` est en double.
> - sylvostation joint déjà ses espèces sur TAXREF `CD_NOM` puis `CD_REF`, version figée (`config.yml`, `taxref_version: "18"`). L'IFN publie en TAXREF v13 (`espar-cdref13.csv`).

## Mission

**En une phrase :** faire passer toutes les correspondances d'essences de typopeuplement par un **code** (TAXREF `CD_REF`, version figée), et jamais par un libellé, au moyen de tables de correspondance sourcées et versionnées : BD Forêt V2 → TAXREF, PSDRF → TAXREF, Fortin et al. 2019 (lerfob) → TAXREF. Le résultat ne doit plus dépendre de l'encodage ni de la locale.

## Attendu

1. **Référentiel.**
   - Version TAXREF figée dans la configuration, la même que celle de sylvostation (v18). Les tables de sylvostation sont à lire seulement, sans les copier si un lien suffit.
   - Seules les colonnes utiles sont versionnées (`CD_NOM`, `CD_REF`, nom latin, rang), en extrait, avec la licence de TAXREF (MNHN, à vérifier et citer).
2. **Tables de correspondance** dans `inst/extdata/`, en CSV UTF-8, une ligne par code source, avec les colonnes `code_source`, `libelle_source`, `cd_ref`, `nom_latin`, `groupe` (feuillu ou résineux), `source` et `remarque` :
   - **BD Forêt V2** : chaque essence ou mélange de la nomenclature. Un mélange porte un groupe sans `cd_ref`, et le dit.
   - **PSDRF** : chaque code de `SpeciesCode.csv`. Les codes sans nom latin (`F.D`, `R.D`, `FRU`, `SAP`, `IND`), les absents (`CORM`, `Het`) et le doublon `COR` sont traités un par un. Leur rattachement est **dit provisoire**, et aucun nom n'est inventé.
   - **Fortin 2019 / lerfob** : les 44 essences, avec leur code et leur `cd_ref`.
3. **Code.**
   - `essence_hd` et le classement du PSDRF passent par `cd_ref`, puis par le groupe.
   - Les libellés français ne servent plus qu'à l'affichage.
   - Les fichiers source sont lus en octets puis convertis, sans aucune dépendance à la locale.
   - Un code inconnu produit une erreur ou un avertissement qui le nomme, avec ses effectifs, et jamais un remplacement muet.
4. **Non-régression.**
   - Les sorties de Couchey (019 : types, classe de diamètre) sont identiques à `couchey-reel7` sous `C.UTF-8`, et identiques aussi sous `LC_ALL=C`.
   - Les effectifs et les chiffres du PSDRF (020) sont inchangés.
   - Un test passe sous une locale non UTF-8.
5. **Documentation.** Le référentiel (`docs/referentiels/`), les ADR 0019 et 0020 (une ligne chacune) et la fiche.

## Moyens

- Dépôt typopeuplement, sur une branche issue de `main` **après la fusion de la mission 020**.
- Tests : `.claude/test-command`, sous `LC_ALL=C.UTF-8` et sous `LC_ALL=C`, avec terra 1.7 et 1.9.
- TAXREF v18 : l'extrait de sylvostation (`inst/extdata/taxref_v18_extrait.csv`), à compléter si une essence y manque. La source est `assets.patrinat.fr`.

## Temps de la main

**Appuyer** : le dev propose les rattachements provisoires, et le relecteur les vérifie un à un.

## Rendu

Par `dev`, le 2026-11-30, branche `travail-021`.

**Référentiel.** TAXREF v18 figé dans `generique-ifn.json` (bloc `essences` : version, URL, MD5 `f3b4b9d7…`), la même archive que sylvostation (lue dans son cache, non copiée). L'extrait de sylvostation ne contient pas les essences : extrait propre `inst/extdata/essences/taxref_v18_essences.csv` (134 lignes : `CD_NOM`, `CD_REF`, `LB_NOM`, `RANG`, `ORDRE`). Licence : Licence Ouverte d'après data.gouv.fr (relevé de sylvostation), **non revérifiée** ici (data.gouv.fr injoignable) ; ni la page PatriNat ni `TAXREFv18.pdf` n'en citent ; référence conseillée Gargominy et al. 2025. Détail : `inst/extdata/essences/LISEZ-MOI.md`, `docs/referentiels/essences-taxref.md`.

**Tables** (`inst/extdata/essences/*_taxref_v18.csv`, script `inst/scripts/essences-taxref.R`) :

| Table | Lignes | Avec `cd_ref` | Provisoires |
|---|---|---|---|
| BD Forêt V2 (postes `CODE_TFV`, descriptif p. 9-12, 14-16, pages à revérifier) | 32 | 9 | 0 (vernaculaires contrôlés contre `NOM_VERN` de TAXREF) |
| PSDRF (`SpeciesCode.csv` + `CORM`, `Het`) | 129 | 121 | 17 : 10 noms corrigés (cd_ref proposé), 7 codes sans `cd_ref` (`F.D`, `R.D`, `FRU`, `SAP`, `COR`, `CORM`, `Het`) ; `IND` sans groupe |
| Fortin 2019 / lerfob | 44 | 44 | 0 |

**Code.** `essence_hd()` prend le `code_tfv` du pixel (nouvelle colonne de `classer_bdforet()` et `variables_structure_ifn()`) : substitution par code (`essences_substitution`, en `cd_ref`), sinon `cd_ref` de la table, puis essence de Fortin de même `cd_ref` si ses covariables existent, sinon défaut de la composition (en `cd_ref`). Code inconnu ou sans essence du modèle : avertissement nommé avec effectifs. `lire_psdrf()` tire `cd_ref`, `nom_latin` et `groupe` de la table PSDRF par le code ; code inconnu : avertissement nommé. Lecture des CSV en octets (`lire_csv_octets()`). `normaliser_essence()` et `CODES_HORS_TABLE_PSDRF` sont retirés.

**Non-régression.**
- Couchey sous `C.UTF-8` : `carte_types.csv`, `surface_par_type.csv`, `surface_classe_diametre.csv`, `fiche_validation.md` identiques octet pour octet à `couchey-reel7` ; valeurs des six rasters identiques.
- Sous `LC_ALL=C` : valeurs des rasters, `carte_types.csv`, pixels et hectares par type et par classe identiques. Mais le rendu Quarto du rapport échoue, des accents sortent en `<U+00E9>` dans les CSV de libellés et la fiche, et `surface_par_type.csv` est trié autrement. **Ce n'est pas dû à la mission** : `main` (1b27eda) sous `C` donne exactement les mêmes fichiers et la même erreur. Défaut préexistant, hors périmètre, à ouvrir en mission.
- PSDRF complet (238 719 tiges) sous les deux locales : groupe de chaque tige et surface terrière par classe identiques à `main`.

**Tests.** `.claude/test-command` : sous `C.UTF-8`, 249 tests R, 0 échec, 7 sautés, avec terra 1.7.65 et 1.9.60 ; pytest 17 réussis. Sous `LC_ALL=C` (terra 1.7.65) : les tests de la mission passent (tables, `essence_hd`, `lire_psdrf`, `classer_bdforet`, dont les tests de locale) ; **12 tests échouent, tous préexistants**, qui échouent aussi sur `main` (1b27eda) sous `C` (libellés accentués des sorties, de la fiche et du rapport) :
- `test-commune-sans-onf.R` : « titre « non calibré pour la SER » … », « carte générique : composition et drapeaux… », « rapport non calibré… (quarto) », « hauteur potentielle : milieu fourni… » ;
- `test-dev-houppiers.R` : « houppiers : entrées refusées » ;
- `test-dev-strates-chaine.R` : « strates : un point du terrain tombe dans le bon pixel… » ;
- `test-diametre-indicatif.R` : « classe indicative : probabilité, hors forêt exclu… » ;
- `test-rapport.R` : « parts de types… », « rendu : le rapport de démonstration… », « pipeline : le rapport se refait… », « étiquette : la démonstration ne dit jamais GSM… » ;
- `test-typer-peuplements.R` : « lancer_demo : chaîne sur données synthétiques… ».

Sur `main`, un 13e échouait aussi sous `C` (« essence_hd : accents, casse et encodage… ») ; il est remplacé par les tests par code, qui passent. `pkgdown::check_pkgdown()` : aucun problème.

**Reste.** Vérification un à un des 17 rattachements PSDRF provisoires par le relecteur ; licence de TAXREF à confirmer ; défaut des sorties texte sous `LC_ALL=C` (préexistant).

**Reprise après relecture (2026-11-30).** M1 : `FF2G53-53` (pin laricio ou pin noir) devient un regroupement, groupe seulement, sans `cd_ref` (9 postes avec `cd_ref` au lieu de 10) ; substitution `"FF2G53-53": "113683"` (Pinus nigra) ajoutée dans `generique-ifn.json`, source : ADR 0019 et descriptif p. 10 ; Couchey sous `C.UTF-8` toujours identique à `couchey-reel7`. Mineurs : remarques sans « NA ; » ; `libelle_source` vide en vrai NA (PSDRF) ; BOM écrit `\ufeff` ; compte des tests sous `C` corrigé (12, listés) ; descriptif de la BD Forêt : pages à revérifier, écart d'édition noté ; avertissement de `classer_bdforet()` sans colonne `code_tfv`, avec test ; notice PSDRF p. 8 citée pour `F.D`, `R.D`, `IND`.
