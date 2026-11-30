# Correspondances d'essences par code TAXREF (mission 021)

Toutes les correspondances d'essences de typopeuplement passent par un **code** : le code de la source, puis son `cd_ref` TAXREF (version figée **v18**, la même que sylvostation, `config.yml` : `taxref_version: "18"`), puis le groupe (feuillus, résineux). Les libellés français ne servent qu'à l'affichage. Lecture : `table_essences()`, `taxref_essences()` (`R/essences.R`) ; version : bloc `essences` de `inst/extdata/config/generique-ifn.json`.

## Fichiers

| Fichier | Lignes | Contenu |
|---|---|---|
| `taxref_v18_essences.csv` | 134 | Extrait de TAXREF v18 : `CD_NOM`, `CD_REF`, `LB_NOM`, `RANG`, `ORDRE` des noms rattachés et de leurs noms de référence |
| `bdforet_v2_taxref_v18.csv` | 32 | Postes `CODE_TFV` de la BD Forêt V2 ; 9 avec `cd_ref`, 0 provisoire |
| `psdrf_taxref_v18.csv` | 129 | Codes de `SpeciesCode.csv` du PSDRF (127 codes distincts), plus `CORM` et `Het` de `Trees.csv` ; 121 avec `cd_ref`, 17 provisoires |
| `fortin2019_taxref_v18.csv` | 44 | Essences de la relation hauteur-diamètre de Fortin et al. (2019), code de la bibliothèque `lerfobforesttools` ; 44 avec `cd_ref`, 0 provisoire |

Colonnes des tables de correspondance, en CSV UTF-8, une ligne par code source : `code_source`, `libelle_source`, `cd_ref`, `nom_latin` (`LB_NOM` du nom de référence TAXREF), `groupe` (`feuillus`, `resineux`, `mixte` pour un mélange de la BD Forêt, vide sinon), `source`, `remarque`. La table de la BD Forêt porte en plus `foret` (`TRUE` ou `FALSE` : le poste est-il de la forêt pour le masque), `source_foret` et `ouverte` (`TRUE` pour les postes « Forêt ouverte … », p. 12) (mission 022) : postes « Forêt fermée » et « Forêt ouverte » d'après leur intitulé dans le descriptif ; peupleraie `FP` en forêt par décision de Pascal du 2026-11-30 (page du descriptif encore à citer) ; lande `LA4` et formation herbacée `LA6` hors forêt par décision de Pascal du 2026-11-30 (définition IFN : couvert arboré ≥ 10 %) ; la page du descriptif BD Forêt V2 reste à citer.

## Règles de rattachement

- Un nom est rattaché par **égalité de `LB_NOM`** dans le règne végétal de TAXREF v18 ; « X sp », « X sp. », « X spp. » au genre X. Plusieurs lignes de même `LB_NOM` (homonymes, noms mal appliqués « sensu ») : le nom valide (`CD_NOM` = `CD_REF`) est gardé. Un synonyme prend le `CD_REF` de TAXREF (la remarque le dit).
- **Rien n'est inventé.** Toute correction du nom de la source (orthographe, notation `ssp`, signe d'hybride) est écrite une à une dans `inst/scripts/essences-taxref.R` (`CORRECTIONS`) et la ligne porte « provisoire » dans `remarque`. Un code sans correspondance sûre n'a **pas** de `cd_ref` ; s'il y a une proposition, elle est dans la remarque, « à vérifier ».
- **Groupe** : par l'ordre TAXREF du nom de référence (Pinales, Cupressales, Araucariales : résineux ; sinon feuillus). Contrôles du script : identique au classement botanique de la mission 020 (`groupe_essence_psdrf()`) pour tous les codes PSDRF rattachés, au groupe de la bibliothèque de Fortin, et à `TFV_G11` pour la BD Forêt.
- **BD Forêt V2** : un poste rattaché à un taxon unique a un `cd_ref` seulement si son nom vernaculaire du descriptif figure dans `NOM_VERN` du nom TAXREF retenu (contrôle du script). Les regroupements (chênes décidus, pin laricio ou pin noir `FF2G53-53`, sapin ou épicéa, pin à crochets ou cembro…) et les mélanges n'ont qu'un groupe, sans `cd_ref` (pour `FF2G53-53`, décision de la relecture de la mission 021 : l'essence du modèle, *Pinus nigra*, est une substitution par code dans `generique-ifn.json`) ; mélèze et peupleraie au rang genre.

## Rattachements provisoires (à vérifier par le relecteur, un à un)

PSDRF, nom de la source corrigé (cd_ref proposé) : `AIL` Ailantus → *Ailanthus altissima* ; `NOI` Coryllus → *Corylus avellana* ; `ROB` pseudacacia → *Robinia pseudoacacia* ; `CHZ` Quercus tauza → *Quercus toza*, synonyme de *Q. pyrenaica* ; `CHX` Quercus rosacea → *Quercus x rosacea* ; `PEX` Populus ×canescens → *Populus x canescens* ; `P.Z`, `P.L`, `P.O` « ssp » → « subsp. » (*Pinus nigra* subsp. *salzmannii*, *laricio*, *nigra*) ; `SAC` Salix cinerea ssp. oleifolia → *S. cinerea* subsp. *oleifolia*, synonyme de *Salix atrocinerea*.

PSDRF, groupe seulement, sans `cd_ref` (lecture de l'abréviation française, aucune table du jeu ne la donne ; `F.D`, `R.D` et `IND` sont les codes d'une essence non identifiée de la notice PSDRF du 22/02/2012, p. 8, § 4.6 : « si l'identification semble impossible, noter R.D ou F.D ou IND ») : `F.D` feuillus, `R.D` résineux, `FRU` feuillus, `SAP` résineux (proposition : genre *Abies*, `NOM_VERN` « Sapin »), `COR` feuillus (en double dans la table : *Sorbus domestica* puis *Cornus* sp), `CORM` feuillus (proposition : *Cormus domestica*, `NOM_VERN` « Cormier »), `Het` feuillus (proposition : *Fagus sylvatica*, code `HET` en minuscules). `IND` (indéterminé) : ni groupe ni `cd_ref`.

## Sources et licences

- **TAXREF v18** : MNHN/PatriNat (OFB-CNRS-MNHN-IRD), `https://assets.patrinat.fr/files/referentiel/TAXREF_v18_2025.zip`, 60 582 042 octets, MD5 `f3b4b9d7d656c2ac57a00c03fc74b805`, fichier `TAXREFv18.txt` (daté 2025-01-09), archive déjà téléchargée par sylvostation (mission 015). Référence conseillée (p. 1 de `TAXREFv18.pdf` de l'archive) : Gargominy O., Tercerie S., Régnier C., Ramage T., Dupont P., Daszkiewicz P. & Poncet L. 2025. *TAXREF, référentiel taxonomique pour la France : méthodologie, mise en œuvre et diffusion*. Rapport PatriNat (OFB-CNRS-MNHN), Muséum national d'Histoire naturelle, Paris, 47 pp. **Licence** : Licence Ouverte d'Etalab d'après les deux fiches data.gouv.fr du jeu (`lov2`, jeu `66601a4032498dd005f23ba9` ; `fr-lo`, jeu `559ba6aec751df5c17390bd3`), relevé par sylvostation le 2026-11-17 (`docs/referentiels.md`, § 15) ; **non revérifié dans cette mission** (data.gouv.fr injoignable depuis la session) ; ni la page de téléchargement PatriNat ni `TAXREFv18.pdf` ne citent de licence (aucune occurrence de « licence » ni d'« Etalab » dans le PDF). À vérifier avant toute diffusion (ADR 0014). L'extrait de sylvostation (`inst/extdata/taxref_v18_extrait.csv`) ne contient pas les essences (flore IFN et Tichý) : un lien ne suffisait pas, l'extrait est refait ici depuis la même archive.
- **PSDRF** : `SpeciesCode.csv` et `Trees.csv` de l'archive `PSDRF_C1_2023` (Cateau et al. 2024, *Ecology* 105(7) e4324 ; Zenodo doi:10.5281/zenodo.11064978, **CC BY 4.0**). `SpeciesCode.csv` est en ISO-8859-1, lu en octets.
- **BD Forêt V2** : IGN, *BD Forêt version 2.0, descriptif de contenu*, édition de janvier 2016 (copie locale lue le 2026-11-30, 51 pages) : définitions des postes `CODE_TFV` p. 9 à 12, attribut `ESSENCE` p. 14, correspondance `CODE_TFV` / `TFV` / `TFV_G11` / `ESSENCE` p. 15 et 16 (pages imprimées). **Pages à revérifier** : le PDF de l'IGN était inaccessible le 2026-11-30, et l'édition en ligne relevée par la relecture est datée de février 2014, révisée en novembre 2018 ; la pagination peut différer de l'édition de janvier 2016 lue ici. Licence de la BD Forêt : non vérifiée (voir `docs/referentiels/ifn-structure-composition.md`).
- **Fortin et al. (2019)** : `inst/extdata/hd_fortin2019/especes.csv` (LGPL-3.0, voir son `LISEZ-MOI.md`) ; `code_source` = nom de l'essence dans `FrenchHDRelationshipTree.java` de `lerfobforesttools`.

## Refaire les tables

```
LC_ALL=C.UTF-8 Rscript inst/scripts/essences-taxref.R <TAXREF_v18_2025.zip> <PSDRF_C1_2023/SpeciesCode.csv>
```

Le script vérifie le MD5 de l'archive, rattache, contrôle les groupes et les vernaculaires, et écrit les quatre fichiers.
