# Plan de trabajo
Estado: completar al retomar. Marcar [x] al cerrar cada fase con su criterio.

- [ ] **F1. Tratamiento**: construir COBERTURA_REDES x Redes 1 con pre-período 2005/2009. Criterio: replica el patrón de Ferrante para 2005–2013.
- [ ] **F2. Base analítica**: unificar olas, corregir tipos, reconstruir `plan_redes` 2018. Criterio: `/chequeo-datos` sin hallazgos críticos.
- [ ] **F3. Diagnósticos**: Goodman-Bacon y `twowayfeweights`. Criterio: `/diagnosticos-did` para cada outcome.
- [ ] **F4. Estimación principal**: `did_multiplegt_dyn` para `presion`, `glucemia`, `trat_hiper`, `trat_diab`.
- [ ] **F5. Robustez**: `csdid` (notyet), Rambachan-Roth, placebo colesterol, wild bootstrap.
- [ ] **F6. Informe**: resultados, limitaciones y vínculo con el análisis económico del POFMCA.

Revisión: antes de dar por válido un resultado, correr el subagente `revisor-econometrico`.
