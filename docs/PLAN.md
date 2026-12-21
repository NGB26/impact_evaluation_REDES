# Plan de trabajo
Estado: completar al retomar. Marcar [x] al cerrar cada fase con su criterio.

- [ ] **F1. Tratamiento**: tratamiento `d_redes` y cohorte `gvar` por persona desde `plan_redes` y fechas de ingreso (2009, 2013, 2018; 2005 fuera). Criterio: `code/04_tratamiento_cohortes.do` corre sin errores y el cruce cohorte x ola es coherente con las fechas del Excel.
- [ ] **F2. Base analítica**: unificar olas, corregir tipos, reconstruir `plan_redes` 2018. Criterio: `/chequeo-datos` sin hallazgos críticos.
- [ ] **F3. Diagnósticos**: Goodman-Bacon y `twowayfeweights`. Criterio: `/diagnosticos-did` para cada outcome.
- [ ] **F4. Estimación principal**: `did_multiplegt_dyn` para `presion`, `glucemia`, `trat_hiper`, `trat_diab`.
- [ ] **F5. Robustez**: `csdid` (notyet), Rambachan-Roth, placebo colesterol, wild bootstrap.
- [ ] **F6. Informe**: resultados, limitaciones y vínculo con el análisis económico del POFMCA.

Revisión: antes de dar por válido un resultado, correr el subagente `revisor-econometrico`.
