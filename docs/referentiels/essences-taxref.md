# Référentiel : essences par code TAXREF

- **Propriétaire :** Pascal Obstétar
- **Établi le :** 2026-11-30 (agent `dev`, mission 021, `pilotage/missions/021-essences-taxref.md`)
- **Décision éclairée :** reconnaître une essence par un **code**, jamais par un libellé, pour que la couche de diamètre indicative (mission 019, ADR 0019) et l'outil PSDRF (mission 020, ADR 0020) ne dépendent ni de l'encodage ni de la locale.
- **Version figée :** TAXREF **v18** (MNHN/PatriNat, 2025), la même que sylvostation (`config.yml` : `taxref_version: "18"`) ; bloc `essences` de `inst/extdata/config/generique-ifn.json` (URL, MD5).
- **Fichiers produits :** `inst/extdata/essences/` : extrait TAXREF (134 lignes) et trois tables de correspondance, BD Forêt V2 (32 postes `CODE_TFV`), PSDRF (129 codes), Fortin et al. 2019 (44 essences). Script : `inst/scripts/essences-taxref.R`.

Les règles de rattachement, la liste des rattachements provisoires, les sources (pages du descriptif de la BD Forêt V2, édition de janvier 2016 : p. 9 à 12, 14, 15 et 16 ; **pages à revérifier**, PDF de l'IGN inaccessible le 2026-11-30, édition en ligne de février 2014 révisée en novembre 2018) et les licences sont dans `inst/extdata/essences/LISEZ-MOI.md`, qui accompagne les fichiers (un lien plutôt qu'une copie).

## Chaîne de correspondance

| Usage | Code d'entrée | Passage | Sortie |
|---|---|---|---|
| Couche de diamètre (`essence_hd()`) | `CODE_TFV` du pixel (BD Forêt V2, colonne `code_tfv` du WFS) | substitution par code (`diametre_indicatif.essences_substitution`, un `cd_ref`) sinon `cd_ref` de la table BD Forêt → essence de Fortin de même `cd_ref`, si ses covariables sont connues | à défaut : `cd_ref` par composition (`essence_par_composition`), avec un avertissement qui nomme le code et ses effectifs |
| Masque forêt et composition (`classer_bdforet()`, mission 022) | `CODE_TFV` du pixel | table BD Forêt → `foret` (statut du poste et sa source, `source_foret`), `groupe` → composition (feuillu, conifère, mixte) | code absent de la table : avertissement qui le nomme, point hors forêt ; peupleraie `FP` : forêt, feuillu, drapeau `peupleraie` |
| Outil PSDRF (`lire_psdrf()`) | `Species` de `Trees.csv` | table PSDRF → `cd_ref`, `nom_latin`, `groupe` | code absent de la table : avertissement nommé, sans groupe |

## Limites

- **Licence de TAXREF non revérifiée** dans cette mission (Licence Ouverte d'après data.gouv.fr, relevé de sylvostation) ; à vérifier avant diffusion (ADR 0014).
- **IFN en TAXREF v13** (`espar-cdref13.csv`) : pas de table de passage v13 → v18 publiée (sylvostation, `docs/referentiels.md` § 15) ; un rattachement de codes IFN passera par le `CD_NOM` (stable pour un nom donné), pas par le `CD_REF` v13.
- 17 rattachements PSDRF provisoires, à vérifier un à un par le relecteur (`LISEZ-MOI.md`).
