# log-activity

Registra lo que se hizo, con una línea por unidad de trabajo significativa, en un archivo Markdown por día. La ruta del vault está en el contexto de la sesión («research-vault: vault at …»); si falta, ejecuta `rv-config get vault_path` desde la carpeta `scripts/` del plugin (dos carpetas por encima del directorio base de esta skill). Si no hay un vault configurado, ofrece la skill setup-vault y detente.

La actividad es lo que hiciste; el conocimiento es lo que aprendiste. Cuando haya ambas cosas, registra aquí la actividad y guarda lo aprendido con capture-knowledge.

## Pasos

### 1. Ofrécelo en una línea (cuando la iniciativa sea tuya)

> ¿Registrar la actividad? (s / escribe una descripción / omitir)

Si responde `s`, redacta una entrada de una oración a partir de la conversación, muéstrala y escríbela. Si responde «omitir» o no contesta, no hagas nada y no vuelvas a preguntar en el mismo turno. No repitas entradas que ya estén en el archivo de hoy.

### 2. Fecha y hora

Fecha local con `date +%Y-%m-%d` y hora con `date +%H:%M` (24 horas).

### 3. Proyecto

En este orden:

1. El usuario nombra el proyecto en la primera palabra de la entrada.
2. La carpeta actual está dentro de un repositorio de git → el nombre de la carpeta del repositorio.
3. En otro caso, el nombre de la carpeta actual, salvo que sea la carpeta de inicio, el vault o `/`.
4. Expresiones de trabajo fuera de la computadora (reunión, llamada, leí, lectura, seminario, trabajo de campo, hablé con) → `offline`.
5. Si nada de esto aplica, pregunta: «¿Qué proyecto? (u "offline")».

El nombre debe coincidir con el encabezado `## <nombre>` del proyecto en `projects.md`, si existe, porque el panel vincula la actividad con los proyectos por ese nombre.

### 4. Redacta la línea

Una oración en pasado, de unos 120 caracteres como máximo, con el resultado cuando lo haya. Sin `#etiquetas`: la actividad se vincula con los proyectos solo mediante el encabezado de la sección. Si el código lleva una almohadilla, ponlo entre acentos graves (`` `#SBATCH` ``).

### Formato del archivo diario

```
# 2026-01-05

## [[river-ne]]
- 09:30 — Filtré los SNP con call rate de 0.95; quedaron 8412 loci.
- 14:10 — Terminé el Ne basado en LD para ambas poblaciones; resultados en outputs/ne/.

## [[frog-chytrid-survey]]
- 11:00 — Repetí la placa 2 de qPCR con estándares nuevos; los controles salieron bien.

## offline
- 16:00 — Reunión del laboratorio sobre el plan de muestreo de la próxima temporada.
```

La hora y el texto se separan con una raya (`—`) con un espacio a cada lado; el panel ignora las líneas que usan un guion. No traduzcas el encabezado `## offline`.

### 5. Escribe

- Si `<vault>/activity/AAAA-MM-DD.md` no existe, créalo con `# AAAA-MM-DD` y una línea en blanco. Luego regístralo en `<vault>/activity/activity-log.md`: agrega `- [[AAAA-MM-DD]]` como primera viñeta bajo el encabezado `## AAAA-MM` de ese mes y, si hace falta, crea el encabezado del mes (primero el más reciente, justo debajo de la introducción).
- Si ya existe la sección `## [[proyecto]]`, agrega la línea al final de esa sección. Si no, agrega la sección al final del archivo (sin modificar las secciones `## offline`) y pon la línea debajo.
- Para registrar otro día, escribe directamente en el archivo de ese día; nunca mezcles días en un mismo archivo.

### 6. Confirma en una línea

> Registrado 09:30 [river-ne]: filtré los SNP con call rate de 0.95.

Nada más.

## Qué no registrar

- El detalle de cada comando: una entrada por unidad de trabajo significativa.
- Planes y tareas pendientes: van en `projects.md` («Next step») o como ideas.
- Contenido sensible: contraseñas, claves o datos personales no publicados de otras personas.

## Relación con la lista de proyectos

El «Where I left off» de un proyecto en `projects.md` es su actividad más reciente, reescrita como estado. Después de registrar un hito, las reglas de la sesión ofrecen actualizarlo con projects-tracker, para que catch-up lea el estado actual.
