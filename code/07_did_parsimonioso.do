/*==============================================================================
 07_did_parsimonioso.do
 Objetivo : Version sencilla del DiD 2009-2018, sin loops y sin placebos, para los
            cuatro outcomes (presion, glucemia, trat_hiper, trat_diab):
            (1) diferencia larga 2009-2018 con efectos fijos de celda y ola:
                A) tratamiento binario, B) un binario por etapa, C) dosis en anios,
                D) binario con pesos IPW (ATT), E) binario con provincia x ola;
            (2) csdid clasico con las dos olas (2009 y 2018);
            (3) did_multiplegt_dyn binario con las tres olas.
 Inputs   : ENFR/enfr_analitica.dta                         (04_...do)
 Outputs  : ENFR/res07_<outcome>.csv y ENFR/07_did_parsimonioso.log
 Autor    : Nicolas Garcia Balus
 Fecha    : 2026-12-24 (no probado en Stata)

 Notas (docs/DECISIONES.md, 2026-12-24):
  - Poblacion: cobertura publica y edad >= edad_min (18 por defecto; poner 40 para
    replicar la muestra de los do-files 05 y 06).
  - Se excluyen grupo_tipo == 4 (etapas sin ingreso hasta 2019) y celdas con ingreso a
    menos de 1 mes del campo (celda_cercana). Asi, en 2018 d_redes == (plan_redes > 0).
  - Comparacion = plan_redes == 0 (nunca REDES), dentro y entre provincias. El FE de
    provincia x ola queda solo como robustez (columna E).
  - Pendiente: wild cluster bootstrap (24 clusters) y outcomes no condicionados.
  - Requiere reghdfe, csdid, esttab, did_multiplegt_dyn y gtools.
==============================================================================*/

clear all
set more off

* Raiz del proyecto (unico lugar donde se define la ruta)
global root "C:/Users/NICOLASGA/OneDrive - Inter-American Development Bank Group/General - SCL_SPH_SPH_CAR/Productos de conocimiento/ESW Evaluación REDES/Bases de datos"
cd "$root"

* Edad minima de la muestra (18 = adultos; 40 = muestra de los do-files 05 y 06)
global edad_min 18

capture log close
log using "ENFR/07_did_parsimonioso.log", replace text

foreach cmd in reghdfe csdid esttab did_multiplegt_dyn gtools {
    capture which `cmd'
    if _rc {
        display as error "Falta `cmd' (ssc install `cmd'; esttab viene en estout)"
        exit 199
    }
}

*==============================================================================
* 0. Muestra y variables
*==============================================================================
use "ENFR/enfr_analitica", clear
recast int year

keep if cobertura == 0 & edad >= $edad_min & d_valida == 1
drop if grupo_tipo == 4 | celda_cercana == 1

* Tratamiento y dosis (en anios de exposicion en la ola)
gen double dosis_a = meses_exposicion / 12
gen byte tr_r1 = (plan_redes == 1 & year == 2018)
gen byte tr_r2 = (plan_redes == 2 & year == 2018)
gen byte tr_r3 = (plan_redes == 3 & year == 2018)

* Chequeos: nadie tratado en 2009; en 2018 tratado = pertenece a una etapa
assert d_redes == 0 if year == 2009
assert d_redes == (plan_redes > 0) if year == 2018

display as text _n "Observaciones por etapa y ola (muestra con edad >= $edad_min):"
tab plan_redes year

* Pesos IPW (ATT): reponderan a los controles (plan_redes == 0) para que se parezcan
* a las localidades REDES en edad, sexo, secundario y trabajo, ola por ola.
gen byte en_etapa = (plan_redes > 0)
gen byte mcov = !missing(sexo, edad, secundario, laboral)
logit en_etapa i.year##(c.edad i.sexo i.secundario i.laboral) [pw = ponderador] if mcov
predict double ps if mcov, pr
gen double w_ipw = ponderador * cond(en_etapa == 1, 1, ps / (1 - ps)) if mcov

*==============================================================================
* 1. Diferencia larga 2009-2018 (2 olas): efectos fijos de celda (grupo) y ola
*==============================================================================
preserve
keep if inlist(year, 2009, 2018)

*---- presion
eststo clear
eststo presion_A: reghdfe presion d_redes [pw = ponderador], absorb(grupo year) vce(cluster provincia)
eststo presion_B: reghdfe presion tr_r1 tr_r2 tr_r3 [pw = ponderador], absorb(grupo year) vce(cluster provincia)
eststo presion_C: reghdfe presion dosis_a [pw = ponderador], absorb(grupo year) vce(cluster provincia)
eststo presion_D: reghdfe presion d_redes [pw = w_ipw] if mcov, absorb(grupo year) vce(cluster provincia)
eststo presion_E: reghdfe presion d_redes [pw = ponderador], absorb(grupo provincia#year) vce(cluster provincia)
esttab presion_* using "ENFR/res07_presion.csv", replace b(4) se(4) star(* 0.10 ** 0.05 *** 0.01) ///
    keep(d_redes tr_r1 tr_r2 tr_r3 dosis_a) stats(N N_clust r2, labels("N" "Clusters" "R2")) ///
    mtitles("A binario" "B por etapa" "C dosis" "D IPW" "E prov x ola") title("presion")

*---- glucemia
eststo clear
eststo glucemia_A: reghdfe glucemia d_redes [pw = ponderador], absorb(grupo year) vce(cluster provincia)
eststo glucemia_B: reghdfe glucemia tr_r1 tr_r2 tr_r3 [pw = ponderador], absorb(grupo year) vce(cluster provincia)
eststo glucemia_C: reghdfe glucemia dosis_a [pw = ponderador], absorb(grupo year) vce(cluster provincia)
eststo glucemia_D: reghdfe glucemia d_redes [pw = w_ipw] if mcov, absorb(grupo year) vce(cluster provincia)
eststo glucemia_E: reghdfe glucemia d_redes [pw = ponderador], absorb(grupo provincia#year) vce(cluster provincia)
esttab glucemia_* using "ENFR/res07_glucemia.csv", replace b(4) se(4) star(* 0.10 ** 0.05 *** 0.01) ///
    keep(d_redes tr_r1 tr_r2 tr_r3 dosis_a) stats(N N_clust r2, labels("N" "Clusters" "R2")) ///
    mtitles("A binario" "B por etapa" "C dosis" "D IPW" "E prov x ola") title("glucemia")

*---- trat_hiper
eststo clear
eststo trat_hiper_A: reghdfe trat_hiper d_redes [pw = ponderador], absorb(grupo year) vce(cluster provincia)
eststo trat_hiper_B: reghdfe trat_hiper tr_r1 tr_r2 tr_r3 [pw = ponderador], absorb(grupo year) vce(cluster provincia)
eststo trat_hiper_C: reghdfe trat_hiper dosis_a [pw = ponderador], absorb(grupo year) vce(cluster provincia)
eststo trat_hiper_D: reghdfe trat_hiper d_redes [pw = w_ipw] if mcov, absorb(grupo year) vce(cluster provincia)
eststo trat_hiper_E: reghdfe trat_hiper d_redes [pw = ponderador], absorb(grupo provincia#year) vce(cluster provincia)
esttab trat_hiper_* using "ENFR/res07_trat_hiper.csv", replace b(4) se(4) star(* 0.10 ** 0.05 *** 0.01) ///
    keep(d_redes tr_r1 tr_r2 tr_r3 dosis_a) stats(N N_clust r2, labels("N" "Clusters" "R2")) ///
    mtitles("A binario" "B por etapa" "C dosis" "D IPW" "E prov x ola") title("trat_hiper")

*---- trat_diab
eststo clear
eststo trat_diab_A: reghdfe trat_diab d_redes [pw = ponderador], absorb(grupo year) vce(cluster provincia)
eststo trat_diab_B: reghdfe trat_diab tr_r1 tr_r2 tr_r3 [pw = ponderador], absorb(grupo year) vce(cluster provincia)
eststo trat_diab_C: reghdfe trat_diab dosis_a [pw = ponderador], absorb(grupo year) vce(cluster provincia)
eststo trat_diab_D: reghdfe trat_diab d_redes [pw = w_ipw] if mcov, absorb(grupo year) vce(cluster provincia)
eststo trat_diab_E: reghdfe trat_diab d_redes [pw = ponderador], absorb(grupo provincia#year) vce(cluster provincia)
esttab trat_diab_* using "ENFR/res07_trat_diab.csv", replace b(4) se(4) star(* 0.10 ** 0.05 *** 0.01) ///
    keep(d_redes tr_r1 tr_r2 tr_r3 dosis_a) stats(N N_clust r2, labels("N" "Clusters" "R2")) ///
    mtitles("A binario" "B por etapa" "C dosis" "D IPW" "E prov x ola") title("trat_diab")

*==============================================================================
* 2. csdid clasico con las dos olas (2009 y 2018), corte transversal repetido
*==============================================================================
* Con dos olas hay una sola cohorte (tratada en la segunda ola) y los controles son las
* observaciones plan_redes == 0: el ATT es el DiD 2x2 sin efectos de celda. El tiempo se
* recodifica 1/2 para que no haya huecos entre periodos.
gen byte t2 = (year == 2018) + 1
gen byte g2 = cond(plan_redes > 0, 2, 0)

display as text _n "==================== csdid: presion ===================="
csdid presion [iw = ponderador], time(t2) gvar(g2) method(dripw) cluster(provincia)
estat simple

display as text _n "==================== csdid: glucemia ===================="
csdid glucemia [iw = ponderador], time(t2) gvar(g2) method(dripw) cluster(provincia)
estat simple

display as text _n "==================== csdid: trat_hiper ===================="
csdid trat_hiper [iw = ponderador], time(t2) gvar(g2) method(dripw) cluster(provincia)
estat simple

display as text _n "==================== csdid: trat_diab ===================="
csdid trat_diab [iw = ponderador], time(t2) gvar(g2) method(dripw) cluster(provincia)
estat simple

restore

*==============================================================================
* 3. did_multiplegt_dyn binario con las tres olas (celda grupo x ola)
*==============================================================================
* Se colapsa a celda grupo x ola (medias ponderadas; peso = suma de ponderador).
* placebo(1) es la prueba de tendencias previas del propio comando (usa 2009 y 2013).
display as text _n "==================== did_multiplegt_dyn: presion ===================="
preserve
collapse (mean) presion d_redes (rawsum) w = ponderador [pw = ponderador], by(grupo provincia ola)
did_multiplegt_dyn presion grupo ola d_redes, effects(2) placebo(1) cluster(provincia) weight(w) graph_off
restore

display as text _n "==================== did_multiplegt_dyn: glucemia ===================="
preserve
collapse (mean) glucemia d_redes (rawsum) w = ponderador [pw = ponderador], by(grupo provincia ola)
did_multiplegt_dyn glucemia grupo ola d_redes, effects(2) placebo(1) cluster(provincia) weight(w) graph_off
restore

display as text _n "==================== did_multiplegt_dyn: trat_hiper ===================="
preserve
collapse (mean) trat_hiper d_redes (rawsum) w = ponderador [pw = ponderador], by(grupo provincia ola)
did_multiplegt_dyn trat_hiper grupo ola d_redes, effects(2) placebo(1) cluster(provincia) weight(w) graph_off
restore

display as text _n "==================== did_multiplegt_dyn: trat_diab ===================="
preserve
collapse (mean) trat_diab d_redes (rawsum) w = ponderador [pw = ponderador], by(grupo provincia ola)
did_multiplegt_dyn trat_diab grupo ola d_redes, effects(2) placebo(1) cluster(provincia) weight(w) graph_off
restore

log close
