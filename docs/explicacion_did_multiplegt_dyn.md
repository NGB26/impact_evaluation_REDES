# Cómo funciona `did_multiplegt_dyn` y qué hace en el do-file 05

*Borrador del 2026-12-23. Nada se corrió en Stata. Las ideas del estimador salen del paper (de Chaisemartin y D'Haultfœuille, [arXiv:2007.04267](https://arxiv.org/abs/2007.04267), documento de trabajo [NBER 29873](https://nber.org/system/files/working_papers/w29873/w29873.pdf); el DOI de la versión publicada en *Review of Economics and Statistics* que me pasaron antes es 10.1162/rest_a_01414, pero una búsqueda de hoy no lo confirmó) y de la documentación del paquete ([README](https://github.com/Credible-Answers/did_multiplegt_dyn), [ayuda en R](https://search.r-project.org/CRAN/refmans/DIDmultiplegtDYN/html/did_multiplegt_dyn.html), que replica las opciones de Stata). **No leí el paper completo ni la ayuda de Stata**: lo que está marcado "a verificar" hay que contrastarlo con `help did_multiplegt_dyn`.*

## 1. La idea en una frase
Para cada grupo que **cambia de tratamiento por primera vez**, compara cómo evoluciona su resultado con el de grupos **que todavía no cambiaron y tenían el mismo tratamiento de partida**. Nunca usa como control a un grupo que ya cambió. Por eso no cae en las "comparaciones prohibidas" de Goodman-Bacon (2021), y admite tratamiento no binario o que sube y baja.

## 2. Ingredientes
- **Grupo** `g`: en el do-file, la celda `grupo` (provincia × etapa). **Período** `t`: `ola` = 1, 2, 3 (2009, 2013, 2018). Las olas no están equiespaciadas (4 y 5 años): los efectos son "por ola".
- **Tratamiento** `D(g,t)`: `d_redes` (binario) o `dosis_a` (años en REDES).
- **Tratamiento de partida** `D(g,1)`: en 2009 todas las celdas tienen 0. Por eso el supuesto de "mismo tratamiento de partida" se cumple para todas y **no hace falta la opción `continuous()`** (que sirve cuando cada grupo parte de un nivel distinto).
- **`F(g)`**: primer período en que el grupo cambia de tratamiento. En nuestros datos, `F = 2` para las celdas que entran en 2013 (cohorte 2013, etapa 1) y `F = 3` para las que entran en 2018.
- **Controles de `g` en el horizonte `ℓ`**: grupos con el mismo tratamiento de partida que **no cambiaron** hasta el período `F(g) − 1 + ℓ`.

## 3. El estimador (efecto de `ℓ` períodos después de entrar)
Para cada grupo `g` que entra y cada `ℓ` posible:

```
DID(g,ℓ) = [ Y(g, F−1+ℓ) − Y(g, F−1) ]  −  [ promedio de Y(c, F−1+ℓ) − Y(c, F−1) sobre los controles c ]
```

`Effect_ℓ` es el promedio de `DID(g,ℓ)` sobre los grupos que entraron, ponderado por tamaño de grupo. Según el paper, estima el efecto de haber estado expuesto a una dosis de tratamiento igual o mayor durante `ℓ` períodos, **frente a seguir con el tratamiento de partida**. Con dosis creciente, es el efecto acumulado del camino de dosis realmente recibido, no el efecto marginal de un año más.

## 4. Qué compara con nuestras tres olas
| Efecto | Quién entra | Cambio de Y que se mide | Controles |
|---|---|---|---|
| `Effect_1`, cohorte 2013 (`F=2`) | Celdas que entran en 2013 | Ola 2 menos ola 1 | Nunca tratadas (`plan_redes == 0`, `grupo_tipo == 4`) y celdas que entran en 2018 (aún no cambiaron en ola 2) |
| `Effect_1`, cohorte 2018 (`F=3`) | Celdas que entran en 2018 | Ola 3 menos ola 2 | Solo nunca tratadas |
| `Effect_2` | Solo cohorte 2013 | Ola 3 menos ola 1 | Solo nunca tratadas (la cohorte 2018 ya cambió en ola 3) |
| `Placebo_1` | Solo cohorte 2018 | Ola 1 menos ola 2 (hacia atrás, antes de entrar) | Nunca tratadas y no cambiadas |

Consecuencias:
- `Effect_1` mezcla dos cohortes; `Effect_2` es solo la cohorte 2013 (la etapa 1). No son comparables entre sí como "efecto que crece".
- El placebo usa únicamente la cohorte 2018: la cohorte 2013 no tiene dos pre-períodos. Es un solo contraste, con poca potencia.
- Los controles son las celdas que **nunca cambian**; incluyen `grupo_tipo == 4` (que entra después de 2018), igual que `csdid` con `nevertreated`.

## 5. Binario contra dosis, y `normalized`
- **Con `d_redes`**: tratamiento 0/1; `Effect_ℓ` es el efecto de haber entrado hace `ℓ` olas.
- **Con `dosis_a`**: el tratamiento cambia de 0 a un valor positivo (años) y sigue subiendo en olas posteriores. El comando compara al grupo contra el escenario "sin REDES"; no impone que el efecto sea lineal en la dosis. Sin `normalized`, el efecto está en unidades del resultado (por ejemplo, mmHg) por haber recibido ese camino de dosis.
- **`normalized`**: según la documentación, reescala el efecto para interpretarlo como el efecto de **una unidad adicional** de tratamiento (acá, un año de exposición), dividiendo por la dosis media acumulada de los grupos que entran (Sección 3.2 del paper; no leí el detalle de la fórmula). Hace falta decidir si esa lectura "por año" es sensata: la dosis casi coincide con la etapa y R3 tiene pocos meses.

## 6. Qué hace el do-file (sección 7 de `05_did_larga_dosis.do`)
1. Descarta las celdas con ingreso a menos de 1 mes de la fecha de campo (`celda_cercana`).
2. Colapsa a `grupo × ola` con medias ponderadas y peso de celda = suma de `ponderador`.
3. Corre `did_multiplegt_dyn y grupo ola d_redes, effects(2) placebo(1) cluster(provincia) weight(w)` y lo mismo con `dosis_a` y `normalized`.

**A verificar**: que las opciones `cluster()` y `weight()` existan con esa sintaxis en la versión de Stata (la búsqueda las confirmó en R, no en Stata); que el comando acepte datos colapsados y no pida los individuales; y cómo trata las celdas con datos faltantes en alguna ola.

## 7. Cómo leer la salida (a verificar)
Por lo que recuerdo, el comando muestra una tabla con `Effect_1`, `Effect_2`, `Placebo_1`, intervalos de confianza, el número de observaciones y de "switchers" por efecto, un efecto total promedio (`Av_tot_eff`) y la prueba conjunta de los placebos. Revisar cuántos grupos aportan a cada efecto: con unas 70 u 80 celdas y unos 24 clusters los efectos con pocas celdas serán ruidosos.

## 8. Qué lo distingue de `csdid` y de `reghdfe`
| | `reghdfe` (dosis) | `csdid` | `did_multiplegt_dyn` |
|---|---|---|---|
| Controles | También otros tratados con distinta dosis | Nunca o aún no tratados | Mismo tratamiento de partida, aún sin cambiar |
| Tratamiento | Continuo, lineal | Binario, por cohorte | Binario o continuo, sin forzar linealidad |
| Dinámica | No (un solo contraste 2009-2018) | Por ola y tiempo relativo | Por horizonte `ℓ` |
| Placebo | No | Pre-períodos | `placebo(#)` |
| Unidad | Persona | Persona | Celda `grupo × ola` (colapsada) |

Con tratamiento binario y absorbente, `csdid` y `did_multiplegt_dyn` buscan estimandos parecidos, pero las ponderaciones al agregar difieren: no esperar números idénticos (a verificar).

## 9. Límites
- 3 olas: `ℓ` máximo 2 y un solo placebo; la cohorte 2013 no tiene pre-tendencias.
- Inferencia con unos 24 clusters; la bootstrap salvaje sigue pendiente.
- Colapsar a celda pierde la variación individual y no permite covariables a nivel persona (se podrían usar medias de celda con `controls()`, que no está implementado).
- La dosis proviene de la fecha de ingreso por provincia y etapa; en Buenos Aires etapa 1 está sobrestimada para La Matanza.
