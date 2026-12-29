/*==============================================================================
 10_redes1_con_2005_redes2_aparte.do
 Objetivo : [PARTE 1 = ROBUSTEZ: el principal de R1 es C1 (plan_redes 2009-13) del do-file 09, que este
            do-file NO incluye; ver DECISIONES 2026-12-29, 'Revision del do-file 10'.]
            Reune lo probado en la sesion del 2026-12-29 en un do-file ordenado y sin
            loops (cada outcome y cada especificacion se escriben a mano, repetidos).
            PARTE 1  REDES 1 con 2005 como periodo previo, siempre. Como en 2005 no hay
                     plan_redes, el tratamiento es la marca cobertura_redes de INDEC
                     (misma clasificacion en 2005 y 2013; en 2013 la marca vale 1 en 91% de
                     REDES 1, 3% de plan_redes == 0 y 25% de REDES 2/3) o la exposicion
                     provincial (proporcion de marca o de plan_redes por provincia).
            PARTE 2  REDES 2 aparte, 2009-2018 con plan_redes (2005 no se usa).
            PARTE 3  Graficos de tendencia por plan_redes y por marca.
 Inputs   : ENFR/enfr_unificada_redes.dta (salida de 02, trae 2005) y
            ENFR/enfr_analitica.dta (salida de 04, sin 2005; con outcomes nuevos de 01 e inc_ord)
 Outputs  : ENFR/10_redes1_redes2.log, ENFR/10_resultados.dta y .csv, ENFR/10_graf_*.png
 Autor    : Nicolas Garcia Balus
 Fecha    : 2026-12-29 (NO probado en Stata: se escribio sin poder correrlo; replica en Python
            en code/python_verificacion/flag_rob.py, prov_agg.py y v3.py)

 PARTE 1 (REDES 1, con 2005):
   A_DiD_marca      DiD de personas 2005-2013: celdas provincia x marca + ola; coef did.
                    Sin tendencia previa (2005 es la unica ola previa con esa marca).
   A_DDD_marca      A con triple diferencia (cobertura publica vs obra social o prepaga).
   B1_marca         Exposicion provincial = proporcion de marca (promedio 2005 y 2013),
                    event study 2005, 2013 y 2018 con base 2009: ef05 es la tendencia previa.
   B2_marca_R23     B1 + exposicion provincial a REDES 2 y 3 (q05 q13 q18). R2/R3 no operaban
                    en 2013: q13 es un placebo.
   B3_R1plan        Exposicion provincial = proporcion de REDES 1 segun plan_redes (2009-18).
   B4_R1plan_R23    B3 + exposicion a REDES 2 y 3.
 PARTE 2 (REDES 2, aparte):
   C5 R2 vs plan_redes == 0, 2013-2018 (principal) | C6 R2 vs plan 0, 2009-2013 (placebo)
   con X0, X1, IPW (ps logit por ola, ATT, trimming > 0,95) y DDD con X0 y X1.
 Estimador: reghdfe con UN solo efecto fijo absorbido (el resto como regresores: boottest
   no admite varios FE), EE agrupados por provincia y wild cluster bootstrap-t restringido
   (boottest, Rademacher). Holm sobre los outcomes primarios (m = 3 en R1, 4 en R2).

 Notas:
  - Outcomes primarios (sin seleccion por diagnostico): presion hta_dx trat_hiper_inc (R1: tres,
    porque glucemia_1a no existe en 2005) y ademas glucemia_1a en R2. Secundarios: glucemia
    (alguna vez), trat_hiper, trat_diab, dm_dx, trat_diab_inc (condicionados: descriptivos).
    Placebos: colesterol mamografia papanicolaou (mamografia solo mujeres 40+: sus filas
    de 18 y 35 coinciden con las de 40).
  - 2005: hta_dx = hipertenso y trat_hiper_inc = hipertenso x trat_hiper (definicion levemente
    distinta de la de 2009-2018; los efectos fijos de ola absorben el nivel comun).
  - No se usa el quintil de ingreso (no existe para 2005). Tampoco csdid ni DR-DiD.
  - La marca de 2005 no se puede validar a nivel de area (los codigos de area no se enlazan
    entre olas). La marca de 2009 es otra clasificacion y NO se usa.
  - Requiere reghdfe, ftools y boottest (ssc install). Si falla boottest, p_wcb queda missing
    y rc_boot lo indica. Tiempo: 410 regresiones y 662 bootstraps con 999 reps; primera corrida con $reps = 99.
==============================================================================*/

clear all
set more off

* Raiz del proyecto (unico lugar donde se define la ruta)
global root "C:/Users/NICOLASGA/OneDrive - Inter-American Development Bank Group/General - SCL_SPH_SPH_CAR/Productos de conocimiento/ESW Evaluación REDES/Bases de datos"
cd "$root"

global reps 999
global seed 123
global X1 "edad edad2 sexo2 edadsex secundario"

capture log close
log using "ENFR/10_redes1_redes2.log", replace text

capture which reghdfe
if _rc {
    display as error "Falta reghdfe (ssc install reghdfe)"
    exit 199
}
capture which ftools
if _rc {
    display as error "Falta ftools (ssc install ftools)"
    exit 199
}
capture which boottest
if _rc {
    display as error "Falta boottest (ssc install boottest)"
    exit 199
}

*------------------------------------------------------------------------------
* Programa: fila de resultados de un coeficiente (tras reghdfe)
* args: ph analisis spec edad cov y coef rc_reg
*------------------------------------------------------------------------------
capture program drop post_coef
program define post_coef
    args ph an sp edad cov y coef rcr
    if `rcr' != 0 {
        post `ph' ("`an'") ("`sp'") (`edad') ("`cov'") ("`y'") ("`coef'") (.) (.) (.) (.) (.) (.) (`rcr') (.)
        exit
    }
    local b  = _b[`coef']
    local se = _se[`coef']
    if `se' == 0 | missing(`se') {
        * coeficiente omitido por colinealidad: se deja la fila con missing y codigo -1
        post `ph' ("`an'") ("`sp'") (`edad') ("`cov'") ("`y'") ("`coef'") (.) (.) (.) (.) (.) (.) (-1) (.)
        exit
    }
    local N  = e(N)
    local G  = e(N_clust)
    local pc = 2 * ttail(`G' - 1, abs(`b' / `se'))
    local pw = .
    capture boottest `coef', reps($reps) seed($seed) cluster(provincia) weighttype(rademacher) nograph
    local rcb = _rc
    if `rcb' == 0 local pw = r(p)
    post `ph' ("`an'") ("`sp'") (`edad') ("`cov'") ("`y'") ("`coef'") (`b') (`se') (`pc') (`pw') (`N') (`G') (0) (`rcb')
end

tempname ph
postfile `ph' str3 analisis str16 spec int edad str8 cov str16 y str10 coef ///
    double(b se p_crv p_wcb) long N int G int(rc_reg rc_boot) using "ENFR/10_resultados", replace



*==============================================================================
* 0. Base comun: ENFR 2005-2018 (2005 viene de enfr_unificada_redes; 2009-2018 de enfr_analitica)
*==============================================================================
use "ENFR/enfr_unificada_redes", clear
capture destring ponderador, replace
recast int year
keep if year == 2005
keep id year provincia ponderador edad sexo secundario cobertura cobertura_redes ///
     presion hipertenso trat_hiper glucemia trat_diab colesterol mamografia papanicolaou
tempfile a2005
save `a2005'

use "ENFR/enfr_analitica", clear
capture destring ponderador, replace
recast int year
* Si falla este confirm: hay que volver a correr 01 a 04 (outcomes nuevos e inc_ord)
confirm variable hta_dx trat_hiper_inc glucemia_1a dm_dx trat_diab_inc grupo d_redes d_valida celda_cercana grupo_tipo cobertura_redes plan_redes hipertenso inc_ord
* trat_diab 2018 corregido (DECISIONES 2026-12-24) debe rondar 0,44; con la version vieja da ~0,09
summarize trat_diab if year == 2018
if r(mean) < 0.2 {
    display as error "enfr_analitica anterior a la correccion de trat_diab 2018: volver a correr 01 a 04"
    exit 459
}
append using `a2005'
tab year, missing

* Outcomes de 2005 comparables con 2009-2018
replace hta_dx = hipertenso if year == 2005
replace trat_hiper_inc = (hipertenso == 1 & trat_hiper == 1) if year == 2005 & !missing(hipertenso)

* Covariables y ponderador normalizado por ola (peso medio 1 en cada ola)
gen byte sexo2 = (sexo == 2) if !missing(sexo)
gen double edad2 = (edad / 10)^2
gen double edadsex = edad * sexo2
gen byte ok = !missing(sexo2, edad, secundario)
gen byte pub = (cobertura == 0) if inlist(cobertura, 0, 1)
bysort year: egen double mw = mean(ponderador)
gen double w = ponderador / mw
drop mw

* Marca de INDEC (solo 2005 y 2013: misma clasificacion)
gen byte flag = (cobertura_redes == 1) if inlist(year, 2005, 2013) & !missing(cobertura_redes)
quietly count if year == 2005 & !missing(flag)
if r(N) == 0 {
    display as error "cobertura_redes 2005 vacia: revisar 02_cobertura_plan_redes.do"
    exit 459
}
quietly count if year == 2013 & !missing(flag)
if r(N) == 0 {
    display as error "cobertura_redes 2013 vacia: revisar 02_cobertura_plan_redes.do"
    exit 459
}
tab year flag, row missing

* Exposicion provincial por marca: promedio ponderado de 2005 y 2013 (todas las coberturas)
gen double fnum = w * flag if inlist(year, 2005, 2013) & !missing(flag)
gen double fden = w        if inlist(year, 2005, 2013) & !missing(flag)
bysort provincia: egen double fnum_p = total(fnum)
bysort provincia: egen double fden_p = total(fden)
gen double eflag = fnum_p / fden_p
drop fnum fden fnum_p fden_p

* Exposicion provincial por plan_redes (2009-2018, cada ola pesa segun su N): REDES 1 y REDES 2+3
gen byte okp = (year >= 2009 & !missing(plan_redes))
gen double pden  = w * okp
gen double p1num = w * (plan_redes == 1) * okp
gen double p23num = w * inlist(plan_redes, 2, 3) * okp
bysort provincia: egen double pden_p   = total(pden)
bysort provincia: egen double p1num_p  = total(p1num)
bysort provincia: egen double p23num_p = total(p23num)
gen double s1  = p1num_p / pden_p
gen double s23 = p23num_p / pden_p
drop pden p1num p23num pden_p p1num_p p23num_p okp
bysort provincia: summarize eflag s1 s23 if _n == 1

* Interacciones exposicion x ola (base 2009)
gen double ef05  = eflag * (year == 2005)
gen double ef13  = eflag * (year == 2013)
gen double ef18  = eflag * (year == 2018)
gen double r105  = s1 * (year == 2005)
gen double r113  = s1 * (year == 2013)
gen double r118  = s1 * (year == 2018)
gen double q05   = s23 * (year == 2005)
gen double q13   = s23 * (year == 2013)
gen double q18   = s23 * (year == 2018)

* Variables del DiD de personas 2005-2013
gen byte post13 = (year == 2013) if inlist(year, 2005, 2013)
gen byte did  = flag * post13
gen byte did3A = did * pub
egen long cellf = group(provincia flag) if inlist(year, 2005, 2013) & !missing(flag)
egen long gyA   = group(cellf year)

* Muestras (globales con el filtro de cada analisis)
global sA18  "inlist(year, 2005, 2013) & cobertura == 0 & edad >= 18 & ok == 1 & !missing(cellf)"
global sA35  "inlist(year, 2005, 2013) & cobertura == 0 & edad >= 35 & ok == 1 & !missing(cellf)"
global sA40  "inlist(year, 2005, 2013) & cobertura == 0 & edad >= 40 & ok == 1 & !missing(cellf)"
global sA18d "inlist(year, 2005, 2013) & inlist(cobertura, 0, 1) & edad >= 18 & ok == 1 & !missing(cellf)"
global sB18  "cobertura == 0 & edad >= 18 & ok == 1 & !missing(eflag, s1, s23)"

tempfile todo
save `todo'


*==============================================================================
* PARTE 1. REDES 1 con 2005 como periodo previo
*==============================================================================

*------------------------------------------------------------------------------
* 1A. DiD de personas 2005-2013 con la marca de INDEC (coef: did)
*     Celda = provincia x marca (absorbida); ola como regresor (post13).
*------------------------------------------------------------------------------

* --- edad >= 18, sin covariables
* presion (primario)
capture quietly reghdfe presion did post13 [aw = w] if ${sA18}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 18 X0 presion did `=_rc'
* hta_dx (primario)
capture quietly reghdfe hta_dx did post13 [aw = w] if ${sA18}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 18 X0 hta_dx did `=_rc'
* trat_hiper_inc (primario)
capture quietly reghdfe trat_hiper_inc did post13 [aw = w] if ${sA18}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 18 X0 trat_hiper_inc did `=_rc'
* glucemia (secundario (medicion alguna vez))
capture quietly reghdfe glucemia did post13 [aw = w] if ${sA18}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 18 X0 glucemia did `=_rc'
* trat_hiper (secundario (condicionado))
capture quietly reghdfe trat_hiper did post13 [aw = w] if ${sA18}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 18 X0 trat_hiper did `=_rc'
* trat_diab (secundario (condicionado))
capture quietly reghdfe trat_diab did post13 [aw = w] if ${sA18}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 18 X0 trat_diab did `=_rc'
* colesterol (placebo)
capture quietly reghdfe colesterol did post13 [aw = w] if ${sA18}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 18 X0 colesterol did `=_rc'
* mamografia (placebo (mujeres 40+))
capture quietly reghdfe mamografia did post13 [aw = w] if ${sA18}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 18 X0 mamografia did `=_rc'
* papanicolaou (placebo)
capture quietly reghdfe papanicolaou did post13 [aw = w] if ${sA18}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 18 X0 papanicolaou did `=_rc'

* --- edad >= 18, con covariables X1
* presion (primario)
capture quietly reghdfe presion did post13 $X1 [aw = w] if ${sA18}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 18 X1 presion did `=_rc'
* hta_dx (primario)
capture quietly reghdfe hta_dx did post13 $X1 [aw = w] if ${sA18}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 18 X1 hta_dx did `=_rc'
* trat_hiper_inc (primario)
capture quietly reghdfe trat_hiper_inc did post13 $X1 [aw = w] if ${sA18}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 18 X1 trat_hiper_inc did `=_rc'
* glucemia (secundario (medicion alguna vez))
capture quietly reghdfe glucemia did post13 $X1 [aw = w] if ${sA18}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 18 X1 glucemia did `=_rc'
* trat_hiper (secundario (condicionado))
capture quietly reghdfe trat_hiper did post13 $X1 [aw = w] if ${sA18}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 18 X1 trat_hiper did `=_rc'
* trat_diab (secundario (condicionado))
capture quietly reghdfe trat_diab did post13 $X1 [aw = w] if ${sA18}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 18 X1 trat_diab did `=_rc'
* colesterol (placebo)
capture quietly reghdfe colesterol did post13 $X1 [aw = w] if ${sA18}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 18 X1 colesterol did `=_rc'
* mamografia (placebo (mujeres 40+))
capture quietly reghdfe mamografia did post13 $X1 [aw = w] if ${sA18}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 18 X1 mamografia did `=_rc'
* papanicolaou (placebo)
capture quietly reghdfe papanicolaou did post13 $X1 [aw = w] if ${sA18}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 18 X1 papanicolaou did `=_rc'

* --- edad >= 35, sin covariables
* presion (primario)
capture quietly reghdfe presion did post13 [aw = w] if ${sA35}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 35 X0 presion did `=_rc'
* hta_dx (primario)
capture quietly reghdfe hta_dx did post13 [aw = w] if ${sA35}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 35 X0 hta_dx did `=_rc'
* trat_hiper_inc (primario)
capture quietly reghdfe trat_hiper_inc did post13 [aw = w] if ${sA35}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 35 X0 trat_hiper_inc did `=_rc'
* glucemia (secundario (medicion alguna vez))
capture quietly reghdfe glucemia did post13 [aw = w] if ${sA35}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 35 X0 glucemia did `=_rc'
* trat_hiper (secundario (condicionado))
capture quietly reghdfe trat_hiper did post13 [aw = w] if ${sA35}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 35 X0 trat_hiper did `=_rc'
* trat_diab (secundario (condicionado))
capture quietly reghdfe trat_diab did post13 [aw = w] if ${sA35}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 35 X0 trat_diab did `=_rc'
* colesterol (placebo)
capture quietly reghdfe colesterol did post13 [aw = w] if ${sA35}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 35 X0 colesterol did `=_rc'
* mamografia (placebo (mujeres 40+))
capture quietly reghdfe mamografia did post13 [aw = w] if ${sA35}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 35 X0 mamografia did `=_rc'
* papanicolaou (placebo)
capture quietly reghdfe papanicolaou did post13 [aw = w] if ${sA35}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 35 X0 papanicolaou did `=_rc'

* --- edad >= 35, con covariables X1
* presion (primario)
capture quietly reghdfe presion did post13 $X1 [aw = w] if ${sA35}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 35 X1 presion did `=_rc'
* hta_dx (primario)
capture quietly reghdfe hta_dx did post13 $X1 [aw = w] if ${sA35}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 35 X1 hta_dx did `=_rc'
* trat_hiper_inc (primario)
capture quietly reghdfe trat_hiper_inc did post13 $X1 [aw = w] if ${sA35}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 35 X1 trat_hiper_inc did `=_rc'
* glucemia (secundario (medicion alguna vez))
capture quietly reghdfe glucemia did post13 $X1 [aw = w] if ${sA35}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 35 X1 glucemia did `=_rc'
* trat_hiper (secundario (condicionado))
capture quietly reghdfe trat_hiper did post13 $X1 [aw = w] if ${sA35}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 35 X1 trat_hiper did `=_rc'
* trat_diab (secundario (condicionado))
capture quietly reghdfe trat_diab did post13 $X1 [aw = w] if ${sA35}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 35 X1 trat_diab did `=_rc'
* colesterol (placebo)
capture quietly reghdfe colesterol did post13 $X1 [aw = w] if ${sA35}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 35 X1 colesterol did `=_rc'
* mamografia (placebo (mujeres 40+))
capture quietly reghdfe mamografia did post13 $X1 [aw = w] if ${sA35}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 35 X1 mamografia did `=_rc'
* papanicolaou (placebo)
capture quietly reghdfe papanicolaou did post13 $X1 [aw = w] if ${sA35}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 35 X1 papanicolaou did `=_rc'

* --- edad >= 40, sin covariables
* presion (primario)
capture quietly reghdfe presion did post13 [aw = w] if ${sA40}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 40 X0 presion did `=_rc'
* hta_dx (primario)
capture quietly reghdfe hta_dx did post13 [aw = w] if ${sA40}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 40 X0 hta_dx did `=_rc'
* trat_hiper_inc (primario)
capture quietly reghdfe trat_hiper_inc did post13 [aw = w] if ${sA40}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 40 X0 trat_hiper_inc did `=_rc'
* glucemia (secundario (medicion alguna vez))
capture quietly reghdfe glucemia did post13 [aw = w] if ${sA40}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 40 X0 glucemia did `=_rc'
* trat_hiper (secundario (condicionado))
capture quietly reghdfe trat_hiper did post13 [aw = w] if ${sA40}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 40 X0 trat_hiper did `=_rc'
* trat_diab (secundario (condicionado))
capture quietly reghdfe trat_diab did post13 [aw = w] if ${sA40}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 40 X0 trat_diab did `=_rc'
* colesterol (placebo)
capture quietly reghdfe colesterol did post13 [aw = w] if ${sA40}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 40 X0 colesterol did `=_rc'
* mamografia (placebo (mujeres 40+))
capture quietly reghdfe mamografia did post13 [aw = w] if ${sA40}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 40 X0 mamografia did `=_rc'
* papanicolaou (placebo)
capture quietly reghdfe papanicolaou did post13 [aw = w] if ${sA40}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 40 X0 papanicolaou did `=_rc'

* --- edad >= 40, con covariables X1
* presion (primario)
capture quietly reghdfe presion did post13 $X1 [aw = w] if ${sA40}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 40 X1 presion did `=_rc'
* hta_dx (primario)
capture quietly reghdfe hta_dx did post13 $X1 [aw = w] if ${sA40}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 40 X1 hta_dx did `=_rc'
* trat_hiper_inc (primario)
capture quietly reghdfe trat_hiper_inc did post13 $X1 [aw = w] if ${sA40}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 40 X1 trat_hiper_inc did `=_rc'
* glucemia (secundario (medicion alguna vez))
capture quietly reghdfe glucemia did post13 $X1 [aw = w] if ${sA40}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 40 X1 glucemia did `=_rc'
* trat_hiper (secundario (condicionado))
capture quietly reghdfe trat_hiper did post13 $X1 [aw = w] if ${sA40}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 40 X1 trat_hiper did `=_rc'
* trat_diab (secundario (condicionado))
capture quietly reghdfe trat_diab did post13 $X1 [aw = w] if ${sA40}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 40 X1 trat_diab did `=_rc'
* colesterol (placebo)
capture quietly reghdfe colesterol did post13 $X1 [aw = w] if ${sA40}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 40 X1 colesterol did `=_rc'
* mamografia (placebo (mujeres 40+))
capture quietly reghdfe mamografia did post13 $X1 [aw = w] if ${sA40}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 40 X1 mamografia did `=_rc'
* papanicolaou (placebo)
capture quietly reghdfe papanicolaou did post13 $X1 [aw = w] if ${sA40}, absorb(cellf) vce(cluster provincia)
post_coef `ph' R1 A_DiD_marca 40 X1 papanicolaou did `=_rc'

*------------------------------------------------------------------------------
* 1B. A con triple diferencia (coef: did3A). FE celda x ola absorbido; celda x cobertura
*     y ola x cobertura como regresores.
*------------------------------------------------------------------------------

* --- edad >= 18, sin covariables
* presion
capture quietly reghdfe presion did3A i.cellf#c.pub c.pub#c.post13 [aw = w] if ${sA18d}, absorb(gyA) vce(cluster provincia)
post_coef `ph' R1 A_DDD_marca 18 X0 presion did3A `=_rc'
* hta_dx
capture quietly reghdfe hta_dx did3A i.cellf#c.pub c.pub#c.post13 [aw = w] if ${sA18d}, absorb(gyA) vce(cluster provincia)
post_coef `ph' R1 A_DDD_marca 18 X0 hta_dx did3A `=_rc'
* trat_hiper_inc
capture quietly reghdfe trat_hiper_inc did3A i.cellf#c.pub c.pub#c.post13 [aw = w] if ${sA18d}, absorb(gyA) vce(cluster provincia)
post_coef `ph' R1 A_DDD_marca 18 X0 trat_hiper_inc did3A `=_rc'
* glucemia
capture quietly reghdfe glucemia did3A i.cellf#c.pub c.pub#c.post13 [aw = w] if ${sA18d}, absorb(gyA) vce(cluster provincia)
post_coef `ph' R1 A_DDD_marca 18 X0 glucemia did3A `=_rc'
* trat_hiper
capture quietly reghdfe trat_hiper did3A i.cellf#c.pub c.pub#c.post13 [aw = w] if ${sA18d}, absorb(gyA) vce(cluster provincia)
post_coef `ph' R1 A_DDD_marca 18 X0 trat_hiper did3A `=_rc'
* trat_diab
capture quietly reghdfe trat_diab did3A i.cellf#c.pub c.pub#c.post13 [aw = w] if ${sA18d}, absorb(gyA) vce(cluster provincia)
post_coef `ph' R1 A_DDD_marca 18 X0 trat_diab did3A `=_rc'
* colesterol
capture quietly reghdfe colesterol did3A i.cellf#c.pub c.pub#c.post13 [aw = w] if ${sA18d}, absorb(gyA) vce(cluster provincia)
post_coef `ph' R1 A_DDD_marca 18 X0 colesterol did3A `=_rc'
* mamografia
capture quietly reghdfe mamografia did3A i.cellf#c.pub c.pub#c.post13 [aw = w] if ${sA18d}, absorb(gyA) vce(cluster provincia)
post_coef `ph' R1 A_DDD_marca 18 X0 mamografia did3A `=_rc'
* papanicolaou
capture quietly reghdfe papanicolaou did3A i.cellf#c.pub c.pub#c.post13 [aw = w] if ${sA18d}, absorb(gyA) vce(cluster provincia)
post_coef `ph' R1 A_DDD_marca 18 X0 papanicolaou did3A `=_rc'

* --- edad >= 18, con covariables X1
* presion
capture quietly reghdfe presion did3A $X1 i.cellf#c.pub c.pub#c.post13 [aw = w] if ${sA18d}, absorb(gyA) vce(cluster provincia)
post_coef `ph' R1 A_DDD_marca 18 X1 presion did3A `=_rc'
* hta_dx
capture quietly reghdfe hta_dx did3A $X1 i.cellf#c.pub c.pub#c.post13 [aw = w] if ${sA18d}, absorb(gyA) vce(cluster provincia)
post_coef `ph' R1 A_DDD_marca 18 X1 hta_dx did3A `=_rc'
* trat_hiper_inc
capture quietly reghdfe trat_hiper_inc did3A $X1 i.cellf#c.pub c.pub#c.post13 [aw = w] if ${sA18d}, absorb(gyA) vce(cluster provincia)
post_coef `ph' R1 A_DDD_marca 18 X1 trat_hiper_inc did3A `=_rc'
* glucemia
capture quietly reghdfe glucemia did3A $X1 i.cellf#c.pub c.pub#c.post13 [aw = w] if ${sA18d}, absorb(gyA) vce(cluster provincia)
post_coef `ph' R1 A_DDD_marca 18 X1 glucemia did3A `=_rc'
* trat_hiper
capture quietly reghdfe trat_hiper did3A $X1 i.cellf#c.pub c.pub#c.post13 [aw = w] if ${sA18d}, absorb(gyA) vce(cluster provincia)
post_coef `ph' R1 A_DDD_marca 18 X1 trat_hiper did3A `=_rc'
* trat_diab
capture quietly reghdfe trat_diab did3A $X1 i.cellf#c.pub c.pub#c.post13 [aw = w] if ${sA18d}, absorb(gyA) vce(cluster provincia)
post_coef `ph' R1 A_DDD_marca 18 X1 trat_diab did3A `=_rc'
* colesterol
capture quietly reghdfe colesterol did3A $X1 i.cellf#c.pub c.pub#c.post13 [aw = w] if ${sA18d}, absorb(gyA) vce(cluster provincia)
post_coef `ph' R1 A_DDD_marca 18 X1 colesterol did3A `=_rc'
* mamografia
capture quietly reghdfe mamografia did3A $X1 i.cellf#c.pub c.pub#c.post13 [aw = w] if ${sA18d}, absorb(gyA) vce(cluster provincia)
post_coef `ph' R1 A_DDD_marca 18 X1 mamografia did3A `=_rc'
* papanicolaou
capture quietly reghdfe papanicolaou did3A $X1 i.cellf#c.pub c.pub#c.post13 [aw = w] if ${sA18d}, absorb(gyA) vce(cluster provincia)
post_coef `ph' R1 A_DDD_marca 18 X1 papanicolaou did3A `=_rc'

*------------------------------------------------------------------------------
* 1C. Event study provincial con la marca (B1): ef05 = tendencia previa 2005 vs 2009
*------------------------------------------------------------------------------

* --- edad >= 18, sin covariables
* presion
capture quietly reghdfe presion ef05 ef13 ef18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B1_marca 18 X0 presion ef05 `rcr'
post_coef `ph' R1 B1_marca 18 X0 presion ef13 `rcr'
post_coef `ph' R1 B1_marca 18 X0 presion ef18 `rcr'
* hta_dx
capture quietly reghdfe hta_dx ef05 ef13 ef18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B1_marca 18 X0 hta_dx ef05 `rcr'
post_coef `ph' R1 B1_marca 18 X0 hta_dx ef13 `rcr'
post_coef `ph' R1 B1_marca 18 X0 hta_dx ef18 `rcr'
* trat_hiper_inc
capture quietly reghdfe trat_hiper_inc ef05 ef13 ef18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B1_marca 18 X0 trat_hiper_inc ef05 `rcr'
post_coef `ph' R1 B1_marca 18 X0 trat_hiper_inc ef13 `rcr'
post_coef `ph' R1 B1_marca 18 X0 trat_hiper_inc ef18 `rcr'
* glucemia
capture quietly reghdfe glucemia ef05 ef13 ef18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B1_marca 18 X0 glucemia ef05 `rcr'
post_coef `ph' R1 B1_marca 18 X0 glucemia ef13 `rcr'
post_coef `ph' R1 B1_marca 18 X0 glucemia ef18 `rcr'
* trat_hiper
capture quietly reghdfe trat_hiper ef05 ef13 ef18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B1_marca 18 X0 trat_hiper ef05 `rcr'
post_coef `ph' R1 B1_marca 18 X0 trat_hiper ef13 `rcr'
post_coef `ph' R1 B1_marca 18 X0 trat_hiper ef18 `rcr'
* trat_diab
capture quietly reghdfe trat_diab ef05 ef13 ef18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B1_marca 18 X0 trat_diab ef05 `rcr'
post_coef `ph' R1 B1_marca 18 X0 trat_diab ef13 `rcr'
post_coef `ph' R1 B1_marca 18 X0 trat_diab ef18 `rcr'
* colesterol
capture quietly reghdfe colesterol ef05 ef13 ef18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B1_marca 18 X0 colesterol ef05 `rcr'
post_coef `ph' R1 B1_marca 18 X0 colesterol ef13 `rcr'
post_coef `ph' R1 B1_marca 18 X0 colesterol ef18 `rcr'
* mamografia
capture quietly reghdfe mamografia ef05 ef13 ef18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B1_marca 18 X0 mamografia ef05 `rcr'
post_coef `ph' R1 B1_marca 18 X0 mamografia ef13 `rcr'
post_coef `ph' R1 B1_marca 18 X0 mamografia ef18 `rcr'
* papanicolaou
capture quietly reghdfe papanicolaou ef05 ef13 ef18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B1_marca 18 X0 papanicolaou ef05 `rcr'
post_coef `ph' R1 B1_marca 18 X0 papanicolaou ef13 `rcr'
post_coef `ph' R1 B1_marca 18 X0 papanicolaou ef18 `rcr'

* --- edad >= 18, con covariables X1
* presion
capture quietly reghdfe presion ef05 ef13 ef18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B1_marca 18 X1 presion ef05 `rcr'
post_coef `ph' R1 B1_marca 18 X1 presion ef13 `rcr'
post_coef `ph' R1 B1_marca 18 X1 presion ef18 `rcr'
* hta_dx
capture quietly reghdfe hta_dx ef05 ef13 ef18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B1_marca 18 X1 hta_dx ef05 `rcr'
post_coef `ph' R1 B1_marca 18 X1 hta_dx ef13 `rcr'
post_coef `ph' R1 B1_marca 18 X1 hta_dx ef18 `rcr'
* trat_hiper_inc
capture quietly reghdfe trat_hiper_inc ef05 ef13 ef18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B1_marca 18 X1 trat_hiper_inc ef05 `rcr'
post_coef `ph' R1 B1_marca 18 X1 trat_hiper_inc ef13 `rcr'
post_coef `ph' R1 B1_marca 18 X1 trat_hiper_inc ef18 `rcr'
* glucemia
capture quietly reghdfe glucemia ef05 ef13 ef18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B1_marca 18 X1 glucemia ef05 `rcr'
post_coef `ph' R1 B1_marca 18 X1 glucemia ef13 `rcr'
post_coef `ph' R1 B1_marca 18 X1 glucemia ef18 `rcr'
* trat_hiper
capture quietly reghdfe trat_hiper ef05 ef13 ef18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B1_marca 18 X1 trat_hiper ef05 `rcr'
post_coef `ph' R1 B1_marca 18 X1 trat_hiper ef13 `rcr'
post_coef `ph' R1 B1_marca 18 X1 trat_hiper ef18 `rcr'
* trat_diab
capture quietly reghdfe trat_diab ef05 ef13 ef18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B1_marca 18 X1 trat_diab ef05 `rcr'
post_coef `ph' R1 B1_marca 18 X1 trat_diab ef13 `rcr'
post_coef `ph' R1 B1_marca 18 X1 trat_diab ef18 `rcr'
* colesterol
capture quietly reghdfe colesterol ef05 ef13 ef18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B1_marca 18 X1 colesterol ef05 `rcr'
post_coef `ph' R1 B1_marca 18 X1 colesterol ef13 `rcr'
post_coef `ph' R1 B1_marca 18 X1 colesterol ef18 `rcr'
* mamografia
capture quietly reghdfe mamografia ef05 ef13 ef18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B1_marca 18 X1 mamografia ef05 `rcr'
post_coef `ph' R1 B1_marca 18 X1 mamografia ef13 `rcr'
post_coef `ph' R1 B1_marca 18 X1 mamografia ef18 `rcr'
* papanicolaou
capture quietly reghdfe papanicolaou ef05 ef13 ef18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B1_marca 18 X1 papanicolaou ef05 `rcr'
post_coef `ph' R1 B1_marca 18 X1 papanicolaou ef13 `rcr'
post_coef `ph' R1 B1_marca 18 X1 papanicolaou ef18 `rcr'

*------------------------------------------------------------------------------
* 1D. B1 + exposicion a REDES 2 y 3 (B2): q13 es placebo (R2/R3 no operaban en 2013)
*------------------------------------------------------------------------------

* --- edad >= 18, sin covariables
* presion
capture quietly reghdfe presion ef05 ef13 ef18 q05 q13 q18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B2_marca_R23 18 X0 presion ef05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 presion ef13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 presion ef18 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 presion q05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 presion q13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 presion q18 `rcr'
* hta_dx
capture quietly reghdfe hta_dx ef05 ef13 ef18 q05 q13 q18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B2_marca_R23 18 X0 hta_dx ef05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 hta_dx ef13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 hta_dx ef18 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 hta_dx q05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 hta_dx q13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 hta_dx q18 `rcr'
* trat_hiper_inc
capture quietly reghdfe trat_hiper_inc ef05 ef13 ef18 q05 q13 q18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B2_marca_R23 18 X0 trat_hiper_inc ef05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 trat_hiper_inc ef13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 trat_hiper_inc ef18 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 trat_hiper_inc q05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 trat_hiper_inc q13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 trat_hiper_inc q18 `rcr'
* glucemia
capture quietly reghdfe glucemia ef05 ef13 ef18 q05 q13 q18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B2_marca_R23 18 X0 glucemia ef05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 glucemia ef13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 glucemia ef18 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 glucemia q05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 glucemia q13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 glucemia q18 `rcr'
* trat_hiper
capture quietly reghdfe trat_hiper ef05 ef13 ef18 q05 q13 q18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B2_marca_R23 18 X0 trat_hiper ef05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 trat_hiper ef13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 trat_hiper ef18 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 trat_hiper q05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 trat_hiper q13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 trat_hiper q18 `rcr'
* trat_diab
capture quietly reghdfe trat_diab ef05 ef13 ef18 q05 q13 q18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B2_marca_R23 18 X0 trat_diab ef05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 trat_diab ef13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 trat_diab ef18 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 trat_diab q05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 trat_diab q13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 trat_diab q18 `rcr'
* colesterol
capture quietly reghdfe colesterol ef05 ef13 ef18 q05 q13 q18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B2_marca_R23 18 X0 colesterol ef05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 colesterol ef13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 colesterol ef18 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 colesterol q05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 colesterol q13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 colesterol q18 `rcr'
* mamografia
capture quietly reghdfe mamografia ef05 ef13 ef18 q05 q13 q18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B2_marca_R23 18 X0 mamografia ef05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 mamografia ef13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 mamografia ef18 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 mamografia q05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 mamografia q13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 mamografia q18 `rcr'
* papanicolaou
capture quietly reghdfe papanicolaou ef05 ef13 ef18 q05 q13 q18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B2_marca_R23 18 X0 papanicolaou ef05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 papanicolaou ef13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 papanicolaou ef18 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 papanicolaou q05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 papanicolaou q13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X0 papanicolaou q18 `rcr'

* --- edad >= 18, con covariables X1
* presion
capture quietly reghdfe presion ef05 ef13 ef18 q05 q13 q18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B2_marca_R23 18 X1 presion ef05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 presion ef13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 presion ef18 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 presion q05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 presion q13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 presion q18 `rcr'
* hta_dx
capture quietly reghdfe hta_dx ef05 ef13 ef18 q05 q13 q18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B2_marca_R23 18 X1 hta_dx ef05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 hta_dx ef13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 hta_dx ef18 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 hta_dx q05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 hta_dx q13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 hta_dx q18 `rcr'
* trat_hiper_inc
capture quietly reghdfe trat_hiper_inc ef05 ef13 ef18 q05 q13 q18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B2_marca_R23 18 X1 trat_hiper_inc ef05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 trat_hiper_inc ef13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 trat_hiper_inc ef18 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 trat_hiper_inc q05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 trat_hiper_inc q13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 trat_hiper_inc q18 `rcr'
* glucemia
capture quietly reghdfe glucemia ef05 ef13 ef18 q05 q13 q18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B2_marca_R23 18 X1 glucemia ef05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 glucemia ef13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 glucemia ef18 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 glucemia q05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 glucemia q13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 glucemia q18 `rcr'
* trat_hiper
capture quietly reghdfe trat_hiper ef05 ef13 ef18 q05 q13 q18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B2_marca_R23 18 X1 trat_hiper ef05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 trat_hiper ef13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 trat_hiper ef18 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 trat_hiper q05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 trat_hiper q13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 trat_hiper q18 `rcr'
* trat_diab
capture quietly reghdfe trat_diab ef05 ef13 ef18 q05 q13 q18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B2_marca_R23 18 X1 trat_diab ef05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 trat_diab ef13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 trat_diab ef18 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 trat_diab q05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 trat_diab q13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 trat_diab q18 `rcr'
* colesterol
capture quietly reghdfe colesterol ef05 ef13 ef18 q05 q13 q18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B2_marca_R23 18 X1 colesterol ef05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 colesterol ef13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 colesterol ef18 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 colesterol q05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 colesterol q13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 colesterol q18 `rcr'
* mamografia
capture quietly reghdfe mamografia ef05 ef13 ef18 q05 q13 q18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B2_marca_R23 18 X1 mamografia ef05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 mamografia ef13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 mamografia ef18 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 mamografia q05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 mamografia q13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 mamografia q18 `rcr'
* papanicolaou
capture quietly reghdfe papanicolaou ef05 ef13 ef18 q05 q13 q18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B2_marca_R23 18 X1 papanicolaou ef05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 papanicolaou ef13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 papanicolaou ef18 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 papanicolaou q05 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 papanicolaou q13 `rcr'
post_coef `ph' R1 B2_marca_R23 18 X1 papanicolaou q18 `rcr'

*------------------------------------------------------------------------------
* 1E. Event study provincial con la proporcion de REDES 1 de plan_redes (B3)
*------------------------------------------------------------------------------

* --- edad >= 18, sin covariables
* presion
capture quietly reghdfe presion r105 r113 r118 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B3_R1plan 18 X0 presion r105 `rcr'
post_coef `ph' R1 B3_R1plan 18 X0 presion r113 `rcr'
post_coef `ph' R1 B3_R1plan 18 X0 presion r118 `rcr'
* hta_dx
capture quietly reghdfe hta_dx r105 r113 r118 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B3_R1plan 18 X0 hta_dx r105 `rcr'
post_coef `ph' R1 B3_R1plan 18 X0 hta_dx r113 `rcr'
post_coef `ph' R1 B3_R1plan 18 X0 hta_dx r118 `rcr'
* trat_hiper_inc
capture quietly reghdfe trat_hiper_inc r105 r113 r118 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B3_R1plan 18 X0 trat_hiper_inc r105 `rcr'
post_coef `ph' R1 B3_R1plan 18 X0 trat_hiper_inc r113 `rcr'
post_coef `ph' R1 B3_R1plan 18 X0 trat_hiper_inc r118 `rcr'
* glucemia
capture quietly reghdfe glucemia r105 r113 r118 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B3_R1plan 18 X0 glucemia r105 `rcr'
post_coef `ph' R1 B3_R1plan 18 X0 glucemia r113 `rcr'
post_coef `ph' R1 B3_R1plan 18 X0 glucemia r118 `rcr'
* trat_hiper
capture quietly reghdfe trat_hiper r105 r113 r118 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B3_R1plan 18 X0 trat_hiper r105 `rcr'
post_coef `ph' R1 B3_R1plan 18 X0 trat_hiper r113 `rcr'
post_coef `ph' R1 B3_R1plan 18 X0 trat_hiper r118 `rcr'
* trat_diab
capture quietly reghdfe trat_diab r105 r113 r118 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B3_R1plan 18 X0 trat_diab r105 `rcr'
post_coef `ph' R1 B3_R1plan 18 X0 trat_diab r113 `rcr'
post_coef `ph' R1 B3_R1plan 18 X0 trat_diab r118 `rcr'
* colesterol
capture quietly reghdfe colesterol r105 r113 r118 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B3_R1plan 18 X0 colesterol r105 `rcr'
post_coef `ph' R1 B3_R1plan 18 X0 colesterol r113 `rcr'
post_coef `ph' R1 B3_R1plan 18 X0 colesterol r118 `rcr'
* mamografia
capture quietly reghdfe mamografia r105 r113 r118 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B3_R1plan 18 X0 mamografia r105 `rcr'
post_coef `ph' R1 B3_R1plan 18 X0 mamografia r113 `rcr'
post_coef `ph' R1 B3_R1plan 18 X0 mamografia r118 `rcr'
* papanicolaou
capture quietly reghdfe papanicolaou r105 r113 r118 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B3_R1plan 18 X0 papanicolaou r105 `rcr'
post_coef `ph' R1 B3_R1plan 18 X0 papanicolaou r113 `rcr'
post_coef `ph' R1 B3_R1plan 18 X0 papanicolaou r118 `rcr'

* --- edad >= 18, con covariables X1
* presion
capture quietly reghdfe presion r105 r113 r118 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B3_R1plan 18 X1 presion r105 `rcr'
post_coef `ph' R1 B3_R1plan 18 X1 presion r113 `rcr'
post_coef `ph' R1 B3_R1plan 18 X1 presion r118 `rcr'
* hta_dx
capture quietly reghdfe hta_dx r105 r113 r118 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B3_R1plan 18 X1 hta_dx r105 `rcr'
post_coef `ph' R1 B3_R1plan 18 X1 hta_dx r113 `rcr'
post_coef `ph' R1 B3_R1plan 18 X1 hta_dx r118 `rcr'
* trat_hiper_inc
capture quietly reghdfe trat_hiper_inc r105 r113 r118 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B3_R1plan 18 X1 trat_hiper_inc r105 `rcr'
post_coef `ph' R1 B3_R1plan 18 X1 trat_hiper_inc r113 `rcr'
post_coef `ph' R1 B3_R1plan 18 X1 trat_hiper_inc r118 `rcr'
* glucemia
capture quietly reghdfe glucemia r105 r113 r118 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B3_R1plan 18 X1 glucemia r105 `rcr'
post_coef `ph' R1 B3_R1plan 18 X1 glucemia r113 `rcr'
post_coef `ph' R1 B3_R1plan 18 X1 glucemia r118 `rcr'
* trat_hiper
capture quietly reghdfe trat_hiper r105 r113 r118 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B3_R1plan 18 X1 trat_hiper r105 `rcr'
post_coef `ph' R1 B3_R1plan 18 X1 trat_hiper r113 `rcr'
post_coef `ph' R1 B3_R1plan 18 X1 trat_hiper r118 `rcr'
* trat_diab
capture quietly reghdfe trat_diab r105 r113 r118 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B3_R1plan 18 X1 trat_diab r105 `rcr'
post_coef `ph' R1 B3_R1plan 18 X1 trat_diab r113 `rcr'
post_coef `ph' R1 B3_R1plan 18 X1 trat_diab r118 `rcr'
* colesterol
capture quietly reghdfe colesterol r105 r113 r118 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B3_R1plan 18 X1 colesterol r105 `rcr'
post_coef `ph' R1 B3_R1plan 18 X1 colesterol r113 `rcr'
post_coef `ph' R1 B3_R1plan 18 X1 colesterol r118 `rcr'
* mamografia
capture quietly reghdfe mamografia r105 r113 r118 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B3_R1plan 18 X1 mamografia r105 `rcr'
post_coef `ph' R1 B3_R1plan 18 X1 mamografia r113 `rcr'
post_coef `ph' R1 B3_R1plan 18 X1 mamografia r118 `rcr'
* papanicolaou
capture quietly reghdfe papanicolaou r105 r113 r118 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B3_R1plan 18 X1 papanicolaou r105 `rcr'
post_coef `ph' R1 B3_R1plan 18 X1 papanicolaou r113 `rcr'
post_coef `ph' R1 B3_R1plan 18 X1 papanicolaou r118 `rcr'

*------------------------------------------------------------------------------
* 1F. B3 + exposicion a REDES 2 y 3 (B4)
*------------------------------------------------------------------------------

* --- edad >= 18, sin covariables
* presion
capture quietly reghdfe presion r105 r113 r118 q05 q13 q18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B4_R1plan_R23 18 X0 presion r105 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 presion r113 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 presion r118 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 presion q05 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 presion q13 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 presion q18 `rcr'
* hta_dx
capture quietly reghdfe hta_dx r105 r113 r118 q05 q13 q18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B4_R1plan_R23 18 X0 hta_dx r105 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 hta_dx r113 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 hta_dx r118 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 hta_dx q05 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 hta_dx q13 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 hta_dx q18 `rcr'
* trat_hiper_inc
capture quietly reghdfe trat_hiper_inc r105 r113 r118 q05 q13 q18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B4_R1plan_R23 18 X0 trat_hiper_inc r105 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 trat_hiper_inc r113 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 trat_hiper_inc r118 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 trat_hiper_inc q05 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 trat_hiper_inc q13 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 trat_hiper_inc q18 `rcr'
* glucemia
capture quietly reghdfe glucemia r105 r113 r118 q05 q13 q18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B4_R1plan_R23 18 X0 glucemia r105 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 glucemia r113 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 glucemia r118 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 glucemia q05 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 glucemia q13 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 glucemia q18 `rcr'
* trat_hiper
capture quietly reghdfe trat_hiper r105 r113 r118 q05 q13 q18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B4_R1plan_R23 18 X0 trat_hiper r105 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 trat_hiper r113 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 trat_hiper r118 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 trat_hiper q05 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 trat_hiper q13 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 trat_hiper q18 `rcr'
* trat_diab
capture quietly reghdfe trat_diab r105 r113 r118 q05 q13 q18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B4_R1plan_R23 18 X0 trat_diab r105 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 trat_diab r113 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 trat_diab r118 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 trat_diab q05 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 trat_diab q13 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 trat_diab q18 `rcr'
* colesterol
capture quietly reghdfe colesterol r105 r113 r118 q05 q13 q18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B4_R1plan_R23 18 X0 colesterol r105 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 colesterol r113 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 colesterol r118 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 colesterol q05 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 colesterol q13 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 colesterol q18 `rcr'
* mamografia
capture quietly reghdfe mamografia r105 r113 r118 q05 q13 q18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B4_R1plan_R23 18 X0 mamografia r105 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 mamografia r113 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 mamografia r118 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 mamografia q05 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 mamografia q13 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 mamografia q18 `rcr'
* papanicolaou
capture quietly reghdfe papanicolaou r105 r113 r118 q05 q13 q18 i.year [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B4_R1plan_R23 18 X0 papanicolaou r105 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 papanicolaou r113 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 papanicolaou r118 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 papanicolaou q05 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 papanicolaou q13 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X0 papanicolaou q18 `rcr'

* --- edad >= 18, con covariables X1
* presion
capture quietly reghdfe presion r105 r113 r118 q05 q13 q18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B4_R1plan_R23 18 X1 presion r105 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 presion r113 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 presion r118 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 presion q05 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 presion q13 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 presion q18 `rcr'
* hta_dx
capture quietly reghdfe hta_dx r105 r113 r118 q05 q13 q18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B4_R1plan_R23 18 X1 hta_dx r105 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 hta_dx r113 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 hta_dx r118 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 hta_dx q05 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 hta_dx q13 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 hta_dx q18 `rcr'
* trat_hiper_inc
capture quietly reghdfe trat_hiper_inc r105 r113 r118 q05 q13 q18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B4_R1plan_R23 18 X1 trat_hiper_inc r105 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 trat_hiper_inc r113 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 trat_hiper_inc r118 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 trat_hiper_inc q05 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 trat_hiper_inc q13 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 trat_hiper_inc q18 `rcr'
* glucemia
capture quietly reghdfe glucemia r105 r113 r118 q05 q13 q18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B4_R1plan_R23 18 X1 glucemia r105 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 glucemia r113 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 glucemia r118 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 glucemia q05 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 glucemia q13 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 glucemia q18 `rcr'
* trat_hiper
capture quietly reghdfe trat_hiper r105 r113 r118 q05 q13 q18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B4_R1plan_R23 18 X1 trat_hiper r105 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 trat_hiper r113 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 trat_hiper r118 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 trat_hiper q05 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 trat_hiper q13 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 trat_hiper q18 `rcr'
* trat_diab
capture quietly reghdfe trat_diab r105 r113 r118 q05 q13 q18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B4_R1plan_R23 18 X1 trat_diab r105 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 trat_diab r113 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 trat_diab r118 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 trat_diab q05 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 trat_diab q13 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 trat_diab q18 `rcr'
* colesterol
capture quietly reghdfe colesterol r105 r113 r118 q05 q13 q18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B4_R1plan_R23 18 X1 colesterol r105 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 colesterol r113 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 colesterol r118 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 colesterol q05 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 colesterol q13 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 colesterol q18 `rcr'
* mamografia
capture quietly reghdfe mamografia r105 r113 r118 q05 q13 q18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B4_R1plan_R23 18 X1 mamografia r105 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 mamografia r113 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 mamografia r118 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 mamografia q05 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 mamografia q13 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 mamografia q18 `rcr'
* papanicolaou
capture quietly reghdfe papanicolaou r105 r113 r118 q05 q13 q18 i.year $X1 [aw = w] if ${sB18}, absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 B4_R1plan_R23 18 X1 papanicolaou r105 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 papanicolaou r113 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 papanicolaou r118 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 papanicolaou q05 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 papanicolaou q13 `rcr'
post_coef `ph' R1 B4_R1plan_R23 18 X1 papanicolaou q18 `rcr'

*==============================================================================
* 1G. Event study "varying" con 2005 (cada ola contra la inmediata anterior; X0 y X1)
*     ev1 = exposicion por marca x post; ev2 = exposicion a REDES 2 y 3 x post (placebo en 2013).
*     Pares: 0509 (previo), 0913 (entrada de R1) y 1318. FE de provincia absorbido; postv como regresor.
*==============================================================================

* --- par 2005->2009
use `todo', clear
keep if inlist(year, 2005, 2009) & cobertura == 0 & edad >= 18 & ok == 1 & !missing(eflag, s23)
gen byte postv = (year == 2009)
gen double ev1 = eflag * postv
gen double ev2 = s23 * postv
* X0
capture quietly reghdfe presion ev1 postv [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_0509 18 X0 presion ev1 `=_rc'
capture quietly reghdfe presion ev1 ev2 postv [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_0509 18 X0 presion ev1 `rcr'
post_coef `ph' R1 V2_0509 18 X0 presion ev2 `rcr'
capture quietly reghdfe hta_dx ev1 postv [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_0509 18 X0 hta_dx ev1 `=_rc'
capture quietly reghdfe hta_dx ev1 ev2 postv [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_0509 18 X0 hta_dx ev1 `rcr'
post_coef `ph' R1 V2_0509 18 X0 hta_dx ev2 `rcr'
capture quietly reghdfe trat_hiper_inc ev1 postv [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_0509 18 X0 trat_hiper_inc ev1 `=_rc'
capture quietly reghdfe trat_hiper_inc ev1 ev2 postv [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_0509 18 X0 trat_hiper_inc ev1 `rcr'
post_coef `ph' R1 V2_0509 18 X0 trat_hiper_inc ev2 `rcr'
capture quietly reghdfe trat_diab ev1 postv [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_0509 18 X0 trat_diab ev1 `=_rc'
capture quietly reghdfe trat_diab ev1 ev2 postv [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_0509 18 X0 trat_diab ev1 `rcr'
post_coef `ph' R1 V2_0509 18 X0 trat_diab ev2 `rcr'
capture quietly reghdfe colesterol ev1 postv [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_0509 18 X0 colesterol ev1 `=_rc'
capture quietly reghdfe colesterol ev1 ev2 postv [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_0509 18 X0 colesterol ev1 `rcr'
post_coef `ph' R1 V2_0509 18 X0 colesterol ev2 `rcr'
* X1
capture quietly reghdfe presion ev1 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_0509 18 X1 presion ev1 `=_rc'
capture quietly reghdfe presion ev1 ev2 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_0509 18 X1 presion ev1 `rcr'
post_coef `ph' R1 V2_0509 18 X1 presion ev2 `rcr'
capture quietly reghdfe hta_dx ev1 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_0509 18 X1 hta_dx ev1 `=_rc'
capture quietly reghdfe hta_dx ev1 ev2 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_0509 18 X1 hta_dx ev1 `rcr'
post_coef `ph' R1 V2_0509 18 X1 hta_dx ev2 `rcr'
capture quietly reghdfe trat_hiper_inc ev1 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_0509 18 X1 trat_hiper_inc ev1 `=_rc'
capture quietly reghdfe trat_hiper_inc ev1 ev2 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_0509 18 X1 trat_hiper_inc ev1 `rcr'
post_coef `ph' R1 V2_0509 18 X1 trat_hiper_inc ev2 `rcr'
capture quietly reghdfe trat_diab ev1 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_0509 18 X1 trat_diab ev1 `=_rc'
capture quietly reghdfe trat_diab ev1 ev2 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_0509 18 X1 trat_diab ev1 `rcr'
post_coef `ph' R1 V2_0509 18 X1 trat_diab ev2 `rcr'
capture quietly reghdfe colesterol ev1 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_0509 18 X1 colesterol ev1 `=_rc'
capture quietly reghdfe colesterol ev1 ev2 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_0509 18 X1 colesterol ev1 `rcr'
post_coef `ph' R1 V2_0509 18 X1 colesterol ev2 `rcr'

* --- par 2009->2013
use `todo', clear
keep if inlist(year, 2009, 2013) & cobertura == 0 & edad >= 18 & ok == 1 & !missing(eflag, s23)
gen byte postv = (year == 2013)
gen double ev1 = eflag * postv
gen double ev2 = s23 * postv
* X0
capture quietly reghdfe presion ev1 postv [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_0913 18 X0 presion ev1 `=_rc'
capture quietly reghdfe presion ev1 ev2 postv [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_0913 18 X0 presion ev1 `rcr'
post_coef `ph' R1 V2_0913 18 X0 presion ev2 `rcr'
capture quietly reghdfe hta_dx ev1 postv [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_0913 18 X0 hta_dx ev1 `=_rc'
capture quietly reghdfe hta_dx ev1 ev2 postv [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_0913 18 X0 hta_dx ev1 `rcr'
post_coef `ph' R1 V2_0913 18 X0 hta_dx ev2 `rcr'
capture quietly reghdfe trat_hiper_inc ev1 postv [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_0913 18 X0 trat_hiper_inc ev1 `=_rc'
capture quietly reghdfe trat_hiper_inc ev1 ev2 postv [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_0913 18 X0 trat_hiper_inc ev1 `rcr'
post_coef `ph' R1 V2_0913 18 X0 trat_hiper_inc ev2 `rcr'
capture quietly reghdfe trat_diab ev1 postv [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_0913 18 X0 trat_diab ev1 `=_rc'
capture quietly reghdfe trat_diab ev1 ev2 postv [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_0913 18 X0 trat_diab ev1 `rcr'
post_coef `ph' R1 V2_0913 18 X0 trat_diab ev2 `rcr'
capture quietly reghdfe colesterol ev1 postv [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_0913 18 X0 colesterol ev1 `=_rc'
capture quietly reghdfe colesterol ev1 ev2 postv [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_0913 18 X0 colesterol ev1 `rcr'
post_coef `ph' R1 V2_0913 18 X0 colesterol ev2 `rcr'
* X1
capture quietly reghdfe presion ev1 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_0913 18 X1 presion ev1 `=_rc'
capture quietly reghdfe presion ev1 ev2 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_0913 18 X1 presion ev1 `rcr'
post_coef `ph' R1 V2_0913 18 X1 presion ev2 `rcr'
capture quietly reghdfe hta_dx ev1 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_0913 18 X1 hta_dx ev1 `=_rc'
capture quietly reghdfe hta_dx ev1 ev2 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_0913 18 X1 hta_dx ev1 `rcr'
post_coef `ph' R1 V2_0913 18 X1 hta_dx ev2 `rcr'
capture quietly reghdfe trat_hiper_inc ev1 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_0913 18 X1 trat_hiper_inc ev1 `=_rc'
capture quietly reghdfe trat_hiper_inc ev1 ev2 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_0913 18 X1 trat_hiper_inc ev1 `rcr'
post_coef `ph' R1 V2_0913 18 X1 trat_hiper_inc ev2 `rcr'
capture quietly reghdfe trat_diab ev1 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_0913 18 X1 trat_diab ev1 `=_rc'
capture quietly reghdfe trat_diab ev1 ev2 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_0913 18 X1 trat_diab ev1 `rcr'
post_coef `ph' R1 V2_0913 18 X1 trat_diab ev2 `rcr'
capture quietly reghdfe colesterol ev1 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_0913 18 X1 colesterol ev1 `=_rc'
capture quietly reghdfe colesterol ev1 ev2 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_0913 18 X1 colesterol ev1 `rcr'
post_coef `ph' R1 V2_0913 18 X1 colesterol ev2 `rcr'

* --- par 2013->2018
use `todo', clear
keep if inlist(year, 2013, 2018) & cobertura == 0 & edad >= 18 & ok == 1 & !missing(eflag, s23)
gen byte postv = (year == 2018)
gen double ev1 = eflag * postv
gen double ev2 = s23 * postv
* X0
capture quietly reghdfe presion ev1 postv [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_1318 18 X0 presion ev1 `=_rc'
capture quietly reghdfe presion ev1 ev2 postv [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_1318 18 X0 presion ev1 `rcr'
post_coef `ph' R1 V2_1318 18 X0 presion ev2 `rcr'
capture quietly reghdfe hta_dx ev1 postv [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_1318 18 X0 hta_dx ev1 `=_rc'
capture quietly reghdfe hta_dx ev1 ev2 postv [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_1318 18 X0 hta_dx ev1 `rcr'
post_coef `ph' R1 V2_1318 18 X0 hta_dx ev2 `rcr'
capture quietly reghdfe trat_hiper_inc ev1 postv [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_1318 18 X0 trat_hiper_inc ev1 `=_rc'
capture quietly reghdfe trat_hiper_inc ev1 ev2 postv [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_1318 18 X0 trat_hiper_inc ev1 `rcr'
post_coef `ph' R1 V2_1318 18 X0 trat_hiper_inc ev2 `rcr'
capture quietly reghdfe trat_diab ev1 postv [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_1318 18 X0 trat_diab ev1 `=_rc'
capture quietly reghdfe trat_diab ev1 ev2 postv [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_1318 18 X0 trat_diab ev1 `rcr'
post_coef `ph' R1 V2_1318 18 X0 trat_diab ev2 `rcr'
capture quietly reghdfe colesterol ev1 postv [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_1318 18 X0 colesterol ev1 `=_rc'
capture quietly reghdfe colesterol ev1 ev2 postv [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_1318 18 X0 colesterol ev1 `rcr'
post_coef `ph' R1 V2_1318 18 X0 colesterol ev2 `rcr'
* X1
capture quietly reghdfe presion ev1 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_1318 18 X1 presion ev1 `=_rc'
capture quietly reghdfe presion ev1 ev2 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_1318 18 X1 presion ev1 `rcr'
post_coef `ph' R1 V2_1318 18 X1 presion ev2 `rcr'
capture quietly reghdfe hta_dx ev1 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_1318 18 X1 hta_dx ev1 `=_rc'
capture quietly reghdfe hta_dx ev1 ev2 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_1318 18 X1 hta_dx ev1 `rcr'
post_coef `ph' R1 V2_1318 18 X1 hta_dx ev2 `rcr'
capture quietly reghdfe trat_hiper_inc ev1 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_1318 18 X1 trat_hiper_inc ev1 `=_rc'
capture quietly reghdfe trat_hiper_inc ev1 ev2 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_1318 18 X1 trat_hiper_inc ev1 `rcr'
post_coef `ph' R1 V2_1318 18 X1 trat_hiper_inc ev2 `rcr'
capture quietly reghdfe trat_diab ev1 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_1318 18 X1 trat_diab ev1 `=_rc'
capture quietly reghdfe trat_diab ev1 ev2 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_1318 18 X1 trat_diab ev1 `rcr'
post_coef `ph' R1 V2_1318 18 X1 trat_diab ev2 `rcr'
capture quietly reghdfe colesterol ev1 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
post_coef `ph' R1 V1_1318 18 X1 colesterol ev1 `=_rc'
capture quietly reghdfe colesterol ev1 ev2 postv $X1 [aw = w], absorb(provincia) vce(cluster provincia)
local rcr = _rc
post_coef `ph' R1 V2_1318 18 X1 colesterol ev1 `rcr'
post_coef `ph' R1 V2_1318 18 X1 colesterol ev2 `rcr'

*==============================================================================
* PARTE 2. REDES 2 aparte (2009-2018 con plan_redes; 2005 no se usa)
*==============================================================================

* Base de la parte 2: mismos filtros que el do-file 09 (celdas validas y sin ingreso cercano a la fecha de campo)
use `todo', clear
* did y las variables de la Parte 1 se redefinen abajo: se eliminan para evitar r(110)
drop did did3A post13 flag cellf gyA ef05 ef13 ef18 r105 r113 r118 q05 q13 q18
keep if year >= 2009
keep if d_valida == 1 & celda_cercana != 1 & grupo_tipo != 4 & !missing(plan_redes)
keep if inlist(cobertura, 0, 1) & ok == 1
tempfile r2base
save `r2base'


*------------------------------------------------------------------------------
* C5: REDES 2 vs plan_redes == 0, 2013-2018, edad >= 18
*------------------------------------------------------------------------------
use `r2base', clear
keep if edad >= 18 & inlist(year, 2013, 2018) & inlist(plan_redes, 0, 2)
assert plan_redes == 0 | plan_redes == 2
assert d_redes == 0 if plan_redes == 0
assert d_redes == 0 if plan_redes == 2 & year == 2013
assert d_redes == 1 if plan_redes == 2 & year == 2018
gen byte tr   = (plan_redes == 2)
gen byte post = (year == 2018)
gen byte did  = tr * post
gen byte did3 = did * pub
egen long gy = group(grupo year)

* --- sin covariables
capture quietly reghdfe presion did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X0 presion did `=_rc'
capture quietly reghdfe hta_dx did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X0 hta_dx did `=_rc'
capture quietly reghdfe trat_hiper_inc did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X0 trat_hiper_inc did `=_rc'
capture quietly reghdfe glucemia_1a did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X0 glucemia_1a did `=_rc'
capture quietly reghdfe dm_dx did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X0 dm_dx did `=_rc'
capture quietly reghdfe trat_diab_inc did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X0 trat_diab_inc did `=_rc'
capture quietly reghdfe glucemia did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X0 glucemia did `=_rc'
capture quietly reghdfe trat_hiper did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X0 trat_hiper did `=_rc'
capture quietly reghdfe trat_diab did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X0 trat_diab did `=_rc'
capture quietly reghdfe colesterol did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X0 colesterol did `=_rc'
capture quietly reghdfe mamografia did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X0 mamografia did `=_rc'
capture quietly reghdfe papanicolaou did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X0 papanicolaou did `=_rc'

* --- con covariables X1
capture quietly reghdfe presion did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X1 presion did `=_rc'
capture quietly reghdfe hta_dx did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X1 hta_dx did `=_rc'
capture quietly reghdfe trat_hiper_inc did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X1 trat_hiper_inc did `=_rc'
capture quietly reghdfe glucemia_1a did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X1 glucemia_1a did `=_rc'
capture quietly reghdfe dm_dx did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X1 dm_dx did `=_rc'
capture quietly reghdfe trat_diab_inc did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X1 trat_diab_inc did `=_rc'
capture quietly reghdfe glucemia did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X1 glucemia did `=_rc'
capture quietly reghdfe trat_hiper did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X1 trat_hiper did `=_rc'
capture quietly reghdfe trat_diab did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X1 trat_diab did `=_rc'
capture quietly reghdfe colesterol did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X1 colesterol did `=_rc'
capture quietly reghdfe mamografia did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X1 mamografia did `=_rc'
capture quietly reghdfe papanicolaou did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 X1 papanicolaou did `=_rc'

* --- IPW: ps logit por ola con X1 (solo cobertura publica), ATT, trimming ps > 0,95
gen double ps = .
quietly logit tr $X1 if year == 2013 & pub == 1
quietly predict double ps2013 if year == 2013 & pub == 1
replace ps = ps2013 if year == 2013 & pub == 1
quietly logit tr $X1 if year == 2018 & pub == 1
quietly predict double ps2018 if year == 2018 & pub == 1
replace ps = ps2018 if year == 2018 & pub == 1
gen double w_ipw = ponderador if tr == 1 & pub == 1
replace w_ipw = ponderador * ps / (1 - ps) if tr == 0 & pub == 1
replace w_ipw = 0 if tr == 0 & pub == 1 & ps > 0.95
quietly summarize ponderador if year == 2013 & tr == 0 & pub == 1
local s0_2013 = r(sum)
quietly summarize w_ipw if year == 2013 & tr == 0 & pub == 1
local s1_2013 = r(sum)
replace w_ipw = w_ipw * `s0_2013' / `s1_2013' if year == 2013 & tr == 0 & pub == 1
quietly summarize ponderador if year == 2018 & tr == 0 & pub == 1
local s0_2018 = r(sum)
quietly summarize w_ipw if year == 2018 & tr == 0 & pub == 1
local s1_2018 = r(sum)
replace w_ipw = w_ipw * `s0_2018' / `s1_2018' if year == 2018 & tr == 0 & pub == 1
capture quietly reghdfe presion did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW presion did `=_rc'
capture quietly reghdfe hta_dx did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW hta_dx did `=_rc'
capture quietly reghdfe trat_hiper_inc did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW trat_hiper_inc did `=_rc'
capture quietly reghdfe glucemia_1a did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW glucemia_1a did `=_rc'
capture quietly reghdfe dm_dx did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW dm_dx did `=_rc'
capture quietly reghdfe trat_diab_inc did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW trat_diab_inc did `=_rc'
capture quietly reghdfe glucemia did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW glucemia did `=_rc'
capture quietly reghdfe trat_hiper did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW trat_hiper did `=_rc'
capture quietly reghdfe trat_diab did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW trat_diab did `=_rc'
capture quietly reghdfe colesterol did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW colesterol did `=_rc'
capture quietly reghdfe mamografia did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW mamografia did `=_rc'
capture quietly reghdfe papanicolaou did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW papanicolaou did `=_rc'

* --- IPW con covariables X1 en la regresion
capture quietly reghdfe presion did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW_X1 presion did `=_rc'
capture quietly reghdfe hta_dx did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW_X1 hta_dx did `=_rc'
capture quietly reghdfe trat_hiper_inc did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW_X1 trat_hiper_inc did `=_rc'
capture quietly reghdfe glucemia_1a did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW_X1 glucemia_1a did `=_rc'
capture quietly reghdfe dm_dx did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW_X1 dm_dx did `=_rc'
capture quietly reghdfe trat_diab_inc did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW_X1 trat_diab_inc did `=_rc'
capture quietly reghdfe glucemia did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW_X1 glucemia did `=_rc'
capture quietly reghdfe trat_hiper did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW_X1 trat_hiper did `=_rc'
capture quietly reghdfe trat_diab did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW_X1 trat_diab did `=_rc'
capture quietly reghdfe colesterol did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW_X1 colesterol did `=_rc'
capture quietly reghdfe mamografia did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW_X1 mamografia did `=_rc'
capture quietly reghdfe papanicolaou did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 IPW_X1 papanicolaou did `=_rc'

* --- Triple diferencia (cobertura publica vs obra social o prepaga): coef did3
capture quietly reghdfe presion did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X0 presion did3 `=_rc'
capture quietly reghdfe hta_dx did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X0 hta_dx did3 `=_rc'
capture quietly reghdfe trat_hiper_inc did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X0 trat_hiper_inc did3 `=_rc'
capture quietly reghdfe glucemia_1a did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X0 glucemia_1a did3 `=_rc'
capture quietly reghdfe dm_dx did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X0 dm_dx did3 `=_rc'
capture quietly reghdfe trat_diab_inc did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X0 trat_diab_inc did3 `=_rc'
capture quietly reghdfe glucemia did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X0 glucemia did3 `=_rc'
capture quietly reghdfe trat_hiper did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X0 trat_hiper did3 `=_rc'
capture quietly reghdfe trat_diab did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X0 trat_diab did3 `=_rc'
capture quietly reghdfe colesterol did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X0 colesterol did3 `=_rc'
capture quietly reghdfe mamografia did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X0 mamografia did3 `=_rc'
capture quietly reghdfe papanicolaou did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X0 papanicolaou did3 `=_rc'
capture quietly reghdfe presion did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X1 presion did3 `=_rc'
capture quietly reghdfe hta_dx did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X1 hta_dx did3 `=_rc'
capture quietly reghdfe trat_hiper_inc did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X1 trat_hiper_inc did3 `=_rc'
capture quietly reghdfe glucemia_1a did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X1 glucemia_1a did3 `=_rc'
capture quietly reghdfe dm_dx did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X1 dm_dx did3 `=_rc'
capture quietly reghdfe trat_diab_inc did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X1 trat_diab_inc did3 `=_rc'
capture quietly reghdfe glucemia did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X1 glucemia did3 `=_rc'
capture quietly reghdfe trat_hiper did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X1 trat_hiper did3 `=_rc'
capture quietly reghdfe trat_diab did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X1 trat_diab did3 `=_rc'
capture quietly reghdfe colesterol did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X1 colesterol did3 `=_rc'
capture quietly reghdfe mamografia did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X1 mamografia did3 `=_rc'
capture quietly reghdfe papanicolaou did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 18 DDD_X1 papanicolaou did3 `=_rc'

*------------------------------------------------------------------------------
* C5: REDES 2 vs plan_redes == 0, 2013-2018, edad >= 35
*------------------------------------------------------------------------------
use `r2base', clear
keep if edad >= 35 & inlist(year, 2013, 2018) & inlist(plan_redes, 0, 2)
assert plan_redes == 0 | plan_redes == 2
assert d_redes == 0 if plan_redes == 0
assert d_redes == 0 if plan_redes == 2 & year == 2013
assert d_redes == 1 if plan_redes == 2 & year == 2018
gen byte tr   = (plan_redes == 2)
gen byte post = (year == 2018)
gen byte did  = tr * post
gen byte did3 = did * pub
egen long gy = group(grupo year)

* --- sin covariables
capture quietly reghdfe presion did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 35 X0 presion did `=_rc'
capture quietly reghdfe hta_dx did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 35 X0 hta_dx did `=_rc'
capture quietly reghdfe trat_hiper_inc did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 35 X0 trat_hiper_inc did `=_rc'
capture quietly reghdfe glucemia_1a did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 35 X0 glucemia_1a did `=_rc'

* --- con covariables X1
capture quietly reghdfe presion did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 35 X1 presion did `=_rc'
capture quietly reghdfe hta_dx did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 35 X1 hta_dx did `=_rc'
capture quietly reghdfe trat_hiper_inc did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 35 X1 trat_hiper_inc did `=_rc'
capture quietly reghdfe glucemia_1a did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 35 X1 glucemia_1a did `=_rc'

*------------------------------------------------------------------------------
* C5: REDES 2 vs plan_redes == 0, 2013-2018, edad >= 40
*------------------------------------------------------------------------------
use `r2base', clear
keep if edad >= 40 & inlist(year, 2013, 2018) & inlist(plan_redes, 0, 2)
assert plan_redes == 0 | plan_redes == 2
assert d_redes == 0 if plan_redes == 0
assert d_redes == 0 if plan_redes == 2 & year == 2013
assert d_redes == 1 if plan_redes == 2 & year == 2018
gen byte tr   = (plan_redes == 2)
gen byte post = (year == 2018)
gen byte did  = tr * post
gen byte did3 = did * pub
egen long gy = group(grupo year)

* --- sin covariables
capture quietly reghdfe presion did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 40 X0 presion did `=_rc'
capture quietly reghdfe hta_dx did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 40 X0 hta_dx did `=_rc'
capture quietly reghdfe trat_hiper_inc did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 40 X0 trat_hiper_inc did `=_rc'
capture quietly reghdfe glucemia_1a did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 40 X0 glucemia_1a did `=_rc'

* --- con covariables X1
capture quietly reghdfe presion did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 40 X1 presion did `=_rc'
capture quietly reghdfe hta_dx did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 40 X1 hta_dx did `=_rc'
capture quietly reghdfe trat_hiper_inc did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 40 X1 trat_hiper_inc did `=_rc'
capture quietly reghdfe glucemia_1a did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C5_R2_13_18 40 X1 glucemia_1a did `=_rc'

*------------------------------------------------------------------------------
* C6: REDES 2 vs plan_redes == 0, 2009-2013, edad >= 18
*------------------------------------------------------------------------------
use `r2base', clear
keep if edad >= 18 & inlist(year, 2009, 2013) & inlist(plan_redes, 0, 2)
assert plan_redes == 0 | plan_redes == 2
assert d_redes == 0 if plan_redes == 0
assert d_redes == 0 if plan_redes == 2 & year == 2009
assert d_redes == 0 if plan_redes == 2 & year == 2013
gen byte tr   = (plan_redes == 2)
gen byte post = (year == 2013)
gen byte did  = tr * post
gen byte did3 = did * pub
egen long gy = group(grupo year)

* --- sin covariables
capture quietly reghdfe presion did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X0 presion did `=_rc'
capture quietly reghdfe hta_dx did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X0 hta_dx did `=_rc'
capture quietly reghdfe trat_hiper_inc did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X0 trat_hiper_inc did `=_rc'
capture quietly reghdfe glucemia_1a did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X0 glucemia_1a did `=_rc'
capture quietly reghdfe dm_dx did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X0 dm_dx did `=_rc'
capture quietly reghdfe trat_diab_inc did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X0 trat_diab_inc did `=_rc'
capture quietly reghdfe glucemia did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X0 glucemia did `=_rc'
capture quietly reghdfe trat_hiper did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X0 trat_hiper did `=_rc'
capture quietly reghdfe trat_diab did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X0 trat_diab did `=_rc'
capture quietly reghdfe colesterol did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X0 colesterol did `=_rc'
capture quietly reghdfe mamografia did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X0 mamografia did `=_rc'
capture quietly reghdfe papanicolaou did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X0 papanicolaou did `=_rc'

* --- con covariables X1
capture quietly reghdfe presion did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X1 presion did `=_rc'
capture quietly reghdfe hta_dx did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X1 hta_dx did `=_rc'
capture quietly reghdfe trat_hiper_inc did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X1 trat_hiper_inc did `=_rc'
capture quietly reghdfe glucemia_1a did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X1 glucemia_1a did `=_rc'
capture quietly reghdfe dm_dx did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X1 dm_dx did `=_rc'
capture quietly reghdfe trat_diab_inc did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X1 trat_diab_inc did `=_rc'
capture quietly reghdfe glucemia did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X1 glucemia did `=_rc'
capture quietly reghdfe trat_hiper did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X1 trat_hiper did `=_rc'
capture quietly reghdfe trat_diab did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X1 trat_diab did `=_rc'
capture quietly reghdfe colesterol did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X1 colesterol did `=_rc'
capture quietly reghdfe mamografia did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X1 mamografia did `=_rc'
capture quietly reghdfe papanicolaou did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 X1 papanicolaou did `=_rc'

* --- IPW: ps logit por ola con X1 (solo cobertura publica), ATT, trimming ps > 0,95
gen double ps = .
quietly logit tr $X1 if year == 2009 & pub == 1
quietly predict double ps2009 if year == 2009 & pub == 1
replace ps = ps2009 if year == 2009 & pub == 1
quietly logit tr $X1 if year == 2013 & pub == 1
quietly predict double ps2013 if year == 2013 & pub == 1
replace ps = ps2013 if year == 2013 & pub == 1
gen double w_ipw = ponderador if tr == 1 & pub == 1
replace w_ipw = ponderador * ps / (1 - ps) if tr == 0 & pub == 1
replace w_ipw = 0 if tr == 0 & pub == 1 & ps > 0.95
quietly summarize ponderador if year == 2009 & tr == 0 & pub == 1
local s0_2009 = r(sum)
quietly summarize w_ipw if year == 2009 & tr == 0 & pub == 1
local s1_2009 = r(sum)
replace w_ipw = w_ipw * `s0_2009' / `s1_2009' if year == 2009 & tr == 0 & pub == 1
quietly summarize ponderador if year == 2013 & tr == 0 & pub == 1
local s0_2013 = r(sum)
quietly summarize w_ipw if year == 2013 & tr == 0 & pub == 1
local s1_2013 = r(sum)
replace w_ipw = w_ipw * `s0_2013' / `s1_2013' if year == 2013 & tr == 0 & pub == 1
capture quietly reghdfe presion did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW presion did `=_rc'
capture quietly reghdfe hta_dx did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW hta_dx did `=_rc'
capture quietly reghdfe trat_hiper_inc did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW trat_hiper_inc did `=_rc'
capture quietly reghdfe glucemia_1a did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW glucemia_1a did `=_rc'
capture quietly reghdfe dm_dx did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW dm_dx did `=_rc'
capture quietly reghdfe trat_diab_inc did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW trat_diab_inc did `=_rc'
capture quietly reghdfe glucemia did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW glucemia did `=_rc'
capture quietly reghdfe trat_hiper did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW trat_hiper did `=_rc'
capture quietly reghdfe trat_diab did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW trat_diab did `=_rc'
capture quietly reghdfe colesterol did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW colesterol did `=_rc'
capture quietly reghdfe mamografia did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW mamografia did `=_rc'
capture quietly reghdfe papanicolaou did post [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW papanicolaou did `=_rc'

* --- IPW con covariables X1 en la regresion
capture quietly reghdfe presion did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW_X1 presion did `=_rc'
capture quietly reghdfe hta_dx did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW_X1 hta_dx did `=_rc'
capture quietly reghdfe trat_hiper_inc did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW_X1 trat_hiper_inc did `=_rc'
capture quietly reghdfe glucemia_1a did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW_X1 glucemia_1a did `=_rc'
capture quietly reghdfe dm_dx did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW_X1 dm_dx did `=_rc'
capture quietly reghdfe trat_diab_inc did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW_X1 trat_diab_inc did `=_rc'
capture quietly reghdfe glucemia did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW_X1 glucemia did `=_rc'
capture quietly reghdfe trat_hiper did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW_X1 trat_hiper did `=_rc'
capture quietly reghdfe trat_diab did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW_X1 trat_diab did `=_rc'
capture quietly reghdfe colesterol did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW_X1 colesterol did `=_rc'
capture quietly reghdfe mamografia did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW_X1 mamografia did `=_rc'
capture quietly reghdfe papanicolaou did post $X1 [aw = w_ipw] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 IPW_X1 papanicolaou did `=_rc'

* --- Triple diferencia (cobertura publica vs obra social o prepaga): coef did3
capture quietly reghdfe presion did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X0 presion did3 `=_rc'
capture quietly reghdfe hta_dx did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X0 hta_dx did3 `=_rc'
capture quietly reghdfe trat_hiper_inc did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X0 trat_hiper_inc did3 `=_rc'
capture quietly reghdfe glucemia_1a did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X0 glucemia_1a did3 `=_rc'
capture quietly reghdfe dm_dx did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X0 dm_dx did3 `=_rc'
capture quietly reghdfe trat_diab_inc did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X0 trat_diab_inc did3 `=_rc'
capture quietly reghdfe glucemia did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X0 glucemia did3 `=_rc'
capture quietly reghdfe trat_hiper did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X0 trat_hiper did3 `=_rc'
capture quietly reghdfe trat_diab did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X0 trat_diab did3 `=_rc'
capture quietly reghdfe colesterol did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X0 colesterol did3 `=_rc'
capture quietly reghdfe mamografia did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X0 mamografia did3 `=_rc'
capture quietly reghdfe papanicolaou did3 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X0 papanicolaou did3 `=_rc'
capture quietly reghdfe presion did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X1 presion did3 `=_rc'
capture quietly reghdfe hta_dx did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X1 hta_dx did3 `=_rc'
capture quietly reghdfe trat_hiper_inc did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X1 trat_hiper_inc did3 `=_rc'
capture quietly reghdfe glucemia_1a did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X1 glucemia_1a did3 `=_rc'
capture quietly reghdfe dm_dx did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X1 dm_dx did3 `=_rc'
capture quietly reghdfe trat_diab_inc did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X1 trat_diab_inc did3 `=_rc'
capture quietly reghdfe glucemia did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X1 glucemia did3 `=_rc'
capture quietly reghdfe trat_hiper did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X1 trat_hiper did3 `=_rc'
capture quietly reghdfe trat_diab did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X1 trat_diab did3 `=_rc'
capture quietly reghdfe colesterol did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X1 colesterol did3 `=_rc'
capture quietly reghdfe mamografia did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X1 mamografia did3 `=_rc'
capture quietly reghdfe papanicolaou did3 $X1 i.grupo#c.pub c.pub#c.post [aw = ponderador], absorb(gy) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 18 DDD_X1 papanicolaou did3 `=_rc'

*------------------------------------------------------------------------------
* C6: REDES 2 vs plan_redes == 0, 2009-2013, edad >= 35
*------------------------------------------------------------------------------
use `r2base', clear
keep if edad >= 35 & inlist(year, 2009, 2013) & inlist(plan_redes, 0, 2)
assert plan_redes == 0 | plan_redes == 2
assert d_redes == 0 if plan_redes == 0
assert d_redes == 0 if plan_redes == 2 & year == 2009
assert d_redes == 0 if plan_redes == 2 & year == 2013
gen byte tr   = (plan_redes == 2)
gen byte post = (year == 2013)
gen byte did  = tr * post
gen byte did3 = did * pub
egen long gy = group(grupo year)

* --- sin covariables
capture quietly reghdfe presion did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 35 X0 presion did `=_rc'
capture quietly reghdfe hta_dx did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 35 X0 hta_dx did `=_rc'
capture quietly reghdfe trat_hiper_inc did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 35 X0 trat_hiper_inc did `=_rc'
capture quietly reghdfe glucemia_1a did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 35 X0 glucemia_1a did `=_rc'

* --- con covariables X1
capture quietly reghdfe presion did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 35 X1 presion did `=_rc'
capture quietly reghdfe hta_dx did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 35 X1 hta_dx did `=_rc'
capture quietly reghdfe trat_hiper_inc did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 35 X1 trat_hiper_inc did `=_rc'
capture quietly reghdfe glucemia_1a did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 35 X1 glucemia_1a did `=_rc'

*------------------------------------------------------------------------------
* C6: REDES 2 vs plan_redes == 0, 2009-2013, edad >= 40
*------------------------------------------------------------------------------
use `r2base', clear
keep if edad >= 40 & inlist(year, 2009, 2013) & inlist(plan_redes, 0, 2)
assert plan_redes == 0 | plan_redes == 2
assert d_redes == 0 if plan_redes == 0
assert d_redes == 0 if plan_redes == 2 & year == 2009
assert d_redes == 0 if plan_redes == 2 & year == 2013
gen byte tr   = (plan_redes == 2)
gen byte post = (year == 2013)
gen byte did  = tr * post
gen byte did3 = did * pub
egen long gy = group(grupo year)

* --- sin covariables
capture quietly reghdfe presion did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 40 X0 presion did `=_rc'
capture quietly reghdfe hta_dx did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 40 X0 hta_dx did `=_rc'
capture quietly reghdfe trat_hiper_inc did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 40 X0 trat_hiper_inc did `=_rc'
capture quietly reghdfe glucemia_1a did post [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 40 X0 glucemia_1a did `=_rc'

* --- con covariables X1
capture quietly reghdfe presion did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 40 X1 presion did `=_rc'
capture quietly reghdfe hta_dx did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 40 X1 hta_dx did `=_rc'
capture quietly reghdfe trat_hiper_inc did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 40 X1 trat_hiper_inc did `=_rc'
capture quietly reghdfe glucemia_1a did post $X1 [aw = ponderador] if pub == 1, absorb(grupo) vce(cluster provincia)
post_coef `ph' R2 C6_R2_09_13 40 X1 glucemia_1a did `=_rc'

*==============================================================================
* RESULTADOS: cerrar el archivo, Holm y exportar
*==============================================================================
postclose `ph'
use "ENFR/10_resultados", clear
assert _N == 662     // una fila por llamada a post_coef (572 + 90 de la 1G); si falta alguna, un coeficiente se perdio

* Holm con m fijo: 3 primarios en R1 (glucemia_1a no existe en 2005) y 4 en R2.
* Si boottest fallo, el p queda missing y no se corrige por menos.
gen byte pri = inlist(y, "presion", "hta_dx", "trat_hiper_inc") | (analisis == "R2" & y == "glucemia_1a")
* Holm solo en efectos: no se ajustan tendencias previas, placebos ni la 1G (descriptiva)
replace pri = 0 if inlist(coef, "ef05", "r105", "q05", "q13", "q18") | substr(spec, 1, 2) == "C6" | substr(spec, 1, 1) == "V"
gen byte mm  = cond(analisis == "R1", 3, 4)
egen long cel = group(analisis spec edad cov coef)
bysort cel pri (p_wcb): gen double p_holm = (mm - _n + 1) * p_wcb if pri == 1 & !missing(p_wcb)
by cel pri: replace p_holm = max(p_holm, p_holm[_n-1]) if _n > 1 & !missing(p_holm)
replace p_holm = min(p_holm, 1) if !missing(p_holm)
drop cel mm

quietly count if missing(p_wcb)
if r(N) > 0 display as error "AVISO: " r(N) " filas sin p_wcb (fallo de reghdfe o boottest): ver rc_reg y rc_boot"

sort analisis spec edad cov y coef
save "ENFR/10_resultados", replace
export delimited using "ENFR/10_resultados.csv", replace

display as text _n "ROBUSTEZ R1 con 2005. ef05/r105 = tendencia previa (2005 menos 2009; positivo = las expuestas venian cayendo); ef13/r113/ef18/r118 NO son efecto de REDES 1 (se confunden con R2/R3 y shocks provinciales): leer junto a q13"
list spec y coef b se p_wcb p_holm N if analisis == "R1" & pri == 1 & edad == 18 & cov == "X1" & inlist(coef, "did", "ef05", "ef13", "ef18", "r105", "r113", "r118"), sepby(spec y) noobs

display as text _n "REDES 2 (C5 principal), primarios, 18+"
list spec cov y b se p_wcb p_holm N if analisis == "R2" & pri == 1 & edad == 18 & spec == "C5_R2_13_18" & coef == "did", sepby(cov) noobs


*==============================================================================
* PARTE 3. Graficos de tendencia (medias ponderadas; sin intervalos)
*==============================================================================
* La inferencia esta en los resultados de arriba; estos graficos son descriptivos. Con intervalos por
* provincia: docs/figuras/tendencias_cluster_18.png (Python).
use `todo', clear
keep if cobertura == 0 & edad >= 18 & ok == 1

preserve
keep if year >= 2009 & !missing(plan_redes)
collapse (mean) presion hta_dx trat_hiper_inc trat_diab colesterol [aw = w], by(year plan_redes)
twoway (connected presion year if plan_redes == 0) (connected presion year if plan_redes == 1) ///
       (connected presion year if plan_redes == 2) (connected presion year if plan_redes == 3), ///
       legend(order(1 "plan 0" 2 "REDES 1" 3 "REDES 2" 4 "REDES 3")) xlabel(2009 2013 2018) ///
       title("Medicion de presion por plan_redes") ytitle("media")
graph export "ENFR/10_graf_presion_plan.png", replace width(1200)
twoway (connected hta_dx year if plan_redes == 0) (connected hta_dx year if plan_redes == 1) ///
       (connected hta_dx year if plan_redes == 2) (connected hta_dx year if plan_redes == 3), ///
       legend(order(1 "plan 0" 2 "REDES 1" 3 "REDES 2" 4 "REDES 3")) xlabel(2009 2013 2018) ///
       title("Diagnostico de HTA por plan_redes") ytitle("media")
graph export "ENFR/10_graf_hta_dx_plan.png", replace width(1200)
twoway (connected trat_hiper_inc year if plan_redes == 0) (connected trat_hiper_inc year if plan_redes == 1) ///
       (connected trat_hiper_inc year if plan_redes == 2) (connected trat_hiper_inc year if plan_redes == 3), ///
       legend(order(1 "plan 0" 2 "REDES 1" 3 "REDES 2" 4 "REDES 3")) xlabel(2009 2013 2018) ///
       title("Tratamiento de HTA (incondicional) por plan_redes") ytitle("media")
graph export "ENFR/10_graf_trat_hiper_inc_plan.png", replace width(1200)
twoway (connected colesterol year if plan_redes == 0) (connected colesterol year if plan_redes == 1) ///
       (connected colesterol year if plan_redes == 2) (connected colesterol year if plan_redes == 3), ///
       legend(order(1 "plan 0" 2 "REDES 1" 3 "REDES 2" 4 "REDES 3")) xlabel(2009 2013 2018) ///
       title("Colesterol medido (placebo) por plan_redes") ytitle("media")
graph export "ENFR/10_graf_colesterol_plan.png", replace width(1200)
twoway (connected trat_diab year if plan_redes == 0) (connected trat_diab year if plan_redes == 1) ///
       (connected trat_diab year if plan_redes == 2) (connected trat_diab year if plan_redes == 3), ///
       legend(order(1 "plan 0" 2 "REDES 1" 3 "REDES 2" 4 "REDES 3")) xlabel(2009 2013 2018) ///
       title("Tratamiento de diabetes (condicionado) por plan_redes") ytitle("media")
graph export "ENFR/10_graf_trat_diab_plan.png", replace width(1200)
restore

* Por marca de INDEC: solo 2005 y 2013 (misma clasificacion)
preserve
keep if inlist(year, 2005, 2013) & !missing(flag)
collapse (mean) presion hta_dx trat_hiper_inc trat_diab colesterol [aw = w], by(year flag)
twoway (connected presion year if flag == 0) (connected presion year if flag == 1), ///
       legend(order(1 "No Redes (marca 0)" 2 "Redes (marca 1)")) xlabel(2005 2013) ///
       title("Medicion de presion por marca de INDEC") ytitle("media")
graph export "ENFR/10_graf_presion_marca.png", replace width(1200)
twoway (connected hta_dx year if flag == 0) (connected hta_dx year if flag == 1), ///
       legend(order(1 "No Redes (marca 0)" 2 "Redes (marca 1)")) xlabel(2005 2013) ///
       title("Diagnostico de HTA por marca de INDEC") ytitle("media")
graph export "ENFR/10_graf_hta_dx_marca.png", replace width(1200)
twoway (connected trat_hiper_inc year if flag == 0) (connected trat_hiper_inc year if flag == 1), ///
       legend(order(1 "No Redes (marca 0)" 2 "Redes (marca 1)")) xlabel(2005 2013) ///
       title("Tratamiento de HTA (incondicional) por marca de INDEC") ytitle("media")
graph export "ENFR/10_graf_trat_hiper_inc_marca.png", replace width(1200)
twoway (connected colesterol year if flag == 0) (connected colesterol year if flag == 1), ///
       legend(order(1 "No Redes (marca 0)" 2 "Redes (marca 1)")) xlabel(2005 2013) ///
       title("Colesterol medido (placebo) por marca de INDEC") ytitle("media")
graph export "ENFR/10_graf_colesterol_marca.png", replace width(1200)
twoway (connected trat_diab year if flag == 0) (connected trat_diab year if flag == 1), ///
       legend(order(1 "No Redes (marca 0)" 2 "Redes (marca 1)")) xlabel(2005 2013) ///
       title("Tratamiento de diabetes (condicionado) por marca de INDEC") ytitle("media")
graph export "ENFR/10_graf_trat_diab_marca.png", replace width(1200)
restore

*==============================================================================
* PARTE 4. Event study "varying" al estilo csdid_plot (V1: marca INDEC, con covariables, IC 95% t(23))
*     Pre-tratamiento en azul, post en rojo; e = -1 (2005->09), 0 (2009->13: entrada de R1), 1 (2013->18).
*     IC con EE por provincia (no bootstrap). Un grafico por outcome, repetidos a mano.
*==============================================================================
use "ENFR/10_resultados", clear
keep if cov == "X1" & coef == "ev1" & substr(spec, 1, 2) == "V1"
gen int e = -1 if substr(spec, -4, 4) == "0509"
replace e = 0 if substr(spec, -4, 4) == "0913"
replace e = 1 if substr(spec, -4, 4) == "1318"
gen double lo = b - invttail(G - 1, 0.025) * se
gen double hi = b + invttail(G - 1, 0.025) * se
tempfile ev
save `ev'
use `ev', clear
keep if y == "presion"
twoway (rcap lo hi e if e < 0, lcolor(navy)) (scatter b e if e < 0, mcolor(navy)) (rcap lo hi e if e >= 0, lcolor(maroon)) (scatter b e if e >= 0, mcolor(maroon)) (line b e, lcolor(gs10)), ///
       yline(0, lcolor(black)) xline(-0.5, lpattern(dash) lcolor(black)) xlabel(-1 "-1 (2005-09)" 0 "0 (2009-13)" 1 "1 (2013-18)") xscale(range(-1.4 1.4)) ///
       legend(order(2 "Pre-tratamiento" 4 "Post-tratamiento") rows(1) position(6)) xtitle("Periodos relativos a la entrada de REDES 1") ytitle("Cambio de la brecha (exposicion 0 a 1)") title("Medicion de presion") graphregion(color(white))
graph export "ENFR/10_graf_es_presion.png", replace width(1200)
use `ev', clear
keep if y == "hta_dx"
twoway (rcap lo hi e if e < 0, lcolor(navy)) (scatter b e if e < 0, mcolor(navy)) (rcap lo hi e if e >= 0, lcolor(maroon)) (scatter b e if e >= 0, mcolor(maroon)) (line b e, lcolor(gs10)), ///
       yline(0, lcolor(black)) xline(-0.5, lpattern(dash) lcolor(black)) xlabel(-1 "-1 (2005-09)" 0 "0 (2009-13)" 1 "1 (2013-18)") xscale(range(-1.4 1.4)) ///
       legend(order(2 "Pre-tratamiento" 4 "Post-tratamiento") rows(1) position(6)) xtitle("Periodos relativos a la entrada de REDES 1") ytitle("Cambio de la brecha (exposicion 0 a 1)") title("Diagnostico de HTA") graphregion(color(white))
graph export "ENFR/10_graf_es_hta_dx.png", replace width(1200)
use `ev', clear
keep if y == "trat_hiper_inc"
twoway (rcap lo hi e if e < 0, lcolor(navy)) (scatter b e if e < 0, mcolor(navy)) (rcap lo hi e if e >= 0, lcolor(maroon)) (scatter b e if e >= 0, mcolor(maroon)) (line b e, lcolor(gs10)), ///
       yline(0, lcolor(black)) xline(-0.5, lpattern(dash) lcolor(black)) xlabel(-1 "-1 (2005-09)" 0 "0 (2009-13)" 1 "1 (2013-18)") xscale(range(-1.4 1.4)) ///
       legend(order(2 "Pre-tratamiento" 4 "Post-tratamiento") rows(1) position(6)) xtitle("Periodos relativos a la entrada de REDES 1") ytitle("Cambio de la brecha (exposicion 0 a 1)") title("Tratamiento de HTA (incondicional)") graphregion(color(white))
graph export "ENFR/10_graf_es_trat_hiper_inc.png", replace width(1200)
use `ev', clear
keep if y == "trat_diab"
twoway (rcap lo hi e if e < 0, lcolor(navy)) (scatter b e if e < 0, mcolor(navy)) (rcap lo hi e if e >= 0, lcolor(maroon)) (scatter b e if e >= 0, mcolor(maroon)) (line b e, lcolor(gs10)), ///
       yline(0, lcolor(black)) xline(-0.5, lpattern(dash) lcolor(black)) xlabel(-1 "-1 (2005-09)" 0 "0 (2009-13)" 1 "1 (2013-18)") xscale(range(-1.4 1.4)) ///
       legend(order(2 "Pre-tratamiento" 4 "Post-tratamiento") rows(1) position(6)) xtitle("Periodos relativos a la entrada de REDES 1") ytitle("Cambio de la brecha (exposicion 0 a 1)") title("Tratamiento de diabetes (condicionado)") graphregion(color(white))
graph export "ENFR/10_graf_es_trat_diab.png", replace width(1200)
use `ev', clear
keep if y == "colesterol"
twoway (rcap lo hi e if e < 0, lcolor(navy)) (scatter b e if e < 0, mcolor(navy)) (rcap lo hi e if e >= 0, lcolor(maroon)) (scatter b e if e >= 0, mcolor(maroon)) (line b e, lcolor(gs10)), ///
       yline(0, lcolor(black)) xline(-0.5, lpattern(dash) lcolor(black)) xlabel(-1 "-1 (2005-09)" 0 "0 (2009-13)" 1 "1 (2013-18)") xscale(range(-1.4 1.4)) ///
       legend(order(2 "Pre-tratamiento" 4 "Post-tratamiento") rows(1) position(6)) xtitle("Periodos relativos a la entrada de REDES 1") ytitle("Cambio de la brecha (exposicion 0 a 1)") title("Colesterol medido (placebo)") graphregion(color(white))
graph export "ENFR/10_graf_es_colesterol.png", replace width(1200)

log close
