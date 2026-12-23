# projects-tracker

`projects.md` está en la raíz del vault. La ruta del vault está en el contexto de la sesión («research-vault: vault at …»); si falta, ejecuta `rv-config get vault_path` desde la carpeta `scripts/` del plugin (dos carpetas por encima del directorio base de esta skill).

El archivo tiene dos lectores: una persona en un editor y `projects-dashboard.html`, que lo analiza con expresiones regulares. **El panel descarta sin avisar cualquier línea de campo que no siga la sintaxis de abajo**, por eso el formato es estricto. La skill catch-up también lee «Where I left off» y «Next step»: mantener al día esos dos campos es lo que permite retomar un proyecto en una sesión nueva.

**Escribe los valores en español, pero no traduzcas los nombres de los campos, los dos encabezados principales ni los valores de `Status`.** El panel los reconoce solo en inglés y los muestra en español.

## Estructura del archivo

```
# Quick tasks
- [ ] tareas de una línea

# Projects
## nombre-del-proyecto
- **Field:** valor
```

Hay exactamente dos encabezados principales, `# Quick tasks` (tareas rápidas) y `# Projects` (proyectos); nunca los cambies. Cada proyecto es un bloque `##` bajo `# Projects`. Los comentarios HTML (`<!-- … -->`) contienen las notas de la plantilla y la referencia de los campos; nunca pongas un proyecto dentro de uno.

## Tareas rápidas

Una tarea por línea: `- [ ] texto` si está pendiente, `- [x] texto` si está hecha.

| Acción | Cómo |
|---|---|
| Marcar como hecha o pendiente | Cambia `[ ]` por `[x]`, o al revés, en esa línea. |
| Agregar | Línea nueva `- [ ]`, encima de las tareas hechas si es posible. |
| Borrar | Elimina la línea. |
| Convertir en proyecto | Borra la línea y agrega un bloque de proyecto. |

Sin tareas anidadas, sin tareas de varias líneas y sin campos.

## Proyectos

### Plantilla de proyecto

```markdown
## <nombre-del-proyecto>

- **Objective:** <una oración: por qué existe el proyecto>
- **Status:** <Active>
- **Priority:** <P2>
- **Progress:** <0%>
- **Deadline:** <AAAA-MM-DD o —>
- **Stakeholders:** <Nombre> <email@example.org>, <Nombre>
- **Tags:** <etiqueta-uno, etiqueta-dos>
- **Where I left off:** <AAAA-MM-DD: último estado concreto>
- **Next step:** <una acción concreta>
- **Links:** <https://example.org>
- **Notes:** <texto libre o —>

---
```

El encabezado `## <nombre-del-proyecto>` debe ser el nombre de la carpeta del proyecto, porque capture-knowledge, log-activity y catch-up vinculan las entradas con los proyectos por ese nombre.

### Especificación de los campos

| Campo | Significado | Formato | Notas |
|---|---|---|---|
| `Objective` | Objetivo | Una oración | El motivo por el que existe el proyecto. |
| `Status` | Estado | `Active` / `Paused` / `Blocked` / `Done` | Activo, en pausa, bloqueado o terminado. Distingue mayúsculas; determina los totales del panel. |
| `Priority` | Prioridad | `P1` / `P2` / `P3` | P1, urgente e importante; P2, importante; P3, algún día. |
| `Progress` | Avance | `N%`, con N de 0 a 100 | Determina la barra de avance. |
| `Deadline` | Fecha límite | `AAAA-MM-DD` o `—` | Nunca vacío, nunca `N/A`. |
| `Stakeholders` | Participantes | `Nombre <correo>`, separados por comas | El correo es opcional; `—` si no hay. |
| `Tags` | Etiquetas | Separadas por comas, en minúsculas y con guiones | Aquí van sin `#`. |
| `Where I left off` | Dónde me quedé | Una o dos oraciones, con fecha | El estado, no el relato: qué es cierto ahora. |
| `Next step` | Próximo paso | Una acción concreta | «Correr el lote 2» es mejor que «seguir trabajando». |
| `Links` | Enlaces | URL separadas por comas o espacios | Deben empezar con `http://` o `https://`. |
| `Notes` | Notas | Texto libre | Para todo lo demás; `—` si no hay. |

### Sintaxis de los campos

Cada línea debe ser exactamente `- **Nombre del campo:** valor`: guion, espacio, dos asteriscos, el nombre del campo, dos puntos, dos asteriscos, un espacio y el valor.

- Correcta: `- **Status:** Active`
- Se descarta: `- Status: Active` (sin asteriscos)
- Se descarta: `- **Status**: Active` (dos puntos fuera de los asteriscos)
- Se descarta: `- **Estado:** Active` (nombre de campo traducido)
- Se descarta: `* **Status:** Active` (viñeta con asterisco)
- Se descarta: `  - **Status:** Active` (con sangría)

Conserva el orden de campos de la plantilla; es el orden en que la gente los busca.

### Ediciones frecuentes

| Petición | Acción |
|---|---|
| Actualizar el avance | Reemplaza toda la línea `- **Progress:** …`. |
| Marcar como terminado | `Status` → `Done`; sugiere `Progress` → `100%`. |
| Actualizar el próximo paso | Reemplaza toda la línea `- **Next step:** …`. |
| Agregar un participante, una etiqueta o un enlace | Agrega `, valor` a la lista, o reemplaza `—`. |
| Agregar un proyecto | Inserta un bloque de la plantilla después del `---` del último proyecto, fuera de cualquier comentario. Si la carpeta del proyecto es nueva, es mejor usar la skill start-project. |
| Borrar un proyecto | Elimina desde `## nombre` hasta su `---` final. |
| Pausar o bloquear | Cambia `Status`; anota el motivo en `Where I left off` o `Notes`. |

### Actualizaciones de la sesión

Cuando el usuario acepte una oferta de actualización, o pida «actualiza dónde me quedé»:

1. Busca el bloque del proyecto actual (el nombre se determina como en capture-knowledge: la carpeta del repositorio de git o, si no hay, la carpeta actual).
2. Reescribe `Where I left off` como estado actual, empezando con la fecha de hoy: `2026-01-05: Ne basado en LD terminado para ambas poblaciones; estimaciones en outputs/ne/summary.csv.`
3. Reescribe `Next step` con la siguiente acción, una sola.
4. No toques los demás campos, salvo que el usuario lo pida.
5. Confirma en una línea: `Proyecto actualizado: river-ne (Where I left off, Next step).`

Si el proyecto no tiene bloque, pregunta si quiere agregarlo; nunca lo crees sin avisar.

## Qué evitar

- Campos nuevos (`Owner`, `Responsable`): el panel los descarta. Usa `Notes` o pregunta.
- Campos con otro nombre (`Last action` o `Dónde me quedé` en lugar de `Where I left off`).
- Un `Next step` de varias oraciones.
- `N/A`, `ninguno` o el campo vacío en lugar de `—`.
- Mover contenido de un campo a otro sin preguntar.
- Editar los dos encabezados principales.

## Después de editar

Recarga la página del panel (la abre `<vault>/start-dashboard.sh`) para ver el cambio.
