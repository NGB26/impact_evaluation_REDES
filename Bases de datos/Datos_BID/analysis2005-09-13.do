*****IMPORTA BASES USUARIO 2005-2009-2013*****


insheet using "C:\Users\Owner\Desktop\ENFR 05-09-13\ENFR2013\Base de trabajo - Datos.txt", delimiter("|")
save "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\trabajoENFR2013.dta"
clear
insheet using "C:\Users\Owner\Desktop\ENFR 05-09-13\Base de TrabajoENFR - Total País-2005\Base de Trabajo Total País.txt", delimiter(";")
save "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\trabajoENFR2005.dta"
clear
insheet using "C:\Users\Owner\Desktop\ENFR 05-09-13\ENFR2009_trabajo\ENFR-2009 Base de trabajo.txt", delimiter("|")
save "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\trabajoENFR2009.dta"
clear

****ARMA BASE 2005***

use "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\trabajoENFR2005.dta", clear

/********************************************
               DATOS GENERALES
********************************************/
* AÑO DE LA ENCUESTA
gen year = 2005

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
replace hipertenso = 0 if (ciha03==1 & ciha03==3)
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


save "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\cortaENFR2005.dta"
clear


***ARMA 2009***

use "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\trabajoENFR2009.dta", clear

/********************************************
               DATOS GENERALES
********************************************/
* AÑO DE LA ENCUESTA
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
replace hipertenso = 0 if (biha03==1 & biha03==3)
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

save "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\cortaENFR2009.dta"
clear

***ARMA 2013***

use "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\trabajoENFR2013.dta", clear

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
replace hipertenso = 0 if (biha03==1 & biha03==3)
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

save "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\cortaENFR2013.dta"
clear

/****GENERA BASE UNIFICADA 2005, 2009 y 2013*****/

use "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\cortaENFR2005.dta", clear

append using "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\cortaENFR2009.dta"

append using "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\cortaENFR2013.dta"
sort id
replace id=111116100362 if id==6100362 & year==2005
replace id = 11111754846682 in 66419

label define province 2 "Ciudad Autónoma de Buenos Aires" 6 "Buenos Aires" 10	"Catamarca" 14 "Córdoba" 18 "Corrientes" 22"Chaco" 26 "Chubut" 30 "Entre Ríos" 34 "Formosa" 38 "Jujuy" 42 "La Pampa" 46 "La Rioja" 50 "Mendoza" 54 "Misiones" 58 "Neuquén" 62 "Río Negro" 66 "Salta" 70 "San Juan" 74 "San Luís" 78 "Santa Cruz" 82 "Santa Fe" 86 "Santiago del Estero" 90 "Tucumán" 94 "Tierra del Fuego"

label values provincia province

generate redes1=provincia==6 | provincia==22 | provincia==26 | provincia==18 | provincia==34 | provincia==38 | provincia==54 | provincia==58 | provincia==62 | provincia==86 | provincia==90

save "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\cortaENFRtotal.dta"
clear

/* DEPARTAMENTOS CON REDES*/

import excel "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\ENFR_REDES_enviadaxINDEC2005.xls", sheet("2005") firstrow clear
generate year=2005
rename ID id
save "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\redes2005.dta"
clear
import excel "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\ENFR_REDES_enviadaxINDEC2009.xls", sheet("2009") firstrow clear
rename ID id
generate year=2009
save "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\redes2009.dta"
clear
import excel "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\ENFR_REDES_enviadaxINDEC2013.xls", sheet("2013") firstrow clear
rename ID_VIEJO id
generate year=2013
save "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\redes2013.dta"
clear

use "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\redes2005.dta" 
append using "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\redes2009.dta"
append using "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\redes2013.dta"
sort id
replace id=111116100362 if id==6100362 & year==2005
replace id = 11111754846682 in 66419
save "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\redes050913.dta"

clear

/********************************************
                  MERGE FINAL
********************************************/


use "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\cortaENFRtotal.dta", clear
merge 1:1 id using "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\redes050913.dta"

/**REDES de 11 provincias y sus departamentos activos a fines de 2013***/

generate redes2013=1 if COBERTURA_REDES==1 & redes1==1
replace redes2013=0 if redes2013==.
egen gredad=cut(edad), at(18, 25, 40, 65, 100)
generate provred=provincia==6  |  provincia==18  |  provincia==22  |  provincia==26  |  provincia==34  |  provincia==38  |  provincia==54 |  provincia== 58  |  provincia==62  |  provincia==86  |  provincia==90
generate provredes=2 if redes2013==1
replace provredes=1 if provred==1 & redes2013==0
recode provredes .=0

save "C:\Users\Owner\Desktop\ENFR 05-09-13\NEW_ANALYSIS_STATA\BASEFINAL_REDES.dta"

/*********ANALISIS DESCRIPTIVO**************/
/*******************************************/


svyset etapa1 [pweight=ponderador], vce(linearized) singleunit(missing)


/*Control TA*/

svy linearized, subpop(if edad>=40 & cobertura==0 & year==2005) : tabulate redes2013 presion, row ci
svy linearized, subpop(if edad>=40 & cobertura==0 & year==2009) : tabulate redes2013 presion, row ci
svy linearized, subpop(if edad>=40 & cobertura==0 & year==2013) : tabulate redes2013 presion, row ci

xi: logistic presion i.redes2013*i.year [pweight=ponderador] if edad>=40 & cobertura==0, cl(etapa1)
lincom _Iyear_2009+ _IredXyea_1_2009, or
lincom _Iyear_2013+ _IredXyea_1_2013,or

/*Tratamiento AntiHTA*/

svy linearized, subpop(if edad>=40 & cobertura==0 & year==2005) : tabulate redes2013 trat_hiper, row ci
svy linearized, subpop(if edad>=40 & cobertura==0 & year==2009) : tabulate redes2013 trat_hiper, row ci
svy linearized, subpop(if edad>=40 & cobertura==0 & year==2013) : tabulate redes2013 trat_hiper, row ci

xi: logistic trat_hiper i.redes2013*i.year [pweight=ponderador] if edad>=40 & cobertura==0, cl(etapa1)
lincom _Iyear_2009+ _IredXyea_1_2009, or
lincom _Iyear_2013+ _IredXyea_1_2013,or

/*medición colesterol*/

/*Tratamiento colesterol*/

/*medicion glucemia*/

/*Tratamiento diabetes*/

/*ACCESO*/

/***PROPENSITY***/

generate provred=provincia==6  |  provincia==18  |  provincia==22  |  provincia==26  |  provincia==34  |  provincia==38  |  provincia==54  |  provincia==58  |  provincia==62  |  provincia==86  |  provincia==90

/***svy: tab gredad sexo if year==2005, count  cellwidth(11) format(%10,0g)***/

svy: tab cobertura year if edad>=40,  obs count col cellwidth(11) format(%10,0g)

svy: tab redes2013 year if edad>=40 & cobertura==0,  obs count col cellwidth(11) format(%10,0g)

svy: tab redes2013 year if gredad==40 & cobertura==0,  obs count col cellwidth(11) format(%10,0g)

svy: tab pob_urb redes2013 if year==2009 & edad>=40 & cobertura==0, col

svy: tab provincia redes2013 if edad>=40 & cobertura==0, count obs cellwidth(11) format(%10,0g)

generate ingreso1=ingreso==1

generate trabajo2=laboral==2

bys etapa1: egen pop=total(ponderador)

pscore redes2013  region ponderador pop sexo edad gredad trabajo2 ingreso1  mala_salud if edad>=40 & cobertura==0, pscore(pscore) blockid(block) logit detail level (0.001)

qui dr presion redes2013 region ponderador pop sexo edad gredad trabajo2 ingreso1  mala_salud if edad>=40 & cobertura==0, genvars

egen sumofweights=total(iptwt)

gen norm_weights=iptwt/sumofweights

gen newweight= norm_weights*ponderador

xi: logistic presion i.redes2013*i.year  [pweight=newweight], cluster (etapa1)

lincom _Iyear_2013+ _IredXyea_1_2013, or

 drop iptwt ptreat mu1 mu1 mu0 mudiff
 
 qui dr  trat_hiper redes2013 region ponderador pop sexo edad gredad trabajo2 ingreso1  mala_salud if edad>=40 & cobertura==0, genvars
 
 egen sumofweights=total(iptwt)
 
 gen norm_weights=iptwt/sumofweights

gen newweight= norm_weights*ponderador

xi: logistic trat_hiper i.redes2013*i.year  [pweight=newweight], cluster (etapa1)





















