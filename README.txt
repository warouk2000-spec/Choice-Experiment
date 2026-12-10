Consumer Valuation of Fairtrade and Rainforest Alliance Chocolate: A Discrete Choice Experiment

Author: Warou Koudjom, Master 2, Université de Montpellier

Software: R / RStudio (steps 0–5), Stata 18+ (steps 6–8)

This repository contains the full pipeline, from the design of the choice cards to the estimation.
Run the scripts in the order below.

----------------------------------------------------------------------------------------------------

Pipeline

  Step   File                             Run                            Output
  ------ -------------------------------- ------------------------------ ------------------------------------------------------------------
  0      0_plan_experience.Rmd            once                           plan_chocolat_v2.csv
  1      schema.R                         called by steps 2, 3 and 5     list of data columns
  2      first_step.R                     once                           Google Sheet + url_google_sheet.txt
  3      app.R                            online survey                  responses in the Google Sheet
  4      mise_en_ligne.R                  once, or after editing app.R   survey link
  5      recuperer_donnees.R              at each update                 donnees/dce_chocolat_long.dta
  6      1_nettoyage_base.do              at each update                 donnees/dce_chocolat_clean.dta
  7      2_statistiques_descriptives.do   at each update                 resultats/table1_descriptive.xlsx, graphiques/A*, graphiques/B*
  8      3_modeles.do                     at each update                 resultats/tests_IID.xlsx, resultats/3_modeles.log, graphiques/D*

----------------------------------------------------------------------------------------------------

Step 0. Experimental design (0_plan_experience.Rmd)

This script builds the choice cards. Each card shows two chocolate bars, A and B, described by five
attributes. The reference level of each attribute is in italics.

  Attribute         Levels
  ----------------- ----------------------------------------------
  Label             Conventional, Fairtrade, Rainforest Alliance
  Price (€/100 g)   1.50, 2.50, 3.50
  Cocoa origin      Ecuador, Côte d'Ivoire, Ghana
  Cocoa content     30% (milk), 70% (dark), 85% (extra dark)
  Organic           No, Yes

How the design is built:

1.  Full factorial of 162 profiles, combined into A/B pairs.
2.  D-efficient selection of 24 cards with optFederov (seed 12345).
3.  Cards split into 3 blocks of 8 cards.
4.  A and B swapped on half of the cards.

Check: A and B always differ on all five attributes.

Caution:

- Only the first code chunk is used. The second chunk is an outdated design.
- Do not re-run this script during data collection.

Step 1. Data structure (schema.R)

This script defines the column names shared by steps 2, 3 and 5.

The data are in long format: one row per respondent × card × alternative, which gives 16 rows per
respondent.

Step 2. Google Sheet (first_step.R)

This script runs once only. It does three things:

- authorises Google access and stores the token in .secrets/;
- creates the Google Sheet DCE_Chocolat_Reponses;
- writes the Sheet's URL into app.R.

A safeguard stops the script if a Sheet already exists.

Step 3. Online survey (app.R)

This is the Shiny questionnaire. It contains, in order:

1.  socio-demographics;
2.  consumption habits;
3.  a comprehension test (correct answer: Fairtrade);
4.  8 choice cards;
5.  attitudes and label awareness.

How the survey works:

- Each new respondent receives the least-filled block.
- The 8 cards are shown in random order; the order is recorded in position_affichage.
- A cookie prevents the same browser from answering twice.
- The completion time is recorded in duree_sec.
- The 16 rows of a respondent are saved only when the respondent finishes the survey.

Step 4. Deployment (mise_en_ligne.R)

This script publishes the app on shinyapps.io.

Survey link: https://warou.shinyapps.io/dce-chocolat/

The QR codes are in QR_questionnaire_chocolat.png and QR_enquete_chocolat_affiche.png.

Notes:

- This file contains the shinyapps secret key: do not share it.
- The free plan allows 25 active hours per month.

Step 5. Download responses (recuperer_donnees.R)

This script:

- reads the Google Sheet;
- saves a dated raw backup in donnees/sauvegardes/;
- keeps complete respondents only (16 rows) and removes duplicates;
- rebuilds id_numerique and gid (= id_numerique × 100 + card number);
- checks that each card has exactly one chosen alternative;
- exports the data to Excel, Stata (.dta) and CSV in donnees/.

Close Excel before running it. An open file blocks the export.

Step 6. Data cleaning (1_nettoyage_base.do)

The French text answers are recoded in place: same variable names, no new variables. Each recoding
uses replace, then destring, then lab def, lab val and lab var, with short English labels.

  Variables                                                                                                                               Coding
  --------------------------------------------------------------------------------------------------------------------------------------- --------------------------------------------
  Binary: sexe (1 = female), agri_bio, asso_env, asso_soli, option (1 = A/left), produit_choisi, attribute dummies, q11_*, test_correct   0 = No, 1 = Yes
  label / origine                                                                                                                         0 = reference, 1, 2 (see Step 0)
  teneur                                                                                                                                  30, 70, 85
  region                                                                                                                                  1–14 = French regions, 15 = outside France
  tranche_age, educ, revenu, freq, preoc_env, preoc_equite                                                                                ordered, from 1 = lowest
  connait_ft, connait_ra                                                                                                                  0 = No, 1 = Seen it, 2 = Knows it

Built-in checks:

- destring stops on any unexpected answer.
- The script asserts one choice per card and 16 rows per respondent.

Step 7. Descriptive statistics (2_statistiques_descriptives.do)

This script produces the frequency tables and Table 1 (resultats/table1_descriptive.xlsx), plus the
graphs below.

  Graph   Content
  ------- ---------------------------------------------------------------------------------------------------------
  A1–A7   sample profile, region, completion time, habits, purchase criteria, label awareness, comprehension test
  B1      choice share by attribute level (no effect = 0.5)
  B2      share of cheapest-option choices per respondent (lexicographic behaviour)
  B3      number of labelled bars chosen
  B4      choices across card order (fatigue)

Step 8. Models and tests (3_modeles.do)

Model attributes: fairtrade rainforest civ ghana t70 t85 bio prix.

1.  Conditional logit (clogit, standard errors clustered by respondent).
    - WTP = −β_attribute / β_price, computed with nlcom.
    - H2: fairtrade = rainforest.
    - H3: effect of cocoa origin.
2.  Observed heterogeneity (H4): label × attitudes, using c.x#c.y (no new variables).
3.  Mixed logit (mixlogit, 500 draws): price fixed, other attributes normal.
4.  IID tests, saved in resultats/tests_IID.xlsx:
    - T1: mixed vs conditional logit (LR test), then the standard deviation of each random
      parameter.
    - T2–T4: Swait–Louviere tests comparing France vs outside France, test passed vs failed, and
      cards 1–4 vs 5–8.
    - T5: position bias.
5.  WTP graphs (D1–D3): full sample, French residents, and the distribution of individual WTP.
6.  Robustness: the model is re-estimated without speeders (< 3 min), on respondents who passed the
    test, and on French residents only.

Note on IIA: each card has only two alternatives. The Hausman–McFadden and Small–Hsiao tests
therefore cannot be computed, because removing one alternative leaves no choice. The other
implications of IID are tested instead (T1–T5).

----------------------------------------------------------------------------------------------------

Update routine

1.  Close Excel.
2.  Run recuperer_donnees.R.
3.  In Stata, run 1_nettoyage_base.do, then 2_statistiques_descriptives.do, then 3_modeles.do.

Do not share

- .secrets/ (Google token)
- mise_en_ligne.R (shinyapps key)
