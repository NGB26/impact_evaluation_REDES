

/*Evaluación de impacto del Programa Redes. 
Autor: Nicolás García Balus (nicolasga@iadb.org // nicolas.gbalus@gmail.com)
*/ 



cd "C:\Users\NICOLASGA\OneDrive - Inter-American Development Bank Group\General - SCL_SPH_SPH_CAR\Productos de conocimiento\ESW Evaluación REDES\Bases de datos"


**# IMPORTO BASES PLAN REDES 
*2018 
import delimited "C:\Users\NICOLASGA\OneDrive - Inter-American Development Bank Group\General - SCL_SPH_SPH_CAR\Productos de conocimiento\ESW Evaluación REDES\Bases de datos\ENFR\Bases plan redes\ENFR 2018 - Base para Plan Redes.txt", clear 
gen year=2018
rename plan_redes plan_redes_18
save ENFR\enfr_2018_redes, replace 

import excel "C:\Users\NICOLASGA\OneDrive - Inter-American Development Bank Group\General - SCL_SPH_SPH_CAR\Productos de conocimiento\ESW Evaluación REDES\Bases de datos\ENFR\Bases plan redes\plan_redes_id_limpio", firstrow clear 
gen year=2013
rename *, lower 
destring id, replace 
duplicates report id 
duplicates drop id , force 
rename plan_redes plan_redes_13 
save ENFR\enfr_2013_redes, replace 
 



**# ENFR 2005 

use "ENFR\trabajoENFR2005.dta",clear 

gen year=2005

generate pob_urb=.

generate agl_urb=.

* Identificador
rename identifi id
label variable id "Identificador"

* Identificador de etapa de muestreo
rename nuevaarea etapa1
label variable etapa1 "etapa 1 del muestreo"

* Provincia
rename prov	provincia
label variable provincia "Provincia"

* Regiones
rename region region	
label variable region "Región estadística"
label define region 1 "GBA" 2 "Pampeana" 3 "Noroeste" 4 "Noreste" 5 "Cuyo" 6 "Patagónica", modify
label values region region

* Ponderador
rename w_pers ponderador	
label variable ponderador "Ponderador de la persona seleccionada"

* INGRESO : se definen según lo estipulado 3 niveles de ingreso
gen ingreso=.
replace ingreso=1 if (ranging>=0 & ranging<=6)
replace ingreso=2 if (ranging>=7 & ranging<=12)
replace ingreso=3 if (ranging>=13 & ranging<=18)

* nota: 1 "entre 0 y 600" 2 "entre 601 y 1500" 3 "igual o mayor a 1501"

label variable ingreso "Grupos de Rango del Ingreso Total Mensual del hogar en Pesos" 
* NOTA: no se consideran los valores missing.

* NBI : se genera dummy si tiene al menos un indicador de NBI
gen nbi=.
replace nbi=1 if nbi_tot>0
replace nbi=0 if nbi_tot==0
label variable nbi "Indica al menos un indicador de NBI"
label define nbi 1 "Sí" 0 "No", modify
label values nbi nbi

/* COBERTURA DE SALUD: se genera dummy para indicar cobertura excluyendo servicio público o solo emergencia

Valores originales variable cs
 1 = sólo plan de salud privado
 2 = plan de salud privado y otro
 3 = sólo obra social
 4 = obra social y otro no privado
 5 = sólo servicio de emergencia
 6 = sólo plan  o seguro público
 7 = plan o seguro público y servicio de emergencia
 8 = no está asociado a nada
 9 = ns/nc 
 */
 
gen cobertura = .
replace cobertura = 1 if (cs>=1 & cs<=4)
replace cobertura = 0 if (cs>=5 & cs<=9)
label variable cobertura "Cobertura de salud de la persona seleccionada"
label define cobertura 1 "Sí" 0 "No", modify
rename chch04 sexo	
label values cobertura cobertura

* Sexo
label variable sexo "Sexo de la persona seleccionada"
label define sexo 1 "hombre" 2 "mujer", modify
label values sexo sexo


* Edad en años
rename chch05 edad	
label variable edad "Edad de la persona seleccionada"

/* EDUCACIÓN: 

Valores originales variable nivinstr
 1 = sin instrucción
 2 = primario incompleto
 3 = primario completo
 4 = secundario incompleto
 5 = secundario completo
 6 = terciario o universitario incompleto
 7 = terciario o universitario completo y más
 8 = educación especial
 */

rename nivinstr educa	
label variable educa "Nivel de instrucción de la persona seleccionada"
label define educa 1 "sin instrucción" 2 "primario incompleto" 3 "primario completo" 4 "secundario incompleto" 5 "secundario completo" 6 "terciario o universitario incompleto" 7 "terciario o universitario completo y más" 8 "educación especial", modify
label values educa educa


gen secundario = .
replace secundario = 1 if (educa>=5 & educa<=7)
replace secundario = 0 if (educa>=1 & educa<=4 | educa==8)
label variable secundario "Nivel secundario completo o más"
label define secundario 1 "Sí" 0 "No", modify
label values secundario secundario

* Ocupación 
rename c_act laboral	
label variable laboral "Condición laboral de la persona seleccionada"
label define laboral 1 "ocupado" 2 "desocupado" 3 "inactivo", modify
label values laboral laboral


/********************************************
     DATOS DE FACTORES DE RIESGO EN SALUD
********************************************/

* SALUD GENERAL
* Mala salud: mala o regular
gen mala_salud = .
replace mala_salud = 1 if (cisg01==4 | cisg01==5)
replace mala_salud = 0 if (cisg01>=1 & cisg01<=3)
label variable mala_salud "En general, usted diría que su salud es"
label define mala_salud 1 "Sí" 0 "No", modify
label values mala_salud mala_salud

* Saludable: excelente, muy buena, buena
gen saludable = .
replace saludable = 1 if (cisg01>=1 & cisg01<=3)
replace saludable = 0 if (cisg01==4 | cisg01==5)
label variable saludable "En general, usted diría que su salud es"
label define saludable 1 "Sí" 0 "No", modify
label values saludable saludable

* Consulta médico
gen consul_med= .
replace consul_med = 1 if ciam01_1==1
replace consul_med = 0 if ciam01_1==2	
label variable consul_med "En las últimas 4 semanas, ¿consultó al médico?"
label define consul_med 1 "Sí" 0 "No", modify
label values consul_med consul_med

* Consulta dentista
gen consul_dent= .
replace consul_dent = 1 if ciam01_2==1
replace consul_dent = 0 if ciam01_2==2	
label variable consul_dent "En las últimas 4 semanas, ¿consultó al dentista?"
label define consul_dent 1 "Sí" 0 "No", modify
label values consul_dent consul_dent

* Consulta psicólogo/psicoanalista/psiquiatra
gen consul_psico= .
replace consul_psico = 1 if ciam01_3==1
replace consul_psico = 0 if ciam01_3==2	
label variable consul_psico "En las últimas 4 semanas, ¿consultó al psicólogo/psicoanalista/psiquiatra?"
label define consul_psico 1 "Sí" 0 "No", modify
label values consul_psico consul_psico

* Consulta kinesiólogo/fonoaudiólogo/enfermero
gen consul_otros= .
replace consul_otros = 1 if ciam01_4==1
replace consul_otros = 0 if ciam01_4==2	
label variable consul_otros "En las últimas 4 semanas, ¿consultó al kinesiólogo/fonoaudiólogo/enfermero?"
label define consul_otros 1 "Sí" 0 "No", modify
label values consul_otros consul_otros


* En las últimas 4 semanas, ¿sintió algún malestar o tuvo algún problema de salud? : ciam02 =1 si =2 no

* ACCESO A ATENCIÓN MÉDICA
gen acceso = 0 if ciam02 ==1
replace acceso = 1 if (ciam01_1==1 | ciam01_2==1 | ciam01_3==1 | ciam01_4==1) 
tab acceso, m

/* Razones no consulta
   CIAM04: ¿Por qué no consulto? 
1 = no tenía tiempo
2 = no tenia dinero
3 = no le pareció importante
4 = pidió turno y todavía no lo atendieron
5 = otra razón 
*/

label define ciam04 1 "no tenía tiempo" 2 "no tenia dinero" 3 "no le pareció importante" 4 "pidió turno y todavía no lo atendieron" 5 "otra razón", modify
label values ciam04 ciam04
rename ciam04 r_noconsulta


* PRESIÓN ARTERIAL : genera dummy si se la tomó el último año

gen presion= .
replace presion = 1 if (ciha01==1 & ciha02==1)
replace presion = 0 if (ciha01==2 | ((ciha01==1 & ciha02==2) | (ciha01==1 & ciha02==3)))
label variable presion "Se tomó la presión en el último año"
label define presion 1 "Sí" 0 "No", modify
* nota: 1 si se tomo y en el ultimo año; 0 si se tomó pero no en el último año
label values presion presion

* Hipertenso: si más de una vez tuvo presión alta
gen hipertenso=.
replace hipertenso = 1 if (ciha03==2)
replace hipertenso = 0 if (ciha03==1 | ciha03==3)
label variable hipertenso "Es hipertenso"
label define hipertenso 1 "Sí" 0 "No", modify
label values hipertenso hipertenso

* Tratamiento de la hipertensión con fármacos: tratados con fámacos vs (no tratados + no tratados con fármacos)
gen trat_hiper=.
replace trat_hiper = 1 if (ciha03==2 & ((ciha04==1 & ciha05==1) | (ciha04==1 & ciha05==3)))
replace trat_hiper = 0 if ((ciha03==2 & ciha04==2) | (ciha03==2 & ciha05==2))
label variable trat_hiper "Tratamiento de la hipertensión con fármacos"
label define trat_hiper 1 "Sí" 0 "No", modify
label values trat_hiper trat_hiper


* COLESTEROL : genera dummy si se midió el último año

gen colesterol= .
replace colesterol = 1 if (cico01==1 & cico02==1)
replace colesterol = 0 if (cico01==2 | (cico01==1 & cico02==2) | (cico01==1 & cico02==3))
label variable colesterol "Se midió el colesterol en el último año"
label define colesterol 1 "Sí" 0 "No", modify
label values colesterol colesterol


* Tratamiento de colesterol con fármacos: tratados con fámacos vs (no tratados + no tratados con fármacos)
gen trat_col=.
replace trat_col = 1 if ((cico03==1 & cico04==1 & cico05==1) | (cico03==1 & cico04==1 & cico05==3))
replace trat_col = 0 if ((cico03==1 & cico04==2) | (cico03==1 & cico05==2))
label variable trat_col "Tratamiento del colesterol con farmacos"
label define trat_col 1 "Sí" 0 "No", modify
label values trat_col trat_col


* Medición GLUCEMIA: Genera dummy si alguna vez se midió la glucemia
gen glucemia= .
replace glucemia = 1 if (cidi05==1 | cidi05==2 | cidi05==3)
replace glucemia = 0 if cidi05==4
label variable glucemia "Medición de glucemia"
label define glucemia 1 "Alguna vez se medió" 0 "Nunca se midió", modify
label values glucemia glucemia 

* Tratamiento de diabetes con fármacos: tratados con fámacos vs (no tratados + no tratados con fármacos)
gen trat_diab=.
replace trat_diab = 1 if ((cidi01==1 & cidi03==1 & cidi04==1 )|(cidi01==1 & cidi03==1 & cidi04==3))
replace trat_diab = 0 if ((cidi01==1 & cidi03==2) |(cidi01==1 & cidi03==1 & cidi04==2))
label variable trat_diab "Tratamiento de diabetes con fármacos"
label define trat_diab 1 "Sí" 0 "No", modify
label values trat_diab trat_diab

keep id year etapa1 provincia region pob_urb agl_urb ponderador ingreso nbi cobertura sexo edad secundario laboral mala_salud acceso presion hipertenso trat_hiper colesterol trat_col glucemia trat_diab

save ENFR\enfr_2005_clean, replace 


**# ENFR 2009

use ENFR\trabajoENFR2009, clear 

gen year = 2009

* Identificador
rename identifi id
label variable id "Identificador"

* Identificador de etapa de muestreo
rename etapa1 et_muestreo
gen etapa1=et_muestreo*100
label variable etapa1 "etapa 1 del muestreo"

* Provincia
rename prvnc provincia
label variable provincia "Provincia"

* Regiones
rename region region	
label variable region "Región estadística"
label define region 1 "GBA" 2 "Pampeana" 3 "Noroeste" 4 "Noreste" 5 "Cuyo" 6 "Patagónica", modify
label values region region

* Ponderador
rename w_pers ponderador	
label variable ponderador "Ponderador de la persona seleccionada"

* INGRESO : se definen según lo estipulado 3 niveles de ingreso
gen ingreso=.
replace ingreso=1 if (rangoing>=0 & rangoing<=9)
replace ingreso=2 if (rangoing>=10 & rangoing<=12)
replace ingreso=3 if (rangoing>=13 & rangoing<=17)

* nota: 1 "entre 0 y 1750" 2 "entre 1751 y 4000" 3 "igual o mayor a 4001"

label variable ingreso "Grupos de Rango del Ingreso Total Mensual del hogar en Pesos"

* NOTA:no se consideran los valores missing.

* NBI : se genera dummy si tiene al menos un indicador de NBI
gen nbi=.
replace nbi=1 if nbi_t>0
replace nbi=0 if nbi_t==0
label variable nbi "Indica al menos un indicador de NBI"
label define nbi 1 "Sí" 0 "No", modify
label values nbi nbi

/* COBERTURA DE SALUD: se genera dummy para indicar cobertura excluyendo servicio público o solo emergencia

Valores originales variable cob_salud
 1 = sólo plan de salud privado
 2 = plan de salud privado y otro
 3 = sólo obra social
 4 = obra social y otro no privado
 5 = sólo servicio de emergencia
 6 = sólo plan  o seguro público
 7 = plan o seguro público y servicio de emergencia
 8 = no está asociado a nada
 9 = ns/nc 
 */
 
gen cobertura = .
replace cobertura = 1 if (cob_salud>=1 & cob_salud<=4)
replace cobertura = 0 if (cob_salud>=5 & cob_salud<=9)
label variable cobertura "Cobertura de salud de la persona seleccionada"
label define cobertura 1 "Sí" 0 "No", modify
label values cobertura cobertura

* Sexo
rename bhch04 sexo	
label variable sexo "Sexo de la persona seleccionada"
label define sexo 1 "hombre" 2 "mujer", modify
label values sexo sexo


* Edad en años
rename bhch05 edad	
label variable edad "Edad de la persona seleccionada"

/* EDUCACIÓN: 

Valores originales variable nivinstr
 1 = sin instrucción
 2 = primario incompleto
 3 = primario completo
 4 = secundario incompleto
 5 = secundario completo
 6 = terciario o universitario incompleto
 7 = terciario o universitario completo y más
 8 = educación especial
 */

rename nivinstr educa	
label variable educa "Nivel de instrucción de la persona seleccionada"
label define educa 1 "sin instrucción" 2 "primario incompleto" 3 "primario completo" 4 "secundario incompleto" 5 "secundario completo" 6 "terciario o universitario incompleto" 7 "terciario o universitario completo y más" 8 "educación especial", modify
label values educa educa


gen secundario = .
replace secundario = 1 if (educa>=5 & educa<=7)
replace secundario = 0 if (educa>=1 & educa<=4 | educa==8)
label variable secundario "Nivel secundario completo o más"
label define secundario 1 "Sí" 0 "No", modify
label values secundario secundario

* Ocupación 
rename c_act laboral	
label variable laboral "Condición laboral de la persona seleccionada"
label define laboral 1 "ocupado" 2 "desocupado" 3 "inactivo", modify
label values laboral laboral


/********************************************
     DATOS DE FACTORES DE RIESGO EN SALUD
********************************************/

* SALUD GENERAL
* Mala salud: mala o regular
gen mala_salud = .
replace mala_salud = 1 if (bisg01==4 | bisg01==5)
replace mala_salud = 0 if (bisg01>=1 & bisg01<=3)
label variable mala_salud "En general, usted diría que su salud es"
label define mala_salud 1 "Sí" 0 "No", modify
label values mala_salud mala_salud

* Saludable: excelente, muy buena, buena
gen saludable = .
replace saludable = 1 if (bisg01>=1 & bisg01<=3)
replace saludable = 0 if (bisg01==4 | bisg01==5)
label variable saludable "En general, usted diría que su salud es"
label define saludable 1 "Sí" 0 "No", modify
label values saludable saludable

* Consulta médico
gen consul_med= .
replace consul_med = 1 if biam01_01==1
replace consul_med = 0 if biam01_01==2	
label variable consul_med "En las últimas 4 semanas, ¿consultó al médico?"
label define consul_med 1 "Sí" 0 "No", modify
label values consul_med consul_med

* Consulta dentista
gen consul_dent= .
replace consul_dent = 1 if biam01_02==1
replace consul_dent = 0 if biam01_02==2	
label variable consul_dent "En las últimas 4 semanas, ¿consultó al dentista?"
label define consul_dent 1 "Sí" 0 "No", modify
label values consul_dent consul_dent

* Consulta psicólogo/psicoanalista/psiquiatra
gen consul_psico= .
replace consul_psico = 1 if biam01_03==1
replace consul_psico = 0 if biam01_03==2	
label variable consul_psico "En las últimas 4 semanas, ¿consultó al psicólogo/psicoanalista/psiquiatra?"
label define consul_psico 1 "Sí" 0 "No", modify
label values consul_psico consul_psico

* Consulta kinesiólogo/fonoaudiólogo/enfermero
gen consul_otros= .
replace consul_otros = 1 if biam01_04==1
replace consul_otros = 0 if biam01_04==2	
label variable consul_otros "En las últimas 4 semanas, ¿consultó al kinesiólogo/fonoaudiólogo/enfermero?"
label define consul_otros 1 "Sí" 0 "No", modify
label values consul_otros consul_otros


* En las últimas 4 semanas, ¿sintió algún malestar o tuvo algún problema de salud? : ciam02 =1 si =2 no

* ACCESO A ATENCIÓN MÉDICA
gen acceso = 0 if biam02 ==1
replace acceso = 1 if (biam01_01==1 | biam01_02==1 | biam01_03==1 | biam01_04==1) 
tab acceso, m


/* Razones no consulta
   CIAM04: ¿Por qué no consulto? 
1 = no tenía tiempo
2 = no tenia dinero
3 = no le pareció importante
4 = pidió turno y todavía no lo atendieron
5 = otra razón 
*/

label define biam04 1 "no tenía tiempo" 2 "no tenia dinero" 3 "no le pareció importante" 4 "pidió turno y todavía no lo atendieron" 5 "otra razón", modify
label values biam04 biam04
rename biam04 r_noconsulta


* PRESIÓN ARTERIAL : genera dummy si se la tomó el último año

gen presion= .
replace presion = 1 if (biha01==1 & biha02==1)
replace presion = 0 if (biha01==2 | ((biha01==1 & biha02==2) | (biha01==1 & biha02==3)))
label variable presion "Se tomó la presión en el último año"
label define presion 1 "Sí" 0 "No", modify
label values presion presion
* nota: 1 si se tomo y en el ultimo año; 0 si se tomó pero no en el último año


* Hipertenso: si más de una vez tuvo presión alta
gen hipertenso=.
replace hipertenso = 1 if (biha03==2)
replace hipertenso = 0 if (biha03==1 | biha03==3)
label variable hipertenso "Es hipertenso"
label define hipertenso 1 "Sí" 0 "No", modify
label values hipertenso hipertenso


* Tratamiento de la hipertensión con fármacos: tratados con fámacos vs (no tratados + no tratados con fármacos)
gen trat_hiper=.
replace trat_hiper = 1 if (biha03==2 & biha04==1 & biha05_01==1)
replace trat_hiper = 0 if ((biha03==2 & biha04==2) | (biha03==2 & biha05_01==2))
*replace trat_hiper = 1 if (biha03==1 & trat_hiper==.)
label variable trat_hiper "Tratamiento de la hipertensión con fármacos"
label define trat_hiper 1 "Sí" 0 "No", modify
label values trat_hiper trat_hiper


* COLESTEROL : genera dummy si se midió el último año

gen colesterol= .
replace colesterol = 1 if (bico01==1 & bico02==1)
replace colesterol = 0 if (bico01==2 | (bico01==1 & bico02==2) | (bico01==1 & bico02==3))
label variable colesterol "Se midió el colesterol en el último año"
label define colesterol 1 "Sí" 0 "No", modify
label values colesterol colesterol


* Tratamiento de colesterol con fármacos: tratados con fámacos vs (no tratados + no tratados con fármacos)
gen trat_col=.
replace trat_col = 1 if (bico03==1 & bico04==1 & bico05_01==1)
replace trat_col = 0 if ((bico03==1 & bico04==2) | (bico03==1 & bico04==1 & bico05_01==2))
*replace trat_col = 1 if (bico03==1 & trat_col==.)
label variable trat_col "Tratamiento del colesterol con farmacos"
label define trat_col 1 "Sí" 0 "No", modify
label values trat_col trat_col


* Medición GLUCEMIA: Genera dummy si alguna vez se midió la glucemia
gen glucemia= .
replace glucemia = 1 if (bidi05==1 | bidi05==2 | bidi05==3)
replace glucemia = 0 if (bidi05==4)
label variable glucemia "Medición de glucemia"
label define glucemia 1 "Alguna vez se medió" 0 "Nunca se midió", modify
label values glucemia glucemia 

* Tratamiento de diabetes con fármacos: tratados con fámacos vs (no tratados + no tratados con fármacos)
gen trat_diab=.
replace trat_diab = 1 if (bidi01==1 & bidi03==1 & bidi04_01==1)
replace trat_diab = 0 if ((bidi01==1 & bidi03==2) | (bidi01==1 & bidi03==1 & bidi04_01==2))
*replace trat_diab = 0 if (bidi01==1 & trat_diab==.)
label variable trat_diab "Tratamiento de diabetes con fármacos"
label define trat_diab 1 "Sí" 0 "No", modify
label values trat_diab trat_diab

keep id year etapa1 provincia pob_urb agl_urb region ponderador ingreso nbi cobertura sexo edad secundario laboral mala_salud acceso presion hipertenso trat_hiper colesterol trat_col glucemia trat_diab

save ENFR\enfr_2009_clean, replace 

**# ENFR 2013

use ENFR\trabajoENFR2013, clear 


/********************************************
               DATOS GENERALES
********************************************/
* AÑO DE LA ENCUESTA
gen year = 2013

* Identificador
label variable id "Identificador"

* Identificador de etapa de muestreo
gen etapa1=cod_etapa_1*10
label variable etapa1 "etapa 1 del muestreo"

* Provincia
rename cod_provincia provincia
label variable provincia "Provincia"

* Regiones
rename region region	
label variable region "Región estadística"
label define region 1 "GBA" 2 "Pampeana" 3 "Noroeste" 4 "Noreste" 5 "Cuyo" 6 "Patagónica", modify
label values region region

* Ponderador
rename ponderacion ponderador	
label variable ponderador "Ponderador de la persona seleccionada"

* INGRESO : se definen según lo estipulado 3 niveles de ingreso
gen ingreso=.
replace ingreso=1 if (rango_ingreso>=0 & rango_ingreso<=8)
replace ingreso=2 if (rango_ingreso>=9 & rango_ingreso<=12)
replace ingreso=3 if (rango_ingreso>=13 & rango_ingreso<=17)

* nota:  1 "entre 0 y 4500" 2 "entre 4501 y 10000" 3 "igual o mayor a 10001"
label variable ingreso "Grupos de Rango del Ingreso Total Mensual del hogar en Pesos"

* NOTA:no se consideran los valores missing.

* NBI : se genera dummy si tiene al menos un indicador de NBI
gen nbi=.   /*No se genera para el 2013 porque no hay nbi en la encuesta*/ 

/* COBERTURA DE SALUD: se genera dummy para indicar cobertura excluyendo servicio público o solo emergencia

Valores originales variable cobertura_salud - La variable es disinta a la que se venía usando hasta ahora
1 = Con obra social o prepaga
2 = Sin obra social o prepaga
9 = Ns/Nc
 */

gen cobertura = .
replace cobertura = 1 if (cobertura_salud==1)
replace cobertura = 0 if (cobertura_salud!=1)
label variable cobertura "Cobertura de salud de la persona seleccionada"
label define cobertura 1 "Sí" 0 "No", modify
label values cobertura cobertura

* Sexo
rename bhch04 sexo	
label variable sexo "Sexo de la persona seleccionada"
label define sexo 1 "hombre" 2 "mujer", modify
label values sexo sexo

* Edad en años
rename bhch05 edad	

/* valores de la variable: 
98 Mayor o igual a 98 años
99 Ns/Nc;
pero se controló y no hay missing
*/

label variable edad "Edad de la persona seleccionada"

/* EDUCACIÓN:  SE MANTIENE IGUAL A COMO VENÍA SIENDO HASTA AHORA

Valores originales variable nivinstr
 1 = sin instrucción
 2 = primario incompleto
 3 = primario completo
 4 = secundario incompleto
 5 = secundario completo
 6 = terciario o universitario incompleto
 7 = terciario o universitario completo y más
 8 = educación especial
 */

rename nivel_instruccion educa	
label variable educa "Nivel de instrucción de la persona seleccionada"
label define educa 1 "sin instrucción" 2 "primario incompleto" 3 "primario completo" 4 "secundario incompleto" 5 "secundario completo" 6 "terciario o universitario incompleto" 7 "terciario o universitario completo y más" 8 "educación especial", modify
label values educa educa


gen secundario = .
replace secundario = 1 if (educa>=5 & educa<=7)
replace secundario = 0 if (educa>=1 & educa<=4 | educa==8)
label variable secundario "Nivel secundario completo o más"
label define secundario 1 "Sí" 0 "No", modify
label values secundario secundario

* Ocupación 
rename condicion_actividad laboral	
label variable laboral "Condición laboral de la persona seleccionada"
label define laboral 1 "ocupado" 2 "desocupado" 3 "inactivo", modify
label values laboral laboral


/********************************************
     DATOS DE FACTORES DE RIESGO EN SALUD
********************************************/

* SALUD GENERAL - se mantienen iguales hasta ahora 
* Mala salud: mala o regular
gen mala_salud = .
replace mala_salud = 1 if (bisg01==4 | bisg01==5)
replace mala_salud = 0 if (bisg01>=1 & bisg01<=3)
label variable mala_salud "En general, usted diría que su salud es"
label define mala_salud 1 "Sí" 0 "No", modify
label values mala_salud mala_salud

* Saludable: excelente, muy buena, buena
gen saludable = .
replace saludable = 1 if (bisg01>=1 & bisg01<=3)
replace saludable = 0 if (bisg01==4 | bisg01==5)
label variable saludable "En general, usted diría que su salud es"
label define saludable 1 "Sí" 0 "No", modify
label values saludable saludable

* Consulta médico
gen consul_med= .
replace consul_med = 1 if biam01_01==1
replace consul_med = 0 if biam01_01==2	
label variable consul_med "En las últimas 4 semanas, ¿consultó al médico?"
label define consul_med 1 "Sí" 0 "No", modify
label values consul_med consul_med

* Consulta dentista
gen consul_dent= .
replace consul_dent = 1 if biam01_02==1
replace consul_dent = 0 if biam01_02==2	
label variable consul_dent "En las últimas 4 semanas, ¿consultó al dentista?"
label define consul_dent 1 "Sí" 0 "No", modify
label values consul_dent consul_dent

* Consulta psicólogo/psicoanalista/psiquiatra
gen consul_psico= .
replace consul_psico = 1 if biam01_03==1
replace consul_psico = 0 if biam01_03==2	
label variable consul_psico "En las últimas 4 semanas, ¿consultó al psicólogo/psicoanalista/psiquiatra?"
label define consul_psico 1 "Sí" 0 "No", modify
label values consul_psico consul_psico

* Consulta kinesiólogo/fonoaudiólogo/enfermero
gen consul_otros= .
replace consul_otros = 1 if biam01_04==1
replace consul_otros = 0 if biam01_04==2	
label variable consul_otros "En las últimas 4 semanas, ¿consultó al kinesiólogo/fonoaudiólogo/enfermero?"
label define consul_otros 1 "Sí" 0 "No", modify
label values consul_otros consul_otros

* En las últimas 4 semanas, ¿sintió algún malestar o tuvo algún problema de salud? : ciam02 =1 si =2 no

* ACCESO A ATENCIÓN MÉDICA
gen acceso = 0 if biam02 ==1
replace acceso = 1 if (biam01_01==1 | biam01_02==1 | biam01_03==1 | biam01_04==1) 
tab acceso, m



/* Razones no consulta
   CIAM04: ¿Por qué no consulto? 
1 = no tenía tiempo
2 = no tenia dinero
3 = no le pareció importante
4 = pidió turno y todavía no lo atendieron
5 = otra razón 
*/

label define biam04 1 "no tenía tiempo" 2 "no tenia dinero" 3 "no le pareció importante" 4 "pidió turno y todavía no lo atendieron" 5 "otra razón", modify
label values biam04 biam04
rename biam04 r_noconsulta


* PRESIÓN ARTERIAL : genera dummy si se la tomó el último año

gen presion= .
replace presion = 1 if (biha01==1 & biha02==1)
replace presion = 0 if (biha01==2 | ((biha01==1 & biha02==2) | (biha01==1 & biha02==3)))
label variable presion "Se tomó la presión en el último año"
label define presion 1 "Sí" 0 "No", modify
label values presion presion
* nota: 1 si se tomo y en el ultimo año; 0 si se tomó pero no en el último año


* Hipertenso: si más de una vez tuvo presión alta
gen hipertenso=.
replace hipertenso = 1 if (biha03==2)
replace hipertenso = 0 if (biha03==1 | biha03==3)
label variable hipertenso "Es hipertenso"
label define hipertenso 1 "Sí" 0 "No", modify
label values hipertenso hipertenso


* Tratamiento de la hipertensión con fármacos: tratados con fámacos vs (no tratados + no tratados con fármacos)
gen trat_hiper=.
replace trat_hiper = 1 if (biha03==2 & biha04==1 & biha05_01==1)
replace trat_hiper = 0 if ((biha03==2 & biha04==2) | (biha03==2 & biha05_01==2))
*replace trat_hiper = 1 if (biha03==1 & trat_hiper==.)
label variable trat_hiper "Tratamiento de la hipertensión con fármacos"
label define trat_hiper 1 "Sí" 0 "No", modify
label values trat_hiper trat_hiper


* COLESTEROL : genera dummy si se midió el último año

gen colesterol= .
replace colesterol = 1 if (bico01==1 & bico02==1)
replace colesterol = 0 if (bico01==2 | (bico01==1 & bico02==2) | (bico01==1 & bico02==3))
label variable colesterol "Se midió el colesterol en el último año"
label define colesterol 1 "Sí" 0 "No", modify
label values colesterol colesterol


* Tratamiento de colesterol con fármacos: tratados con fámacos vs (no tratados + no tratados con fármacos)
gen trat_col=.
replace trat_col = 1 if (bico03==1 & bico04==1 & bico05_01==1)
replace trat_col = 0 if ((bico03==1 & bico04==2) | (bico03==1 & bico04==1 & bico05_01==2))
*replace trat_col = 1 if (bico03==1 & trat_col==.)
label variable trat_col "Tratamiento del colesterol con farmacos"
label define trat_col 1 "Sí" 0 "No", modify
label values trat_col trat_col


* Medición GLUCEMIA: Genera dummy si alguna vez se midió la glucemia
gen glucemia= .
replace glucemia = 1 if (bidi05==1 | bidi05==2 | bidi05==3)
replace glucemia = 0 if (bidi05==4)
label variable glucemia "Medición de glucemia"
label define glucemia 1 "Alguna vez se medió" 0 "Nunca se midió", modify
label values glucemia glucemia 

* Tratamiento de diabetes con fármacos: tratados con fámacos vs (no tratados + no tratados con fármacos)
gen trat_diab=.
replace trat_diab = 1 if (bidi01==1 & bidi03==1 & bidi04_01==1)
replace trat_diab = 0 if ((bidi01==1 & bidi03==2) | (bidi01==1 & bidi03==1 & bidi04_01==2))
*replace trat_diab = 0 if (bidi01==1 & trat_diab==.)
label variable trat_diab "Tratamiento de diabetes con fármacos"
label define trat_diab 1 "Sí" 0 "No", modify
label values trat_diab trat_diab

* Diabetes*

generate diabetes=trat_diab !=.

rename cod_tamao_aglomerado pob_urb

rename aglomerado agl_urb

keep id year etapa1 provincia region pob_urb agl_urb ponderador ingreso nbi cobertura sexo edad secundario laboral mala_salud acceso presion hipertenso trat_hiper colesterol trat_col glucemia diabetes trat_diab

save ENFR\enfr_2013_clean, replace 


**# ENFR 2018 

use ENFR\trabajoENFR2018, clear 
*Año 
gen year=2018 

*identificador 
label variable id "Identificador"

* Provincia 
rename cod_provincia provincia
label variable provincia "Provincia"

* Regiones
rename region region	
label variable region "Región estadística"
label define region 1 "GBA" 2 "Pampeana" 3 "Noroeste" 4 "Noreste" 5 "Cuyo" 6 "Patagónica", modify
label values region region

* Ponderador
rename wf1p ponderador	
label variable ponderador "Ponderador de la persona seleccionada"

* INGRESO : se definen según lo estipulado 3 niveles de ingreso
gen ingreso=.
replace ingreso=1 if (rango_ingreso>=0 & rango_ingreso<=8)
replace ingreso=2 if (rango_ingreso>=9 & rango_ingreso<=12)
replace ingreso=3 if (rango_ingreso>=13 & rango_ingreso<=17)

* nota:  1 "entre 0 y 4500" 2 "entre 4501 y 10000" 3 "igual o mayor a 10001"
label variable ingreso "Grupos de Rango del Ingreso Total Mensual del hogar en Pesos"

* NOTA:no se consideran los valores missing.

* NBI : se genera dummy si tiene al menos un indicador de NBI
gen nbi=.

/* COBERTURA DE SALUD: se genera dummy para indicar cobertura excluyendo servicio público o solo emergencia

Valores originales variable cobertura_salud
1 = Con obra social o prepaga
2 = Sin obra social o prepaga
9 = Ns/Nc
 */

gen cobertura = .
replace cobertura = 1 if (cobertura_salud==1)
replace cobertura = 0 if (cobertura_salud!=1)
label variable cobertura "Cobertura de salud de la persona seleccionada"
label define cobertura 1 "Sí" 0 "No", modify
label values cobertura cobertura

* Sexo
rename bhch03 sexo	
label variable sexo "Sexo de la persona seleccionada"
label define sexo 1 "hombre" 2 "mujer", modify
label values sexo sexo

* Edad en años
rename bhch04 edad	

/* valores de la variable: 
98 Mayor o igual a 98 años
99 Ns/Nc;
pero se controló y no hay missing
*/

label variable edad "Edad de la persona seleccionada"

/* EDUCACIÓN: 

Valores originales variable nivinstr
 1 = sin instrucción
 2 = primario incompleto
 3 = primario completo
 4 = secundario incompleto
 5 = secundario completo
 6 = terciario o universitario incompleto
 7 = terciario o universitario completo y más
 8 = educación especial
 */

rename nivel_instruccion educa	
label variable educa "Nivel de instrucción de la persona seleccionada"
label define educa 1 "sin instrucción" 2 "primario incompleto" 3 "primario completo" 4 "secundario incompleto" 5 "secundario completo" 6 "terciario o universitario incompleto" 7 "terciario o universitario completo y más" 8 "educación especial", modify
label values educa educa


gen secundario = .
replace secundario = 1 if (educa>=5 & educa<=7)
replace secundario = 0 if (educa>=1 & educa<=4 | educa==8)
label variable secundario "Nivel secundario completo o más"
label define secundario 1 "Sí" 0 "No", modify
label values secundario secundario

* Ocupación 
rename condicion_actividad laboral	
label variable laboral "Condición laboral de la persona seleccionada"
label define laboral 1 "ocupado" 2 "desocupado" 3 "inactivo", modify
label values laboral laboral

/********************************************
     DATOS DE FACTORES DE RIESGO EN SALUD
********************************************/

* SALUD GENERAL
* Mala salud: mala o regular
gen mala_salud = .
replace mala_salud = 1 if (bisg01==4 | bisg01==5)
replace mala_salud = 0 if (bisg01>=1 & bisg01<=3)
label variable mala_salud "En general, usted diría que su salud es"
label define mala_salud 1 "Mala" 0 "Buena", modify
label values mala_salud mala_salud

* Saludable: excelente, muy buena, buena
gen saludable = .
replace saludable = 1 if (bisg01>=1 & bisg01<=3)
replace saludable = 0 if (bisg01==4 | bisg01==5)
label variable saludable "En general, usted diría que su salud es"
label define saludable 1 "Buena" 0 "Mala", modify
label values saludable saludable

/*

NO ESTAN LAS VARIABLES DE CONSULTA A MEDICO EN 2018 


* Consulta médico
gen consul_med= .
replace consul_med = 1 if biam01_01==1
replace consul_med = 0 if biam01_01==2	
label variable consul_med "En las últimas 4 semanas, ¿consultó al médico?"
label define consul_med 1 "Sí" 0 "No", modify
label values consul_med consul_med

* Consulta dentista
gen consul_dent= .
replace consul_dent = 1 if biam01_02==1
replace consul_dent = 0 if biam01_02==2	
label variable consul_dent "En las últimas 4 semanas, ¿consultó al dentista?"
label define consul_dent 1 "Sí" 0 "No", modify
label values consul_dent consul_dent

* Consulta psicólogo/psicoanalista/psiquiatra
gen consul_psico= .
replace consul_psico = 1 if biam01_03==1
replace consul_psico = 0 if biam01_03==2	
label variable consul_psico "En las últimas 4 semanas, ¿consultó al psicólogo/psicoanalista/psiquiatra?"
label define consul_psico 1 "Sí" 0 "No", modify
label values consul_psico consul_psico

* Consulta kinesiólogo/fonoaudiólogo/enfermero
gen consul_otros= .
replace consul_otros = 1 if biam01_04==1
replace consul_otros = 0 if biam01_04==2	
label variable consul_otros "En las últimas 4 semanas, ¿consultó al kinesiólogo/fonoaudiólogo/enfermero?"
label define consul_otros 1 "Sí" 0 "No", modify
label values consul_otros consul_otros

* En las últimas 4 semanas, ¿sintió algún malestar o tuvo algún problema de salud? : ciam02 =1 si =2 no

* ACCESO A ATENCIÓN MÉDICA
gen acceso = 0 if biam02 ==1
replace acceso = 1 if (biam01_01==1 | biam01_02==1 | biam01_03==1 | biam01_04==1) 
tab acceso, m



/* Razones no consulta
   CIAM04: ¿Por qué no consulto? 
1 = no tenía tiempo
2 = no tenia dinero
3 = no le pareció importante
4 = pidió turno y todavía no lo atendieron
5 = otra razón 
*/

label define biam04 1 "no tenía tiempo" 2 "no tenia dinero" 3 "no le pareció importante" 4 "pidió turno y todavía no lo atendieron" 5 "otra razón", modify
label values biam04 biam04
rename biam04 r_noconsulta

*/ 

* PRESIÓN ARTERIAL : genera dummy si se la tomó el último año

gen presion= .
replace presion = 1 if (biha01==1 & biha02==1)
replace presion = 0 if (biha01==2 | ((biha01==1 & biha02==2) | (biha01==1 & biha02==3)))
label variable presion "Se tomó la presión en el último año"
label define presion 1 "Sí" 0 "No", modify
label values presion presion
* nota: 1 si se tomo y en el ultimo año; 0 si se tomó pero no en el último año


* Hipertenso: si más de una vez tuvo presión alta
gen hipertenso=.
replace hipertenso = 1 if (biha03==2)
replace hipertenso = 0 if (biha03==1 & biha03==3)
label variable hipertenso "Es hipertenso"
label define hipertenso 1 "Sí" 0 "No", modify
label values hipertenso hipertenso


* Tratamiento de la hipertensión con fármacos: tratados con fámacos vs (no tratados + no tratados con fármacos)
gen trat_hiper=.
replace trat_hiper = 1 if (biha03==2 & biha04==1 | biha05_02==1)
replace trat_hiper = 0 if ((biha03==2 & biha04==2) | (biha03==2 & biha05_02==2))
*replace trat_hiper = 1 if (biha03==1 & trat_hiper==.)
label variable trat_hiper "Tratamiento de la hipertensión con fármacos"
label define trat_hiper 1 "Sí" 0 "No", modify
label values trat_hiper trat_hiper


* COLESTEROL : genera dummy si se midió el último año

gen colesterol= .
replace colesterol = 1 if (bico01==1 & bico02==1)
replace colesterol = 0 if (bico01==2 | (bico01==1 & bico02==2) | (bico01==1 & bico02==3))
label variable colesterol "Se midió el colesterol en el último año"
label define colesterol 1 "Sí" 0 "No", modify
label values colesterol colesterol


* Tratamiento de colesterol con fármacos: tratados con fámacos vs (no tratados + no tratados con fármacos)
gen trat_col=.
replace trat_col = 1 if (bico03==1 & bico04==1 & bico05_02==1)
replace trat_col = 0 if ((bico03==1 & bico04==2) | (bico03==1 & bico04==1 & bico05_02==2))
*replace trat_col = 1 if (bico03==1 & trat_col==.)
label variable trat_col "Tratamiento del colesterol con farmacos"
label define trat_col 1 "Sí" 0 "No", modify
label values trat_col trat_col


* Medición GLUCEMIA: Genera dummy si alguna vez se midió la glucemia
gen glucemia= .
replace glucemia = 1 if (bidi07==1 | bidi07==2 | bidi07==3)
replace glucemia = 0 if (bidi07==4)
label variable glucemia "Medición de glucemia"
label define glucemia 1 "Alguna vez se medió" 0 "Nunca se midió", modify
label values glucemia glucemia 

* Tratamiento de diabetes con fármacos: tratados con fámacos vs (no tratados + no tratados con fármacos)
gen trat_diab=.
replace trat_diab = 1 if (bidi01==1 & bidi03==1 & (bidi04_01==1 | bidi04_03==1))
replace trat_diab = 0 if ((bidi01==1 & bidi03==2) | (bidi01==1 & bidi03==1 & (bidi04_01==2 | bidi04_03==2) ))
*replace trat_diab = 0 if (bidi01==1 & trat_diab==.)
label variable trat_diab "Tratamiento de diabetes con fármacos"
label define trat_diab 1 "Sí" 0 "No", modify
label values trat_diab trat_diab

keep id year provincia region  ponderador ingreso nbi cobertura sexo edad secundario laboral mala_salud presion hipertenso trat_hiper colesterol trat_col glucemia  trat_diab

save ENFR\enfr_2018_clean, replace 

**# Unificación de bases 

use "ENFR\enfr_2005_clean", clear

foreach i in 2009 2013 2018 {
    append using "ENFR\enfr_`i'_clean"
}

* Verificación básica
assert inlist(year, 2005, 2009, 2013, 2018)
tab year, m

duplicates report id 
replace id=111116100362 if id==6100362 & year==2005
replace id = 11111754846682 in 66419
duplicates report id 

label define province 2 "Ciudad Autónoma de Buenos Aires" 6 "Buenos Aires" 10	"Catamarca" 14 "Córdoba" 18 "Corrientes" 22"Chaco" 26 "Chubut" 30 "Entre Ríos" 34 "Formosa" 38 "Jujuy" 42 "La Pampa" 46 "La Rioja" 50 "Mendoza" 54 "Misiones" 58 "Neuquén" 62 "Río Negro" 66 "Salta" 70 "San Juan" 74 "San Luís" 78 "Santa Cruz" 82 "Santa Fe" 86 "Santiago del Estero" 90 "Tucumán" 94 "Tierra del Fuego"

label values provincia province
save ENFR\base_enfr_unificada, replace 

/*
generate redes1=provincia==6 | provincia==22 | provincia==26 | provincia==18 | provincia==34 | provincia==38 | provincia==54 | provincia==58 | provincia==62 | provincia==86 | provincia==90
*/ 
import delimited "C:\Users\NICOLASGA\OneDrive - Inter-American Development Bank Group\General - SCL_SPH_SPH_CAR\Productos de conocimiento\ESW Evaluación REDES\Bases de datos\Datos_BID\enfr_2009_indec_planredes.txt", clear 
gen year=2009 
rename identifi id 
rename plan_redes cobertura_redes
duplicates report 
duplicates tag, gen(dup)
drop if dup==1 
drop dup 

save enfr_2009_redes.dta , replace 



**# Genero nueva variable de redes por provincia 


/*===========================================================
  ASIGNACIÓN DE prov_redes EN BASE UNIFICADA ENFR 2005-2018
  
  Fuente: Anuario REDES 2015 (gráfico cuatrimestres de ejecución 
          a mayo 2015). Inicio estimado = mayo 2015 - cuatrimestres*4 meses.
  
  Criterios alternativos (descomentar según el análisis):
    A) Criterio simple    : inicio <= año ENFR  
    B) Criterio ≥2 años   : inicio <= año ENFR - 2  (recomendado para 
                            DiD, consistente con el estudio 2016)
    
  Codificación de prov_redes:
    0 = provincia sin REDES en esa ola de encuesta
    1 = provincia con REDES en esa ola de encuesta
===========================================================*/

* --- Año de inicio REDES por provincia (código numérico INDEC) ---
* Se toma el inicio más temprano cuando la provincia tiene dos proyectos 
* (Buenos Aires RS VI y RS XII -> 2011 y 2012; se usa 2011).

gen inicio_redes = .

replace inicio_redes = 2010 if inlist(provincia, 90, 26, 38, 86)  // Tucumán, Chubut, Jujuy, Sgo. del Estero
replace inicio_redes = 2011 if inlist(provincia, 34, 54, 58, 62)  // Formosa, Misiones, Neuquén, Río Negro
replace inicio_redes = 2011 if inlist(provincia, 6, 22, 18)        // Buenos Aires, Chaco, Corrientes
replace inicio_redes = 2012 if inlist(provincia, 46, 14, 50)       // La Rioja, Córdoba, Mendoza
replace inicio_redes = 2012 if inlist(provincia, 70, 74)           // San Juan, San Luis
replace inicio_redes = 2013 if inlist(provincia, 10, 30, 66, 78, 2) // Catamarca, Entre Ríos, Salta, Santa Cruz, CABA
replace inicio_redes = 2014 if inlist(provincia, 42, 82)           // La Pampa, Santa Fe
replace inicio_redes = 2015 if provincia == 94                     // Tierra del Fuego

label variable inicio_redes "Año de inicio del Programa REDES en la provincia"

* --- CRITERIO A: Simple (inicio <= año de encuesta) ---
gen prov_redes_a = 0
replace prov_redes_a = 1 if inicio_redes <= year & inicio_redes != .

* --- CRITERIO B: ≥2 años de ejecución al momento de la encuesta ---
* (descomentá y reemplazá si querés usar este criterio)
 gen prov_redes_b = 0
replace prov_redes_b = 1 if inicio_redes <= (year - 2) & inicio_redes != .

label variable prov_redes_a "Provincia con REDES activo en el año de la encuesta"
label define prov_redes 0 "Sin REDES" 1 "Con REDES"
label values prov_redes_a prov_redes
label values prov_redes_b prov_redes

* --- Verificación ---
tab provincia prov_redes_a if year == 2005, m       // esperado: todo 0
tab provincia prov_redes_a if year == 2009, m       // esperado: todo 0
tab provincia prov_redes_a if year == 2013, m       // 11 provincias = 1 (criterio ≥2 años) o 16 (criterio simple)
tab provincia prov_redes_a if year == 2018, m       // 24 provincias = 1 (todas menos TDF si criterio simple)

tab year prov_redes_a , m           
tab year prov_redes_b , m                            // resumen por ola
                 // resumen por ola

save ENFR\base_enfr_unificada, replace 
				 
**# Redes a nivel individual 
/*Se incorporan variables a nivel de individual de pertenencia o no a una localidad que está incluida en el programa redes en el año determinado*/
*Importo todas las encuestas con variables redes y las paso a dta

foreach i in 2005 2013 {
   import excel "C:\Users\NICOLASGA\OneDrive - Inter-American Development Bank Group\General - SCL_SPH_SPH_CAR\Productos de conocimiento\ESW Evaluación REDES\Bases de datos\Datos_BID\Enviadas_INDEC\ENFR_REDES_enviadaXINDEC`i'", clear firstrow 
rename *, lower 
duplicates tag, gen(dup)
drop if dup==1 
drop dup 
save ENFR\enfr_`i'_indec, replace 
} 


*Importo pego las variables de cobertura de redes para cada año. 
use ENFR\base_enfr_unificada, clear 
duplicates report id 
duplicates tag id, gen (dup)
drop if dup==1 
drop dup 


foreach i in 2005 2009 2013 { 
merge 1:1 id using ENFR\enfr_`i'_indec 
drop _merge 
rename cobertura_redes cobertura_redes_`i'
}

save ENFR\enfr_unificada_cobertura, replace 

/*
tab cobertura_redes_2005 prov_redes_a if year==2005,m 
tab cobertura_redes_2009 prov_redes_a if year==2009,m 
tab cobertura_redes_2013 prov_redes_a if year==2013,m 
*/ 

*Genero variable unificada
egen cobertura_redes_t=rowmax(cobertura_redes_2005 cobertura_redes_2009 cobertura_redes_2013) 
label define cobertura_redes_t 1"Redes" 2"No Redes" 
label values cobertura_redes_t cobertura_redes_t 


tab cobertura_redes_t year,m nof col 

tab cobertura_redes_t prov_redes_a if year==2013
tab cobertura_redes_t prov_redes_a if year==2005 
save ENFR\enfr_unificada_cobertura, replace 

**# Pego las variables de plan redes de las bases más actualizadas 

use ENFR\enfr_unificada_cobertura, clear 

destring id, replace 
merge 1:1 id year using ENFR\enfr_2018_redes  
drop _merge 
merge 1:1 id  using ENFR\enfr_2013_redes  
drop _merge 
merge 1:1 id  using ENFR\enfr_2009_redes  


*Armo variable de plan redes 
egen plan_redes=rowmax(plan_redes_13 plan_redes_18)
replace plan_redes=0 if plan_redes==4 
label define plan_redes 0"No redes" 1"R1" 2"R2" 3"R3"
label values plan_redes plan_redes
bys year: tab provincia plan_redes, nof row 

end 



**# Anlaisis de datos descriptivos básicos 


*Genero variable de tiempo en meses en programa redes hasta Noviembre 2018 
*Primero la armo en función de la tabla del documento Evaluar para seguir adelante, en cuatrimestres a mayo 2015 
gen tiempo_redes=.
replace tiempo_redes=15 if provincia==90
replace tiempo_redes=14 if provincia==26 | provincia==86 | provincia==38 
replace tiempo_redes=13 if provincia==34 | provincia==54 | provincia==62 | provincia==58 
replace tiempo_redes=12 if provincia==6| provincia==22
replace tiempo_redes=11 if provincia==18
replace tiempo_redes=9 if provincia==46
replace tiempo_redes=8 if provincia==14 | provincia==50 | provincia==70 | provincia==74 
replace tiempo_redes=6 if provincia==10 | provincia==30 | provincia==66 | provincia == 78 
replace tiempo_redes=5 if provincia== 2 
replace tiempo_redes=4 if provincia== 42 | provincia==82 
replace tiempo_redes=1 if provincia==94 
*Transformo en meses a Nov 2018 
replace tiempo_redes = tiempo_redes*3 + 42 
label var tiempo_redes "Tiempo en meses en redes (nov2018)"

*Armo una variable del tiempo en redes al momento de cada encuesta 
gen tiempo_redes_enc=tiempo_redes 
replace tiempo_redes_enc= tiempo_redes - (2018-year)*12 
label var tiempo_redes_enc "Tiempo al tratamiento"



bys year: tab tiempo_redes_enc plan_redes, row 


**# Varaible de tratamiento
*Variable de tratamiento de redes* 

gen t_redes=0 
replace t_redes= 1 if (cobertura_redes_t ==1 | (plan_redes  >=1 & year==2018))

egen edad_grupo = cut(edad), at(0(10)100)
replace edad_grupo=60 if edad_grupo>60 

save base_aux_enfr, replace 




**# Replica de resultados de Ferrante 2015 

generate redes2013=1 if cobertura_redes_t==1 & redes1==1
replace redes2013=0 if redes2013==.
egen gredad=cut(edad), at(18, 25, 40, 65, 100)
generate provred=provincia==6  |  provincia==18  |  provincia==22  |  provincia==26  |  provincia==34  |  provincia==38  |  provincia==54 |  provincia== 58  |  provincia==62  |  provincia==86  |  provincia==90
generate provredes=2 if redes2013==1
replace provredes=1 if provred==1 & redes2013==0
recode provredes .=0


gen redes_d=1 if cobertura_redes_t==1 & redes1==1 & year<2018 
replace redes_d=1 if  plan_redes>0 & year==2018 
replace redes_d=0 if redes_d==. 


egen concentracion_redes=mean(t_redes), by(year provincia)
label var concentracion_redes "Agregación por año y provicnia de t_redes" 

/*
logit presion i.redes_d##i.year  i.provincia [pw=ponderador] if edad>=40 & cobertura==0 & year!=2018 , or 
margins year, dydx(redes_d)
marginsplot 
*/ 


**# Mejora de resultados Ferrante 2015 usando Callaway & Sant'Anna (2021) 

*Variable de tiempo auxiliar
gen time=. 
replace time=1 if year==2005
replace time=2 if year==2009
replace time=3 if year==2013
replace time=4 if year==2018

*Variable de tratamiento auxiliar 
gen treatment = 0 
replace treatment=1 if cobertura_redes_t==1 & year>inicio_redes 
replace treatment=1 if plan_redes>=1 & year>inicio_redes & year==2018 

tab year inicio_redes if treatment==1 

*Gvar año 
gen gvar_y=0 
replace gvar_y=inicio_redes if t_redes==1 
replace gvar_y =2013 if gvar_y>2013

*Incluye controles sucios 
gen t_gvar=0 
replace t_gvar=3 if inlist(inicio_redes, 2010, 2011, 2012) & t_redes==1 
replace t_gvar=4 if inlist(inicio_redes, 2013, 2014,2015) & t_redes==1 

/*
*GVAR alternativa 
gen gvar_alt=0 
replace gvar_alt =3 if inlist(inicio_redes, 2010, 2011, 2012) & redes_d==1 
replace gvar_alt=4 if inlist(inicio_redes, 2013, 2014,2015) & redes_d==1 


*Solo controles limpios 
gen t_gvar_clean=0 
replace t_gvar_clean=3 if inlist(inicio_redes, 2010, 2011, 2012) & t_redes==1 
replace t_gvar_clean=4 if inlist(inicio_redes, 2013, 2014,2015) & t_redes==1 
replace t_gvar_clean=. if t_redes==0 & year>=inicio_redes

*gvar prvoncial 
gen gvar_prov = 0
replace gvar_prov = 3 if inlist(inicio_redes, 2010, 2011, 2012)
replace gvar_prov = 4 if inlist(inicio_redes, 2013, 2014, 2015)
*/ 


**# Pruebas modelos CSDID 

preserve 
keep if cobertura==0 & edad>=40 

csdid presion if t_gvar>0 & cobertura==0 & edad>40, time(time) gvar(t_gvar) notyet cluster(provincia) wboot rseed(123) /*Solo incluye controles limpios*/ 
estat all 


csdid presion if cobertura==0 & edad>40 , time(time) gvar(t_gvar) notyet wboot rseed(123)
estat event /* Incluye todos los controles*/
csdid_plot 


*Incluyo covariables de composición 

csdid presion i.sexo  i.edad_grupo c.edad if cobertura==0 & edad>=40  [iw=ponderador], time(time) gvar(t_gvar) notyet method(dripw) cluster(provincia) wboot rseed(123)
estat event
csdid_plot

*Incluyo variables socioeconómicas (potencial cambio ante shocks)
csdid presion i.sexo##i.edad_grupo i.secundario i.ingreso##i.laboral if cobertura==0 & edad>40   [w=ponderador], time(time) gvar(t_gvar) notyet method(dripw) cluster(provincia) wboot rseed(123)
estat event
csdid_plot

*Variable de concentración de redes 
csdid presion i.sexo##i.edad_grupo c.concentracion_redes##i.ingreso  if cobertura==0 & edad>40  [w=ponderador], time(time) gvar(t_gvar) notyet method(dripw) cluster(provincia) wboot rseed(123)
estat event
csdid_plot

restore 
end 

local n=1 
foreach y of varlist presion trat_hiper glucemia trat_diab { 

if `n' == 1 {
    local i "Medición de presión"
}
else if `n' == 2 {
    local i "Tratamiento de hipertensión"
}
else if `n' == 3 {
    local i "Medición de glucemia"
}
else if `n' == 4 {
    local i "Tratamiento de diabetes"
}


qui csdid `y'  if cobertura==0 & edad>40 , time(time) gvar(t_gvar) notyet wboot rseed(123) agg(event)
est store `y'_2
csdid_plot, name(`y'_2, replace ) title (`i', size(small))  xtit("") subtit("(A)") 

qui csdid `y' i.sexo  i.edad_grupo c.edad if cobertura==0 & edad>=40  [iw=ponderador], time(time) gvar(t_gvar) notyet method(dripw) cluster(provincia) wboot rseed(123) agg(event)
est store `y'_3
csdid_plot, name(`y'_3, replace) title (`i', size(small)) xtit("")

qui csdid `y' i.sexo##i.edad_grupo i.secundario i.ingreso##i.laboral if cobertura==0 & edad>40   [w=ponderador], time(time) gvar(t_gvar) notyet method(dripw) cluster(provincia) wboot rseed(123) agg(event)
est store `y'_4
csdid_plot, name(`y'_4, replace)  xtit(, size(small)) subtit("(B)") 

qui csdid `y' i.sexo##i.edad_grupo c.concentracion_redes##i.ingreso  if cobertura==0 & edad>40  [w=ponderador], time(time) gvar(t_gvar) notyet method(dripw) cluster(provincia) wboot rseed(123) agg(event)
est store `y'_5
csdid_plot, name(`y'_5, replace) title (`i', size(small)) xtit("")
local n=`n'+1
} 

est tab  *_2 *_3 *_4 , star(0.1 0.05 0.01)

*graph combine presion_2 presion_3 presion_4 trat_hiper_2 trat_hiper_3 trat_hiper_4 glucemia_2 glucemia_3 glucemia_4 trat_diab_2 trat_diab_3 trat_diab_4, col(3) ycommon

grc1leg2 presion_2  trat_hiper_2  glucemia_2 trat_diab_2 presion_4 trat_hiper_4   glucemia_4  trat_diab_4,  r(2) ycommon 


**# DiD 2x2 separados 

table (redes_d) (year) [aw=ponderador], stat(mean presion) 
table (redes_d) (year) [aw=ponderador], stat(mean trat_hiper) 
table (redes_d) (year) [aw=ponderador], stat(mean glucemia) 
table (redes_d) (year) [aw=ponderador], stat(mean trat_diab) 

*Variable de controles 
gen t_control=redes_d 
replace t_control=2 if redes_d==0 & year<=inicio_redes 


gen ipw=.

foreach y in 2005 2009 2013 2018 { 
logit redes_d  i.ingreso i.sexo c.edad i.secundario i.laboral [pw=ponderador] if year==`y',r 
predict p_`y' if year==`y' ,pr 
gen ipw_`y' = .
replace ipw_`y' = 1 / p_`y'        if redes_d == 1   // tratados
replace ipw_`y' = 1 / (1 - p_`y' )  if redes_d== 0   // controles

replace ipw=ipw_`y' if year==`y'
} 

egen sum_ipw=sum(ipw), by(redes_d) 
gen ipw_norm = ipw/sum_ipw 

gen tiempo_redes_a=tiempo_redes_enc+111
 
reg presion i.year##i.redes_d [aw=ipw_norm] if year==2005 | year==2009, vce(cluster provincia)
reg presion i.year##i.redes_d [aw=ipw_norm] if year==2009 | year==2013, vce(cluster provincia)
reg presion i.year##i.redes_d i.provincia [aw=ipw_norm] if year==2018 | year==2013, vce(cluster provincia)

 
reg trat_hiper i.year##i.redes_d [aw=ipw_norm] if year==2005 | year==2009, vce(cluster provincia)
reg trat_hiper i.year##i.redes_d [aw=ipw_norm] if year==2009 | year==2013, vce(cluster provincia)
reg trat_hiper i.year##i.redes_d i.provincia [aw=ipw_norm] if year==2018 | year==2013, vce(cluster provincia)

 
reg glucemia i.year##i.redes_d [aw=ipw_norm] if year==2005 | year==2009, vce(cluster provincia)
reg glucemia i.year##i.redes_d [aw=ipw_norm] if year==2009 | year==2013, vce(cluster provincia)
reg glucemia i.year##i.redes_d i.provincia [aw=ipw_norm] if year==2018 | year==2013, vce(cluster provincia)


reg trat_diab i.year##i.redes_d [aw=ipw_norm] if year==2005 | year==2009, vce(cluster provincia)
reg trat_diab i.year##i.redes_d [aw=ipw_norm] if year==2009 | year==2013, vce(cluster provincia)
reg trat_diab i.year##i.redes_d i.provincia [aw=ipw_norm] if year==2018 | year==2013, vce(cluster provincia)

 
 gen intensi_t=tiempo_redes_a
 replace intensi_t=0 if year<=inicio_redes

 
 reg trat_hiper i.year##c.intensi_t [aw=ipw_norm] if year==2018 | year==2013, vce(cluster provincia)

 


**# Temprano vs Tardío 

/*

preserve
keep if cobertura == 0 & edad >= 40

*--- Subgrupo TEMPRANO: 2010-2011 (2-3 años de exposición en 2013)
gen gvar_temprano = 0
replace gvar_temprano = 3 if inlist(inicio_redes, 2010, 2011)
replace gvar_temprano = 4 if inlist(inicio_redes, 2014, 2015)

csdid presion if gvar_temprano > 0, ///
    time(time) gvar(gvar_temprano) notyet ///
    wboot rseed(123) cluster(provincia)
estimates store sub_temprano
estat simple

*--- Subgrupo TARDÍO: 2012-2013 (0-1 años de exposición en 2013)
gen gvar_tardio = 0
replace gvar_tardio = 3 if inlist(inicio_redes, 2012, 2013)
replace gvar_tardio = 4 if inlist(inicio_redes, 2014, 2015)

csdid presion if gvar_tardio > 0, ///
    time(time) gvar(gvar_tardio) notyet ///
    wboot rseed(123) cluster(provincia)
estimates store sub_tardio
estat simple

*--- Test de diferencia (submuestras independientes)
estimates restore sub_temprano
scalar b_t = e(b)[1,1]
scalar v_t = e(V)[1,1]

estimates restore sub_tardio
scalar b_l = e(b)[1,1]
scalar v_l = e(V)[1,1]

scalar diff   = b_t - b_l
scalar se_d   = sqrt(v_t + v_l)
scalar z_d    = diff / se_d
scalar p_d    = 2*(1 - normal(abs(z_d)))

display "Temprano - Tardío: diff=" %6.4f diff ///
        "  SE=" %6.4f se_d "  p=" %6.4f p_d

restore

*/ 









