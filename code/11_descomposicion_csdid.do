/*==============================================================================
  11_descomposicion_csdid.do   (NO PROBADO EN STATA)
  Por que difieren los csdid de trat_hiper entre main_dofile.do (MD, linea 1409)
  e IMPACT_EVALUATION.do (IE, lineas 80 y 87): se cambia una cosa por vez.
  Requiere: haber corrido 01 a 04. No modifica ninguna base.
  "IE" es la version anterior al 2026-12-30: con La Pampa (g=4) y sin cluster.
  Todo lleva cluster(provincia): los ATT de los pasos 0 y 8 deben reproducir los
  de MD 1409 e IE 80; los errores estandar no.
==============================================================================*/
clear all
set more off
global root "C:/Users/NICOLASGA/OneDrive - Inter-American Development Bank Group/General - SCL_SPH_SPH_CAR/Productos de conocimiento/ESW Evaluación REDES/Bases de datos"
cd "$root"
capture log close
log using "11_descomposicion_csdid.log", replace text

use "ENFR/enfr_analitica", clear

* gvar de IMPACT_EVALUATION.do (lineas 28-50)
gen byte e_redes1 = .
replace e_redes1 = 1 if cobertura_redes == 1 & year == 2005
replace e_redes1 = 1 if plan_redes == 1
replace e_redes1 = 0 if plan_redes == 0 | (cobertura_redes == 2 & year == 2005)
bysort provincia: egen int g_r1 = max(cond(plan_redes == 1, gvar, .))
gen int gvar_r1 = 0 if e_redes1 == 0
replace gvar_r1 = g_r1 if e_redes1 == 1
replace gvar_r1 = 3 if gvar_r1 == 2013
replace gvar_r1 = 4 if gvar_r1 == 2018
gen t = ola + 1

* Cohorte por anio provincial de main_dofile.do y gvar equivalente a t_gvar
gen byte c_md = cond(inlist(provincia,10,30,66,78,2,42,82,94), 4, 3)
gen byte G0 = cond(cobertura_redes == 1, c_md, 0)

* Reclasificar una ola por vez a R1 contra plan 0
gen byte r1 = cond(plan_redes == 1, c_md, cond(plan_redes == 0, 0, .))
gen byte G1 = cond(year == 2009, r1, G0)
gen byte G2 = cond(year == 2013, r1, G1)
gen byte G3 = cond(year == 2018, r1, G2)
gen byte G4 = gvar_r1

* trat_hiper 2018 tal como lo construye main_dofile.do (linea 1022)
preserve
    use id biha03 biha04 biha05_02 using "ENFR/trabajoENFR2018", clear
    destring id, replace
    recast double id
    gen int year = 2018
    gen th18 = 1 if (biha03==2 & biha04==1) | biha05_02==1
    replace th18 = 0 if biha03==2 & (biha04==2 | biha05_02==2)
    duplicates drop id, force
    keep id year th18
    tempfile o
    save `o'
restore
merge m:1 id year using `o', keep(master match) nogen
gen th_md = cond(year == 2018, th18, trat_hiper)

capture program drop dec
program define dec
    syntax, paso(string) y(varname) g(varname) muestra(string) [PESO X(string) OPT(string)]
    display as result _n(2) "===== PASO `paso' ====="
    preserve
        keep if cobertura == 0 & (`muestra') & !missing(`y', `g')
        local w ""
        if "`peso'" != "" local w "[iw=ponderador]"
        tab `g' t
        capture noisily {
            csdid `y' `x' `w', time(t) gvar(`g') method(dripw) cluster(provincia) `opt'
            estat event
        }
    restore
end

* Cadena sobre trat_hiper
dec, paso("0 = MD 1409")        y(th_md)      g(G0) muestra(edad>40)       opt(notyet)
dec, paso("0b sin 2005")        y(th_md)      g(G0) muestra(edad>40 & t>1) opt(notyet)
dec, paso("1 outcome 2018")     y(trat_hiper) g(G0) muestra(edad>40)       opt(notyet)
dec, paso("2 tratamiento 2009") y(trat_hiper) g(G1) muestra(edad>40)       opt(notyet)
dec, paso("3 tratamiento 2013") y(trat_hiper) g(G2) muestra(edad>40)       opt(notyet)
dec, paso("4 tratamiento 2018") y(trat_hiper) g(G3) muestra(edad>40)       opt(notyet)
dec, paso("5 cohortes")         y(trat_hiper) g(G4) muestra(edad>40)       opt(notyet)
dec, paso("6 pesos")            y(trat_hiper) g(G4) muestra(edad>40)       opt(notyet) peso
dec, paso("7 edad")             y(trat_hiper) g(G4) muestra(edad<.)        opt(notyet) peso
dec, paso("8 = IE 80")          y(trat_hiper) g(G4) muestra(edad<.)        peso
dec, paso("8b sin 2005")        y(trat_hiper) g(G4) muestra(edad<. & t>1)  peso

* De IE 80 a IE 87
dec, paso("9 otro outcome")     y(trat_hiper_inc) g(G4) muestra(edad<.) opt(notyet) peso
dec, paso("10 perdida muestra") y(trat_hiper_inc) g(G4) muestra(edad<. & !missing(ingreso, secundario)) opt(notyet) peso
dec, paso("11 = IE 87")         y(trat_hiper_inc) g(G4) muestra(edad<.) opt(notyet) peso ///
    x(i.grupo_edad##i.sexo c.edad i.ingreso i.secundario)

log close
