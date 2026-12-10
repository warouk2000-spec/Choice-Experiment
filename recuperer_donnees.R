# ============================================================================
# ÉTAPE 3 : RÉCUPÉRER LES DONNÉES DU GOOGLE SHEET EN EXCEL (et Stata)
# Exécuter tout le fichier (Ctrl+Maj+Entrée) quand vous voulez les données.
#
# Autre solution sans R : ouvrir le Google Sheet puis
#   Fichier > Télécharger > Microsoft Excel (.xlsx)
# Le fichier est déjà au bon format (1 ligne = répondant x carte x tablette).
# ============================================================================

setwd("C:/UN MONTPELLIER/COURS MASTER 2/Choice experiment/RICHARD_WOK/PROJET_Chocolat")
# Packages nécessaires (installés automatiquement s'ils manquent)
pkgs <- c("googlesheets4", "writexl", "haven")
manquants <- pkgs[!pkgs %in% rownames(installed.packages())]
if (length(manquants) > 0) install.packages(manquants)
library(googlesheets4)
library(writexl)
library(haven)
source("schema.R")

SHEET_URL <- readLines("url_google_sheet.txt", warn = FALSE)[1]
gs4_auth(cache = ".secrets", email = TRUE)

# Anciens Google Sheets à AJOUTER (créés quand first_step.R a été relancé).
# Les retrouver dans Google Drive : chercher "DCE_Chocolat_Reponses", ouvrir chacun,
# copier son adresse ci-dessous entre guillemets, séparées par des virgules.
# N'y mettez que des Sheets contenant de VRAIES réponses (pas vos tests).
ANCIENS_SHEETS <- c(
  # "https://docs.google.com/spreadsheets/d/1AJXzS8fpQmA6KTd-cHAgV7IWzRGz1LMc4sQD3qk5ags/edit"
)

# --- LECTURE ------------------------------------------------------------------
lire_sheet <- function(url) {
  d <- as.data.frame(range_read(url, sheet = "Reponses"))
  d[] <- lapply(d, as.character)                         # même type partout avant fusion
  for (v in setdiff(COLONNES, names(d))) d[[v]] <- NA    # colonnes absentes des anciennes versions
  d[, COLONNES]
}
donnees <- do.call(rbind, lapply(c(SHEET_URL, ANCIENS_SHEETS), lire_sheet))
donnees[] <- lapply(donnees, type.convert, as.is = TRUE)  # nombres redeviennent des nombres
if (nrow(donnees) == 0) stop("Aucune réponse pour l'instant dans le Google Sheet.")

# --- SAUVEGARDE BRUTE DATÉE (rien n'est jamais écrasé) ------------------------
dir.create("donnees/sauvegardes", recursive = TRUE, showWarnings = FALSE)
fichier_sauv <- format(Sys.time(), "donnees/sauvegardes/reponses_brutes_%Y-%m-%d_%Hh%M.xlsx")
write_xlsx(donnees, fichier_sauv)
cat("Sauvegarde brute :", fichier_sauv, "(", nrow(donnees), "lignes )\n")

# Retirer d'éventuels doublons (même répondant envoyé deux fois) et réponses incomplètes
complets <- names(which(table(donnees$id_repondant) == 16))
donnees  <- donnees[donnees$id_repondant %in% complets &
                    !duplicated(donnees[, c("id_repondant", "numero_carte", "option")]), ]
# id_numerique et gid recalculés dans l'ordre d'arrivée (garantit qu'ils sont uniques,
# même si deux personnes ont envoyé leurs réponses à la même seconde)
ordre_arrivee <- unique(donnees$id_repondant[order(donnees$timestamp)])
donnees$id_numerique <- match(donnees$id_repondant, ordre_arrivee)
donnees$gid <- donnees$id_numerique * 100 + donnees$numero_carte
donnees  <- donnees[order(donnees$id_numerique, donnees$numero_carte, donnees$option), ]

# Contrôle : exactement une tablette choisie par situation de choix
stopifnot(all(tapply(donnees$produit_choisi, donnees$gid, sum) == 1))

# --- TABLE LARGE : 1 ligne par répondant (statistiques descriptives) ----------
indiv <- c("id_repondant", "id_numerique", "timestamp", "duree_sec", "bloc",
           COLONNES[which(COLONNES == "sexe"):length(COLONNES)])
repondants <- donnees[!duplicated(donnees$id_repondant), indiv]

cat("Nombre de répondants :", nrow(repondants), "\n")
print(table(bloc = repondants$bloc))
print(table(region = repondants$region))
print(summary(repondants$duree_sec / 60))   # durée en minutes (repérer les réponses trop rapides)

# --- EXPORT -------------------------------------------------------------------
dir.create("donnees", showWarnings = FALSE)
fichier_xlsx <- "donnees/dce_chocolat.xlsx"
tryCatch(
  write_xlsx(list(choix = donnees, repondants = repondants), fichier_xlsx),
  error = function(e) {
    # Fichier ouvert dans Excel : on écrit une copie à côté au lieu de s'arrêter
    fichier_xlsx <<- format(Sys.time(), "donnees/dce_chocolat_%Y-%m-%d_%Hh%M.xlsx")
    write_xlsx(list(choix = donnees, repondants = repondants), fichier_xlsx)
    message("ATTENTION : dce_chocolat.xlsx est ouvert dans Excel, il n'a pas pu être remplacé.\n",
            "  Données écrites dans ", fichier_xlsx, " (fermez Excel puis relancez pour mettre à jour dce_chocolat.xlsx).")
  })
write_dta(donnees,    "donnees/dce_chocolat_long.dta")
write_dta(repondants, "donnees/dce_chocolat_repondants.dta")
# CSV lisible par Excel (UTF-8 avec BOM pour les accents, séparateur ";")
writeBin(as.raw(c(0xEF, 0xBB, 0xBF)), "donnees/dce_chocolat_long.csv")
write.table(donnees, "donnees/dce_chocolat_long.csv", sep = ";", dec = ",", row.names = FALSE,
            fileEncoding = "UTF-8", append = TRUE)

cat("\nFichiers créés dans PROJET_Chocolat/donnees/ :\n")
print(list.files("donnees"))
