# 2005 como robustez con la marca `cobertura_redes` de INDEC (Python; sin contrastar con Stata)

Decision del 2026-12-29 (N. Garcia Balus): 2005 se reabre **solo como robustez**; no es la especificacion principal. La marca de 2005 y la de 2013 tienen la misma clasificacion (correlacion 0,96 entre provincias) y en 2013 es un proxy de R1 (P(marca=1): 0,91 en R1, 0,03 en plan 0, 0,25 en R2/R3); la de 2009 es otra clasificacion y no se usa. Estrellas = p del wild cluster bootstrap (*<0,10; **<0,05; ***<0,01).


## A. DiD de personas 2005-2013 (celdas provincia x marca y ola; 999 reps)

Sin tendencia previa: 2005 es la unica ola previa con esta marca.

| y              | (18, 'X0')        | (18, 'X1')       | (35, 'X0')        | (35, 'X1')        | (40, 'X0')       | (40, 'X1')        |
|:---------------|:------------------|:-----------------|:------------------|:------------------|:-----------------|:------------------|
| colesterol     | +0.040** (0.011)  | +0.023 (0.012)   | +0.012 (0.017)    | +0.015 (0.016)    | +0.042 (0.024)   | +0.050 (0.023)    |
| glucemia       | -0.037 (0.027)    | -0.052 (0.024)   | -0.073 (0.037)    | -0.070 (0.036)    | -0.053 (0.032)   | -0.051 (0.033)    |
| hta_dx         | +0.002 (0.009)    | -0.010 (0.009)   | -0.007 (0.015)    | -0.007 (0.015)    | +0.005 (0.035)   | +0.006 (0.032)    |
| mamografia     | +0.081 (0.065)    | +0.104 (0.069)   | +0.081 (0.065)    | +0.104 (0.069)    | +0.081 (0.065)   | +0.104 (0.069)    |
| papanicolaou   | +0.022 (0.040)    | +0.029 (0.039)   | +0.039 (0.050)    | +0.059 (0.050)    | -0.011 (0.049)   | +0.018 (0.049)    |
| presion        | +0.008 (0.014)    | -0.008 (0.013)   | -0.015 (0.020)    | -0.012 (0.020)    | +0.010 (0.020)   | +0.016 (0.018)    |
| trat_diab      | +0.146*** (0.029) | +0.133** (0.033) | +0.204*** (0.035) | +0.178*** (0.036) | +0.223** (0.037) | +0.190*** (0.034) |
| trat_hiper     | +0.027 (0.021)    | -0.035 (0.025)   | +0.014 (0.050)    | -0.035 (0.031)    | +0.067 (0.047)   | +0.028 (0.038)    |
| trat_hiper_inc | +0.003 (0.007)    | -0.008 (0.007)   | +0.003 (0.021)    | +0.000 (0.020)    | +0.023 (0.031)   | +0.023 (0.033)    |


## B. Exposicion provincial por marca, event study con 2005 (base 2009; 18+, con covariables; 399 reps)

`eflag` = proporcion provincial de la marca (promedio 2005 y 2013, todas las coberturas). `eflag_2005` es la tendencia previa (cambio 2005 vs 2009 por unidad de exposicion).


### B1_exposicion marca

| y              | eflag_2005      | eflag_2013       | eflag_2018       |
|:---------------|:----------------|:-----------------|:-----------------|
| colesterol     | +0.146 (0.050)  | +0.088 (0.046)   | +0.031 (0.075)   |
| glucemia       | +0.143 (0.050)  | +0.068 (0.054)   | +0.130 (0.093)   |
| hta_dx         | +0.028 (0.027)  | -0.042 (0.046)   | -0.076 (0.036)   |
| mamografia     | -0.007 (0.062)  | -0.047 (0.075)   | -0.202 (0.124)   |
| papanicolaou   | +0.005 (0.043)  | -0.081 (0.040)   | -0.016 (0.041)   |
| presion        | +0.029 (0.033)  | -0.112 (0.053)   | -0.065 (0.048)   |
| trat_diab      | +0.093 (0.073)  | +0.346** (0.141) | +0.025 (0.080)   |
| trat_hiper     | +0.246 (0.098)  | -0.066 (0.113)   | +0.337** (0.091) |
| trat_hiper_inc | +0.056* (0.016) | -0.035 (0.018)   | +0.019 (0.013)   |


### B2_marca + R2/R3

| y              | eflag_2005       | eflag_2013        | eflag_2018      | s23_2005       | s23_2013         | s23_2018         |
|:---------------|:-----------------|:------------------|:----------------|:---------------|:-----------------|:-----------------|
| colesterol     | +0.141** (0.029) | +0.085*** (0.016) | +0.036 (0.066)  | +0.083 (0.028) | +0.087 (0.018)   | +0.122 (0.069)   |
| glucemia       | +0.142 (0.051)   | +0.063 (0.054)    | +0.148 (0.059)  | +0.018 (0.048) | +0.002 (0.050)   | +0.162 (0.077)   |
| hta_dx         | +0.030 (0.023)   | -0.046 (0.023)    | -0.073 (0.032)  | -0.031 (0.019) | -0.100** (0.027) | -0.022 (0.029)   |
| mamografia     | -0.000 (0.068)   | -0.046 (0.062)    | -0.200* (0.050) | -0.013 (0.072) | -0.104* (0.037)  | -0.228** (0.036) |
| papanicolaou   | +0.004 (0.046)   | -0.081 (0.041)    | -0.016 (0.044)  | +0.007 (0.047) | +0.010 (0.044)   | +0.006 (0.037)   |
| presion        | +0.027 (0.028)   | -0.121 (0.051)    | -0.058 (0.046)  | +0.030 (0.030) | -0.040 (0.044)   | +0.075** (0.035) |
| trat_diab      | +0.098 (0.051)   | +0.404* (0.102)   | +0.007 (0.081)  | +0.086 (0.064) | +0.218 (0.122)   | -0.025 (0.074)   |
| trat_hiper     | +0.240 (0.066)   | -0.044 (0.075)    | +0.341* (0.082) | +0.102 (0.063) | +0.166 (0.094)   | +0.122* (0.062)  |
| trat_hiper_inc | +0.056* (0.016)  | -0.037 (0.015)    | +0.020 (0.013)  | -0.001 (0.017) | -0.027 (0.012)   | -0.001 (0.014)   |


## Lectura
- La tendencia previa de `trat_hiper_inc` no es nula: `eflag_2005` = +0,056 (p wcb < 0,10), es decir las provincias con mas exposicion venian cayendo entre 2005 y 2009 (antes de REDES) y siguen cayendo en 2013 (-0,035); no hay quiebre al alza despues de la entrada de REDES 1.
- Placebos: `colesterol` sube en las provincias expuestas ya en 2005 (+0,14) y en 2013 (+0,09); `trat_diab` condicionado (n chico) da coeficientes grandes. No hay lectura causal.
- El DiD de personas 2005-2013 (A) es nulo en los tres primarios (`trat_hiper_inc` +0,003, EE 0,007 en 18+) pero con `colesterol` +0,04 y `trat_diab` +0,15 (placebo y outcome condicionado que no pasan).
