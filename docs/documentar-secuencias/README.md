# Describir secuencias con el formato anvil (borrador)

Esta guía es para equipos que quieren **describir y compartir** sus
secuencias de test con el formato de anvil, las ejecuten con anvil o no. Lo
que describe es el **borrador del estándar**: va por delante de lo que anvil
sabe hacer hoy, y anvil lo irá alcanzando.

En esta carpeta:

| Fichero | Para qué |
|---|---|
| [`plantilla.yaml`](plantilla.yaml) | Punto de partida: cópialo y rellénalo. |
| `README.md` | Esta guía. |

## `.yaml` o `.yseq`: qué dice la extensión

| Extensión | Significa |
|---|---|
| **`.yaml`** | **Borrador.** Sigue esta guía, y puede usar construcciones que todavía no son estándar ni las soporta anvil. |
| **`.yseq`** | **Estándar.** Sólo usa lo que anvil soporta, y `anvil x.yseq --validate` lo da por bueno. |

Las secuencias que escribáis con esta guía van en **`.yaml`**. Lo que el
borrador propone se irá incorporando a `.yseq`, y al hacerlo **puede cambiar o
desaparecer**: es preliminar. Cuando algo cambie, se dirá aquí.

## Qué marca cada construcción

Cada construcción de esta guía lleva una de dos marcas:

- **[anvil]**: anvil ya la valida hoy.
- **[borrador]**: propuesta del estándar. **Anvil todavía la rechaza**: si un
  fichero la usa, `anvil x.yaml --validate` dirá «campo desconocido» o «tipo
  inválido». Eso **no** significa que el fichero esté mal escrito: significa
  que anvil aún no ha llegado ahí.

Si necesitáis que anvil valide un fichero hoy, usad sólo lo marcado **[anvil]**.

## La regla que no se puede saltar

**No inventes campos.** Usa sólo los campos de esta guía, escritos como aquí.
Un campo que no está en la guía no lo entenderá ni anvil ni el estándar, y el
fichero tendrá que limpiarse a mano. Si os falta algo, pedidlo: es como
crece el borrador.

Lo que no tenga campo propio va en el **`comment`** del paso **[anvil]**, o en
comentarios YAML (líneas que empiezan por `#`).

## La idea en una frase

Una secuencia es un fichero de texto (YAML) que dice **qué pasos se hacen, en
qué orden, quién hace cada uno y cómo se decide si ha pasado**. No dice *cómo*
se hace cada paso por dentro: eso es código, y para describir la secuencia no
hace falta que exista.

## Estructura del fichero

```yaml
name: fuente_12v          # nombre de la secuencia (sin espacios)       [anvil]
description: ...          # qué prueba y por qué                        [borrador]
requirements: [...]       # requisitos que cubre                        [borrador]
metadata: {...}           # producto, documento, autor, estado…         [borrador]
executors: [...]          # quién hace el trabajo                       [anvil]
file_globals: {...}       # constantes (opcional)                       [anvil]
locals: {...}             # valores que se rellenan al probar (opcional) [anvil]
setup:   [...]            # preparar el banco (opcional)                [anvil]
main:    [...]            # las medidas (obligatorio)                   [anvil]
cleanup: [...]            # dejar el banco seguro (opcional, siempre)   [anvil]
```

### Las tres fases [anvil]

| Fase | Qué va | Comportamiento |
|---|---|---|
| `setup` | Colocar la placa, encender fuentes, conectar instrumentos | Si falla, `main` no se ejecuta |
| `main` | Las medidas y comprobaciones | Es lo que da el veredicto |
| `cleanup` | Apagar, desconectar, retirar | Se ejecuta **siempre**, aunque algo falle |

Pensad en `cleanup` como "lo que hay que hacer para que el banco quede seguro
aunque la prueba se haya cortado a la mitad".

### Documentación de la secuencia [borrador]

```yaml
name: tp0123_fuente_12v
description: >-
  Prueba funcional de la fuente de 12 V: arranque, regulación y LED.
requirements: [REQ-001, REQ-002, REQ-003]
metadata:
  producto: PSU-12V
  revision_hw: C
  documento: TP-0123 rev B
  autor: Equipo de test
  fecha: 2026-11-25
  estado: borrador        # borrador | revisado | aprobado
```

- `description`: texto libre. Vale también dentro de una subsecuencia.
- `requirements`: lista de identificadores. Vale en la secuencia **y en cada
  paso**; en un paso, son los requisitos que ese paso prueba.
- `metadata`: sólo en la secuencia principal. Es un mapa de **texto a texto**,
  y es el único sitio donde las claves son libres: lo lee una persona, no
  anvil. Las de arriba son las recomendadas.

### Ejecutores: quién hace cada paso [anvil]

Un ejecutor es un "departamento": un instrumento, un utillaje, una aplicación.
Declarad uno por cada cosa que actúa en la prueba:

```yaml
executors:
  - { name: fuente, type: grpc, host: 127.0.0.1, port: 9101 }  # Keysight E36312A
  - { name: dmm,    type: grpc, host: 127.0.0.1, port: 9102 }  # Keithley DMM6500
```

- `type` es siempre `grpc`.
- `host` y `port` son obligatorios. Si aún no hay nada detrás, dejad
  `127.0.0.1` y un puerto distinto por ejecutor: es una dirección de relleno.
- El modelo concreto del instrumento va en un comentario.

Lo que pregunta al operador no es un ejecutor: es un `message_popup` (más
abajo).

### Pasos [anvil]

Cada paso tiene como mínimo `name` y `type`:

```yaml
- name: Medir tensión de salida        # lo que lee una persona
  type: numeric_limit                  # cómo se juzga
  module: dmm/medir_tension_dc         # qué función haría el trabajo
  executor: dmm                        # quién la hace (uno de `executors`)
  inputs: { punto: TP3, rango: 20 }    # parámetros de esa función
  limit: { comparison: GELE, low: 4.75, high: 5.25, units: V }
  comment: 5 V en TP3 respecto a GND. Tolerancia ±5 %.
```

- **`name`**: cómo se llama el paso en el informe. Puede llevar espacios y
  acentos. Que sea único dentro de la secuencia.
- **`module`**: el nombre de la función que lo haría, con la forma
  `ejecutor/verbo_objeto` (`dmm/medir_tension_dc`, `fuente/encender`). No tiene
  que existir todavía; es el contrato que alguien implementará después.
  Reutilizad el mismo `module` cuando sea la misma operación con otros
  `inputs`.
- **`executor`**: obligatorio en todo paso con `module`.
- **`inputs`**: los parámetros de la función. El tipo es el que se escribe:
  `canal: 2` es un número, `canal: "2"` es texto.
- **`comment`**: el texto para personas.
- **`requirements`** **[borrador]**: los requisitos que prueba el paso.

### Tipos de paso

| `type` | TestStand | Cuándo usarlo | Estado |
|---|---|---|---|
| `action` | Action | Hacer algo sin juzgarlo: encender, conectar | [anvil] |
| `numeric_limit` | Numeric Limit Test | Medir un número y compararlo con límites | [anvil] |
| `pass_fail` | Pass/Fail Test | Sí/no: lo dice la función, o una condición | [anvil] |
| `statement` | Statement | Cálculo interno sobre variables | [anvil] |
| `sequence_call` | Sequence Call | Llamar a otra secuencia | [anvil] |
| `string_value` | String Value Test | Comparar un texto con el esperado | [borrador] |
| `multi_numeric_limit` | Multiple Numeric Limit Test | Varias medidas con sus límites en un paso | [borrador] |
| `message_popup` | Message Popup | Avisar o preguntar al operador | [borrador] |
| `if`, `for`, `while`… | Flow Control | Ver [Control de flujo](#control-de-flujo-borrador) | [borrador] |

Qué necesita cada uno de los **[anvil]**:

| `type` | Necesita |
|---|---|
| `action` | `module` |
| `numeric_limit` | `limit`, y `module`, `value` o los dos |
| `pass_fail` | `module`, `condition` o los dos |
| `statement` | `statement` |
| `sequence_call` | `sequence` |

### Límites [anvil]

Se usan los códigos de comparación de TestStand. Escribid siempre `units`:

| `comparison` | Significa | Campos |
|---|---|---|
| `GELE` | `low ≤ x ≤ high` (el habitual) | `low`, `high` |
| `GTLT` | `low < x < high` | `low`, `high` |
| `GELT`, `GTLE` | mezclas de los anteriores | `low`, `high` |
| `LTGT`, `LEGE`, … | fuera del rango | `low`, `high` |
| `GE`, `GT`, `LE`, `LT` | un solo límite | `low` |
| `EQ`, `NE` | igual / distinto | `low` |
| `EQT` | nominal con tolerancia | `nominal`, `lower`, `upper`, `threshold` (`percent`, `ppm` o `delta`) |
| `none` | se registra el valor, no se juzga | — |

```yaml
limit: { comparison: GELE, low: 4.75, high: 5.25, units: V }
limit: { comparison: LE, low: 0.150, units: A }                       # consumo máximo
limit: { comparison: EQT, nominal: 5.0, lower: 5, upper: 5, threshold: percent, units: V }
```

Los códigos van en mayúsculas, salvo `none`.

#### Límites como expresiones [borrador]

En vez de un número, `low`, `high`, `nominal`, `lower` y `upper` pueden ser
una expresión entre `${...}`. Sirve para que los límites vivan en un solo
sitio, o dependan de la variante:

```yaml
file_globals:
  v5_min: 4.75
  v5_max: 5.25

main:
  - name: Medir 5 V
    type: numeric_limit
    module: dmm/medir_tension_dc
    executor: dmm
    limit: { comparison: GELE, low: '${file_globals.v5_min}', high: '${file_globals.v5_max}', units: V }
```

La expresión sólo puede leer variables declaradas. Para cambiar límites por
lote **sin tocar la secuencia**, anvil ya tiene un fichero de límites aparte
(`--limits`), que no es parte de esta guía.

### String Value Test [borrador]

Compara un texto con el esperado: número de serie, versión de firmware,
respuesta de un comando.

```yaml
- name: Versión de firmware
  type: string_value
  module: placa/leer_version
  executor: placa
  value: '${result.outputs.version}'
  expected: "1.4.2"
  comparison: exact          # exact | ignore_case
```

- `value`: la expresión con el texto que se juzga. Con `module`, puede leer lo
  que devuelve (`result.outputs.<nombre>`); sin `module`, lee variables.
- `expected`: el texto esperado, o una expresión `${...}`.
- `comparison`: `exact` (por defecto) o `ignore_case`.

### Multiple Numeric Limit [borrador]

Varias medidas, cada una con su límite, en un solo paso. El paso pasa si
pasan todas.

```yaml
- name: Raíles de alimentación
  type: multi_numeric_limit
  module: dmm/medir_railes
  executor: dmm
  measurements:
    - name: 3V3
      value: '${result.outputs.v3v3}'
      limit: { comparison: GELE, low: 3.135, high: 3.465, units: V }
    - name: 1V8
      value: '${result.outputs.v1v8}'
      limit: { comparison: GELE, low: 1.71, high: 1.89, units: V }
```

- Cada medida tiene `name`, `value` y `limit`; los nombres no se repiten.
- `value` es como en `string_value`: con `module` lee lo que devuelve, sin él
  lee variables.

### Message Popup: el operador [borrador]

Muestra un mensaje al operador y espera a que pulse un botón.

```yaml
- name: Preguntar por el LED
  type: message_popup
  title: Inspección visual             # opcional
  message: ¿Está el LED D4 encendido en verde?
  buttons: [Sí, No]                    # opcional; por defecto [OK]
  timeout: 60                          # opcional, segundos
  assign: { respuesta: '${result.button}' }

- name: LED de encendido correcto
  type: pass_fail
  condition: 'locals.respuesta == "Sí"'
```

- El popup **no juzga**: como un `action`, sólo pregunta. Para decidir con la
  respuesta, un `pass_fail` detrás que la lea.
- `result.button` es el **texto** del botón pulsado. Con `input: true`, el
  operador puede además escribir, y lo escrito está en `result.response`.
- Si vence el `timeout`, `result.button` vale `""`.

### Pasos manuales sin respuesta

Lo que sólo hay que hacer (colocar la placa, cerrar la tapa) también es un
`message_popup`, con `buttons: [OK]`.

### Repetir un paso: `loop` [borrador]

Repite **un** paso. Para repetir varios, un bloque `for` o `while`.

```yaml
- name: Medir rizado
  type: numeric_limit
  module: osc/medir_rizado
  executor: osc
  limit: { comparison: LE, low: 0.05, units: V }
  loop: { kind: fixed, count: 10, min_passes: 10 }
```

| `kind` | Repite | Campos | El paso pasa si |
|---|---|---|---|
| `fixed` | `count` veces | `count`, `min_passes` (por defecto `count`) | pasan al menos `min_passes` |
| `while` | mientras `condition`, mirando antes de cada vuelta | `condition`, `max` | pasan todas |
| `do_while` | igual, pero mirando después: al menos una vez | `condition`, `max` | pasan todas |
| `until_pass` | hasta que pase, como mucho `max` veces | `max` | pasa una |

- `variable: locals.i` (opcional) guarda el número de vuelta, empezando en 1.
- `max` es obligatorio en `while`, `do_while` y `until_pass`: un bucle sin
  tope puede no acabar nunca.
- `loop` y `retries` no se combinan en el mismo paso.

### Qué pasa después de un paso: `on_pass` / `on_fail` [borrador]

Por defecto, tras un paso se sigue con el siguiente. Se puede cambiar:

```yaml
- name: Comprobar conexión
  type: pass_fail
  module: placa/ping
  executor: placa
  on_fail: terminate                   # para la prueba (cleanup corre igual)

- name: Medir consumo en reposo
  type: numeric_limit
  module: dmm/medir_corriente
  executor: dmm
  limit: { comparison: LE, low: 0.010, units: A }
  on_fail: { goto: Diagnóstico de consumo }

- name: Medir temperatura (informativo)
  type: numeric_limit
  module: placa/leer_temperatura
  executor: placa
  limit: { comparison: LE, low: 60, units: degC }
  failure_fails_sequence: false        # se registra, pero no tumba la prueba
```

| Acción | Hace |
|---|---|
| `next` | sigue con el siguiente (por defecto) |
| `terminate` | para la prueba; `cleanup` se ejecuta igualmente |
| `{ goto: <name> }` | salta a otro paso de la misma fase, por su `name` |
| `{ call: <secuencia> }` | llama a una secuencia y después sigue |

- `failure_fails_sequence: false` (TestStand: *Step Failure Causes Sequence
  Failure*, desmarcado): el paso puede fallar sin que falle la secuencia.
- `on_fail` no se combina con `pause_on_fail` **[anvil]**, que ya hace algo
  parecido: parar la fase si el paso falla.

### Variables [anvil]

Sólo hacen falta si un valor se guarda y se usa después. Toda variable que se
lea tiene que estar declarada:

```yaml
file_globals:
  tension_nominal: 12.0      # constante del documento

locals:
  v_salida: 0.0              # se rellena durante la prueba

main:
  - name: Medir salida
    type: numeric_limit
    module: dmm/medir_tension_dc
    executor: dmm
    limit: { comparison: GELE, low: 4.75, high: 5.25, units: V }
    assign:
      v_salida: '${result.measured_value}'     # guarda lo medido

  - name: Salida coherente
    type: pass_fail
    condition: 'locals.v_salida < file_globals.tension_nominal'
```

El tipo sale del valor: `0.0` es un número, `""` texto, `false` booleano. Si
no os hace falta, no declaréis variables.

### Subsecuencias: no repetir bloques [anvil]

Si un bloque se repite (medir cada raíl de alimentación, por ejemplo), sacadlo
a su propio fichero y llamadlo:

```yaml
- name: Medir raíl de 3V3
  type: sequence_call
  sequence: medir_rail.yaml          # path relativo a este fichero
  args: { canal: locals.canal_3v3 }
```

El fichero llamado declara lo que recibe en `parameters:` (aquí,
`parameters: { canal: 0 }`) y lo lee como `${parameters.canal}`. La tabla
`executors:` sólo va en la secuencia principal; el fichero llamado usa los
mismos nombres sin volver a declararlos. Ver
[`ejemplos/subsecuencia.yseq`](../../ejemplos/subsecuencia.yseq).

## Control de flujo [borrador]

Los bloques son pasos con `type` propio. Los pasos de dentro van en `steps:`,
indentados: **no hay paso `End`**, el bloque acaba donde acaba la
indentación. Como cualquier paso, todos llevan `name`, y admiten `comment`,
`disable` y `precondition`; nada más que lo de su tabla.

| `type` | TestStand | Campos |
|---|---|---|
| `if` | If / Else If / Else | `condition`, `steps`, y opcionales `else_if: [{condition, steps}]` y `else` |
| `for` | For | `variable`, `from`, `to` (incluido), `by` (opcional, 1 por defecto), `steps` |
| `for_each` | For Each | `variable`, `in` (una lista `[...]` o una expresión), `steps` |
| `while` | While | `condition`, `steps` |
| `do_while` | Do While | `condition`, `steps` (el cuerpo corre al menos una vez) |
| `break` / `continue` | Break / Continue | nada; sólo dentro de un bucle |
| `select` | Select / Case | `value`, `cases: [{equals, steps}]`, y opcional `default` |
| `label` | Label | nada; el `name` es la etiqueta |
| `goto` | Goto | `target`: el `name` de un `label` de la misma fase |

Reglas:

- La `variable` de un `for` o `for_each` se escribe `locals.x` y tiene que
  estar declarada en `locals:`.
- Las condiciones y los límites son expresiones, como en `precondition`, y
  sólo pueden leer variables declaradas.
- `break` y `continue` fuera de un bucle son error.
- Un `goto` sólo salta a un `label` de la misma fase (`setup`, `main` o
  `cleanup`) de la misma secuencia; dos `label` con el mismo nombre son error.
- `equals` es un valor o una lista de valores (`equals: [1, 2]`); un valor
  repetido entre casos es error.
- Los pasos de dentro de un bloque siguen las mismas reglas que los de fuera.

### If / Else If / Else

```yaml
- name: Según variante
  type: if
  condition: 'file_globals.variante == "12V"'
  steps:
    - name: Medir salida 12 V
      type: numeric_limit
      module: dmm/medir_tension_dc
      executor: dmm
      limit: { comparison: GELE, low: 11.4, high: 12.6, units: V }
  else_if:
    - condition: 'file_globals.variante == "24V"'
      steps:
        - name: Medir salida 24 V
          type: numeric_limit
          module: dmm/medir_tension_dc
          executor: dmm
          limit: { comparison: GELE, low: 22.8, high: 25.2, units: V }
  else:
    - name: Variante desconocida
      type: pass_fail
      condition: 'false'
```

### For dentro de otro for

```yaml
locals:
  canal: 0
  tension: 0.0

main:
  - name: Barrido de canales
    type: for
    variable: locals.canal
    from: 1
    to: 4
    steps:
      - name: Barrido de tensiones
        type: for_each
        variable: locals.tension
        in: [3.3, 5.0, 12.0]
        steps:
          - name: Medir canal
            type: numeric_limit
            module: dmm/medir_tension_dc
            executor: dmm
            inputs: { canal: '${locals.canal}', consigna: '${locals.tension}' }
            limit: { comparison: none }
```

### While, Break y Select

```yaml
- name: Esperar arranque
  type: while
  condition: 'locals.intentos < 10'
  steps:
    - name: Leer estado
      type: action
      module: placa/leer_estado
      executor: placa
      assign: { listo: '${result.outputs.listo}' }
    - name: Ya arrancó
      type: if
      condition: 'locals.listo'
      steps:
        - name: Salir
          type: break
    - name: Contar intento
      type: statement
      statement: 'locals.intentos = locals.intentos + 1'

- name: Según modo
  type: select
  value: 'locals.modo'
  cases:
    - equals: 1
      steps:
        - name: Modo rápido
          type: action
          module: placa/modo_rapido
          executor: placa
    - equals: [2, 3]
      steps:
        - name: Modo completo
          type: action
          module: placa/modo_completo
          executor: placa
  default:
    - name: Modo no soportado
      type: pass_fail
      condition: 'false'
```

### Si anvil tiene que validarlo hoy: desenrollar

Un fichero que tenga que pasar `anvil --validate` hoy no puede usar bloques.
Repetid el cuerpo del bucle con subsecuencias: una por bucle, llamada una vez
por vuelta. Si eso se hace largo, escribid el cuerpo una vez y describid el
barrido en su `comment` («repetir para canales 1–4 y tensiones 3,3 / 5 / 12 V»).

## Comprobar el fichero

**Que sea YAML correcto**: cualquier editor con resaltado YAML lo marca. VS
Code con la extensión *YAML* de Red Hat lo hace al escribir.

**Que anvil lo acepte**: si tenéis anvil instalado,

```bash
anvil mi_secuencia.yaml --validate
```

comprueba el fichero **sin banco ni instrumentos**. Termina con código `0` y
`'<nombre>' válida` si está bien; si no, dice qué falla y en qué paso.

Mientras el fichero use algo **[borrador]**, anvil lo rechazará por eso. Para
distinguir un error de verdad de un «anvil aún no lo soporta», mirad el campo
que cita el mensaje: si está en esta guía con la marca **[borrador]**, es lo
segundo.

## Convenciones recomendadas

- **Un fichero por procedimiento de test**, con el mismo nombre que el
  documento (`tp0123_fuente_12v.yaml`).
- **Requisitos en `requirements`**, en la secuencia y en cada paso de medida.
  Así `grep REQ-001` encuentra dónde se prueba.
- **`module` en minúsculas**, `ejecutor/verbo_objeto`, siempre en el mismo
  idioma dentro del equipo.
- **Los límites, siempre en la secuencia y con unidades**: es la parte del
  documento que más vale.
- **Versionad los ficheros en git**: son texto, y el cambio de un límite se ve
  en un diff.

## Errores típicos

| Mensaje de anvil | Causa |
|---|---|
| `campo desconocido 'X'` | Si `X` está en esta guía como **[borrador]**, anvil aún no lo soporta. Si no, es una errata o un campo inventado. |
| `tipo 'X' inválido` | Igual: un tipo **[borrador]** (`if`, `message_popup`…) o una errata. |
| paso sin `type` | Todo paso necesita `type`; no hay valor por defecto. |
| paso sin `executor` | Todo paso con `module` necesita `executor`. |
| `numeric_limit` sin `limit` | Una medida numérica tiene que tener límites (o `comparison: none`). |
| variable no declarada | Se lee `locals.x` sin haberla puesto en `locals:`. |
| `sequence: hija` no existe | Sin `/` ni extensión, se lee como nombre de subsecuencia interna. Escribid `hija.yaml`. |

## Más información

- Formato que anvil soporta hoy: [`docs/diseno/formato-de-secuencia.md`](../diseno/formato-de-secuencia.md)
- Plan para que anvil alcance el borrador: [`docs/planes/yseq-preliminar.md`](../planes/yseq-preliminar.md)
- Ejemplos ejecutables: [`ejemplos/`](../../ejemplos/) y el libro, [`docs/book/`](../book/)
