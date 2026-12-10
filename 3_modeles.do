* =====================================================================
*  3. MODÈLES ET TESTS - DCE chocolat
*  Entrée  : donnees/dce_chocolat_clean.dta (produite par 1_nettoyage_base.do)
*  Sorties : resultats/tests_IID.xlsx, resultats/3_modeles.log
*            graphiques/D1_WTP_full.png, D2_WTP_France.png, D3_individual_WTP.png
*
*  Plan :
*   1. Logit conditionnel (H1, H2, H3) + consentements à payer (CAP)
*   2. Hétérogénéité observée (H4) : interactions label x valeurs
*   3. Logit mixte
*   4. Tests de l'hypothèse IID
*   5. Graphiques des CAP
*   6. Robustesse
*
*  Sur l'hypothèse IID : chaque carte n'a que 2 tablettes, sans option
*  « aucune ». Les tests IIA de Hausman-McFadden et Small-Hsiao retirent une
*  alternative : il n'en resterait qu'une, ils sont donc impossibles ici.
*  On teste les autres conséquences de l'IID :
*    T1. Logit mixte vs logit conditionnel (préférences homogènes ?)
*    T2-T4. Swait-Louviere (1993) : même variance des erreurs entre
*           France / hors France, test réussi / raté, cartes 1-4 / 5-8
*    T5. Biais de position (tablette de gauche)
* =====================================================================
clear all
set more off
cd "C:/UN MONTPELLIER/COURS MASTER 2/Choice experiment/RICHARD_WOK/PROJET_Chocolat"
capture mkdir graphiques
capture mkdir resultats
capture log close
log using "resultats/3_modeles.log", replace text

set scheme s2color
graph set window fontface "Arial"
global C1 "102 62 38"
global C2 "198 141 82"

use "donnees/dce_chocolat_clean.dta", clear

* Attributs (références : conventionnel, Équateur, 30 %, non bio)
global X fairtrade rainforest civ ghana t70 t85 bio prix

* =====================================================================
* 1. LOGIT CONDITIONNEL
* =====================================================================
clogit produit_choisi $X, group(gid) vce(cluster id_numerique)
estimates store CL
scalar ll_cl = e(ll)

* CAP (€ / 100 g) = - b_attribut / b_prix
nlcom (WTP_fairtrade:  -_b[fairtrade]/_b[prix])  ///
      (WTP_rainforest: -_b[rainforest]/_b[prix]) ///
      (WTP_civ:        -_b[civ]/_b[prix])        ///
      (WTP_ghana:      -_b[ghana]/_b[prix])      ///
      (WTP_organic:    -_b[bio]/_b[prix])        ///
      (WTP_t70:        -_b[t70]/_b[prix])        ///
      (WTP_t85:        -_b[t85]/_b[prix])

* H2 : Fairtrade > Rainforest Alliance
test fairtrade = rainforest
nlcom (diff_WTP_FT_RA: -(_b[fairtrade] - _b[rainforest])/_b[prix])

* H3 : origine du cacao
test civ ghana            // effet global de l'origine
test civ = ghana          // Côte d'Ivoire vs Ghana

* =====================================================================
* 2. HÉTÉROGÉNÉITÉ OBSERVÉE (H4) : interactions (pas de nouvelles variables :
*    la notation c.x#c.y fait le produit directement dans le modèle)
*    Attendu : rainforest x environnement > 0 ; fairtrade x équité > 0
* =====================================================================
clogit produit_choisi $X c.fairtrade#c.preoc_env  c.rainforest#c.preoc_env ///
                         c.fairtrade#c.preoc_equite c.rainforest#c.preoc_equite, ///
       group(gid) vce(cluster id_numerique)
clogit produit_choisi $X c.fairtrade#c.asso_env  c.rainforest#c.asso_env ///
                         c.fairtrade#c.asso_soli c.rainforest#c.asso_soli, ///
       group(gid) vce(cluster id_numerique)
clogit produit_choisi $X c.fairtrade#c.connait_ft c.rainforest#c.connait_ra, ///
       group(gid) vce(cluster id_numerique)

* =====================================================================
* 3. LOGIT MIXTE (prix fixe, autres attributs aléatoires normaux)
* =====================================================================
capture which mixlogit
if _rc ssc install mixlogit
global RAND fairtrade rainforest civ ghana t70 t85 bio
sort id_numerique gid
mixlogit produit_choisi prix, group(gid) id(id_numerique) rand($RAND) nrep(500)
estimates store MXL
scalar b_prix_mxl = _b[Mean:prix]
scalar ll_mxl = e(ll)
nlcom (WTP_fairtrade:  -_b[Mean:fairtrade]/_b[Mean:prix])  ///
      (WTP_rainforest: -_b[Mean:rainforest]/_b[Mean:prix]) ///
      (diff_FT_RA:     -(_b[Mean:fairtrade]-_b[Mean:rainforest])/_b[Mean:prix])

* =====================================================================
* 4. TESTS DE L'HYPOTHÈSE IID
* =====================================================================
tempname R
tempfile tests
postfile `R' str60 test str40 h0 double(stat df pvalue) str40 conclusion using `tests', replace

* ---- T1. Logit mixte vs conditionnel --------------------------------
*  H0 : tous les écarts-types = 0 (préférences homogènes => logit IID suffit)
*  (LR à la frontière : p-valeur chi2 conservatrice)
local KR : word count $RAND
scalar lr1 = 2 * (ll_mxl - ll_cl)
scalar p1  = chi2tail(`KR', lr1)
post `R' ("T1 Mixed vs conditional logit (LR)") ("All random SDs = 0") ///
    (lr1) (`KR') (p1) (cond(p1 < .05, "Reject: heterogeneity -> MXL", "Not rejected: CL is fine"))
estimates restore MXL
foreach v of global RAND {
    quietly test [SD]`v' = 0
    post `R' ("T1b SD of `v' (Wald)") ("SD(`v') = 0") ///
        (r(chi2)) (1) (r(p)) (cond(r(p) < .05, "Significant heterogeneity", "Not significant"))
}

* ---- T2-T4. Swait-Louviere ------------------------------------------
*  Groupe 1 = condition vraie. On cherche l'échelle relative mu qui
*  maximise la vraisemblance du modèle commun (balayage 0,10 à 4).
*   - coefficients égaux ?                    (df = K)
*   - H1a : égaux à l'échelle près ?          (df = K-1)
*   - H1b : même échelle (même variance) ?    (df = 1)
capture program drop swait_louviere
program swait_louviere, rclass
    args cond
    tempvar g
    quietly gen byte `g' = (`cond')
    quietly clogit produit_choisi $X, group(gid)
    local llp = e(ll)
    quietly clogit produit_choisi $X if `g' == 0, group(gid)
    local ll0 = e(ll)
    quietly clogit produit_choisi $X if `g' == 1, group(gid)
    local ll1 = e(ll)
    local K : word count $X
    local best_ll = -1e10
    local best_mu = 1
    foreach mu of numlist 0.10(0.02)4 {
        local Xs ""
        foreach v of global X {
            tempvar s
            quietly gen double `s' = `v' * cond(`g' == 1, `mu', 1)
            local Xs "`Xs' `s'"
        }
        quietly clogit produit_choisi `Xs', group(gid)
        if e(ll) > `best_ll' {
            local best_ll = e(ll)
            local best_mu = `mu'
        }
        drop `Xs'
    }
    return scalar lr_eq  = -2 * (`llp' - `ll0' - `ll1')
    return scalar df_eq  = `K'
    return scalar lr_h1a = -2 * (`best_ll' - `ll0' - `ll1')
    return scalar df_h1a = `K' - 1
    return scalar lr_h1b = -2 * (`llp' - `best_ll')
    return scalar mu     = `best_mu'
end

local n2 "T2 France vs outside"
local c2 "region != 15"
local n3 "T3 Test passed vs failed"
local c3 "test_correct == 1"
local n4 "T4 Cards 5-8 vs 1-4"
local c4 "position_affichage >= 5"
forvalues j = 2/4 {
    di _n as txt "==== Swait-Louviere : `n`j'' ===="
    swait_louviere "`c`j''"
    local mu = r(mu)
    di "Relative scale mu (group 1 / group 0) = " %5.2f `mu'
    local p = chi2tail(r(df_eq), r(lr_eq))
    post `R' ("`n`j'': equal parameters") ("Same betas (pref. + scale)") ///
        (r(lr_eq)) (r(df_eq)) (`p') (cond(`p' < .05, "Reject", "Not rejected"))
    local p = chi2tail(r(df_h1a), r(lr_h1a))
    post `R' ("`n`j'': H1a equal up to scale") ("Betas equal up to mu") ///
        (r(lr_h1a)) (r(df_h1a)) (`p') (cond(`p' < .05, "Reject: different preferences", "Not rejected"))
    local p = chi2tail(1, r(lr_h1b))
    post `R' ("`n`j'': H1b equal scale (mu=" + string(`mu', "%4.2f") + ")") ///
        ("Equal error variance") (r(lr_h1b)) (1) (`p') ///
        (cond(`p' < .05, "Reject: different variance", "Not rejected: same variance"))
}

* ---- T5. Biais de position -------------------------------------------
clogit produit_choisi $X asc_a, group(gid) vce(cluster id_numerique)
quietly test asc_a = 0
post `R' ("T5 Position bias (left alternative)") ("No preference for left") ///
    (r(chi2)) (1) (r(p)) (cond(r(p) < .05, "Reject: position bias", "Not rejected: no bias"))
postclose `R'

preserve
use `tests', clear
format stat %9.2f
format pvalue %6.4f
list, noobs sep(0) abbreviate(12)
export excel using "resultats/tests_IID.xlsx", firstrow(variables) replace
restore

* =====================================================================
* 5. GRAPHIQUES DES CAP
* =====================================================================
capture program drop wtp_plot
program wtp_plot
    args condition titre fichier
    quietly clogit produit_choisi $X `condition', group(gid) vce(cluster id_numerique)
    local attrs fairtrade rainforest civ ghana t70 t85 bio
    local n : word count `attrs'
    tempname W
    matrix `W' = J(`n', 3, .)
    forvalues i = 1/`n' {
        local a : word `i' of `attrs'
        quietly nlcom -_b[`a'] / _b[prix]
        matrix b = r(b)
        matrix V = r(V)
        matrix `W'[`i', 1] = b[1,1]
        matrix `W'[`i', 2] = b[1,1] - 1.96 * sqrt(V[1,1])
        matrix `W'[`i', 3] = b[1,1] + 1.96 * sqrt(V[1,1])
    }
    preserve
    clear
    svmat `W'
    rename (`W'1 `W'2 `W'3) (wtp lo hi)
    gen y = `n' - _n + 1
    label define ylab 7 "Fairtrade" 6 "Rainforest" 5 "Côte d'Ivoire" 4 "Ghana" ///
                      3 "Cocoa 70%" 2 "Cocoa 85%" 1 "Organic", replace
    label values y ylab
    twoway (rcap lo hi y, horizontal lcolor(gs6)) (scatter y wtp, mcolor("$C1") msize(large)), ///
        xline(0, lpattern(dash)) ylabel(1/`n', valuelabel angle(0) nogrid) ytitle("") ///
        xtitle("WTP (€/100g) vs conventional, Ecuador, 30%, non-organic") ///
        legend(off) title("`titre'") note("95% CI (delta method, SE clustered by respondent)")
    graph export "graphiques/`fichier'", replace width(1600)
    list y wtp lo hi, noobs
    restore
end

wtp_plot ""                 "WTP: full sample"      D1_WTP_full.png
wtp_plot "if region != 15"  "WTP: French residents" D2_WTP_France.png

* D3. CAP individuels (logit mixte) : Fairtrade vs Rainforest
estimates restore MXL
tempfile betas
mixlbeta fairtrade rainforest, saving(`betas') replace nrep(500)
preserve
use `betas', clear
replace fairtrade  = -fairtrade  / scalar(b_prix_mxl)
replace rainforest = -rainforest / scalar(b_prix_mxl)
summarize fairtrade rainforest, detail
twoway (kdensity fairtrade, lcolor("$C1") lwidth(thick)) ///
       (kdensity rainforest, lcolor("$C2") lwidth(thick) lpattern(dash)), ///
    xline(0, lcolor(gs10)) xtitle("Individual WTP (€/100g)") ytitle("Density") ///
    legend(order(1 "Fairtrade" 2 "Rainforest Alliance") rows(1) position(6)) ///
    title("Distribution of individual WTP (mixed logit)")
graph export "graphiques/D3_individual_WTP.png", replace width(1600)
restore

* =====================================================================
* 6. ROBUSTESSE
* =====================================================================
di _n "--- Excluding responses under 3 minutes ---"
clogit produit_choisi $X if duree_sec >= 180, group(gid) vce(cluster id_numerique)
di _n "--- Respondents who passed the comprehension test ---"
clogit produit_choisi $X if test_correct == 1, group(gid) vce(cluster id_numerique)
di _n "--- French residents only ---"
clogit produit_choisi $X if region != 15, group(gid) vce(cluster id_numerique)

log close
