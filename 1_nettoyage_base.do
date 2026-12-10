* =====================================================================
*  1. NETTOYAGE DE LA BASE - DCE chocolat
*  Entrée : donnees/dce_chocolat_long.dta  (produit par recuperer_donnees.R)
*  Sortie : donnees/dce_chocolat_clean.dta (base propre, libellés en anglais)
*
*  Principe : on ne crée AUCUNE nouvelle variable.
*   - Les réponses en texte sont remplacées par des codes (replace),
*     puis converties en nombres (destring, replace).
*   - Variables binaires : 0 = No, 1 = Yes.
*   - Chaque variable et chaque modalité reçoit un libellé anglais court.
*  Si une réponse n'est pas prévue, destring s'arrête avec une erreur :
*  c'est un contrôle automatique de la base.
* =====================================================================
clear all
set more off
cd "C:/UN MONTPELLIER/COURS MASTER 2/Choice experiment/RICHARD_WOK/PROJET_Chocolat"

use "donnees/dce_chocolat_long.dta", clear

* ---------------------------------------------------------------------
* A. IDENTIFIANTS ET STRUCTURE DU CHOIX
* ---------------------------------------------------------------------
lab var id_repondant       "Respondent code"
lab var id_numerique       "Respondent ID"
lab var timestamp          "Submission time"
lab var duree_sec          "Duration (sec)"
lab var bloc               "Block"
lab var gid                "Choice set ID"
lab var numero_carte       "Card number"
lab var position_affichage "Display order"

* Alternative (binaire) : 1 = A (gauche), 0 = B (droite)
replace option = "1" if option == "A"
replace option = "0" if option == "B"
destring option, replace
lab def option_l 0 "B (right)" 1 "A (left)"
lab val option option_l
lab var option "Alternative"

lab def yesno 0 "No" 1 "Yes"

lab val produit_choisi yesno
lab var produit_choisi "Chosen"

* ---------------------------------------------------------------------
* B. ATTRIBUTS DU DCE
* ---------------------------------------------------------------------
* Label
replace label = "0" if label == "Conventionnel"
replace label = "1" if label == "Fairtrade/Max Havelaar"
replace label = "2" if label == "Rainforest Alliance"
destring label, replace
lab def label_l 0 "Conventional" 1 "Fairtrade" 2 "Rainforest Alliance"
lab val label label_l
lab var label "Label"

* Origine du cacao
replace origine = "0" if origine == "Équateur"
replace origine = "1" if origine == "Côte d'Ivoire"
replace origine = "2" if origine == "Ghana"
destring origine, replace
lab def origine_l 0 "Ecuador" 1 "Côte d'Ivoire" 2 "Ghana"
lab val origine origine_l
lab var origine "Cocoa origin"

* Teneur en cacao (code = pourcentage)
replace teneur = "30" if teneur == "30 % (lait)"
replace teneur = "70" if teneur == "70 % (noir)"
replace teneur = "85" if teneur == "85 % (noir intense)"
destring teneur, replace
lab def teneur_l 30 "30% (milk)" 70 "70% (dark)" 85 "85% (extra dark)"
lab val teneur teneur_l
lab var teneur "Cocoa content"

* Bio (binaire)
replace agri_bio = "0" if agri_bio == "Non"
replace agri_bio = "1" if agri_bio == "Oui"
destring agri_bio, replace
lab val agri_bio yesno
lab var agri_bio "Organic"

lab var prix "Price (€/100g)"

* Variables codées pour les modèles (déjà 0/1)
lab val fairtrade rainforest civ ghana t70 t85 bio asc_a yesno
lab var fairtrade  "Fairtrade"
lab var rainforest "Rainforest Alliance"
lab var civ        "Côte d'Ivoire"
lab var ghana      "Ghana"
lab var t70        "Cocoa 70%"
lab var t85        "Cocoa 85%"
lab var bio        "Organic"
lab var asc_a      "Left position"

* ---------------------------------------------------------------------
* C. PARTIE 1 : INFORMATIONS SUR LE RÉPONDANT
* ---------------------------------------------------------------------
* Sexe (binaire) : 1 = femme
replace sexe = "0" if sexe == "Homme"
replace sexe = "1" if sexe == "Femme"
destring sexe, replace
lab def sexe_l 0 "Male" 1 "Female"
lab val sexe sexe_l
lab var sexe "Female"

* Âge
replace tranche_age = "1" if tranche_age == "18-24 ans"
replace tranche_age = "2" if tranche_age == "25-34 ans"
replace tranche_age = "3" if tranche_age == "35-44 ans"
replace tranche_age = "4" if tranche_age == "45-54 ans"
replace tranche_age = "5" if tranche_age == "55-64 ans"
replace tranche_age = "6" if tranche_age == "65 ans et plus"
destring tranche_age, replace
lab def age_l 1 "18-24" 2 "25-34" 3 "35-44" 4 "45-54" 5 "55-64" 6 "65+"
lab val tranche_age age_l
lab var tranche_age "Age group"

* Région
replace region = "1"  if region == "Auvergne-Rhône-Alpes"
replace region = "2"  if region == "Bourgogne-Franche-Comté"
replace region = "3"  if region == "Bretagne"
replace region = "4"  if region == "Centre-Val de Loire"
replace region = "5"  if region == "Corse"
replace region = "6"  if region == "Grand Est"
replace region = "7"  if region == "Hauts-de-France"
replace region = "8"  if region == "Île-de-France"
replace region = "9"  if region == "Normandie"
replace region = "10" if region == "Nouvelle-Aquitaine"
replace region = "11" if region == "Occitanie"
replace region = "12" if region == "Pays de la Loire"
replace region = "13" if region == "Provence-Alpes-Côte d'Azur"
replace region = "14" if region == "DOM-TOM"
replace region = "15" if region == "Hors de France"
destring region, replace
lab def region_l 1 "Auvergne-Rhône-Alpes" 2 "Bourgogne-Franche-Comté" 3 "Brittany" ///
                 4 "Centre-Val de Loire" 5 "Corsica" 6 "Grand Est" 7 "Hauts-de-France" ///
                 8 "Île-de-France" 9 "Normandy" 10 "Nouvelle-Aquitaine" 11 "Occitanie" ///
                 12 "Pays de la Loire" 13 "PACA" 14 "Overseas France" 15 "Outside France"
lab val region region_l
lab var region "Region"

* Diplôme
replace educ = "1" if educ == "Primaire"
replace educ = "2" if educ == "Secondaire"
replace educ = "3" if educ == "Supérieur non universitaire"
replace educ = "4" if educ == "Universitaire"
destring educ, replace
lab def educ_l 1 "Primary" 2 "Secondary" 3 "Non-university tertiary" 4 "University"
lab val educ educ_l
lab var educ "Education"

* Situation professionnelle
replace situation = "1" if situation == "Étudiant(e)"
replace situation = "2" if situation == "En emploi"
replace situation = "3" if situation == "En recherche d'emploi"
replace situation = "4" if situation == "Retraité(e)"
replace situation = "5" if situation == "Autre"
destring situation, replace
lab def situation_l 1 "Student" 2 "Employed" 3 "Job seeker" 4 "Retired" 5 "Other"
lab val situation situation_l
lab var situation "Employment status"

* Taille du foyer (4 = 4 ou plus)
replace foyer = "4" if foyer == "4 ou plus"
destring foyer, replace
lab def foyer_l 1 "1" 2 "2" 3 "3" 4 "4+"
lab val foyer foyer_l
lab var foyer "Household size"

* Revenu mensuel du foyer
replace revenu = "1" if revenu == "Moins de 1 000 €"
replace revenu = "2" if revenu == "De 1 000 € à 1 999 €"
replace revenu = "3" if revenu == "De 2 000 € à 2 999 €"
replace revenu = "4" if revenu == "De 3 000 € à 4 999 €"
replace revenu = "5" if revenu == "5 000 € ou plus"
destring revenu, replace
lab def revenu_l 1 "< €1,000" 2 "€1,000-1,999" 3 "€2,000-2,999" 4 "€3,000-4,999" 5 "≥ €5,000"
lab val revenu revenu_l
lab var revenu "Monthly income"

* Membre d'une association (binaires)
replace asso_env  = "0" if asso_env  == "Non"
replace asso_env  = "1" if asso_env  == "Oui"
replace asso_soli = "0" if asso_soli == "Non"
replace asso_soli = "1" if asso_soli == "Oui"
destring asso_env asso_soli, replace
lab val asso_env asso_soli yesno
lab var asso_env  "Env. NGO member"
lab var asso_soli "Solidarity NGO member"

* ---------------------------------------------------------------------
* D. PARTIE 2 : HABITUDES DE CONSOMMATION
* ---------------------------------------------------------------------
replace freq = "1" if freq == "Rarement"
replace freq = "2" if freq == "Quelques fois par mois"
replace freq = "3" if freq == "Une fois par semaine"
replace freq = "4" if freq == "Plusieurs fois par semaine"
replace freq = "5" if freq == "Tous les jours"
destring freq, replace
lab def freq_l 1 "Rarely" 2 "A few times a month" 3 "Once a week" ///
               4 "Several times a week" 5 "Daily"
lab val freq freq_l
lab var freq "Consumption frequency"

replace type_pref = "1" if type_pref == "Chocolat au lait"
replace type_pref = "2" if type_pref == "Chocolat noir"
replace type_pref = "3" if type_pref == "Chocolat blanc"
replace type_pref = "4" if type_pref == "Pas de préférence"
destring type_pref, replace
lab def type_pref_l 1 "Milk" 2 "Dark" 3 "White" 4 "No preference"
lab val type_pref type_pref_l
lab var type_pref "Preferred chocolate"

* Critères d'achat (Q11, déjà 0/1)
lab val q11_* yesno
lab var q11_prix      "Criterion: price"
lab var q11_gout      "Criterion: taste"
lab var q11_teneur    "Criterion: cocoa content"
lab var q11_marque    "Criterion: brand"
lab var q11_equitable "Criterion: fair trade"
lab var q11_envir     "Criterion: environment"
lab var q11_bio       "Criterion: organic"
lab var q11_origine   "Criterion: origin"
lab var q11_promo     "Criterion: promotion"

* ---------------------------------------------------------------------
* E. PARTIE 3 : TEST DE COMPRÉHENSION
* ---------------------------------------------------------------------
replace test_comprehension = "1" if test_comprehension == "Fairtrade/Max Havelaar"
replace test_comprehension = "2" if test_comprehension == "Rainforest Alliance"
replace test_comprehension = "3" if test_comprehension == "Agriculture biologique"
replace test_comprehension = "4" if test_comprehension == "Je ne sais pas"
destring test_comprehension, replace
lab def test_l 1 "Fairtrade" 2 "Rainforest Alliance" 3 "Organic" 4 "Don't know"
lab val test_comprehension test_l
lab var test_comprehension "Comprehension test answer"

lab val test_correct yesno
lab var test_correct "Test passed"

* ---------------------------------------------------------------------
* F. PARTIE 4 : ENVIRONNEMENT ET LABELS
* ---------------------------------------------------------------------
lab def echelle_l 1 "Not at all" 2 "A little" 3 "Moderately" 4 "A lot" 5 "Extremely"
foreach v in preoc_env preoc_equite {
    replace `v' = "1" if `v' == "Pas du tout"
    replace `v' = "2" if `v' == "Un peu"
    replace `v' = "3" if `v' == "Moyennement"
    replace `v' = "4" if `v' == "Beaucoup"
    replace `v' = "5" if `v' == "Énormément"
    destring `v', replace
    lab val `v' echelle_l
}
lab var preoc_env    "Environmental concern"
lab var preoc_equite "Fairness concern"

* Connaissance des labels (0 = ne connaît pas ... 2 = connaît)
lab def connait_l 0 "No" 1 "Seen it" 2 "Yes, knows it"
foreach v in connait_ft connait_ra {
    replace `v' = "0" if `v' == "Non"
    replace `v' = "1" if `v' == "Je l'ai déjà vu"
    replace `v' = "2" if `v' == "Oui, je le connais"
    destring `v', replace
    lab val `v' connait_l
}
lab var connait_ft "Knows Fairtrade"
lab var connait_ra "Knows Rainforest"

* ---------------------------------------------------------------------
* G. CONTRÔLES ET SAUVEGARDE
* ---------------------------------------------------------------------
* Exactement une tablette choisie par carte
tempvar nchoix
bysort gid: egen `nchoix' = total(produit_choisi)
assert `nchoix' == 1
drop `nchoix'

* 16 lignes par répondant (8 cartes x 2 tablettes)
bysort id_numerique: assert _N == 16

sort id_numerique numero_carte option
lab data "Chocolate DCE - long format (respondent x card x alternative)"
compress
describe
save "donnees/dce_chocolat_clean.dta", replace
