* =====================================================================
*  Analyse DCE chocolat : labels Fairtrade vs Rainforest Alliance
*  Données : donnees/dce_chocolat_long.dta (produit par recuperer_donnees.R)
*           = onglet "choix" de donnees/dce_chocolat.xlsx
*  1 ligne = 1 répondant x 1 carte x 1 tablette (A ou B) : format Kesnel
* =====================================================================
clear all
set more off
cd "C:/UN MONTPELLIER/COURS MASTER 2/Choice experiment/RICHARD_WOK/PROJET_Chocolat"
capture log close
log using "donnees/analyse_dce.log", replace text

use "donnees/dce_chocolat_long.dta", clear
* (ou directement depuis Excel :)
* import excel "donnees/dce_chocolat.xlsx", sheet("choix") firstrow clear

* Noms courts utilisés dans la suite
rename id_numerique   id_num
rename produit_choisi choix
rename numero_carte   carte

* ---------------------------------------------------------------------
* 0. Contrôles et description
* ---------------------------------------------------------------------
bysort gid: egen _n_choix = total(choix)
assert _n_choix == 1
drop _n_choix
codebook id_num, compact
tab bloc if asc_a == 1 & carte == 1
tab label choix, row          // part de choix selon le label
tab option choix, row         // biais gauche/droite ?
tab test_correct if asc_a == 1 & carte == 1   // test de compréhension (Q12)

* ---------------------------------------------------------------------
* 0b. RECODAGES DES VARIABLES INDIVIDUELLES (à adapter)
*     Les réponses arrivent en texte : ex. sexe = "Femme".
*     Voir les modalités : tab sexe if asc_a == 1 & carte == 1
* ---------------------------------------------------------------------
* Variables 0/1
gen femme      = (sexe == "Femme")
gen asso_env1  = (asso_env == "Oui")
gen asso_soli1 = (asso_soli == "Oui")
gen etudiant   = (situation == "Étudiant(e)")

* Région de résidence (Q3)
gen occitanie  = (region == "Occitanie")
gen idf        = (region == "Île-de-France")
encode region, gen(region_n)

* Variables ordonnées : encode avec un ordre imposé
* (noextend -> erreur si une modalité est mal orthographiée)
label define echelle5 1 "Pas du tout" 2 "Un peu" 3 "Moyennement" 4 "Beaucoup" 5 "Énormément"
encode preoc_env,    gen(env_n)    label(echelle5) noextend
encode preoc_equite, gen(equite_n) label(echelle5) noextend

label define age_l 1 "18-24 ans" 2 "25-34 ans" 3 "35-44 ans" 4 "45-54 ans" ///
                   5 "55-64 ans" 6 "65 ans et plus"
encode tranche_age, gen(age_n) label(age_l) noextend
gen jeune = (age_n <= 2)             // moins de 35 ans

label define educ_l 1 "Primaire" 2 "Secondaire" 3 "Supérieur non universitaire" 4 "Universitaire"
encode educ, gen(educ_n) label(educ_l) noextend

label define rev_l 1 "Moins de 1 000 €" 2 "De 1 000 € à 1 999 €" 3 "De 2 000 € à 2 999 €" ///
                   4 "De 3 000 € à 4 999 €" 5 "5 000 € ou plus"
encode revenu, gen(revenu_n) label(rev_l) noextend

label define conn_l 1 "Oui, je le connais" 2 "Je l'ai déjà vu" 3 "Non"
encode connait_ft, gen(connait_ft_n) label(conn_l) noextend
encode connait_ra, gen(connait_ra_n) label(conn_l) noextend

* Exemples d'indicatrices dérivées
gen env_fort    = (env_n >= 4)       // « Beaucoup » ou « Énormément »
gen equite_fort = (equite_n >= 4)
gen sup_univ    = (educ_n == 4)

* Interactions label x valeurs individuelles (H4)
gen ft_env  = fairtrade  * env_n
gen ra_env  = rainforest * env_n
gen ft_equ  = fairtrade  * equite_n
gen ra_equ  = rainforest * equite_n
gen ft_aenv = fairtrade  * asso_env1
gen ra_aenv = rainforest * asso_env1
gen ft_asol = fairtrade  * asso_soli1
gen ra_asol = rainforest * asso_soli1

* ---------------------------------------------------------------------
* 1. Logit conditionnel (H1, H2, H3)
* ---------------------------------------------------------------------
global X fairtrade rainforest civ ghana t70 t85 bio prix

clogit choix $X, group(gid) vce(cluster id_num)
estimates store CL

* H1 : labels > conventionnel  -> signes et significativité de fairtrade, rainforest
* Robustesse : seulement ceux qui ont réussi le test de compréhension
* clogit choix $X if test_correct == 1, group(gid) vce(cluster id_num)

* Consentements à payer (€ / 100 g) : CAP_k = -b_k / b_prix
nlcom (CAP_fairtrade:  -_b[fairtrade]/_b[prix])  ///
      (CAP_rainforest: -_b[rainforest]/_b[prix]) ///
      (CAP_civ:        -_b[civ]/_b[prix])        ///
      (CAP_ghana:      -_b[ghana]/_b[prix])      ///
      (CAP_bio:        -_b[bio]/_b[prix])        ///
      (CAP_t70:        -_b[t70]/_b[prix])        ///
      (CAP_t85:        -_b[t85]/_b[prix])

* H2 : CAP Fairtrade > CAP Rainforest
test fairtrade = rainforest
nlcom (diff_CAP_FT_RA: -(_b[fairtrade] - _b[rainforest])/_b[prix])

* H3 : origine (référence Équateur)
test civ ghana                 // effet global de l'origine
test civ = ghana               // Côte d'Ivoire vs Ghana

* Biais de position (tablette de gauche)
clogit choix $X asc_a, group(gid) vce(cluster id_num)

* ---------------------------------------------------------------------
* 2. Hétérogénéité (H4) : interactions avec les valeurs individuelles
*    Attendu : ra_env > 0 (environnement -> Rainforest)
*              ft_equ > 0 (équité -> Fairtrade)
* ---------------------------------------------------------------------
clogit choix $X ft_env ra_env ft_equ ra_equ, group(gid) vce(cluster id_num)
clogit choix $X ft_aenv ra_aenv ft_asol ra_asol, group(gid) vce(cluster id_num)

* ---------------------------------------------------------------------
* 3. Logit mixte (hétérogénéité non observée)
*    Prix fixe -> CAP moyen = -moyenne(b_k) / b_prix
* ---------------------------------------------------------------------
capture which mixlogit
if _rc ssc install mixlogit

mixlogit choix prix, group(gid) id(id_num) ///
    rand(fairtrade rainforest civ ghana t70 t85 bio) nrep(500)
estimates store MXL
nlcom (CAP_fairtrade:  -_b[Mean:fairtrade]/_b[Mean:prix])  ///
      (CAP_rainforest: -_b[Mean:rainforest]/_b[Mean:prix]) ///
      (diff_FT_RA:     -(_b[Mean:fairtrade]-_b[Mean:rainforest])/_b[Mean:prix])

* Alternative avec les commandes officielles Stata (cm) :
*   encode option, gen(alt)
*   cmset id_num carte alt
*   cmclogit choix $X, noconstant vce(cluster id_num)
*   cmmixlogit choix prix, random(fairtrade rainforest civ ghana t70 t85 bio) noconstant

log close
