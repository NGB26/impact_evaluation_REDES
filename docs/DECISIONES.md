# Registro de decisiones metodológicas
Formato: fecha · decisión · alternativas descartadas · fuente.

- **2026 (consolidado)** · Estimador principal `did_multiplegt_dyn` (de Chaisemartin & D'Haultfœuille) por tratamiento no absorbente y de intensidad variable. Descartado: TWFE como principal. Robustez con Callaway & Sant'Anna (`notyet`).
- **2026 (consolidado)** · Tratamiento construido como COBERTURA_REDES (INDEC .xls) x 11 provincias Redes 1, siguiendo Ferrante. Descartado: `cobertura_redes_t`, `plan_redes` solo, marcas REDES 2009 como Redes 1.
- **2026 (consolidado)** · Pre-trends: Rambachan-Roth + placebo de colesterol (no pass/fail binario). Inferencia: wild cluster bootstrap por ~24 clusters.
- **2026 (consolidado)** · Dirty controls (cobertura_redes_t==2 en provincias tratadas) separados de nunca tratados; triple diferencia para separarlos.

<!-- Agregar nuevas entradas arriba con fecha exacta. -->
