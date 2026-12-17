/*==============================================================================
 02_cobertura_plan_redes.do
 Objetivo : Incorporar a la ENFR unificada:
              - cobertura_redes (2005, 2009, 2013, 2018)
              - plan_redes      (2009, 2013, 2018)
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
log using "logs/02_cobertura_plan_redes.log", replace text


*------------------------------------------------------------------------------
* Programas auxiliares
*------------------------------------------------------------------------------
* id numerico (double), igual que en 01
capture program drop _idnum
program define _idnum
    capture confirm string variable id
    if !_rc destring id, replace
    recast double id
end

* Deja una fila por id-year en el archivo de INDEC
capture program drop _dedup
program define _dedup
    args v
    drop if missing(id)
    * 1) Mismo id-year y mismo valor: una copia
    duplicates drop id year `v', force
    * 2) Lo que siga repetido tiene valores en conflicto: missing
    duplicates tag id year, gen(_c)
    quietly count if _c > 0
    display as text "`v': " r(N) " obs. con id-year repetido y valores en conflicto -> missing"
    replace `v' = . if _c > 0
    duplicates drop id year, force
    drop _c
    isid id year
end


*==============================================================================
**# 1. cobertura_redes 2005, 2009 y 2013 (xls enviados por INDEC)
*==============================================================================
tempfile cob plan
local primero = 1

foreach y in 2005 2009 2013 {
    import excel "$root/Datos_BID/Enviadas_INDEC/ENFR_REDES_enviadaXINDEC`y'", clear firstrow
    rename *, lower
    keep id cobertura_redes
    confirm numeric variable cobertura_redes
    display as text _n "cobertura_redes `y' (crudo):"
    tab cobertura_redes, m

    _idnum
    gen int year = `y'
    _dedup cobertura_redes

    assert inlist(cobertura_redes, 1, 2) | missing(cobertura_redes)
    gen byte cobertura_redes_src = 1

    if `primero' {
        save `cob', replace
        local primero = 0
    }
    else {
        append using `cob'
        save `cob', replace
    }
}


*==============================================================================
**# 2. plan_redes 2009, 2013 y 2018
*==============================================================================
local primero = 1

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

    _idnum
    gen int year = `y'
    _dedup plan_redes

    * 4 = "no redes" en el original -> 0
    replace plan_redes = 0 if plan_redes == 4
    assert inlist(plan_redes, 0, 1, 2, 3) | missing(plan_redes)

    if `primero' {
        save `plan', replace
        local primero = 0
    }
    else {
        append using `plan'
        save `plan', replace
    }
}


*==============================================================================
**# 3. cobertura_redes 2018: derivada de plan_redes 2018
*==============================================================================
use `plan', clear
keep if year == 2018
gen byte cobertura_redes = cond(plan_redes >= 1, 1, 2) if !missing(plan_redes)
gen byte cobertura_redes_src = 2
keep id year cobertura_redes cobertura_redes_src

append using `cob'
isid id year
save `cob', replace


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


*==============================================================================
**# 5. Controles
*==============================================================================
* plan_redes no existe en 2005
assert missing(plan_redes) if year == 2005

display as text _n "cobertura_redes por ola (incluye missing):"
tab year cobertura_redes, m row

display as text _n "plan_redes por ola (incluye missing):"
tab year plan_redes, m row

display as text _n "cobertura_redes x plan_redes (2013 y 2018):"
bysort year: tab cobertura_redes plan_redes if inlist(year, 2013, 2018), m

display as text _n "Provincia x cobertura_redes:"
bysort year: tab provincia cobertura_redes, nof row

compress
save "ENFR/enfr_unificada_redes", replace

log close
