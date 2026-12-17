/*==============================================================================
 03_localidades_intensidad_tiempo.do
 Objetivo : A la ENFR unificada con plan_redes (02_cobertura_plan_redes.do) le
            agrega:
              (1) fecha de ingreso a REDES por provincia y etapa
              (2) tabla de localidades REDES: etapa y fecha de ingreso
              (3) localidades candidatas de cada observacion 2013 y 2018
                  (provincia + etapa plan_redes -> localidades de la muestra)
              (4) intensidad del tratamiento: efectores REDES incorporados,
                  por provincia y por localidad
              (5) tiempo en REDES de cada observacion
 Inputs   : ENFR/enfr_unificada_redes.dta                       (02_...do)
            $xl/Cuadro_resumen_etapas_de_REDES.xlsx   hoja "Resumen"
            $xl/localidades_Redes_ENFR_corregido.xlsx hojas "ENFR2013",
                 "ENFR2018" y "Localidades_REDES" (esta solo como control)
            $xl/Consolidado_Efectores_Dpto_-_Localidad.xlsx
                 hoja "Consolidado efectores"
 Outputs  : ENFR/enfr_unificada_redes_loc.dta             (base final)
            ENFR/enfr_obs_localidades_candidatas.dta      (obs x candidata)
            ENFR/tabla_etapas_provincia.xlsx
            ENFR/tabla_localidades_redes.xlsx
            ENFR/tabla_localidades_enfr.xlsx
 Autor    : Nicolas Garcia Balus
 Fecha    : 2026-12-17

 Decisiones (detalle y alternativas en docs/DECISIONES.md, 2026-12-17):
  - Fecha de ingreso de la etapa 1 = "Ingreso a REDES 1 (segun informe)";
    etapa 2 = "Ingreso a REDES 2 (firma de CG)"; etapa 3 = "REDES 3 Firma de
    Compromiso de Gestion". Es una fecha por provincia y etapa, no por
    localidad. Unica excepcion: Buenos Aires etapa 1 tiene dos fechas (RS VI y
    RS XII - La Matanza) y se asigna por partido.
  - Si una provincia no tiene fecha para una etapa (Formosa etapa 3, Tierra del
    Fuego etapa 1) la fecha queda en missing: no se imputa.
  - Intensidad = cantidad de efectores REDES ya incorporados a la fecha de la
    encuesta (los de las etapas cuya fecha de ingreso es <= fecha de campo).
  - Tiempo en REDES = (fecha de campo - fecha de ingreso de la etapa) en meses;
    negativo = todavia no ingreso.
  - Una observacion puede tener varias localidades candidatas: se informan la
    cantidad y estadisticos de la intensidad entre candidatas.
==============================================================================*/

clear all
set more off

* Raiz del proyecto (unico lugar donde se define la ruta)
global root "C:/Users/NICOLASGA/OneDrive - Inter-American Development Bank Group/General - SCL_SPH_SPH_CAR/Productos de conocimiento/ESW Evaluación REDES/Bases de datos"
cd "$root"

* Carpeta con los tres Excel de etapas de REDES (copiarlos ahi)
global xl "$root/Datos_BID/Etapas_REDES"

* Fecha de referencia de cada ola: punto medio del campo (docs/DATOS.md)
*   2009 oct-dic | 2013 oct-dic | 2018 24-sep a 26-nov | 2005 sin confirmar
* 2005 solo se usa como cota superior para contar efectores (todas las fechas
* de ingreso son posteriores); los meses en REDES no se calculan en 2005.
global fenc2005 = mdy(12, 31, 2005)
global fenc2009 = mdy(11, 15, 2009)
global fenc2013 = mdy(11, 15, 2013)
global fenc2018 = mdy(10, 25, 2018)

tempfile provcod fechas ef efk locx locfinal base cand provyear s2013 s2018


*==============================================================================
**# 0. Codigos de provincia (INDEC) segun los nombres de cada archivo
*==============================================================================
* Los nombres se comparan sin tildes, en minuscula y sin signos.
clear
input str40 pn provincia
"buenos aires" 6
"caba" 2
"ciudad autonoma de buenos aires" 2
"catamarca" 10
"chaco" 22
"chubut" 26
"cordoba" 14
"corrientes" 18
"entre rios" 30
"formosa" 34
"jujuy" 38
"la pampa" 42
"la rioja" 46
"mendoza" 50
"misiones" 54
"neuquen" 58
"rio negro" 62
"salta" 66
"san juan" 70
"san luis" 74
"santa cruz" 78
"santa fe" 82
"santiago del estero" 86
"sgo del estero" 86
"tucuman" 90
"tierra del fuego" 94
"t del fuego" 94
end
save `provcod'


*==============================================================================
**# 1. Fechas de ingreso por provincia y etapa (Cuadro resumen etapas de REDES)
*==============================================================================
import excel "$xl/Cuadro_resumen_etapas_de_REDES.xlsx", sheet("Resumen") cellrange(A2:AD40) clear
keep A V AB AD
rename (A V AB AD) (pn fecha1 fecha2 fecha3)
drop if missing(pn)

replace pn = ustrlower(ustrnormalize(pn, "nfd"))
replace pn = ustrregexra(pn, "\p{M}", "")
replace pn = ustrregexra(pn, "[^a-z0-9 ]", " ")
replace pn = strtrim(stritrim(pn))
drop if pn == "redes"                       // fila de totales

foreach v of varlist fecha1 fecha2 fecha3 {
    confirm numeric variable `v'
    replace `v' = dofc(`v') if `v' > 1e6 & !missing(`v')
    assert inrange(`v', td(01jan2009), td(31dec2020)) | missing(`v')
}

* Buenos Aires tiene dos filas en la etapa 1: RS VI (2011) y RS XII, La Matanza (2012).
* fecha1 = la mas temprana; fecha1b = la mas tardia (igual a fecha1 en el resto).
gen fecha1b = fecha1
collapse (min) fecha1 fecha2 fecha3 (max) fecha1b, by(pn)

merge m:1 pn using `provcod', keep(match) assert(match using) nogen
drop pn
isid provincia
assert _N == 24

egen fecha_prov = rowmin(fecha1 fecha2 fecha3)   // primer ingreso de la provincia
format fecha1 fecha1b fecha2 fecha3 fecha_prov %td
label variable fecha1     "Ingreso a REDES 1 (segun informe)"
label variable fecha1b    "Ingreso a REDES 1, segunda fecha (solo Buenos Aires: RS XII)"
label variable fecha2     "Ingreso a REDES 2 (firma de CG)"
label variable fecha3     "REDES 3: firma de Compromiso de Gestion"
label variable fecha_prov "Primer ingreso de la provincia a REDES (cualquier etapa)"
save `fechas'

* Tabla para revisar
foreach v of varlist fecha1 fecha1b fecha2 fecha3 fecha_prov {
    gen str10 `v'_txt = string(`v', "%tdCCYY-NN-DD")
}
order provincia fecha1_txt fecha1b_txt fecha2_txt fecha3_txt fecha_prov_txt
export excel provincia fecha1_txt fecha1b_txt fecha2_txt fecha3_txt fecha_prov_txt ///
    using "ENFR/tabla_etapas_provincia.xlsx", firstrow(variables) replace


*==============================================================================
**# 2. Efectores REDES (uno por fila) con su etapa y fecha de ingreso
*==============================================================================
import excel "$xl/Consolidado_Efectores_Dpto_-_Localidad.xlsx", sheet("Consolidado efectores") ///
    cellrange(A2:G4000) allstring clear
keep A D E F G
rename (A D E F G) (pn nombre etapa_s ln dn)
drop if missing(pn)
gen loc_orig  = ln
gen dpto_orig = dn

foreach v of varlist pn ln dn {
    replace `v' = ustrlower(ustrnormalize(`v', "nfd"))
    replace `v' = ustrregexra(`v', "\p{M}", "")
    replace `v' = ustrregexra(`v', "[^a-z0-9 ]", " ")
    replace `v' = strtrim(stritrim(`v'))
}

replace etapa_s = ustrlower(strtrim(etapa_s))
gen byte etapa = cond(etapa_s == "redes i", 1, cond(etapa_s == "redes ii", 2, cond(etapa_s == "redes iii", 3, .)))
assert !missing(etapa)

merge m:1 pn using `provcod', keep(match) assert(match using) nogen
merge m:1 provincia using `fechas', keep(master match) nogen

* Fecha de ingreso del efector = fecha de su etapa en su provincia.
* Buenos Aires etapa 1: La Matanza (RS XII) tiene la fecha tardia.
gen long eid = _n
gen fecha_ing = cond(etapa == 1, fecha1, cond(etapa == 2, fecha2, fecha3))
replace fecha_ing = fecha1b if etapa == 1 & provincia == 6 & dn == "la matanza"
format fecha_ing %td
display as text _n "Efectores leidos: " _N
save `ef'

* Intensidad por provincia y ola: efectores ya incorporados a la fecha de campo.
* Los que no tienen fecha (Formosa etapa 3, Tierra del Fuego etapa 1) cuentan
* en el total pero nunca como incorporados.
foreach y in 2005 2009 2013 2018 {
    gen byte inc`y' = (fecha_ing <= ${fenc`y'})
}
collapse (count) efec_prov_total = eid (sum) inc2005 inc2009 inc2013 inc2018, by(provincia)
reshape long inc, i(provincia efec_prov_total) j(year)
rename inc efec_prov_t
recast int year
gen double int_prov = efec_prov_t / efec_prov_total
label variable efec_prov_total "Efectores REDES de la provincia (etapas 1 a 3)"
label variable efec_prov_t     "Efectores REDES ya incorporados a la fecha de campo (provincia)"
label variable int_prov        "Intensidad provincial: efec_prov_t / efec_prov_total"
save `provyear'


*==============================================================================
**# 3. Tabla de localidades REDES: etapa y fecha de ingreso
*==============================================================================
* Una fila por provincia-departamento-localidad del listado de efectores.
* etapa_ini = primera etapa en que la localidad tiene efectores.
use `ef', clear
bysort provincia dn ln: egen etapa_ini = min(etapa)
gen fe_ini = fecha_ing if etapa == etapa_ini
gen byte e1 = (etapa == 1)
gen byte e2 = (etapa == 2)
gen byte e3 = (etapa == 3)
collapse (count) efec_total = eid (sum) efec_r1 = e1 efec_r2 = e2 efec_r3 = e3 ///
    (min) etapa_ini fe_ini (firstnm) loc_orig dpto_orig, by(provincia dn ln)
gen str10 fecha_ingreso_ini = string(fe_ini, "%tdCCYY-NN-DD")
replace fecha_ingreso_ini = "" if missing(fe_ini)
label define etapa_l 1 "Redes I" 2 "Redes II" 3 "Redes III"
label values etapa_ini etapa_l
display as text _n "Localidades con efectores REDES: " _N
tab provincia etapa_ini
export excel provincia dpto_orig loc_orig etapa_ini fecha_ingreso_ini efec_total efec_r1 efec_r2 efec_r3 ///
    using "ENFR/tabla_localidades_redes.xlsx", firstrow(variables) replace

* Control: el listado Localidades_REDES debe coincidir con las etapas de los efectores
collapse (sum) efec_r1 efec_r2 efec_r3, by(provincia ln)
tempfile tabloc
save `tabloc'

import excel "$xl/localidades_Redes_ENFR_corregido.xlsx", sheet("Localidades_REDES") ///
    cellrange(A2:C1401) allstring clear
rename (A B C) (pn ln clas)
foreach v of varlist pn ln clas {
    replace `v' = ustrlower(ustrnormalize(`v', "nfd"))
    replace `v' = ustrregexra(`v', "\p{M}", "")
    replace `v' = ustrregexra(`v', "[^a-z0-9 ]", " ")
    replace `v' = strtrim(stritrim(`v'))
}
gen toks = " " + subinstr(clas, "redes ", "", 1) + " "
gen byte h1 = strpos(toks, " i ")   > 0
gen byte h2 = strpos(toks, " ii ")  > 0
gen byte h3 = strpos(toks, " iii ") > 0
merge m:1 pn using `provcod', keep(match) assert(match using) nogen
collapse (max) h1 h2 h3, by(provincia ln)
merge 1:1 provincia ln using `tabloc', gen(m_loc)
display as text _n "Control Localidades_REDES vs efectores (1 = solo listado de efectores, 2 = solo Localidades_REDES):"
tab provincia m_loc
count if m_loc == 3 & ((efec_r1 > 0) != h1 | (efec_r2 > 0) != h2 | (efec_r3 > 0) != h3)
display as text "Localidades con etapas distintas entre ambos listados: " r(N)


*==============================================================================
**# 4. Localidades de la muestra ENFR 2013 y 2018: etapa, fecha e intensidad
*==============================================================================
foreach y in 2013 2018 {
    import excel "$xl/localidades_Redes_ENFR_corregido.xlsx", sheet("ENFR`y'") cellrange(A2) allstring clear
    rename (A B C) (pn xn clas)
    gen int year = `y'
    save `s`y''
}
use `s2013', clear
append using `s2018'
drop if missing(pn)

gen loc_orig = xn
foreach v of varlist pn xn clas {
    replace `v' = ustrlower(ustrnormalize(`v', "nfd"))
    replace `v' = ustrregexra(`v', "\p{M}", "")
    replace `v' = ustrregexra(`v', "[^a-z0-9 ]", " ")
    replace `v' = strtrim(stritrim(`v'))
}

* plan_redes de la localidad: 0 = no redes, 1 = R1, 2 = R2, 3 = R3
gen byte plan_redes = cond(clas == "no redes", 0, cond(clas == "redes i", 1, ///
    cond(clas == "redes ii", 2, cond(clas == "redes iii", 3, .))))
assert !missing(plan_redes)

merge m:1 pn using `provcod', keep(match) assert(match using) nogen
merge m:1 provincia using `fechas', keep(master match) nogen

* Fecha de ingreso de la localidad = fecha de su etapa en su provincia
gen fecha_ing_loc = cond(plan_redes == 1, fecha1, cond(plan_redes == 2, fecha2, ///
    cond(plan_redes == 3, fecha3, .)))
replace fecha_ing_loc = fecha1b if provincia == 6 & plan_redes == 1 & xn == "la matanza"
format fecha_ing_loc %td

* Llave con el listado de efectores: nombre de localidad o de departamento.
* CABA es una sola localidad: se le asignan todos sus efectores.
gen key = xn
replace key = "caba" if provincia == 2
sort year provincia plan_redes xn
gen int loc_id = _n
duplicates report year provincia xn
keep year provincia plan_redes loc_id loc_orig xn key fecha_ing_loc
save `locx'

* Efectores con una fila por (efector, nombre de localidad) y (efector, nombre de departamento)
use `ef', clear
keep eid provincia etapa fecha_ing ln dn
expand 2
bysort eid: gen byte k = _n
gen key = cond(k == 1, ln, dn)
replace key = "caba" if provincia == 2
duplicates drop eid key, force
keep eid provincia etapa fecha_ing key
save `efk'

use `locx', clear
joinby provincia key using `efk', unmatched(master)
drop _merge
gen fenc = cond(year == 2013, $fenc2013, $fenc2018)
gen byte inc = (fecha_ing <= fenc) if !missing(eid)
gen byte e1 = (etapa == 1) if !missing(eid)
gen byte e2 = (etapa == 2) if !missing(eid)
gen byte e3 = (etapa == 3) if !missing(eid)
collapse (count) efec_loc = eid (sum) efec_loc_t = inc efec_r1 = e1 efec_r2 = e2 efec_r3 = e3, by(loc_id)
merge 1:1 loc_id using `locx', nogen
foreach v of varlist efec_loc_t efec_r1 efec_r2 efec_r3 {
    replace `v' = 0 if missing(`v')         // localidades sin efectores
}
rename loc_orig localidad
drop xn key
label variable efec_loc   "Efectores REDES de la localidad (etapas 1 a 3)"
label variable efec_loc_t "Efectores REDES de la localidad ya incorporados a la fecha de campo"
gen byte loc_con_efectores = (efec_loc > 0)
display as text _n "Localidades de la muestra sin efectores en el listado (revisar nombres):"
tab year plan_redes if loc_con_efectores == 0
list year provincia localidad plan_redes if loc_con_efectores == 0 & plan_redes > 0, sepby(year) noobs
save `locfinal'

gen str10 fecha_ing_loc_txt = string(fecha_ing_loc, "%tdCCYY-NN-DD")
export excel year provincia localidad plan_redes fecha_ing_loc_txt efec_loc efec_loc_t efec_r1 efec_r2 efec_r3 ///
    using "ENFR/tabla_localidades_enfr.xlsx", firstrow(variables) replace


*==============================================================================
**# 5. Localidades candidatas de cada observacion (2013 y 2018)
*==============================================================================
* Cada observacion tiene provincia y plan_redes. Sus localidades candidatas son
* las de la muestra de esa ola, en esa provincia y con esa etapa.
use "ENFR/enfr_unificada_redes", clear
gen long obs_n = _n
save `base'

keep if inlist(year, 2013, 2018)
keep obs_n year provincia plan_redes
joinby year provincia plan_redes using `locfinal', unmatched(master)
drop _merge
save "ENFR/enfr_obs_localidades_candidatas", replace

gen byte cand = !missing(loc_id)
collapse (sum) n_loc_cand = cand ///
    (mean) efec_loc_t_mean = efec_loc_t efec_loc_mean = efec_loc ///
    (min) efec_loc_t_min = efec_loc_t fecha_cand_min = fecha_ing_loc loc_id_u = loc_id ///
    (max) efec_loc_t_max = efec_loc_t fecha_cand_max = fecha_ing_loc ///
    (firstnm) loc_nombre_u = localidad, by(obs_n)
replace loc_id_u     = . if n_loc_cand != 1
replace loc_nombre_u = "" if n_loc_cand != 1
rename (loc_id_u loc_nombre_u) (loc_id loc_nombre)
gen byte loc_unica = (n_loc_cand == 1)
save `cand'

use `base', clear
merge 1:1 obs_n using `cand', nogen

label variable n_loc_cand        "Cantidad de localidades candidatas (2013 y 2018)"
label variable loc_unica         "Una sola localidad candidata"
label variable loc_id            "ID de la localidad (solo si es unica)"
label variable loc_nombre        "Localidad (solo si es unica)"
label variable efec_loc_t_mean   "Efectores incorporados en la localidad: media entre candidatas"
label variable efec_loc_t_min    "Efectores incorporados en la localidad: minimo entre candidatas"
label variable efec_loc_t_max    "Efectores incorporados en la localidad: maximo entre candidatas"
label variable efec_loc_mean     "Efectores REDES (total) en la localidad: media entre candidatas"
label variable fecha_cand_min    "Fecha de ingreso, minima entre candidatas"
label variable fecha_cand_max    "Fecha de ingreso, maxima entre candidatas"

display as text _n "Asignacion a localidad (observaciones con etapa 1 a 3):"
tab year loc_unica if inlist(year, 2013, 2018) & inlist(plan_redes, 1, 2, 3), row
summarize n_loc_cand if inlist(year, 2013, 2018) & inlist(plan_redes, 1, 2, 3), detail


*==============================================================================
**# 6. Fecha de ingreso y tiempo en REDES de cada observacion
*==============================================================================
merge m:1 provincia using `fechas', keep(master match) nogen

gen fecha_enc = cond(year == 2009, $fenc2009, cond(year == 2013, $fenc2013, ///
    cond(year == 2018, $fenc2018, .)))
format fecha_enc %td
label variable fecha_enc "Fecha de referencia de la encuesta (punto medio del campo)"

* Fecha de ingreso de la etapa de la observacion en su provincia
gen fecha_ing_etapa = cond(plan_redes == 1, fecha1, cond(plan_redes == 2, fecha2, ///
    cond(plan_redes == 3, fecha3, .)))

* Con localidades candidatas se usa la fecha mas temprana entre ellas
* (solo difiere en Buenos Aires etapa 1: RS VI vs La Matanza)
gen fecha_ingreso = fecha_ing_etapa
replace fecha_ingreso = fecha_cand_min if !missing(n_loc_cand) & n_loc_cand >= 1 & !missing(fecha_cand_min)
gen byte fecha_ambigua = (fecha_cand_min != fecha_cand_max) if !missing(fecha_cand_min)
gen byte sin_fecha_etapa = inlist(plan_redes, 1, 2, 3) & missing(fecha_ingreso)
format fecha_ing_etapa fecha_ingreso fecha_cand_min fecha_cand_max %td

* Tiempo en REDES (meses): negativo = todavia no habia ingresado
gen meses_en_redes = (fecha_enc - fecha_ingreso) / 30.4375 if inlist(plan_redes, 1, 2, 3)
gen byte en_redes = (fecha_enc >= fecha_ingreso) if inlist(plan_redes, 1, 2, 3) & !missing(fecha_enc, fecha_ingreso)
replace en_redes = 0 if plan_redes == 0 | year == 2005
gen meses_exposicion = max(meses_en_redes, 0) if !missing(meses_en_redes)
replace meses_exposicion = 0 if plan_redes == 0 | year == 2005

* Version provincial (todas las olas): primer ingreso de la provincia a REDES
gen meses_redes_prov = (fecha_enc - fecha_prov) / 30.4375
gen byte en_redes_prov = (fecha_enc >= fecha_prov) if !missing(fecha_enc)
replace en_redes_prov = 0 if year == 2005

* Intensidad provincial por ola
merge m:1 provincia year using `provyear', keep(master match) nogen

drop fecha1 fecha1b fecha2 fecha3 obs_n
label variable fecha_ing_etapa  "Fecha de ingreso de la etapa plan_redes en la provincia"
label variable fecha_ingreso    "Fecha de ingreso a REDES de la observacion"
label variable fecha_ambigua    "Las candidatas tienen fechas de ingreso distintas"
label variable sin_fecha_etapa  "Etapa 1 a 3 sin fecha de ingreso en el Excel"
label variable meses_en_redes   "Meses en REDES a la fecha de campo (negativo = aun no ingreso)"
label variable en_redes         "Ya habia ingresado a REDES a la fecha de campo"
label variable meses_exposicion "Meses en REDES, censurado en 0"
label variable meses_redes_prov "Meses desde el primer ingreso de la provincia (todas las olas)"
label variable en_redes_prov    "La provincia ya habia ingresado a REDES a la fecha de campo"

display as text _n "Meses en REDES por ola (plan_redes 1 a 3):"
bysort year: summarize meses_en_redes if inlist(plan_redes, 1, 2, 3)
display as text _n "Ya ingresadas a la fecha de campo, por ola y etapa:"
bysort year: tab plan_redes en_redes, row
display as text _n "Observaciones con etapa y sin fecha de ingreso:"
tab provincia plan_redes if sin_fecha_etapa == 1
display as text _n "Intensidad provincial por ola:"
bysort year: summarize efec_prov_t int_prov

compress
save "ENFR/enfr_unificada_redes_loc", replace
