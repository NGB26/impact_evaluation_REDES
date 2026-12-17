/*==============================================================================
 02_cobertura_plan_redes.do
 Objetivo : Incorporar a la ENFR unificada:
              - plan_redes      (2009, 2013, 2018): variable valida de REDES
              - cobertura_redes (solo 2005): unica opcion en 2005; provisorio
            Una sola columna por variable (valor de la ola de cada observacion),
            en lugar de las columnas por ola de main_dofile.do.
 Inputs   : ENFR/enfr_unificada.dta                              (01_enfr_unificada.do)
            Datos_BID/Enviadas_INDEC/ENFR_REDES_enviadaXINDEC2005.xls (cobertura_redes 2005)
            Datos_BID/enfr_2009_indec_planredes.txt              (plan_redes 2009)
            ENFR/Bases plan redes/plan_redes_id_limpio           (plan_redes 2013)
            ENFR/Bases plan redes/ENFR 2018 - Base para Plan Redes.txt (plan_redes 2018)
 Outputs  : ENFR/enfr_unificada_redes.dta
 Autor    : Nicolas Garcia Balus
 Fecha    : 2026-12-17

 Reglas (decision 2026-12-17 en docs/DECISIONES.md):
  - plan_redes es la unica variable valida de REDES en 2009, 2013 y 2018.
    cobertura_redes se conserva solo en 2005 (queda en missing en 2009-2018).
  - Llave de todos los merges: id + year (nunca id solo).
  - Duplicados en los archivos de INDEC: si el id-year se repite con el mismo
    valor, se conserva una copia; si se repite con valores en conflicto, el
    valor queda en missing y se informa el conteo. No se borran personas de la
    base.
  - plan_redes no existe en 2005 (queda en missing).
  - Codificacion: cobertura_redes 1 = Redes, 2 = No Redes (como en
    main_dofile.do); plan_redes 0 = No redes, 1 = R1, 2 = R2, 3 = R3
    (4 en el original se recodifica a 0).
  - Sin verificar: si plan_redes es la etapa fija de la localidad o el estado
    en cada ola (ver DECISIONES.md).
==============================================================================*/

clear all
set more off

* Raiz del proyecto (unico lugar donde se define la ruta)
global root "C:/Users/NICOLASGA/OneDrive - Inter-American Development Bank Group/General - SCL_SPH_SPH_CAR/Productos de conocimiento/ESW Evaluación REDES/Bases de datos"
cd "$root"

tempfile c2005 p2009 p2013 p2018


*==============================================================================
**# 1. cobertura_redes 2005 (xls enviado por INDEC)
*==============================================================================
import excel "$root/Datos_BID/Enviadas_INDEC/ENFR_REDES_enviadaXINDEC2005", clear firstrow
rename *, lower
keep id cobertura_redes
confirm numeric variable cobertura_redes
display as text _n "cobertura_redes 2005 (crudo):"
tab cobertura_redes, m

destring id, replace
recast double id
gen int year = 2005
drop if missing(id)

* Mismo id-year y mismo valor: una copia. Valores en conflicto: missing.
duplicates drop id year cobertura_redes, force
duplicates tag id year, gen(conflicto)
count if conflicto > 0
replace cobertura_redes = . if conflicto > 0
duplicates drop id year, force
drop conflicto

assert inlist(cobertura_redes, 1, 2) | missing(cobertura_redes)
save `c2005'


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

use `p2009', clear
append using `p2013' `p2018'
tempfile plan
save `plan'


*==============================================================================
**# 3. Pegado a la ENFR unificada
*==============================================================================
use "ENFR/enfr_unificada", clear

merge m:1 id year using `c2005', keep(master match) gen(_m_cob)
display as text _n "Resultado del merge de cobertura_redes (solo existe 2005):"
tab year _m_cob

merge m:1 id year using `plan', keep(master match) gen(_m_plan)
display as text _n "Resultado del merge de plan_redes (2009, 2013 y 2018):"
tab year _m_plan
drop _m_cob _m_plan

label define cobertura_redes 1 "Redes" 2 "No Redes"
label values cobertura_redes cobertura_redes
label define plan_redes 0 "No redes" 1 "R1" 2 "R2" 3 "R3"
label values plan_redes plan_redes

label variable cobertura_redes "Cobertura REDES (INDEC); solo 2005"
label variable plan_redes      "Plan REDES (R1/R2/R3) de la localidad en la ola"


*==============================================================================
**# 4. Controles
*==============================================================================
* cobertura_redes solo existe en 2005; plan_redes no existe en 2005
assert missing(cobertura_redes) if year != 2005
assert missing(plan_redes) if year == 2005

display as text _n "Provincia x plan_redes por ola:"
bysort year: tab provincia plan_redes, nof row

compress
save "ENFR/enfr_unificada_redes", replace

tab cobertura_redes year ,m
tab plan_redes year ,m
