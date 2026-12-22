/*==============================================================================
 05_did_larga_dosis.do
 Objetivo : (1) tiempo de exposicion por celda provincia x etapa, (2) variables de
            tratamiento continuo y (3) especificaciones de diferencia larga
            2009-2018 con reg, xtreg, reghdfe y csdid.
 Inputs   : ENFR/enfr_analitica.dta                         (04_...do)
 Outputs  : ENFR/resultados_<outcome>.csv   (un archivo por outcome)
 Autor    : Nicolas Garcia Balus
 Fecha    : 2026-12-22

 Notas (docs/DECISIONES.md, 2026-12-22):
  - En 2009 nadie habia ingresado a REDES; en 2018 estan tratadas todas las celdas
    con fecha salvo grupo_tipo == 4. Con 2009 y 2018 no hay escalonamiento.
  - FE de celda (grupo = provincia x etapa) y ola; con provincia x ola solo cuentan
    las provincias con celdas plan_redes == 0 en 2009 y 2018 (tiene_control).
  - La dosis casi coincide con la etapa: la pendiente pooled mezcla tiempo con etapa.
  - Outcomes colesterol y trat_col = placebo (no hay variable de cancer en 01).
  - Requiere reghdfe, csdid y esttab (ssc install reghdfe csdid estout).
==============================================================================*/

clear all
set more off

* Raiz del proyecto (unico lugar donde se define la ruta)
global root "C:/Users/NICOLASGA/OneDrive - Inter-American Development Bank Group/General - SCL_SPH_SPH_CAR/Productos de conocimiento/ESW Evaluación REDES/Bases de datos"
cd "$root"

foreach c in reghdfe csdid esttab {
    capture which `c'
    if _rc {
        display as error "Falta `c' (ssc install reghdfe csdid estout)"
        exit 199
    }
}

use "ENFR/enfr_analitica", clear
keep if analisis == 1
recast int year

*==============================================================================
* 1. Tiempo de exposicion por celda provincia x etapa
*==============================================================================
* meses_en_redes (03) = (fecha de campo - fecha de ingreso de la etapa) / 30,4375;
* negativo = todavia no ingreso. La fecha es de la celda provincia x etapa.
bysort grupo year: egen double meses_celda = mean(meses_en_redes)
bysort grupo year: egen double _mmin = min(meses_en_redes)
bysort grupo year: egen double _mmax = max(meses_en_redes)
count if _mmax - _mmin > 0.01 & !missing(_mmin)
display as text "Observaciones en celdas con meses distintos (solo Buenos Aires etapa 1): " r(N)
drop _mmin _mmax

display as text _n "Meses en REDES por etapa y ola (observaciones):"
bysort year: tabstat meses_en_redes, by(plan_redes) statistics(n min mean max) columns(statistics)

*==============================================================================
* 2. Variables de tratamiento continuo
*==============================================================================
* meses_exposicion (03) = meses en REDES censurados en 0; vale 0 para plan_redes == 0
gen double dosis_a  = meses_exposicion / 12
gen double dosis_r1 = dosis_a * (plan_redes == 1)
gen double dosis_r2 = dosis_a * (plan_redes == 2)
gen double dosis_r3 = dosis_a * (plan_redes == 3)

* Tratamiento binario por etapa (frente a plan_redes == 0) y placebo 2009-2013
gen byte tr_r1   = (plan_redes == 1 & d_redes == 1)
gen byte tr_r2   = (plan_redes == 2 & d_redes == 1)
gen byte tr_r3   = (plan_redes == 3 & d_redes == 1)
gen byte tr_plac = (inlist(plan_redes, 2, 3) & year == 2013)

* Controles dentro de la provincia: celdas plan_redes == 0 en 2009 y en 2018
egen byte _c09 = max(plan_redes == 0 & year == 2009), by(provincia)
egen byte _c18 = max(plan_redes == 0 & year == 2018), by(provincia)
gen byte tiene_control = (_c09 == 1 & _c18 == 1)
drop _c09 _c18

* Muestras
gen byte m2x2   = (year != 2013)                                  // diferencia larga
gen byte m2x2c  = (year != 2013 & tiene_control == 1)             // con controles en la provincia
gen byte mplac  = (year != 2018 & plan_redes != 1)                // placebo 2009-2013

* Chequeos
assert dosis_a == 0 & d_redes == 0 if year == 2009
assert d_redes == 0 if year == 2013 & inlist(plan_redes, 2, 3)
bysort plan_redes year: summarize dosis_a
tab provincia if tiene_control == 0 & year == 2018

*==============================================================================
* 3. Especificaciones
*==============================================================================
xtset grupo                                   // panel de celdas (corte transversal repetido)

foreach y of varlist presion glucemia trat_hiper trat_diab colesterol trat_col {

    display as text _n "==================== `y' ===================="
    eststo clear

    * 3.1 reg: dosis con efectos fijos de celda y ola como dummies
    eststo m_reg: reg `y' dosis_a i.grupo i.year [pw = ponderador] if m2x2, vce(cluster provincia)

    * 3.2 xtreg: mismo modelo con efecto fijo de celda (debe coincidir con reg)
    eststo m_xtreg: xtreg `y' dosis_a i.year [pw = ponderador] if m2x2, fe vce(cluster provincia)

    * 3.3 reghdfe: celda y ola, y celda y provincia x ola
    eststo m_hdfe:  reghdfe `y' dosis_a [pw = ponderador] if m2x2, absorb(grupo year) vce(cluster provincia)
    eststo m_hdfep: reghdfe `y' dosis_a [pw = ponderador] if m2x2c, absorb(grupo provincia#year) vce(cluster provincia)

    * 3.4 reghdfe: pendiente por etapa y efecto de cada etapa frente a plan_redes == 0
    eststo m_eta:   reghdfe `y' dosis_r1 dosis_r2 dosis_r3 [pw = ponderador] if m2x2c, absorb(grupo provincia#year) vce(cluster provincia)
    eststo m_bin:   reghdfe `y' tr_r1 tr_r2 tr_r3 [pw = ponderador] if m2x2c, absorb(grupo provincia#year) vce(cluster provincia)

    * 3.5 reghdfe: placebo 2009-2013 en etapas 2 y 3
    eststo m_plac:  reghdfe `y' tr_plac [pw = ponderador] if mplac, absorb(grupo year) vce(cluster provincia)

    esttab m_reg m_xtreg m_hdfe m_hdfep m_eta m_bin m_plac using "ENFR/resultados_`y'.csv", ///
        keep(dosis_a dosis_r1 dosis_r2 dosis_r3 tr_r1 tr_r2 tr_r3 tr_plac) ///
        b(4) se(4) star(* 0.10 ** 0.05 *** 0.01) stats(N) replace csv

    * 3.6 csdid: cohortes gvar de 04 (2013, 2018, 0 = nunca / sin ingreso hasta 2018),
    *     corte transversal repetido, controles nunca tratados y aun no tratados
    *     (la base en memoria ya es la muestra de analisis)
    csdid `y' [iw = ponderador], time(year) gvar(gvar) method(dripw) cluster(provincia)
    estat simple
    estat group
    estat event
    estat calendar
    csdid `y' [iw = ponderador], time(year) gvar(gvar) method(dripw) cluster(provincia) notyet
    estat simple
}
