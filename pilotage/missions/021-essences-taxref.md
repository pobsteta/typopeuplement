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

(à remplir)
