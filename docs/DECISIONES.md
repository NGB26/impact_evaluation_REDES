# Registro de decisiones metodológicas
Formato: fecha · decisión · alternativas descartadas · fuente.

- **2026-12-17** · Llave de unión id + year en todos los merges con archivos de INDEC (`code/02_cobertura_plan_redes.do`). Duplicados en los archivos de INDEC: mismo valor, una copia; valores en conflicto, missing con conteo en el log. En la base unificada solo se descartan duplicados exactos y los id-year repetidos se marcan en `dup_idyear`. Descartado: `merge m:m id`, `merge 1:1 id` sin year y `drop` de ambas copias (`dup==1`), que borraba personas. Fuente: decisión de N. García Balus en sesión del 2026-12-17; no se probó en Stata.
- **2026-12-17** · `cobertura_redes` 2018 derivada de `plan_redes` 2018 (>=1 = Redes, 0 = No Redes), marcada con `cobertura_redes_src = 2`. Es un proxy: no existe un .xls de INDEC para 2018 y `plan_redes` mide profundización (ver DATOS.md), así que el tratamiento 2018 no es comparable con el de 2005-2013. Alternativas descartadas: dejar 2018 en missing; pedir un archivo de INDEC 2018 (pendiente si existe). Fuente: decisión de N. García Balus, sesión 2026-12-17.
- **2026-12-17** · Corrección de dos errores de construcción de 2018 en `code/01_enfr_unificada.do`: `hipertenso` usaba `biha03==1 & biha03==3` (nunca verdadero, sin ceros) y ahora usa `|`; `trat_hiper` mezclaba `&` y `|` sin paréntesis y ahora es `biha03==2 & biha04==1 & biha05_02==1`. Pendiente: verificar contra el cuestionario 2018 que `biha05_02` es el ítem de fármacos (en 2009/2013 es `biha05_01`). Esto cambia `hipertenso` y `trat_hiper` de 2018 respecto de `main_dofile.do`. Alternativa descartada: replicar tal cual. Fuente: `code/main_dofile.do` y decisión de N. García Balus, sesión 2026-12-17.

- **2026 (consolidado)** · Estimador principal `did_multiplegt_dyn` (de Chaisemartin & D'Haultfœuille) por tratamiento no absorbente y de intensidad variable. Descartado: TWFE como principal. Robustez con Callaway & Sant'Anna (`notyet`).
- **2026 (consolidado)** · Tratamiento construido como COBERTURA_REDES (INDEC .xls) x 11 provincias Redes 1, siguiendo Ferrante. Descartado: `cobertura_redes_t`, `plan_redes` solo, marcas REDES 2009 como Redes 1.
- **2026 (consolidado)** · Pre-trends: Rambachan-Roth + placebo de colesterol (no pass/fail binario). Inferencia: wild cluster bootstrap por ~24 clusters.
- **2026 (consolidado)** · Dirty controls (cobertura_redes_t==2 en provincias tratadas) separados de nunca tratados; triple diferencia para separarlos.

<!-- Agregar nuevas entradas arriba con fecha exacta. -->
