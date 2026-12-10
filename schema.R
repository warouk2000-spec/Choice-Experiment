# ============================================================================
# SCHÉMA DES DONNÉES DU GOOGLE SHEET (utilisé par first_step.R et app.R)
# Même principe que PROJET_Kesnel : 1 ligne = 1 répondant x 1 carte x 1 tablette
# -> 16 lignes par répondant (8 cartes x 2 tablettes)
# ============================================================================

COLONNES <- c(
  # IDENTIFIANTS
  "id_repondant",        # identifiant unique alphanumérique (USR_AAAAMMJJ_HHMMSS_xxxx)
  "id_numerique",        # 1, 2, 3, ... (comptage facile des répondants)
  "timestamp",           # date et heure d'envoi
  "duree_sec",           # durée du questionnaire en secondes
  "bloc",                # version du questionnaire (1, 2 ou 3)

  # SITUATION DE CHOIX
  "gid",                 # identifiant de la situation de choix = id_numerique*100 + numero_carte
  "numero_carte",        # numéro de la carte dans le bloc (1-8)
  "position_affichage",  # rang auquel la carte a été montrée (1-8, ordre aléatoire)
  "option",              # "A" ou "B"
  "produit_choisi",      # 1 si la tablette a été choisie, 0 sinon

  # ATTRIBUTS EN TEXTE (lisibles dans Excel)
  "label", "origine", "teneur", "agri_bio", "prix",

  # ATTRIBUTS CODÉS (directement utilisables pour clogit / mixlogit)
  "fairtrade", "rainforest", "civ", "ghana", "t70", "t85", "bio", "asc_a",

  # PARTIE 1 : INFORMATIONS VOUS CONCERNANT
  "sexe", "tranche_age", "region", "educ", "situation",
  "foyer", "revenu", "asso_env", "asso_soli",

  # PARTIE 2 : HABITUDES DE CONSOMMATION
  "freq", "type_pref",
  "q11_prix", "q11_gout", "q11_teneur", "q11_marque", "q11_equitable",
  "q11_envir", "q11_bio", "q11_origine", "q11_promo",

  # PARTIE 3 : TEST DE COMPRÉHENSION
  "test_comprehension",  # réponse donnée
  "test_correct",        # 1 si bonne réponse

  # PARTIE 4 : ENVIRONNEMENT ET LABELS
  "preoc_env", "preoc_equite", "connait_ft", "connait_ra"
)
