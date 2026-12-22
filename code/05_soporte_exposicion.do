/*==============================================================================
 05_soporte_exposicion.do
 Objetivo : Mostrar el soporte de la exposicion (meses en REDES) por celda
            provincia x etapa y por ola, para decidir si se puede estimar una
            respuesta por tiempo de exposicion (bins o pendiente) y no solo el
            2x2 por cohorte. No estima nada.
 Inputs   : ENFR/enfr_analitica.dta                         (04_...do)
 Outputs  : ENFR/tabla_soporte_celdas.xlsx   (meses y N por celda y ola)
            ENFR/tabla_soporte_bins.xlsx     (N de observaciones y de celdas por
                                              etapa, ola y bin de meses)
 Autor    : Nicolas Garcia Balus
 Fecha    : 2026-12-22

 Notas:
  - meses_en_redes (03) = (fecha de campo - fecha de ingreso de la etapa) / 30,4375;
    negativo = todavia no ingreso. Es una fecha por provincia y etapa, no por
    localidad; solo Buenos Aires etapa 1 puede variar dentro de la celda.
  - Muestra: analisis == 1 (04) y plan_redes 1 a 3. Los no tratados
    (plan_redes == 0) no tienen fecha y no entran en estas tablas.
==============================================================================*/

clear all
set more off

* Raiz del proyecto (unico lugar donde se define la ruta)
global root "C:/Users/NICOLASGA/OneDrive - Inter-American Development Bank Group/General - SCL_SPH_SPH_CAR/Productos de conocimiento/ESW Evaluación REDES/Bases de datos"
cd "$root"

use "ENFR/enfr_analitica", clear
keep if analisis == 1 & inlist(plan_redes, 1, 2, 3) & !missing(meses_en_redes)

* Bins de meses en REDES (negativos = meses que faltaban para ingresar)
gen byte bin_meses = .
replace bin_meses = 1 if meses_en_redes <  -36
replace bin_meses = 2 if meses_en_redes >= -36 & meses_en_redes < -12
replace bin_meses = 3 if meses_en_redes >= -12 & meses_en_redes <   0
replace bin_meses = 4 if meses_en_redes >=   0 & meses_en_redes <  12
replace bin_meses = 5 if meses_en_redes >=  12 & meses_en_redes <  24
replace bin_meses = 6 if meses_en_redes >=  24 & meses_en_redes <  48
replace bin_meses = 7 if meses_en_redes >=  48
label define bin_l 1 "< -36" 2 "-36 a -12" 3 "-12 a 0" 4 "0 a 12" 5 "12 a 24" 6 "24 a 48" 7 ">= 48"
label values bin_meses bin_l
label variable bin_meses "Meses en REDES a la fecha de campo, en bins"

*==============================================================================
* 1. Rango de meses por etapa y ola
*==============================================================================
display as text _n "Meses en REDES por etapa y ola (observaciones):"
bysort plan_redes year: summarize meses_en_redes

*==============================================================================
* 2. Una fila por celda provincia x etapa: meses y N por ola
*==============================================================================
preserve
collapse (mean) meses = meses_en_redes (min) meses_min = meses_en_redes ///
    (max) meses_max = meses_en_redes (count) n = id, by(provincia plan_redes gvar year)
* La fecha es de la celda: el rango dentro de la celda solo difiere en Buenos Aires etapa 1
count if meses_max - meses_min > 0.01
display as text "Celdas-ola con meses distintos dentro de la celda: " r(N)
drop meses_min meses_max
reshape wide meses n, i(provincia plan_redes gvar) j(year)
list, sepby(plan_redes) noobs
export excel using "ENFR/tabla_soporte_celdas.xlsx", firstrow(variables) replace
restore

*==============================================================================
* 3. Soporte por bin: observaciones y celdas
*==============================================================================
egen byte _tag = tag(grupo year bin_meses)
display as text _n "Observaciones por bin de meses y ola:"
tab bin_meses year, m
display as text _n "Observaciones por bin de meses y etapa:"
tab bin_meses plan_redes, m

preserve
collapse (sum) n_celdas = _tag (count) n_obs = id, by(plan_redes year bin_meses)
list, sepby(year) noobs
export excel using "ENFR/tabla_soporte_bins.xlsx", firstrow(variables) replace
restore
