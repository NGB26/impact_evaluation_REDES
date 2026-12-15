---
paths:
  - "Bases de datos/**"
---
# Reglas para trabajar con datos
- Los originales (`Datos_BID/`, `Manuales de ENFR/`, .zip/.rar) son de solo lectura.
- Derivados (`*_clean.dta`, `base_enfr_unificada.dta`, etc.) deben poder regenerarse desde `main_dofile.do`.
- La inferencia a nivel localidad cruzando REDES x ENFR asigna unívocamente solo ~21,5% de la muestra 2013: no es viable.
- Antes de proponer una variable de tratamiento, comparar contra los .xls de INDEC (`Enviadas_INDEC/`).
- Ver pitfalls completos en docs/DATOS.md.
