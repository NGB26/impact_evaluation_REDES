# Evaluación de impacto REDES (ENFR 2005/2009/2013/2018)

## Objetivo
Estimar correctamente el impacto del programa REDES (Redes Integradas de Servicios de Salud, MSN/BID)
sobre control de hipertensión y diabetes. Extiende la evaluación de Ferrante (MSN 2016, cubría 2005–2013) a 2018.
Insumo posterior: análisis económico del POFMCA / mecanismos de coordinación asistencial.

## Estructura del repo
- `Bases de datos/` microdatos y do-files actuales (`main_dofile.do`, `analysis2005-09-13.do` de Ferrante). NO se mueve por ahora.
- `docs/` plan, decisiones, notas de datos y referencias. Ver @docs/PLAN.md, @docs/DECISIONES.md, @docs/DATOS.md
- `.claude/` reglas, skills y subagentes del proyecto.

## Diseño econométrico (decisiones vigentes)
- DiD con tratamiento escalonado y NO absorbente, 24 provincias, corte transversal repetido.
- Población: `cobertura==0` (solo cobertura pública), edad >= 40.
- Outcomes: `presion`, `glucemia`, `trat_hiper`, `trat_diab`. Placebo: variables de `colesterol`.
- Estimador principal: `did_multiplegt_dyn`. Robustez: Callaway & Sant'Anna (`csdid`, `notyet`) sobre provincias que no revierten.
- Tratamiento válido = `COBERTURA_REDES` de los .xls originales del INDEC x 11 provincias de entrada temprana (Redes 1), siguiendo Ferrante.
  `plan_redes` solo existe en 2013 y 2018 (ambos post-tratamiento): mide profundización, no el efecto de REDES.
- NUNCA usar `cobertura_redes_t` (correlación ~-0.10 con la verdad de referencia).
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
