/*==============================================================================
 09_did_redes1_redes2.do
 Objetivo : Rediseno R1/R2 (docs/DECISIONES.md, 2026-12-29): 2x2 por etapa con efectos fijos
            de celda y ola, covariables (X0/X1/X2), IPW, csdid dripw de dos olas, triple
            diferencia (poblacion con cobertura de obra social o prepaga como tercer eje)
            y placebos de outcome (colesterol, cancer). Tres muestras: edad >= 18, 35 y 40.
 Inputs   : ENFR/enfr_analitica.dta  (01 a 04; 01 debe incluir inc_ord)
 Outputs  : ENFR/09_did_redes1_redes2.log, ENFR/09_resultados.dta y ENFR/09_resultados.csv
 Autor    : Nicolas Garcia Balus
 Fecha    : 2026-12-29 (no probado en Stata; replica en Python en code/python_verificacion/v3.py y v4_dr.py)

 Comparaciones admitidas (una etapa tratada por vez; nunca R1 como control de R2 o R3):
   C1  R1 vs plan_redes == 0                 2009-2013   principal R1
   C2  R1 vs R2 + R3 aun no tratadas         2009-2013   robustez (excepcion registrada: en 2013 ninguna celda R2/R3 estaba activa)
   C3  R1 vs plan 0 + R2/R3                  2009-2013   robustez
   C4  R1 vs plan 0                          2009-2018   persistencia
   C5  R2 vs plan 0                          2013-2018   principal R2
   C6  R2 vs plan 0                          2009-2013   placebo (tratadas aun sin tratar)
   C7  R3 vs plan 0                          2009-2013   placebo
 Estimadores por comparacion, outcome y muestra (poblacion con cobertura publica):
   X0 sin covariables | X1 edad, edad^2, sexo, edad x sexo, secundario | X2 = X1 + quintil de ingreso
   IPW y IPW+X1 (ps logit por ola, ATT, trimming ps > 0,95) | csdid dripw de dos olas (X0 y X1)
   DDD (efectos fijos celda x ola, celda x cobertura, ola x cobertura), con X0 y con X1.
 Inferencia: EE agrupados por provincia y wild cluster bootstrap-t restringido (boottest,
   Rademacher, 999 reps). Holm sobre los 4 outcomes primarios por muestra x comparacion x estimador.

 Notas:
  - Outcomes primarios (sin seleccion por diagnostico): presion hta_dx trat_hiper_inc glucemia_1a.
    Secundarios: dm_dx trat_diab_inc glucemia trat_hiper trat_diab (condicionados: solo descriptivos).
    Placebos: colesterol mamografia papanicolaou.
  - Quintil de ingreso: xtile ponderado dentro de cada ola sobre inc_ord (rango ordinal 2009 y 2013;
    monto 2018); 0 = sin dato. No es por unidad consumidora. xtile no hace "midrank" como la
    replica en Python: con empates (rangos) los quintiles pueden diferir en los cortes.
  - IPW: el ps no se re-estima en el bootstrap (igual que en Python).
  - 2005 queda fuera. csdid con dos olas = 2x2 sin FE de celda: no coincide exacto con reghdfe.
  - Requiere reghdfe, boottest, csdid (ssc install). Si falla boottest, p_wcb queda missing.
==============================================================================*/

clear all
set more off

* Raiz del proyecto (unico lugar donde se define la ruta)
global root "C:/Users/NICOLASGA/OneDrive - Inter-American Development Bank Group/General - SCL_SPH_SPH_CAR/Productos de conocimiento/ESW Evaluación REDES/Bases de datos"
cd "$root"

global reps 999
global seed 123
global primarios  "presion hta_dx trat_hiper_inc glucemia_1a"
global secundarios "dm_dx trat_diab_inc glucemia trat_hiper trat_diab"
global placebos   "colesterol mamografia papanicolaou"
global X1 "edad edad2 sexo2 edadsex secundario"
global X2 "edad edad2 sexo2 edadsex secundario i.quintil"

capture log close
log using "ENFR/09_did_redes1_redes2.log", replace text

foreach p in reghdfe ftools boottest csdid drdid {
    capture which `p'
    if _rc {
        display as error "Falta `p' (ssc install `p')"
        exit 199
    }
}

*==============================================================================
* 0. Base comun
*==============================================================================
use "ENFR/enfr_analitica", clear
recast int year
destring ponderador, replace
keep if year >= 2009

* Quintil de ingreso dentro de cada ola (sobre todas las personas de la ola; 0 = sin dato)
gen byte quintil = 0
foreach y in 2009 2013 2018 {
    capture drop _q
    xtile _q = inc_ord [aw = ponderador] if year == `y' & !missing(inc_ord), nq(5)
    replace quintil = _q if year == `y' & !missing(_q)
    capture drop _q
}
tab year quintil, row

keep if d_valida == 1 & celda_cercana != 1 & grupo_tipo != 4 & !missing(plan_redes)
keep if inlist(cobertura, 0, 1)
gen byte pub = (cobertura == 0)
gen byte sexo2 = (sexo == 2) if !missing(sexo)
gen double edad2 = (edad / 10)^2
gen double edadsex = edad * sexo2
keep if !missing(sexo2, edad, secundario)

tempfile base
save `base'

*==============================================================================
* 1. Archivo de resultados
*==============================================================================
tempname ph
postfile `ph' int edad str3 cid str12 analisis str3 grp str16 y str10 est str5 pop ///
    double(b se p_crv p_wcb) long N int G int(rc_reg rc_boot) using "ENFR/09_resultados", replace

*==============================================================================
* 2. Programas
*==============================================================================
* Pesos IPW por ola: ATT (tratados 1, controles ps/(1-ps)), trimming ps > 0,95, normalizados
* por tratamiento x ola para conservar el peso muestral de cada grupo.
capture program drop mk_ipw
program define mk_ipw
    capture drop w_ipw
    gen double w_ipw = .
    foreach t in 2009 2013 2018 {
        quietly count if year == `t'
        if r(N) == 0 continue
        capture drop _ps
        quietly logit tr $X1 if year == `t'
        quietly predict double _ps if year == `t'
        quietly replace w_ipw = ponderador if year == `t' & tr == 1
        quietly replace w_ipw = ponderador * _ps / (1 - _ps) if year == `t' & tr == 0
        quietly replace w_ipw = 0 if year == `t' & tr == 0 & _ps > 0.95
        foreach g in 0 1 {
            quietly summarize ponderador if year == `t' & tr == `g'
            local s0 = r(sum)
            quietly summarize w_ipw if year == `t' & tr == `g'
            if r(sum) > 0 quietly replace w_ipw = w_ipw * `s0' / r(sum) if year == `t' & tr == `g'
        }
        capture drop _ps
    }
end

* Una regresion con FE y su fila en el archivo de resultados.
* args: ph edad cid analisis grp y est pop treat absorb weight covars
capture program drop reg_fila
program define reg_fila
    args ph edad cid analisis grp y est pop treat absorb wvar covars
    quietly count if !missing(`y')
    if r(N) < 200 exit
    * boottest tras reghdfe admite un solo conjunto de FE absorbido: se absorbe uno y el resto va como regresores
    * (mismo coeficiente). 2x2: celda absorbida + ola; DDD: celda x ola absorbida + celda x cobertura + ola x cobertura.
    if "`absorb'" == "grupo year" {
        local ab "grupo"
        local fx "i.year"
    }
    else {
        local ab "gy"
        local fx "i.grupo#c.pub c.pub#c.post"
    }
    capture quietly reghdfe `y' `treat' `covars' `fx' [aw = `wvar'] if !missing(`y'), absorb(`ab') vce(cluster provincia)
    local rcr = _rc
    if `rcr' {
        post `ph' (`edad') ("`cid'") ("`analisis'") ("`grp'") ("`y'") ("`est'") ("`pop'") (.) (.) (.) (.) (.) (.) (`rcr') (.)
        exit
    }
    local b  = _b[`treat']
    local se = _se[`treat']
    if `se' == 0 | missing(`se') exit      // efecto omitido por colinealidad
    local N  = e(N)
    local G  = e(N_clust)
    local pc = 2 * ttail(`G' - 1, abs(`b' / `se'))
    local pw = .
    capture boottest `treat', reps($reps) seed($seed) cluster(provincia) weighttype(rademacher) nograph
    local rcb = _rc
    if !`rcb' local pw = r(p)
    post `ph' (`edad') ("`cid'") ("`analisis'") ("`grp'") ("`y'") ("`est'") ("`pop'") (`b') (`se') (`pc') (`pw') (`N') (`G') (0) (`rcb')
end

*==============================================================================
* 3. Bucle: muestras de edad x comparaciones x outcomes
*==============================================================================
* Cada fila de la lista: cid analisis target controles(separados por coma) y0 y1
local specs `"C1|R1|1|0|2009|2013 C2|R1|1|2,3|2009|2013 C3|R1|1|0,2,3|2009|2013 C4|R1|1|0|2009|2018 C5|R2|2|0|2013|2018 C6|R2|2|0|2009|2013 C7|R3|3|0|2009|2013"'

foreach e in 18 35 40 {
    foreach sp of local specs {
        tokenize "`sp'", parse("|")
        local cid  "`1'"
        local an   "`3'"
        local tg   "`5'"
        local ctl  "`7'"
        local y0   "`9'"
        local y1   "`11'"

        use `base', clear
        keep if edad >= `e'
        keep if inlist(year, `y0', `y1') & inlist(plan_redes, `tg', `ctl')

        * Comparaciones validas: R1 nunca es control de R2 o R3; controles y tratados sin tratar en la ola base
        assert plan_redes != 1 if plan_redes != `tg'
        assert d_redes == 0 if plan_redes != `tg'
        assert d_redes == 0 if plan_redes == `tg' & year == `y0'
        * R2 y R3 solo pueden ser control de R1 (aun sin tratar); para R2 y R3 el unico control es plan_redes == 0
        if `tg' != 1 assert plan_redes == 0 if plan_redes != `tg'
        * la etapa tratada esta tratada en la ola final salvo en los placebos (C6 y C7)
        if !inlist("`cid'", "C6", "C7") assert d_redes == 1 if plan_redes == `tg' & year == `y1'
        if  inlist("`cid'", "C6", "C7") assert d_redes == 0 if plan_redes == `tg' & year == `y1'

        gen byte tr   = (plan_redes == `tg')
        gen byte post = (year == `y1')
        gen byte did  = tr * post
        gen byte did3 = did * pub
        egen long gy = group(grupo year)
        egen long gp = group(grupo pub)
        egen long yp = group(year pub)
        gen byte t = post + 1            // 1 = ola base, 2 = ola final (csdid de dos olas)
        gen byte g = 2 * tr              // 2 = tratada en la segunda ola; 0 = control

        display as text _n(2) "=== edad >= `e' | `cid' | etapa `tg' vs {`ctl'} | `y0'-`y1' ==========="
        tab plan_redes year if pub == 1

        tempfile par
        save `par'

        foreach grp in primarios secundarios placebos {
            local gname = substr("`grp'", 1, 3)
            foreach y of global `grp' {
                use `par', clear
                * --- poblacion publica: X0, X1, X2 ---
                preserve
                keep if pub == 1
                reg_fila `ph' `e' `cid' `an' `gname' `y' X0 pub did "grupo year" ponderador ""
                reg_fila `ph' `e' `cid' `an' `gname' `y' X1 pub did "grupo year" ponderador "$X1"
                reg_fila `ph' `e' `cid' `an' `gname' `y' X2 pub did "grupo year" ponderador "$X2"
                * --- IPW e IPW + X1 ---
                keep if !missing(`y')
                capture mk_ipw
                if !_rc {
                    drop if w_ipw == 0 | missing(w_ipw)
                    reg_fila `ph' `e' `cid' `an' `gname' `y' IPW pub did "grupo year" w_ipw ""
                    reg_fila `ph' `e' `cid' `an' `gname' `y' IPW_X1 pub did "grupo year" w_ipw "$X1"
                }
                restore
                * --- csdid dripw de dos olas (solo outcomes primarios y placebos) ---
                if "`grp'" != "secundarios" {
                    preserve
                    keep if pub == 1 & !missing(`y')
                    local nms "X0 X1"
                    local xcs1 ""
                    local xcs2 "$X1"
                    forvalues k = 1/2 {
                        local nm : word `k' of `nms'
                        capture quietly csdid `y' `xcs`k'' [iw = ponderador], time(t) gvar(g) method(dripw) cluster(provincia)
                        if !_rc {
                            capture quietly estat simple
                            if !_rc {
                                capture matrix R = r(table)
                                if !_rc {
                                    local b  = R[1,1]
                                    local se = R[2,1]
                                    post `ph' (`e') ("`cid'") ("`an'") ("`gname'") ("`y'") ("DR_`nm'") ("pub") (`b') (`se') (.) (.) (`=_N') (.) (0) (.)
                                }
                            }
                        }
                    }
                    restore
                }
                * --- triple diferencia ---
                reg_fila `ph' `e' `cid' `an' `gname' `y' DDD_X0 ddd did3 "gy gp yp" ponderador ""
                if "`grp'" == "primarios" reg_fila `ph' `e' `cid' `an' `gname' `y' DDD_X1 ddd did3 "gy gp yp" ponderador "$X1"
                * --- DiD en la poblacion con cobertura (componente de la DDD) ---
                preserve
                keep if pub == 0
                reg_fila `ph' `e' `cid' `an' `gname' `y' X0 cob did "grupo year" ponderador ""
                restore
            }
        }
    }
}

postclose `ph'

*==============================================================================
* 4. Holm sobre los 4 primarios y exportacion
*==============================================================================
use "ENFR/09_resultados", clear
* Holm con m = 4 primarios fijo: si boottest fallo en un outcome, su p queda missing y no se corrige por menos
gen byte pri = (grp == "pri")
egen long cel = group(edad cid est pop)
bysort cel pri (p_wcb): gen double p_holm = (4 - _n + 1) * p_wcb if pri & !missing(p_wcb)
by cel pri: replace p_holm = max(p_holm, p_holm[_n-1]) if _n > 1 & !missing(p_holm)
replace p_holm = min(p_holm, 1) if !missing(p_holm)
drop pri
drop cel
save "ENFR/09_resultados", replace
export delimited using "ENFR/09_resultados.csv", replace

quietly count if missing(p_wcb) & substr(est, 1, 2) != "DR"
if r(N) > 0 display as error "AVISO: " r(N) " filas sin p_wcb (fallo de reghdfe o boottest): ver rc_reg y rc_boot"

display as text _n "Resultados primarios, 18+, C1 (principal R1):"
list est y b se p_wcb p_holm N if edad == 18 & cid == "C1" & grp == "pri" & pop == "pub", sepby(est) noobs

log close
