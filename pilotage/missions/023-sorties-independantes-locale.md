# Mission 023 — sorties-independantes-locale

> Ouverte le 2026-11-30 par l'orchestrateur de nemetonplateforme, à la demande de Pascal. Elle fait suite à la relecture de la mission 021 (constat M3).
> Constat de départ : sous `LC_ALL=C`, le rendu Quarto du rapport échoue, les CSV de libellés et la fiche portent des `<U+00E9>`, et l'ordre des lignes de `surface_par_type.csv` change. Douze tests échouent, dont « titre non calibré », « carte générique », « hauteur potentielle » et « rapport non calibré ». Le défaut existait déjà sur `main` avant la mission 021.

## Mission

**En une phrase :** les sorties de typopeuplement (CSV, fiche, rapport Quarto, métadonnées des TIF) doivent être identiques octet pour octet, quelle que soit la locale de la machine (UTF-8 ou C, Linux ou Windows). Toutes les écritures et lectures de texte doivent déclarer l'UTF-8, et tous les tris doivent être indépendants de la locale.

## Attendu

1. **Inventaire** des écritures et lectures de texte (`write.csv`, `writeLines`, `cat`, `readLines`, Quarto, `metags`) et des tris (`order`, `sort`).
2. **Encodage et tris** :
   - écritures en UTF-8 explicite (`fileEncoding = "UTF-8"`, ou `useBytes` selon le cas) ;
   - tris par `method = "radix"` ou dans une locale fixée ;
   - rendu Quarto lancé avec une locale UTF-8 forcée (variable d'environnement du sous-processus).
3. **Couchey** : identique octet pour octet sous `C.UTF-8` et sous `C`, hors `temps_etages.csv`.
4. **Tests** : les 12 tests en échec sous C passent ; la commande de tests passe sous les deux locales. Si la CI le permet, une tâche de CI sous `LC_ALL=C`.

## Dépend de

Mission 021 fusionnée. La mission 022 peut se faire en parallèle, mais ne touche pas aux mêmes fichiers de sortie.

## Temps de la main

Lâcher.

## Rendu

Le 2026-11-30, par `dev`, branche `travail-023`.

**Cause.** Les constantes chaînes accentuées du code R : sous `LC_ALL=C`, `pkgload` relit les
sources en les retraduisant vers la locale, et « é » devient le texte `<U+00E9>` avant même
d'être écrit. À cela s'ajoutaient des retraductions à l'écriture et à la lecture (`write.csv`,
`writeLines`, `read.csv(fileEncoding = "UTF-8")`, `message()`, les paramètres que le paquet
quarto écrit lui-même) et des tris selon la collation (`table()`, `factor()`, `sort()`).

**Inventaire et corrections.**

- Constantes chaînes non ASCII du code R réécrites en `\uXXXX` (valeurs vérifiées identiques,
  fichier par fichier) : `carte_commune`, `commune`, `diametre`, `essences`, `houppiers`,
  `milieu`, `placettes_psdrf`, `sans_onf`, `strates`, et `structure_ifn` (cinq chaînes, texte
  seul, aucune logique : à garder en tête pour la fusion de la mission 022). Commentaires et
  roxygen inchangés. Même chose pour les constantes des tests.
- Écritures : `tables_rapport()` passe par `ecrire_csv_utf8()`, le titre du `.qmd` par
  `ecrire_lignes_utf8()` ; le message de `lancer_demo()` par `informer()` (condition, sans
  `gettext()`).
- Lectures : `lire_csv_utf8()` (`encoding = "UTF-8"`, sans conversion) dans `parts_types()`, et
  `encoding` au lieu de `fileEncoding` dans le modèle `rapport.qmd` ; `lire_metag()` déclare
  UTF-8 les étiquettes des TIF.
- Quarto : paramètres écrits par nous en JSON UTF-8 (`--execute-params`), et rendu lancé avec
  une locale UTF-8 forcée dans l'environnement du sous-processus quand la session n'en a pas
  (`avec_locale_utf8()`).
- Tris : `trier()`, `facteur()`, `effectifs_tries()` (ordre des octets) dans `carte_commune`
  (`surface_par_type.csv`), `chaine`, `commune`, `diametre`, `essences`, `modeles`,
  `placettes_psdrf`, `strates`, `typer_peuplements`, `validation`, `legendes_livrables()` et
  le modèle du rapport.
- Tests : `test-locale.R` (CSV aller-retour octet pour octet, tris, étiquette de TIF, locale du
  sous-processus, avertissement sans locale UTF-8), littéraux en `\uXXXX`.
- CI : l'étape « Tests de texte sous LC_ALL=C » de `.github/workflows/ci.yml` repasse sous
  `LC_ALL=C` les treize fichiers de tests qui écrivent ou lisent du texte : `test-locale`,
  `test-rapport`, `test-commune-sans-onf`, `test-typer-peuplements`, `test-diametre-indicatif`,
  `test-dev-houppiers`, `test-dev-strates-chaine`, `test-dev-livrables`, `test-dev-vercors`,
  `test-dev-cle-ou`, `test-essences-taxref`, `test-placettes-psdrf`,
  `test-hauteur-potentielle` (4 min en local). Règle, écrite en tête de `ci.yml` : tout test qui
  écrit ou lit du texte s'ajoute à cette liste.
- PSDRF : `Trees.csv` (ASCII) et `Plots.csv` (UTF-8) sont lus avec `encoding = "UTF-8"`,
  `SpeciesCode.csv` reste en latin1 (encodages vérifiés dans l'archive le 2026-11-30).

**Limite.** Sur une machine sans aucune locale UTF-8 (ni `C.UTF-8`, ni `en_US.UTF-8`) et dont
la session n'est pas en UTF-8, le rendu Quarto ne peut pas être forcé en UTF-8 : il se fait
quand même, avec l'avertissement « aucune locale UTF-8 sur cette machine : le rendu du rapport
peut contenir des accents mal encodés ». Les CSV, la fiche et les TIF restent justes : seul le
rapport HTML est concerné.

**Couchey** (`inst/scripts/couchey.R`, données de `couchey-reel7`) : les 21 fichiers des
livrables et du rapport, hors `temps_etages.csv`, sont identiques octet pour octet sous
`C.UTF-8` et sous `C`, `rapport.html` compris. Contre `couchey-reel7` : tout identique sauf
`rapport.qmd` (le modèle a changé) et l'ordre des lignes de `surface_par_type.csv`
(`hors_foret` passe après les codes en majuscules : ordre des octets ; contenu identique).

**Tests.** `.claude/test-command` sous `C.UTF-8` et sous `C`, avec `rlib-typo` puis
`rlib-terra:rlib-typo` : quatre fois `FAIL 0 | SKIP 7 | PASS 1457`, et 17 tests Python verts.
`pkgdown::check_pkgdown()` : aucun problème.

Après la relecture (M2, m1 à m3) : `.claude/test-command` sous `C.UTF-8` et sous `C`, avec
`rlib-typo` : deux fois `FAIL 0 | SKIP 7 | PASS 1461`, 17 tests Python verts ; les treize
fichiers de la tâche de CI, seuls sous `LC_ALL=C` : verts, 4 min 11 s.

Après la fusion de `main` (mission 022, `75b14aa`) dans `travail-023` : conflits dans
`R/structure_ifn.R`, `R/diametre.R` et le vecteur `noms` de `test-commune-sans-onf.R`, résolus
en gardant la logique de la 022 ; deux chaînes de la 022 passées en `\uXXXX` (covariables de
`diametre.R`). `.claude/test-command` sous `C.UTF-8` et sous `C` (`rlib-typo`) : deux fois
`FAIL 0 | SKIP 7 | PASS 1507`, 17 tests Python verts. Couchey : 21 fichiers identiques octet pour
octet entre les deux locales (hors `temps_etages.csv`). `pkgdown::check_pkgdown()` : aucun
problème.
