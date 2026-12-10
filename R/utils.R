# Outils internes (non exportés).

# Valeur par défaut d'un champ de liste absent.
`%||%` <- function(a, b) if (is.null(a)) b else a

# Évalue `expr` avec une graine fixée, sans toucher au générateur aléatoire de
# l'utilisateur (l'état de .Random.seed est restauré en sortie).
avec_graine <- function(graine, expr) {
  env <- globalenv()
  existait <- exists(".Random.seed", envir = env, inherits = FALSE)
  ancien <- if (existait) get(".Random.seed", envir = env, inherits = FALSE) else NULL
  on.exit({
    if (existait) {
      assign(".Random.seed", ancien, envir = env)
    } else if (exists(".Random.seed", envir = env, inherits = FALSE)) {
      rm(".Random.seed", envir = env)
    }
  }, add = TRUE)
  set.seed(graine)
  force(expr)
}

# Graine passée à ranger. Pour ranger, `seed = 0` veut dire « graine tirée au hasard » :
# on décale donc de 1 pour que la graine 0 du prototype reste reproductible.
graine_ranger <- function(graine) as.integer(graine) + 1L

# Arrête net si des colonnes manquent, en les nommant.
verifier_colonnes <- function(df, colonnes, quoi = "le tableau") {
  manque <- setdiff(colonnes, names(df))
  if (length(manque) > 0) {
    arreter(sprintf("colonnes absentes de %s : %s", quoi, paste(manque, collapse = ", ")))
  }
  invisible(TRUE)
}

# Matrice numérique des colonnes `colonnes` d'un data.frame.
matrice_num <- function(df, colonnes) {
  m <- as.matrix(as.data.frame(df)[, colonnes, drop = FALSE])
  storage.mode(m) <- "double"
  m
}

# Découpage en plis, comme KFold de scikit-learn sans mélange : plis contigus, les
# premiers d'une unité plus grands quand n n'est pas divisible par k.
plis_contigus <- function(n, plis) {
  tailles <- rep(n %/% plis, plis)
  reste <- n %% plis
  if (reste > 0) tailles[seq_len(reste)] <- tailles[seq_len(reste)] + 1L
  rep(seq_len(plis), times = tailles)
}

# Découpage en plis mélangés (KFold avec mélange), à graine fixée.
plis_melanges <- function(n, plis, graine) {
  avec_graine(graine, sample(rep_len(seq_len(plis), n)))
}

# Découpage en plis stratifiés par classe (StratifiedKFold avec mélange), à graine fixée.
plis_stratifies <- function(y, plis, graine) {
  y <- as.character(y)
  pli <- integer(length(y))
  avec_graine(graine, {
    for (cl in sort(unique(y), method = "radix")) {
      idx <- which(y == cl)
      pli[idx] <- sample(rep_len(seq_len(plis), length(idx)))
    }
  })
  pli
}

# Indice de la première valeur maximale de chaque ligne.
indice_max_ligne <- function(m) {
  m <- as.matrix(m)
  max.col(replace(m, is.na(m), -Inf), ties.method = "first")
}

# Arrêt avec un message en UTF-8 préservé : un objet condition n'est pas retraduit dans
# l'encodage de la session (une session en locale C ou POSIX abîmerait les accents).
arreter <- function(message) {
  stop(structure(class = c("typo_erreur", "error", "condition"),
                 list(message = enc2utf8(message), call = NULL)))
}

# Message en UTF-8 préservé, comme `arreter()` : `message()` passe son texte par `gettext()`,
# qui le retraduit dans l'encodage de la session (sous LC_ALL=C, « é » devient « <U+00E9> »).
informer <- function(message) {
  base::message(structure(class = c("simpleMessage", "message", "condition"),
                          list(message = paste0(enc2utf8(message), "\n"), call = NULL)))
}

# Avertissement en UTF-8 préservé, comme `arreter()` (`warning()` retraduirait le texte).
avertir <- function(message) {
  warning(structure(class = c("simpleWarning", "warning", "condition"),
                    list(message = enc2utf8(message), call = NULL)))
}

# Écrit des lignes de texte en UTF-8, octet pour octet, quelle que soit la locale.
ecrire_lignes_utf8 <- function(lignes, chemin) {
  con <- file(chemin, open = "wb")
  on.exit(close(con), add = TRUE)
  writeLines(enc2utf8(as.character(lignes)), con, useBytes = TRUE)
  invisible(chemin)
}

# Écrit un data.frame en CSV (séparateur virgule, point décimal, en-tête, chaînes entre
# guillemets, NA écrit « NA »), en UTF-8 quelle que soit la locale de la session.
ecrire_csv_utf8 <- function(df, chemin) {
  champ <- function(v) {
    if (is.factor(v)) v <- as.character(v)
    if (is.character(v)) {
      out <- paste0("\"", gsub("\"", "\"\"", enc2utf8(v), fixed = TRUE), "\"")
      out[is.na(v)] <- "NA"
      return(out)
    }
    out <- as.character(v)
    out[is.na(v)] <- "NA"
    out
  }
  entete <- paste(paste0("\"", enc2utf8(names(df)), "\""), collapse = ",")
  if (nrow(df) == 0) return(ecrire_lignes_utf8(entete, chemin))
  colonnes <- lapply(df, champ)
  corps <- do.call(paste, c(colonnes, sep = ","))
  ecrire_lignes_utf8(c(entete, corps), chemin)
}

# Lit un CSV écrit en UTF-8 sans dépendre de la locale : `encoding` marque les chaînes en UTF-8
# sans les convertir (`fileEncoding` les convertirait vers la locale, et échoue sous LC_ALL=C).
lire_csv_utf8 <- function(chemin, ...) {
  utils::read.csv(chemin, encoding = "UTF-8", stringsAsFactors = FALSE, ...)
}

# Tris indépendants de la locale : ordre des octets (celui de C et C.UTF-8), quelle que soit la
# collation de la session.
trier <- function(x, ...) sort(x, method = "radix", ...)

# Facteur dont les niveaux sont triés par octets (`factor()` trie selon la locale).
facteur <- function(x) {
  x <- as.character(x)
  factor(x, levels = trier(unique(x[!is.na(x)])))
}

# Effectifs d'un vecteur, noms triés par octets (`table()` trie selon la locale).
effectifs_tries <- function(x) table(facteur(x))

# Étiquette (métadonnée) d'un raster, quelle que soit la forme que `terra::metags()` rend selon la
# version de terra : vecteur nommé (terra 1.7) ou data.frame / matrice `layer`, `name`, `value`
# (terra récent). `NA` si l'étiquette n'existe pas.
lire_metag <- function(r, nom) {
  m <- terra::metags(r)
  if (is.null(m) || length(m) == 0) return(NA_character_)
  if (is.data.frame(m) || is.matrix(m)) {
    m <- as.data.frame(m, stringsAsFactors = FALSE)
    i <- which(m$name == nom)
    return(if (length(i)) marquer_utf8(as.character(m$value[i[1]])) else NA_character_)
  }
  if (nom %in% names(m)) marquer_utf8(as.character(unname(m[[nom]]))) else NA_character_
}

# GDAL rend les étiquettes en octets UTF-8 sans encodage déclaré : sous une locale non UTF-8,
# R les lirait comme natives. On les déclare UTF-8 quand les octets sont valides.
marquer_utf8 <- function(x) {
  ok <- !is.na(x) & validUTF8(x)
  Encoding(x[ok]) <- "UTF-8"
  x
}

# Plafond du nombre de processus par défaut (mission 211). PROVISOIRE : il protège la
# mémoire (un calcul de Léoncel seul monte à 14 Go ; chaque processus de plus en ajoute),
# ce n'est pas un optimum mesuré. À relever ou à baisser selon la mémoire de la machine.
PLAFOND_PROCESSUS_PROVISOIRE <- 4L

# Nombre de processus par défaut : min(plafond provisoire, cœurs - 1), au moins 1.
nb_processus_defaut <- function(coeurs = parallel::detectCores()) {
  if (length(coeurs) != 1 || is.na(coeurs)) coeurs <- 2L
  max(1L, min(PLAFOND_PROCESSUS_PROVISOIRE, as.integer(coeurs) - 1L))
}

# Vérifie un nombre de processus : entier >= 1.
verifier_nb_processus <- function(nb) {
  if (length(nb) != 1 || !is.numeric(nb) || is.na(nb) || nb < 1 || nb != round(nb)) {
    arreter("nb_processus doit être un entier >= 1")
  }
  as.integer(nb)
}

# Exécute `expr` dans un processus fils avec un tempdir() à lui (mission 216). Les fils forkés
# partagent le tempdir() du parent ; or lasR écrit son pipeline dans `<tempdir()>/pipeline.json`
# (nom fixe ; tempdir() est cherché par lasR dans l'environnement global) : deux fils qui
# lancent lasR::exec() en même temps se réécrivent, d'où un JSON vide ou, pire, la dalle de
# l'autre. Le `tempdir` posé dans l'environnement global ne vit que dans le fils.
avec_tempdir_prive <- function(expr) {
  prive <- file.path(tempdir(), paste0("fils_", Sys.getpid()))
  dir.create(prive, showWarnings = FALSE, recursive = TRUE)
  genv <- globalenv()
  avait <- exists("tempdir", envir = genv, inherits = FALSE)
  ancien <- if (avait) get("tempdir", envir = genv, inherits = FALSE)
  assign("tempdir", function(check = FALSE) prive, envir = genv)
  on.exit({
    if (avait) assign("tempdir", ancien, envir = genv) else rm("tempdir", envir = genv)
    unlink(prive, recursive = TRUE)
  })
  expr
}

# lapply en parallèle (fork, systèmes Unix), résultats dans l'ordre des éléments ; avec 1
# processus, ou hors Unix, c'est lapply(). Une erreur d'un processus arrête tout.
lapply_processus <- function(x, f, nb_processus = 1L) {
  nb <- min(verifier_nb_processus(nb_processus), length(x))
  if (nb <= 1L || .Platform$OS.type != "unix") return(lapply(x, f))
  # Les avertissements de mclapply ne sont pas masqués. Un élément sans résultat arrête tout,
  # en le nommant : erreur du processus (`try-error`), ou processus tué (mémoire, signal),
  # pour lequel mclapply rend NULL.
  res <- parallel::mclapply(x, function(el) avec_tempdir_prive(f(el)), mc.cores = nb,
                            mc.preschedule = FALSE)
  perdu <- vapply(res, function(r) is.null(r) || inherits(r, "try-error"), logical(1))
  if (any(perdu)) {
    k <- which(perdu)[1]
    nom <- if (is.character(x)) x[k] else sprintf("élément %d", k)
    cause <- if (inherits(res[[k]], "try-error")) {
      trimws(as.character(res[[k]]))
    } else "le processus n'a rien rendu (tué ? mémoire insuffisante)"
    arreter(sprintf("calcul en parallèle : %s perdu (%d sur %d) : %s", nom, sum(perdu),
                    length(x), cause))
  }
  res
}
