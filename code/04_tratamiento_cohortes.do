/*==============================================================================
 04_tratamiento_cohortes.do
 Objetivo : A la base de 03 le agrega las variables de analisis a nivel
            observacion (persona): tratamiento d_redes, cohorte gvar, tipo de
            grupo, celda provincia x etapa (grupo), indice de ola y muestra.
            No colapsa a provincia: la unidad es la persona.
 Inputs   : ENFR/enfr_unificada_redes_loc.dta                   (03_...do)
 Outputs  : ENFR/enfr_analitica.dta
            ENFR/tabla_cohortes.xlsx   (celda provincia x etapa: cohorte, N, D)
 Autor    : Nicolas Garcia Balus
 Fecha    : 2026-12-21

 Decisiones (detalle en docs/DECISIONES.md, 2026-12-21):
  - plan_redes es la etapa fija de la localidad (0 = nunca REDES, 1 a 3 = etapa).
    Una persona esta tratada (d_redes = 1) si su etapa ya habia ingresado en su
    provincia a la fecha de campo (en_redes de 03). plan_redes = 0 -> d_redes = 0.
  - 2005 esta en la base (2026-12-29) pero fuera de la muestra de analisis: no hay
    plan_redes, asi que grupo, d_redes, gvar y grupo_tipo quedan en missing y
    d_valida = analisis = 0. ola = 0. Para seguir a REDES 1 desde 2005 usar
    redes1_ferrante (02). El analisis principal usa 2009, 2013 y 2018.
  - Cohorte gvar = primera ola con d_redes = 1 en la celda provincia x etapa;
    0 = nunca tratada en la muestra. El tratamiento es absorbente (se verifica).
  - Celdas con etapa 1 a 3 que no ingresan hasta 2018 (ej. Buenos Aires R3):
    gvar = 0 pero se distinguen en grupo_tipo = 4 (control "aun no tratado");
    se pueden sacar en los chequeos de robustez.
  - Celdas sin fecha de ingreso en el Excel (Formosa R3, Tierra del Fuego R1):
    gvar y d_redes quedan en missing y salen de la muestra de analisis.
==============================================================================*/

clear all
set more off

* Raiz del proyecto (unico lugar donde se define la ruta)
global root "C:/Users/NICOLASGA/OneDrive - Inter-American Development Bank Group/General - SCL_SPH_SPH_CAR/Productos de conocimiento/ESW Evaluación REDES/Bases de datos"
cd "$root"

use "ENFR/enfr_unificada_redes_loc", clear

*==============================================================================
* 1. Olas y celdas
*==============================================================================
recast int year
assert inlist(year, 2005, 2009, 2013, 2018)
quietly count if year == 2005
assert r(N) > 0
confirm variable redes1_prov redes1_ferrante      // si falla: volver a correr 02 y 03

* Indice de ola (las olas no estan equiespaciadas: 4 y 5 anios)
gen byte ola = cond(year == 2005, 0, cond(year == 2009, 1, cond(year == 2013, 2, 3)))
label variable ola "Indice de ola: 0 = 2005, 1 = 2009, 2 = 2013, 3 = 2018"

display as text _n "Observaciones 2009-2018 sin plan_redes (quedan fuera del analisis):"
tab year if missing(plan_redes) & year >= 2009

* Celda provincia x etapa: tratamiento constante dentro de celda y ola
egen int grupo = group(provincia plan_redes)
label variable grupo "Celda provincia x etapa plan_redes (grupo para did_multiplegt_dyn)"

*==============================================================================
* 2. Tratamiento
*==============================================================================
* en_redes (03): 1 si la fecha de campo >= fecha de ingreso de la etapa en la
* provincia; 0 si plan_redes == 0; missing si la etapa no tiene fecha.
gen byte d_redes = en_redes if !missing(plan_redes)
label variable d_redes "Tratado: su etapa ya habia ingresado a REDES a la fecha de campo"

* El tratamiento no debe variar dentro de la celda y la ola
bysort grupo year: egen byte _dmin = min(d_redes)
bysort grupo year: egen byte _dmax = max(d_redes)
assert _dmin == _dmax if !missing(_dmin)
drop _dmin _dmax

* Etapa 1 a 3 sin fecha de ingreso en el Excel (todas las observaciones de la celda)
bysort grupo: egen byte celda_sinfecha = max(sin_fecha_etapa)
label variable celda_sinfecha "Celda con etapa 1 a 3 sin fecha de ingreso en el Excel"

*==============================================================================
* 3. Cohorte (gvar) y tipo de grupo
*==============================================================================
gen int _yd = year if d_redes == 1
bysort grupo: egen int _g = min(_yd)

gen int gvar = _g
replace gvar = 0 if plan_redes == 0                          // nunca REDES
replace gvar = 0 if inlist(plan_redes, 1, 2, 3) & missing(_g) & celda_sinfecha == 0
replace gvar = . if celda_sinfecha == 1 | missing(plan_redes)
drop _yd _g
assert gvar != 2009                                          // nadie tratado en la primera ola
label variable gvar "Cohorte: primera ola tratada (0 = nunca tratada en la muestra)"

gen byte grupo_tipo = .
replace grupo_tipo = 1 if plan_redes == 0
replace grupo_tipo = 2 if gvar == 2013
replace grupo_tipo = 3 if gvar == 2018
replace grupo_tipo = 4 if inlist(plan_redes, 1, 2, 3) & gvar == 0
replace grupo_tipo = 5 if celda_sinfecha == 1
label define grupo_tipo_l 1 "Nunca REDES (plan_redes=0)" 2 "Cohorte 2013" 3 "Cohorte 2018" ///
    4 "REDES sin ingreso hasta 2018" 5 "REDES sin fecha (excluir)"
label values grupo_tipo grupo_tipo_l
label variable grupo_tipo "Tipo de grupo segun cohorte"

* El tratamiento es absorbente: dentro de la celda, D no baja entre olas
preserve
keep if !missing(d_redes)
collapse (max) d_redes, by(grupo year)
sort grupo year
by grupo: assert d_redes >= d_redes[_n-1] if _n > 1
restore

*==============================================================================
* 4. Muestra de analisis
*==============================================================================
* Poblacion base (CLAUDE.md): cobertura publica y edad >= 40. Se dejan las
* banderas en lugar de borrar, para variar el corte en las pruebas de robustez.
gen byte muestra  = (cobertura == 0 & edad >= 40) if !missing(cobertura, edad)
gen byte d_valida = !missing(d_redes, gvar, ponderador)
gen byte analisis = (muestra == 1 & d_valida == 1)

* Celdas cuya fecha de ingreso cae a menos de 1 mes de la fecha de campo de alguna ola
* (por ejemplo La Pampa R1 2013, Santa Fe R1 2013, Salta R3 2018): d_redes depende de
* donde se fije el punto medio del campo. La bandera es de celda (igual en todas las olas).
egen byte celda_cercana = max(abs(meses_en_redes) < 1), by(grupo)
replace celda_cercana = 0 if missing(celda_cercana)
label variable celda_cercana "Celda con ingreso a menos de 1 mes de la fecha de campo de alguna ola"
display as text _n "Celdas con ingreso cercano a la fecha de campo (muestra de analisis):"
tab provincia plan_redes if celda_cercana == 1 & analisis == 1, m
label variable muestra  "Poblacion base: cobertura == 0 y edad >= 40"
label variable d_valida "Tiene tratamiento, cohorte y ponderador"
label variable analisis "En la muestra de analisis"

*==============================================================================
* 5. Controles
*==============================================================================
display as text _n "Cohortes: observaciones por ola (muestra de analisis)"
tab gvar year if analisis, m

display as text _n "Tipo de grupo por etapa plan_redes (muestra de analisis)"
tab grupo_tipo plan_redes if analisis, m

display as text _n "Tratamiento por etapa y ola (muestra de analisis)"
foreach y in 2009 2013 2018 {
    tab plan_redes d_redes if analisis & year == `y', row
}

display as text _n "Celdas con menos de 30 observaciones en la muestra de analisis:"
preserve
keep if analisis
collapse (count) n = d_redes, by(provincia plan_redes year)
list provincia plan_redes year n if n < 30, sepby(provincia) noobs
restore

* Tabla para revisar: una fila por celda, N y D por ola
preserve
keep if !missing(plan_redes)
collapse (count) n = id (mean) d = d_redes, by(provincia plan_redes gvar grupo_tipo year)
reshape wide n d, i(provincia plan_redes gvar grupo_tipo) j(year)
export excel using "ENFR/tabla_cohortes.xlsx", firstrow(variables) replace
restore

* 2005 queda en la base sin tratamiento asignado y fuera de la muestra de analisis
assert missing(d_redes) & missing(gvar) & missing(grupo) if year == 2005
assert d_valida == 0 & analisis == 0 if year == 2005

display as text _n "REDES 1 segun Ferrante por ola (base analitica):"
tab year redes1_ferrante, m

compress
save "ENFR/enfr_analitica", replace
