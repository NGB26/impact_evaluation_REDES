# Evaluación de impacto REDES (ENFR 2005/2009/2013/2018)

## Objetivo
Estimar correctamente el impacto del programa REDES (Redes Integradas de Servicios de Salud, MSN/BID)
sobre control de hipertensión y diabetes. Extiende la evaluación de Ferrante (MSN 2016, cubría 2005–2013) a 2018.
Insumo posterior: análisis económico del POFMCA / mecanismos de coordinación asistencial.

## Estructura del repo
- `code` do-files: `01_enfr_unificada.do` (base unificada), `02_cobertura_plan_redes.do` (agrega `plan_redes` y `cobertura_redes`), `03_localidades_intensidad_tiempo.do` (localidades candidatas, intensidad por efectores y tiempo en REDES), `04_tratamiento_cohortes.do` (tratamiento `d_redes`, cohorte `gvar` y muestra de análisis), `05_did_larga_dosis.do` (exposición por celda provincia x etapa, tratamiento continuo y especificaciones con `reg`, `areg`, `reghdfe` y `csdid`), `06_did_larga_dosis_loops.do` (las mismas especificaciones del 05 con loops, para correr rápido; si se cambia una, cambiar ambas), `07_did_parsimonioso.do` (versión sencilla: diferencia larga 2009-2018, `csdid` de dos olas y `did_multiplegt_dyn` binario, edad >= 18), `09_did_redes1_redes2.do` (rediseño R1/R2 con covariables, IPW, triple diferencia y placebos; ver DECISIONES 2026-12-29), `08_csdid_por_etapa.do` (propuesta: `csdid` binario por etapa de REDES contra `plan_redes == 0`, ver `docs/estrategia_did_por_etapa.md`), `10_redes1_con_2005_redes2_aparte.do` (REDES 1 con 2005 como pre-período vía la marca de INDEC, REDES 2 aparte; sin loops; ver DECISIONES 2026-12-29), `main_dofile.do` (versión previa, monolítica) y `analysis2005-09-13.do` de Ferrante.
- `docs/` plan, decisiones, notas de datos y referencias. Ver @docs/PLAN.md, @docs/DECISIONES.md, @docs/DATOS.md
- `.claude/` reglas, skills y subagentes del proyecto.

## Diseño econométrico (decisiones vigentes)
- DiD con tratamiento escalonado, 24 provincias, corte transversal repetido (unidad = persona; olas 2009, 2013 y 2018).
- Población: `cobertura==0` (solo cobertura pública), edad >= 18 (decisión del 2026-12-28; edad >= 40 como sensibilidad y para replicar a Ferrante; global `edad_min` en los do-files 07 y 08; las banderas `muestra` y `analisis` de 04 siguen en 40).
- Outcomes: `presion`, `glucemia`, `trat_hiper`, `trat_diab`. Placebo: variables de `colesterol` y `cancer`.
- Estimador principal (decisión del 2026-12-28): Callaway & Sant'Anna (`csdid`) binario, una etapa de REDES por vez contra `plan_redes == 0` (`code/08_csdid_por_etapa.do`, `docs/estrategia_did_por_etapa.md`); nunca una etapa como control de otra, salvo R2/R3 aún no tratadas como control de R1 en 2009-13 (excepción del 2026-12-29, ver `code/09_did_redes1_redes2.do`). Espejo: `did_multiplegt_dyn` y 2x2 manual con `boottest`.
- Tratamiento válido = `plan_redes` (2009, 2013, 2018). `cobertura_redes` de los .xls del INDEC se conserva solo en 2005, donde `plan_redes` no existe (excepción provisoria). Decisión del 2026-12-17: reemplaza a `COBERTURA_REDES` x 11 provincias Redes 1 de Ferrante.
  Decisión del 2026-12-21: `plan_redes` es la etapa fija de la localidad; unidad = persona; 2005 fuera del análisis; tratamiento `d_redes` y cohorte `gvar` en `code/04_tratamiento_cohortes.do` (ver `docs/DECISIONES.md`). Contrastado con `tab year plan_redes, row` (estructura de etapas relativamente constante entre olas dentro de cada provincia).
- Antes de cualquier TWFE de referencia: Goodman-Bacon + `twowayfeweights`.
- Pre-trends: Rambachan-Roth + placebo de colesterol; no es una prueba binaria.
- ~24 clusters: wild cluster bootstrap. No forzar HonestDiD si la matriz de covarianzas no es definida positiva.

## Reglas de trabajo
- Fuente de verdad metodológica: Ferrante (`analysis2005-09-13.do` + "Evaluar para seguir adelante") y `docs/referencias/`.
  No afirmar valores que no estén respaldados por un documento del proyecto; citar la fuente.
- No sobre-ingeniería: si una solución es más compleja que el problema, decirlo.
- Verificar antes de afirmar: replicar números clave (p. ej. OLS directo del DiD) y contrastar con la salida.
- No modificar los datos originales (`Datos_BID/`, manuales, .zip/.rar). Todo derivado se regenera desde los originales.
- Los do-files usan rutas absolutas de OneDrive: no hardcodear rutas nuevas, usar `cd` o globals al inicio.
- Decisiones metodológicas nuevas se registran en `docs/DECISIONES.md` (fecha, alternativas, fuente).

## Stack
Stata (principal): `did_multiplegt_dyn`, `csdid`, `reghdfe`, `twowayfeweights`. R secundario (`did`, `ggplot2`). Python para diagnósticos (`pyreadstat`, `pandas`).
Comando batch de Stata (completar con la ruta local): ver `.claude/rules/stata.md`.

## Idioma
Responder en español rioplatense neutro y con terminología econométrica precisa. Entregables en español o inglés según se pida.
