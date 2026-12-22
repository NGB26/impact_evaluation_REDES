/*==============================================================================
 05_did_larga_dosis.do
 Objetivo : Diferencia larga 2009-2018 (2x2 sin escalonamiento) con efectos fijos
            de celda y de provincia x ola. Tres familias de especificaciones:
              A. efecto de cada etapa (R1, R2, R3) frente a plan_redes == 0
              B. dosis continua: anios en REDES a la fecha de campo (pooled y
                 pendiente por etapa)
              C. placebo 2009-2013 en las etapas 2 y 3 (todavia no habian ingresado)
            Cada una con FE de celda (provincia x etapa) y ola, y con FE de celda
            y provincia x ola. Outcomes: presion, glucemia, trat_hiper, trat_diab;
            placebo de outcome: colesterol y trat_col.
 Inputs   : ENFR/enfr_analitica.dta                         (04_...do)
 Outputs  : ENFR/resultados_did_dosis.xlsx
 Autor    : Nicolas Garcia Balus
 Fecha    : 2026-12-22

 Notas (docs/DECISIONES.md, 2026-12-22):
  - Con solo 2009 y 2018 no hay escalonamiento: en 2009 nadie habia ingresado y en
    2018 estan tratadas todas las celdas con fecha salvo las de grupo_tipo == 4.
  - La dosis (meses_exposicion de 03, en anios) casi coincide con la etapa: R1 ~59-100
    meses en 2018, R2 ~18-50, R3 ~0-7 (lectura de fechas, sin ejecutar). La pendiente
    pooled mezcla "mas tiempo" con "etapa distinta". Se reporta tambien por etapa.
  - Comparar entre dosis exige un supuesto de tendencias paralelas mas fuerte que
    comparar contra no tratados (Callaway, Goodman-Bacon y Sant'Anna, 2024, NBER WP 32117).
  - Con provincia x ola solo cuentan las provincias con celdas plan_redes == 0 en
    2009 y en 2018 (tiene_control == 1).
  - Inferencia: cluster por provincia (24). El p-valor wild bootstrap se calcula con
    boottest si esta instalado y no falla; si no, queda en missing.
  - No hay variable de cancer en 01: el placebo de outcome es colesterol y trat_col.
==============================================================================*/

clear all
set more off

* Raiz del proyecto (unico lugar donde se define la ruta)
global root "C:/Users/NICOLASGA/OneDrive - Inter-American Development Bank Group/General - SCL_SPH_SPH_CAR/Productos de conocimiento/ESW Evaluación REDES/Bases de datos"
cd "$root"

capture which reghdfe
if _rc {
    display as error "Falta reghdfe: ssc install reghdfe (y ftools)"
    exit 199
}
capture which boottest
local hay_boottest = (_rc == 0)

use "ENFR/enfr_analitica", clear
keep if analisis == 1
recast int year
assert inlist(year, 2009, 2013, 2018)

*==============================================================================
* 1. Variables de tratamiento y controles de soporte
*==============================================================================
gen byte tr_r1 = (plan_redes == 1 & d_redes == 1)
gen byte tr_r2 = (plan_redes == 2 & d_redes == 1)
gen byte tr_r3 = (plan_redes == 3 & d_redes == 1)
gen double dosis_a = meses_exposicion / 12
gen double dosis_r1 = dosis_a * (plan_redes == 1)
gen double dosis_r2 = dosis_a * (plan_redes == 2)
gen double dosis_r3 = dosis_a * (plan_redes == 3)
gen byte tr_plac = (inlist(plan_redes, 2, 3) & year == 2013)

* 2009: nadie habia ingresado
assert d_redes == 0 & dosis_a == 0 if year == 2009
* En 2013 las etapas 2 y 3 todavia no habian ingresado
assert d_redes == 0 if year == 2013 & inlist(plan_redes, 2, 3)

* Provincias con celdas no tratadas (plan_redes == 0) en 2009 y en 2018
egen byte _c09 = max(plan_redes == 0 & year == 2009), by(provincia)
egen byte _c18 = max(plan_redes == 0 & year == 2018), by(provincia)
gen byte tiene_control = (_c09 == 1 & _c18 == 1)
drop _c09 _c18
label variable tiene_control "Provincia con celdas plan_redes == 0 en 2009 y 2018"

display as text _n "Observaciones por etapa y ola (muestra de analisis):"
tab plan_redes year
display as text _n "Dosis en anios por etapa y ola:"
bysort plan_redes year: summarize dosis_a
display as text _n "Provincias sin controles dentro de la provincia (quedan fuera con provincia x ola):"
tab provincia if tiene_control == 0 & year == 2018
display as text _n "Celdas en grupo_tipo 4 (etapa 1 a 3 sin ingreso hasta 2018; controles 'aun no tratados'):"
tab provincia plan_redes if grupo_tipo == 4 & year == 2018

*==============================================================================
* 2. Especificaciones
*==============================================================================
local outcomes  presion glucemia trat_hiper trat_diab
local placebos  colesterol trat_col

* s1..s8: nombre, variables de interes, condicion, efectos fijos
local n1 "A_etapas|FE celda + ola"
local v1 "tr_r1 tr_r2 tr_r3"
local c1 "year != 2013"
local a1 "grupo year"

local n2 "A_etapas|FE celda + provincia x ola"
local v2 "tr_r1 tr_r2 tr_r3"
local c2 "year != 2013 & tiene_control == 1"
local a2 "grupo provincia#year"

local n3 "B_dosis_pooled|FE celda + ola"
local v3 "dosis_a"
local c3 "year != 2013"
local a3 "grupo year"

local n4 "B_dosis_pooled|FE celda + provincia x ola"
local v4 "dosis_a"
local c4 "year != 2013 & tiene_control == 1"
local a4 "grupo provincia#year"

local n5 "B_dosis_por_etapa|FE celda + ola"
local v5 "dosis_r1 dosis_r2 dosis_r3"
local c5 "year != 2013"
local a5 "grupo year"

local n6 "B_dosis_por_etapa|FE celda + provincia x ola"
local v6 "dosis_r1 dosis_r2 dosis_r3"
local c6 "year != 2013 & tiene_control == 1"
local a6 "grupo provincia#year"

local n7 "C_placebo_2009_2013|FE celda + ola"
local v7 "tr_plac"
local c7 "year != 2018 & plan_redes != 1"
local a7 "grupo year"

local n8 "C_placebo_2009_2013|FE celda + provincia x ola"
local v8 "tr_plac"
local c8 "year != 2018 & plan_redes != 1 & tiene_control == 1"
local a8 "grupo provincia#year"

tempname post
tempfile res
postfile `post' str24 familia str40 fe str14 outcome str12 tipo_outcome str12 variable ///
    double(b se p p_wild) long(n) int(clusters) using `res', replace

forvalues s = 1/8 {
    gettoken fam fe : n`s', parse("|")
    local fe = substr("`fe'", 2, .)
    foreach tipo in principal placebo {
        local lista = cond("`tipo'" == "principal", "`outcomes'", "`placebos'")
        foreach y of local lista {
            quietly reghdfe `y' `v`s'' [pw = ponderador] if `c`s'', absorb(`a`s'') vce(cluster provincia)
            local N  = e(N)
            local K  = e(N_clust)
            local dfr = e(df_r)
            foreach v of local v`s' {
                local b  = _b[`v']
                local se = _se[`v']
                if missing(`b') | missing(`se') | `se' == 0 {
                    post `post' ("`fam'") ("`fe'") ("`y'") ("`tipo'") ("`v'") (.) (.) (.) (.) (`N') (`K')
                    continue
                }
                local pv = cond(missing(`dfr'), 2*normal(-abs(`b'/`se')), 2*ttail(`dfr', abs(`b'/`se')))
                local pw_ = .
                if `hay_boottest' {
                    capture quietly boottest `v', cluster(provincia) reps(999) seed(20261222) nograph
                    if _rc == 0 local pw_ = r(p)
                }
                post `post' ("`fam'") ("`fe'") ("`y'") ("`tipo'") ("`v'") (`b') (`se') (`pv') (`pw_') (`N') (`K')
            }
        }
    }
}
postclose `post'

*==============================================================================
* 3. Resultados
*==============================================================================
use `res', clear
gen double ic95_lo = b - 1.96 * se
gen double ic95_hi = b + 1.96 * se
format b se p p_wild ic95_lo ic95_hi %9.4f
order familia fe tipo_outcome outcome variable b se p p_wild ic95_lo ic95_hi n clusters
list familia fe outcome variable b se p p_wild n if tipo_outcome == "principal", sepby(familia fe) noobs
export excel using "ENFR/resultados_did_dosis.xlsx", firstrow(variables) replace
