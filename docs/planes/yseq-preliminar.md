# Plan: yseq preliminar — describir todo TestStand, validarlo, avisar de lo que no se ejecuta

> **Estado:** propuesta, sin decidir. Necesita un ADR antes de construir
> nada (ver Fase 0): cambia un principio del formato.
>
> **Por qué ahora:** hay equipos interesados en el formato `.yseq` como forma de
> **describir** secuencias, aunque todavía no las ejecuten con anvil
> ([docs/documentar-secuencias/](../documentar-secuencias/README.md)). Hoy el
> formato sólo admite lo que el motor sabe ejecutar, así que una secuencia de
> TestStand con un `For`, un `Goto` o un *String Value Test* no se puede
> escribir. Para esos equipos el formato se queda corto antes que el motor.

## Objetivo

Una **versión preliminar del formato yseq** (llamémosla *yseq 0.1*) en la que
se pueda escribir **cualquier secuencia de TestStand** del alcance de
[paridad-teststand.md](../paridad-teststand.md), y que:

1. **`anvil x.yseq --validate` valida al completo**: schema, expresiones,
   variables declaradas, destinos de `Goto`, `Break` fuera de un bucle… con el
   mismo rigor de hoy (fail-fast, `deny_unknown_fields`).
2. **Avisa, construcción por construcción, de lo que el motor no puede
   ejecutar**, con el paso, el campo y por qué.
3. **Sale con `0` si el fichero es válido**, aunque no sea ejecutable. Un
   fichero válido y no ejecutable es un documento correcto.
4. **`anvil x.yseq` (correr) se niega a empezar** si hay algo que no puede
   ejecutar, y lista lo mismo que `--validate`. Ejecutar *alrededor* de un
   `For` que no se entiende daría un veredicto que nadie se ganó
   (ADR-0019).

Lo que **no** es objetivo: ejecutar nada nuevo. Cada construcción que este
plan añade al formato entra como *validada, no ejecutable*. Hacerla ejecutable
es trabajo de motor posterior, y será sólo cambiar su nivel de soporte.

## El cambio de principio

Hasta hoy, el schema es *«un subconjunto estricto que crece de forma
deliberada»* ([formato-de-secuencia.md](../diseno/formato-de-secuencia.md)):
el formato y el motor crecen juntos. Este plan los **separa**. El formato
describe más de lo que el motor ejecuta, y la distancia entre los dos es
explícita, enumerada y comprobada.

Hay que mantener el rigor que justificaba el principio antiguo: ningún campo se
ignora en silencio. Hoy la garantía es *«lo que no conozco, lo rechazo»*. Pasa
a ser *«lo que no conozco, lo rechazo; lo que conozco y no ejecuto, lo digo»*.

## Tres niveles por construcción

Cada campo, tipo de paso y valor de enumeración del formato tiene un nivel:

| Nivel | `--validate` | Correr |
|---|---|---|
| **Ejecutable** | valida | ejecuta |
| **Validado, no ejecutable** | valida y **avisa** | **se niega** antes del primer paso, con la lista |
| **Documental** | valida | ignora (como `comment` hoy) |
| *(no reconocido)* | error de carga | error de carga |

*Documental* es para lo que no cambia la ejecución: el comentario de la
secuencia, el enlace a requisitos, los metadatos del fichero. Eso es
ejecutable desde el primer día, porque no hay nada que ejecutar.

Lo que [paridad-teststand.md](../paridad-teststand.md) marca como **Not
planned** (callbacks, Abort…) **no entra en el formato**: sigue siendo error de
carga, con un mensaje que cita el ADR que lo dejó fuera.

## Fases

### Fase 0 — Decisiones (ADR)

Un ADR, *«yseq describe más de lo que el motor ejecuta»*, que fije:

1. **Los tres niveles** de arriba y el comportamiento de `--validate` y de
   correr.
2. **Versión del formato.** Propuesta: un campo raíz opcional
   `format: yseq/0.1`. Sin él, el fichero se lee como el formato actual. Un
   anvil antiguo rechazará el campo, y eso es correcto: no sabe leer el
   fichero.
3. **Sintaxis de los bloques de control de flujo** (Fase 3). Propuesta:
   **anidados en YAML** (`steps:` hijos), sin pasos `End`. TestStand los
   aplana porque su lista de pasos es plana. En YAML la indentación ya dice
   dónde acaba un bloque, y un `End` sería una segunda forma de decirlo que
   puede contradecir a la primera.
4. **Qué es un tipo de paso.** ADR-0040 dice que `type` dice *cómo se juzga*
   un paso, no qué llama. Muchos pasos de TestStand (*FTP Files*, *Call
   Executable*, los de base de datos…) son, según la propia tabla de paridad,
   *«an executor can do this»*. Propuesta: **no se convierten en tipos**, sino
   en `action`/`pass_fail` contra un módulo; la guía documenta la
   equivalencia. Sólo son tipos nuevos los que el motor tendría que entender:
   control de flujo, juicios nuevos y sincronización.
5. **Idioma de las claves**: inglés, como el resto del schema actual.

Criterio de cierre: ADR aceptado y
[formato-de-secuencia.md](../diseno/formato-de-secuencia.md) actualizado con el
principio nuevo.

### Fase 1 — Infraestructura de soporte (sin construcciones nuevas)

Es la base para todo lo demás, y se puede probar sin añadir nada al formato.

- **Nivel de soporte en el modelo.** El cargador produce, junto a la
  `DefinicionSecuencia`, una lista de `NoEjecutable { secuencia, paso, campo,
  motivo }`. El motor la consulta al empezar y se niega si no está vacía.
- **`--validate` la imprime** como `aviso:` (que, como los avisos de hoy,
  salen aunque haya `--quiet`) y cierra con un resumen: *«'x' válida (12
  pasos); 3 construcciones no ejecutables»*.
- **`--validate --json`**: el mismo resultado como datos, para el editor y
  para CI de terceros.
- **JSON Schema publicado** del formato (generado desde los `struct` del
  cargador, p. ej. con `schemars`, y comprobado en CI). Para quien usa yseq sin
  anvil, es lo que más vale: un VS Code con la extensión YAML valida y
  autocompleta sin instalar nada. Hoy está en *Out-of-scope* de
  formato-de-secuencia.md (*«post-MVP, cuando el contrato se estabilice»*). Este
  plan lo adelanta, con la etiqueta *preliminar*.
- **Un cuarto estado en `editor/src/paridad.mjs`**: *«In the format, not run»*.
  La tabla de paridad se genera de ahí, así que el documento y el editor no se
  pueden contradecir.
- **Una prueba que ata los tres**: toda construcción *validada, no ejecutable*
  del cargador tiene su fila en `paridad.mjs`, y al revés.

Criterio de cierre: una construcción de prueba marcada como no ejecutable
valida con aviso, se niega a correr y aparece en la tabla.

### Fase 2 — Documentación y opciones de paso (lo más pedido, lo más plano)

Son campos planos, sin estructura nueva. Primero lo documental:

| TestStand | yseq 0.1 (propuesta) | Nivel |
|---|---|---|
| Sequence Comment | `comment` a nivel de secuencia | documental |
| Requirements (paso y secuencia) | `requirements: [REQ-001, …]` | documental |
| Propiedades del fichero (autor, versión…) | `metadata:` mapa libre texto→texto | documental |

`metadata:` es el único mapa libre del formato, y es lo que permite borrar la
«cabecera con `@etiquetas`» en comentarios de la guía documental. Que sea
libre es deliberado: lo que va dentro no lo lee nadie más que una persona.

Después, las opciones del paso:

| TestStand | yseq 0.1 (propuesta) | Nivel |
|---|---|---|
| Run Mode ▸ Skip | `disable: true` (existe) | ejecutable |
| Run Mode ▸ Force Pass / Force Fail | `run_mode: force_pass \| force_fail` | no ejecutable |
| Record Results | `record_results: false` | no ejecutable |
| Step Failure Causes Sequence Failure | `failure_fails_sequence: false` | no ejecutable |
| Ignore Run-Time Errors | `ignore_runtime_errors: true` | no ejecutable |
| Pre-Expression | `pre_expression:` | no ejecutable |
| Post-Expression | `assign:` (existe) / `post_expression:` | ejecutable / no ejecutable |
| Status Expression | `status_expression:` | no ejecutable |
| Looping (Fixed, While, Do While, Pass/Fail count) | `loop: { kind: fixed, count: 5 }` … | no ejecutable |
| Post Actions (On Pass / On Fail) | `on_pass:` / `on_fail:` `{ goto: <paso> \| terminate \| call: <seq> }` | no ejecutable |
| Additional Results | `additional_results: { nombre: '${expr}' }` | no ejecutable |

Lo que se valida aunque no se ejecute: las expresiones parsean, las variables
existen, un `goto` nombra un paso de la misma fase, un `loop` trae los campos
de su `kind` y no otros, y un `on_fail` no se contradice con
`pause_on_fail`.

`loop` y `retries` conviven, y [issue #76](https://github.com/anlaco/anvil/issues/76)
pregunta cómo. El ADR tiene que decidir si un paso puede llevar los dos. Mi
propuesta: no, error de carga, hasta que #76 se resuelva.

### Fase 3 — Control de flujo

| TestStand | yseq 0.1 (propuesta) |
|---|---|
| If / Else If / Else | `type: if`, `condition`, `steps:`, `else_if: [{condition, steps}]`, `else: [steps]` |
| For | `type: for`, `variable: locals.i`, `from`, `to`, `step`, `steps:` |
| For Each | `type: for_each`, `variable: locals.x`, `in: locals.lista`, `steps:` |
| While / Do While | `type: while` / `do_while`, `condition`, `steps:` |
| Break / Continue | `type: break` / `continue` |
| Select / Case | `type: select`, `value`, `cases: [{equals, steps}]`, `default: [steps]` |
| Label / Goto | `type: label` / `type: goto`, `target: <label>` |
| End | no existe: lo dice la indentación (Fase 0, punto 3) |

Todos **no ejecutables**. Validación:

- condiciones y límites del bucle parsean y son expresiones válidas;
- la variable del bucle está declarada en `locals` y no es un `parameter`;
- `break`/`continue` sólo dentro de un bucle;
- `goto` sólo a un `label` de la misma fase y la misma secuencia; dos labels
  con el mismo nombre es error;
- `case` con valores repetidos es error;
- los pasos de dentro de un bloque se validan exactamente igual que los de
  fuera (es recursivo).

Esto resuelve el caso del `for` dentro de un `for` sin desenrollar. Hoy, la
forma desenrollada tropieza con algo que hay que arreglar aquí mismo: **una
subsecuencia inline no puede llamar a otra inline**, aunque
formato-de-secuencia.md dice que son invocables *«desde cualquier secuencia de
este archivo»*. El código busca sólo en la secuencia que contiene el paso.
Una de las dos cosas está mal, y hay que decidir cuál antes de escribir la
especificación.

### Fase 4 — Tipos y variables

`For Each` y *Multiple Numeric Limit* necesitan listas, que hoy no existen.

| TestStand | yseq 0.1 (propuesta) | Nivel |
|---|---|---|
| Arrays | `[1, 2, 3]` en `locals`; tipo del elemento por el primer escalar, todos iguales | no ejecutable |
| Containers | `{ type: container, fields: {…} }` | no ejecutable |
| Tipos con nombre (Custom Data Types) | `types:` a nivel de fichero, y `{ type: <nombre> }` | no ejecutable |
| StationGlobals | `station_globals:` (sólo se declaran: el valor es de la estación) | no ejecutable |
| Parámetro by value / by reference | `parameters: { canal: { value: 0, by: value } }` | no ejecutable (by reference sí lo es) |
| Valor por defecto de un parámetro | mismo `value` | no ejecutable |

La regla de que la forma larga sólo existe cuando el escalar no basta (como
`type: reference`, ADR-0022) se mantiene: un número se sigue escribiendo como
un número.

El motor de expresiones (`crates/expr`) tiene que **parsear** índices
(`locals.lista[2]`) y campos (`locals.dut.serie`), aunque no los evalúe. Es la
única fase que toca otro crate además del cargador.

### Fase 5 — Tipos de paso que faltan

| TestStand | yseq 0.1 (propuesta) | Nivel |
|---|---|---|
| String Value Test | `type: string_value`, `expected`, `comparison: exact \| ignore_case` | no ejecutable |
| Multiple Numeric Limit | `type: multi_numeric_limit`, `measurements: [{ name, value, limit }]` | no ejecutable |
| Message Popup | `type: message_popup`, `message`, `buttons`, `assign` del botón | no ejecutable |
| Wait | `type: wait`, `seconds` | no ejecutable |
| Lock, Rendezvous, Queue, Notification, Semaphore, Batch… | `type: sync`, `kind: lock \| …`, campos por `kind` | no ejecutable |
| Call Executable, FTP Files, Database, Data Streams | `action` contra un módulo (Fase 0, punto 4): **guía, no tipo** | ejecutable si existe el módulo |
| Property Loader | `--limits` (existe, *Done another way*) | ejecutable |
| IO Configuration | se aplaza: la tabla de paridad aún no ha inventariado sus pasos | — |

La familia de sincronización es la de menos valor para un equipo que
documenta (anvil corre un UUT cada vez) y la más difícil de diseñar bien. Va la
última, y es la primera candidata a recortar.

### Fase 6 — Opciones del Sequence Call

| TestStand | yseq 0.1 (propuesta) | Nivel |
|---|---|---|
| Use New Thread / New Execution | `run: new_thread \| new_execution` | no ejecutable |
| Remote computer | se rechaza: lo cubre un ejecutor remoto | — |
| Parámetros by value / by reference | Fase 4 | — |

### Fase 7 — Especificación, corpus y guía

Es lo que se entrega a la gente interesada en el formato:

- **`docs/yseq/especificacion.md`**: la referencia normativa de *yseq 0.1
  preliminar*. Cada construcción con su sintaxis, sus reglas de validación, su
  nivel, y el nombre de TestStand al que corresponde. Es distinta de
  formato-de-secuencia.md, que es diseño interno.
- **Corpus de referencia**: un `.yseq` por cada fila de la tabla de paridad
  que entra en el formato, en `docs/yseq/corpus/`. En CI, cada uno valida y
  avisa exactamente de lo esperado. Es la prueba de que se puede *«definir una
  secuencia completa de TestStand»*: si una fila no tiene ejemplo, no está
  cubierta.
- **Una secuencia grande de prueba** que mezcle todo, al estilo de una
  secuencia de producción real.
- **Actualizar [documentar-secuencias/](../documentar-secuencias/README.md)**:
  la cabecera de comentarios pasa a `metadata:`, y la limitación de los bucles
  desaparece.

## Orden y tamaño

| Fase | Depende de | Tamaño relativo | Valor para quien documenta |
|---|---|---|---|
| 0 Decisiones | — | S | — (desbloquea todo) |
| 1 Infraestructura + JSON Schema | 0 | M | alto (validar sin anvil) |
| 2 Documentación y opciones | 1 | M | **muy alto** |
| 3 Control de flujo | 1 | L | **muy alto** |
| 4 Tipos y variables | 1 | L | medio (lo exigen 3 y 5) |
| 5 Tipos de paso | 4 | M (L con sincronización) | alto, salvo sincronización |
| 6 Sequence Call | 4 | S | bajo |
| 7 Especificación y corpus | 2–6 | M | **muy alto** |

Una versión preliminar útil se puede publicar tras **0 + 1 + 2 + 3 + 7
parcial**. Con eso, un equipo puede escribir casi cualquier secuencia que haga
en TestStand, salvo listas, sincronización y los tipos de paso raros.

## Riesgos

- **Crecer sin ejecutar envejece mal.** Una sintaxis que nadie ejecuta puede
  estar mal diseñada y no notarse. Para mitigarlo, cada construcción lleva en
  la especificación la semántica que tendrá al ejecutarse, no sólo la sintaxis.
  Lo preliminar se puede romper en 0.2, y la especificación lo dice en la
  primera línea.
- **Reproducir los defectos de TestStand.** El formato copia *qué* se puede
  describir, no *cómo* lo modela TestStand (ver los bloques sin `End`, o los
  tipos de paso que son módulos). Cada desviación se anota en la
  especificación.
- **Todo lo que se afirma de TestStand es de segunda mano**, como en la tabla
  de paridad: leído de la documentación de NI, no probado en TestStand.
- **El editor.** Edita el YAML en su sitio (`editor/src/document.mjs`, con
  `parseDocument`), así que no pierde lo que no entiende. Pero tampoco lo
  enseña. Mostrar las construcciones nuevas en la vista de pasos queda **fuera**
  de este plan; la vista de texto basta.

## Fuera de alcance

- Ejecutar cualquier construcción nueva.
- Importar ficheros `.seq` de TestStand. Sería la prueba definitiva de
  cobertura, pero el formato de NI es propietario y el corpus de la Fase 7
  cubre lo mismo a mano.
- Lo marcado *Not planned* en la tabla de paridad.
- Mostrar las construcciones nuevas en la vista de pasos del editor.
