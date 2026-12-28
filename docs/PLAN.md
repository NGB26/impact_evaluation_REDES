# Plan de trabajo
Estado: completar al retomar. Marcar [x] al cerrar cada fase con su criterio.

- [ ] **F1. Tratamiento**: tratamiento `d_redes` y cohorte `gvar` por persona desde `plan_redes` y fechas de ingreso (2009, 2013, 2018; 2005 fuera). Criterio: `code/04_tratamiento_cohortes.do` corre sin errores y el cruce cohorte x ola es coherente con las fechas del Excel.
- [ ] **F2. Base analítica**: unificar olas, corregir tipos, reconstruir `plan_redes` 2018. Criterio: `/chequeo-datos` sin hallazgos críticos.
- [ ] **F3. Diagnósticos**: Goodman-Bacon y `twowayfeweights`. Criterio: `/diagnosticos-did` para cada outcome.
- [ ] **F4. Estimación principal**: `csdid` binario por etapa (`code/08_csdid_por_etapa.do`) para `presion`, `glucemia`, `trat_hiper`, `trat_diab` y los outcomes sin selección por diagnóstico; `did_multiplegt_dyn` como espejo.
- [ ] **F5. Robustez**: edad >= 40, `grupo_tipo == 4` en etapa 3, logit (ETWFE no lineal), Rambachan-Roth (etapas 2 y 3), placebo colesterol, wild cluster bootstrap (`boottest`).
- [ ] **F6. Informe**: resultados, limitaciones y vínculo con el análisis económico del POFMCA.

Revisión: antes de dar por válido un resultado, correr el subagente `revisor-econometrico`.
