/*==============================================================================
 08_csdid_por_etapa.do
 Objetivo : DiD binario por etapa de REDES (1, 2 y 3), una etapa por vez, con
            Callaway & Sant'Anna (csdid) para corte transversal repetido y un espejo
            2x2 manual con wild cluster bootstrap. El control es siempre
            plan_redes == 0; nunca se usa otra etapa como control ni se promedian
            efectos entre etapas (docs/estrategia_did_por_etapa.md).
 Inputs   : ENFR/enfr_analitica.dta                         (04_...do)
 Outputs  : ENFR/08_csdid_por_etapa.log (los resultados quedan en el log)
 Autor    : Nicolas Garcia Balus
 Fecha    : 2026-12-24 (no probado en Stata)

 Notas (docs/estrategia_did_por_etapa.md y docs/DECISIONES.md, 2026-12-24):
  - Cohortes con las fechas de 03/04: etapa 1 -> gvar 2013 (La Pampa 2018); etapas 2 y 3
    -> gvar 2018. Nadie esta tratado en 2009. Dentro de cada etapa casi no hay
    escalonamiento, asi que el "todavia no tratado de la misma etapa" es el
    pre-periodo; el control efectivo es plan_redes == 0.
  - time = ola (1, 2, 3; sin huecos) y g = 2 (cohorte 2013) o 3 (cohorte 2018).
  - Etapa 1: un solo pre-periodo (2009), sin prueba de tendencias previas. Etapas 2 y 3:
    el contraste 2009-2013 contra plan_redes == 0 es el pre-trend (ventana 1-2 del espejo).
  - grupo_tipo == 4 = Buenos Aires R3 (ingreso 2019-03; una sola provincia, es decir un unico
    cluster de control) y Cordoba R2 (solo 2009). San Luis y Tierra del Fuego R3 no existen como celdas.
  - Etapa 3: exposicion minima en 2018 (0-7 meses segun DECISIONES.md); se estima
    porque se pidio, pero se lee como chequeo.
  - El periodo base de csdid depende de la version instalada (varying o universal):
    cambia el signo del coeficiente pre, no su magnitud. Se registra con `which csdid`.
  - Se corre por bloques: el programa cs_etapa se define una vez y se llama por etapa y
    outcome. No hay locals entre bloques (solo globals).
  - Requiere csdid, reghdfe, boottest (opcional).
==============================================================================*/

clear all
set more off

* Raiz del proyecto (unico lugar donde se define la ruta)
global root "C:/Users/NICOLASGA/OneDrive - Inter-American Development Bank Group/General - SCL_SPH_SPH_CAR/Productos de conocimiento/ESW Evaluación REDES/Bases de datos"
cd "$root"

* Parametros
global edad_min    18      // 18 = adultos; 40 = muestra de Ferrante y de los do-files 05 y 06
global excl_cercana 1      // 1 = saca celdas con ingreso a menos de 1 mes del campo (La Pampa, Santa Fe, Salta R3)
global incl_tipo4   0      // 1 = deja a Buenos Aires R3 (unica provincia tipo 4 de la etapa 3) como "todavia no tratados" (g = 0)

capture log close
log using "ENFR/08_csdid_por_etapa.log", replace text

capture which csdid
if _rc {
    display as error "Falta csdid (ssc install csdid)"
    exit 199
}
capture which reghdfe
if _rc {
    display as error "Falta reghdfe (ssc install reghdfe)"
    exit 199
}
capture which boottest
if _rc display as text "Aviso: sin boottest no se calcula el wild cluster bootstrap (ssc install boottest)"
which csdid

*==============================================================================
* 0. Muestra comun
*==============================================================================
use "ENFR/enfr_analitica", clear
recast int year

keep if cobertura == 0 & edad >= $edad_min & d_valida == 1
if $excl_cercana == 1 {
    drop if celda_cercana == 1
}
if $incl_tipo4 == 0 {
    drop if grupo_tipo == 4
}
* grupo_tipo == 4 son dos celdas (verificado con enfr_analitica): Buenos Aires R3 (ingreso 2019-03)
* y Cordoba R2, que solo tiene observaciones en 2009 (41 en total): esta ultima sale siempre.
drop if grupo_tipo == 4 & plan_redes == 2
assert plan_redes == 3 & provincia == 6 if grupo_tipo == 4

gen byte sexo2 = (sexo == 2) if !missing(sexo)
keep if !missing(sexo2, edad, secundario)      // misma muestra de covariables en todas las columnas

display as text _n "Observaciones por etapa y ola (edad >= $edad_min):"
tab plan_redes year

* Balance de covariables por ola y etapa (la composicion del control cambia entre olas)
display as text _n "Medias ponderadas por etapa, ola por ola:"
bysort year: tabstat sexo2 edad secundario [aw = ponderador], by(plan_redes) statistics(mean n)

*==============================================================================
* 1. Programa: una etapa y un outcome
*==============================================================================
capture program drop cs_etapa
program define cs_etapa
    args k y

    display as text _n(2) "=========================== Etapa `k' | outcome `y' ==========================="
    preserve
    keep if inlist(plan_redes, 0, `k')

    * Tiempo y cohorte (g = 2: tratada desde 2013; g = 3: desde 2018; 0 = nunca / todavia no)
    gen byte t = ola
    gen byte g = 0
    replace g = 2 if plan_redes == `k' & gvar == 2013
    replace g = 3 if plan_redes == `k' & gvar == 2018
    assert g > 0 if plan_redes == `k' & grupo_tipo != 4
    assert d_redes == (g > 0 & t >= g)
    assert d_redes == 0 if year == 2009

    * N por cohorte y ola con el outcome observado, y provincias con celda de la etapa y control
    display as text "Observaciones con outcome (filas = cohorte g, columnas = ola t):"
    tab g t if !missing(`y')
    egen byte ptrat = max(plan_redes == `k' & !missing(`y')), by(provincia)
    egen byte pcont = max(plan_redes == 0 & !missing(`y')), by(provincia)
    egen byte ptag  = tag(provincia)
    quietly count if ptag & ptrat & pcont
    display as text "Provincias con celda de la etapa `k' y con control (clusters efectivos): " r(N)

    * (a) Callaway & Sant'Anna: dripw con covariables pre-tratamiento
    display as text _n "--- csdid dripw, covariables sexo2 edad secundario ---"
    csdid `y' sexo2 edad secundario [iw = ponderador], time(t) gvar(g) method(dripw) cluster(provincia)
    estat simple
    estat event

    * (b) Callaway & Sant'Anna sin covariables (media de diferencias; se replica abajo)
    display as text _n "--- csdid reg, sin covariables ---"
    csdid `y' [iw = ponderador], time(t) gvar(g) method(reg) cluster(provincia)
    estat simple

    * (c) Espejo 2x2 manual, sin covariables, tres ventanas de olas:
    *     1-2 = 2009 vs 2013, 1-3 = 2009 vs 2018, 2-3 = 2013 vs 2018.
    *     Etapa 1: ventana 1-2 = ATT(2013,2013) y 1-3 = ATT(2013,2018); la 2-3 compara dos olas
    *     ya tratadas (solo descriptiva). Etapas 2 y 3: la 1-2 es el pre-trend y la 2-3 es ATT(2018,2018).
    gen byte tr = (g > 0)      // no (plan_redes == k): con incl_tipo4 = 1, Buenos Aires R3 queda como control (g = 0)
    gen byte post12 = (t == 2)
    gen byte did12 = tr * post12
    gen byte post13 = (t == 3)
    gen byte did13 = tr * post13
    gen byte post23 = (t == 3)
    gen byte did23 = tr * post23

    display as text _n "--- Espejo regress, ventana 2009-2013 ---"
    regress `y' tr post12 did12 [pw = ponderador] if inlist(t, 1, 2), vce(cluster provincia)
    capture noisily boottest did12, cluster(provincia) reps(999) seed(123) nograph
    reghdfe `y' did12 [pw = ponderador] if inlist(t, 1, 2), absorb(grupo year) vce(cluster provincia)

    display as text _n "--- Espejo regress, ventana 2009-2018 ---"
    regress `y' tr post13 did13 [pw = ponderador] if inlist(t, 1, 3), vce(cluster provincia)
    capture noisily boottest did13, cluster(provincia) reps(999) seed(123) nograph
    reghdfe `y' did13 [pw = ponderador] if inlist(t, 1, 3), absorb(grupo year) vce(cluster provincia)

    display as text _n "--- Espejo regress, ventana 2013-2018 ---"
    regress `y' tr post23 did23 [pw = ponderador] if inlist(t, 2, 3), vce(cluster provincia)
    capture noisily boottest did23, cluster(provincia) reps(999) seed(123) nograph
    reghdfe `y' did23 [pw = ponderador] if inlist(t, 2, 3), absorb(grupo year) vce(cluster provincia)

    restore
end

*==============================================================================
* 2. Outcomes principales, por etapa
*==============================================================================
* Orden de prioridad: etapa 2 (dos pre-periodos y una sola ola post), etapa 1 y etapa 3.

* --- Etapa 2
cs_etapa 2 presion
cs_etapa 2 glucemia
cs_etapa 2 trat_hiper
cs_etapa 2 trat_diab

* --- Etapa 1
cs_etapa 1 presion
cs_etapa 1 glucemia
cs_etapa 1 trat_hiper
cs_etapa 1 trat_diab

* --- Etapa 3 (chequeo: exposicion minima en 2018)
cs_etapa 3 presion
cs_etapa 3 glucemia
cs_etapa 3 trat_hiper
cs_etapa 3 trat_diab

*==============================================================================
* 3. Outcomes sin seleccion por diagnostico (construidos en 01)
*==============================================================================
* hta_dx y dm_dx: diagnostico (signo ambiguo: mas deteccion o mas enfermedad).
* trat_hiper_inc y trat_diab_inc: tratamiento sobre toda la poblacion (0 si sin diagnostico).
* glucemia_1a: medicion de glucemia en el ultimo anio (menos techo que glucemia).

* --- Etapa 2
cs_etapa 2 hta_dx
cs_etapa 2 trat_hiper_inc
cs_etapa 2 dm_dx
cs_etapa 2 trat_diab_inc
cs_etapa 2 glucemia_1a

* --- Etapa 1
cs_etapa 1 hta_dx
cs_etapa 1 trat_hiper_inc
cs_etapa 1 dm_dx
cs_etapa 1 trat_diab_inc
cs_etapa 1 glucemia_1a

* --- Etapa 3
cs_etapa 3 hta_dx
cs_etapa 3 trat_hiper_inc
cs_etapa 3 dm_dx
cs_etapa 3 trat_diab_inc
cs_etapa 3 glucemia_1a

log close
