# Documentar secuencias con el formato anvil

Esta guía es para equipos que quieren **describir** sus secuencias de test con
el formato de anvil sin ejecutarlas todavía. El fichero sirve hoy como
documentación y, si algún día se usa anvil, sirve como secuencia sin
reescribirla.

En esta carpeta:

| Fichero | Para qué |
|---|---|
| [`plantilla.yseq`](plantilla.yseq) | Punto de partida: cópialo y rellénalo. |
| `README.md` | Esta guía. |

## La idea en una frase

Una secuencia anvil es un fichero de texto (YAML, extensión `.yseq`) que dice
**qué pasos se hacen, en qué orden, quién hace cada uno y cómo se decide si ha
pasado**. No dice *cómo* se hace cada paso por dentro: eso es código, y en una
secuencia documental no hace falta que exista.

## La única regla que no se puede saltar

**No inventes campos.** anvil rechaza cualquier campo que no conozca. Si
añades `description:`, `requisito:` o `autor:`, el fichero deja de ser una
secuencia válida y el día que lo queráis ejecutar habrá que limpiarlo.

Lo que anvil no tiene como campo va de una de estas dos formas:

- **En comentarios YAML** (líneas que empiezan por `#`). La cabecera de la
  plantilla usa etiquetas fijas (`@producto:`, `@requisitos:`, …) para que se
  puedan buscar con `grep -r "@requisitos"`.
- **En el campo `comment` de cada paso**: texto libre que anvil guarda y
  muestra, pero nunca usa para decidir nada. Aquí va el procedimiento, el punto
  de medida, el requisito que cubre.

## Estructura del fichero

```yaml
name: fuente_12v          # nombre de la secuencia (sin espacios)
executors: [...]          # quién hace el trabajo
file_globals: {...}       # constantes (opcional)
locals: {...}             # valores que se rellenan al probar (opcional)
setup:   [...]            # preparar el banco (opcional)
main:    [...]            # las medidas (obligatorio)
cleanup: [...]            # dejar el banco seguro (opcional, se ejecuta siempre)
```

### Las tres fases

| Fase | Qué va | Comportamiento |
|---|---|---|
| `setup` | Colocar la placa, encender fuentes, conectar instrumentos | Si falla, `main` no se ejecuta |
| `main` | Las medidas y comprobaciones | Es lo que da el veredicto |
| `cleanup` | Apagar, desconectar, retirar | Se ejecuta **siempre**, aunque algo falle |

Pensad en `cleanup` como "lo que hay que hacer para que el banco quede seguro
aunque la prueba se haya cortado a la mitad".

### Ejecutores: quién hace cada paso

Un ejecutor es un "departamento": un instrumento, un utillaje, el operador.
Declarad uno por cada cosa que actúa en la prueba:

```yaml
executors:
  - { name: fuente,   type: grpc, host: 127.0.0.1, port: 9101 }  # Keysight E36312A
  - { name: dmm,      type: grpc, host: 127.0.0.1, port: 9102 }  # Keithley DMM6500
  - { name: operador, type: grpc, host: 127.0.0.1, port: 9103 }  # acciones manuales
```

- `type` es siempre `grpc`.
- `host` y `port` son obligatorios. Si aún no hay nada detrás, dejad
  `127.0.0.1` y un puerto distinto por ejecutor: es una dirección de relleno.
- El modelo concreto del instrumento va en un comentario.

### Pasos

Cada paso tiene como mínimo `name` y `type`:

```yaml
- name: Medir tensión de salida        # lo que lee una persona
  type: numeric_limit                  # cómo se juzga
  module: dmm/medir_tension_dc         # qué función haría el trabajo
  executor: dmm                        # quién la hace (uno de `executors`)
  inputs: { punto: TP3, rango: 20 }    # parámetros de esa función
  limit: { comparison: GELE, low: 4.75, high: 5.25, units: V }
  comment: REQ-001. 5 V en TP3 respecto a GND. Tolerancia ±5 %.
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

### El tipo de paso: cómo se decide si pasa

| `type` | Cuándo usarlo | Qué necesita |
|---|---|---|
| `action` | Hacer algo sin juzgarlo: encender, conectar, colocar la placa | `module` |
| `numeric_limit` | Medir un número y compararlo con límites | `module` y `limit` |
| `pass_fail` | Sí/no: lo dice la función, o una condición | `module`, `condition` o los dos |
| `statement` | Cálculo interno sobre variables, sin instrumentos | `statement` |
| `sequence_call` | Llamar a otra secuencia | `sequence` |

### Límites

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

### Pasos manuales (el operador)

Lo que hace una persona también es un paso. Declarad un ejecutor `operador` y
usad `action` (si sólo hay que hacerlo) o `pass_fail` (si el operador tiene que
confirmar algo):

```yaml
- name: Verificar LED de encendido
  type: pass_fail
  module: operador/confirmar_led
  executor: operador
  inputs: { led: D4, color: verde }
  comment: El operador confirma que D4 está encendido en verde.
```

### Variables (opcional)

Sólo hacen falta si queréis documentar que un valor medido se guarda y se usa
después. Toda variable que se lea tiene que estar declarada:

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

Si no os hace falta, no declaréis variables: una secuencia sin `locals` es
perfectamente válida.

### Subsecuencias: no repetir bloques

Si un bloque se repite (medir cada raíl de alimentación, por ejemplo), sacadlo
a su propio fichero y llamadlo:

```yaml
- name: Medir raíl de 3V3
  type: sequence_call
  sequence: medir_rail.yseq          # path relativo a este fichero
  args: { canal: locals.canal_3v3 }
```

El fichero llamado declara lo que recibe en `parameters:` (aquí,
`parameters: { canal: 0 }`) y lo lee como `${parameters.canal}`. La tabla
`executors:` sólo va en la secuencia principal; el fichero llamado usa los
mismos nombres sin volver a declararlos. Ver
[`ejemplos/subsecuencia.yseq`](../../ejemplos/subsecuencia.yseq).

## Comprobar que el fichero es válido

Si tenéis anvil instalado, esto comprueba el fichero **sin banco ni
instrumentos**:

```bash
anvil mi_secuencia.yseq --validate
```

Termina con código `0` y `'<nombre>' válida` si el fichero está bien. Si no,
dice qué campo falla y en qué paso. Merece la pena meterlo en la revisión del
documento (o en CI): es lo que garantiza que el fichero seguirá sirviendo el
día que se ejecute.

Sin anvil, un editor con resaltado YAML basta para escribir; lo único que no
se comprueba es la regla de no inventar campos.

## Convenciones recomendadas

- **Un fichero por procedimiento de test**, con el mismo nombre que el
  documento (`tp0123_fuente_12v.yseq`).
- **Un requisito por paso de medida**, citado al principio del `comment`
  (`REQ-001. …`). Así `grep REQ-001` encuentra dónde se prueba.
- **`module` en minúsculas**, `ejecutor/verbo_objeto`, siempre en el mismo
  idioma dentro del equipo.
- **Los límites, siempre en la secuencia y con unidades**: es la parte del
  documento que más vale.
- **Versionad los ficheros en git**: son texto y los cambios de un límite se
  ven en un diff.

## Errores típicos

| Mensaje | Causa |
|---|---|
| `campo desconocido 'description' en la raíz` | Campo inventado. Pasadlo a un comentario `#` o al `comment` del paso. |
| paso sin `type` | Todo paso necesita `type`; no hay valor por defecto. |
| paso sin `executor` | Todo paso con `module` necesita `executor`. |
| `numeric_limit` sin `limit` | Una medida numérica tiene que tener límites (o `comparison: none`). |
| variable no declarada | Se lee `locals.x` sin haberla puesto en `locals:`. |
| `sequence: hija` no existe | Sin `/` ni `.yseq`, se lee como nombre de subsecuencia interna. Escribid `hija.yseq`. |

## Más información

- Formato completo: [`docs/diseno/formato-de-secuencia.md`](../diseno/formato-de-secuencia.md)
- Ejemplos: [`ejemplos/`](../../ejemplos/) y el libro, [`docs/book/`](../book/)
