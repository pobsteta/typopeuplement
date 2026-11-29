# ADR 0018 — Structure verticale de l'IFN déclinée en pixels LiDAR : ce qui est fidèle, ce qui est approché

- **Date :** 2026-11-29
- **Statut :** proposée par `dev` (mission 019) ; **à valider par Pascal** (l'IA propose, Pascal tranche)
- **Tranchée par :** Pascal pour le choix de la source (« IFN maintenant, CNPF ensuite », 2026-11-29) ; les approximations ci-dessous sont proposées, non tranchées
- **Précise :** ADR 0008 (type générique national, variables IFN « à confirmer ») ; ADR 0016 (nuage de points)

## La décision en une phrase

La clé générique nationale reprend les définitions de la méthodologie IFN 2023 (structure p. 28, couvert p. 10 et 28, composition p. 32) sans autre seuil ; **deux des cinq modalités de structure seulement sont produites**, les trois autres n'ayant pas de définition chiffrée ou dépendant de l'origine des tiges ; chaque approximation du passage de la placette de 25 m au pixel de 26,6 m est dite ici et dans la carte.

## Contexte

L'IFN décrit la structure sur une placette de 25 m de rayon (environ 20 ares), arbre par arbre. Le LiDAR HD donne un nuage de points ; le pixel de la chaîne fait 26,6 m de côté (707 m², ADR 0005). Les définitions sont reprises dans `docs/referentiels/ifn-structure-composition.md`, page par page.

## Ce qui est fidèle

- Les seuils : 2/3 de la hauteur de référence, 2 m pour la strate basse, 25 % de couvert relatif du sous-étage, 40 % de couvert absolu pour une forêt fermée, 75 % pour la composition.
- Les deux modalités « régulière haute avec sous-étage » et « sans sous-étage » ne dépendent que de ces seuils.
- La composition suit les trois classes de l'IFN (p. 32), lue dans la BD Forêt V2 (mêmes taux de couvert libre relatif).

## Ce qui est approché

| Définition IFN | Dans le pixel | Écart |
|---|---|---|
| Moyenne des 10 plus hauts **arbres** (p. 28) | moyenne des 10 plus hautes **cellules de 1 m** (hauteur maximale du nuage normalisé), celles sous les 2/3 de la plus haute écartées | une cellule n'est pas un arbre : un houppier large compte plusieurs fois ; sur 707 m² il y a peu d'arbres, la référence est bruitée |
| Taux de couvert absolu (projection des houppiers) | part des cellules de 1 m dont un retour atteint 2 m | arbustes compris ; une cellule vide est comptée sans couvert |
| Couvert relatif du sous-étage | part des cellules dont le sommet vu du dessus est entre 2 m et les 2/3 de la référence, rapportée à la somme des couverts de la strate haute et du sous-étage (couvert **libre**, p. 32 : houppiers accédant à la lumière) | le sous-étage caché sous un houppier plus haut n'est pas compté : il est sous-estimé. Essayé et écarté : compter tous les retours entre 2 m et les 2/3 de la référence, qui prend les branches basses des grands arbres pour un sous-étage (94 % des pixels de Couchey « avec sous-étage ») |
| Hauteur des arbres | hauteur du nuage au-dessus du modèle de terrain de l'IGN (0,5 m, même dalle) | pas de triangulation des sols propre à la chaîne |
| Classes de points | 1, 3, 4, 5 | les bâtiments, l'eau, les ponts sont exclus |

## Ce qui n'est pas produit

- **Futaie régulière basse** et **autre peuplement régulier bas** : la méthodologie les distingue par l'origine des tiges (franc pied ou rejet), invisible au LiDAR, et ne donne aucun seuil de hauteur pour « bas » (p. 28).
- **Structure verticale irrégulière** : aucun critère chiffré de régularité (p. 28).

Conséquence : une forêt fermée sans sous-étage est rendue « sans sous-étage » (code `SV-SANS`), qui **regroupe** la régulière haute sans sous-étage et les peuplements bas non distingués ; une forêt fermée avec sous-étage est rendue « avec sous-étage » (`SV-AVEC`), qui regroupe la régulière haute avec sous-étage et l'irrégulière. Un jeune peuplement de 4 m est donc « sans sous-étage », pas « bas ». Aucun seuil n'est inventé pour les séparer.

## Question ouverte

Les définitions opérationnelles complètes des modalités (seuils de hauteur, régularité) existent peut-être dans le protocole de relevé de l'IFN (documentation de la base de données) : à demander à l'`acquereur`. Avec elles, les trois modalités manquantes pourraient entrer dans la clé.

## Le crible FRANCE

| Lettre | Question | Réponse | Ce que ça coûte | Prêts à payer ? |
|---|---|---|---|---|
| **F**rugale | Plus simple qui tienne ? | trois types, deux variables, aucun seuil hors IFN | légende pauvre | À trancher (Pascal) |
| **R**esponsable | Qui répond de la carte ? | non calibrée, dite en titre ; aucune validation | pas de preuve de justesse | À trancher (Pascal) |
| **A**nticiper | Si l'IFN précise ses seuils ? | seuls le JSON et la clé changent | — | Oui |
| **N**ovateur | Idées étranges ? | structure vue en 3D au lieu de l'inventaire en placette | approximations ci-dessus | À trancher (Pascal) |
| **C**oût | Coût ? | 27 dalles de 100 à 270 Mo pour une commune | temps et disque | Oui |
| **É**cologique | Réutilisation ? | même clé pour toute SER | non calibrée partout | Oui |

## Valeurs sacrifiées

La justesse locale (aucune calibration), trois modalités de structure sur cinq, la distinction futaie / taillis.
