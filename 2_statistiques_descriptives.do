* =====================================================================
*  2. STATISTIQUES DESCRIPTIVES - DCE chocolat
*  Entrée  : donnees/dce_chocolat_clean.dta (produite par 1_nettoyage_base.do)
*  Sorties : resultats/table1_descriptive.xlsx (tableau des caractéristiques)
*            graphiques/A*.png et B*.png
*  La base n'est pas modifiée : les calculs se font dans preserve/restore.
* =====================================================================
clear all
set more off
cd "C:/UN MONTPELLIER/COURS MASTER 2/Choice experiment/RICHARD_WOK/PROJET_Chocolat"
capture mkdir graphiques
capture mkdir resultats
capture log close
log using "resultats/2_statistiques_descriptives.log", replace text

set scheme s2color
graph set window fontface "Arial"
global C1 "102 62 38"          // brun chocolat
global C2 "198 141 82"         // caramel

use "donnees/dce_chocolat_clean.dta", clear

* =====================================================================
* A. PROFIL DES RÉPONDANTS (1 ligne par répondant)
* =====================================================================
preserve
keep if numero_carte == 1 & option == 1
count
local N = r(N)

* --- Tableaux ---
tab1 sexe tranche_age region educ situation foyer revenu asso_env asso_soli
tab1 freq type_pref test_comprehension test_correct preoc_env preoc_equite connait_ft connait_ra
summarize q11_*
summarize duree_sec, detail

* Tableau 1 (Excel) : caractéristiques de l'échantillon
dtable i.sexe i.tranche_age i.situation i.educ i.revenu i.foyer ///
       i.asso_env i.asso_soli i.freq i.type_pref q11_* ///
       i.test_correct i.preoc_env i.preoc_equite i.connait_ft i.connait_ra, ///
       title("Table 1. Sample characteristics (N = `N')") ///
       export("resultats/table1_descriptive.xlsx", replace)

* --- Graphiques ---
local o "blabel(bar, format(%3.0f)) ytitle(%) bar(1, color("$C1")) ylabel(, nogrid)"

* A1. Socio-démographie
graph hbar (percent), over(sexe)        `o' title("Gender")            name(g1, replace) nodraw
graph hbar (percent), over(tranche_age) `o' title("Age")               name(g2, replace) nodraw
graph hbar (percent), over(situation)   `o' title("Employment status") name(g3, replace) nodraw
graph hbar (percent), over(revenu)      `o' title("Monthly income")    name(g4, replace) nodraw
graph hbar (percent), over(educ)        `o' title("Education")         name(g5, replace) nodraw
graph hbar (percent), over(foyer)       `o' title("Household size")    name(g6, replace) nodraw
graph combine g1 g2 g3 g4 g5 g6, cols(2) xsize(8) ysize(9) ///
    title("Respondent profile (N = `N')")
graph export "graphiques/A1_profile.png", replace width(1800)

* A2. Région
graph hbar (count), over(region, sort(1) descending) blabel(bar) bar(1, color("$C1")) ///
    ytitle("Respondents") ylabel(, nogrid) title("Region of residence")
graph export "graphiques/A2_region.png", replace width(1600)

* A3. Durée (en minutes : duree_sec / 60)
histogram duree_sec, width(60) frequency color("$C2") lcolor(white) ///
    xline(180, lcolor(red) lpattern(dash)) ///
    xlabel(0 "0" 300 "5" 600 "10" 900 "15" 1200 "20" 1500 "25") ///
    xtitle("Duration (minutes)") ytitle("Respondents") ///
    title("Survey completion time") note("Red line: 3 minutes (possible speeders)")
graph export "graphiques/A3_duration.png", replace width(1600)

* A4. Habitudes
graph hbar (percent), over(freq)      `o' title("Consumption frequency") name(h1, replace) nodraw
graph hbar (percent), over(type_pref) `o' title("Preferred chocolate")   name(h2, replace) nodraw
graph combine h1 h2, cols(1) xsize(7) ysize(7)
graph export "graphiques/A4_habits.png", replace width(1600)

* A5. Critères d'achat (part des répondants qui citent chaque critère)
graph hbar (mean) q11_*, ascategory yvaroptions(sort(1) descending ///
    relabel(1 "Price" 2 "Taste" 3 "Cocoa content" 4 "Brand" 5 "Fair trade" ///
            6 "Environment" 7 "Organic" 8 "Origin" 9 "Promotion")) ///
    blabel(bar, format(%3.2f)) bar(1, color("$C1")) ylabel(0(.2)1, nogrid) ///
    ytitle("Share of respondents") title("Purchase criteria")
graph export "graphiques/A5_purchase_criteria.png", replace width(1600)

* A6. Labels et préoccupations
graph hbar (percent), over(connait_ft)   `o' title("Knows Fairtrade")       name(k1, replace) nodraw
graph hbar (percent), over(connait_ra)   `o' title("Knows Rainforest")      name(k2, replace) nodraw
graph hbar (percent), over(preoc_env)    `o' title("Environmental concern") name(k3, replace) nodraw
graph hbar (percent), over(preoc_equite) `o' title("Fairness concern")      name(k4, replace) nodraw
graph combine k1 k2 k3 k4, cols(2) xsize(9) ysize(7)
graph export "graphiques/A6_labels_concerns.png", replace width(1800)

* A7. Test de compréhension
graph hbar (percent), over(test_comprehension, sort(1) descending) `o' ///
    title("Comprehension test") note("Correct answer: Fairtrade")
graph export "graphiques/A7_comprehension_test.png", replace width(1600)
restore

* =====================================================================
* B. LES CHOIX
* =====================================================================
* --- Tableaux : part de choix selon chaque niveau d'attribut ---
foreach v in label origine teneur agri_bio prix option {
    tab `v' produit_choisi, row nofreq
}

* --- B1. Graphique : part de choix (sans effet : 0,5) ---
local b "bar(1, color("$C1")) yline(.5, lpattern(dash) lcolor(gs8)) ylabel(0(.2)1, nogrid) ytitle("Share chosen")"
graph bar (mean) produit_choisi, over(label, label(labsize(vsmall))) `b' title("Label")          name(c1, replace) nodraw
graph bar (mean) produit_choisi, over(origine, label(labsize(vsmall))) `b' title("Cocoa origin")   name(c2, replace) nodraw
graph bar (mean) produit_choisi, over(teneur, label(labsize(vsmall))) `b' title("Cocoa content")  name(c3, replace) nodraw
graph bar (mean) produit_choisi, over(agri_bio, label(labsize(vsmall))) `b' title("Organic")        name(c4, replace) nodraw
graph bar (mean) produit_choisi, over(prix, label(labsize(vsmall))) `b' title("Price (€/100g)") name(c5, replace) nodraw
graph bar (mean) produit_choisi, over(option, label(labsize(vsmall))) `b' title("Position")       name(c6, replace) nodraw
graph combine c1 c2 c3 c4 c5 c6, cols(2) xsize(8) ysize(9) ///
    title("Choice shares by attribute level")
graph export "graphiques/B1_choice_shares.png", replace width(1800)

* --- B2-B4. Comportements de choix (calculs dans une copie temporaire) ---
preserve
bysort gid: egen pmin = min(prix)
bysort gid: egen pmax = max(prix)
keep if produit_choisi == 1 & pmin < pmax       // tablette choisie, prix différents
gen cheapest = (prix == pmin)                   // a choisi la moins chère

* B4. Au fil du questionnaire (fatigue ?)
graph bar (mean) cheapest, over(position_affichage) bar(1, color("$C1")) ///
    ylabel(0(.2)1, nogrid) b1title("Display order of the card") ///
    ytitle("Share choosing the cheapest bar") title("Choices across the questionnaire")
graph export "graphiques/B4_fatigue.png", replace width(1600)

* Par répondant
collapse (mean) cheapest, by(id_numerique)
count if cheapest == 1
local tjrs = r(N)
count
local Nr = r(N)
histogram cheapest, width(.125) start(0) percent color("$C2") lcolor(white) ///
    xtitle("Share of cards where the cheapest bar is chosen") ytitle("% of respondents") ///
    title("Price sensitivity per respondent") ///
    note("`tjrs' of `Nr' respondents always choose the cheapest bar (possible lexicographic behaviour)")
graph export "graphiques/B2_always_cheapest.png", replace width(1600)
restore

preserve
keep if produit_choisi == 1
collapse (sum) n_label = fairtrade n_ra = rainforest, by(id_numerique)
replace n_label = n_label + n_ra
histogram n_label, discrete percent color("$C1") lcolor(white) xlabel(0(1)8) ///
    xtitle("Number of labelled bars chosen (out of 8)") ytitle("% of respondents") ///
    title("Labelled choices per respondent")
graph export "graphiques/B3_labelled_choices.png", replace width(1600)
restore

log close
