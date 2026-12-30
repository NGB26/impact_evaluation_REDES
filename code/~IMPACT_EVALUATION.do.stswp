


clear all
set more off

* Raiz del proyecto (unico lugar donde se define la ruta)
global root_main "C:\Users\NICOLASGA\OneDrive - Inter-American Development Bank Group\General - SCL_SPH_SPH_CAR\Productos de conocimiento\ESW Evaluación REDES\impact_evaluation_REDES\code"
cd "$root_main"

foreach d in 01_enfr_unificada 02_cobertura_plan_redes 03_localidades_intensidad_tiempo 04_tratamiento_cohortes{ 
	do  `d'
	cd "$root_main"
}

/* do 05_did_larga_dosis 
do 07_did_parsimonioso
do 08_csdid_por_etapa
do 09_did_redes1_redes2
do 10_redes1_con_2005_redes2_aparte */

**# Ajuste de variables faltantes 

*Genero variables faltanes para identificación de tratamiento* 

*Para seguimiento de redes 1* 

gen e_redes1=. 
replace e_redes1= 1 if cobertura_redes==1 & year==2005 
replace e_redes1=1 if plan_redes==1 
replace e_redes1=0 if plan_redes==0 | (cobertura_redes==2 & (year==2005))
label var e_redes1 "Redes 1 vs No Redes"
label define e_redes1 1"R1" 0 "NR"
label values e_redes1 e_redes1


* Cohorte de REDES 1 en cada provincia (también se asigna a las personas de 2005)
bysort provincia: egen int g_r1 = max(cond(plan_redes == 1, gvar, .))

gen int gvar_r1 = 0 if e_redes1 == 0
replace gvar_r1 = g_r1 if e_redes1 == 1
label var gvar_r1 "Primera ola tratada REDES 1 (0 = nunca)"
replace gvar_r1 = 3 if gvar_r1 ==2013 
replace gvar_r1 = 4 if gvar_r1 ==2018 
* La Pampa es la unica provincia de la cohorte 2018 (un solo cluster tratado):
* su inferencia no es interpretable y queda afuera (ver docs/DECISIONES.md, 2026-12-30)
replace gvar_r1 = . if gvar_r1 == 4

assert inlist(gvar_r1, 0, 3,4) | missing(gvar_r1)
tab gvar_r1 year, m
tab provincia gvar_r1 if e_redes1 == 1, m	

gen t = ola+1 


* REDES 2+3 vs No Redes
gen byte e_redes23 = 1 if inlist(plan_redes, 2, 3)
replace e_redes23 = 0 if plan_redes == 0
label var e_redes23 "Redes 2/3 vs No Redes"
label define e_redes23 1 "R2/R3" 0 "NR"
label values e_redes23 e_redes23

gen int gvar_r23 = 0 if e_redes23 == 0
replace gvar_r23 = gvar if e_redes23 == 1 & grupo_tipo != 4
label var gvar_r23 "Primera ola tratada REDES 2/3 (0 = nunca)"

assert inlist(gvar_r23, 0, 2018) | missing(gvar_r23)
tab gvar_r23 year, m

gen byte g23 = cond(gvar_r23 == 2018, 3, gvar_r23)

**# Estimaciones de CS DID 

preserve 
keep if cobertura==0 
csdid presion [iw=ponderador], time(t) gvar(gvar_r1) cluster(provincia)
estat event 
csdid_plot 
restore 

preserve 
keep if cobertura==0
csdid trat_hiper [iw=ponderador], time(t) gvar(gvar_r1) cluster(provincia)
estat event 
csdid_plot 
restore 

preserve 
keep if cobertura==0  
csdid trat_hiper_inc  i.grupo_edad##i.sexo c.edad i.ingreso i.secundario [w=ponderador], time(t) gvar(gvar_r1) method(dripw) rseed(123) wboot notyet cluster(provincia)
estat event 
csdid_plot 
restore 


preserve 
keep if cobertura==0
csdid glucemia [iw=ponderador], time(t) gvar(gvar_r1) cluster(provincia)
estat event 
csdid_plot 
restore 

preserve 
keep if cobertura==0 
csdid trat_diab [iw=ponderador], time(t) gvar(gvar_r1) cluster(provincia)
estat event 
csdid_plot 
restore 

preserve
keep if cobertura==0 
csdid colesterol [iw=ponderador], time(t) gvar(gvar_r1) cluster(provincia)
estat event 
csdid_plot 
restore 


**# Opciones con boottest 

gen byte tr = (gvar_r1 == 3) if inlist(gvar_r1, 0, 3)
reg trat_hiper_inc i.tr##i.t [pw = ponderador] if cobertura == 0 & inlist(t, 2, 3), cluster(provincia)
boottest 1.tr#3.t, reps(999) seed(123) weighttype(rademacher)