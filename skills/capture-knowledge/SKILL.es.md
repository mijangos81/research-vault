# capture-knowledge

Guarda un elemento de conocimiento en dos lugares: en su proyecto (`<raíz del proyecto>/KNOWLEDGE.md`) y, según su tipo, en un archivo compartido entre todos los proyectos, en la raíz del vault. La ruta del vault está en el contexto de la sesión («research-vault: vault at …»); si falta, ejecuta `rv-config get vault_path` desde la carpeta `scripts/` del plugin (dos carpetas por encima del directorio base de esta skill). Si no hay un vault configurado, ofrece la skill setup-vault y detente.

## Cinco tipos

| Tipo | Letra | Qué es | Archivo compartido |
|---|---|---|---|
| Aprendizaje | `A` | Un dato, un comportamiento o un mecanismo poco evidente que ahora conoces. | `Learnings.md` |
| Problema resuelto | `P` | Un error o una dificultad concreta y cómo se solucionó. Enlaza el commit o el PR. | `Problems solved.md` |
| Idea | `I` | Algo para probar más adelante. Es una casilla `- [ ]` hasta que se realiza. | `Ideas.md` |
| Consejo | `C` | Un procedimiento o fragmento de código reutilizable. Se puede aplicar; no es solo un dato. | `Tips.md` |
| Decisión | `D` | Una elección deliberada y su motivo. Admite una subviñeta `- alternativas:`. | `Decisions.md` |

Acepta también las letras inglesas `L` (aprendizaje) y `T` (consejo).

## Pasos

### 1. Ofrécelo en una línea (cuando la iniciativa sea tuya)

> ¿Capturar? (A = aprendizaje / P = problema / I = idea / C = consejo / D = decisión / omitir)

Si el usuario dice «omitir» o ignora la oferta, no hagas nada y no vuelvas a preguntar en el mismo turno.

### 2. Determina el proyecto

1. La carpeta actual está dentro de un repositorio de git → la raíz del repositorio; el nombre del proyecto es el de esa carpeta.
2. En otro caso, la carpeta actual; el nombre del proyecto es el de la carpeta.
3. La carpeta actual es la carpeta de inicio, el propio vault o `/` → pregunta: «¿Qué proyecto? (o "misc")». Los elementos de `misc` van a `<vault>/knowledge/misc.md` y usan `[[misc]]` en el archivo compartido.

El nombre debe coincidir con el encabezado `## <nombre>` del proyecto en `projects.md`, si existe, porque el panel vincula las entradas con los proyectos por ese nombre.

### 3. Redacta la entrada

Una oración con lo esencial y después las etiquetas. La fecha es la de hoy, en formato `AAAA-MM-DD`.

### Formato de la entrada compartida

```
- **2026-01-05** [[river-ne]]: El Ne basado en LD se subestima cuando la muestra incluye hermanos completos. #ne-estimation #relatedness
- **2026-01-05** [[river-ne]]: El filtrado eliminó todos los loci de una placa por un desfase en la hoja de muestras; corregido en el commit a1b2c3d. #snp-filtering #qc
- [ ] **2026-01-05** [[river-ne]]: Comparar el Ne temporal con el estimado por LD en las muestras de 2024. #ne-estimation
- **2026-01-05** [[river-ne]]: Aplicar rarefacción a los alelos privados hasta el menor tamaño de muestra antes de comparar poblaciones. #popgen #rarefaction
- **2026-01-05** [[river-ne]]: Usar call rate de 0.95 y no de 0.99, porque el umbral más estricto eliminaba casi todos los loci de la placa de baja cobertura. #snp-filtering
```

La entrada en el `KNOWLEDGE.md` del proyecto lleva el mismo texto sin el enlace al proyecto y puede incluir subviñetas:

```
- **2026-01-05** — El filtrado eliminó todos los loci de una placa por un desfase en la hoja de muestras. #snp-filtering #qc
  - enlaces: https://example.org/commit/a1b2c3d
- **2026-01-05** — Usar call rate de 0.95 y no de 0.99 en la placa de baja cobertura. #snp-filtering
  - alternativas: 0.99 (descartada: eliminaba casi todos los loci de una placa)
```

### 4. Elige las etiquetas

Antes de escribir, lista las etiquetas que ya se usan y dales prioridad:

```bash
grep -hoE '#[A-Za-z][A-Za-z0-9-]+' "<vault>"/*.md "<vault>"/knowledge/*.md 2>/dev/null | sort | uniq -c | sort -rn | head -40
```

Reglas de las etiquetas (para que funcionen con grep y en el grafo de Obsidian):

1. Minúsculas y guiones: `#ne-estimation`, `#variant-calling`.
2. Los nombres de programas y paquetes conservan sus mayúsculas y minúsculas: `#Stacks`, `#ANGSD`.
3. Sin puntos (Obsidian corta la etiqueta en el `.`) ni guiones bajos.
4. Sin acentos ni eñes, porque la búsqueda anterior los corta: `#filogenia`, `#diseno-muestreo`.
5. Sin etiquetas de estado: las ideas usan la casilla `- [ ]` / `- [x]`.
6. Los proyectos se enlazan (`[[river-ne]]`), nunca se etiquetan.

### 5. Escribe en el `KNOWLEDGE.md` del proyecto

Si el archivo no existe, créalo. No traduzcas los encabezados:

```markdown
# Knowledge — <nombre del proyecto>

Conocimiento guardado de este proyecto. Hay cinco secciones y solo se agregan entradas. Para ver el conjunto de los proyectos, consulta [[Learnings]], [[Problems solved]], [[Ideas]], [[Tips]] y [[Decisions]].

## Learnings

## Problems solved

## Ideas

## Tips

## Decisions
```

Agrega la entrada al final de su sección. Si falta el encabezado de la sección, agrégalo primero al final del archivo. Nunca reordenes ni cambies el formato de las entradas existentes.

Al crear el archivo por primera vez, enlázalo en el vault para que el vault (y Obsidian, si se usa) lo vea:

```bash
mkdir -p "<vault>/knowledge"
ln -sfn "<raíz del proyecto>/KNOWLEDGE.md" "<vault>/knowledge/<nombre del proyecto>.md"
```

### 6. Copia la entrada en el archivo compartido

Inserta la línea **al principio de la lista de viñetas** del archivo compartido correspondiente (primero las más recientes), con el formato anterior:

- `[[nombre del proyecto]]` debe coincidir exactamente con el nombre del enlace en `<vault>/knowledge/`.
- Las etiquetas van al final de la línea, con `#` y sin comas.
- La línea no debe pasar de unos 150 caracteres; la entrada completa está en `KNOWLEDGE.md`.
- Si falta un archivo compartido, ejecuta setup-vault para restaurarlo; nunca inventes otra estructura.

### 7. Confirma en una línea

> Capturado: [A] river-ne — Ne basado en LD y hermanos completos (KNOWLEDGE.md + Learnings.md)

Nada más.

## Editar entradas existentes

- **Idea realizada:** cambia `- [ ]` por `- [x]` en ambos archivos. Si se convirtió en una solución, captura también una entrada `P` que la mencione.
- **Corrección:** edita la línea en su lugar en ambos archivos.
- **Cambio de etiqueta:** pregunta antes de cambiar una etiqueta en muchas entradas.

## Patrones entre proyectos

Cuando el usuario pregunte qué se repite entre proyectos, extrae todas las líneas compartidas (`grep -hE '^- ' "<vault>"/{Learnings,"Problems solved",Ideas,Tips,Decisions}.md`), agrúpalas por etiqueta y luego por proyecto, y presenta en una lista corta las etiquetas que aparecen en dos o más proyectos.

## Qué no capturar

- Reorganizaciones rutinarias del código sin nada que aprender, o lo que resulta obvio al ver el diff.
- Información que ya está en el `CLAUDE.md` o el README del proyecto.
- El estado pasajero de la sesión (qué archivo o terminal está abierto).
- Lo que no supere esta prueba: «si leo esto dentro de seis meses, ¿el motivo seguirá importando?».

## Qué evitar

- Capturar mientras el usuario está depurando: espera a que se resuelva.
- Entradas de varios párrafos: una oración más los metadatos, y un enlace para el resto.
- Secciones nuevas: solo hay cinco.
- Escribir el `KNOWLEDGE.md` de un proyecto fuera de la raíz de ese proyecto.
