/*==============================================================================
 02_cobertura_plan_redes.do
 Objetivo : Incorporar a la ENFR unificada:
              - cobertura_redes (2005, 2009, 2013, 2018)
              - plan_redes      (2009, 2013, 2018)
              - redes1_prov y redes1_ferrante (identificacion de REDES 1 de
                Ferrante, 2005, 2009 y 2013)
            Una sola columna por variable (valor de la ola de cada observacion),
            en lugar de las columnas por ola de main_dofile.do.
 Inputs   : ENFR/enfr_unificada.dta                              (01_enfr_unificada.do)
            Datos_BID/Enviadas_INDEC/ENFR_REDES_enviadaXINDEC{2005,2009,2013}.xls
            Datos_BID/enfr_2009_indec_planredes.txt              (plan_redes 2009)
            ENFR/Bases plan redes/plan_redes_id_limpio           (plan_redes 2013)
            ENFR/Bases plan redes/ENFR 2018 - Base para Plan Redes.txt (plan_redes 2018)
 Outputs  : ENFR/enfr_unificada_redes.dta
            logs/02_cobertura_plan_redes.log
 Autor    : Nicolas Garcia Balus
 Fecha    : 2026-12-17

 Reglas:
  - Llave de todos los merges: id + year (nunca id solo).
  - Duplicados en los archivos de INDEC: si el id-year se repite con el mismo
    valor, se conserva una copia; si se repite con valores en conflicto, el
    valor queda en missing y se informa el conteo en el log. No se borran
    personas de la base.
  - cobertura_redes 2018 NO viene de INDEC: se deriva de plan_redes 2018
    (>=1 -> Redes, 0 -> No Redes) y se marca en cobertura_redes_src = 2.
    Es un proxy; ver docs/DECISIONES.md.
  - plan_redes no existe en 2005 (queda en missing).
  - redes1_ferrante (analysis2005-09-13.do): marca de INDEC de cada ola == 1 y
    provincia entre las 11 de REDES 1. Es la via para seguir a REDES 1 desde 2005.
    No reemplaza a plan_redes como tratamiento desde 2009. La marca de 2009 es
    otra clasificacion que la de 2005 y 2013 (docs/DECISIONES.md, 2026-12-29).
    Queda en missing en 2018 (Ferrante no la cubre) y sin marca de INDEC
    (Ferrante la dejaba en 0).
  - Codificacion: cobertura_redes 1 = Redes, 2 = No Redes (como en
    main_dofile.do); plan_redes 0 = No redes, 1 = R1, 2 = R2, 3 = R3
    (4 en el original se recodifica a 0).
==============================================================================*/

clear all
set more off

* Raiz del proyecto (unico lugar donde se define la ruta)
global root "C:/Users/NICOLASGA/OneDrive - Inter-American Development Bank Group/General - SCL_SPH_SPH_CAR/Productos de conocimiento/ESW Evaluación REDES/Bases de datos"
cd "$root"

capture mkdir "logs"
capture log close
log using "logs/02_cobertura_plan_redes.log", replace text

tempfile c2005 c2009 c2013 p2009 p2013 p2018


*==============================================================================
**# 1. cobertura_redes 2005, 2009 y 2013 (xls enviados por INDEC)
*==============================================================================
foreach y in 2005 2009 2013 {
    import excel "$root/Datos_BID/Enviadas_INDEC/ENFR_REDES_enviadaXINDEC`y'", clear firstrow
    rename *, lower
    keep id cobertura_redes
    confirm numeric variable cobertura_redes
    display as text _n "cobertura_redes `y' (crudo):"
    tab cobertura_redes, m

    destring id, replace
    recast double id
    gen int year = `y'
    drop if missing(id)

    * Mismo parche de id que 01 (y que Ferrante aplica tambien al archivo de INDEC):
    * sin esto, esa persona de 2005 queda sin marca.
    replace id = 111116100362 if id == 6100362 & year == 2005

    * Mismo id-year y mismo valor: una copia. Valores en conflicto: missing.
    duplicates drop id year cobertura_redes, force
    duplicates tag id year, gen(conflicto)
    count if conflicto > 0
    replace cobertura_redes = . if conflicto > 0
    duplicates drop id year, force
    drop conflicto

    assert inlist(cobertura_redes, 1, 2) | missing(cobertura_redes)
    gen byte cobertura_redes_src = 1
    save `c`y''
}


*==============================================================================
**# 2. plan_redes 2009, 2013 y 2018
*==============================================================================
foreach y in 2009 2013 2018 {
    if `y' == 2009 {
        import delimited "$root/Datos_BID/enfr_2009_indec_planredes.txt", clear
        rename identifi id
    }
    if `y' == 2013 {
        import excel "$root/ENFR/Bases plan redes/plan_redes_id_limpio", clear firstrow
        rename *, lower
    }
    if `y' == 2018 {
        import delimited "$root/ENFR/Bases plan redes/ENFR 2018 - Base para Plan Redes.txt", clear
    }

    keep id plan_redes
    confirm numeric variable plan_redes
    display as text _n "plan_redes `y' (crudo):"
    tab plan_redes, m

    destring id, replace
    recast double id
    gen int year = `y'
    drop if missing(id)

    duplicates drop id year plan_redes, force
    duplicates tag id year, gen(conflicto)
    count if conflicto > 0
    replace plan_redes = . if conflicto > 0
    duplicates drop id year, force
    drop conflicto

    * 4 = "no redes" en el original -> 0
    replace plan_redes = 0 if plan_redes == 4
    assert inlist(plan_redes, 0, 1, 2, 3) | missing(plan_redes)
    save `p`y''
}


*==============================================================================
**# 3. cobertura_redes 2018: derivada de plan_redes 2018
*==============================================================================
use `p2018', clear
gen byte cobertura_redes = cond(plan_redes >= 1, 1, 2) if !missing(plan_redes)
gen byte cobertura_redes_src = 2
keep id year cobertura_redes cobertura_redes_src

append using `c2005' `c2009' `c2013'
tempfile cob
save `cob'

use `p2009', clear
append using `p2013' `p2018'
tempfile plan
save `plan'


*==============================================================================
**# 4. Pegado a la ENFR unificada
*==============================================================================
use "ENFR/enfr_unificada", clear

merge m:1 id year using `cob', keep(master match) gen(_m_cob)
display as text _n "Resultado del merge de cobertura_redes (por ola):"
tab year _m_cob

merge m:1 id year using `plan', keep(master match) gen(_m_plan)
display as text _n "Resultado del merge de plan_redes (por ola):"
tab year _m_plan
drop _m_cob _m_plan

label define cobertura_redes 1 "Redes" 2 "No Redes"
label values cobertura_redes cobertura_redes
label define plan_redes 0 "No redes" 1 "R1" 2 "R2" 3 "R3"
label values plan_redes plan_redes
label define cob_src 1 "INDEC (xls)" 2 "Derivada de plan_redes 2018"
label values cobertura_redes_src cob_src

label variable cobertura_redes     "Cobertura REDES de la localidad en la ola (INDEC)"
label variable cobertura_redes_src "Fuente de cobertura_redes"
label variable plan_redes          "Plan REDES (R1/R2/R3) de la localidad en la ola"


*--- REDES 1 segun Ferrante -------------------------------------------------
* 11 provincias (codigos INDEC, como en analysis2005-09-13.do): Buenos Aires,
* Corrientes, Chaco, Chubut, Formosa, Jujuy, Misiones, Neuquen,
* Rio Negro, Santiago del Estero y Tucuman.
gen byte redes1_prov = inlist(provincia, 6, 18, 22, 26, 34, 38, 54, 58, 62, 86, 90)
gen byte redes1_ferrante = (cobertura_redes == 1 & redes1_prov == 1) ///
    if inlist(year, 2005, 2009, 2013) & !missing(cobertura_redes)

label define redes1_prov 0 "Resto" 1 "Provincia REDES 1"
label values redes1_prov redes1_prov
label define redes1_ferrante 0 "Resto" 1 "REDES 1 (Ferrante)"
label values redes1_ferrante redes1_ferrante
label variable redes1_prov     "Provincia de REDES 1 (lista de Ferrante)"
label variable redes1_ferrante "REDES 1 segun Ferrante: marca INDEC de la ola x provincia R1 (2005-2013)"


*==============================================================================
**# 5. Controles
*==============================================================================
* La ENFR 2005 tiene que estar en la base y tener marca de INDEC
quietly count if year == 2005 & redes1_ferrante == 1
assert r(N) > 0

display as text _n "Sin marca de INDEC (redes1_ferrante en missing), 2005-2013:"
tab year if missing(redes1_ferrante) & year <= 2013

display as text _n "redes1_ferrante por ola:"
tab year redes1_ferrante, m row

* plan_redes no existe en 2005
assert missing(plan_redes) if year == 2005

display as text _n "cobertura_redes por ola (incluye missing):"
tab year cobertura_redes, m row

display as text _n "plan_redes por ola (incluye missing):"
tab year plan_redes, m row

display as text _n "cobertura_redes x plan_redes (2009, 2013 y 2018):"
bysort year: tab cobertura_redes plan_redes if inlist(year, 2009, 2013, 2018), m

display as text _n "Provincia x cobertura_redes:"
bysort year: tab provincia cobertura_redes, nof row

compress
save "ENFR/enfr_unificada_redes", replace

tab cobertura_redes year ,m 
tab plan_redes year ,m 


capture log close
