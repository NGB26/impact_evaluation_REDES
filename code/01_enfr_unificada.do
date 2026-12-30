/*==============================================================================
 01_enfr_unificada.do
 Objetivo : Construir la ENFR unificada 2005/2009/2013/2018 con las variables
            estandar de cada ola (provincia incluida en todas).
 Inputs   : ENFR/trabajoENFR2005.dta, trabajoENFR2009.dta, trabajoENFR2013.dta,
            trabajoENFR2018.dta (microdatos INDEC; solo lectura)
 Outputs  : ENFR/enfr_2005_clean.dta ... enfr_2018_clean.dta
            ENFR/enfr_unificada.dta
            logs/01_enfr_unificada.log
 Autor    : Nicolas Garcia Balus
 Fecha    : 2026-12-17
 Sigue en : 02_cobertura_plan_redes.do

 Notas:
  - Las etiquetas (value labels y variable labels) se definen una sola vez
    despues del append, para que sean identicas en todas las olas.
  - Correccion respecto de main_dofile.do (2018): hipertenso (| en vez de &)
    y trat_hiper (parentesis explicitos). Ver docs/DECISIONES.md.
  - No se arman consul_*, saludable ni r_noconsulta: main_dofile.do los
    descartaba en el keep.
==============================================================================*/

clear all
set more off

* Raiz del proyecto (unico lugar donde se define la ruta)
global root "C:/Users/NICOLASGA/OneDrive - Inter-American Development Bank Group/General - SCL_SPH_SPH_CAR/Productos de conocimiento/ESW Evaluación REDES/Bases de datos"
cd "$root"


* En cada ola, antes de guardar: id y ponderador pueden venir como string
* (destring no hace nada si ya son numericos) y id va en double (14 digitos).

*==============================================================================
**# ENFR 2005
*==============================================================================
use "ENFR/trabajoENFR2005.dta", clear

gen int year = 2005

rename identifi  id
rename nuevaarea etapa1
rename prov      provincia
rename w_pers    ponderador
rename chch04    sexo
rename chch05    edad
rename nivinstr  educa
rename c_act     laboral

gen pob_urb = .
gen agl_urb = .

* Ingreso del hogar en 3 niveles (1: 0-600, 2: 601-1500, 3: >=1501)
gen ingreso = .
replace ingreso = 1 if inrange(ranging, 0, 6)
replace ingreso = 2 if inrange(ranging, 7, 12)
replace ingreso = 3 if inrange(ranging, 13, 18)
* inc_ord: rango ordinal 1-18 en 2005 (misma logica que 2009 y 2013; 0 queda en missing)
gen inc_ord = ranging if inrange(ranging, 1, 18)
tab ranging, m

* NBI: al menos un indicador
gen nbi = .
replace nbi = 1 if nbi_tot > 0
replace nbi = 0 if nbi_tot == 0

* Cobertura de salud (cs): 1-4 con cobertura; 5-9 sin cobertura (publica/emergencia/nada/ns)
gen cobertura = .
replace cobertura = 1 if inrange(cs, 1, 4)
replace cobertura = 0 if inrange(cs, 5, 9)

* Secundario completo o mas (educa: 5-7); 1-4 y 8 = no
gen secundario = .
replace secundario = 1 if inrange(educa, 5, 7)
replace secundario = 0 if inrange(educa, 1, 4) | educa == 8

* Salud general: mala = mala o regular
gen mala_salud = .
replace mala_salud = 1 if inlist(cisg01, 4, 5)
replace mala_salud = 0 if inrange(cisg01, 1, 3)

* Acceso a atencion medica
gen acceso = 0 if ciam02 == 1
replace acceso = 1 if (ciam01_1==1 | ciam01_2==1 | ciam01_3==1 | ciam01_4==1)

* Presion arterial: se la tomo en el ultimo año
gen presion = .
replace presion = 1 if (ciha01==1 & ciha02==1)
replace presion = 0 if (ciha01==2 | (ciha01==1 & ciha02==2) | (ciha01==1 & ciha02==3))

* Hipertenso
gen hipertenso = .
replace hipertenso = 1 if ciha03 == 2
replace hipertenso = 0 if (ciha03==1 | ciha03==3)

* Tratamiento de hipertension con farmacos
gen trat_hiper = .
replace trat_hiper = 1 if (ciha03==2 & ((ciha04==1 & ciha05==1) | (ciha04==1 & ciha05==3)))
replace trat_hiper = 0 if ((ciha03==2 & ciha04==2) | (ciha03==2 & ciha05==2))

* Outcomes sin seleccion por diagnostico, con la misma regla que 2009-2018 (2026-12-30):
* quien no tiene diagnostico o nunca se tomo la presion cuenta como 0.
gen byte hta_dx = (ciha03 == 2) if inlist(ciha03, 1, 2, 3)
replace hta_dx = 0 if ciha01 == 2
gen byte trat_hiper_inc = trat_hiper
replace trat_hiper_inc = 0 if inlist(ciha03, 1, 3) | ciha01 == 2
* Control del salto del cuestionario: ciha03 deberia estar vacia si ciha01 == 2
tab ciha01 ciha03, m

* Colesterol: medido en el ultimo año
gen colesterol = .
replace colesterol = 1 if (cico01==1 & cico02==1)
replace colesterol = 0 if (cico01==2 | (cico01==1 & cico02==2) | (cico01==1 & cico02==3))

* Tratamiento de colesterol con farmacos
gen trat_col = .
replace trat_col = 1 if ((cico03==1 & cico04==1 & cico05==1) | (cico03==1 & cico04==1 & cico05==3))
replace trat_col = 0 if ((cico03==1 & cico04==2) | (cico03==1 & cico05==2))

* Glucemia: alguna vez medida
gen glucemia = .
replace glucemia = 1 if inlist(cidi05, 1, 2, 3)
replace glucemia = 0 if cidi05 == 4

* Tratamiento de diabetes con farmacos
gen trat_diab = .
replace trat_diab = 1 if ((cidi01==1 & cidi03==1 & cidi04==1) | (cidi01==1 & cidi03==1 & cidi04==3))
replace trat_diab = 0 if ((cidi01==1 & cidi03==2) | (cidi01==1 & cidi03==1 & cidi04==2))

* Diabetes y glucemia sin seleccion por diagnostico, con la misma regla que 2009-2018
gen byte dm_dx = (cidi01 == 1) if inlist(cidi01, 1, 2)
gen byte trat_diab_inc = trat_diab
replace trat_diab_inc = 0 if cidi01 == 2
gen byte glucemia_1a = (cidi05 == 1) if inrange(cidi05, 1, 4)
* Control de codigos de 2005 (verificar contra el manual: cidi05 == 1 = ultimo anio)
tab cidi01, m
tab cidi05, m


* Practicas preventivas de cancer (rastreo); no son diagnostico de cancer.
* Mamografia en los ultimos 2 años (mujeres de 40 años o mas) y Papanicolaou en los ultimos
* 2 años (mujeres); libros de codigos INDEC. Ns/nc queda en missing.
gen mamografia = .
replace mamografia = 1 if sexo == 2 & edad >= 40 & cipp01 == 1 & inlist(cipp02, 1, 2)
replace mamografia = 0 if sexo == 2 & edad >= 40 & (cipp01 == 2 | (cipp01 == 1 & cipp02 == 3))
gen papanicolaou = .
replace papanicolaou = 1 if sexo == 2 & cipp03 == 1 & inlist(cipp04, 1, 2)
replace papanicolaou = 0 if sexo == 2 & (cipp03 == 2 | (cipp03 == 1 & cipp04 == 3))
gen colon_rastreo = .   // no se relevo en esta ola

keep id year etapa1 provincia region pob_urb agl_urb ponderador ingreso nbi cobertura ///
     sexo edad secundario laboral mala_salud acceso presion hipertenso trat_hiper ///
     colesterol trat_col glucemia trat_diab mamografia papanicolaou colon_rastreo hta_dx trat_hiper_inc dm_dx trat_diab_inc glucemia_1a inc_ord
destring id ponderador, replace
recast double id ponderador
save "ENFR/enfr_2005_clean", replace


*==============================================================================
**# ENFR 2009
*==============================================================================
use "ENFR/trabajoENFR2009", clear

gen int year = 2009

rename identifi id
rename etapa1   et_muestreo
gen etapa1 = et_muestreo * 100
rename prvnc    provincia
rename w_pers   ponderador
rename bhch04   sexo
rename bhch05   edad
rename nivinstr educa
rename c_act    laboral

* Ingreso (1: 0-1750, 2: 1751-4000, 3: >=4001)
gen ingreso = .
replace ingreso = 1 if inrange(rangoing, 0, 9)
replace ingreso = 2 if inrange(rangoing, 10, 12)
replace ingreso = 3 if inrange(rangoing, 13, 17)
* inc_ord (09_did_redes1_redes2.do): rango ordinal 1-17 en 2009, base de los quintiles dentro de cada ola
gen inc_ord = rangoing if inrange(rangoing, 1, 17)

gen nbi = .
replace nbi = 1 if nbi_t > 0
replace nbi = 0 if nbi_t == 0

gen cobertura = .
replace cobertura = 1 if inrange(cob_salud, 1, 4)
replace cobertura = 0 if inrange(cob_salud, 5, 9)

gen secundario = .
replace secundario = 1 if inrange(educa, 5, 7)
replace secundario = 0 if inrange(educa, 1, 4) | educa == 8

gen mala_salud = .
replace mala_salud = 1 if inlist(bisg01, 4, 5)
replace mala_salud = 0 if inrange(bisg01, 1, 3)

gen acceso = 0 if biam02 == 1
replace acceso = 1 if (biam01_01==1 | biam01_02==1 | biam01_03==1 | biam01_04==1)

gen presion = .
replace presion = 1 if (biha01==1 & biha02==1)
replace presion = 0 if (biha01==2 | (biha01==1 & biha02==2) | (biha01==1 & biha02==3))

gen hipertenso = .
replace hipertenso = 1 if biha03 == 2
replace hipertenso = 0 if (biha03==1 | biha03==3)

gen trat_hiper = .
replace trat_hiper = 1 if (biha03==2 & biha04==1 & biha05_01==1)
replace trat_hiper = 0 if ((biha03==2 & biha04==2) | (biha03==2 & biha05_01==2))

gen colesterol = .
replace colesterol = 1 if (bico01==1 & bico02==1)
replace colesterol = 0 if (bico01==2 | (bico01==1 & bico02==2) | (bico01==1 & bico02==3))

gen trat_col = .
replace trat_col = 1 if (bico03==1 & bico04==1 & bico05_01==1)
replace trat_col = 0 if ((bico03==1 & bico04==2) | (bico03==1 & bico04==1 & bico05_01==2))

gen glucemia = .
replace glucemia = 1 if inlist(bidi05, 1, 2, 3)
replace glucemia = 0 if bidi05 == 4

gen trat_diab = .
replace trat_diab = 1 if (bidi01==1 & bidi03==1 & bidi04_01==1)
replace trat_diab = 0 if ((bidi01==1 & bidi03==2) | (bidi01==1 & bidi03==1 & bidi04_01==2))

* Outcomes sin seleccion por diagnostico (2026-12-24). hta_dx = tiene diagnostico de
* hipertension (mas de una vez); quien nunca se tomo la presion cuenta como 0. Los _inc
* ponen 0 a quien no tiene diagnostico, para tener el tratamiento sobre toda la poblacion.
gen byte hta_dx = (biha03 == 2) if inlist(biha03, 1, 2, 3)
replace hta_dx = 0 if biha01 == 2
gen byte trat_hiper_inc = trat_hiper
replace trat_hiper_inc = 0 if inlist(biha03, 1, 3) | biha01 == 2
gen byte dm_dx = (bidi01 == 1) if inlist(bidi01, 1, 2)
gen byte trat_diab_inc = trat_diab
replace trat_diab_inc = 0 if bidi01 == 2
gen byte glucemia_1a = (bidi05 == 1) if inrange(bidi05, 1, 4)


* Practicas preventivas de cancer (rastreo); no son diagnostico de cancer.
* Mamografia en los ultimos 2 años (mujeres de 40 años o mas) y Papanicolaou en los ultimos
* 2 años (mujeres); libros de codigos INDEC. Ns/nc queda en missing.
gen mamografia = .
replace mamografia = 1 if sexo == 2 & edad >= 40 & bipp01 == 1 & inlist(bipp02, 1, 2)
replace mamografia = 0 if sexo == 2 & edad >= 40 & (bipp01 == 2 | (bipp01 == 1 & inlist(bipp02, 3, 4)))
gen papanicolaou = .
replace papanicolaou = 1 if sexo == 2 & bipp03 == 1 & inlist(bipp04, 1, 2)
replace papanicolaou = 0 if sexo == 2 & (bipp03 == 2 | (bipp03 == 1 & inlist(bipp04, 3, 4)))
gen colon_rastreo = .   // no se relevo en esta ola

keep id year etapa1 provincia pob_urb agl_urb region ponderador ingreso nbi cobertura ///
     sexo edad secundario laboral mala_salud acceso presion hipertenso trat_hiper ///
     colesterol trat_col glucemia trat_diab mamografia papanicolaou colon_rastreo hta_dx trat_hiper_inc dm_dx trat_diab_inc glucemia_1a inc_ord
destring id ponderador, replace
recast double id ponderador
save "ENFR/enfr_2009_clean", replace


*==============================================================================
**# ENFR 2013
*==============================================================================
use "ENFR/trabajoENFR2013", clear

gen int year = 2013

* id ya viene con ese nombre
gen etapa1 = cod_etapa_1 * 10
rename cod_provincia           provincia
rename ponderacion             ponderador
rename bhch04                  sexo
rename bhch05                  edad
rename nivel_instruccion       educa
rename condicion_actividad    laboral
rename cod_tamao_aglomerado    pob_urb
rename aglomerado              agl_urb

* Ingreso (1: 0-4500, 2: 4501-10000, 3: >=10001)
gen ingreso = .
replace ingreso = 1 if inrange(rango_ingreso, 0, 8)
replace ingreso = 2 if inrange(rango_ingreso, 9, 12)
replace ingreso = 3 if inrange(rango_ingreso, 13, 17)
* inc_ord (09_did_redes1_redes2.do): rango ordinal 1-17 en 2013, base de los quintiles dentro de cada ola
gen inc_ord = rango_ingreso if inrange(rango_ingreso, 1, 17)

* NBI no esta en la encuesta 2013
gen nbi = .

* cobertura_salud: 1 = obra social o prepaga; resto = sin cobertura
gen cobertura = .
replace cobertura = 1 if cobertura_salud == 1
replace cobertura = 0 if cobertura_salud != 1

gen secundario = .
replace secundario = 1 if inrange(educa, 5, 7)
replace secundario = 0 if inrange(educa, 1, 4) | educa == 8

gen mala_salud = .
replace mala_salud = 1 if inlist(bisg01, 4, 5)
replace mala_salud = 0 if inrange(bisg01, 1, 3)

gen acceso = 0 if biam02 == 1
replace acceso = 1 if (biam01_01==1 | biam01_02==1 | biam01_03==1 | biam01_04==1)

gen presion = .
replace presion = 1 if (biha01==1 & biha02==1)
replace presion = 0 if (biha01==2 | (biha01==1 & biha02==2) | (biha01==1 & biha02==3))

gen hipertenso = .
replace hipertenso = 1 if biha03 == 2
replace hipertenso = 0 if (biha03==1 | biha03==3)

gen trat_hiper = .
replace trat_hiper = 1 if (biha03==2 & biha04==1 & biha05_01==1)
replace trat_hiper = 0 if ((biha03==2 & biha04==2) | (biha03==2 & biha05_01==2))

gen colesterol = .
replace colesterol = 1 if (bico01==1 & bico02==1)
replace colesterol = 0 if (bico01==2 | (bico01==1 & bico02==2) | (bico01==1 & bico02==3))

gen trat_col = .
replace trat_col = 1 if (bico03==1 & bico04==1 & bico05_01==1)
replace trat_col = 0 if ((bico03==1 & bico04==2) | (bico03==1 & bico04==1 & bico05_01==2))

gen glucemia = .
replace glucemia = 1 if inlist(bidi05, 1, 2, 3)
replace glucemia = 0 if bidi05 == 4

gen trat_diab = .
replace trat_diab = 1 if (bidi01==1 & bidi03==1 & bidi04_01==1)
replace trat_diab = 0 if ((bidi01==1 & bidi03==2) | (bidi01==1 & bidi03==1 & bidi04_01==2))

* Outcomes sin seleccion por diagnostico (2026-12-24). hta_dx = tiene diagnostico de
* hipertension (mas de una vez); quien nunca se tomo la presion cuenta como 0. Los _inc
* ponen 0 a quien no tiene diagnostico, para tener el tratamiento sobre toda la poblacion.
gen byte hta_dx = (biha03 == 2) if inlist(biha03, 1, 2, 3)
replace hta_dx = 0 if biha01 == 2
gen byte trat_hiper_inc = trat_hiper
replace trat_hiper_inc = 0 if inlist(biha03, 1, 3) | biha01 == 2
gen byte dm_dx = (bidi01 == 1) if inlist(bidi01, 1, 2)
gen byte trat_diab_inc = trat_diab
replace trat_diab_inc = 0 if bidi01 == 2
gen byte glucemia_1a = (bidi05 == 1) if inrange(bidi05, 1, 4)

* Solo existe en 2013 (igual que en main_dofile.do)
gen diabetes = (trat_diab != .)


* Practicas preventivas de cancer (rastreo); no son diagnostico de cancer.
* Mamografia en los ultimos 2 años (mujeres de 40 años o mas) y Papanicolaou en los ultimos
* 2 años (mujeres); libros de codigos INDEC. Ns/nc queda en missing.
gen mamografia = .
replace mamografia = 1 if sexo == 2 & edad >= 40 & bipp01 == 1 & inlist(bipp02, 1, 2)
replace mamografia = 0 if sexo == 2 & edad >= 40 & (bipp01 == 2 | (bipp01 == 1 & inlist(bipp02, 3, 4)))
gen papanicolaou = .
replace papanicolaou = 1 if sexo == 2 & bipp03 == 1 & inlist(bipp04, 1, 2)
replace papanicolaou = 0 if sexo == 2 & (bipp03 == 2 | (bipp03 == 1 & inlist(bipp04, 3, 4)))
* Estudio de rastreo de cancer de colon alguna vez (50 años o mas; solo 2013 y 2018)
gen colon_rastreo = .
replace colon_rastreo = 1 if edad >= 50 & (bicc01_01 == 1 | bicc01_02 == 1 | bicc01_03 == 1)
replace colon_rastreo = 0 if edad >= 50 & bicc01_01 == 2 & bicc01_02 == 2 & bicc01_03 == 2

keep id year etapa1 provincia region pob_urb agl_urb ponderador ingreso nbi cobertura ///
     sexo edad secundario laboral mala_salud acceso presion hipertenso trat_hiper ///
     colesterol trat_col glucemia diabetes trat_diab mamografia papanicolaou colon_rastreo hta_dx trat_hiper_inc dm_dx trat_diab_inc glucemia_1a inc_ord
destring id ponderador, replace
recast double id ponderador
save "ENFR/enfr_2013_clean", replace


*==============================================================================
**# ENFR 2018
*==============================================================================
use "ENFR/trabajoENFR2018", clear

gen int year = 2018

* id ya viene con ese nombre
rename cod_provincia           provincia
rename wf1p                    ponderador
rename bhch03                  sexo
rename bhch04                  edad
rename nivel_instruccion       educa
rename condicion_actividad    laboral

gen ingreso = .
replace ingreso = 1 if inrange(rango_ingreso, 0, 8)
replace ingreso = 2 if inrange(rango_ingreso, 9, 12)
replace ingreso = 3 if inrange(rango_ingreso, 13, 17)
* inc_ord (09_did_redes1_redes2.do): monto mensual del hogar en 2018, base de los quintiles dentro de cada ola
gen inc_ord = bhih01 if bhih01 > 0 & !missing(bhih01)

gen nbi = .

gen cobertura = .
replace cobertura = 1 if cobertura_salud == 1
replace cobertura = 0 if cobertura_salud != 1

gen secundario = .
replace secundario = 1 if inrange(educa, 5, 7)
replace secundario = 0 if inrange(educa, 1, 4) | educa == 8

gen mala_salud = .
replace mala_salud = 1 if inlist(bisg01, 4, 5)
replace mala_salud = 0 if inrange(bisg01, 1, 3)

* 2018 no tiene las preguntas de consulta medica (biam*): no hay acceso, etapa1, pob_urb ni agl_urb.

gen presion = .
replace presion = 1 if (biha01==1 & biha02==1)
replace presion = 0 if (biha01==2 | (biha01==1 & biha02==2) | (biha01==1 & biha02==3))

* CORREGIDO vs main_dofile.do: era "biha03==1 & biha03==3" (nunca verdadero, sin ceros)
gen hipertenso = .
replace hipertenso = 1 if biha03 == 2
replace hipertenso = 0 if (biha03==1 | biha03==3)

* CORREGIDO vs main_dofile.do: era "biha03==2 & biha04==1 | biha05_02==1" (| sin parentesis).
* Se alinea con 2009/2013 (biha03==2 & biha04==1 & item de farmacos==1).
* Verificado contra el manual 2018 (2026-12-24): biha05_01 = dieta y biha05_02 = medicamentos
* (en 2009/2013 es biha05_01).
gen trat_hiper = .
replace trat_hiper = 1 if (biha03==2 & biha04==1 & biha05_02==1)
replace trat_hiper = 0 if ((biha03==2 & biha04==2) | (biha03==2 & biha05_02==2))

gen colesterol = .
replace colesterol = 1 if (bico01==1 & bico02==1)
replace colesterol = 0 if (bico01==2 | (bico01==1 & bico02==2) | (bico01==1 & bico02==3))

gen trat_col = .
replace trat_col = 1 if (bico03==1 & bico04==1 & bico05_02==1)
replace trat_col = 0 if ((bico03==1 & bico04==2) | (bico03==1 & bico04==1 & bico05_02==2))

* En 2018 la pregunta de glucemia es bidi07
gen glucemia = .
replace glucemia = 1 if inlist(bidi07, 1, 2, 3)
replace glucemia = 0 if bidi07 == 4

* En 2018 el tratamiento con farmacos se pregunta en dos items: bidi04_01 = insulina y
* bidi04_03 = medicamentos (bidi04_02 = dieta); en 2009/2013 bidi04_01 = medicamentos.
* Tratado = insulina o medicamentos; no tratado = ninguno de los dos. La version anterior
* dejaba en 0 a quien respondia Si a uno solo (la media de 2018 caia a 0,09 contra 0,40-0,44).
gen trat_diab = .
replace trat_diab = 1 if (bidi01==1 & bidi03==1 & (bidi04_01==1 | bidi04_03==1))
replace trat_diab = 0 if ((bidi01==1 & bidi03==2) | (bidi01==1 & bidi03==1 & bidi04_01==2 & bidi04_03==2))

* Outcomes sin seleccion por diagnostico (2026-12-24). hta_dx = tiene diagnostico de
* hipertension (mas de una vez); quien nunca se tomo la presion cuenta como 0. Los _inc
* ponen 0 a quien no tiene diagnostico, para tener el tratamiento sobre toda la poblacion.
gen byte hta_dx = (biha03 == 2) if inlist(biha03, 1, 2, 3)
replace hta_dx = 0 if biha01 == 2
gen byte trat_hiper_inc = trat_hiper
replace trat_hiper_inc = 0 if inlist(biha03, 1, 3) | biha01 == 2
gen byte dm_dx = (bidi01 == 1) if inlist(bidi01, 1, 2)
gen byte trat_diab_inc = trat_diab
replace trat_diab_inc = 0 if bidi01 == 2
gen byte glucemia_1a = (bidi07 == 1) if inrange(bidi07, 1, 4)


* Practicas preventivas de cancer (rastreo); no son diagnostico de cancer.
* Mamografia en los ultimos 2 años (mujeres de 40 años o mas) y Papanicolaou en los ultimos
* 2 años (mujeres); libros de codigos INDEC. Ns/nc queda en missing.
gen mamografia = .
replace mamografia = 1 if sexo == 2 & edad >= 40 & bipp01 == 1 & inlist(bipp02, 1, 2)
replace mamografia = 0 if sexo == 2 & edad >= 40 & (bipp01 == 2 | (bipp01 == 1 & inlist(bipp02, 3, 4)))
gen papanicolaou = .
replace papanicolaou = 1 if sexo == 2 & bipp03 == 1 & inlist(bipp04, 1, 2)
replace papanicolaou = 0 if sexo == 2 & (bipp03 == 2 | (bipp03 == 1 & inlist(bipp04, 3, 4)))
* Estudio de rastreo de cancer de colon alguna vez (50 años o mas; solo 2013 y 2018)
gen colon_rastreo = .
replace colon_rastreo = 1 if edad >= 50 & (bicc01_01 == 1 | bicc01_02 == 1 | bicc01_03 == 1)
replace colon_rastreo = 0 if edad >= 50 & bicc01_01 == 2 & bicc01_02 == 2 & bicc01_03 == 2

keep id year provincia region ponderador ingreso nbi cobertura sexo edad secundario ///
     laboral mala_salud presion hipertenso trat_hiper colesterol trat_col glucemia trat_diab mamografia papanicolaou colon_rastreo hta_dx trat_hiper_inc dm_dx trat_diab_inc glucemia_1a inc_ord
destring id ponderador, replace
recast double id ponderador
save "ENFR/enfr_2018_clean", replace


*==============================================================================
**# Unificacion
*==============================================================================
use "ENFR/enfr_2005_clean", clear
foreach i in 2009 2013 2018 {
    append using "ENFR/enfr_`i'_clean"
}

recast int year
assert inlist(year, 2005, 2009, 2013, 2018)
tab year, m

*--- Etiquetas (una sola vez, identicas en todas las olas) -------------------
label drop _all

label define sino      1 "Sí" 0 "No"
label define region    1 "GBA" 2 "Pampeana" 3 "Noroeste" 4 "Noreste" 5 "Cuyo" 6 "Patagónica"
label define sexo      1 "hombre" 2 "mujer"
label define laboral   1 "ocupado" 2 "desocupado" 3 "inactivo"
label define glucemia  1 "Alguna vez se medió" 0 "Nunca se midió"
label define province  2 "Ciudad Autónoma de Buenos Aires" 6 "Buenos Aires" 10 "Catamarca" ///
    14 "Córdoba" 18 "Corrientes" 22 "Chaco" 26 "Chubut" 30 "Entre Ríos" 34 "Formosa" ///
    38 "Jujuy" 42 "La Pampa" 46 "La Rioja" 50 "Mendoza" 54 "Misiones" 58 "Neuquén" ///
    62 "Río Negro" 66 "Salta" 70 "San Juan" 74 "San Luís" 78 "Santa Cruz" 82 "Santa Fe" ///
    86 "Santiago del Estero" 90 "Tucumán" 94 "Tierra del Fuego"

foreach v in nbi cobertura secundario mala_salud acceso presion hipertenso trat_hiper ///
             colesterol trat_col trat_diab diabetes {
    label values `v' sino
}
label values region   region
label values sexo     sexo
label values laboral  laboral
label values glucemia glucemia
label values provincia province

label variable id           "Identificador"
label variable year         "Año de la ENFR"
label variable etapa1       "Etapa 1 del muestreo"
label variable provincia    "Provincia"
label variable region       "Región estadística"
label variable ponderador   "Ponderador de la persona seleccionada"
label variable ingreso      "Grupos de rango del ingreso total mensual del hogar (pesos de cada ola)"
label variable inc_ord     "Ingreso ordinal del hogar para quintiles dentro de cada ola (rango 1-18 en 2005 y 1-17 en 2009 y 2013; monto en 2018): la escala cambia por ola"
label variable nbi          "Al menos un indicador de NBI (no existe en 2013 ni 2018)"
label variable cobertura    "Cobertura de salud (1 = obra social/prepaga)"
label variable sexo         "Sexo de la persona seleccionada"
label variable edad         "Edad de la persona seleccionada"
label variable secundario   "Nivel secundario completo o más"
label variable laboral      "Condición laboral"
label variable mala_salud   "Salud general mala o regular"
label variable acceso       "Acceso a atención médica (no existe en 2018)"
label variable presion      "Se tomó la presión en el último año"
label variable hipertenso   "Es hipertenso"
label variable trat_hiper   "Tratamiento de hipertensión con fármacos"
label variable colesterol   "Se midió el colesterol en el último año"
label variable trat_col     "Tratamiento de colesterol con fármacos"
label variable glucemia     "Medición de glucemia"
label variable trat_diab    "Tratamiento de diabetes con fármacos"
label variable mamografia   "Mamografía en los últimos 2 años (mujeres 40+; práctica preventiva)"
label variable papanicolaou "Papanicolaou en los últimos 2 años (mujeres; práctica preventiva)"
label variable colon_rastreo "Estudio de rastreo de cáncer de colon alguna vez (50+; solo 2013 y 2018)"
label variable diabetes     "Tiene dato de tratamiento de diabetes (solo 2013)"
label variable hta_dx          "Diagnostico de hipertension (mas de una vez); 0 incluye nunca medido"
label variable trat_hiper_inc  "Trata hipertension con farmacos, sobre toda la poblacion (0 si sin diagnostico)"
label variable dm_dx           "Diagnostico de diabetes alguna vez (incluye diabetes gestacional)"
label variable trat_diab_inc   "Trata diabetes con farmacos, sobre toda la poblacion (0 si sin diagnostico)"
label variable glucemia_1a     "Medicion de glucemia en el ultimo anio"

*--- Grupos etarios (misma definicion en todas las olas) ----------------------
gen byte grupo_edad = .
replace grupo_edad = 1 if inrange(edad, 18, 35)
replace grupo_edad = 2 if inrange(edad, 36, 45)
replace grupo_edad = 3 if inrange(edad, 46, 65)
replace grupo_edad = 4 if edad >= 66 & !missing(edad)
label define grupo_edad 1 "18-35" 2 "36-45" 3 "46-65" 4 "66 y más"
label values grupo_edad grupo_edad
label variable grupo_edad "Grupo etario de la persona seleccionada"
tab grupo_edad year, m

*--- Provincia en todas las olas ---------------------------------------------
quietly count if missing(provincia)
display as text "Observaciones sin provincia: " r(N)
assert r(N) == 0
assert inlist(provincia, 2, 6, 10, 14, 18, 22, 26, 30, 34, 38, 42, 46, 50, 54, 58, 62, ///
                         66, 70, 74, 78, 82, 86, 90, 94)
tab provincia year, m

*--- Identificador -----------------------------------------------------------
* Correcciones manuales heredadas de main_dofile.do.
* El segundo parche depende del orden de las filas (aplica porque se apende
* en el mismo orden). Reemplazar por una condicion sobre id/year cuando se
* conozca el id original de esa fila.
duplicates report id
duplicates report id year
replace id = 111116100362 if id == 6100362 & year == 2005
list id year provincia in 66419
replace id = 11111754846682 in 66419
duplicates report id
duplicates report id year

* Se descartan solo duplicados exactos (todas las variables iguales).
duplicates drop
* Los id-year que sigan repetidos NO se borran: se marcan.
* 02_cobertura_plan_redes.do los trata con merge m:1 por id year.
duplicates tag id year, gen(dup_idyear)
label variable dup_idyear "Otras observaciones con el mismo id y year (0 = unico)"
tab year dup_idyear, m

compress
save "ENFR/enfr_unificada", replace

