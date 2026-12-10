# ============================================================================
# QUESTIONNAIRE DCE CHOCOLAT : Fairtrade/Max Havelaar vs Rainforest Alliance
# Méthode reprise de PROJET_Kesnel/questionnaire_choice_M2_EEACC.R :
#   - application Shiny, réponses envoyées dans un Google Sheet ("Reponses")
#   - 1 ligne = 1 répondant x 1 carte x 1 tablette (16 lignes par répondant)
#   - id_repondant + id_numerique + timestamp, cookie contre les doubles réponses
# Correspond à Questionnaire_DCE_Chocolat_v8.docx
#
# Tester en local  : shiny::runApp()   (sans SHEET_URL -> reponses_local.csv)
# Mise en ligne    : voir LISEZMOI.md (first_step.R puis mise_en_ligne.R)
# ============================================================================

library(shiny)
library(shinythemes)
library(shinyjs)
library(googlesheets4)
library(cookies)

# ============================================================================
# CONFIGURATION (remplie automatiquement par first_step.R)
# ============================================================================

SHEET_URL  <- "https://docs.google.com/spreadsheets/d/1zSLotKSu5OmmDiIQT9bWJxDc9GiZ6KNiWrYo5cPg1vc/edit"
GS_EMAIL   <- "warouk2000@gmail.com"
SHEET_NAME <- "Reponses"
FICHIER_LOCAL <- "reponses_local.csv"   # utilisé seulement si SHEET_URL est vide
NOM_COOKIE <- "dce_chocolat_reponse"

USE_GSHEET <- nzchar(SHEET_URL)
if (USE_GSHEET) gs4_auth(cache = ".secrets", email = GS_EMAIL)

source("schema.R")   # COLONNES : ordre des colonnes du Google Sheet

# ============================================================================
# DESIGN EXPÉRIMENTAL (plan D-efficace : 24 cartes, 3 blocs de 8)
# ============================================================================

plan <- read.csv2("plan_chocolat_v2.csv", stringsAsFactors = FALSE)

LAB <- c("Conventionnel", "Fairtrade/Max Havelaar", "Rainforest Alliance")
ORI <- c("Côte d'Ivoire", "Ghana", "Équateur")
TEN <- c("30 % (lait)", "70 % (noir)", "85 % (noir intense)")
BIO <- c("Non", "Oui")
PRX <- c(1.5, 2.5, 3.5)
euro <- function(x) paste0(formatC(x, format = "f", digits = 2, decimal.mark = ","), " €")

# ============================================================================
# QUESTIONS (réponses enregistrées en texte, recodées dans Stata)
# ============================================================================

Q <- list(
  sexe        = list("Q1. Vous êtes", c("Femme", "Homme")),
  tranche_age = list("Q2. Dans quelle tranche d'âge vous situez-vous ?",
                     c("18-24 ans", "25-34 ans", "35-44 ans", "45-54 ans", "55-64 ans", "65 ans et plus")),
  region      = list("Q3. Dans quelle région habitez-vous ?",
                     c("Auvergne-Rhône-Alpes", "Bourgogne-Franche-Comté", "Bretagne",
                       "Centre-Val de Loire", "Corse", "Grand Est", "Hauts-de-France",
                       "Île-de-France", "Normandie", "Nouvelle-Aquitaine", "Occitanie",
                       "Pays de la Loire", "Provence-Alpes-Côte d'Azur", "DOM-TOM",
                       "Hors de France")),
  educ        = list("Q4. Quel est votre plus haut niveau d'éducation atteint ?",
                     c("Primaire", "Secondaire", "Supérieur non universitaire", "Universitaire")),
  situation   = list("Q5. Quelle est votre situation actuelle ?",
                     c("Étudiant(e)", "En emploi", "En recherche d'emploi", "Retraité(e)", "Autre")),
  foyer       = list("Q6. Combien de personnes vivent dans votre foyer, vous compris ?",
                     c("1", "2", "3", "4 ou plus")),
  revenu      = list("Q7. Quel est le revenu mensuel net de votre foyer ?",
                     c("Moins de 1 000 €", "De 1 000 € à 1 999 €", "De 2 000 € à 2 999 €",
                       "De 3 000 € à 4 999 €", "5 000 € ou plus")),
  asso_env    = list("Q8a. Êtes-vous membre d'une association de protection de l'environnement ?",
                     c("Oui", "Non")),
  asso_soli   = list("Q8b. Êtes-vous membre d'une association de solidarité internationale ou de commerce équitable ?",
                     c("Oui", "Non")),
  freq        = list("Q9. À quelle fréquence mangez-vous du chocolat ?",
                     c("Tous les jours", "Plusieurs fois par semaine", "Une fois par semaine",
                       "Quelques fois par mois", "Rarement")),
  type_pref   = list("Q10. Quel type de chocolat préférez-vous ?",
                     c("Chocolat au lait", "Chocolat noir", "Chocolat blanc", "Pas de préférence")),
  test_comprehension = list("Q12. D'après la présentation ci-dessus, quel label garantit un prix minimum aux producteurs de cacao et interdit le travail des enfants ?",
                     c("Fairtrade/Max Havelaar", "Rainforest Alliance", "Agriculture biologique", "Je ne sais pas")),
  preoc_env   = list("Q13. Dans quelle mesure êtes-vous préoccupé(e) par les problèmes environnementaux (climat, déforestation, biodiversité) ?",
                     c("Pas du tout", "Un peu", "Moyennement", "Beaucoup", "Énormément")),
  preoc_equite = list("Q14. Dans quelle mesure êtes-vous préoccupé(e) par les conditions de vie des producteurs de cacao (revenus, travail des enfants) ?",
                     c("Pas du tout", "Un peu", "Moyennement", "Beaucoup", "Énormément")),
  connait_ft  = list("Fairtrade/Max Havelaar", c("Oui, je le connais", "Je l'ai déjà vu", "Non")),
  connait_ra  = list("Rainforest Alliance",    c("Oui, je le connais", "Je l'ai déjà vu", "Non"))
)
BONNE_REPONSE <- "Fairtrade/Max Havelaar"

Q11 <- c(prix = "Le prix", gout = "Le goût", teneur = "La teneur en cacao",
         marque = "La marque", equitable = "Le label commerce équitable",
         envir = "Le label environnemental", bio = "Le label bio",
         origine = "L'origine du cacao", promo = "Les promotions")

radio <- function(id, inline = FALSE)
  radioButtons(id, Q[[id]][[1]], choices = Q[[id]][[2]],
               selected = character(0), inline = inline, width = "100%")
liste <- function(id)   # liste déroulante (questions à nombreuses modalités, comme Kesnel)
  selectInput(id, Q[[id]][[1]], choices = c("", Q[[id]][[2]]), selected = "", width = "100%")

# Pages, dans l'ordre, et questions obligatoires de chaque page
PAGES <- c("accueil", "p1a", "p1b", "p2", "intro", paste0("carte", 1:8), "p4", "fin")
REQUIS <- list(
  p1a = c("sexe", "tranche_age", "region"),
  p1b = c("educ", "situation", "foyer", "revenu", "asso_env", "asso_soli"),
  p2  = c("freq", "type_pref", "q11"),
  intro = "test_comprehension",
  p4  = c("preoc_env", "preoc_equite", "connait_ft", "connait_ra")
)

# ============================================================================
# LECTURE / ÉCRITURE DES RÉPONSES
# ============================================================================

lire_reponses <- function() {
  if (USE_GSHEET) return(as.data.frame(range_read(SHEET_URL, sheet = SHEET_NAME, col_types = "c")))
  if (file.exists(FICHIER_LOCAL))
    read.csv2(FICHIER_LOCAL, colClasses = "character", fileEncoding = "UTF-8-BOM") else NULL
}

enregistrer <- function(d) {
  if (USE_GSHEET) return(sheet_append(SHEET_URL, d, sheet = SHEET_NAME))
  # CSV au format Excel français : UTF-8 avec BOM (accents corrects), séparateur ";"
  nouveau <- !file.exists(FICHIER_LOCAL)
  if (nouveau) writeBin(as.raw(c(0xEF, 0xBB, 0xBF)), FICHIER_LOCAL)
  write.table(d, FICHIER_LOCAL, sep = ";", dec = ",", row.names = FALSE, fileEncoding = "UTF-8",
              col.names = nouveau, append = TRUE)
}

# Vérification d'unicité (comme Kesnel) : l'identifiant du cookie est-il déjà dans le Sheet ?
deja_repondu <- function(user_id) {
  tryCatch({
    d <- lire_reponses()
    !is.null(d) && nrow(d) > 0 && user_id %in% d$id_repondant
  }, error = function(e) FALSE)
}

# Bloc attribué : celui qui a le moins de répondants (tirage au sort en cas d'égalité)
choisir_bloc <- function() {
  n <- tryCatch({
    d <- lire_reponses()
    if (is.null(d) || nrow(d) == 0) c(0, 0, 0)
    else tabulate(as.integer(d$bloc[!duplicated(d$id_repondant)]), 3)
  }, error = function(e) c(0, 0, 0))
  cand <- which(n == min(n))
  cand[sample.int(length(cand), 1)]
}

# ID numérique séquentiel (comme Kesnel) : 1, 2, 3, ...
prochain_id <- function() {
  tryCatch({
    d <- lire_reponses()
    if (is.null(d) || nrow(d) == 0) 1 else max(as.numeric(d$id_numerique), na.rm = TRUE) + 1
  }, error = function(e) 1)
}

# ============================================================================
# INTERFACE
# ============================================================================

CSS <- "
.bandeau { background: linear-gradient(135deg, #6f4e37 0%, #3e2723 100%); padding: 30px; color: white;
           margin-bottom: 25px; border-radius: 12px; box-shadow: 0 6px 12px rgba(0,0,0,0.15); }
.bandeau h1 { margin: 0; font-size: 28px; color: white; }
.bandeau h4 { margin-top: 10px; opacity: 0.95; font-weight: 300; color: white; }
.section-header { background: linear-gradient(135deg, #8d6e63 0%, #5d4037 100%); color: white;
                  padding: 15px 20px; border-radius: 8px; margin-bottom: 20px; }
.section-header h3 { margin: 0; color: white; }
.info-box { background-color: #efebe9; padding: 15px; border-left: 4px solid #6f4e37; border-radius: 5px; margin: 15px 0; }
.cheap { background: #fdf2e9; border-left: 4px solid #e67e22; padding: 12px 15px; margin: 15px 0; border-radius: 5px; }
.test-box { background-color: #FFF9C4; padding: 20px; border-left: 6px solid #FBC02D; border-radius: 6px; margin: 20px 0; }
.feedback-correct { background-color: #d4edda; padding: 15px; border-left: 5px solid #28a745; border-radius: 6px; margin: 15px 0; }
.feedback-incorrect { background-color: #f8d7da; padding: 15px; border-left: 5px solid #dc3545; border-radius: 6px; margin: 15px 0; }
.blocked-message { background-color: #fff3cd; padding: 40px; border: 3px solid #ff9800; border-radius: 12px;
                   margin: 30px auto; text-align: center; }
table.carte { width: 100%; border-collapse: collapse; margin: 10px 0 20px; font-size: 16px; }
table.carte th, table.carte td { border: 1px solid #c8b8a8; padding: 10px; text-align: center; }
table.carte thead th { background: #5d4037; color: #fff; font-size: 17px; }
table.carte tbody th { background: #efebe9; text-align: left; width: 32%; }
table.defs td { padding: 7px; border-bottom: 1px solid #ddd; vertical-align: top; }
.progress { height: 28px; border-radius: 14px; margin-bottom: 20px; }
.progress-bar { background-color: #6f4e37; line-height: 28px; font-size: 14px; }
"

ui <- cookies::add_cookie_handlers(
  fluidPage(
    theme = shinytheme("flatly"),
    useShinyjs(),
    tags$head(tags$style(HTML(CSS))),
    titlePanel(
      div(class = "bandeau",
          h1("Enquête sur vos choix d'achat de chocolat"),
          h4("Université de Montpellier"),
          h4("Master 2 en économie de l'environnement")),
      windowTitle = "Enquête chocolat"
    ),
    fluidRow(column(10, offset = 1,
      uiOutput("progression"),
      wellPanel(
        uiOutput("page"),
        uiOutput("feedback"),
        div(id = "nav", br(),
            actionButton("suivant", "Suivant", class = "btn-primary btn-lg btn-block",
                         icon = icon("arrow-right")))
      )
    )),
    hr(),
    div(style = "text-align: center; color: #999; padding: 20px; font-size: 14px;",
        icon("shield-alt"), " © 2026 - Enquête académique confidentielle")
  )
)

# ============================================================================
# SERVEUR (exécuté une fois par répondant)
# ============================================================================

server <- function(input, output, session) {

  user_id <- paste0("USR_", format(Sys.time(), "%Y%m%d_%H%M%S"), "_", sample(1000:9999, 1))
  debut   <- Sys.time()
  bloc    <- choisir_bloc()
  ordre   <- sample(1:8)   # ordre[p] = numéro de la carte montrée en position p
  rv <- reactiveValues(page = 1, deja = FALSE, test_valide = FALSE, envoye = FALSE)

  # --- VÉRIFICATION DU COOKIE (doubles réponses) ------------------------------
  observe({
    ck <- tryCatch(cookies::get_cookie(NOM_COOKIE), error = function(e) NULL)
    if (isolate(rv$envoye)) return()
    if (!is.null(ck) && nzchar(ck) && deja_repondu(ck)) {
      rv$deja <- TRUE
      shinyjs::hide("nav")
    }
  })

  alerte <- function(msg) showModal(modalDialog(msg, easyClose = TRUE, footer = modalButton("OK")))

  # --- BARRE DE PROGRESSION ---------------------------------------------------
  output$progression <- renderUI({
    if (rv$deja || PAGES[rv$page] %in% c("accueil", "fin")) return(NULL)
    pct <- round(100 * (rv$page - 1) / (length(PAGES) - 2))
    div(class = "progress",
        div(class = "progress-bar progress-bar-striped", style = paste0("width:", pct, "%;"),
            sprintf("Étape %d sur %d", rv$page - 1, length(PAGES) - 2)))
  })

  # --- CARTE DE CHOIX ---------------------------------------------------------
  carte_ui <- function(pos) {
    k <- ordre[pos]
    r <- plan[plan$bloc == bloc & plan$carte == k, ]
    ligne <- function(nom, a, b) tags$tr(tags$th(nom), tags$td(a), tags$td(b))
    tagList(
      div(class = "section-header", h3(icon("shopping-cart"), sprintf(" Situation de choix %d sur 8", pos))),
      p(style = "font-size: 16px;",
        "Vous souhaitez acheter une tablette de chocolat de 100 g. Laquelle de ces deux tablettes choisiriez-vous ?"),
      tags$table(class = "carte",
        tags$thead(tags$tr(tags$th(""), tags$th("Tablette A"), tags$th("Tablette B"))),
        tags$tbody(
          ligne("Label", LAB[r$LABEL_A], LAB[r$LABEL_B]),
          ligne("Origine du cacao", ORI[r$ORIG_A], ORI[r$ORIG_B]),
          ligne("Teneur en cacao", TEN[r$TENEUR_A], TEN[r$TENEUR_B]),
          ligne("Agriculture biologique", BIO[r$BIO_A], BIO[r$BIO_B]),
          ligne("Prix (100 g)", euro(PRX[r$PRIX_A]), euro(PRX[r$PRIX_B])))),
      div(style = "text-align: center;",
          radioButtons(paste0("c_", k), h4(icon("check-circle"), " Votre choix :"), inline = TRUE,
                       selected = character(0),
                       choices = c("Je choisis la tablette A" = "A", "Je choisis la tablette B" = "B")))
    )
  }

  # --- CONTENU DES PAGES ------------------------------------------------------
  page_ui <- function(p) {
    if (startsWith(p, "carte")) return(carte_ui(as.integer(sub("carte", "", p))))
    switch(p,
      accueil = tagList(
        div(class = "section-header", h3(icon("info-circle"), " Bienvenue à cette enquête")),
        p(style = "font-size: 16px;",
          "Bonjour, cette enquête est réalisée dans le cadre d'un Master 2 en économie de l'environnement à l'Université de Montpellier. Elle porte sur vos habitudes d'achat de chocolat et dure environ 5 minutes."),
        div(class = "info-box", tags$ul(style = "margin-bottom: 0;",
          tags$li(strong("Durée estimée :"), " environ 5 minutes"),
          tags$li(strong("Anonymat garanti :"), " vos réponses sont totalement anonymes"),
          tags$li(strong("Confidentialité :"), " les données sont utilisées uniquement à des fins de recherche"))),
        div(style = "background-color: #fff3cd; padding: 15px; border-left: 5px solid #ffc107; border-radius: 5px;",
            checkboxInput("consent", strong("J'ai lu ces informations et j'accepte de participer à l'enquête"), FALSE))),
      p1a = tagList(
        div(class = "section-header", h3(icon("user"), " Partie 1. Informations vous concernant (1/2)")),
        radio("sexe"), radio("tranche_age"), liste("region")),
      p1b = tagList(
        div(class = "section-header", h3(icon("user"), " Partie 1. Informations vous concernant (2/2)")),
        radio("educ"), radio("situation"), radio("foyer"), radio("revenu"),
        radio("asso_env"), radio("asso_soli")),
      p2 = tagList(
        div(class = "section-header", h3(icon("shopping-basket"), " Partie 2. Vos habitudes de consommation")),
        radio("freq"), radio("type_pref"),
        checkboxGroupInput("q11", "Q11. Quels critères comptent le plus quand vous achetez une tablette de chocolat ? (3 réponses maximum)",
                           choiceNames = unname(Q11), choiceValues = names(Q11), width = "100%")),
      intro = tagList(
        div(class = "section-header", h3(icon("leaf"), " Partie 3. Vos choix de chocolat")),
        h4("Avant de commencer"),
        div(class = "cheap", "Dans les enquêtes, les personnes déclarent souvent qu'elles paieraient plus cher que ce qu'elles dépensent réellement en magasin. Merci de répondre comme si vous étiez vraiment en train de faire vos courses, avec votre budget habituel."),
        h4("Les caractéristiques des tablettes"),
        tags$table(class = "defs",
          tags$tr(tags$td(tags$b("Conventionnel")), tags$td("Chocolat sans label de durabilité.")),
          tags$tr(tags$td(tags$b("Fairtrade/Max Havelaar")), tags$td("Label de commerce équitable. Il garantit un prix minimum aux producteurs de cacao et une prime pour des projets collectifs, et interdit le travail des enfants.")),
          tags$tr(tags$td(tags$b("Rainforest Alliance")), tags$td("Label à dominante environnementale. Il garantit des pratiques agricoles qui protègent les forêts, la biodiversité et les ressources en eau.")),
          tags$tr(tags$td(tags$b("Origine du cacao")), tags$td("Pays où le cacao a été cultivé, la Côte d'Ivoire ou le Ghana (Afrique de l'Ouest), ou l'Équateur (Amérique latine).")),
          tags$tr(tags$td(tags$b("Teneur en cacao")), tags$td("30 % (chocolat au lait), 70 % (chocolat noir) ou 85 % (chocolat noir intense).")),
          tags$tr(tags$td(tags$b("Agriculture biologique")), tags$td("Cacao cultivé sans pesticides ni engrais chimiques de synthèse."))),
        div(class = "test-box", h4(icon("question-circle"), " Question de vérification"), radio("test_comprehension")),
        p(style = "margin-top: 12px; font-size: 16px;",
          "Vous allez ensuite voir 8 situations d'achat. Dans chacune, vous souhaitez acheter une tablette de chocolat de 100 g. Deux tablettes vous sont proposées. Elles sont identiques sauf pour les caractéristiques indiquées. Choisissez à chaque fois celle que vous achèteriez.")),
      p4 = tagList(
        div(class = "section-header", h3(icon("globe-americas"), " Partie 4. Environnement et labels")),
        radio("preoc_env"), radio("preoc_equite"),
        tags$label("Q15. Connaissez-vous les labels suivants ?"),
        radio("connait_ft", inline = TRUE), radio("connait_ra", inline = TRUE)),
      fin = div(style = "text-align: center; padding: 50px 20px;",
        icon("check-circle", "fa-5x", style = "color: #28a745; margin-bottom: 25px;"),
        h2("Merci beaucoup pour votre participation !"),
        h4(style = "font-weight: 300;", "Vos réponses ont bien été enregistrées. Vous pouvez fermer cette page."))
    )
  }

  output$page <- renderUI({
    if (rv$deja) return(div(class = "blocked-message",
      icon("info-circle", "fa-4x", style = "color: #ff9800; margin-bottom: 20px;"),
      h2("Vous avez déjà participé à cette enquête", style = "color: #e65100;"),
      p("Merci pour votre participation.")))
    tagList(page_ui(PAGES[rv$page]), tags$script("window.scrollTo(0, 0);"))
  })

  # --- RETOUR SUR LE TEST DE COMPRÉHENSION (comme Kesnel) ---------------------
  output$feedback <- renderUI({
    if (PAGES[rv$page] != "intro" || !rv$test_valide) return(NULL)
    if (identical(input$test_comprehension, BONNE_REPONSE))
      div(class = "feedback-correct", h4(icon("check-circle"), " Bravo !"),
          p("Vous avez bien compris la différence entre les deux labels."))
    else
      div(class = "feedback-incorrect", h4(icon("info-circle"), " Information"),
          p("Ce n'est pas exactement cela. La bonne réponse était ", strong(BONNE_REPONSE),
            ". Le label Rainforest Alliance porte surtout sur la protection des forêts et de la biodiversité."))
  })

  # --- CONTRÔLES AVANT DE PASSER À LA PAGE SUIVANTE ---------------------------
  vide <- function(x) is.null(x) || length(x) == 0 || all(is.na(x)) || identical(x, "")
  valider <- function(p) {
    if (p == "accueil" && !isTRUE(input$consent))
      return("Vous devez accepter pour participer.")
    if (startsWith(p, "carte") && vide(input[[paste0("c_", ordre[as.integer(sub("carte", "", p))])]]))
      return("Merci de choisir la tablette A ou la tablette B.")
    if (!is.null(REQUIS[[p]]) && any(sapply(REQUIS[[p]], function(v) vide(input[[v]]))))
      return("Merci de répondre à toutes les questions de la page.")
    if (p == "p2" && length(input$q11) > 3)
      return("Merci de cocher au maximum 3 critères à la question Q11.")
    NULL
  }

  # --- CONSTRUCTION DES DONNÉES (16 lignes : 8 cartes x 2 tablettes) ----------
  construire_donnees <- function(id_num) {
    d <- do.call(rbind, lapply(1:8, function(k) {
      r  <- plan[plan$bloc == bloc & plan$carte == k, ]
      ch <- input[[paste0("c_", k)]]
      do.call(rbind, lapply(c("A", "B"), function(o) {
        lab <- r[[paste0("LABEL_", o)]]; ori <- r[[paste0("ORIG_", o)]]
        ten <- r[[paste0("TENEUR_", o)]]; bio <- r[[paste0("BIO_", o)]]
        data.frame(
          gid = id_num * 100 + k, numero_carte = k, position_affichage = match(k, ordre),
          option = o, produit_choisi = as.integer(ch == o),
          label = LAB[lab], origine = ORI[ori], teneur = TEN[ten], agri_bio = BIO[bio],
          prix = PRX[r[[paste0("PRIX_", o)]]],
          fairtrade = as.integer(lab == 2), rainforest = as.integer(lab == 3),
          civ = as.integer(ori == 1), ghana = as.integer(ori == 2),
          t70 = as.integer(ten == 2), t85 = as.integer(ten == 3),
          bio = as.integer(bio == 2), asc_a = as.integer(o == "A"),
          stringsAsFactors = FALSE)
      }))
    }))
    d$id_repondant <- user_id
    d$id_numerique <- id_num
    d$timestamp    <- format(Sys.time(), "%Y-%m-%d %H:%M:%S")
    d$duree_sec    <- round(as.numeric(difftime(Sys.time(), debut, units = "secs")))
    d$bloc         <- bloc
    for (v in names(Q)) d[[v]] <- as.character(input[[v]])
    for (nm in names(Q11)) d[[paste0("q11_", nm)]] <- as.integer(nm %in% input$q11)
    d$test_correct <- as.integer(identical(input$test_comprehension, BONNE_REPONSE))
    d[, COLONNES]
  }

  # --- NAVIGATION -------------------------------------------------------------
  observeEvent(input$suivant, {
    p <- PAGES[rv$page]
    err <- valider(p)
    if (!is.null(err)) return(alerte(err))

    # Test de compréhension : 1er clic = afficher la correction, 2e clic = continuer
    if (p == "intro" && !rv$test_valide) {
      rv$test_valide <- TRUE
      shinyjs::disable("test_comprehension")
      updateActionButton(session, "suivant", label = "Commencer les situations de choix")
      return()
    }

    # Envoi des réponses à la fin de la partie 4
    if (p == "p4") {
      if (rv$envoye) return()
      shinyjs::disable("suivant")
      ok <- tryCatch({
        enregistrer(construire_donnees(prochain_id()))
        TRUE
      }, error = function(e) {
        message("ERREUR d'enregistrement : ", conditionMessage(e))
        alerte(paste("Erreur lors de l'envoi, merci de réessayer :", conditionMessage(e)))
        FALSE
      })
      shinyjs::enable("suivant")
      if (!ok) return()
      rv$envoye <- TRUE
      cookies::set_cookie(cookie_name = NOM_COOKIE, cookie_value = user_id, expiration = 365)
      cat("Données envoyées :", user_id, "\n")
    }

    rv$page <- rv$page + 1
    nouvelle <- PAGES[rv$page]
    lib <- if (startsWith(nouvelle, "carte")) "Valider mon choix"
           else if (nouvelle == "p4") "Envoyer mes réponses" else "Suivant"
    updateActionButton(session, "suivant", label = lib)
    if (nouvelle == "fin") shinyjs::hide("nav")
  })
}

shinyApp(ui, server)
