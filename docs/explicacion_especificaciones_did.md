# Guía detallada de las especificaciones de `05_did_larga_dosis.do`

*Versión ampliada del 2026-12-23. Parte de la versión de una página revisada por el subagente `revisor-econometrico`; **esta ampliación no pasó por una nueva revisión**. Nada se corrió en Stata: todo lo que sigue es lectura del código y del diseño. El estimador principal del proyecto es `did_multiplegt_dyn` y no está en el 05; estas especificaciones son complementarias. Lo que se afirma sobre el funcionamiento interno de los comandos de Stata es conocimiento general y está marcado como "sin verificar" donde corresponde.*

## 0. Vocabulario y datos que usan todas las secciones

- **Unidad**: persona, en corte transversal repetido (2009, 2013, 2018). No hay seguimiento de personas.
- **Celda `grupo`** = provincia × `plan_redes`. `plan_redes` es la etapa *fija* de la localidad: 0 = nunca REDES, 1/2/3 = etapa. La fecha de ingreso a REDES es por provincia y etapa, así que toda persona de una celda tiene la misma fecha.
- **`d_redes`** (tratamiento binario): 1 si la fecha de campo de la ola es igual o posterior a la fecha de ingreso de la etapa en esa provincia; 0 si todavía no ingresó o si `plan_redes == 0`.
- **`dosis_a`** (tratamiento continuo) = `meses_exposicion / 12`, con `meses_exposicion` = meses entre el ingreso y la fecha de campo, censurado en 0. Por construcción, `dosis_a > 0` si y solo si `d_redes == 1` (salvo el caso borde de ingreso exactamente en la fecha de campo).
- **`gvar`**: ola de la primera vez que la celda está tratada (2013, 2018) o 0.
- Con las fechas del Excel (lectura, sin ejecutar): en 2009 nadie está tratado; en 2018 están tratadas todas las celdas con fecha salvo las de `grupo_tipo == 4` (sección 7).

Las muestras del do-file: `m2x2` = olas 2009 y 2018 (se descarta 2013); `m2x2c` = lo mismo, restringido a provincias con celdas `plan_redes == 0` tanto en 2009 como en 2018 (`tiene_control`).

---

## 1. `reg` contra `areg`

**Qué estiman: lo mismo.** Las dos corridas son

```
reg  y dosis_a i.grupo i.year [pw=ponderador] if m2x2, vce(cluster provincia)
areg y dosis_a i.year         [pw=ponderador] if m2x2, absorb(grupo) vce(cluster provincia)
```

Por el teorema de Frisch-Waugh-Lovell, el coeficiente de `dosis_a` es el mismo si se estiman las dummies de celda explícitamente (`reg`) o si se las "parte afuera" restando a cada variable su media dentro de la celda (`areg`). Con pesos, el promedio es ponderado y el resultado se mantiene. Econométricamente es un solo modelo: **efecto fijo de celda + efecto fijo de ola + `dosis_a`**.

**Cómo funciona cada comando.**
- `reg` construye una columna por cada celda menos una (decenas de columnas) y resuelve las ecuaciones normales con todas ellas. Imprime los coeficientes de cada dummy, que no interesan.
- `areg` calcula la media de y y de cada regresor dentro de `grupo`, resta, y corre MCO sobre los datos centrados; el efecto fijo no se estima como parámetro del modelo (se recupera como constante). Es más barato cuando hay muchas categorías.

**Diferencias que sí pueden aparecer.**
1. *Errores estándar*: con cluster, el ajuste de grados de libertad depende de cuántos parámetros "cuenta" cada comando. `areg` y `reg` pueden diferir en el cuarto decimal del error estándar. Debe coincidir el **coeficiente**; una diferencia pequeña en el error estándar o en el R² no es un error. (Sin verificar: el detalle del ajuste.)
2. *R²*: el de `areg` incluye los efectos fijos; sirve de poco para comparar.
3. *Por qué `areg` y no `xtreg, fe`*: `xtreg, fe` exige que los ponderadores sean constantes dentro del panel declarado. Acá el panel sería la celda y `ponderador` es individual, así que lo esperable (sin verificar) es que rechace los pesos y corte el loop. Con `areg` el coeficiente es el mismo, sin ese problema.

**Para qué quedan las dos en el do-file.** `reg` y `areg` son un control numérico interno: si los tres comandos (`reg`, `areg`, `reghdfe` con celda + ola) no dan el mismo coeficiente, algo está mal escrito. En una tabla de resultados alcanza con una de ellas (no es una réplica de Ferrante, que usa `logistic` con `redes2013*year` y cluster por `etapa1`; `analysis2005-09-13.do`, líneas 891 y 901).

---

## 2. `reghdfe` contra `reg`

**Estimando.** Con `absorb(grupo year)` es el mismo modelo que `reg`/`areg`: mismo coeficiente. Con `absorb(grupo provincia#year)` el modelo es otro, porque agrega efectos fijos que `reg` no tenía; pero se puede escribir en `reg` con `i.grupo i.provincia#i.year` y daría lo mismo. Es decir, **la diferencia entre `reghdfe` y `reg` no es econométrica sino computacional y de inferencia**.

**Cómo funciona `reghdfe`.** Absorbe uno o varios efectos fijos de alta dimensión por proyecciones alternadas (se centra la variable respecto de cada efecto fijo, de manera iterada, hasta converger), sin construir las dummies. Además:
- elimina "singletons" (grupos con una sola observación, que no aportan variación) y puede quedar con un N menor que `reg`;
- detecta efectos fijos redundantes (por ejemplo, la provincia está contenida en `grupo`);
- cuando un efecto fijo está anidado dentro de los clusters (celda y provincia × ola están anidados en provincia), no los cuenta en el ajuste de grados de libertad: por eso los errores estándar pueden diferir de los de `reg` (según su documentación; sin verificar acá).

**Cuándo vale la pena.** Con dos olas y 24 provincias, `reg` con `i.grupo i.provincia#i.year` es factible. `reghdfe` se justifica si se suman olas o efectos fijos de mayor dimensión.

---

## 3. El corazón: por qué `dosis_a` e `i.grupo` no son colineales, y cuál es el tratamiento

### 3.1 Los tres objetos de tratamiento
- **Binario**, `d_redes`: ¿ya ingresó la etapa de esta persona?
- **Continuo**, `dosis_a`: ¿hace cuántos años? Es 0 si no ingresó o no es REDES.
- **Cohorte**, `gvar`: ¿en qué ola pasó a estar tratada la celda? (solo para `csdid`).

Como `dosis_a = 0` cuando `d_redes = 0`, vale que **`dosis_a = d_redes × dosis_a`**. Interactuar la dosis con el indicador binario no agrega nada: da `dosis_a` de nuevo. Eso responde a "no debería interactuar `dosis_a` con el tratamiento binario": ya está interactuada; el 0 de los no tratados lo hace la propia construcción.

### 3.2 `dosis_a` ya es el "tratado × post"
En un DiD canónico, y = efecto de celda + efecto de ola + β·(Tratada_g × Post_t). Acá, en la muestra 2009-2018:

```
dosis_a(g, 2009) = 0                       (todas las celdas)
dosis_a(g, 2018) = d_g  ≥ 0                (la dosis de la celda g)
```

Es decir, `dosis_a = d_g × 1(año = 2018)`: la interacción entre "cuánto está expuesta la celda" y "ola posterior". Los términos de nivel de esa interacción son justamente `i.grupo` (que absorbe todo lo que es propio de la celda y constante en el tiempo) e `i.year` (que absorbe lo común a todas las celdas en cada ola). Por eso la especificación es un DiD completo y no está mal identificada.

### 3.3 Por qué no hay colinealidad
`dosis_a` sería combinación lineal de las dummies de celda y de ola solo si existieran a_g y l_t con `dosis_a(g,t) = a_g + l_t` para todo (g,t). Con dos olas: 0 = a_g + l_2009 en 2009, y d_g = a_g + l_2018 en 2018. Restando, d_g = l_2018 − l_2009 **para toda celda g**. Es decir, habría colinealidad solo si **todas las celdas tuvieran la misma dosis en 2018**. Pero hay celdas con dosis 0 (`plan_redes == 0`, y `grupo_tipo == 4`) y celdas con dosis positivas distintas entre etapas y provincias; la variación de dosis entre celdas es lo que identifica β.

### 3.4 Qué compara la regresión (forma en diferencias)
Con dos olas, el modelo equivale a regresar el cambio 2009→2018 de cada celda sobre su dosis:

```
ΔY_g = (l_2018 − l_2009) + β · d_g + Δε_g
```

La **constante** es el cambio que tendrían todas las celdas sin REDES; se estima con las celdas de dosis 0. **β** es cuánto más cambia y por cada año adicional de exposición. Eso es lo que se compara: no "tratados contra controles" sino "cada celda contra la recta" que pasa por el cambio de las celdas de dosis 0.

### 3.5 Supuestos
- **Tendencias paralelas habituales** (sobre el resultado sin REDES): el cambio 2009→2018 sin REDES no depende de la dosis. Identifica el efecto de cada dosis *en las celdas que la recibieron*, contra celdas de dosis 0.
- **Para leer β como "el efecto de un año más de exposición"** (comparar entre dosis) hace falta algo más: por ejemplo, que no haya selección de dosis según ganancias esperadas, y linealidad (la dosis entra lineal y sin nivel propio: efecto 0 con dosis 0). Ver Callaway, Goodman-Bacon y Sant'Anna (2024, NBER WP 32117, documento de trabajo).
- **Problema práctico**: la dosis es casi función de la etapa (R1 ~59-100 meses en 2018, R2 ~18-50, R3 ~0-7; lectura de fechas, sin ejecutar). Una pendiente pooled mezcla el efecto del tiempo con el de la etapa (etapas más tempranas pueden diferir en características).

### 3.6 Variantes que se pueden agregar
Si se quiere separar el "salto de entrar" del "efecto por año", se puede incluir además el binario: `y dosis_a d_redes ...`: γ sería el salto y β la pendiente. Hoy no está en el do-file, porque `d_redes` y `dosis_a` están muy correlacionadas y con tres etapas la identificación separada sería débil.

---

## 4. ¿Cuál es el grupo de comparación en cada regresión?

**No siempre son los nunca tratados.** Depende de la especificación:

| Especificación | Comparación | Detalle |
|---|---|---|
| `reg` / `areg` / `reghdfe absorb(grupo year)` (muestra `m2x2`) | Celdas con dosis 0 en 2018 (`plan_redes == 0` y `grupo_tipo == 4`), **y también** celdas de dosis más baja frente a las de dosis más alta | Comparación entre provincias; sin absorber shocks provinciales. Con dosis continua, toda diferencia de dosis aporta. |
| `reghdfe absorb(grupo year)` en `m2x2c` (`m_hdfec`) | Igual, pero solo provincias que tienen celda `plan_redes == 0` | Sirve para separar efecto de muestra de efecto de efectos fijos. |
| `reghdfe absorb(grupo provincia#year)` (`m_hdfep`, `m_eta`, `m_bin`) | **Dentro de la misma provincia**: cada etapa contra la celda `plan_redes == 0` de su provincia, y con la dosis pooled también etapas entre sí | Absorbe cualquier shock provincial común a todas las etapas. |
| `m_bin` | Referencia = celdas con los tres `tr_rk` en 0: `plan_redes == 0` y `grupo_tipo == 4` | |
| `m_bin4` | Referencia = solo `plan_redes == 0` | Sin `grupo_tipo == 4`. |
| `csdid`, `nevertreated` (por defecto) | Celdas con `gvar == 0`: `plan_redes == 0` y `grupo_tipo == 4` | Entre provincias, sin provincia × ola. |
| `csdid`, `notyet` | Además, las cohortes todavía no tratadas en cada ola | Con estas cohortes, solo cambia los controles de ATT(2013, 2013): en 2018 ya ingresaron todas las cohortes con `gvar > 0`. |
| `csdid` sin `grupo_tipo == 4` | Solo `plan_redes == 0` | |

Idea clave: en el do-file, "nunca tratado" por lo general quiere decir **`plan_redes == 0`**; las celdas `grupo_tipo == 4` se mezclan con ellas salvo que se las saque a propósito.

---

## 5. `csdid` a fondo

**Objeto de estimación.** Callaway y Sant'Anna (2021) definen el efecto promedio sobre los tratados de la cohorte g en la ola t:

```
ATT(g, t) = E[ Y_t(g) − Y_t(∞) | G = g ]
```

donde Y_t(g) es el resultado potencial si la cohorte g ingresa en g, y Y_t(∞) si nunca ingresara. Con cohortes 2013 y 2018 y olas 2009, 2013, 2018, se estiman ATT(2013,2009), ATT(2013,2013), ATT(2013,2018), ATT(2018,2009), ATT(2018,2013), ATT(2018,2018). Los previos (t < g) son pruebas de pre-trends; los posteriores (t ≥ g) son efectos.

**Identificación.** (i) *Sin anticipación*: antes de ingresar, el resultado no cambia por saber que se va a ingresar. (ii) *Tendencias paralelas* de la cohorte con el grupo de comparación (nunca tratados, o aún no tratados). Sin covariables, estos supuestos son incondicionales.

**Estimador sin covariables.** Cada ATT(g,t) es un DiD de medias simple: el cambio medio de Y entre la ola base y t en la cohorte g, menos el mismo cambio en los controles. `method(dripw)` es el estimador doblemente robusto de Sant'Anna y Zhao (2020), que combina regresión de resultados y reponderación; sin covariables debería reducirse a esa diferencia de medias (sin verificar), de modo que acá no aporta ajuste. Sin `ivar`, `csdid` trata los datos como corte transversal repetido. El período base por defecto hay que confirmarlo en la ayuda: lo esperable es que sea el último anterior al ingreso (2009 para la cohorte 2013, 2013 para la 2018).

**Agregaciones** (`estat`):
- `simple`: promedio ponderado de los ATT(g,t) con t ≥ g; un solo número.
- `group`: promedio de cada cohorte por separado.
- `event`: promedio según el tiempo desde la primera **ola** tratada, no desde el ingreso. La cohorte 2018 mezcla celdas con exposición de casi 0 a unos 50 meses, y todas figuran como "e = 0". Con olas no equiespaciadas (4 y 5 años) los tiempos relativos son −9, −5, −4, 0 y 5.
- `calendar`: promedio por ola.

**Por qué importa frente a los TWFE.** `csdid` nunca usa a una celda ya tratada como control de otra; calcula cada comparación limpia y recién después las promedia. Un TWFE con el tratamiento escalonado mezcla comparaciones "prohibidas" y puede dar pesos negativos (Goodman-Bacon 2021; de Chaisemartin y D'Haultfœuille 2020). En 2009-2018 sin 2013 ese problema de *timing* no existe, pero con 2013 sí.

**Qué no hace.** Usa tratamiento binario: dentro de cada cohorte promedia exposiciones muy distintas. No absorbe provincia × ola. El pre-trend solo existe para la cohorte 2018 (ATT(2018,2013) con base 2009 o similar, un solo coeficiente); la cohorte 2013 no tiene ninguno.

---

## 6. Qué son los tres tratamientos binarios y las tres dosis

```
tr_r1 = 1 si plan_redes == 1 y d_redes == 1      (etapa 1 ya ingresada)
tr_r2 = 1 si plan_redes == 2 y d_redes == 1
tr_r3 = 1 si plan_redes == 3 y d_redes == 1
```

En la muestra 2009-2018, esto equivale a `1(plan_redes == k) × 1(año == 2018)`, salvo para las celdas `grupo_tipo == 4` (que ingresan después de 2018 y quedan en 0). La regresión es

```
y = efecto celda + efecto provincia×ola + γ1·tr_r1 + γ2·tr_r2 + γ3·tr_r3 + e
```

γk es el cambio diferencial 2009→2018 de la etapa k dentro de la provincia, frente a la celda de referencia (con los tres tr en 0). Un solo modelo con los tres tratamientos, **no tres DiD 2×2 separados**: si los efectos son heterogéneos entre provincias, el coeficiente de una etapa puede mezclar efectos de las otras (sesgo de contaminación de Goldsmith-Pinkham, Hull y Kolesár, que cito de memoria y no está en `docs/referencias/`). Chequeo simple: correr una regresión por etapa, contra `plan_redes == 0`.

**Las dosis por etapa.**

```
dosis_rk = dosis_a × 1(plan_redes == k)
y = efecto celda + efecto provincia×ola + β1·dosis_r1 + β2·dosis_r2 + β3·dosis_r3 + e
```

βk es el efecto por año de exposición dentro de la etapa k. Dentro de una provincia, cada etapa tiene una sola dosis (una fecha de ingreso), por lo que dentro de la provincia `dosis_rk` es `tr_rk` multiplicado por una constante: la variación que identifica βk viene de comparar provincias con fechas de ingreso distintas. Es una recta por el origen: impone efecto 0 con dosis 0. Para R3 (0 a ~7 meses en 2018) la pendiente "por año" extrapola muy fuera del rango observado.

---

## 7. `grupo_tipo` y por qué se saca el tipo 4

`grupo_tipo` (de `04_tratamiento_cohortes.do`) clasifica las celdas:

| Valor | Significado |
|---|---|
| 1 | Nunca REDES (`plan_redes == 0`) |
| 2 | Cohorte 2013 (`gvar == 2013`) |
| 3 | Cohorte 2018 (`gvar == 2018`) |
| 4 | Pertenecen a una etapa REDES pero no ingresan hasta 2019 (`gvar == 0`): Buenos Aires en etapa 3 (ingreso 2019-03) y Córdoba en etapa 2 (solo tiene observaciones en 2009); San Luis y Tierra del Fuego R3 no existen como celdas en la base |
| 5 | Celda sin fecha de ingreso (Formosa etapa 3, Tierra del Fuego etapa 1): quedan fuera del análisis |

**Por qué el 4 es un problema como control "nunca tratado":**
1. En los datos tienen `gvar == 0`, `dosis_a == 0` y todos los `tr_rk == 0`, así que las regresiones y `csdid` los mezclan con los controles `plan_redes == 0`.
2. No son "nunca tratados": ingresan poco después de 2018. Hay riesgo de **anticipación** (la firma del Convenio Marco antecede al Compromiso de Gestión por una mediana de 132 días en el Excel; las localidades ya se preparan), lo que contamina el control. DECISIONES.md (2026-12-21, e) ya lo anota.
3. Son localidades seleccionadas para REDES, probablemente distintas de `plan_redes == 0` en observables.

Como alternativa, bajo `notyet` pueden ser controles legítimos si no hay anticipación; por eso el do-file corre ambas versiones (con y sin tipo 4) como chequeo, y no se descarta de la especificación principal.

---

## 8. Por qué no hay covariables

**No es una decisión metodológica documentada**: ni CLAUDE.md ni DECISIONES.md fijan un conjunto de covariables, y es una omisión mía en estas especificaciones que conviene decidir explícitamente. Contexto:
- Ferrante (`analysis2005-09-13.do`, líneas 891 y 901) tampoco incluye covariables en esas especificaciones (`xi: logistic y i.redes2013*i.year`), solo efecto tratamiento × ola.
- **A favor de no incluirlas**: los efectos fijos de celda ya absorben lo constante de la celda; muchas variables (cobertura, acceso, ingreso, trabajo, `mala_salud`) pueden ser *resultado* de REDES, es decir, malos controles (post-tratamiento); y el DiD solo pide tendencias paralelas, no equilibrio de niveles.
- **A favor de incluirlas**: en corte transversal repetido, el efecto fijo de celda no controla la **composición**: si cambian las localidades muestreadas o la composición por edad, sexo o educación entre olas, el cambio se confunde con efecto. Variables predeterminadas (sexo, edad, `secundario`, `nbi`) son plausibles. En `csdid`, las covariables entran para la versión condicional de las tendencias paralelas, y ahí `dripw` sí aporta (doble robustez); conviene fijarlas en la línea de base.
- **Propuesta (a decidir)**: agregar como robustez un conjunto predeterminado (`sexo edad secundario nbi`), con interacción con la ola cuando corresponda, y no incluir `laboral`, `mala_salud`, `ingreso`, `cobertura` por ser potencialmente afectadas por el programa. No está implementado.

---

## Referencias
- Callaway y Sant'Anna (2021), *Journal of Econometrics* 225(2): <https://doi.org/10.1016/j.jeconom.2020.12.001>
- Sant'Anna y Zhao (2020), *Journal of Econometrics* 219(1): <https://doi.org/10.1016/j.jeconom.2020.06.003>
- Goodman-Bacon (2021), *Journal of Econometrics* 225(2): <https://doi.org/10.1016/j.jeconom.2021.03.014>
- de Chaisemartin y D'Haultfœuille (2020), *American Economic Review* 110(9): <https://doi.org/10.1257/aer.20181169>
- Callaway, Goodman-Bacon y Sant'Anna (2024), NBER WP 32117 (documento de trabajo): <https://www.nber.org/papers/w32117>
- Los DOI los reportó como verificados por búsqueda web el subagente que redactó la versión anterior; no se revisaron de forma independiente. Goldsmith-Pinkham, Hull y Kolesár (contaminación con múltiples tratamientos) se cita de memoria.
