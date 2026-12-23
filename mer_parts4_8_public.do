/******************************************************************************
  DATA DRIVEN DRESSAGE: THE MER SERIES, PARTS 4-8

  One file for Parts 4-8 of the MER series (Parts 1-3 have their own
  do-files). Each post's analysis is a PART below:
      PART 4-5  Eventing after their MER: participation and safety
                                                             (output/merparts4to8/p45_eventing/)
      PART 6-7  Follow the money: USDF and USEF               (output/merparts4to8/p67_money/)
      PART 8    How big a hit could the MER be? (marginal riders)
                                                             (output/merparts4to8/p8_marginal/)
  Each PART keeps its own header (what it does, the numbers it should
  reproduce, "Expect:" lines) and builds its own data from the raw files, so
  the parts don't depend on each other. To run one post only, run from the top
  through the setup below, then that PART, then the end.

  HOW TO RUN
      Set global root (and outroot, if different) below and run the file.
      Stata 16 or newer, no packages to install.

  FOLDERS
      In raw: shows/, where are competitions/, costs - prize lists/,
      rider awards/, breeds/, xwalks/ (see each PART's header for file names).
      Copy every file from each post's raw_xwalks folder into raw/xwalks.
      In outroot (NOT the synced root):
        output/merparts4to8/   made by this file: logs/mer_parts4_8.log and one
                             folder per PART with data/ and figures/
******************************************************************************/

clear all
set more off
version 16

* >>> CHANGE THIS LINE to your own folder <<<
global root  "."
global raw   "$root/raw"
* Outputs go OUTSIDE the root (root = where the raw files sync).
global outroot "."                     // <-- where outputs and logs go
global post  "merparts4to8"
global outdir "$outroot/output/$post"
global logs  "$outdir/logs"
capture mkdir "$outroot"
capture mkdir "$outroot/output"
capture mkdir "$outdir"
capture mkdir "$logs"
capture log close
log using "$logs/mer_parts4_8.log", replace text

/******************************************************************************
  PART 4-5: EVENTING AFTER THEIR MER: PARTICIPATION AND SAFETY
  Everything below, up to the next PART, is that post's own do-file, unchanged
  except that its setup, log and sync copy are handled once by this file.
  Its data and figures go to output/merparts4to8/p45_eventing/.
******************************************************************************/
global data  "$outdir/p45_eventing/data"
global figs  "$outdir/p45_eventing/figures"
capture mkdir "$outdir/p45_eventing"
capture mkdir "$data"
capture mkdir "$figs"
* Chart colors (same look as the other posts)
global BG    "246 243 235"
global INK   "36 43 38"
global GREY  "108 111 105"
global GRID  "235 229 216"
global RULE  "227 221 208"
global TRACK "235 229 216"
global GREEN "67 136 97"
global TERRA "179 94 58"
global SAND  "223 205 150"
capture graph set window fontface "Inter"

/******************************************************************************
  E1  USEA'S PUBLIC TAX FILINGS
  xwalk_usea_990.csv: revenue, expenses, net assets, member dues and
  competition & events revenue by fiscal year (ends November), typed from
  Form 990 Part I and Part VIII. From FY2023 dues are on line 1b, before that
  on a line 2 program line; FY2021 includes a $327k government grant.
  cpi_u_annual.csv: CPI-U annual averages (all items, not seasonally adjusted).
******************************************************************************/
import delimited using "$raw/xwalks/cpi_u_annual.csv", clear varnames(1)
rename year fy
tempfile cpi
quietly save `cpi'
import delimited using "$raw/xwalks/xwalk_usea_990.csv", clear varnames(1)
merge 1:1 fy using `cpi', keep(match) nogenerate
sort fy
gen comp     = competition_events / 1e6
gen comp_cpi = comp[1] * cpi / cpi[1]          // 2013 money grown with prices
gen dues     = member_dues / 1e6
gen net      = (revenue - expenses) / 1e6
gen na       = net_assets / 1e6
gen months   = net_assets / (expenses / 12)    // savings in months of spending
format comp comp_cpi dues net na %5.2f
format months %4.1f
list fy comp comp_cpi dues net na months, noobs sep(0)
* Expect: competition & events $1.43M (2013), $1.22M (2019), $0.93M (2020),
*         $1.29M (2022), $1.51M (2023), $1.70M (2024), $1.69M (2025);
*         at 2013 money grown with prices, 2025 = $1.98M.
*         Gain/loss FY2022-25: -457k, -370k, -481k, -494k; FY2021 +799k.
*         Savings $2.21M (2022) -> $0.87M (2025), about 2.3 months of spending.
quietly save "$data/usea_990.dta", replace

* National eventing starters and horse-fall rate (national statistics published
* each year, calendar year): xwalk_eventing_starters.csv
import delimited using "$raw/xwalks/xwalk_eventing_starters.csv", clear varnames(1)
list year usa_starters usa_horse_fall_pct, noobs sep(0)
* Expect: about 40,000 a year 2013-2017; 39,126 (2021) -> 33,601 (2022), a drop
*         of about 1/7 the year BEFORE the new MERs; 33,550 (2023), 32,066 (2024),
*         29,102 (2025).
quietly save "$data/eventing_starters.dta", replace

* Published counts quoted in the post (USEA news and board meeting notes)
import delimited using "$raw/xwalks/xwalk_usea_published.csv", clear varnames(1) stringcols(4)
list year measure value, noobs sep(0)
* Expect: starters 43,471 (2015); venues 140 (2015) -> 100 (2023); paid members
*         12,088 (2017 peak) -> about 11,000 (2024); starters +5.6% (2024), -6% (2025).
quietly save "$data/usea_published.dta", replace

/******************************************************************************
  E3  DIFFERENCE-IN-DIFFERENCES: US VS OTHER BIG EVENTING COUNTRIES
  xwalk_eventing_countries.csv: starters and horse falls (% of starters) at
  national competitions, calendar years 2013-2025, for Australia, France,
  Great Britain, Germany and the US (national statistics published each year).
  Treated = US from 2023 (new MERs). Country and year fixed effects. With five
  countries, standard errors mean little, so each other country is also run as
  a fake "treated" country (placebo): is the US unusual?
******************************************************************************/
import delimited using "$raw/xwalks/xwalk_eventing_countries.csv", clear varnames(1)
gen ls      = ln(starters)
gen per1000 = 10 * horse_fall_pct              // horse falls per 1,000 starters
encode country, gen(cid)
quietly save "$data/eventing_countries.dta", replace
foreach y in ls per1000 {
    foreach s in 0 1 {
        local cond = cond(`s', "if !inlist(year, 2020, 2021)", "")
        local lab  = cond(`s', "no 2020-21", "all years")
        foreach tc in USA AUS FRA GBR GER {
            quietly gen byte T = country == "`tc'" & year >= 2023
            quietly regress `y' T i.cid i.year `cond'
            display as text "`y'  `lab'  treated `tc':  " as result %7.3f _b[T]
            drop T
        }
    }
}
* Expect (log starters): US -0.012 without 2020-21 (-0.095 all years); placebos
*         AUS +0.218, FRA +0.081, GBR -0.366, GER +0.078 -> US is in the middle.
* Expect (horse falls per 1,000): US +0.56 without 2020-21 (+0.51 all years);
*         placebos AUS -0.95, FRA +0.66, GBR -0.28, GER +0.01.
* With 2022 as the only before year (log starters, all 2022-2025):
foreach tc in USA AUS FRA GBR GER {
    quietly gen byte T = country == "`tc'" & year >= 2023
    quietly regress ls T i.cid i.year if year >= 2022
    display as text "ls  2022 as the before year  treated `tc':  " as result %7.3f _b[T]
    drop T
}
* Expect: US -0.094; AUS +0.379, FRA -0.012, GBR -0.292, GER +0.018.
* US horse falls per 1,000 starters, before (2013-22) and after (2023-24):
quietly summarize per1000 if country == "USA" & year < 2023
display as text "US before: " as result %4.2f r(mean)
quietly summarize per1000 if country == "USA" & year >= 2023
display as text "US after:  " as result %4.2f r(mean)
* Expect: 1.54 before, 1.53 after (2023-25). Other countries: about 2.4 (2013-19) -> 1.7 (2023-25).

/******************************************************************************
  E4  DIFFERENCE-IN-DIFFERENCES INSIDE USEF: USEA VS USDF AND USHJA
  Total revenue, expenses and net assets from the public tax filings:
  xwalk_usea_990.csv (USEA, eventing), xwalk_990_ushja.csv (USHJA,
  hunter/jumper), xwalk_990_usef_usdf.csv (USDF rows). USEA and USHJA fiscal
  years end in November (FY t = season t); USDF's ends in March, so USDF
  FY t = season t-1.
******************************************************************************/
import delimited using "$raw/xwalks/xwalk_usea_990.csv", clear varnames(1)
keep fy revenue expenses net_assets
gen org = "USEA"
gen season = fy
tempfile fin
quietly save `fin'
import delimited using "$raw/xwalks/xwalk_990_ushja.csv", clear varnames(1)
gen org = "USHJA"
gen season = fy
append using `fin'
quietly save `fin', replace
import delimited using "$raw/xwalks/xwalk_990_usef_usdf.csv", clear varnames(1)
keep if org == "USDF"
keep org fy revenue expenses net_assets
gen season = fy - 1
append using `fin'
keep if inrange(season, 2013, 2024)
gen lrev   = ln(revenue)
gen margin = 100 * (revenue - expenses) / expenses   // gain as % of spending
encode org, gen(oid)
bysort org: egen r19 = max(cond(season == 2019, revenue, .))
gen idx = 100 * revenue / r19
drop r19
quietly save "$data/usef_groups.dta", replace
foreach y in lrev margin {
    foreach tc in USEA USDF USHJA {
        quietly gen byte T = org == "`tc'" & season >= 2023
        quietly regress `y' T i.oid i.season
        display as text "`y'  all years  treated `tc':  " as result %7.3f _b[T]
        quietly regress `y' T i.oid i.season if season >= 2022
        display as text "`y'  2022 as the before year  treated `tc':  " as result %7.3f _b[T]
        drop T
    }
}
* Expect (log revenue): USEA -0.257 all years (picks up the gap that opened
*         in 2022 and earlier), -0.031 with 2022 as the before year.
* Expect (margin, % of spending): USEA +9.7 with 2022 as the before year
*         (USEA's losses didn't deepen; USDF's and USHJA's margins fell).
list org season idx if inrange(season, 2021, 2024), noobs sepby(org)
* Expect, 2019 = 100: USEA 88 (2022), 82 (2023), 90 (2024); USDF 116, 110, 109;
*         USHJA 110, 120, 116.

/******************************************************************************
  E5  BY LEVEL: PRELIMINARY AND UP vs BEGINNER NOVICE-TRAINING
  xwalk_eventing_divisions.csv: one row per division at each national horse
  trial on USEA's public results pages (event pages 15000-19200, June 2012 to
  2026), FEI divisions included but grouped out below. Counts only, no names:
  starters (as printed), n_listed (competitors listed), rf_xc (rider falls on
  cross-country), xc_nc (did not finish cross-country), mr_xc (MR on
  cross-country; meaning unclear, not used). Scraper and parser are in the
  post's python folder.
  The MER covers Preliminary, Intermediate and Advanced. Modified is shown
  on its own; Starter, "Other" and FEI divisions are left out.
******************************************************************************/
import delimited using "$raw/xwalks/xwalk_eventing_divisions.csv", clear varnames(1)
keep if year >= 2013
gen grp = ""
replace grp = "low" if inlist(level, "BN", "Novice", "Training")
replace grp = "mod" if level == "Modified"
replace grp = "up"  if inlist(level, "Preliminary", "Intermediate", "Advanced")
keep if grp != ""
save "$data/eventing_divisions.dta", replace

* E5.1 Starters by group and year
collapse (sum) starters, by(year grp)
reshape wide starters, i(year) j(grp) string
list year starterslow startersmod startersup, noobs clean
* Expect: Preliminary and up 9,151 (2013), 8,370 (2019), 6,029 (2022), 5,375,
*         5,268, 4,873, 4,135 (2026). BN-Training 29,900 (2019), 25,769 (2022),
*         20,616 (2026). Modified 1,833 (2022) -> 2,575, 2,802, 2,764, 2,652.
*         Together they add up to the national totals (2019: 38,925 vs 38,885).
egen allst = rowtotal(starterslow startersmod startersup)
gen share_up = 100 * startersup / allst
list year share_up if inlist(year, 2016, 2019, 2022, 2026), noobs clean
* Expect: about 22% (2016 and 2019), 18% (2022), 15% (2026).
foreach g in low mod up {
    quietly summarize starters`g' if year == 2022
    gen ix_`g' = 100 * starters`g' / r(mean)
}
replace ix_mod = . if year < 2018    // Modified started in 2017 (28 starters)
gen gap = 100 * (ln(startersup) - ln(starterslow))
quietly summarize gap if year == 2022
replace gap = gap - r(mean)
list year ix_low ix_mod ix_up gap, noobs clean
* Expect (2022 = 100, 2026): BN-Training 80, Modified 145, Preliminary+ 69.
* Expect (gap vs 2022, log points x 100): 2013-2019 about +17 to +25; 2021 0;
*         2023 -10.9, 2024 -7.5, 2025 -3.5, 2026 -15.4.
save "$data/eventing_levels_year.dta", replace

* E5.2 DD on log starters, 2021-2026 (2021-2022 = before)
preserve
keep if year >= 2021
keep year starterslow startersup
reshape long starters, i(year) j(grp) string
gen lny  = ln(starters)
gen up   = grp == "up"
gen post = year >= 2023
regress lny up i.year c.up#c.post
* Expect: up x post -0.094 (Preliminary and up about 9% further down).
restore

* E5.3 Rider falls on cross-country: LPM, one row per starter, clustered by event
use "$data/eventing_divisions.dta", clear
keep if inlist(grp, "low", "up") & year != 2020
gen up   = grp == "up"
gen post = year >= 2023
preserve
collapse (sum) rf_xc n_listed, by(up post)
gen per1000 = 1000 * rf_xc / n_listed
list, noobs clean
* Expect: BN-Training 19.2 -> 21.5; Preliminary and up 27.1 -> 24.2 per 1,000.
restore
gen w1 = rf_xc
gen w0 = n_listed - rf_xc
gen id = _n
reshape long w, i(id) j(fall)
drop if w == 0
expand w
regress fall up i.year c.up#c.post, vce(cluster eid)
display "DD per 1,000 starters: " %5.2f 1000 * _b[c.up#c.post]
* Expect: -5.25 per 1,000 (95% CI -7.99 to -2.50), 458,984 starters.

/******************************************************************************
  E6  DO HELD-BACK RIDERS FALL AT THE LOWER LEVELS?
  xwalk_eventing_riders.csv: one row per starter at each national horse trial
  on USEA's public results pages (eid, year, month, level, rider_id, fall).
  rider_id is a number in place of the rider's name (no names in the file);
  fall = rider fall on cross-country. Keep this file private: it is one row
  per starter.
  Groups at Training (and Novice): riders who rode Preliminary or up in an
  earlier year ("dropped down"); otherwise by how many earlier calendar years
  the rider had starts at that level: first year, 2nd year, 3rd+ year (stayers,
  the riders the MER would keep at Training).
******************************************************************************/
import delimited using "$raw/xwalks/xwalk_eventing_riders.csv", clear varnames(1)
keep if inrange(year, 2012, 2026)
gen byte up = inlist(level, "Preliminary", "Intermediate", "Advanced") | substr(level, 1, 3) == "FEI"
gen byte tr = level == "Training"
gen byte nv = level == "Novice"
preserve
    collapse (max) tr_y = tr nv_y = nv up_y = up, by(rider_id year)
    sort rider_id year
    by rider_id: gen tr_before = sum(tr_y) - tr_y
    by rider_id: gen nv_before = sum(nv_y) - nv_y
    by rider_id: gen byte up_before = (sum(up_y) - up_y) > 0
    keep rider_id year tr_before nv_before up_before
    tempfile ry
    quietly save `ry'
restore
merge m:1 rider_id year using `ry', nogenerate
keep if year >= 2016 & year != 2020
gen per = cond(year <= 2019, 1, cond(year <= 2022, 2, cond(year <= 2024, 3, 4)))
label define per 1 "2016-19" 2 "2021-22" 3 "2023-24" 4 "2025-26", replace
label values per per
label define g 1 "first year" 2 "2nd year" 3 "3rd+ year (stayer)" 4 "dropped down", replace
gen fall1000 = 1000 * fall
foreach lv in Training Novice {
    local b = cond("`lv'" == "Training", "tr_before", "nv_before")
    preserve
    keep if level == "`lv'"
    gen g = cond(up_before, 4, min(`b', 2) + 1)
    label values g g
    display as result _n "`lv': rider falls per 1,000 starters, and share of starts (%)"
    table g per, contents(mean fall1000) format(%5.1f)
    tab g per, column nofreq
    table per, contents(mean fall1000) format(%5.1f)
    restore
}
* Expect, Training (falls per 1,000; 2016-19, 2021-22, 2023-24, 2025-26):
*   first year 32.0 27.4 43.6 42.0; 2nd year 29.1 27.7 29.8 41.3;
*   stayers 26.6 29.2 28.5 27.6; dropped down 13.8 15.9 17.2 17.7; all 21.6 21.8 25.1 26.7.
*   Stayers' share of Training starts 15.6, 16.4, 17.0, 19.2%.
*   Shift-share 2021-22 -> 2025-26 (+4.9): who rides there +0.1, riders falling more +4.8.
* Expect, Novice: stayers 16.7 17.9 21.8 22.6; first year 25.9 19.2 29.0 25.7;
*   all 16.4 15.2 18.5 19.7; shift-share +4.5 = -0.2 + 4.7.

/******************************************************************************
  E2  CHARTS
******************************************************************************/
* Chart 1: starters each year
use "$data/eventing_starters.dta", clear
gen band = 46000 if year >= 2023
gen covid = usa_starters if year == 2020
gen lab = string(round(usa_starters / 100) / 10, "%4.1f") + "k"
twoway (bar band year, barwidth(1) color("$TRACK"))                                          ///
       (bar usa_starters year if year != 2020, color("$GREEN") barwidth(0.7))               ///
       (bar covid year, color("$SAND") barwidth(0.7))                                        ///
       (scatter usa_starters year, msymbol(none) mlabel(lab) mlabpos(12) mlabcolor("$GREY") mlabsize(small)), ///
    ylabel(0 "0k" 10000 "10k" 20000 "20k" 30000 "30k" 40000 "40k", angle(0) glcolor("$GRID") labcolor("$GREY") noticks) ///
    yscale(range(0 46000) lcolor(none)) ytitle("Starters", color("$GREY") size(small))         ///
    xlabel(2013(1)2025, labcolor("$GREY") noticks nogrid) xscale(lcolor("$RULE"))           ///
    xtitle("Year", color("$GREY") size(small))                                              ///
    text(44500 2024 "new MERs", color("$INK") size(small))                                 ///
    text(12000 2020 "COVID", orientation(vertical) color("$INK") size(small))               ///
    title(`"{fontface "Lora":Did eventers stop competing?}"', size(vlarge) color("$INK") pos(11) justification(left)) ///
    subtitle("Starters at US national eventing competitions each year", size(medium) color("$GREY") pos(11) justification(left)) ///
    note("National eventing statistics published each year (starters at national competitions, calendar year). Eventing's new MERs started with the 2023 season.", size(vsmall) color("$GREY") pos(7)) ///
    caption(`"{fontface "Lora":Starters dropped in 2022, the year BEFORE the new MERs, and again in 2025.}"', size(medium) color("$TERRA") pos(7)) ///
    legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) xsize(12.8) ysize(7.2)
quietly graph export "$figs/extra_eventing_starters.png", replace width(1920)

* Chart 3: money from competitions and events, with the 2013 level grown with prices
use "$data/usea_990.dta", clear
gen band = 2.25 if fy >= 2023
gen lab = string(comp, "%4.2f") + "M"
replace lab = "" if !inlist(fy, 2013, 2019, 2022, 2024)
twoway (bar band fy, base(0.6) barwidth(1) color("$TRACK"))                                  ///
       (line comp_cpi fy, lcolor("$TERRA") lwidth(medthick) lpattern(shortdash))             ///
       (connected comp fy, lcolor("$GREEN") mcolor("$GREEN") lwidth(thick) msymbol(O)       ///
            mlabel(lab) mlabpos(6) mlabcolor("$INK") mlabsize(small)),                      ///
    ylabel(0.6(0.2)2.2, format(%3.1f) angle(0) glcolor("$GRID") labcolor("$GREY") noticks) ///
    yscale(range(0.6 2.25) lcolor(none))                                                     ///
    ytitle("Money from competitions and events (\$ millions)", color("$GREY") size(small))   ///
    xlabel(2013(1)2025, labcolor("$GREY") noticks nogrid) xscale(range(2012.5 2026.8) lcolor("$RULE")) ///
    xtitle("Fiscal year", color("$GREY") size(small))                                       ///
    text(2.17 2024 "new MERs", color("$INK") size(small))                                    ///
    text(1.98 2025.6 "if it had kept" "up with prices", color("$TERRA") size(small) placement(e)) ///
    text(0.80 2020 "COVID", color("$GREY") size(small))                                      ///
    text(1.84 2021 "rules postponed", color("$GREY") size(small))                            ///
    title(`"{fontface "Lora":What happened to the money from competitions?}"', size(vlarge) color("$INK") pos(11) justification(left)) ///
    subtitle("Money USEA takes in from competitions and events each year", size(medium) color("$GREY") pos(11) justification(left)) ///
    note("USEA's public tax filings (fiscal years end in November); inflation from CPI-U. Eventing's new MERs started with the 2023 season.", size(vsmall) color("$GREY") pos(7)) ///
    caption(`"{fontface "Lora":Competition money was sliding before the new MERs and went up after them.}"', size(medium) color("$TERRA") pos(7)) ///
    legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) xsize(12.8) ysize(7.2)
quietly graph export "$figs/extra_competition_money.png", replace width(1920)

* Chart 4: gain or loss each year, and savings
use "$data/usea_990.dta", clear
gen up   = net if net > 0
gen down = net if net < 0
gen band  = 0.95 if fy >= 2023
gen bandl = -0.7 if fy >= 2023
gen nk = cond(net > 0, "+", "-") + string(abs(net) * 1000, "%3.0f") + "k"
gen ylab = net + cond(net > 0, 0.03, -0.03)
twoway (bar band fy, barwidth(1) color("$TRACK")) (bar bandl fy, barwidth(1) color("$TRACK")) ///
       (bar up fy, color("$GREEN") barwidth(0.7)) (bar down fy, color("$TERRA") barwidth(0.7)) ///
       (scatter ylab fy if net > 0, msymbol(none) mlabel(nk) mlabpos(12) mlabcolor("$GREY") mlabsize(vsmall)) ///
       (scatter ylab fy if net < 0, msymbol(none) mlabel(nk) mlabpos(6) mlabcolor("$GREY") mlabsize(vsmall)), ///
    yline(0, lcolor("$GREY") lwidth(thin))                                                   ///
    ylabel(-0.6(0.2)0.8, format(%3.1f) angle(0) glcolor("$GRID") labcolor("$GREY") noticks) ///
    yscale(range(-0.7 0.95) lcolor(none)) ytitle("Gain (+) or loss (-), \$ millions", color("$GREY") size(small)) ///
    xlabel(2013(1)2025, labcolor("$GREY") labsize(small) noticks nogrid) xscale(lcolor("$RULE")) ///
    xtitle("Fiscal year", color("$GREY") size(small)) text(0.8 2024 "new MERs", color("$INK") size(small)) ///
    legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) name(g1, replace) nodraw
gen band2 = 2.6 if fy >= 2023
gen nalab = string(na, "%4.2f") + "M" if inlist(fy, 2013, 2022, 2025)
twoway (bar band2 fy, barwidth(1) color("$TRACK"))                                           ///
       (connected na fy, lcolor("$GREEN") mcolor("$GREEN") lwidth(thick) msymbol(O)         ///
            mlabel(nalab) mlabpos(12) mlabcolor("$INK") mlabsize(small)),                   ///
    ylabel(0(0.5)2.5, format(%3.1f) angle(0) glcolor("$GRID") labcolor("$GREY") noticks)   ///
    yscale(range(0 2.6) lcolor(none)) ytitle("Savings (net assets), \$ millions", color("$GREY") size(small)) ///
    xlabel(2013(3)2025, labcolor("$GREY") noticks nogrid) xscale(lcolor("$RULE"))           ///
    xtitle("Fiscal year", color("$GREY") size(small))                                       ///
    legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) name(g2, replace) nodraw
graph combine g1 g2, cols(2) imargin(small)                                                  ///
    title(`"{fontface "Lora":Does USEA make money?}"', size(vlarge) color("$INK") pos(11) justification(left) span) ///
    subtitle("Money in minus money out each year (left) and savings at year end (right)", size(medium) color("$GREY") pos(11) justification(left) span) ///
    note("USEA's public tax filings (fiscal years end in November). Eventing's new MERs started with the 2023 season.", size(vsmall) color("$GREY") pos(7) span) ///
    caption(`"{fontface "Lora":USEA has lost about 0.4-0.5 million dollars a year since 2022. Savings are down to about 2 months.}"', size(medium) color("$TERRA") pos(7) span) ///
    graphregion(color("$BG")) xsize(12.8) ysize(7.2)
quietly graph export "$figs/2_usea_money.png", replace width(1920)
graph drop _all

* Chart 2: starters, US vs the other countries, 2019 = 100
use "$data/eventing_countries.dta", clear
bysort country: egen s19 = max(cond(year == 2019, starters, .))
gen idx = 100 * starters / s19
preserve
    keep if country != "USA"
    collapse (sum) starters, by(year)
    quietly summarize starters if year == 2019
    gen oth = 100 * starters / r(mean)
    keep year oth
    tempfile oth
    quietly save `oth'
restore
merge m:1 year using `oth', nogenerate
sort country year
gen band = 132 if year >= 2023 & country == "USA"
twoway (bar band year, base(30) barwidth(1) color("$TRACK"))                                  ///
       (line idx year if country == "AUS", lcolor("157 151 127%50") lwidth(thin))             ///
       (line idx year if country == "FRA", lcolor("157 151 127%50") lwidth(thin))             ///
       (line idx year if country == "GBR", lcolor("157 151 127%50") lwidth(thin))             ///
       (line idx year if country == "GER", lcolor("157 151 127%50") lwidth(thin))             ///
       (connected oth year if country == "USA", lcolor("$SAND") mcolor("$SAND") lwidth(thick) msymbol(O)) ///
       (connected idx year if country == "USA", lcolor("$GREEN") mcolor("$GREEN") lwidth(thick) msymbol(O)), ///
    yline(100, lcolor("$GREY") lpattern(dot))                                                 ///
    ylabel(40(20)120, angle(0) glcolor("$GRID") labcolor("$GREY") noticks) yscale(range(30 132) lcolor(none)) ///
    ytitle("Starters (2019 = 100)", color("$GREY") size(small))                               ///
    xlabel(2013(1)2025, labcolor("$GREY") noticks nogrid) xscale(range(2012.5 2027.3) lcolor("$RULE")) ///
    xtitle("Year", color("$GREY") size(small))                                               ///
    text(128 2024 "US new MERs", color("$INK") size(small))                                 ///
    text(78 2025.3 "US", color("$GREEN") size(small) placement(e))                            ///
    text(73 2025.3 "other countries", color("$GREY") size(small) placement(e))                ///
    text(82 2016.5 "thin lines: each other country", color("$GREY") size(vsmall))             ///
    title(`"{fontface "Lora":Did the US fall behind other countries?}"', size(vlarge) color("$INK") pos(11) justification(left)) ///
    subtitle("Starters at national eventing competitions, 2019 = 100", size(medium) color("$GREY") pos(11) justification(left)) ///
    note("National eventing statistics published each year (calendar year)." "Other countries = Australia, France, Great Britain, Germany (no rule change). Eventing's new MERs started with the 2023 season.", size(vsmall) color("$GREY") pos(7)) ///
    caption(`"{fontface "Lora":Eventing shrank everywhere. By 2025, the US and others were both down 1/4.}"', size(medium) color("$TERRA") pos(7)) ///
    legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) xsize(12.8) ysize(7.2)
quietly graph export "$figs/1_eventing_vs_other_countries.png", replace width(1920)

* Chart 5: money in for three USEF sport groups, 2019 = 100
use "$data/usef_groups.dta", clear
sort org season
gen band = 155 if season >= 2023 & org == "USEA"
twoway (bar band season, base(55) barwidth(1) color("$TRACK"))                                ///
       (connected idx season if org == "USHJA", lcolor("157 151 127") mcolor("157 151 127") lwidth(medthick) msymbol(o)) ///
       (connected idx season if org == "USDF", lcolor("$SAND") mcolor("$SAND") lwidth(medthick) msymbol(o)) ///
       (connected idx season if org == "USEA", lcolor("$GREEN") mcolor("$GREEN") lwidth(thick) msymbol(O)), ///
    yline(100, lcolor("$GREY") lpattern(dot))                                                 ///
    ylabel(60(20)140, angle(0) glcolor("$GRID") labcolor("$GREY") noticks) yscale(range(55 155) lcolor(none)) ///
    ytitle("Money in (2019 = 100)", color("$GREY") size(small))                               ///
    xlabel(2013(1)2024, labcolor("$GREY") noticks nogrid) xscale(range(2012.5 2027.3) lcolor("$RULE")) ///
    xtitle("Season (year)", color("$GREY") size(small))                                      ///
    text(150 2023.5 "eventing new MERs", color("$INK") size(small))                           ///
    text(117 2024.3 "Hunter/jumper (USHJA)", color("$GREY") size(small) placement(e))         ///
    text(109 2024.3 "Dressage (USDF)", color("$GREY") size(small) placement(e))               ///
    text(88 2024.3 "Eventing (USEA)", color("$GREEN") size(small) placement(e))               ///
    title(`"{fontface "Lora":Did eventing's money fall behind?}"', size(vlarge) color("$INK") pos(11) justification(left)) ///
    subtitle("Money in each year for three USEF sport groups, 2019 = 100", size(medium) color("$GREY") pos(11) justification(left)) ///
    note("Public tax filings. USEA = eventing, USDF = dressage, USHJA = hunter/jumper (no new MER)." "USDF's fiscal year is shifted to line up with the show season. Eventing's new MERs started with the 2023 season.", size(vsmall) color("$GREY") pos(7)) ///
    caption(`"{fontface "Lora":USEA fell behind in 2022, the year BEFORE the new MERs, and the gap stayed about the same.}"', size(medium) color("$TERRA") pos(7)) ///
    legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) xsize(12.8) ysize(7.2)
quietly graph export "$figs/3_eventing_money_vs_other_groups.png", replace width(1920)

* Part 2 chart 1: horse falls per 1,000 starters, US vs the other countries' average
use "$data/eventing_countries.dta", clear
gen us = per1000 if country == "USA"
bysort year: egen oth = mean(cond(country != "USA", per1000, .))
keep if country == "USA"
sort year
quietly summarize us if year < 2023
gen pre = r(mean) if year < 2023
quietly summarize us if year >= 2023
gen post = r(mean) if year >= 2023
gen band = 4.6 if year >= 2023
twoway (bar band year, barwidth(1) color("$TRACK"))                                          ///
       (line pre year, lcolor("$GREEN") lpattern(dash) lwidth(medium))                       ///
       (line post year, lcolor("$GREEN") lpattern(dash) lwidth(medium))                      ///
       (connected oth year, lcolor("$SAND") mcolor("$SAND") lwidth(thick) msymbol(O))        ///
       (connected us year, lcolor("$GREEN") mcolor("$GREEN") lwidth(thick) msymbol(O)),      ///
    ylabel(0(1)4, angle(0) glcolor("$GRID") labcolor("$GREY") noticks) yscale(range(0 4.6) lcolor(none)) ///
    ytitle("Horse falls per 1,000 starters", color("$GREY") size(small))                      ///
    xlabel(2013(1)2025, labcolor("$GREY") noticks nogrid) xscale(range(2012.5 2027.3) lcolor("$RULE")) ///
    xtitle("Year", color("$GREY") size(small))                                               ///
    text(4.4 2024 "US new MERs", color("$INK") size(small))                                 ///
    text(1.3 2025.3 "US", color("$GREEN") size(small) placement(e))                           ///
    text(2.0 2025.3 "other countries", color("$GREY") size(small) placement(e))               ///
    text(0.6 2017.5 "dashed: US average before and after", color("$GREY") size(vsmall))       ///
    title(`"{fontface "Lora":Did eventing's MER make it safer?}"', size(vlarge) color("$INK") pos(11) justification(left)) ///
    subtitle("Horse falls per 1,000 starters at national eventing competitions", size(medium) color("$GREY") pos(11) justification(left)) ///
    note("National eventing statistics published each year (calendar year)." "Other countries (average) = Australia, France, Great Britain, Germany (no rule change). Eventing's new MERs started with the 2023 season.", size(vsmall) color("$GREY") pos(7)) ///
    caption(`"{fontface "Lora":US horse falls stayed at about 1.5 per 1,000 starters. Others came down toward it.}"', size(medium) color("$TERRA") pos(7)) ///
    legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) xsize(12.8) ysize(7.2)
quietly graph export "$figs/part2_1_horse_falls.png", replace width(1920)

* Part 1 chart 1b: starters by level, 2022 = 100
use "$data/eventing_levels_year.dta", clear
gen band = 185 if year >= 2023
gen base = 100
twoway (bar band year, barwidth(1) color("$TRACK"))                                          ///
       (line base year, lcolor("$GREY") lpattern(dot) lwidth(thin))                          ///
       (connected ix_mod year, lcolor("152 145 120") mcolor("152 145 120") lwidth(medthick) msymbol(o)) ///
       (connected ix_low year, lcolor("$SAND") mcolor("$SAND") lwidth(medthick) msymbol(o))  ///
       (connected ix_up year, lcolor("$GREEN") mcolor("$GREEN") lwidth(thick) msymbol(O)),   ///
    ylabel(0(25)175, angle(0) glcolor("$GRID") labcolor("$GREY") noticks) yscale(range(0 185) lcolor(none)) ///
    ytitle("Starters (2022 = 100)", color("$GREY") size(small))                               ///
    xlabel(2013(1)2026, labcolor("$GREY") noticks nogrid) xscale(range(2012.5 2029.5) lcolor("$RULE")) ///
    xtitle("Year", color("$GREY") size(small))                                               ///
    text(180 2024.5 "new MERs", color("$INK") size(small))                                  ///
    text(145 2026.3 "Modified 145", color("152 145 120") size(small) placement(e))           ///
    text(82 2026.3 "BN-Training 80", color("160 138 74") size(small) placement(e)) ///
    text(67 2026.3 "Preliminary and up 69", color("$GREEN") size(small) placement(e))        ///
    title(`"{fontface "Lora":Where did the upper-level riders go?}"', size(vlarge) color("$INK") pos(11) justification(left)) ///
    subtitle("Starters by level, 2022 = 100 (the year before the new MERs)", size(medium) color("$GREY") pos(11) justification(left)) ///
    note("USEA results pages, national horse trials, 2013-2026 (FEI divisions left out)." "Eventing's new MERs (Preliminary and up) started with the 2023 season.", size(vsmall) color("$GREY") pos(7)) ///
    caption(`"{fontface "Lora":After the MER, Preliminary and up shrank faster than the lower levels, and Modified grew.}"', size(medium) color("$TERRA") pos(7)) ///
    legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) xsize(12.8) ysize(7.2)
quietly graph export "$figs/1b_starters_by_level.png", replace width(1920)

* Part 2 chart 2: rider falls on cross-country per 1,000 starters, by level
use "$data/eventing_divisions.dta", clear
keep if inlist(grp, "low", "up")
gen post = year >= 2023
preserve
keep if year != 2020
collapse (sum) rf_xc n_listed, by(grp post)
gen r = 1000 * rf_xc / n_listed
keep grp post r
reshape wide r, i(grp) j(post)
tempfile prepost
quietly save `prepost'
restore
collapse (sum) rf_xc n_listed, by(year grp)
gen r = 1000 * rf_xc / n_listed
merge m:1 grp using `prepost', nogenerate
gen line_pre  = r0 if year < 2023
gen line_post = r1 if year >= 2023
keep year grp r line_pre line_post r0 r1
reshape wide r line_pre line_post r0 r1, i(year) j(grp) string
local lo = string(r0low[1], "%2.0f") + " -> " + string(r1low[1], "%2.0f")
local hi = string(r0up[1], "%2.0f") + " -> " + string(r1up[1], "%2.0f")
gen band = 40 if year >= 2023
twoway (bar band year, barwidth(1) color("$TRACK"))                                          ///
       (line line_prelow line_postlow year, lcolor("$SAND" "$SAND") lpattern(dash dash) lwidth(thin thin)) ///
       (line line_preup line_postup year, lcolor("$GREEN" "$GREEN") lpattern(dash dash) lwidth(thin thin)) ///
       (connected rlow year, lcolor("$SAND") mcolor("$SAND") lwidth(medthick) msymbol(o))    ///
       (connected rup year, lcolor("$GREEN") mcolor("$GREEN") lwidth(thick) msymbol(O)),     ///
    ylabel(0(5)40, angle(0) glcolor("$GRID") labcolor("$GREY") noticks) yscale(range(0 40) lcolor(none)) ///
    ytitle("Rider falls per 1,000 starters", color("$GREY") size(small))                      ///
    xlabel(2013(1)2026, labcolor("$GREY") noticks nogrid) xscale(range(2012.5 2029.5) lcolor("$RULE")) ///
    xtitle("Year", color("$GREY") size(small))                                               ///
    text(37 2024.5 "new MERs", color("$INK") size(small))                                   ///
    text(31 2026.7 "Preliminary and up" "`hi' per 1,000", color("$GREEN") size(small) placement(e) justification(left)) ///
    text(14 2026.7 "Beginner Novice-Training" "`lo' per 1,000", color("160 138 74") size(small) placement(e) justification(left)) ///
    title(`"{fontface "Lora":Did eventing's MER make it safer?}"', size(vlarge) color("$INK") pos(11) justification(left)) ///
    subtitle("Rider falls on cross-country per 1,000 starters", size(medium) color("$GREY") pos(11) justification(left)) ///
    note("USEA results pages, national horse trials, 2013-2026 (FEI divisions left out)." "Eventing's new MERs (Preliminary and up) started with the 2023 season. Dashed: average before and after (2020 left out).", size(vsmall) color("$GREY") pos(7)) ///
    caption(`"{fontface "Lora":After the MER, the gap shrank, mostly because rider falls went up at the lower levels.}"', size(medium) color("$TERRA") pos(7)) ///
    legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) xsize(12.8) ysize(7.2)
quietly graph export "$figs/part2_2_rider_falls_by_level.png", replace width(1920)
graph drop _all

/******************************************************************************
  E7  EVENT STUDIES, LIKE THE FREESTYLE POSTS: what happened on top, the event
  study below. Year dummies with 2022 (the year before the new MERs) omitted,
  95% ranges. Every year shown, 2020 included.
  Part 4: p4_1 (US vs other countries, starters), p4_2 (move-ups: Training ->
  Prelim vs Novice -> Training), p4_2b (Prelim and up vs BN-Training starters
  at the same horse trial, extra), p4_3 (USEA vs USDF/USHJA money in).
  Part 5: p5_1 (US vs other countries, horse falls), p5_2 (rider falls by level).
******************************************************************************/
* escoef: after a regression with year terms that leave out 2022, save year b lo hi
* (2022 = 0). Stops with an error if any other year was dropped.
capture program drop escoef
program define escoef
    args term file y0 y1
    tempname h
    postfile `h' year b lo hi using "`file'", replace
    forvalues y = `y0'/`y1' {
        if `y' == 2022 post `h' (`y') (0) (0) (0)
        else {
            capture quietly lincom _b[`y'`term']
            if _rc | missing(r(se)) | r(se) <= 0 {
                display as error "escoef: year `y' was dropped or has no standard error;"
                display as error "  the comparison year must be 2022 only. Check the regression."
                exit 459
            }
            post `h' (`y') (r(estimate)) (r(lb)) (r(ub))
        }
    }
    postclose `h'
end
* esbot: event-study panel (dots + 95% ranges), name bot
capture program drop esbot
program define esbot
    args ymin ymax ystep heading xmin xmax
    * widen the y range (in whole steps) so every 95% range is shown in full
    quietly summarize lo
    while r(min) < `ymin' {
        local ymin = `ymin' - `ystep'
    }
    quietly summarize hi
    while r(max) > `ymax' {
        local ymax = `ymax' + `ystep'
    }
    gen band = `ymax' if year >= 2023
    gen bandlo = `ymin' if year >= 2023
    twoway (rbar bandlo band year, barwidth(1) color("$TRACK") lwidth(none))                   ///
           (rspike lo hi year if year < 2022, lcolor("$SAND") lwidth(thick))                  ///
           (rspike lo hi year if year > 2022, lcolor("$GREEN") lwidth(thick))                 ///
           (scatter b year if year < 2022, mcolor("$SAND") msymbol(O) msize(large))           ///
           (scatter b year if year > 2022, mcolor("$GREEN") msymbol(O) msize(large))          ///
           (scatter b year if year == 2022, mcolor("$GREY") msymbol(O) msize(large)),         ///
        yline(0, lcolor("$GREY")) ylabel(`ymin'(`ystep')`ymax', angle(0) glcolor("$GRID") labcolor("$GREY") noticks) ///
        yscale(range(`ymin' `ymax') lcolor(none)) ytitle("Gap vs. 2022", color("$GREY") size(small)) ///
        xlabel(`xmin'(1)`xmax', labcolor("$GREY") noticks nogrid) xscale(range(`=`xmin' - 0.6' `=`xmax' + 0.6') lcolor("$RULE")) ///
        xtitle("Year", color("$GREY") size(small))                                             ///
        text(`=`ymin' + 0.08 * (`ymax' - `ymin')' 2022 "comparison year", color("$GREY") size(vsmall)) ///
        title("`heading'", size(medsmall) color("$INK") pos(11) justification(left))            ///
        legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) name(bot, replace)
end
* page: top panel (name top) over bottom panel (name bot)
capture program drop espage
program define espage
    args png title subtitle caption note1 note2 note3
    graph combine top bot, cols(1)                                                              ///
        title(`"{fontface "Lora":`title'}"', size(3.9) color("$INK") pos(11) justification(left)) ///
        subtitle("`subtitle'", size(2.5) color("$GREY") pos(11) justification(left))        ///
        note("`note1'" "`note2'" "`note3'" "Lines = 95% ranges; a line that crosses zero = no clear change that year. Eventing's new MERs (Preliminary and up) started with the 2023 season (shaded).", size(1.4) color("$GREY") pos(7)) ///
        caption(`"{fontface "Lora":`caption'}"', size(2.5) color("$TERRA") pos(7))          ///
        graphregion(color("$BG")) xsize(12.8) ysize(11)
    quietly graph export "$figs/`png'", replace width(1920)
    graph drop _all
end

local HOW "How to read the bottom panel: each dot = the gap between"

* ---- E7.1 US vs the other countries: starters (log x 100) and horse falls per 1,000
*   country + year effects, US x year (2022 omitted)
import delimited using "$raw/xwalks/xwalk_eventing_countries.csv", clear varnames(1)
gen ls = 100 * ln(starters)
gen hf = 10 * horse_fall_pct
gen byte us = country == "USA"
encode country, gen(cid)
regress ls i.cid i.year i(2013/2021 2023/2025).year#c.us   // 2022 left out by hand (ib2022 is ignored with c.us)
escoef .year#c.us "$data/es_starters_countries.dta" 2013 2025
* Expect (log points): 2013 +3.6, 2014-2019 -14 to -5, 2020 +34.6, 2021 +32.4;
*   2023 -8.2, 2024 -5.2, 2025 -14.8 (ranges about +/-45: five countries, one number a year).
regress hf i.cid i.year i(2013/2021 2023/2025).year#c.us
escoef .year#c.us "$data/es_horsefalls_countries.dta" 2013 2025
* Expect (per 1,000): 2023 +0.8, 2024 +0.4, 2025 +0.4 (ranges about +/-1.8).
* top panels: US and the other four (starters 2019 = 100; horse falls, simple average)
collapse (sum) starters (mean) hf, by(year us)
bysort us: egen s19 = max(cond(year == 2019, starters, .))
gen idx = 100 * starters / s19
keep year us idx hf
reshape wide idx hf, i(year) j(us)
quietly save "$data/es_countries_top.dta", replace
gen band = 130 if year >= 2023
gen bandlo = 40 if year >= 2023
twoway (rbar bandlo band year, barwidth(1) color("$TRACK") lwidth(none))                       ///
       (connected idx0 year, lcolor("$GREY") mcolor("$GREY") lwidth(medthick) msymbol(o))     ///
       (connected idx1 year, lcolor("$GREEN") mcolor("$GREEN") lwidth(thick) msymbol(O)),     ///
    ylabel(40(20)120, angle(0) glcolor("$GRID") labcolor("$GREY") noticks) yscale(range(40 130) lcolor(none)) ///
    ytitle("Starters (2019 = 100)", color("$GREY") size(small)) xlabel(2013(1)2025, labcolor("$GREY") noticks nogrid) ///
    xscale(range(2012.4 2027.5) lcolor("$RULE")) xtitle("")                                    ///
    text(`=idx1[_N] - 8' 2025.4 "US", color("$GREEN") size(small) placement(e))               ///
    text(`=idx0[_N] + 8' 2025.4 "Other 4 countries", color("$GREY") size(small) placement(e)) ///
    title("What happened: starters, 2019 = 100", size(medsmall) color("$INK") pos(11) justification(left)) ///
    legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) name(top, replace)
use "$data/es_starters_countries.dta", clear
esbot -65 85 25 "Event study: US vs. other countries, gap vs. 2022 (%)" 2013 2025
espage p4_1_starters_vs_countries.png "Did eventers stop competing?" ///
    "US eventing starters vs. the four other big eventing countries (no new MER)" ///
    "Eventing shrank everywhere. After the MER, the US was no different from the others." ///
    "National eventing statistics, 2013-2025. Other countries: Australia, France, Great Britain, Germany. Country and year adjusted." ///
    "`HOW' US starters and the other countries (log points, read as %) that year," ///
    "minus the same gap in 2022 (the year before the new MERs). With only five countries and one number per year, the ranges are wide."
use "$data/es_countries_top.dta", clear
gen band = 4 if year >= 2023
gen bandlo = 0 if year >= 2023
twoway (rbar bandlo band year, barwidth(1) color("$TRACK") lwidth(none))                       ///
       (connected hf0 year, lcolor("$GREY") mcolor("$GREY") lwidth(medthick) msymbol(o))      ///
       (connected hf1 year, lcolor("$GREEN") mcolor("$GREEN") lwidth(thick) msymbol(O)),      ///
    ylabel(0(0.5)4, angle(0) glcolor("$GRID") labcolor("$GREY") noticks format(%3.1f)) yscale(range(0 4) lcolor(none)) ///
    ytitle("Horse falls per 1,000", color("$GREY") size(small)) xlabel(2013(1)2025, labcolor("$GREY") noticks nogrid) ///
    xscale(range(2012.4 2027.5) lcolor("$RULE")) xtitle("")                                    ///
    text(`=hf1[_N] - 0.2' 2025.4 "US", color("$GREEN") size(small) placement(e))              ///
    text(`=hf0[_N] + 0.2' 2025.4 "Other 4 countries", color("$GREY") size(small) placement(e)) ///
    title("What happened: horse falls per 1,000 starters", size(medsmall) color("$INK") pos(11) justification(left)) ///
    legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) name(top, replace)
use "$data/es_horsefalls_countries.dta", clear
esbot -3 3 1 "Event study: US vs. other countries, gap vs. 2022 (per 1,000 starters)" 2013 2025
espage p5_1_horse_falls_vs_countries.png "Did horse falls go down?" ///
    "US horse falls vs. the four other big eventing countries (no new MER)" ///
    "US horse falls stayed about where they were. Compared with other countries, no drop after the MER." ///
    "National eventing statistics, 2013-2025. Other countries: Australia, France, Great Britain, Germany (simple average). Country and year adjusted." ///
    "`HOW' the US horse-fall rate and the other countries' (per 1,000 starters) that year," ///
    "minus the same gap in 2022 (the year before the new MERs). With only five countries and one number per year, the ranges are wide."

* ---- E7.2 Move-ups: Training -> Preliminary (new MER) vs Novice -> Training (no MER)
*   One row per rider and year (2014-2026), riders who competed that year and the year before.
*   Treated: highest level before that year = Training or Modified; moved up = a
*   start at Preliminary or higher that year. Comparison: highest level before =
*   Novice; moved up = a start at Training or higher. LPM x 100, year effects,
*   clustered by rider. Levels: Starter 0, BN 1, Novice 2, Training 3,
*   Modified 4, Preliminary 5, Intermediate and FEI 6, Advanced 7.
import delimited using "$raw/xwalks/xwalk_eventing_riders.csv", clear varnames(1)
gen r = .
local k 0
foreach L in Starter BN Novice Training Modified Preliminary Intermediate Advanced {
    replace r = `k' if level == "`L'"
    local ++k
}
replace r = 6 if substr(level, 1, 3) == "FEI"
drop if missing(r)
collapse (max) r, by(rider_id year)
fillin rider_id year
sort rider_id year
by rider_id: gen double prev = r[_n - 1] if _n == 1
by rider_id: replace prev = max(prev[_n - 1], r[_n - 1]) if _n > 1
by rider_id: gen byte act_prev = !missing(r[_n - 1])
keep if inrange(year, 2014, 2026) & !missing(r) & act_prev     // competed this year and last year
gen byte T = inlist(prev, 3, 4)
keep if T | prev == 2
gen up = 100 * cond(T, r >= 5, r >= 3)
save "$data/e7_moveup_rows.dta", replace
tabstat up, by(year) stat(mean)
table year T, contents(mean up n up) format(%5.1f)
* Expect (moved up, per 100): Training -> Prelim 25.3 (2014), 17.2 (2019), 13.7 (2022),
*   9.9 (2023), 8.3 (2026); Novice -> Training 32.9, 29.2, 26.3, 27.2, 23.2. 32,702 rider-years.
* T is in the model, so Stata leaves out the base year of year#c.T: ib2022 makes that 2022
regress up T i.year ib2022.year#c.T, vce(cluster rider_id)
escoef .year#c.T "$data/es_moveups.dta" 2014 2026
* Expect: 2014 +4.9, 2015 +3.2, 2016-2021 between -0.2 and +1.1; 2023 -4.7 (range -9.2 to -0.3),
*   2024 -0.9, 2025 +0.3, 2026 -2.4.
collapse (mean) up, by(year T)
reshape wide up, i(year) j(T)
gen band = 40 if year >= 2023
gen bandlo = 0 if year >= 2023
twoway (rbar bandlo band year, barwidth(1) color("$TRACK") lwidth(none))                       ///
       (connected up0 year, lcolor("$SAND") mcolor("$SAND") lwidth(medthick) msymbol(o))      ///
       (connected up1 year, lcolor("$GREEN") mcolor("$GREEN") lwidth(thick) msymbol(O)),      ///
    ylabel(0(5)40, angle(0) glcolor("$GRID") labcolor("$GREY") noticks) yscale(range(0 40) lcolor(none)) ///
    ytitle("Moved up, per 100 riders", color("$GREY") size(small)) xlabel(2014(1)2026, labcolor("$GREY") noticks nogrid) ///
    xscale(range(2013.4 2028.5) lcolor("$RULE")) xtitle("")                                    ///
    text(`=up0[_N]' 2026.4 "Novice -> Training", color("160 138 74") size(small) placement(e)) ///
    text(`=up1[_N]' 2026.4 "Training -> Prelim", color("$GREEN") size(small) placement(e))   ///
    title("What happened: riders who moved up that year, per 100", size(medsmall) color("$INK") pos(11) justification(left)) ///
    legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) name(top, replace)
use "$data/es_moveups.dta", clear
esbot -12 12 4 "Event study: Training -> Prelim vs. Novice -> Training, gap vs. 2022 (per 100 riders)" 2014 2026
espage p4_2_move_ups.png "Did fewer riders move up?" ///
    "Training riders moving up to Preliminary (new MER) vs. Novice riders moving up to Training (no MER)" ///
    "Moving up to Preliminary dropped in 2023, the MER's first year, then mostly came back." ///
    `"USEA results pages, national horse trials, 2014-2026. A rider moves up if their first start at the next level comes that year. Riders who competed that year and the year before."' ///
    "`HOW' Training->Preliminary and Novice->Training move-up rates (per 100 riders) that year," ///
    "minus the same gap in 2022 (the year before the new MERs). Year adjusted; ranges allow for riders who show up many years."

* ---- E7.3 Starters: Preliminary and up vs BN-Training at the same horse trial (extra chart)
*   log ratio of the two groups' starters at each horse trial x 100, year dummies, robust SE
use "$data/eventing_divisions.dta", clear
keep if inlist(grp, "low", "up")
collapse (sum) starters, by(eid year grp)
reshape wide starters, i(eid year) j(grp) string
gen byte has_up = startersup > 0 & !missing(startersup)
tabstat has_up if starterslow > 0 & !missing(starterslow), by(year) format(%4.2f)
* Expect: share of horse trials running Preliminary-and-up divisions 0.86 (2022) -> 0.77 (2026).
keep if has_up & starterslow > 0 & !missing(starterslow)
gen lr = 100 * ln(startersup / starterslow)
regress lr ib2022.year, vce(robust)
escoef .year "$data/es_starters_levels.dta" 2013 2026
* Expect: 2,636 horse trials; 2013-2020 between +19.6 and +27.0; 2021 +4.6;
*   2023 -4.4, 2024 +4.1, 2025 +7.8, 2026 -3.9 (all ranges cross 0).
use "$data/eventing_divisions.dta", clear
collapse (sum) starters, by(year grp)
reshape wide starters, i(year) j(grp) string
assert year[_N - 4] == 2022
foreach g in low mod up {
    gen i_`g' = 100 * starters`g' / starters`g'[_N - 4]      // 2022 = 100
}
replace i_mod = . if year < 2018
gen band = 190 if year >= 2023
gen bandlo = 0 if year >= 2023
twoway (rbar bandlo band year, barwidth(1) color("$TRACK") lwidth(none))                       ///
       (connected i_low year, lcolor("$SAND") mcolor("$SAND") lwidth(medthick) msymbol(o))    ///
       (connected i_mod year, lcolor("157 151 127") mcolor("157 151 127") lwidth(medthick) msymbol(o)) ///
       (connected i_up year, lcolor("$GREEN") mcolor("$GREEN") lwidth(thick) msymbol(O)),     ///
    ylabel(0(25)175, angle(0) glcolor("$GRID") labcolor("$GREY") noticks) yscale(range(0 190) lcolor(none)) ///
    ytitle("Starters (2022 = 100)", color("$GREY") size(small)) xlabel(2013(1)2026, labcolor("$GREY") noticks nogrid) ///
    xscale(range(2012.4 2028.5) lcolor("$RULE")) xtitle("")                                    ///
    text(85 2026.4 "BN-Training", color("160 138 74") size(small) placement(e))               ///
    text(145 2026.4 "Modified", color("157 151 127") size(small) placement(e))                ///
    text(65 2026.4 "Prelim and up", color("$GREEN") size(small) placement(e))                 ///
    title("What happened: starters by level, 2022 = 100", size(medsmall) color("$INK") pos(11) justification(left)) ///
    legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) name(top, replace)
use "$data/es_starters_levels.dta", clear
esbot -30 50 10 "Event study: Prelim and up vs. BN-Training at the same horse trial, gap vs. 2022 (%)" 2013 2026
espage p4_2b_starters_by_level.png "Did it hit the upper levels?" ///
    "Preliminary and up vs. Beginner Novice-Training (no new MER), plus Modified" ///
    "Upper levels fell behind in 2021, two years before the MER started, and stayed there." ///
    "USEA results pages, national horse trials, 2013-2026 (FEI divisions left out). Horse trials with both level groups. Robust ranges." ///
    "`HOW' Preliminary-and-up and BN-Training starters at the same horse trial (log points, read as %) that year," ///
    "minus the same gap in 2022 (the year before the new MERs)."

* ---- E7.4 Cross-country rider falls: Preliminary and up vs BN-Training
*   LPM per starter x 1,000, year effects, up x year (2022 omitted), clustered by horse trial
use "$data/eventing_divisions.dta", clear
keep if inlist(grp, "low", "up")
gen up = grp == "up"
collapse (sum) rf_xc n_listed, by(eid year up)
gen w1 = rf_xc
gen w0 = n_listed - rf_xc
gen id = _n
reshape long w, i(id) j(fall)
drop if w == 0
replace fall = 1000 * fall
* up is in the model, so Stata leaves out the base year of year#c.up: ib2022 makes that 2022
regress fall up i.year ib2022.year#c.up [fw = w], vce(cluster eid)
escoef .year#c.up "$data/es_falls_levels.dta" 2013 2026
* Expect: 2013-2018 between -1.8 and +1.6, 2019 +5.8, 2020 +1.2, 2021 -3.5;
*   2023 -3.4, 2024 -7.4 (range -13.9 to -0.9), 2025 -3.9, 2026 -4.8.
use "$data/eventing_divisions.dta", clear
keep if inlist(grp, "low", "up")
collapse (sum) rf_xc n_listed, by(year grp)
gen r = 1000 * rf_xc / n_listed
keep year grp r
reshape wide r, i(year) j(grp) string
gen band = 40 if year >= 2023
gen bandlo = 0 if year >= 2023
twoway (rbar bandlo band year, barwidth(1) color("$TRACK") lwidth(none))                       ///
       (connected rlow year, lcolor("$SAND") mcolor("$SAND") lwidth(medthick) msymbol(o))     ///
       (connected rup year, lcolor("$GREEN") mcolor("$GREEN") lwidth(thick) msymbol(O)),      ///
    ylabel(0(5)40, angle(0) glcolor("$GRID") labcolor("$GREY") noticks) yscale(range(0 40) lcolor(none)) ///
    ytitle("Rider falls per 1,000", color("$GREY") size(small)) xlabel(2013(1)2026, labcolor("$GREY") noticks nogrid) ///
    xscale(range(2012.4 2028.5) lcolor("$RULE")) xtitle("")                                    ///
    text(`=rup[_N] + 1.5' 2026.4 "Prelim and up", color("$GREEN") size(small) placement(e))   ///
    text(`=rlow[_N] - 1.5' 2026.4 "BN-Training", color("160 138 74") size(small) placement(e)) ///
    title("What happened: rider falls per 1,000 starters", size(medsmall) color("$INK") pos(11) justification(left)) ///
    legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) name(top, replace)
use "$data/es_falls_levels.dta", clear
esbot -15 15 5 "Event study: Prelim and up vs. BN-Training, gap vs. 2022 (per 1,000 starters)" 2013 2026
espage p5_2_rider_falls_by_level.png "Did rider falls go down where the MER applies?" ///
    "Cross-country rider falls, Preliminary and up vs. Beginner Novice-Training (no new MER)" ///
    "After the MER, Prelim and up fell a bit less than before compared with the lower levels; only 2024 is clear." ///
    "USEA results pages, national horse trials, 2013-2026 (FEI divisions left out). Year adjusted; ranges allow for horse trials." ///
    "`HOW' the Preliminary-and-up and BN-Training fall rates (per 1,000 starters) that year," ///
    "minus the same gap in 2022 (the year before the new MERs)."

* ---- E7.5 USEA vs USDF and USHJA: money in (log x 100), seasons 2013-2024
*   group + season effects, USEA x season (2022 omitted)
use "$data/usef_groups.dta", clear
keep org season revenue lrev oid
rename season year
gen lr100 = 100 * lrev
gen byte usea = org == "USEA"
regress lr100 i.oid i.year i(2013/2021 2023/2024).year#c.usea
escoef .year#c.usea "$data/es_money.dta" 2013 2024
* Expect: 2013 +40.8, 2014 +42.8, 2015 +39.1, 2016 +27.5, 2017 +0.8, 2018 +22.1,
*   2019 +25.2, 2020 +14.3, 2021 +13.6; 2023 -8.6, 2024 +2.4 (ranges about +/-58).
bysort org: egen r19 = max(cond(year == 2019, revenue, .))
gen idx = 100 * revenue / r19
gen o = cond(org == "USEA", 1, cond(org == "USDF", 2, 3))
keep year o idx
reshape wide idx, i(year) j(o)
gen band = 160 if year >= 2023
gen bandlo = 50 if year >= 2023
twoway (rbar bandlo band year, barwidth(1) color("$TRACK") lwidth(none))                       ///
       (connected idx2 year, lcolor("$GREY") mcolor("$GREY") lwidth(medthick) msymbol(o))     ///
       (connected idx3 year, lcolor("157 151 127") mcolor("157 151 127") lwidth(medthick) msymbol(o)) ///
       (connected idx1 year, lcolor("$GREEN") mcolor("$GREEN") lwidth(thick) msymbol(O)),     ///
    ylabel(60(20)160, angle(0) glcolor("$GRID") labcolor("$GREY") noticks) yscale(range(50 160) lcolor(none)) ///
    ytitle("Money in (2019 = 100)", color("$GREY") size(small)) xlabel(2013(1)2024, labcolor("$GREY") noticks nogrid) ///
    xscale(range(2012.4 2026.5) lcolor("$RULE")) xtitle("")                                    ///
    text(`=idx1[_N]' 2024.4 "USEA", color("$GREEN") size(small) placement(e))                 ///
    text(`=idx2[_N] - 4' 2024.4 "USDF", color("$GREY") size(small) placement(e))              ///
    text(`=idx3[_N] + 4' 2024.4 "USHJA", color("157 151 127") size(small) placement(e))       ///
    title("What happened: money in, 2019 = 100", size(medsmall) color("$INK") pos(11) justification(left)) ///
    legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) name(top, replace)
use "$data/es_money.dta", clear
esbot -70 110 30 "Event study: USEA vs. USDF and USHJA, gap vs. 2022 (%)" 2013 2024
espage p4_3_money_vs_groups.png "Did eventing fall behind the other USEF groups?" ///
    "Money in: USEA (eventing) vs. USDF (dressage) and USHJA (hunter/jumper), no new MER" ///
    "USEA was falling behind long before the MER. After it, nothing new." ///
    "Public tax filings, by season (USDF fiscal year shifted to match), 2013-2024. Group and year adjusted." ///
    "`HOW' USEA's money in and the other two groups (log points, read as %) that year," ///
    "minus the same gap in 2022 (the year before the new MERs). With only three groups and one number per year, the ranges are very wide."

/******************************************************************************
  E8  POWER: one pooled before/after estimate per comparison (after = 2023 on)
  and the smallest effect it could reliably detect (80% power, 5% test:
  2.8 x the standard error).
******************************************************************************/
capture program drop mde
program define mde
    args name base
    display as result "`name': DD " %6.2f _b[TP] " (se " %5.2f _se[TP] "); smallest detectable " ///
        %5.2f 2.8 * _se[TP] " = " %3.0f 100 * 2.8 * _se[TP] / `base' "% of " `base'
end
* move-ups (rebuilt as in E7.2)
import delimited using "$raw/xwalks/xwalk_eventing_riders.csv", clear varnames(1)
gen r = .
local k 0
foreach L in Starter BN Novice Training Modified Preliminary Intermediate Advanced {
    replace r = `k' if level == "`L'"
    local ++k
}
replace r = 6 if substr(level, 1, 3) == "FEI"
drop if missing(r)
collapse (max) r, by(rider_id year)
fillin rider_id year
sort rider_id year
by rider_id: gen double prev = r[_n - 1] if _n == 1
by rider_id: replace prev = max(prev[_n - 1], r[_n - 1]) if _n > 1
by rider_id: gen byte act_prev = !missing(r[_n - 1])
keep if inrange(year, 2014, 2026) & !missing(r) & act_prev
gen byte T = inlist(prev, 3, 4)
keep if T | prev == 2
gen up = 100 * cond(T, r >= 5, r >= 3)
gen byte TP = T * (year >= 2023)
regress up T i.year TP, vce(cluster rider_id)
mde "Move-ups, before = 2014-2022" 13.7
regress up T i.year TP if year >= 2019, vce(cluster rider_id)
mde "Move-ups, before = 2019-2022" 13.7
* Expect: -3.35 (se 0.95), detectable 2.7 = 19%; from 2019: -2.05 (se 1.12), 3.1 = 23%.
* rider falls by level
use "$data/eventing_divisions.dta", clear
keep if inlist(grp, "low", "up")
gen up = grp == "up"
collapse (sum) rf_xc n_listed, by(eid year up)
gen w1 = rf_xc
gen w0 = n_listed - rf_xc
gen id = _n
reshape long w, i(id) j(fall)
drop if w == 0
replace fall = 1000 * fall
gen byte TP = up * (year >= 2023)
regress fall up i.year TP [fw = w], vce(cluster eid)
mde "Rider falls, Prelim+ vs BN-Training" 25
* Expect: -5.31 (se 1.39), detectable 3.9 = 16%.
* countries
import delimited using "$raw/xwalks/xwalk_eventing_countries.csv", clear varnames(1)
gen ls = 100 * ln(starters)
gen hf = 10 * horse_fall_pct
encode country, gen(cid)
gen byte TP = (country == "USA") * (year >= 2023)
regress ls i.cid i.year TP
mde "Starters, US vs other countries (log points)" 100
regress hf i.cid i.year TP
mde "Horse falls, US vs other countries" 1.5
* Expect: starters -9.5 (se 10.6), detectable 30%; horse falls +0.51 (se 0.38), detectable 1.07 = 72%.
* money
use "$data/usef_groups.dta", clear
gen lr100 = 100 * lrev
gen byte TP = (org == "USEA") * (season >= 2023)
regress lr100 i.oid i.season TP
mde "Money in, USEA vs USDF and USHJA (log points)" 100
* Expect: -25.7 (se 11.4), detectable 32%. This pooled number also picks up
*   USEA's long slide before the MER; the year-by-year chart (E7.5) shows no new break.

/******************************************************************************
  E9  POISSON CHECK (falls are small counts): falls counted, starters as exposure.
      Effects shown as % change = 100*(exp(b)-1). The linear versions are E7.1/E7.4/E8.
******************************************************************************/
* rider falls: Preliminary and up vs BN-Training, year effects, clustered by horse trial
use "$data/eventing_divisions.dta", clear
keep if inlist(grp, "low", "up")
gen byte up = grp == "up"
collapse (sum) rf_xc n_listed, by(eid year up)
drop if n_listed == 0
gen byte TP = up * (year >= 2023)
poisson rf_xc up i.year TP, exposure(n_listed) vce(cluster eid)
lincom TP, eform
* Expect: IRR 0.79 (0.71 to 0.89) = about 21% fewer.
* same horse trial, same year (Poisson with trial-by-year effects = binomial share of falls at the upper levels)
drop TP   // varies by up within trial-year; reshape needs it gone
reshape wide rf_xc n_listed, i(eid year) j(up)
keep if n_listed0 > 0 & n_listed1 > 0 & rf_xc0 + rf_xc1 > 0
gen tot = rf_xc0 + rf_xc1
gen lratio = ln(n_listed1 / n_listed0)
gen byte post = year >= 2023
glm rf_xc1 post, family(binomial tot) link(logit) offset(lratio) vce(cluster eid)
lincom post, eform
* Expect: 0.77 (0.68 to 0.87) = about 23% fewer; 2,322 trial-years.
* horse falls: US vs the other countries (counts from the published %)
import delimited using "$raw/xwalks/xwalk_eventing_countries.csv", clear varnames(1)
gen hfn = round(horse_fall_pct / 100 * starters)
encode country, gen(cid)
gen byte TP = (country == "USA") * (year >= 2023)
poisson hfn i.cid i.year TP, exposure(starters) vce(robust)
lincom TP, eform
* Expect: IRR 1.21 (0.98 to 1.48), no clear difference.

/******************************************************************************
  E10  Riders, not just starters (Part 4, section 1) + who offers Modified
       (Part 4, section 2). National divisions only (no FEI, Starter, Other).
******************************************************************************/
import delimited using "$raw/xwalks/xwalk_eventing_riders.csv", clear varnames(1)
keep if year >= 2013 & inlist(level, "BN", "Novice", "Training", "Modified", "Preliminary", "Intermediate", "Advanced")
* unique riders and starts per rider
preserve
bysort year rider_id: gen byte first = _n == 1
collapse (count) starts = eid (sum) riders = first, by(year)
gen per_rider = starts / riders
list year starts riders per_rider, noobs sep(0)
* Expect: riders 7,860 (2013) ... 8,253 (2017) [2013-17 avg ~8,290]; 6,895 (2022); 5,917 (2025); 5,618 (2026).
*         starts per rider about 4.8-5.2 every year except 2020 (4.4).
restore
* came back next year, by the rider's highest level that year
gen rk = 1*(level == "BN") + 2*(level == "Novice") + 3*(level == "Training") + 3.5*(level == "Modified") ///
       + 4*(level == "Preliminary") + 5*(level == "Intermediate") + 6*(level == "Advanced")
collapse (max) rk, by(rider_id year)
tsset rider_id year
gen byte back = !missing(F.rk)
gen grp = cond(rk <= 2, 1, cond(rk == 3, 2, cond(rk == 3.5, 3, cond(rk == 4, 4, 5))))
label define g10 1 "BN/N" 2 "Training" 3 "Modified" 4 "Prelim" 5 "Int/Adv"
label values grp g10
gen back100 = 100 * back
table year grp if year <= 2024 & !inlist(year, 2019, 2020), c(mean back100) format(%3.0f)
* Expect (Training): 2013-2018 73 73 69 72 73 73 | 2021 69, 2022 75, 2023 73, 2024 72. Modified ~76-86, Prelim ~74-84 before, 83/84 for 2023/2024.
* Modified: horse trials offering it and starters per trial
import delimited using "$raw/xwalks/xwalk_eventing_divisions.csv", clear varnames(1)
keep if level == "Modified" & year >= 2017
collapse (sum) starters, by(eid year)
collapse (count) trials = eid (sum) starters, by(year)
gen per_trial = starters / trials
list year trials starters per_trial, noobs sep(0)
* Expect: trials 4 (2017), 13 (2018), 90 (2022), 123 (2023), 131 (2024), 155 (2025); about 20 starters per trial 2022-2024, 18 in 2025.

/******************************************************************************
  E11  Rider-fall checks (Part 5, sections 2 and 4)
       a) Prelim & up vs each lower level on its own (Training alone etc.)
       b) First 3 Prelim starts of riders new to Prelim vs experienced riders
       c) How big could the MER effect even be?
  Linear probability, fall per starter x 1,000, clustered by horse trial, 2020 out.
******************************************************************************/
import delimited using "$raw/xwalks/xwalk_eventing_riders.csv", clear varnames(1)
keep if year >= 2013 & inlist(level, "BN", "Novice", "Training", "Modified", "Preliminary", "Intermediate", "Advanced")
gen fall1000 = 1000 * fall
gen byte post = year >= 2023
gen byte upper = inlist(level, "Preliminary", "Intermediate", "Advanced")
gen byte TP = upper * post
save "$data/e11_riders.dta", replace
* a) comparison groups
foreach c in "BN Novice Training" "BN" "Novice" "Training" "Modified" {
    di _n as txt "Prelim & up vs: `c'"
    preserve
    gen byte inc = upper
    foreach l of local c {
        replace inc = 1 if level == "`l'"
    }
    quietly regress fall1000 upper TP i.year if inc & year != 2020, vce(cluster eid)
    lincom TP
    restore
}
* Expect: BN-T -5.2 (-8.0 to -2.5); BN -3.0 (-6.2 to 0.3); Novice -5.6 (-8.6 to -2.5);
*         Training -7.5 (-10.8 to -4.1); Modified -2.4 (-8.4 to 3.7).
* falls per 1,000 by level, before vs after (2020 out)
table level post if year != 2020, c(mean fall1000) format(%5.1f)
* Expect Training 21.3 -> 25.8, BN 20.6 -> 20.7, Novice 16.3 -> 19.1, Prelim 26.5 -> 23.8.
* b) first-time Prelim riders
use "$data/e11_riders.dta", clear
sort rider_id year month eid
by rider_id level (year month eid), sort: gen nth = _n
bysort rider_id: egen firsty = min(year)
bysort rider_id: egen fp = min(cond(level == "Preliminary", year, .))
keep if level == "Preliminary" & year >= 2018 & year != 2020
gen byte new = nth <= 3 & fp > firsty & fp >= 2018
keep if new | nth > 3
table year new, c(mean fall1000 freq) format(%5.0f)
* Expect new: 47 52 | 17 34 | 55 46 43 67 (2018-19, 2021-22, 2023-26); experienced ~18-29.
*        first-time starts 657 686 | 415 414 | 292 326 282 209.
gen byte NP = new * post
regress fall1000 new NP i.year, vce(cluster eid)
* Expect: NP +14.3 (se 8.1), not significant.
* c) how big could it be? share of Prelim & up starts that are a first-3 Prelim start
use "$data/e11_riders.dta", clear
count if upper & year >= 2018 & year != 2020
local allup = r(N)
di as res "Prelim & up starts per year 2018-26 (no 2020): " %6.0f `allup'/8
* first-3 Prelim starts per year from b): about 410 (Expect: Prelim & up ~6,183/yr -> share ~6.6%)
local share = 410 / (`allup'/8)
di as res "Upper bound on the MER effect: share " %4.3f `share' " x 15% newly held back x ~50 extra falls per 1,000 = " %4.2f `share'*0.15*50 " per 1,000"
* Expect: about 0.5 per 1,000 (vs the ~4 per 1,000 I can detect and the -5 relative drop).
* The 50 above is how often first-timers fall. Their EXTRA risk over experienced Prelim
* riders (b: ~47-53 vs ~22) is about 25 per 1,000, which halves the bound:
di as res "Same with the extra risk (~25 per 1,000): " %4.2f `share'*0.15*25 " per 1,000"
* Expect: about 0.25 per 1,000. Either way far below what I can detect.

/******************************************************************************
  E12  When does "after" start? 2021 (rule proposed) vs 2023 (rule in force)
       Part 4 and Part 5 Sources bullet.
******************************************************************************/
* move-ups (rows from E7.2)
use "$data/e7_moveup_rows.dta", clear
gen byte TP21 = T * (year >= 2021)
gen byte TP23 = T * (year >= 2023)
gen byte TA = T * inlist(year, 2021, 2022)
regress up T TP21 i.year, vce(cluster rider_id)
regress up T TP23 i.year, vce(cluster rider_id)
regress up T TA TP23 i.year, vce(cluster rider_id)
* Expect: from 2021 -3.0 (se .89); from 2023 -3.3 (.95); split 2021-22 -1.7 (1.3), 2023+ -3.7 (.99).
* rider falls (rows from E11, 2020 out, Modified out)
use "$data/e11_riders.dta", clear
drop if year == 2020 | level == "Modified"
gen byte TP21 = upper * (year >= 2021)
gen byte TA = upper * inlist(year, 2021, 2022)
regress fall1000 upper TP21 i.year, vce(cluster eid)
regress fall1000 upper TP i.year, vce(cluster eid)
regress fall1000 upper TA TP i.year, vce(cluster eid)
* Expect: from 2021 -4.5 (-7.0 to -2.1); from 2023 -5.2 (-8.0 to -2.5); split 2021-22 -2.7 (se 1.9), 2023+ -5.7 (1.4).





/******************************************************************************
  PART 6-7: FOLLOW THE MONEY: USDF AND USEF
  Everything below, up to the next PART, is that post's own do-file, unchanged
  except that its setup, log and sync copy are handled once by this file.
  Its data and figures go to output/merparts4to8/p67_money/.
******************************************************************************/
global data  "$outdir/p67_money/data"
global figs  "$outdir/p67_money/figures"
capture mkdir "$outdir/p67_money"
capture mkdir "$data"
capture mkdir "$figs"
* Follow the money: does USDF make money? does USEF make money?
* Reads only the crosswalks in raw/xwalks (typed from the public Form 990 filings
* and the official competitions list): xwalk_990_usef_usdf.csv,
* xwalk_990_revenue_lines.csv, xwalk_usdf_dues_990.csv,
* xwalk_usef_program_revenue_990.csv, xwalk_competitions_per_year.csv,
* xwalk_usdf_members_rides.csv. Charts: 1_usdf_money, 2_usdf_sources, 6_how_big
* (USDF post); 1_usef_money, 2_usef_sources (USEF post).
global BG    "246 243 235"
global INK   "36 43 38"
global GREY  "108 111 105"
global GRID  "235 229 216"
global RULE  "227 221 208"
global GREEN "67 136 97"
global TERRA "179 94 58"
global SAND  "223 205 150"
global SRC   "Publicly posted results from select recognized shows, 2013-2026."
global GBG   `"graphregion(color("$BG") margin(l=2 r=3 t=2 b=2)) plotregion(color("$BG") lcolor(none)) legend(off)"'
capture graph set window fontface "Inter"


/******************************************************************************
  M  MONEY: THE PUBLIC TAX FILINGS
******************************************************************************/
* Fiscal years: USEF ends in November; USDF ends in March (fy 2026 = Apr 2025 -
* Mar 2026). Profit = revenue minus expenses. Savings = net assets at year end, in months of that year's spending.
* Expect (last year): USEF in $36.6M, out $38.9M, lost $2.4M, savings 7.0 months
*                     USDF in $5.77M, out $5.94M, lost $0.17M, savings 22.4 months
* USEF lost money in fy 2024 and 2025; USDF in fy 2024, 2025 and 2026.
* Program revenue (fees, dues, shows) is about 73% of USEF's money in and 83% of USDF's.
quietly import delimited using "$raw/xwalks/xwalk_990_usef_usdf.csv", clear varnames(1) case(lower)
gen net     = revenue - expenses
gen months  = net_assets / expenses * 12
gen prog_sh = program_revenue / revenue
format revenue expenses net net_assets %14.0fc
format months prog_sh %5.2f
list org fy revenue expenses net net_assets months prog_sh if fy >= 2020, noobs sep(0) abbrev(12)
quietly save "$data/money.dta", replace


/******************************************************************************
  G  HOW BIG IS THE PIE? SHOWS HELD, MEMBERS, RIDES (Part 5, chart 6)
******************************************************************************/
* Two small crosswalks (copy them into raw/xwalks from this post's raw_xwalks):
*   xwalk_competitions_per_year.csv  licensed dressage competitions listed,
*        canceled and held, by start year (official competitions list)
*   xwalk_usdf_members_rides.csv     USDF members (2018, 2024) and rides
*        (2018, 2019), as published by USDF
* Expect: held 2013 709 ... 2019 745, 2020 391, 2025 717
*         members 28,210 (2018) -> 26,493 (2024), -6.1%; rides 86,503 / 85,784
*         these data in cy 2025: 328 shows, 43,711 tests -> about 51% of rides
*         national what-if (like a bad year): about 1,240 rides, about $180k;
*         half quit: about 5,400 rides, about $0.8M
quietly import delimited using "$raw/xwalks/xwalk_competitions_per_year.csv", clear varnames(1) case(lower)
list year competitions_listed canceled held, noobs sep(0)
quietly save "$data/competitions.dta", replace
quietly import delimited using "$raw/xwalks/xwalk_usdf_members_rides.csv", clear varnames(1) case(lower)
list measure year value, noobs sep(0)
quietly summarize value if measure == "usdf_members" & year == 2018
local m18 = r(mean)
quietly summarize value if measure == "usdf_members" & year == 2024
local m24 = r(mean)
display "USDF members 2018 -> 2024: " %6.1f (`m24' / `m18' - 1) * 100 "%"
quietly summarize value if measure == "rides" & year == 2019
local rides = r(mean)
quietly save "$data/members.dta", replace
* Yearly members estimated from USDF membership dues (Form 990 Part VIII line 2a,
* fiscal year ending March = membership year), divided by dues per member set
* from the two published counts (2018, 2024), straight line in between.
* Expect: estimated members 2018 28,210  2019 28,243  2020 26,659  2021 24,075
*         2022 29,221  2023 28,689  2024 26,493  2025 26,667  2026 25,734
quietly import delimited using "$raw/xwalks/xwalk_usdf_dues_990.csv", clear varnames(1) case(lower)
quietly summarize dues if fy == 2018
local r18 = r(mean) / `m18'
quietly summarize dues if fy == 2024
local r24 = r(mean) / `m24'
keep if fy >= 2018
gen per = `r18' + (`r24' - `r18') * min(fy - 2018, 6) / 6
gen est = dues / per
gen pub = cond(fy == 2018, `m18', cond(fy == 2024, `m24', .))   // published counts
format est pub %8.0fc
list fy dues est, noobs sep(0)
* USDF raised dues Dec 1 2024 ($90 -> $100 participating, +$1 group), so dues per member
* after 2024 is unknown: the chart stops at the last published count (2024).
keep if fy <= 2024
quietly save "$data/members_est.dta", replace

* ---- F.1  Chart 1: do USEF and USDF make money? ------------------------------------
use "$data/money.dta", clear
keep if fy >= 2013
gen rin  = revenue / 1e6
gen rout = expenses / 1e6
foreach o in USEF USDF {
    local t = cond("`o'" == "USEF", "USEF (all breeds and disciplines)", "USDF (dressage only)")
    local yl = cond("`o'" == "USEF", "0(10)40", "0(2)8")
    twoway (line rin fy if org == "`o'", lcolor("$GREEN") lwidth(thick))                      ///
           (line rout fy if org == "`o'", lcolor("$TERRA") lwidth(thick)),                    ///
        ylabel(`yl', angle(0) glcolor("$GRID") labcolor("$GREY") noticks) yscale(lcolor(none)) ///
        ytitle("\$ millions", color("$GREY") size(small))                                       ///
        xlabel(2014(4)2026, labcolor("$GREY") noticks nogrid) xscale(lcolor("$RULE"))         ///
        xtitle("Fiscal year", color("$GREY") size(small))                                      ///
        subtitle("`t'", pos(11) justification(left) color("$INK") size(medium))              ///
        $GBG name(m`o', replace) nodraw
}
graph combine mUSEF mUSDF, cols(2) imargin(small)                                           ///
    title(`"{fontface "Lora":Do USEF and USDF make money?}"', size(vlarge) color("$INK") pos(11) justification(left) span) ///
    subtitle("Money in (green) and money out (red) each year, from their public tax filings", size(medium) color("$GREY") pos(11) justification(left) span) ///
    note("Fiscal years: USEF ends in November, USDF ends in March (2026 = April 2025 to March 2026). Money in includes donations and investment income.", size(vsmall) color("$GREY") pos(7) span) ///
    caption(`"{fontface "Lora":Lately, no. Spending grew faster than income, but both have savings to cover the gap.}"', size(medium) color("$TERRA") pos(7) span) ///
    graphregion(color("$BG")) xsize(12.8) ysize(7.2)
quietly graph export "$figs/1_do_they_make_money.png", replace width(1920)
graph drop _all

* ---- F.1b  Split money charts (Parts 4 and 5): one per organization, with dues ----
quietly import delimited using "$raw/xwalks/xwalk_usdf_dues_990.csv", clear varnames(1) case(lower)
keep fy dues
gen org = "USDF"
tempfile dd
quietly save `dd'
quietly import delimited using "$raw/xwalks/xwalk_usef_program_revenue_990.csv", clear varnames(1) case(lower)
keep fy dues
gen org = "USEF"
append using `dd'
quietly save `dd', replace
use "$data/money.dta", clear
keep if fy >= 2013
quietly merge 1:1 org fy using `dd', keep(master match) nogen
gen rin  = revenue / 1e6
gen rout = expenses / 1e6
gen rdue = dues / 1e6
foreach o in USDF USEF {
    local yl = cond("`o'" == "USEF", "0(5)40", "0(1)8")
    local xl = cond("`o'" == "USEF", "2013(1)2025", "2013(1)2026")
    local lp = cond("`o'" == "USEF", "4", "1")
    local tk = cond("`o'" == "USEF", "Not the last two years. Dues grew, but spending grew faster.", ///
                                     "Not lately. Spending is up about 22% since 2022; income and dues are flat.")
    local ft = cond("`o'" == "USEF", "Fiscal years end in November. Money in includes donations and investment income. USEF covers 29 breeds and disciplines.", ///
                                     "Fiscal years end in March (2026 = April 2025 to March 2026). Money in includes donations and investment income.")
    local lo = lower("`o'")
    twoway (line rin fy if org == "`o'", lcolor("$GREEN") lwidth(thick))                      ///
           (line rout fy if org == "`o'", lcolor("$TERRA") lwidth(thick))                     ///
           (line rdue fy if org == "`o'", lcolor("178 140 69") lwidth(medthick) lpattern(dash)), ///
        ylabel(`yl', angle(0) glcolor("$GRID") labcolor("$GREY") noticks) yscale(lcolor(none)) ///
        ytitle("\$ millions", color("$GREY") size(small))                                       ///
        xlabel(`xl', labcolor("$GREY") labsize(small) noticks nogrid) xscale(lcolor("$RULE")) ///
        xtitle("Fiscal year", color("$GREY") size(small))                                      ///
        legend(on order(1 "money in" 2 "money out" 3 "member dues") rows(1) pos(`lp') ring(0) region(lcolor(none) fcolor(none)) size(small)) ///
        title(`"{fontface "Lora":Does `o' make money?}"', size(vlarge) color("$INK") pos(11) justification(left)) ///
        subtitle("Money in, money out and membership dues each year, from `o''s public tax filings", size(medium) color("$GREY") pos(11) justification(left)) ///
        note("`ft'", size(vsmall) color("$GREY") pos(7))                                       ///
        caption(`"{fontface "Lora":`tk'}"', size(medium) color("$TERRA") pos(7))               ///
        graphregion(color("$BG") margin(l=2 r=3 t=2 b=2)) plotregion(color("$BG") lcolor(none)) xsize(12.8) ysize(7.2)
    quietly graph export "$figs/1_`lo'_money.png", replace width(1920)
}
graph drop _all

* ---- F.1h  USDF over 10 years: dues vs inflation, regular show fees (Part 6 sec 2) ----
* Filings ending March 2016 (season 2015) vs March 2026 (season 2025).
* Expect: dues 2,111,648 -> 2,391,768 (+13%); prices +36%; dues after inflation -17%.
*   Competitions line: about $380-590k a year FY2014-2020, $221k FY2026 (-45% vs FY2016).
*   Competitions + regionals + Finals: FY2019 1.43M, FY2026 1.60M.
quietly import delimited using "$raw/xwalks/cpi_u_annual.csv", clear varnames(1)
quietly summarize cpi if year == 2015
local c15 = r(mean)
quietly summarize cpi if year == 2025
local c25 = r(mean)
quietly import delimited using "$raw/xwalks/xwalk_990_revenue_lines.csv", clear varnames(1) case(lower)
keep if org == "USDF"
quietly summarize amount if fy == 2016 & line == "MEMBERSHIP DUES"
local d16 = r(mean)
quietly summarize amount if fy == 2026 & line == "MEMBERSHIP DUES"
local d26 = r(mean)
display "USDF dues FY2016 -> FY2026: " %5.1f 100 * (`d26' / `d16' - 1) "%; prices: " %5.1f 100 * (`c25' / `c15' - 1) "%; after inflation: " %5.1f 100 * (`d26' / `d16' * `c15' / `c25' - 1) "%"
gen byte show = inlist(line, "COMPETITIONS", "REGIONAL CHAMPIONSHIPS", "US DRESSAGE FINALS")
gen comp = amount if line == "COMPETITIONS"
gen showrev = amount if show
collapse (sum) comp showrev, by(fy)
format comp showrev %12.0fc
list fy comp showrev, noobs sep(0)

* ---- F.1c  Where does the money come from, each year? (Parts 4 and 5) ---------------
* xwalk_990_revenue_lines.csv: one row per revenue line in each filing (Part VIII
* lines 1h and 2a-2f), plus a residual (total revenue minus those lines) for
* investments and other. Filings list only the 5 biggest program lines, so lines are
* grouped into steady categories (before 2018, USDF's Finals money sits in "other").
* Expect, last year: USDF dues 41%, regionals and Finals 24%, other rider fees 18%,
* donations 7%, investments 10%; USEF dues 30%, competition fees 16%, drug fee 16%,
* programs and other 11%, donations 19%, investments 8%.
foreach o in USDF USEF {
    quietly import delimited using "$raw/xwalks/xwalk_990_revenue_lines.csv", clear varnames(1) case(lower)
    keep if org == "`o'"
    gen byte g = 6
    replace g = 1 if category == "Member dues"
    if "`o'" == "USDF" {
        replace g = 2 if category == "Finals and regionals"
        replace g = 3 if inlist(category, "Programs (education, awards)", "Shows (competition fees)", "Other", "Magazine")
    }
    else {
        replace g = 2 if category == "Competition licensing fees"
        replace g = 3 if category == "Drug fee (per horse, per show)"
        replace g = 4 if inlist(category, "Sport programs", "International competition", "Other")
    }
    replace g = 5 if category == "Donations and sponsors"
    replace g = 6 if category == "Investments and other"
    replace amount = max(amount, 0) / 1e6
    collapse (sum) amount, by(fy g)
    quietly reshape wide amount, i(fy) j(g)
    foreach k of numlist 1/6 {
        capture confirm variable amount`k'
        if _rc gen amount`k' = 0
        replace amount`k' = 0 if missing(amount`k')
    }
    egen tot = rowtotal(amount1-amount6)
    list fy amount1-amount6 tot, noobs sep(0) abbrev(10)
    if "`o'" == "USDF" local lg `"1 "Member dues" 2 "Regionals and Finals" 3 "Other rider fees" 5 "Donations and sponsors" 6 "Investments and other""'
    else local lg `"1 "Member dues" 2 "Competition fees (paid by shows)" 3 "Drug fee" 4 "Programs and other fees" 5 "Donations and sponsors" 6 "Investments and other""'
    local lo = lower("`o'")
    graph bar amount1 amount2 amount3 amount4 amount5 amount6, over(fy, label(labcolor("$GREY"))) stack ///
        bar(1, color("$GREEN")) bar(2, color("111 168 132")) bar(3, color("156 196 169"))     ///
        bar(4, color("$SAND")) bar(5, color("157 151 127")) bar(6, color("201 195 174"))     ///
        ylabel(, angle(0) glcolor("$GRID") labcolor("$GREY") noticks) yscale(lcolor(none))    ///
        ytitle("\$ millions", color("$GREY") size(small)) b1title("Fiscal year", color("$GREY") size(small)) ///
        legend(order(`lg') cols(1) pos(3) region(lcolor(none) fcolor(none)) size(small))      ///
        title(`"{fontface "Lora":Where does `o''s money come from?}"', size(vlarge) color("$INK") pos(11) justification(left)) ///
        subtitle("Money in by source each year, from `o''s public tax filings", size(medium) color("$GREY") pos(11) justification(left)) ///
        note("Filings list only the 5 biggest program lines; smaller ones are grouped as other fees.", size(vsmall) color("$GREY") pos(7)) ///
        graphregion(color("$BG")) plotregion(color("$BG")) xsize(12.8) ysize(7.2)
    quietly graph export "$figs/2_`lo'_sources.png", replace width(1920)
}
graph drop _all



* ---- F.1d  USEF competing members by primary discipline, 2023 -> 2025 (USEF post chart 3) ----
* xwalk_usef_competing_members.csv typed from USEF's published table (Junior + Jr. Life +
* Senior + Sr. Life, comp years ending Nov 30).
* Expect: totals 80,912 (2023), 82,691 (2025); Jumper +2,179, Hunter +1,121, others +238,
*   Eventing +38, Saddlebred -382, Arabian -453, Dressage -962 (-6.1%).
import delimited using "$raw/xwalks/xwalk_usef_competing_members.csv", clear varnames(1)
tabstat y2023 y2024 y2025, stat(sum) format(%9.0fc)
gen grp = discipline
replace grp = "All 24 others" if !inlist(discipline, "Jumper", "Hunter", "Eventing", "Saddlebred", "Arabian", "Dressage")
collapse (sum) y2023 y2025, by(grp)
gen chg = y2025 - y2023
gen pct = 100 * chg / y2023
gen ord = 1 * (grp == "Jumper") + 2 * (grp == "Hunter") + 3 * (grp == "All 24 others") + 4 * (grp == "Eventing") ///
        + 5 * (grp == "Saddlebred") + 6 * (grp == "Arabian") + 7 * (grp == "Dressage")
sort ord
list grp y2023 y2025 chg pct, noobs sep(0)
gen lab = cond(chg >= 0, "+", "") + string(chg, "%9.0fc") + "  (" + cond(pct >= 0, "+", "") + string(pct, "%3.0f") + "%)"
gen pos = cond(chg >= 0, chg + 60, chg - 60)
gen y = 8 - ord
forvalues i = 1/7 {
    label define ylab `=8 - `i'' "`=grp[`i']'", add
}
label values y ylab
twoway (bar chg y if chg > 0 & grp != "All 24 others", horizontal barwidth(0.62) color("$GREEN") lwidth(none)) ///
       (bar chg y if grp == "All 24 others", horizontal barwidth(0.62) color("157 151 127") lwidth(none)) ///
       (bar chg y if chg < 0, horizontal barwidth(0.62) color("$TERRA") lwidth(none))                   ///
       (scatter y pos if chg >= 0, msymbol(none) mlabel(lab) mlabpos(3) mlabcolor("$INK") mlabsize(small)) ///
       (scatter y pos if chg < 0, msymbol(none) mlabel(lab) mlabpos(9) mlabcolor("$INK") mlabsize(small)), ///
    xline(0, lcolor("$GREY")) xlabel(-1000(1000)2000, format(%9.0fc) labcolor("$GREY") glcolor("$GRID") noticks) ///
    xscale(range(-1900 3000) lcolor("$RULE")) ylabel(1/7, valuelabel angle(0) noticks nogrid labsize(medium)) ///
    yscale(lcolor(none)) ytitle("") xtitle("Change in competing members, 2023 to 2025", color("$GREY") size(small)) ///
    title(`"{fontface "Lora":Which disciplines are growing?}"', size(vlarge) color("$INK") pos(11) justification(left)) ///
    subtitle("Change in USEF competing members by primary discipline, 2023 to 2025", size(medium) color("$GREY") pos(11) justification(left)) ///
    note("USEF's published counts of competing members by the primary discipline each member picks (comp years ending Nov 30)." ///
         "All competing members: 80,912 (2023), 82,691 (2025).", size(vsmall) color("$GREY") pos(7)) ///
    caption(`"{fontface "Lora":Hunters and jumpers grew. Dressage lost the most members of any discipline.}"', size(medium) color("$TERRA") pos(7)) ///
    legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) xsize(12.8) ysize(7.6)
quietly graph export "$figs/3_usef_disciplines.png", replace width(1920)
graph drop _all

* ---- F.1e  Discipline groups over time: money in after inflation, gain/loss (USEF post chart 4) ----
* xwalk_990_affiliates.csv: total revenue, expenses, net assets from each group's public
* Form 990 (USDF, USEA, USHJA, Arabian Horse Association, USEF). Where the posts' own
* crosswalks have a year (xwalk_990_usef_usdf.csv, xwalk_usea_990.csv), those win.
* Season = fiscal year, minus 1 when the fiscal year ends in March (USDF, AHA).
* Expect (2013 = 100, after inflation): USHJA 146 (2025), USEF 100, USDF 101, AHA 80 (2024 = FY ending March 2025), USEA 74 (2025).
*   Gain/loss ($k): USHJA -51, -147, 829 (2023-25); AHA 2,748, 758, 30 (2022-24);
*   USDF -113, -571, -170; USEF 30, -1,532, -2,358; USEA -370, -481, -494 (2023-25; USEA -457 in 2022).
import delimited using "$raw/xwalks/cpi_u_annual.csv", clear varnames(1)
rename year season
quietly summarize cpi if season == 2025
gen cpi2025 = r(mean)
quietly save "$data/cpi_season.dta", replace
import delimited using "$raw/xwalks/xwalk_990_usef_usdf.csv", clear varnames(1)
gen fy_end_month = mod(fy_end, 100)
keep org fy fy_end_month revenue expenses net_assets
tempfile own aff
quietly save `own'
import delimited using "$raw/xwalks/xwalk_usea_990.csv", clear varnames(1)
gen org = "USEA"
gen fy_end_month = 11
keep org fy fy_end_month revenue expenses net_assets
append using `own'
gen byte own = 1
quietly save `own', replace
import delimited using "$raw/xwalks/xwalk_990_affiliates.csv", clear varnames(1) stringcols(1)
keep org fy fy_end_month revenue expenses net_assets
gen byte own = 0
append using `own'
bysort org fy (own): keep if _n == _N
gen season = fy - (fy_end_month <= 6)
keep if inrange(season, 2013, 2025)
merge m:1 season using "$data/cpi_season.dta", keep(match) nogenerate
gen real = revenue * cpi2025 / cpi
bysort org (season): gen idx = 100 * real / real[1]
gen net = (revenue - expenses) / 1000
gen months = 12 * net_assets / expenses
format idx net months %9.1f
list org season idx net months if season >= 2021, noobs sepby(org)
quietly save "$data/affiliates.dta", replace
* top panel: money in after inflation
twoway (line idx season if org == "USEF", lcolor("$GREY") lpattern(dash) lwidth(medthick))       ///
       (line idx season if org == "USDF", lcolor("178 140 69") lwidth(medthick))                  ///
       (line idx season if org == "Arabian (AHA)", lcolor("157 151 127") lwidth(medthick))        ///
       (line idx season if org == "USEA", lcolor("$TERRA") lwidth(medthick))                      ///
       (line idx season if org == "USHJA", lcolor("$GREEN") lwidth(thick)),                       ///
    yline(100, lcolor("$GREY")) ylabel(60(20)160, format(%9.0f) angle(0) glcolor("$GRID") labcolor("$GREY") noticks) ///
    xlabel(2013(2)2025, labcolor("$GREY") noticks nogrid) xscale(range(2013 2027.5))                       ///
    ytitle("Revenue (2013 = 100)", color("$GREY") size(small)) xtitle("Season", color("$GREY") size(small)) ///
    legend(order(5 "Hunter/jumper (USHJA)" 1 "USEF (all)" 2 "Dressage (USDF)" 3 "Arabian (AHA)" 4 "Eventing (USEA)") ///
           cols(1) pos(3) region(lcolor(none) fcolor(none)) size(small))                            ///
    title("Revenue, after inflation (2013 = 100)", size(medsmall) color("$INK") pos(11) justification(left)) ///
    graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) name(top, replace)
* bottom panel: profit (revenue minus expenses) as a % of revenue, every season
gen margin = 100 * (revenue - expenses) / revenue
twoway (line margin season if org == "USEF", lcolor("$GREY") lpattern(dash) lwidth(medthick))    ///
       (line margin season if org == "USDF", lcolor("178 140 69") lwidth(medthick))               ///
       (line margin season if org == "Arabian (AHA)", lcolor("157 151 127") lwidth(medthick))     ///
       (line margin season if org == "USEA", lcolor("$TERRA") lwidth(medthick))                   ///
       (line margin season if org == "USHJA", lcolor("$GREEN") lwidth(thick)),                    ///
    yline(0, lcolor("$GREY")) ylabel(-20(10)30, angle(0) glcolor("$GRID") labcolor("$GREY") noticks) ///
    xlabel(2013(2)2025, labcolor("$GREY") noticks nogrid) xscale(range(2013 2027.5))                       ///
    ytitle("Profit (% of revenue)", color("$GREY") size(small)) xtitle("Season", color("$GREY") size(small)) ///
    legend(order(5 "Hunter/jumper (USHJA)" 1 "USEF (all)" 2 "Dressage (USDF)" 3 "Arabian (AHA)" 4 "Eventing (USEA)") ///
           cols(1) pos(3) region(lcolor(none) fcolor(none)) size(small))                            ///
    title("Profit (or loss), as a % of revenue", size(medsmall) color("$INK") pos(11) justification(left)) ///
    graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) name(bot, replace)
* Expect (latest season): USHJA +7% (2025), AHA +0.3% (2024), USDF -3%, USEF -6%, USEA -12% (2025).
graph combine top bot, cols(1)                                                                    ///
    title(`"{fontface "Lora":Which disciplines are growing, and making a profit?}"', size(3.75) color("$INK") pos(11) justification(left)) ///
    subtitle("Each discipline group's public tax filings (USEF's affiliates), 2013-2025", size(2.4) color("$GREY") pos(11) justification(left)) ///
    note("Public tax filings (Form 990). Revenue in 2025 dollars; profit = revenue minus expenses (investment gains not counted)." ///
         "Latest filings: USHJA 2025, AHA year ending March 2025 (season 2024)." ///
         "USDF 2017 includes a one-time \$2.4M gift; 2020-21 include pandemic relief for some groups.", size(1.35) color("$GREY") pos(7))          ///
    caption(`"{fontface "Lora":Only hunter/jumper grew, and it is the only one with a real profit lately.}"', size(2.4) color("$TERRA") pos(7)) ///
    graphregion(color("$BG")) xsize(12.8) ysize(11.5)
quietly graph export "$figs/4_disciplines_money.png", replace width(1920)
graph drop _all

* ---- F.1f  How big is dressage in USEF? Shares of competing members and competitions, 2025 (USEF post chart 5) ----
* Expect members: Dressage 18%, Hunter 35%, Jumper 22%, Eventing 7%, Arabian 7%, others 12% (82,691).
*   Competitions: 2,091 licensed (USEF, all disciplines); dressage held 717 (34%); eventing about 200 (10%).
import delimited using "$raw/xwalks/xwalk_usef_competing_members.csv", clear varnames(1)
gen grp = discipline
replace grp = "All others" if !inlist(discipline, "Dressage", "Hunter", "Jumper", "Eventing", "Arabian")
collapse (sum) n = y2025, by(grp)
gen row = 2
tempfile mem
quietly save `mem'
import delimited using "$raw/xwalks/xwalk_competitions_per_year.csv", clear varnames(1)
keep if year == 2025
local dres = held[1]
clear
input str40 grp n
"Dressage" 0
"Eventing" 200
"All others (hunter/jumper, breeds, ...)" 0
end
replace n = `dres' if grp == "Dressage"
replace n = 2091 - `dres' - 200 if strpos(grp, "All others")
gen row = 1
append using `mem'
bysort row: egen tot = total(n)
gen sh = 100 * n / tot
gen ord = 1 * (grp == "Dressage") + 2 * (grp == "Hunter") + 3 * (grp == "Jumper") + 4 * (grp == "Eventing") + 5 * (grp == "Arabian") + 6 * (strpos(grp, "All others") > 0)
sort row ord
by row: gen right = sum(sh)
gen left = right - sh
gen mid = (left + right) / 2
gen lab = grp + " " + string(sh, "%3.0f") + "%"
replace lab = "Others " + string(sh, "%3.0f") + "%" if row == 2 & grp == "All others"
gen ly = row
replace ly = row + 0.42 if row == 2 & inlist(grp, "Eventing", "All others")
replace ly = row - 0.42 if (row == 2 & grp == "Arabian") | (row == 1 & grp == "Eventing")
list row grp n sh, noobs sepby(row)
twoway (rbar left right row if grp == "Dressage", horizontal barwidth(0.6) color("178 140 69") lcolor("$BG")) ///
       (rbar left right row if grp == "Hunter", horizontal barwidth(0.6) color("$GREEN") lcolor("$BG"))   ///
       (rbar left right row if grp == "Jumper", horizontal barwidth(0.6) color("111 168 132") lcolor("$BG")) ///
       (rbar left right row if grp == "Eventing", horizontal barwidth(0.6) color("$TERRA") lcolor("$BG")) ///
       (rbar left right row if grp == "Arabian", horizontal barwidth(0.6) color("157 151 127") lcolor("$BG")) ///
       (rbar left right row if strpos(grp, "All others"), horizontal barwidth(0.6) color("207 200 180") lcolor("$BG")) ///
       (scatter row mid if sh >= 15, msymbol(none) mlabel(lab) mlabpos(0) mlabcolor("$INK") mlabsize(small)) ///
       (scatter ly mid if sh < 15, msymbol(none) mlabel(lab) mlabpos(0) mlabcolor("$INK") mlabsize(small)), ///
    ylabel(2 "Competing members" 1 "Licensed competitions", angle(0) noticks nogrid labsize(medium)) yscale(range(0.35 2.6) lcolor(none)) ///
    xlabel(0 "0%" 25 "25%" 50 "50%" 75 "75%" 100 "100%", labcolor("$GREY") noticks nogrid) xtitle("Share of USEF", color("$GREY") size(small)) ytitle("") ///
    title(`"{fontface "Lora":How big is dressage in USEF?}"', size(vlarge) color("$INK") pos(11) justification(left)) ///
    subtitle("Each discipline's share of USEF, 2025", size(medium) color("$GREY") pos(11) justification(left)) ///
    note("USEF's published counts: 82,691 competing members by primary discipline; 2,091 licensed competitions, of which 717 dressage" ///
         "held and about 200 eventing. Dressage shows tend to be smaller than hunter/jumper shows.", size(vsmall) color("$GREY") pos(7)) ///
    caption(`"{fontface "Lora":Dressage is 1 in 3 USEF shows, but under 1 in 5 USEF competing members.}"', size(medium) color("$TERRA") pos(7)) ///
    legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) xsize(12.8) ysize(6.8)
quietly graph export "$figs/5_usef_pie.png", replace width(1920)
graph drop _all

* ---- F.1g  Members over time by discipline group, 2018 = 100 (USEF post chart 6) ----
* USHJA: published counts (xwalk_ushja_members.csv). USDF: published 28,210 (2018) and 26,493 (2024);
* other years = dues / dues-per-member, with dues-per-member moving in a straight line between the two
* published years and held at the 2024 rate after (guesses). USEA: 12,088 (2017), about 11,000 (2024).
* Expect: USHJA 2024 = 122 (55,510); USDF 2026 = 91 (about 25,700); USEA 91 (2017 = 100); AHA 2023 = 89 (2013 = 146).
import delimited using "$raw/xwalks/xwalk_usdf_dues_990.csv", clear varnames(1)
keep if fy >= 2018
quietly summarize dues if fy == 2018
local r18 = r(mean) / 28210
quietly summarize dues if fy == 2024
local r24 = r(mean) / 26493
gen usdf = dues / (`r18' + (`r24' - `r18') * (min(fy, 2024) - 2018) / 6)
rename fy year
keep year usdf
tempfile u
quietly save `u'
import delimited using "$raw/xwalks/xwalk_ushja_members.csv", clear varnames(1)
keep if year >= 2013
rename members ushja
keep year ushja
merge 1:1 year using `u', nogenerate
preserve
import delimited using "$raw/xwalks/xwalk_aha_members.csv", clear varnames(1)
rename members aha
keep year aha
tempfile a
quietly save `a'
restore
merge 1:1 year using `a', nogenerate
sort year
quietly summarize aha if year == 2018
gen ai = 100 * aha / r(mean)
quietly summarize ushja if year == 2018
gen hi = 100 * ushja / r(mean)
quietly summarize usdf if year == 2018
gen ui = 100 * usdf / r(mean)
gen ea = 100 if year == 2017
replace ea = 100 * 11000 / 12088 if year == 2024
format usdf %9.0fc
list year ushja usdf hi ui, noobs sep(0)
twoway (line hi year, lcolor("$GREEN") lwidth(thick))                                              ///
       (line ui year, lcolor("178 140 69") lpattern(dash) lwidth(medthick))                       ///
       (connected ea year if !missing(ea), lcolor("$TERRA") lpattern(shortdash) mcolor("$TERRA")) ///
       (line ai year, lcolor("157 151 127") lwidth(medthick)),                                     ///
    yline(100, lcolor("$GREY")) ylabel(70(10)150, angle(0) glcolor("$GRID") labcolor("$GREY") noticks) ///
    xlabel(2013(2)2025, labcolor("$GREY") noticks) xscale(range(2013 2026.5))                       ///
    ytitle("Members (2018 = 100)", color("$GREY") size(small) margin(r=3)) xtitle("Year", color("$GREY") size(small)) ///
    legend(order(1 "Hunter/jumper (USHJA)" 2 "Dressage (USDF, some years guessed)" 3 "Eventing (USEA, 2017 = 100)" 4 "Arabian (AHA)") ///
           cols(1) pos(3) region(lcolor(none) fcolor(none)) size(small))                            ///
    title(`"{fontface "Lora":Which disciplines are gaining members?}"', size(vlarge) color("$INK") pos(11) justification(left)) ///
    subtitle("Members over time, 2018 = 100", size(medium) color("$GREY") pos(11) justification(left)) ///
    note("USHJA: published member counts. USDF: published 2018 and 2024; other years guessed from dues in its tax filings." ///
         "USEA: published 12,088 paid members (2017), just under 11,000 (2024). Arabian Horse Association: published 24,219 (2013), 14,734 (2023).", size(vsmall) color("$GREY") pos(7)) ///
    caption(`"{fontface "Lora":Hunter/jumper members grew by 1/5 since 2018. Dressage, eventing and Arabians shrank.}"', size(medium) color("$TERRA") pos(7)) ///
    graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) xsize(12.8) ysize(7.4)
quietly graph export "$figs/6_members_by_discipline.png", replace width(1920)
graph drop _all


* ---- F.6  Chart 6: how big is recognized dressage? -------------------------------
use "$data/competitions.dta", clear
gen covid = held if year == 2020
twoway (bar held year if year != 2020, color("$GREEN") barwidth(0.7))                       ///
       (bar covid year, color("$SAND") barwidth(0.7))                                        ///
       (scatter held year, msymbol(none) mlabel(held) mlabpos(12) mlabcolor("$GREY") mlabsize(vsmall)), ///
    ylabel(0(100)800, angle(0) glcolor("$GRID") labcolor("$GREY") noticks) yscale(range(0 850) lcolor(none)) ///
    ytitle("Competitions held", color("$GREY") size(small))                                  ///
    xlabel(2013(1)2025, labcolor("$GREY") labsize(small) noticks nogrid) xscale(lcolor("$RULE")) ///
    xtitle("Year", color("$GREY") size(small)) text(200 2020 "COVID", orientation(vertical) color("$INK") size(small)) ///
    $GBG name(g1, replace) nodraw
use "$data/members_est.dta", clear
gen byte lp = cond(fy == 2018, 4, 7)
twoway (line est fy, lcolor("$TERRA") lwidth(thick))                                         ///
       (scatter pub fy, msymbol(O) mcolor("$TERRA") msize(medium) mlabel(pub) mlabformat(%6.0fc) mlabvposition(lp) mlabcolor("$INK") mlabsize(small)), ///
    ylabel(20000 "20k" 24000 "24k" 28000 "28k" 32000 "32k", angle(0) glcolor("$GRID") labcolor("$GREY") noticks) ///
    yscale(range(20000 32000) lcolor(none)) ytitle("USDF members", color("$GREY") size(small)) ///
    xlabel(2018(2)2024, labcolor("$GREY") noticks nogrid) xscale(lcolor("$RULE"))           ///
    xtitle("Membership year", color("$GREY") size(small)) $GBG name(g2, replace) nodraw
graph combine g1 g2, cols(2) colfirst imargin(small)                                        ///
    title(`"{fontface "Lora":How big is recognized dressage?}"', size(vlarge) color("$INK") pos(11) justification(left) span) ///
    subtitle("Licensed dressage competitions held each year, and USDF members", size(medium) color("$GREY") pos(11) justification(left) span) ///
    note("Official list of licensed competitions (canceled shows removed). USDF members: published counts (dots, 2018 and 2024); years between are guesses" ///
         "from dues in USDF's public tax filings, not official counts (none after 2024: dues went up in Dec 2024).", size(vsmall) color("$GREY") pos(7) span) ///
    caption(`"{fontface "Lora":Shows held are flat. USDF members dipped in 2021, then ended 2024 about 6% below 2018.}"', size(medium) color("$TERRA") pos(7) span) ///
    graphregion(color("$BG")) xsize(12.8) ysize(7.2)
quietly graph export "$figs/6_how_big.png", replace width(1920)
graph drop _all



/******************************************************************************
  PART 8: HOW BIG A HIT COULD THE MER BE? (MARGINAL RIDERS)
  Everything below, up to the next PART, is that post's own do-file, unchanged
  except that its setup, log and sync copy are handled once by this file.
  Its data and figures go to output/merparts4to8/p8_marginal/.
******************************************************************************/
global data  "$outdir/p8_marginal/data"
global figs  "$outdir/p8_marginal/figures"
capture mkdir "$outdir/p8_marginal"
capture mkdir "$data"
capture mkdir "$figs"
/******************************************************************************
  DATA DRIVEN DRESSAGE: DO USEF AND USDF MAKE MONEY, AND WHAT COULD THE MER
  DO TO SHOWING?  (REPLICATION FILE)

  The analysis runs in this order:
      1  Raw pull: one row per scored test from the three recognized-show
         result sources (2013-2026), levels, judges, competition year
      M  Money: revenue, spending, savings from the public tax filings
         (crosswalk file, see FOLDERS)
      A  Move-ups to Third, Fourth and PSG; did the rider have the MER?
      B  Who rides Third to PSG? Share of entries from riders in their first
         year after moving up, with and without the MER (chart 3)
      C  Do riders come back after low scores? Same show next year, any show
         next year, and the same rider in better and worse years (chart 4)
      D  What if some held-back riders stop showing? (chart 5)
      E  How many riders at Second and Third already have the MER? (chart 2)
      G  How big is the pie? Competitions held, USDF members, rides; the
         what-if scaled to all recognized rides (chart 6)
      H  What does the third 63% cost? Odds of 63%+ by typical score, and
         shows needed for three of them (chart 7)
      I  The 8-year clock: medalists and judges under the 2028 cutoff
      J  Marginal riders: who would the MER affect, and how close are they?
         How much of the shows these data cover, and does it change the answer?
         (marginal-riders post; charts F.8, F.9)
      F  Charts 1-7 (plus 1_usdf_money, 1_usef_money, 2_usdf_sources, 2_usef_sources
         for the split posts)

  HOW TO RUN
      Set global root (and outroot, if different) below and run the file.
      Raw show results are read in PART 1; medalist and judge files in I. Stata 16 or newer.

  FOLDERS
      In raw:
        shows/   source1_YYYY.csv (2013-2025)
                 source1b_2026.csv
                 source2_2019_2026.csv
                 source3_2019.csv ... source3_2026.csv (one per calendar year)
        xwalks/  xwalk_990_usef_usdf.csv   (copy it there from this post's
                 raw_xwalks folder: revenue, spending and net assets by
                 fiscal year, typed from the public Form 990 filings)
                 xwalk_competitions_per_year.csv, xwalk_usdf_members_rides.csv,
                 xwalk_usdf_dues_990.csv, xwalk_usef_program_revenue_990.csv,
                 xwalk_990_revenue_lines.csv
                 (same folder; published counts of shows held, members, rides)
        medalists/   medalist score files
        judges/      judge score file
      In outroot (NOT the synced root):
        output/followthemoney/    this do-file's own folder (made by the file):
          data/       rides.dta, moves.dta, share.dta, retain_show.dta,
                      retain_year.dta, scenario.dta, stock.dta,
                      competitions.dta, members.dta, third63.dta,
                      clock_medalists.dta, marginal.dta
          figures/    1_do_they_make_money.png ... 7_third_63.png
          logs/       mer_money.log

  DEFINITIONS
    Competition year  October 1 to September 30 (2025 = Oct 2024 - Sep 2025).
    Levels      0 Training ... 4 Fourth, 5 PSG, 6 I1, 7 I2, 8 GP. Freestyles,
                youth/developing/young-horse FEI tests, Inter A/B left out.
                Before Dec 1, 2014, Second Level Tests 3 and 4 count as the
                MER tests (relabelled 2 and 3).
    Move-up     the rider's first test ever (in these data) at the new level,
                any horse. The rider must have ridden the old level before,
                and not any level above the new one.
    MER         at the old level, in the 8 years before the move-up: 63%+ on
                Test 2 or 3 from 3 different judges, or 2 if one was a panel.
    First year up  the 365 days starting on the move-up date.
    Riders are keyed by simplified name (lower case, single spaces).
  Each section lists the numbers it should reproduce ("Expect:").
******************************************************************************/

clear all
set more off
version 16

* >>> CHANGE THIS LINE to your own folder <<<
* Outputs go OUTSIDE the root, in this do-file's own folder.


capture program drop normname
program define normname
    args newvar oldvar
    gen `newvar' = ustrlower(ustrtrim(ustrregexra(`oldvar', "\s+", " ")))
end

/******************************************************************************
  1  RAW PULL
******************************************************************************/

* ---- 1.1  Source 1 (2013-2026) ------------------------------------------------
tempfile s1 s2 s3
local files : dir "$raw/shows" files "source1_20*.csv"
local files `"`files' "source1b_2026.csv""'
local first 1
foreach f of local files {
    quietly import delimited using `"$raw/shows/`f'"', clear varnames(1) case(lower) ///
        stringcols(_all) encoding(utf-8) bindquote(strict) maxquotedrows(unlimited)
    forvalues i = 1/7 {
        capture confirm variable judge`i'_name
        if _rc gen judge`i'_name = ""
        rename judge`i'_name j`i'
    }
    keep show_id show_name show_start class_name rider horse total_pct j?
    if !`first' append using `s1'
    quietly save `s1', replace
    local first 0
}
gen src   = "1"
gen show  = "1" + show_id + "_" + show_start
gen sname = show_name
gen date  = date(show_start, "YMD")
gen pct   = real(subinstr(total_pct, "%", "", .))
keep src show sname date class_name rider horse pct j?
quietly save `s1', replace

* ---- 1.2  Source 2 (2019-2026) ------------------------------------------------
quietly import delimited using "$raw/shows/source2_2019_2026.csv", clear ///
    varnames(1) case(lower) stringcols(_all) encoding(utf-8) bindquote(strict) maxquotedrows(unlimited)
gen src   = "2"
gen show  = "2" + show_id + "_" + year
gen sname = show_name
gen date  = date(class_date, "MDY")
gen pct   = real(total)
local k 1
foreach v in judge_b judge_c judge_e judge_h judge_m {
    rename `v' j`k'
    local ++k
}
forvalues i = 6/7 {
    gen j`i' = ""
}
keep src show sname date class_name rider horse pct j?
quietly save `s2', replace

* ---- 1.3  Source 3 (calendar years 2019-2026, one file per year) ---------------
* A few rows have a missing or 1900-01-01 date: use the show's start date there.
local f3 : dir "$raw/shows" files "source3_20*.csv"
local first 1
foreach f of local f3 {
    quietly import delimited using "$raw/shows/`f'", clear ///
        varnames(1) case(lower) stringcols(_all) encoding(utf-8) bindquote(strict) maxquotedrows(unlimited)
    keep show_id show_name date show_start total class_name rider horse judge_e judge_h judge_c judge_m judge_b
    if !`first' append using `s3'
    quietly save `s3', replace
    local first 0
}
gen src   = "3"
gen show  = "3" + show_id
gen sname = show_name
gen date2 = date(date, "YMD")
replace date2 = date(show_start, "YMD") if missing(date2) | year(date2) < 1990
drop date show_start
rename date2 date
gen pct   = real(total)
local k 1
foreach v in judge_e judge_h judge_c judge_m judge_b {
    rename `v' j`k'
    local ++k
}
forvalues i = 6/7 {
    gen j`i' = ""
}
keep src show sname date class_name rider horse pct j?
quietly save `s3', replace

* ---- 1.4  Combine; levels, tests, judges; save ---------------------------------
use `s1', clear
append using `s2' `s3'
format date %td
normname rk rider
normname cx class_name
keep if !missing(date) & rk != "" & inrange(pct, 30, 90)
foreach v of varlist j? {
    replace `v' = strtrim(`v')
}
egen nj = rownonmiss(j?), strok
gen judge1 = ""
foreach v of varlist j? {
    replace judge1 = `v' if judge1 == "" & `v' != ""
}
gen lvn = .
gen s1 = ustrregexs(1) if ustrregexm(cx, "\b(training|first|second|third|fourth)(?: level)?,?\s*(?:-\s*)?(?:test\s*)?([0-9])\b")
gen s2 = ustrregexs(2) if ustrregexm(cx, "\b(training|first|second|third|fourth)(?: level)?,?\s*(?:-\s*)?(?:test\s*)?([0-9])\b")
replace s1 = ustrregexs(1) if s1 == "" & ustrregexm(cx, "(training|first|second|third|fourth) level")
local i 0
foreach L in training first second third fourth {
    replace lvn = `i' if s1 == "`L'"
    local ++i
}
gen tn = real(s2)
gen byte fs    = ustrregexm(cx, "freestyle|musical|kur|pas de|quadrille")
gen byte youth = ustrregexm(cx, "young rider|junior|children|pony rider|developing|brentina|para|u25|16-25|young horse|intermediate (?:a|b)\b|intermediate i[ -]?[ab]\b|\b[4-7] ?y(?:ea)?r")
replace lvn = 5 if missing(lvn) & !youth & ustrregexm(cx, "prix st|\bpsg\b") & !strpos(cx, "special")
replace lvn = 7 if missing(lvn) & !youth & ustrregexm(cx, "intermediate (?:ii|2)\b|inter(?:mediaire)? ii\b")
replace lvn = 6 if missing(lvn) & !youth & ustrregexm(cx, "intermediate (?:i|1)\b|intermediaire (?:i|1)\b|inter(?:mediaire)? i\b")
replace lvn = 8 if missing(lvn) & !youth & ustrregexm(cx, "grand prix")
replace lvn = . if fs
replace tn = cond(tn == 2, 9, cond(tn == 3, 2, cond(tn == 4, 3, tn))) ///
    if lvn == 2 & date < mdy(12, 1, 2014)
gen byte mertest = (inrange(lvn, 2, 4) & inlist(tn, 2, 3)) | inrange(lvn, 5, 8)
duplicates drop rk date class_name pct horse, force
gen cy = year(date) + (month(date) >= 10)        // competition year Oct 1 - Sep 30
gen long ride = _n
drop s1 s2 fs youth rider
* Expect: about 659,400 tests in all; by competition year (all three sources)
*   2015 7,489  2019 77,522  2020 45,843  2021 85,032  2024 73,727  2025 68,872  2026 67,735
tab cy
quietly save "$data/rides.dta", replace

/******************************************************************************
  A  MOVE-UPS TO THIRD, FOURTH AND PSG, AND THE MER
******************************************************************************/
* Expect: 10,334 move-ups with the move-up in competition years 2015-2026;
*   81.4% without the MER (2nd->3rd 83%, 3rd->4th 78%, 4th->PSG 83%).
*   2025: 1,011 move-ups (947 riders), 817 without the MER.
* buildmoves: from rides in memory (rk date lvn tn pct mertest nj judge1),
* one row per rider moving up to Third, Fourth or PSG: the date of the first
* test at the new level (D), MER on record in the 8 years before (mer), tests
* at the level below before D (n_old), their median (med_old) and tests at the
* new level in the first year (n_new). Section J reuses it on half the shows.
capture program drop buildmoves
program define buildmoves
    args lo hi                              // levels moved up TO; default Third to PSG (3 5)
    if "`lo'" == "" local lo 3
    if "`hi'" == "" local hi 5
    tempfile R moves
    quietly save `R'
    clear
    quietly save `moves', emptyok
    forvalues U = `lo'/`hi' {
        local L = `U' - 1
        use `R', clear
        quietly {
        bysort rk: egen double D = min(cond(lvn == `U', date, .))
        drop if missing(D)
        by rk: egen n_old = total(lvn == `L' & date < D)
        by rk: egen above = total(lvn > `U' & !missing(lvn) & date < D)
        drop if n_old == 0 | above > 0
        by rk: egen double med_old = median(cond(lvn == `L' & date < D, pct, .))
        gen double D8 = mdy(month(D), day(D), year(D) - 8)
        replace D8 = mdy(2, 28, year(D) - 8) if missing(D8)
        gen byte pass   = lvn == `L' & date < D & date >= D8 & mertest & pct >= 63
        gen byte panel  = pass & nj >= 2
        gen byte noj    = pass & nj == 0
        gen byte single = pass & nj == 1
        bysort rk single judge1: gen byte newj = single & _n == 1
        bysort rk: egen panels = total(panel)
        by rk: egen okc = total(panel + newj + noj)
        gen byte mer = (panels >= 1 & okc >= 2) | okc >= 3
        by rk: egen npass = total(pass)
        gen byte two63 = npass >= 2            // generous: any two 63s on Tests 2/3, any judges
        by rk: egen n_new = total(lvn == `U' & date >= D & date < D + 365)
        by rk: keep if _n == 1
        keep rk D mer two63 n_new n_old med_old
        gen U = `U'
        append using `moves'
        quietly save `moves', replace
        }
    }
    use `moves', clear
    format D %td
    gen cy = year(D) + (month(D) >= 10)
end

use "$data/rides.dta", clear
keep if !missing(lvn) & inrange(cy, 2013, 2026)
keep rk date cy lvn tn pct mertest nj judge1
buildmoves
label define U 3 "2nd->3rd" 4 "3rd->4th" 5 "4th->PSG", replace
label values U U
quietly save "$data/moves.dta", replace
preserve
    keep if inrange(cy, 2015, 2026)
    gen byte nomer = !mer
    display as result "move-ups 2015-2026: " _N
    tabstat nomer n_new, by(U) stat(n mean) format(%6.3f)
    tab cy mer
restore

/******************************************************************************
  J  MARGINAL RIDERS: WHO WOULD THE MER AFFECT, AND HOW CLOSE ARE THEY?
     (marginal-riders post, charts 1_who_would_the_mer_affect, 2_how_close)
  Uses moves.dta from A. "Seen well" = 10+ tests at the level below in these
  data before the move-up (thin records make riders look like they lacked the
  MER). Typical score = median at the level below before the move-up.
  Eventing comparison typed from USEA's rule proposal: share of riders moving
  up with fewer than 6 MERs = 15% (Preliminary), 4% (Intermediate), 3% (Advanced).
******************************************************************************/
use "$data/moves.dta", clear
keep if inrange(cy, 2015, 2026)
gen byte nomer = !mer
gen byte seen  = n_old >= 10
tabstat nomer, by(U) stat(n mean) format(%6.3f)
tabstat nomer if seen, by(U) stat(n mean) format(%6.3f)
gen byte no_two63 = !two63
tabstat no_two63 if seen, by(U) stat(n mean) format(%6.3f)
* Expect: all 83% / 78% / 83%; seen well 45.5% (571) / 43.6% (622) / 49.6% (377);
*         seen well, all levels: 1,570 riders, 45.7% without the MER.
*         Generous (any two 63s on Tests 2/3, any judges), seen well: 32.7% / 31.2% / 31.8%;
*         2021-2026 move-ups only (chart 1): 34.8% (462) / 30.9% (518) / 33.2% (313).
tabstat no_two63 if seen & inrange(cy, 2021, 2026), by(U) stat(n mean) format(%6.3f)
gen byte band = cond(med_old < 60, 1, cond(med_old < 63, 2, 3)) if !missing(med_old)
label define band 1 "under 60" 2 "60 to 63" 3 "63+", replace
label values band band
tab band mer if seen, column nofreq
* Expect (seen well): with the MER 4% / 33% / 63%; without 42% / 47% / 10%.
* Kept for sections K and F.10 (computed here, not typed in):
quietly summarize nomer if seen
global SEEN = r(mean)                     // share without the MER, riders seen well (~.474)
quietly count if seen & !mer & band == 2
local near = r(N)
quietly count if seen & !mer & !missing(band)
global NEAR = `near' / r(N)               // of those, share typically at 60-63 (~.448)
display "seen well without the MER: " %5.3f $SEEN "; of them typically at 60-63: " %5.3f $NEAR
quietly save "$data/marginal.dta", replace


* J.5 FEI levels, chart 1 only (PSG -> I-1, I-1 -> I-2, I-2 -> GP). Same method;
* any test at the FEI level below counts. The money sections stay Third-PSG.
* Expect (seen well, 2015-2026 move-ups): no MER 29.4% (279) / 5.9% (68) / 42.9% (28).
*   Generous, 2021-2026 move-ups seen well: 23.2% (241) / 3.1% (64) / 23.1% (26).
use "$data/rides.dta", clear
keep if !missing(lvn) & inrange(cy, 2013, 2026)
keep rk date cy lvn tn pct mertest nj judge1
buildmoves 6 8
keep if inrange(cy, 2015, 2026)
gen byte nomer = !mer
gen byte no_two63 = !two63
gen byte seen = n_old >= 10
tabstat nomer if seen, by(U) stat(n mean) format(%6.3f)
tabstat no_two63 if seen & inrange(cy, 2021, 2026), by(U) stat(n mean) format(%6.3f)
quietly save "$data/marginal_fei.dta", replace

* J.2 How much of the shows do these data cover, and does it change the answer?
* Shows in these data by competition year vs licensed dressage competitions held
* (xwalk_competitions_per_year.csv, see FOLDERS).
* Expect (show keys in the data / shows held): 2019 604/745 (81%), 2020 340/391 (87%),
*   2021 664/727 (91%), 2022 654/715 (91%), 2023 655/734 (89%), 2024 584/708 (82%), 2025 551/717 (77%).
*   (The post's 88-93% for 2019-2023 matches show names to the calendar, done in Python.)
use "$data/rides.dta", clear
bysort cy show: keep if _n == 1
collapse (count) shows_data = ride, by(cy)
tempfile sd
quietly save `sd'
quietly import delimited using "$raw/xwalks/xwalk_competitions_per_year.csv", clear varnames(1) case(lower)
rename year cy
merge 1:1 cy using `sd', nogenerate
gen pct_covered = 100 * shows_data / held
list cy shows_data held pct_covered if inrange(cy, 2013, 2026), noobs sep(0)

* J.3 Riders seen well, by move-up year. If missing shows drove the number, it
* would fall as coverage grows. It doesn't.
* Expect: 2015-20 45.8% (277), 2021-23 43.6% (675), 2024-26 48.1% (618).
use "$data/marginal.dta", clear
keep if seen
gen grp = cond(cy <= 2020, 1, cond(cy <= 2023, 2, 3))
label define grp 1 "2015-2020" 2 "2021-2023" 3 "2024-2026", replace
label values grp grp
tabstat nomer, by(grp) stat(n mean) format(%6.3f)

* J.4 Throw away half the shows at random and redo everything (10 draws).
* Seeing half as much pushes the riders-seen-well number up by about 6 points,
* so with every show it would likely be a bit lower than ours: about 4 in 10.
* Expect (draws differ from Python's): seen well about 51% (46-55), all about 89%.
set seed 20261218
matrix H = J(10, 2, .)
forvalues k = 1/10 {
    quietly {
    use "$data/rides.dta", clear
    keep if !missing(lvn) & inrange(cy, 2013, 2026)
    keep rk date cy lvn tn pct mertest nj judge1 show
    sort show, stable
    by show: gen double u = runiform() if _n == 1
    by show: replace u = u[1]
    keep if u < 0.5
    drop u show cy
    buildmoves
    keep if inrange(cy, 2015, 2026)
    gen byte nomer = !mer
    summarize nomer, meanonly
    matrix H[`k', 2] = 100 * r(mean)
    summarize nomer if n_old >= 10, meanonly
    matrix H[`k', 1] = 100 * r(mean)
    }
}
matrix colnames H = seen_well everyone
matrix list H, format(%5.1f)

/******************************************************************************
  C  DO RIDERS COME BACK AFTER LOW SCORES?  (chart 4)
******************************************************************************/
* Show key = source + show name without years, numbers, roman numerals, "and".
* C.1 rider x show x year (2014-2025), only shows held again the next year.
* Expect: 96,918 rider-show-years. Showed again next year (same show / any show):
*   under 58 22.4/59.1  58-60 24.5/63.0  60-62 25.3/65.9  62-64 28.5/69.3
*   64-66 30.2/72.2  66+ 32.9/77.2
* C.2 same rider, same year, 2+ such shows (66,552): back to the show where they scored
*   2+ points below their own average 29.7%, about the same 32.0%, 2+ above 32.3%.
* C.3 same rider, different years (riders with 3+ years, 2014-2025; 53,340
*   rider-years): showed again next year after a worse year (2+ points below
*   own average) 60.7%, usual year 72.5%, better year 73.1%.
use "$data/rides.dta", clear
keep if !missing(lvn) & inrange(cy, 2013, 2026)
gen sk = ustrlower(sname)
replace sk = ustrregexra(sk, "\b(19|20)[0-9][0-9]\b", " ")
replace sk = subinstr(sk, "&", " and ", .)
replace sk = ustrregexra(sk, "[^a-z ]", " ")
replace sk = ustrregexra(sk, "\b(i|ii|iii|iv|v|and)\b", " ")
replace sk = strtrim(ustrregexra(sk, "\s+", " "))
replace sk = src + ":" + sk
keep rk sk cy pct
tempfile base shows rs rss
quietly save `base'
* lookup sets
preserve
    keep sk cy
    duplicates drop
    replace cy = cy - 1
    gen byte held_next = 1
    quietly save `shows'
restore
preserve
    keep rk cy
    duplicates drop
    replace cy = cy - 1
    gen byte any = 1
    quietly save `rs'
restore
collapse (mean) pct, by(rk sk cy)
preserve
    keep rk sk cy
    replace cy = cy - 1
    gen byte same = 1
    quietly save `rss'
restore
merge m:1 sk cy using `shows', keep(master match) nogen
keep if held_next == 1 & inrange(cy, 2014, 2025)
merge 1:1 rk sk cy using `rss', keep(master match) nogen
merge m:1 rk cy using `rs', keep(master match) nogen
replace same = 0 if missing(same)
replace any  = 0 if missing(any)
egen band = cut(pct), at(0 58 60 62 64 66 100) icodes
label define band 0 "under 58" 1 "58-60" 2 "60-62" 3 "62-64" 4 "64-66" 5 "66+", replace
label values band band
display as result "rider-show-years: " _N
tabstat same any, by(band) stat(mean n) format(%5.3f)
quietly save "$data/retain_show.dta", replace
* C.2 within rider-year
bysort rk cy: gen nsh = _N
keep if nsh >= 2
by rk cy: egen m = mean(pct)
gen dev = pct - m
gen db = cond(dev < -2, 1, cond(dev < 2, 2, 3))
label define db 1 "worse (2+ below own avg)" 2 "about the same" 3 "better (2+ above)", replace
label values db db
tabstat same, by(db) stat(mean n) format(%5.3f)
* C.3 rider-years
use `base', clear
collapse (mean) pct, by(rk cy)
merge 1:1 rk cy using `rs', keep(master match) nogen
rename any nxt
replace nxt = 0 if missing(nxt)
keep if inrange(cy, 2014, 2025)
bysort rk: gen ny = _N
keep if ny >= 3
by rk: egen m = mean(pct)
gen dev = pct - m
gen db = cond(dev < -2, 1, cond(dev < 2, 2, 3))
label define db2 1 "worse year" 2 "usual year" 3 "better year", replace
label values db db2
display as result "rider-years (riders with 3+ years): " _N
tabstat nxt, by(db) stat(mean n) format(%5.3f)
quietly save "$data/retain_year.dta", replace

/******************************************************************************
  D  WHAT IF SOME HELD-BACK RIDERS STOP SHOWING?  (chart 5)
******************************************************************************/
* Riders who moved up without the MER in 2025; every test they rode (any level,
* any class) in their first year up = what is at stake if they stop showing.
* Riders held back who keep showing at the lower level are NOT lost entries.
* "Like a bad year" = extra share who don't show the next year after a worse
* year than usual (C.3: 72.9% - 60.6% = 12.3 points; the post rounds to about 12 in 100).
* Show fees per test: $145 = $55 class fee + half of $180 per show (2 tests per
* show), the 2026 prices from the "What does it cost to show?" post (costtoshow).
* Expect: 773 riders; 7,003 tests in their first year up (9.06 each); 68,872
*   tests in all in 2025. Like a bad year: 11.84% quit (usual year 72.5% back).
use "$data/retain_year.dta", clear
collapse (mean) nxt, by(db)
local q_bad = 100 * (nxt[2] - nxt[1])
use "$data/moves.dta", clear
keep if cy == 2025 & mer == 0
keep rk D
local nriders = 0
bysort rk: gen byte one = _n == 1
count if one
local nriders = r(N)
drop one
tempfile nm
quietly save `nm'
use "$data/rides.dta", clear
keep rk date ride
joinby rk using `nm'
keep if date >= D & date < D + 365
duplicates drop ride, force
local ent_nomer = _N
use "$data/rides.dta", clear
count if cy == 2025
local ent_all = r(N)
clear
set obs 1
gen year = 2025
gen riders_nomer = `nriders'
gen entries_nomer_all = `ent_nomer'
gen entries_all = `ent_all'
gen q_bad = `q_bad'
gen fee_per_ride = 55 + 180 / 2
gen lost_bad = q_bad / 100 * entries_nomer_all
gen lost_bad_sh = 100 * lost_bad / entries_all
gen fees_bad = lost_bad * fee_per_ride
format lost_bad fees_bad %12.0fc
format lost_bad_sh q_bad %5.2f
list, noobs abbrev(16)
quietly save "$data/scenario.dta", replace

/******************************************************************************
  K  PART 8: HOW BIG IS THE HIT? A BAND AND SCENARIOS, SCALED TO ALL RIDES
******************************************************************************/
* Riders moving up in 2025 (any of Third, Fourth, PSG; each rider once), scaled to
* all recognized rides: USDF's published count for 2025 (73,940, competition year
* Dec 1 - Nov 30) / tests here in the same USDF year.
* Share who don't have the MER yet: LOW = USEF's FAQ (100 - 72.06 / 76.13 / 71.31%
* eligible at Third / Fourth / PSG, average 26.8%); MIDDLE = our guess with every
* show (40%); HIGH = riders we see well (47%, section J). The raw share in these
* data (about 84%) is too high: we miss shows where riders earned their MER.
* Per rider who stops: their first-year tests here (5,538 / 580 = 9.5) x $145 show
* fees; USDF dues $100; USEF dues $100 + $25 drug fee per show (about 2 tests a show).
* Expect: 947 riders moving up here, about 1,008 nationally (x1.065 = 73,940 / 69,452);
*   without the MER about 270 (USEF) / 403 / 461 (ours, 45.7%, section J). Per rider who
*   stops: 9.1 tests, about $1,314 in show fees, $100 USDF, about $213 USEF.
*   11.8% stop (bad-year quit rate, C.3): 32-55 riders, $42-72k show fees.
*   50% stop: 135-231 riders, $177-303k show fees.
quietly import delimited using "$raw/xwalks/xwalk_usdf_members_rides.csv", clear varnames(1) case(lower)
quietly summarize value if measure == "rides" & year == 2025
local nat = r(mean)
assert !missing(`nat')   // stops here if raw/xwalks/xwalk_usdf_members_rides.csv is the old copy (needs the 2025 rides row: 73,940)
use "$data/rides.dta", clear
gen uy = year(date) + (month(date) == 12)    // USDF competition year Dec 1 - Nov 30
quietly count if uy == 2025
local scale = `nat' / r(N)
global SCALE = `scale'
global PUB = `nat'
use "$data/moves.dta", clear
keep if cy == 2025
bysort rk: keep if _n == 1
local up_here = _N
local up_nat = `up_here' * `scale'
use "$data/scenario.dta", clear
local tests_per = entries_nomer_all[1] / riders_nomer[1]
local fee_r  = `tests_per' * fee_per_ride[1]
local usef_r = 100 + 25 * `tests_per' / 2
global QBAD = q_bad[1]                 // bad-year quit rate (C.3), used below and in F.10
display "riders moving up 2025: " `up_here' " here, " %6.0fc `up_nat' " nationally (scale x" %4.2f `scale' ")"
display "per rider who stops: tests " %4.1f `tests_per' ", show fees $" %6.0fc `fee_r' ", USDF $100, USEF $" %4.0f `usef_r'
preserve
clear
set obs 1
gen up_nat = `up_nat'
gen fee_r = `fee_r'
gen usef_r = `usef_r'
gen tests_per = `tests_per'
quietly save "$data/hit_band.dta", replace
restore
clear
set obs 3
gen str6 end = cond(_n == 1, "USEF", cond(_n == 2, "middle", "ours"))
gen double share = cond(_n == 1, .268, cond(_n == 2, .40, $SEEN))   // input cannot read a $global
gen affected = share * `up_nat'
expand 4
bysort end: gen double stop = cond(_n == 1, .05, cond(_n == 2, $QBAD / 100, cond(_n == 3, .25, .50)))
gen riders   = affected * stop
gen showfees = riders * `fee_r'
gen usdf     = riders * 100
gen usef     = riders * `usef_r'
format affected riders %6.0fc
format showfees usdf usef %10.0fc
sort stop share
list end affected stop riders showfees usdf usef, noobs sepby(stop) abbrev(10)
* Chasing (upper bound): riders typically at 60-63 ($NEAR, about 45% of those without the MER)
* ride about 5 extra shows (2 tests, $180 + 2 x $55 = $290 a show).
gen chase = affected * $NEAR * 5 * 290 if stop == .05
format chase %10.0fc
list end chase if stop == .05, noobs
* Expect chase: about $185k (USEF) to $316k (ours).
/******************************************************************************
  K2  PART 8 ADD-ONS: RIDERS ALREADY AT THE LEVEL, OVER TIME, REGIONALS
******************************************************************************/
* The proposed rule (DR119.15) covers riders "competing at Third Level and above",
* and riders at Regional Championships must have the MER for the level they ride.
* Uses rides.dta (1), moves.dta (A), retain_year.dta (C.3), hit_band.dta and the
* globals SEEN (J), QBAD, SCALE and PUB (K). Same prices as K and F.10.

* ---- K2.1 Usual return rate (C.3) and the 5-year multiplier --------------------
* A new group of riders moves up every year, and each would otherwise have come back
* at the usual rate, so by year 5 the yearly loss = one year's x (1 + u + ... + u^4).
* Riders already at the level are hit once; their loss fades at the same rate, so
* the 5-year TOTAL is one year's x the same multiplier.
* Expect: usual return 0.725, bad-year quit 11.84 points, 5-year multiplier 2.91.
use "$data/retain_year.dta", clear
collapse (mean) nxt, by(db)
global USUAL = nxt[2]
global ACC = 1 + $USUAL + $USUAL^2 + $USUAL^3 + $USUAL^4
display "usual return " %5.3f $USUAL "; bad-year quit " %5.2f $QBAD " points; 5-year multiplier " %4.2f $ACC

* ---- K2.2 Riders already at Third, Fourth or PSG in 2025 ------------------------
* Established at level U = rode U in 2025, and their first ride at U anywhere in
* these data was 365+ days before their first 2025 ride at U. MER on record = the
* draft rule at the level below or higher, in the 8 years before that 2025 ride.
* Seen well = 10+ tests at the level below or higher in that window. A rider at
* two levels lacks the MER if they lack it at either one.
* Expect: 1,878 riders here, about 1,999 nationally (x1.065); no MER on record
*   22.3% (seen well) to 32.2% (all); riders without it rode 6.8 tests in 2025.
tempfile est estr
clear
quietly save `est', emptyok
forvalues U = 3/5 {
    use rk date cy lvn pct mertest nj judge1 using "$data/rides.dta", clear
    keep if !missing(lvn)
    quietly {
    bysort rk: egen double first = min(cond(lvn == `U', date, .))
    by rk: egen double d0 = min(cond(lvn == `U' & cy == 2025, date, .))
    keep if !missing(d0) & d0 - first >= 365
    gen double d8 = mdy(month(d0), day(d0), year(d0) - 8)
    replace d8 = mdy(2, 28, year(d0) - 8) if missing(d8)
    gen byte win    = date < d0 & date >= d8 & lvn >= `U' - 1
    gen byte pass   = win & mertest & pct >= 63
    gen byte panel  = pass & nj >= 2
    gen byte noj    = pass & nj == 0
    gen byte single = pass & nj == 1
    bysort rk single judge1: gen byte newj = single & _n == 1
    bysort rk: egen panels = total(panel)
    by rk: egen okc = total(panel + newj + noj)
    gen byte mer = (panels >= 1 & okc >= 2) | okc >= 3
    by rk: egen n_before = total(win)
    by rk: egen double med = median(cond(date < d0 & date >= d8 & lvn == `U', pct, .))
    by rk: keep if _n == 1
    keep rk mer n_before med
    gen U = `U'
    append using `est'
    quietly save `est', replace
    }
}
use `est', clear
gen byte seen = n_before >= 10
* typical score (median at the level, 8 years before), riders seen well, one row per
* rider and level (chart 2 and the chase rows in K2.3)
gen byte band = cond(med < 60, 1, cond(med < 63, 2, 3)) if !missing(med)
label define band 1 "under 60" 2 "60 to 63" 3 "63+", replace
label values band band
tab band mer if seen, column nofreq
* Expect (seen well, rider-levels): without the MER 66.5% / 26.0% / 7.5% (358);
*   with it 7.6% / 28.3% / 64.1% (1,642).
quietly count if seen & !mer & band == 2
local nr = r(N)
quietly count if seen & !mer & !missing(band)
global NEAR_EST = `nr' / r(N)
quietly save "$data/est_levels.dta", replace
collapse (min) mer (max) seen, by(rk)
quietly count
local n_here = r(N)
local n_est = `n_here' * $SCALE
quietly summarize mer if seen
local e_lo = 1 - r(mean)
quietly summarize mer
local e_hi = 1 - r(mean)
quietly save `estr'
use rk cy using "$data/rides.dta", clear
keep if cy == 2025
gen byte one = 1
collapse (sum) n25 = one, by(rk)
merge 1:1 rk using `estr', keep(using match) nogenerate
quietly summarize n25 if !mer
local tp_est = r(mean)
display "established riders: " `n_here' " here, " %6.0fc `n_est' " nationally; no MER " %5.3f `e_lo' " (seen well) - " %5.3f `e_hi' " (all); tests in 2025 " %4.1f `tp_est'

* ---- K2.3 What riders who stop would cost, one year and over 5 years ------------
* Movers: riders moving up in 2025 (K): USEF's share (26.8%) to ours (45.7%, J), first-year
*   tests per rider (D). Established: K2.2 shares, their 2025 tests.
* Per rider who stops: tests x $145 show fees; USDF + USEF dues $200; USEF drug fee
*   $25 per show (2 tests a show); USDF test fee = FY2026 competitions revenue / rides.
* Expect (riders; show fees $k; USDF+USEF $k):
*   movers, 11.8% stop: 32-55; 42-72; 11-19        half: 135-231; 177-303; 46-78
*   established, 11.8%: 53-76; 52-75; 16-23        half: 223-322; 220-318; 68-98
*   x2.91 over 5 years: movers 11.8% USDF+USEF 32-54 a year by year 5;
*   established 11.8% 47-68 in total.
* Chase (chart 3b): riders without the MER typically at 60-63 (movers $NEAR, 47.2%;
*   established $NEAR_EST, 26.0%) ride 5 extra shows (10 tests): show fees 5 x $290,
*   USEF drug fee 5 x $25 + USDF test fee x 10. Stored as negative losses (= gains).
* Expect chase: movers 128-218 riders, +185-316 show fees, +20-34 USDF+USEF;
*   established 116-167, +168-242, +18-26.
use "$data/hit_band.dta", clear
local up = up_nat[1]
local tp_mov = tests_per[1]
quietly import delimited using "$raw/xwalks/xwalk_990_revenue_lines.csv", clear varnames(1) case(lower)
quietly summarize amount if org == "USDF" & fy == 2026 & line == "COMPETITIONS"
local usdf_t = r(mean) / $PUB
clear
input str12 group str10 stop double q
"movers"      "bad year" 0
"movers"      "half"     .5
"established" "bad year" 0
"established" "half"     .5
"movers"      "chase"    0
"established" "chase"    0
end
replace q = $QBAD / 100 if stop == "bad year"
replace q = cond(group == "movers", $NEAR, $NEAR_EST) if stop == "chase"
gen double a  = cond(group == "movers", .268 * `up', `e_lo' * `n_est')
gen double b  = cond(group == "movers", $SEEN * `up', `e_hi' * `n_est')
gen double tp = cond(group == "movers", `tp_mov', `tp_est')
gen double fee = cond(stop == "chase", -5 * 290, tp * 145)
gen double org = cond(stop == "chase", -(5 * 25 + 10 * `usdf_t'), 200 + 25 * tp / 2 + `usdf_t' * tp)
gen riders_lo = q * a
gen riders_hi = q * b
gen fees_lo_k = q * a * fee / 1000
gen fees_hi_k = q * b * fee / 1000
gen org_lo_k  = q * a * org / 1000
gen org_hi_k  = q * b * org / 1000
format riders_* fees_* org_* %6.0f
list group stop riders_lo riders_hi fees_lo_k fees_hi_k org_lo_k org_hi_k, noobs sep(0) abbrev(10)
quietly save "$data/groups.dta", replace
drop if stop == "chase"
display "over 5 years (x" %4.2f $ACC "): movers = yearly loss by year 5; established = 5-year total"
foreach v in fees_lo_k fees_hi_k org_lo_k org_hi_k {
    gen `v'5 = `v' * $ACC
}
format *_k5 %6.0f
list group stop fees_lo_k5 fees_hi_k5 org_lo_k5 org_hi_k5, noobs sep(0) abbrev(10)

* ---- K2.4 Regional Championships: who rides Third to PSG without the MER? -------
* Regionals = championship classes at shows named Great American / GAIG / USDF and
* region. Levels are read from the class name, including short names ("Reg 1 Finals:
* 3rd O", "Int I O"). Youth, para and "special" classes left out. MER on record =
* the draft rule for the level ridden, from non-championship rides in the 8 years
* before. New to the level = first ride at that level under 365 days before (these
* are already the Part 8 movers); established = everyone else.
* Money at stake: USDF's FY2026 regionals and Finals revenue lines x the share of
* rides from established riders without the MER (assumes money follows rides).
* Expect (2025-2026 seasons): 1,319 Third-PSG regionals rides, 796 riders, 20.8% new
*   to the level; regions seen 6 (2025) and 7 (2026) of 9; established no MER 4.1%
*   (seen well) to 5.2% (all), 23 and 30 riders seen -> about 29-37 a season in all 9; Third-PSG = 36.3% of regionals rides, 33.6% of
*   Finals rides; established Finals riders without the MER 2.0% (196);
*   at stake about $13.5-15.6k (0.2-0.3% of USDF revenue).
use "$data/rides.dta", clear
normname hk horse
gen sn = ustrlower(sname)
gen byte champs = ustrregexm(cx, "championship|\bch\.|\bfinals?\b|\bchamp\b") ///
    & ustrregexm(sn, "great am|gaig|usdf") & ustrregexm(sn, "region|\breg\b|\breg\.")
gen byte champ = champs & ustrregexm(cx, "gaig|great am|gr\. am|usdf|region|reg [0-9]|\brc\b") ///
    & !ustrregexm(cx, "us dressage finals|national|cblm|\bshac\b|ecrc|riders cup")
gen byte usfin = strpos(cx, "us dressage finals") | strpos(sn, "us dressage finals")
gen rl = .
gen byte excl = ustrregexm(cx, "equitation|\bseat\b|pas de|quadrille|materiale|young horse|developing|dsb|breed|in.hand|\bhack\b")
replace rl = 8 if missing(rl) & !excl & ustrregexm(cx, "grand prix|\bgp\b")
replace rl = 7 if missing(rl) & !excl & ustrregexm(cx, "\bint(?:ermediaire|ermediate|\.)? ?(?:ii|2)\b|\bi-?2\b")
replace rl = 6 if missing(rl) & !excl & ustrregexm(cx, "\bint(?:ermediaire|ermediate|\.)? ?(?:i|1)\b|\bi-?1\b")
replace rl = 5 if missing(rl) & !excl & ustrregexm(cx, "prix st|\bpsg\b|st\.? georg")
replace rl = 4 if missing(rl) & !excl & ustrregexm(cx, "fourth|\b4th\b")
replace rl = 3 if missing(rl) & !excl & ustrregexm(cx, "third|\b3rd\b")
replace rl = 2 if missing(rl) & !excl & ustrregexm(cx, "second|\b2nd\b")
replace rl = 1 if missing(rl) & !excl & ustrregexm(cx, "first|\b1st\b")
replace rl = 0 if missing(rl) & !excl & ustrregexm(cx, "training|\btr\b")
gen season = year(date)                   // regionals run Aug-Oct, inside one calendar year
tempfile allr hist reg firsts
quietly save `allr'
* Shares of Third-PSG among regionals and Finals rides with a level, 2025-2026
foreach g in champs usfin {
    quietly count if `g' & inlist(season, 2025, 2026) & !missing(rl)
    local n_`g' = r(N)
    quietly count if `g' & inlist(season, 2025, 2026) & inrange(rl, 3, 5)
    local sh_`g' = r(N) / `n_`g''
}
* first ride at each of Third, Fourth, PSG (any class)
keep if inrange(lvn, 3, 5)
collapse (min) first = date, by(rk lvn)
rename lvn U
quietly save `firsts'
* rides that can count toward the MER
use `allr', clear
keep if !missing(lvn) & !champ
keep rk date lvn pct mertest nj judge1
quietly save `hist'
* regionals rides
use `allr', clear
keep if champ & inrange(rl, 3, 8) & !ustrregexm(cx, "junior|young rider|\bjy\b|children|pony|para|special")
duplicates drop rk hk rl show, force
gen regno = ustrregexs(1) if ustrregexm(sn, "(?:region|reg)\s*([0-9])")
keep rk date rl season pct regno
rename (date rl pct) (rd U rpct)
gen long id = _n
gen double rd8 = mdy(month(rd), day(rd), year(rd) - 8)
replace rd8 = mdy(2, 28, year(rd) - 8) if missing(rd8)
quietly save `reg'
joinby rk using `hist', unmatched(master)
quietly {
gen byte win    = date < rd & date >= rd8 & lvn >= U - 1 & !missing(lvn)
gen byte pass   = win & mertest == 1 & pct >= 63 & !missing(pct)
gen byte panel  = pass & nj >= 2
gen byte noj    = pass & nj == 0
gen byte single = pass & nj == 1
bysort id single judge1: gen byte newj = single & _n == 1
collapse (sum) panels = panel noj newj n_before = win, by(id)
}
merge 1:1 id using `reg', assert(match) nogenerate
gen okc = panels + noj + newj
gen byte mer  = (panels >= 1 & okc >= 2) | okc >= 3
gen byte seen = n_before >= 10
keep if inlist(season, 2025, 2026) & inrange(U, 3, 5)
merge m:1 rk U using `firsts', keep(master match) nogenerate
gen byte new = missing(first) | rd - first < 365
quietly count
display "Third-PSG regionals rides 2025-2026: " r(N)
egen tagr = tag(rk)
quietly count if tagr
display "riders: " r(N)
tabstat new, stat(mean) format(%5.3f)
gen byte nomer = !mer
tabstat nomer, by(new) stat(n mean) format(%5.3f)
tabstat nomer if seen, by(new) stat(n mean) format(%5.3f)
quietly summarize mer if !new & seen
local r_lo = 1 - r(mean)
quietly summarize mer if !new
local r_hi = 1 - r(mean)
display "established riders at regionals without the MER: " %5.3f `r_lo' " (seen well) - " %5.3f `r_hi' " (all)"
tabstat rpct if !new, by(mer) stat(median) format(%5.2f)
* Typical score of established riders seen well at regionals (chart 2): median of all
* their tests at that level in the 8 years before the regionals ride; one row per
* rider and level (their first regionals ride there).
* Expect: without the MER 56.4% / 41.0% / 2.6% (39); with it 5.7% / 28.5% / 65.8% (775).
tempfile rs
preserve
    keep if !new & seen
    sort rk U rd id
    by rk U: keep if _n == 1
    keep id rk U rd rd8 mer
    quietly save `rs'
    use rk date lvn pct using `allr', clear
    keep if inrange(lvn, 3, 5)
    rename lvn U
    joinby rk U using `rs'
    keep if date < rd & date >= rd8
    collapse (median) med = pct (first) mer, by(id)
    gen byte band = cond(med < 60, 1, cond(med < 63, 2, 3))
    tab band mer, column nofreq
    gen byte grp = 3
    quietly save "$data/reg_scores.dta", replace
restore
tempfile e
* Riders: we see only some of the 9 regionals each season; project to all 9
* (assumes the missing regions look like the ones we see).
preserve
    egen tagreg = tag(season regno) if regno != ""
    bysort season: egen nreg = total(tagreg)
    keep if !new
    keep rk season mer nreg
    quietly save `e'
    collapse (min) mer (first) nreg, by(season rk)
    gen byte nm = !mer
    collapse (sum) nm (first) nreg, by(season)
    gen nm9 = nm * 9 / nreg
    list season nreg nm nm9, noobs
    quietly summarize nm9
    display "established riders without the MER per season, all 9 regions: " %4.0f r(mean) " (all), " %4.0f r(mean) * `r_lo' / `r_hi' " (seen-well version)"
    global REGN_HI = r(mean)
    global REGN_LO = r(mean) * `r_lo' / `r_hi'
restore
* Finals riders at Third-PSG who were established riders at regionals the same season
use `allr', clear
keep if usfin & inlist(season, 2025, 2026) & inrange(rl, 3, 5)
keep rk season
duplicates drop
joinby rk season using `e'
collapse (min) mer, by(rk season)
quietly summarize mer
local fin_hi = 1 - r(mean)
display "established Finals riders without the MER: " %5.3f `fin_hi' " (n = " r(N) ")"
* money
quietly import delimited using "$raw/xwalks/xwalk_990_revenue_lines.csv", clear varnames(1) case(lower)
quietly summarize amount if org == "USDF" & fy == 2026 & line == "REGIONAL CHAMPIONSHIPS"
local reg = r(sum)
quietly summarize amount if org == "USDF" & fy == 2026 & line == "US DRESSAGE FINALS"
local fin = r(sum)
quietly import delimited using "$raw/xwalks/xwalk_990_usef_usdf.csv", clear varnames(1) case(lower)
quietly summarize revenue if org == "USDF" & fy == 2026
local rev = r(mean)
local a_lo = `sh_champs' * `r_lo' * `reg' + `sh_usfin' * `fin_hi' * `fin'
local a_hi = `sh_champs' * `r_hi' * `reg' + `sh_usfin' * `fin_hi' * `fin'
display "Third-PSG share: regionals " %5.3f `sh_champs' ", Finals " %5.3f `sh_usfin'
display "USDF at stake: $" %7.0fc `a_lo' " - $" %7.0fc `a_hi' " (" %3.1f 100 * `a_lo' / `rev' "-" %3.1f 100 * `a_hi' / `rev' "% of revenue)"
global REG_LO = `a_lo'                    // for chart 3b (F.11)
global REG_HI = `a_hi'


global BG    "246 243 235"
global INK   "36 43 38"
global GREY  "108 111 105"
global GRID  "235 229 216"
global RULE  "227 221 208"
global GREEN "67 136 97"
global TERRA "179 94 58"
global SAND  "223 205 150"
global SRC   "Publicly posted results from select recognized shows, 2013-2026."
global GBG   `"graphregion(color("$BG") margin(l=2 r=3 t=2 b=2)) plotregion(color("$BG") lcolor(none)) legend(off)"'
capture graph set window fontface "Inter"

* ---- F.8  Marginal riders chart 1: who would the MER affect? -----------------------
* Three groups of bars: eventing (USEA's proposal), dressage observed (proposed rule,
* 2015-2026 move-ups, riders seen well) and dressage generous (any two 63s on Tests
* 2/3, any judges, 2021-2026 move-ups). No bar where fewer than 20 riders are seen well.
use "$data/marginal.dta", clear
append using "$data/marginal_fei.dta"
keep if seen
preserve
    keep if inrange(cy, 2021, 2026)
    collapse (mean) gsh = no_two63 (count) n_gen = no_two63, by(U)
    tempfile g26
    quietly save `g26'
restore
collapse (mean) obs = nomer (count) n_obs = nomer, by(U)
merge 1:1 U using `g26', nogenerate
replace n_gen = 0 if missing(n_gen)
replace gsh = . if n_gen < 20
expand 2
bysort U: gen byte grp = _n + 1                 // 2 = observed, 3 = generous
gen val = 100 * cond(grp == 2, obs, gsh)
gen nn  = cond(grp == 2, n_obs, n_gen)
gen k   = U - 2
keep U grp k val nn
tempfile dres
quietly save `dres'
clear
input byte grp byte k double val
1 1 15
1 2 4
1 3 3
end
append using `dres'
gen pos = 30 - (grp - 1) * 8 - k
gen lab = string(val, "%3.0f") + "%" if !missing(val)
replace lab = "too few riders" if missing(val)
gen labx = cond(missing(val), 0, val + 1)
label define lv 3 "Second -> Third" 4 "Third -> Fourth" 5 "Fourth -> PSG" 6 "PSG -> I-1" 7 "I-1 -> I-2" 8 "I-2 -> GP", replace
label define ev 1 "Training -> Preliminary" 2 "Preliminary -> Intermediate" 3 "Intermediate -> Advanced", replace
capture label drop pos
quietly levelsof pos, local(ps)
foreach p of local ps {
    quietly summarize grp if pos == `p', meanonly
    local g = r(mean)
    if `g' == 1 {
        quietly summarize k if pos == `p', meanonly
        local t : label ev `=r(mean)'
    }
    else {
        quietly summarize U if pos == `p', meanonly
        local t : label lv `=r(mean)'
        quietly summarize nn if pos == `p', meanonly
        local t "`t' (`=r(mean)')"
    }
    label define pos `p' "`t'", add
}
label values pos pos
twoway (bar val pos if grp == 1, horizontal barwidth(0.65) color("$SAND"))                    ///
       (bar val pos if grp == 2, horizontal barwidth(0.65) color("$GREEN"))                   ///
       (bar val pos if grp == 3, horizontal barwidth(0.65) color("$GREEN%50"))                ///
       (scatter pos labx, msymbol(none) mlabel(lab) mlabpos(3) mlabcolor("$INK") mlabsize(small)), ///
    ylabel(`ps', valuelabel angle(0) labcolor("$INK") labsize(small) noticks nogrid) yscale(lcolor(none)) ///
    ytitle("") xlabel(0(20)100, labcolor("$GREY") noticks glcolor("$GRID")) xscale(range(0 100) lcolor("$RULE")) ///
    xtitle("Riders moving up without the MER (%; riders seen well in brackets)", color("$GREY") size(small)) ///
    text(29.6 0 "EVENTING (rule started 2023)", placement(e) color("$GREY") size(small))     ///
    text(21.6 0 "DRESSAGE, observed (2015-2026)", placement(e) color("$GREY") size(small))   ///
    text(13.6 0 "DRESSAGE, generous (2021-2026)", placement(e) color("$GREY") size(small))        ///
    title(`"{fontface "Lora":Dressage's MER would affect far more riders than eventing's}"', size(vlarge) color("$INK") pos(11) justification(left)) ///
    subtitle("Share of riders moving up who did NOT already have the new MER", size(medium) color("$GREY") pos(11) justification(left)) ///
    note("Eventing: USEA's rule proposal (fewer than 6 MERs, before the rule). Dressage: riders seen well (10+ tests at the level below)." ///
         "Observed = proposed rule, 2015-2026 move-ups. Generous = any two 63%+ (Tests 2/3 below FEI), any judges, 2021-2026 move-ups; no bar under 20 riders.", size(vsmall) color("$GREY") pos(7)) ///
    legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) xsize(12.8) ysize(7.2)
quietly graph export "$figs/1_who_would_the_mer_affect.png", replace width(1920)
graph drop _all

* ---- F.9  Marginal riders chart 2: how close are they? -----------------------------
* Three plain bars, riders WITHOUT the MER, seen well: moving up (J, score at the level
* below, 2015-2026 move-ups), already at the level in 2025 (K2.2, score at that level)
* (Regionals bar dropped Dec 23 at the author's request; K2.4 still reports it.)
* Expect: moving up 42% / 47% / 10% (718); already at the level 66% / 26% / 8% (358).
use "$data/marginal.dta", clear
keep if seen & !mer & !missing(band)
gen byte grp = 1
keep grp band
tempfile cl
quietly save `cl'
use "$data/est_levels.dta", clear
keep if seen & !mer & !missing(band)
gen byte grp = 2
keep grp band
append using `cl'
quietly save `cl', replace
use `cl', clear
gen one = 1
collapse (sum) n = one, by(grp band)
bysort grp: egen tot = total(n)
gen sh = 100 * n / tot
fillin grp band
replace sh = 0 if missing(sh)
bysort grp: egen tot2 = max(tot)
sort grp band
by grp: gen double x1 = sum(sh) - sh
gen double x2 = x1 + sh
gen double xm = (x1 + x2) / 2
gen pos = 3 - grp
gen lab = string(sh, "%3.0f") + "%" if sh >= 5
replace lab = string(sh, "%3.0f") + "% 63%+" if sh < 5 & sh > 0
gen double lx = cond(sh >= 5, xm, 100)
gen double ly = cond(sh >= 5, pos, pos + 0.45)
list grp band n tot2 sh, noobs sepby(grp)
forvalues g = 1/2 {
    quietly summarize tot2 if grp == `g', meanonly
    local n`g' = r(mean)
}
label define pos 2 "Moving up (marginal riders) (`n1')" 1 "Already at the level (`n2')", replace
label values pos pos
twoway (rbar x1 x2 pos if band == 1, horizontal barwidth(0.62) color("$TERRA") lcolor("$BG"))  ///
       (rbar x1 x2 pos if band == 2, horizontal barwidth(0.62) color("$SAND") lcolor("$BG"))   ///
       (rbar x1 x2 pos if band == 3, horizontal barwidth(0.62) color("$GREEN") lcolor("$BG"))  ///
       (scatter ly lx if sh >= 5 & band != 2, msymbol(none) mlabel(lab) mlabpos(0) mlabcolor(white) mlabsize(medsmall)) ///
       (scatter ly lx if sh >= 5 & band == 2, msymbol(none) mlabel(lab) mlabpos(0) mlabcolor("$INK") mlabsize(medsmall)) ///
       (scatter ly lx if sh < 5 & sh > 0, msymbol(none) mlabel(lab) mlabpos(9) mlabcolor("$GREY") mlabsize(small)), ///
    ylabel(1/2, valuelabel angle(0) labcolor("$INK") labsize(small) noticks nogrid) yscale(range(0.4 2.6) lcolor(none)) ytitle("") ///
    xlabel(0 "0%" 20 "20%" 40 "40%" 60 "60%" 80 "80%" 100 "100%", labcolor("$GREY") noticks nogrid) xscale(range(0 100) lcolor("$RULE")) ///
    xtitle("Share of riders without the MER, by typical score: under 60% / 60-63% / 63%+ (riders seen well in brackets)", color("$GREY") size(small)) ///
    title(`"{fontface "Lora":Most riders without the MER score under 63%}"', size(vlarge) color("$INK") pos(11) justification(left)) ///
    subtitle("Typical score of riders WITHOUT the MER at Third, Fourth or PSG", size(medium) color("$GREY") pos(11) justification(left)) ///
    note("Riders seen well (10+ tests at the level below). Typical = median score. Moving up: 2015-2026, score at the level below." ///
         "Already at the level: rode it a year or more before 2025, score at that level.", size(vsmall) color("$GREY") pos(7)) ///
    legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) xsize(12.8) ysize(6.4)
quietly graph export "$figs/2_how_close.png", replace width(1920)
graph drop _all

* ---- F.10  Marginal riders chart 3: could USDF and USEF gain or lose? (section K) ----
* Dot plot: for each scenario, a dot at the low estimate (USEF's share of riders without
* the MER, 26.8%) and at the high one (ours, $SEEN), joined by a line. Chase: riders at
* 60-63 ($NEAR of those without the MER) ride 5 extra shows (10 tests): show fees 5 x $290;
* USEF drug fee 5 x $25 + USDF test fee 10 x (USDF competitions revenue FY2026 / rides).
* Stop: tests x $145; USDF + USEF dues $200 + drug fee + USDF test fees.
* Expect (USDF+USEF / show fees, $k): chase +20 to +34 / +185 to +316; chase and 11.8%
*   stop +9 to +15 / +143 to +244; 11.8% stop -11 to -19 / -42 to -72; 1 in 4 -23 to -39
*   / -89 to -151; half -46 to -78 / -177 to -303.
use "$data/hit_band.dta", clear
local up = up_nat[1]
local tp = tests_per[1]
quietly import delimited using "$raw/xwalks/xwalk_990_revenue_lines.csv", clear varnames(1) case(lower)
quietly summarize amount if org == "USDF" & fy == 2026 & line == "COMPETITIONS"
local usdf_t = r(mean) / $PUB
local l_fee = `tp' * 145
local l_org = 200 + 25 * `tp' / 2 + `usdf_t' * `tp'
local g_fee = 5 * 290
local g_org = 5 * 25 + 10 * `usdf_t'
local seenp = strtrim(string(100 * $SEEN, "%3.0f"))
local upr   = strtrim(string(round(`up', 10), "%6.0fc"))
local tpd   = strtrim(string(`tp', "%4.1f"))
local qb    = $QBAD / 100
clear
input byte row double(chase stop)
1 0 0
2 1 0
3 1 -1
4 0 -1
5 0 .25
6 0 .5
end
replace stop = `qb' if stop == -1
gen pos = 7 - row
label define sc 6 "Nothing changes" 5 "Riders near 63% show more" 4 "Some show more, 12 in 100 quit" ///
    3 "12 in 100 quit (as after a bad year)" 2 "1 in 4 quit" 1 "Half quit", replace
label values pos sc
foreach v in fee org {
    gen double `v'_lo = (chase * $NEAR * .268 * `up' * `g_`v'' - stop * .268 * `up' * `l_`v'') / 1000
    gen double `v'_hi = (chase * $NEAR * $SEEN * `up' * `g_`v'' - stop * $SEEN * `up' * `l_`v'') / 1000
    gen `v'_lab = cond(row == 1, "no change", ///
        cond(`v'_hi > 0, "+$" + string(`v'_lo, "%4.0f") + "k to +$" + string(`v'_hi, "%4.0f") + "k", ///
        "-$" + string(-`v'_lo, "%4.0f") + "k to -$" + string(-`v'_hi, "%4.0f") + "k"))
    gen `v'_lx = cond(`v'_hi > 0, max(`v'_lo, `v'_hi), min(`v'_lo, `v'_hi))
}
format fee_lo fee_hi fee_lx org_lo org_hi org_lx %6.0f
list pos org_lo org_hi fee_lo fee_hi, noobs sep(0)
foreach v in org fee {
    if "`v'" == "fee" {
        local ttl "Show fees (mostly to show managers)"
        local xl `"-300 "-\$300k" -150 "-\$150k" 0 "\$0" 150 "+\$150k" 300 "+\$300k""'
        local xr "-345 470"
        local yl "ylabel(none)"
    }
    else {
        local ttl "USDF + USEF"
        local xl `"-75 "-\$75k" -50 "-\$50k" -25 "-\$25k" 0 "\$0" 25 "+\$25k" 50 "+\$50k""'
        local xr "-92 62"
        local yl "ylabel(1/6, valuelabel angle(0) labcolor("$GREY") labsize(small) noticks nogrid)"
    }
    twoway (rspike `v'_lo `v'_hi pos if `v'_hi > 0, horizontal lcolor("$GREEN") lwidth(medthick)) ///
           (rspike `v'_lo `v'_hi pos if `v'_hi < 0, horizontal lcolor("$TERRA") lwidth(medthick)) ///
           (scatter pos `v'_lo if `v'_hi > 0, msymbol(Oh) msize(medium) mlwidth(medthick) mcolor("$GREEN"))           ///
           (scatter pos `v'_hi if `v'_hi > 0, msymbol(Oh) msize(medium) mlwidth(medthick) mcolor("$GREEN"))           ///
           (scatter pos `v'_lo if `v'_hi < 0, msymbol(Oh) msize(medium) mlwidth(medthick) mcolor("$TERRA"))           ///
           (scatter pos `v'_hi if `v'_hi < 0, msymbol(Oh) msize(medium) mlwidth(medthick) mcolor("$TERRA"))           ///
           (scatter pos `v'_lo if row == 1, msymbol(Oh) msize(medium) mlwidth(medthick) mcolor("$GREY"))              ///
           (scatter pos `v'_lx if `v'_hi > 0 | row == 1, msymbol(none) mlabel(`v'_lab) mlabpos(3) mlabcolor("$INK") mlabsize(small)) ///
           (scatter pos `v'_lx if `v'_hi < 0, msymbol(none) mlabel(`v'_lab) mlabpos(9) mlabcolor("$INK") mlabsize(small)), ///
        xline(0, lcolor("$INK")) `yl' yscale(range(0.5 6.5) lcolor(none)) ytitle("")             ///
        xlabel(`xl', labcolor("$GREY") noticks glcolor("$GRID")) xscale(range(`xr') lcolor("$RULE")) ///
        xtitle("Change per year", color("$GREY") size(small))                                     ///
        title("`ttl'", size(medsmall) color("$INK") pos(11) justification(left))                  ///
        legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) name(`v', replace) nodraw
}
graph combine org fee, cols(2) imargin(small)                                               ///
    title(`"{fontface "Lora":Riders moving up alone: under \$0.1M a year either way}"', size(vlarge) color("$INK") pos(11) justification(left) span) ///
    subtitle("What USDF and USEF (and show managers) would gain or lose each year, depending on what riders without the MER do", size(medium) color("$GREY") pos(11) justification(left) span) ///
    note("Each line runs from USEF's own share of riders without the MER (27%) to mine (`seenp'%), of about `upr' riders moving up nationally in 2025." ///
         "Stop: about `tpd' tests at \$145, USDF + USEF dues \$200, \$25 USEF drug fee per show. Chase: 5 extra shows at \$290 each. One year's riders only.", size(vsmall) color("$GREY") pos(7) span) ///
    graphregion(color("$BG")) xsize(12.8) ysize(7.2)
quietly graph export "$figs/3_how_big_the_hit.png", replace width(1920)
graph drop _all

* ---- F.11  Marginal riders chart 3b: who else could the MER reach? (K2.3, K2.4) ------
* Same look as F.10. Rows: nothing changes; riders near 63% chase (movers, already at the
* level, both); 11.8% quit; half quit; regionals (USDF+USEF panel only). Each line runs
* from the low to the high estimate (movers: USEF's share vs ours; already at the level:
* seen well vs everyone). Expect ($k, USDF+USEF / show fees): chase both +38 to +60 /
* +353 to +558; 11.8% both -27 to -42 / -94 to -147; half both -114 to -177 / -397 to -621;
* regionals -13.5 to -15.6 (USDF only).
use "$data/groups.dta", clear
keep group stop fees_lo_k fees_hi_k org_lo_k org_hi_k
foreach v in fees_lo_k fees_hi_k org_lo_k org_hi_k {
    replace `v' = -`v'
}
preserve
    collapse (sum) fees_lo_k fees_hi_k org_lo_k org_hi_k, by(stop)
    gen group = "both"
    tempfile both
    quietly save `both'
restore
append using `both'
gen sk = cond(stop == "chase", 1, cond(stop == "bad year", 2, 3))
gen gk = cond(group == "movers", 1, cond(group == "established", 2, 3))
set obs `=_N + 2'
replace sk = 0 in `=_N - 1'
replace gk = 0 in `=_N - 1'
foreach v in fees_lo_k fees_hi_k org_lo_k org_hi_k {
    replace `v' = 0 in `=_N - 1'
}
replace sk = 4 in `=_N'
replace gk = 1 in `=_N'
replace org_lo_k = -$REG_LO / 1000 in `=_N'
replace org_hi_k = -$REG_HI / 1000 in `=_N'
gen pos = cond(sk == 0, 19, cond(sk == 4, 7, 20 - ((sk - 1) * 4 + gk + 1)))
sort pos
list sk gk org_lo_k org_hi_k fees_lo_k fees_hi_k, noobs sep(0)
foreach v in org fees {
    gen `v'_lab = cond(sk == 0, "no change", cond(`v'_hi_k > 0, "+$" + string(min(`v'_lo_k, `v'_hi_k), "%4.0f") + "k to +$" + string(max(`v'_lo_k, `v'_hi_k), "%4.0f") + "k", ///
        "-$" + string(-max(`v'_lo_k, `v'_hi_k), "%4.0f") + "k to -$" + string(-min(`v'_lo_k, `v'_hi_k), "%4.0f") + "k"))
    replace `v'_lab = "" if missing(`v'_lo_k)
    gen double `v'_lx = cond(`v'_hi_k > 0, max(`v'_lo_k, `v'_hi_k), min(`v'_lo_k, `v'_hi_k))
}
label define p3b 19 "Nothing changes (nobody quits)" 18 "Near 63% show more: riders moving up" 17 "  ... riders already at the level" 16 "  ... total" ///
    14 "12 in 100 quit: riders moving up" 13 "  ... riders already at the level" 12 "  ... total" ///
    10 "Half quit: riders moving up" 9 "  ... riders already at the level" 8 "  ... total" 7 "Regionals: riders at the level who can't enter", replace
label values pos p3b
foreach v in org fees {
    if "`v'" == "fees" {
        local ttl "Show fees (mostly to show managers)"
        local xl `"-600 "-\$600k" -300 "-\$300k" 0 "\$0" 300 "+\$300k" 600 "+\$600k""'
        local xr "-900 900"
        local yl "ylabel(none)"
    }
    else {
        local ttl "USDF + USEF"
        local xl `"-200 "-\$200k" -100 "-\$100k" 0 "\$0" 100 "+\$100k""'
        local xr "-290 190"
        local yl "ylabel(19 18 17 16 14 13 12 10 9 8 7, valuelabel angle(0) labcolor("$GREY") labsize(vsmall) noticks nogrid)"
    }
    twoway (rspike `v'_lo_k `v'_hi_k pos if `v'_hi_k > 0, horizontal lcolor("$GREEN") lwidth(medthick)) ///
           (rspike `v'_lo_k `v'_hi_k pos if `v'_hi_k < 0, horizontal lcolor("$TERRA") lwidth(medthick)) ///
           (scatter pos `v'_lo_k if `v'_hi_k > 0, msymbol(Oh) msize(medium) mcolor("$GREEN") mlwidth(medthick)) ///
           (scatter pos `v'_hi_k if `v'_hi_k > 0, msymbol(Oh) msize(medium) mcolor("$GREEN") mlwidth(medthick)) ///
           (scatter pos `v'_lo_k if `v'_hi_k < 0, msymbol(Oh) msize(medium) mcolor("$TERRA") mlwidth(medthick)) ///
           (scatter pos `v'_hi_k if `v'_hi_k < 0, msymbol(Oh) msize(medium) mcolor("$TERRA") mlwidth(medthick)) ///
           (scatter pos `v'_lo_k if sk == 0, msymbol(Oh) msize(medium) mcolor("$GREY") mlwidth(medthick)) ///
           (scatter pos `v'_lx if `v'_hi_k > 0, msymbol(none) mlabel(`v'_lab) mlabpos(3) mlabcolor("$INK") mlabsize(vsmall)) ///
           (scatter pos `v'_lx if `v'_hi_k < 0 | sk == 0, msymbol(none) mlabel(`v'_lab) mlabpos(9) mlabcolor("$INK") mlabsize(vsmall)), ///
        xline(0, lcolor("$INK")) `yl' yscale(range(6.5 19.5) lcolor(none)) ytitle("")               ///
        xlabel(`xl', labcolor("$GREY") noticks glcolor("$GRID")) xscale(range(`xr') lcolor("$RULE")) ///
        xtitle("Change per year", color("$GREY") size(small))                                       ///
        title("`ttl'", size(medsmall) color("$INK") pos(11) justification(left))                    ///
        legend(off) graphregion(color("$BG")) plotregion(color("$BG") lcolor(none)) name(`v', replace) nodraw
}
local rlo = strtrim(string($REGN_LO, "%3.0f"))
local rhi = strtrim(string($REGN_HI, "%3.0f"))
graph combine org fees, cols(2) imargin(small)                                                ///
    title(`"{fontface "Lora":Quit or chase, USDF and USEF gain or lose under $200k in the first year}"', size(vlarge) color("$INK") pos(11) justification(left) span) ///
    subtitle("What USDF and USEF (and show managers) would gain or lose each year, depending on what riders without the MER do", size(medium) color("$GREY") pos(11) justification(left) span) ///
    note("Each line runs from the low to the high estimate (riders moving up: USEF's share vs mine; already at the level: riders seen well vs everyone)." ///
         "Show more: riders at 60-63% ride 5 extra shows. Regionals = USDF's regionals and Finals money (USDF only); the regionals in these data," ///
         "projected to all 9 (about `rlo'-`rhi' riders). Partly overlaps with riders who quit.", size(vsmall) color("$GREY") pos(7) span) ///
    graphregion(color("$BG")) xsize(15) ysize(10.5)
quietly graph export "$figs/3b_who_else.png", replace width(2250)
graph drop _all




log close


* ---- Copy outputs to the synced output folder ------------------------------------
* Runs AFTER the log is closed. Set syncout to a folder to copy the outputs there;
* leave it "" to skip the copy. Missing folders are created.
global syncout ""
capture program drop mkdirp
program define mkdirp
    * make a folder and any missing parent folders
    gettoken p : 0
    local p = subinstr(`"`p'"', "\", "/", .)
    local done ""
    local rest `"`p'"'
    while `"`rest'"' != "" {
        local i = strpos(`"`rest'"', "/")
        if `i' == 0 {
            local part `"`rest'"'
            local rest ""
        }
        else {
            local part = substr(`"`rest'"', 1, `i' - 1)
            local rest = substr(`"`rest'"', `i' + 1, .)
        }
        if `"`done'"' == "" local done `"`part'"'
        else local done `"`done'/`part'"'
        capture mkdir `"`done'"'
    }
end
if "$syncout" != "" {
    local stamp = string(date(c(current_date), "DMY"), "%tdCCYYNNDD")
    local dest "$syncout/${post}_`stamp'"
    local nfail 0
    foreach sub in "logs" "p45_eventing/figures" "p67_money/figures" "p8_marginal/figures" {
        quietly mkdirp `"`dest'/`sub'"'
        local files : dir "$outdir/`sub'" files "*"
        foreach f of local files {
            capture copy "$outdir/`sub'/`f'" "`dest'/`sub'/`f'", replace
            if _rc local ++nfail
        }
    }
    if `nfail' == 0 display as text "Done. Outputs copied to the synced output folder (${post}_`stamp')."
    else display as error "`nfail' file(s) could not be copied to the synced output folder. Check global syncout."
}
