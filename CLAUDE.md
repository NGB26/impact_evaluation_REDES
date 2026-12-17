# Evaluación de impacto REDES (ENFR 2005/2009/2013/2018)

## Objetivo
Estimar correctamente el impacto del programa REDES (Redes Integradas de Servicios de Salud, MSN/BID)
sobre control de hipertensión y diabetes. Extiende la evaluación de Ferrante (MSN 2016, cubría 2005–2013) a 2018.
Insumo posterior: análisis económico del POFMCA / mecanismos de coordinación asistencial.

## Estructura del repo
- `code` do-files: `01_enfr_unificada.do` (base unificada), `02_cobertura_plan_redes.do` (agrega `plan_redes` y `cobertura_redes`), `03_localidades_intensidad_tiempo.do` (localidades candidatas, intensidad por efectores y tiempo en REDES), `main_dofile.do` (versión previa, monolítica) y `analysis2005-09-13.do` de Ferrante.
- `docs/` plan, decisiones, notas de datos y referencias. Ver @docs/PLAN.md, @docs/DECISIONES.md, @docs/DATOS.md
- `.claude/` reglas, skills y subagentes del proyecto.

## Diseño econométrico (decisiones vigentes)
- DiD con tratamiento escalonado, 24 provincias, corte transversal repetido.
- Población: `cobertura==0` (solo cobertura pública), edad >= 40 (se varía en los análisis de sensibilidad y chequeos de robustez). 
- Outcomes: `presion`, `glucemia`, `trat_hiper`, `trat_diab`. Placebo: variables de `colesterol` y `cancer`.
- Estimador principal: `did_multiplegt_dyn`. Robustez: Callaway & Sant'Anna (`csdid`, `notyet`) sobre provincias que no revierten.
- Tratamiento válido = `plan_redes` (2009, 2013, 2018). `cobertura_redes` de los .xls del INDEC se conserva solo en 2005, donde `plan_redes` no existe (excepción provisoria). Decisión del 2026-12-17: reemplaza a `COBERTURA_REDES` x 11 provincias Redes 1 de Ferrante.
  Sin verificar: si `plan_redes` es la etapa fija de la localidad (R1/R2/R3) o el estado en cada ola; si fuera fija, no dice si la localidad ya había entrado y la fecha de entrada sale del cronograma de cada etapa (`docs/DATOS.md`). Tampoco está resuelto cómo unir 2005 con las demás olas.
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
