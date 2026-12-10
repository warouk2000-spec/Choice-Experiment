# ============================================================================
# ÉTAPE 1 (une seule fois) : CRÉATION DU GOOGLE SHEET QUI STOCKE LES RÉPONSES
# Méthode reprise de PROJET_Kesnel/first_step.R
# Ouvrir ce fichier dans RStudio et l'exécuter en entier (Ctrl+Maj+Entrée)
# ============================================================================

setwd("C:/UN MONTPELLIER/COURS MASTER 2/Choice experiment/RICHARD_WOK/PROJET_Chocolat")

# install.packages(c("shiny", "shinythemes", "shinyjs", "googlesheets4", "cookies",
#                    "rsconnect", "writexl", "haven"))
library(googlesheets4)
source("schema.R")

# --- PROTECTION : NE PAS RECRÉER UN GOOGLE SHEET QUI EXISTE DÉJÀ ----------------
# Relancer ce fichier créerait un NOUVEAU Sheet vide et y brancherait le questionnaire :
# les réponses suivantes n'arriveraient plus dans l'ancien Sheet.
if (file.exists("url_google_sheet.txt") &&
    nzchar(trimws(readLines("url_google_sheet.txt", warn = FALSE)[1]))) {
  stop("Le Google Sheet existe déjà : ", readLines("url_google_sheet.txt", warn = FALSE)[1], "\n",
       "  => NE PAS relancer first_step.R. Pour publier : mise_en_ligne.R ; ",
       "pour télécharger les réponses : recuperer_donnees.R.\n",
       "  (Seulement si vous voulez VRAIMENT un nouveau Sheet vide : supprimez le fichier ",
       "url_google_sheet.txt puis relancez.)", call. = FALSE)
}

# --- AUTORISATION GOOGLE ------------------------------------------------------
# Une page Google s'ouvre : choisir votre compte Gmail et COCHER toutes les cases
# (accès à Google Sheets). Si la console demande
# "Is it OK to cache OAuth access credentials...?", taper 1.
# Le jeton est enregistré dans le dossier .secrets (à ne jamais partager).
#
# ATTENTION : sur la page Google, la case
#   "Afficher, modifier, créer et supprimer toutes vos feuilles de calcul Google Sheets"
# n'est PAS cochée par défaut : il faut la COCHER, sinon erreur 403
# "ACCESS_TOKEN_SCOPE_INSUFFICIENT".
gs4_deauth()
unlink(".secrets", recursive = TRUE)   # efface un ancien jeton mal autorisé
gs4_auth(cache = ".secrets",
         scopes = "https://www.googleapis.com/auth/spreadsheets")
email <- gargle::token_email(gs4_token())
cat("Compte Google utilisé :", email, "\n")

# --- SCHÉMA (en-têtes des colonnes) ------------------------------------------
schema_donnees <- as.data.frame(
  setNames(replicate(length(COLONNES), character(), simplify = FALSE), COLONNES),
  stringsAsFactors = FALSE
)
cat("Nombre de colonnes :", ncol(schema_donnees), "\n")

# --- CRÉATION DU GOOGLE SHEET -------------------------------------------------
NOM_SHEET <- "DCE_Chocolat_Reponses"
ss <- tryCatch(
  gs4_create(name = NOM_SHEET, sheets = list(Reponses = schema_donnees)),
  error = function(e) {
    if (grepl("403|SCOPE", conditionMessage(e)))
      stop("Accès Google Sheets refusé : relancez TOUT le script et, sur la page Google, ",
           "COCHEZ la case 'Google Sheets' avant de cliquer sur Continuer.", call. = FALSE)
    stop(e)
  })
sheet_url <- gs4_get(ss)$spreadsheet_url
writeLines(sheet_url, "url_google_sheet.txt")

# --- ÉCRITURE AUTOMATIQUE DE L'URL ET DE L'EMAIL DANS app.R -------------------
app <- readLines("app.R", encoding = "UTF-8")
app <- sub('^SHEET_URL +<- "[^"]*"', sprintf('SHEET_URL  <- "%s"', sheet_url), app)
app <- sub('^GS_EMAIL +<- "[^"]*"', sprintf('GS_EMAIL   <- "%s"', email), app)
if (!any(grepl(sheet_url, app, fixed = TRUE))) stop("URL non recopiée dans app.R : la coller à la main.")
writeLines(app, "app.R", useBytes = TRUE)

cat("\n==============================================\n")
cat("GOOGLE SHEET CRÉÉ :", NOM_SHEET, "\n")
cat("URL :", sheet_url, "\n")
cat("(URL et email déjà recopiés dans app.R)\n")
cat("==============================================\n")
cat("Pour compter les répondants : max(donnees$id_numerique)\n")
