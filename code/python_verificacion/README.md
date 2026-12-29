# Verificación en Python (sin Stata)
Scripts del 2026-12-29 para replicar el `main_dofile.do` y el diseño por etapa del 08 con los .dta subidos por N. García Balus.
No son parte del pipeline de Stata ni lo reemplazan. Las rutas apuntan al directorio de subidas de la sesión y al scratchpad; hay que ajustarlas para reusarlos.
Orden: `build_main.py` (base del main_dofile desde las bases limpias), `build_new.py` (outcomes desde las ENFR originales y `trat_diab` 2018 corregido), `run_main.py`, `run_etapa.py`, `plots.py`.
`cs.py`/`cs2.py`: Callaway-Sant'Anna con cortes transversales repetidos (sin covariables y DR tradicional rc1); sin covariables coincide con el paquete `csdid` de PyPI. `wcbfast.py`: wild cluster bootstrap-t restringido (Rademacher).
Los datos originales no se versionan.
