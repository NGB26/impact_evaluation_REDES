/*==============================================================================
 05_did_larga_dosis.do
 Objetivo : (1) tiempo de exposicion por celda provincia x etapa, (2) variables de
            tratamiento continuo y (3) especificaciones de diferencia larga
            2009-2018 con reg, areg, reghdfe y csdid. Outcomes: presion, glucemia,
            trat_hiper y trat_diab.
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
  - El placebo (2005-2009, con outcomes distintos) se arma aparte; no esta aca.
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
* negativo = todavia no ingreso. La fecha es de la celda provincia x etapa, asi que
* meses_en_redes tiene que ser constante dentro de grupo x year (se verifica).
bysort grupo year: assert meses_en_redes == meses_en_redes[1] if !missing(meses_en_redes)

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

* Tratamiento binario por etapa (frente a plan_redes == 0)
gen byte tr_r1   = (plan_redes == 1 & d_redes == 1)
gen byte tr_r2   = (plan_redes == 2 & d_redes == 1)
gen byte tr_r3   = (plan_redes == 3 & d_redes == 1)

* Controles dentro de la provincia: celdas plan_redes == 0 en 2009 y en 2018
egen byte _c09 = max(plan_redes == 0 & year == 2009), by(provincia)
egen byte _c18 = max(plan_redes == 0 & year == 2018), by(provincia)
gen byte tiene_control = (_c09 == 1 & _c18 == 1)
drop _c09 _c18

* Muestras (indicadoras 0/1, para no repetir la condicion en cada regresion)
* m2x2:  diferencia larga 2009-2018; se descarta 2013 para que el contraste pre/post
*        sea 2009 contra 2018 (en 2013 solo la etapa 1 estaba tratada).
* m2x2c: lo mismo, pero solo provincias con celdas plan_redes == 0 en 2009 y 2018, para
*        que cada provincia tenga su propia celda de referencia al absorber provincia x ola
*        (sin ella, dentro de la provincia solo se compararian etapas entre si).
gen byte m2x2  = (year != 2013)
gen byte m2x2c = (year != 2013 & tiene_control == 1)

* Chequeos
assert dosis_a == 0 & d_redes == 0 if year == 2009
assert d_redes == 0 if year == 2013 & inlist(plan_redes, 2, 3)
bysort plan_redes year: summarize dosis_a
tab provincia if tiene_control == 0 & year == 2018

*==============================================================================
* 3. Especificaciones
*==============================================================================
foreach y of varlist presion glucemia trat_hiper trat_diab {

    display as text _n "==================== `y' ===================="
    eststo clear

    * 3.1 reg: dosis_a vale 0 en 2009 y la dosis de la celda en 2018, es decir, ya es la
    *     interaccion (dosis de la celda) x (ola 2018). i.grupo = una dummy por celda
    *     provincia x etapa (efecto fijo de celda; absorbe tambien la provincia, porque
    *     cada celda pertenece a una sola) e i.year = dummy de ola.
    eststo m_reg: reg `y' dosis_a i.grupo i.year [pw = ponderador] if m2x2, vce(cluster provincia)

    * 3.2 areg: mismo modelo con la celda absorbida (debe coincidir con reg). Se usa areg y no
    *     xtreg, fe porque xtreg puede rechazar pesos que varian dentro del panel
    *     (ponderador es individual y el panel seria la celda).
    eststo m_areg: areg `y' dosis_a i.year [pw = ponderador] if m2x2, absorb(grupo) vce(cluster provincia)

    * 3.3 reghdfe: celda y ola (muestra completa y con controles en la provincia, para separar
    *     el efecto de la muestra del de los efectos fijos), y celda y provincia x ola
    eststo m_hdfe:  reghdfe `y' dosis_a [pw = ponderador] if m2x2, absorb(grupo year) vce(cluster provincia)
    eststo m_hdfec: reghdfe `y' dosis_a [pw = ponderador] if m2x2c, absorb(grupo year) vce(cluster provincia)
    eststo m_hdfep: reghdfe `y' dosis_a [pw = ponderador] if m2x2c, absorb(grupo provincia#year) vce(cluster provincia)

    * 3.4 reghdfe: pendiente por etapa y efecto de cada etapa frente a plan_redes == 0
    eststo m_eta:   reghdfe `y' dosis_r1 dosis_r2 dosis_r3 [pw = ponderador] if m2x2c, absorb(grupo provincia#year) vce(cluster provincia)
    eststo m_bin:   reghdfe `y' tr_r1 tr_r2 tr_r3 [pw = ponderador] if m2x2c, absorb(grupo provincia#year) vce(cluster provincia)
    * sin las celdas de etapa 1 a 3 que ingresan despues de 2018 (grupo_tipo == 4): controles 'aun no tratados'
    eststo m_bin4:  reghdfe `y' tr_r1 tr_r2 tr_r3 [pw = ponderador] if m2x2c & grupo_tipo != 4, absorb(grupo provincia#year) vce(cluster provincia)

    esttab m_reg m_areg m_hdfe m_hdfec m_hdfep m_eta m_bin m_bin4 using "ENFR/resultados_`y'.csv", ///
        keep(dosis_a dosis_r1 dosis_r2 dosis_r3 tr_r1 tr_r2 tr_r3) ///
        b(4) se(4) star(* 0.10 ** 0.05 *** 0.01) stats(N) replace csv

    * 3.5 csdid: cohortes gvar de 04 (2013, 2018, 0 = nunca / sin ingreso hasta 2018),
    *     corte transversal repetido, controles nunca tratados y aun no tratados
    *     (la base en memoria ya es la muestra de analisis)
    csdid `y' [iw = ponderador], time(year) gvar(gvar) method(dripw) cluster(provincia)
    estat simple
    estat group
    estat event
    estat calendar
    csdid `y' [iw = ponderador], time(year) gvar(gvar) method(dripw) cluster(provincia) notyet
    estat simple
    * sin las celdas que ingresan despues de 2018 (gvar == 0 pero no nunca tratadas)
    preserve
    drop if grupo_tipo == 4
    csdid `y' [iw = ponderador], time(year) gvar(gvar) method(dripw) cluster(provincia)
    estat simple
    restore
}

*==============================================================================
* 4. Robustez con covariables predeterminadas (agregado 2026-12-23)
*==============================================================================
* Covariables: sexo, edad, secundario, nbi (predeterminadas). No se incluyen laboral,
* mala_salud, ingreso ni cobertura: pueden ser resultado de REDES (malos controles).
* Se controla por composicion del corte transversal repetido; los efectos fijos de celda
* no la absorben. Todas las columnas usan la misma muestra (mcov == 1), con y sin
* covariables, para que la diferencia no venga de un N distinto.
gen byte sexo2 = (sexo == 2) if !missing(sexo)     // 2 = mujer (codificacion INDEC; verificar)
gen byte mcov  = !missing(sexo2, edad, secundario, nbi)
count if m2x2 == 1 & mcov == 0
display as text "Observaciones de m2x2 sin alguna covariable: " r(N)

foreach y of varlist presion glucemia trat_hiper trat_diab {

    display as text _n "==================== robustez con covariables: `y' ===================="
    eststo clear

    eststo c_hdfe0:  reghdfe `y' dosis_a [pw = ponderador] if m2x2 & mcov, absorb(grupo year) vce(cluster provincia)
    eststo c_hdfe1:  reghdfe `y' dosis_a sexo2 edad secundario nbi [pw = ponderador] if m2x2 & mcov, absorb(grupo year) vce(cluster provincia)
    eststo c_hdfep0: reghdfe `y' dosis_a [pw = ponderador] if m2x2c & mcov, absorb(grupo provincia#year) vce(cluster provincia)
    eststo c_hdfep1: reghdfe `y' dosis_a sexo2 edad secundario nbi [pw = ponderador] if m2x2c & mcov, absorb(grupo provincia#year) vce(cluster provincia)
    eststo c_bin0:   reghdfe `y' tr_r1 tr_r2 tr_r3 [pw = ponderador] if m2x2c & mcov, absorb(grupo provincia#year) vce(cluster provincia)
    eststo c_bin1:   reghdfe `y' tr_r1 tr_r2 tr_r3 sexo2 edad secundario nbi [pw = ponderador] if m2x2c & mcov, absorb(grupo provincia#year) vce(cluster provincia)

    esttab c_hdfe0 c_hdfe1 c_hdfep0 c_hdfep1 c_bin0 c_bin1 using "ENFR/resultados_robustez_`y'.csv", ///
        keep(dosis_a tr_r1 tr_r2 tr_r3 sexo2 edad secundario nbi) ///
        b(4) se(4) star(* 0.10 ** 0.05 *** 0.01) stats(N) replace csv

    * csdid con covariables (version condicional; dripw si aporta ajuste)
    preserve
    keep if mcov == 1
    csdid `y' [iw = ponderador], time(year) gvar(gvar) method(dripw) cluster(provincia)
    estat simple
    csdid `y' sexo2 edad secundario nbi [iw = ponderador], time(year) gvar(gvar) method(dripw) cluster(provincia)
    estat simple
    estat group
    restore
}

*==============================================================================
* 5. Placebo de outcome: colesterol, tratamiento de colesterol e ingreso (agregado 2026-12-23)
*==============================================================================
* Resultados que REDES no deberia mover (o no tanto como presion, glucemia y su tratamiento).
* Las mismas especificaciones que en la seccion 3, para comparar. Un efecto significativo
* aca es una senal de tendencias distintas o de composicion, no de efecto del programa.
* Cautelas: colesterol y trat_col son de riesgo cardiovascular, cercanos al objetivo del programa
* (el placebo es debil si REDES mejora el control cardiovascular en general); trat_col solo esta
* definido para quienes se midieron colesterol; ingreso es ordinal (1 a 3) con cortes nominales
* que cambian por ola (el efecto fijo de ola los absorbe).
* El placebo con cancer queda pendiente: la variable todavia no existe en 01.
foreach y of varlist colesterol trat_col ingreso {

    display as text _n "==================== placebo: `y' ===================="
    eststo clear

    eststo p_hdfe:  reghdfe `y' dosis_a [pw = ponderador] if m2x2, absorb(grupo year) vce(cluster provincia)
    eststo p_hdfec: reghdfe `y' dosis_a [pw = ponderador] if m2x2c, absorb(grupo year) vce(cluster provincia)
    eststo p_hdfep: reghdfe `y' dosis_a [pw = ponderador] if m2x2c, absorb(grupo provincia#year) vce(cluster provincia)
    eststo p_bin:   reghdfe `y' tr_r1 tr_r2 tr_r3 [pw = ponderador] if m2x2c, absorb(grupo provincia#year) vce(cluster provincia)
    eststo p_bin4:  reghdfe `y' tr_r1 tr_r2 tr_r3 [pw = ponderador] if m2x2c & grupo_tipo != 4, absorb(grupo provincia#year) vce(cluster provincia)

    esttab p_hdfe p_hdfec p_hdfep p_bin p_bin4 using "ENFR/resultados_placebo_`y'.csv", ///
        keep(dosis_a tr_r1 tr_r2 tr_r3) ///
        b(4) se(4) star(* 0.10 ** 0.05 *** 0.01) stats(N) replace csv

    csdid `y' [iw = ponderador], time(year) gvar(gvar) method(dripw) cluster(provincia)
    estat simple
    estat group
    estat event
}
