# start-project

Prepara la carpeta actual como un proyecto de investigación que las demás skills de research-vault reconocen. El nombre del proyecto es el de la carpeta, y es también su encabezado en `projects.md`, su nombre en los registros de actividad y en los archivos compartidos, y el nombre que busca catch-up.

## Condiciones previas

Compruébalas primero. Si alguna falla, detente y explica el motivo en una línea:

- `git config user.name` y `git config user.email` están configurados (los usan el primer commit y la LICENSE).
- La carpeta actual es una carpeta de proyecto: no es la carpeta de inicio, ni `/`, ni el vault, ni una carpeta que contenga el vault. El script las rechaza (código de salida 2) porque metería en el proyecto archivos ajenos; pide al usuario que cree una carpeta de proyecto o entre en ella con `cd`.
- Hay un vault configurado: el contexto de la sesión dice «research-vault: vault at …». Si no, ofrece la skill setup-vault. (Sin vault, el script crea igualmente los archivos del proyecto, pero omite la entrada en `projects.md` y el enlace en el vault.)

## Pasos

1. **Pregunta todo una sola vez, en un mismo mensaje:**
   1. Objetivo: una oración que diga por qué existe el proyecto. Obligatorio.
   2. Lenguaje de programación: **R** o **Python**. Obligatorio.
   3. Prioridad: P1 / P2 / P3. Por defecto, P2.
   4. Etiquetas: separadas por comas, en minúsculas y con guiones. Por defecto, ninguna.
   5. Participantes: `Nombre <correo>`, separados por comas. Por defecto, ninguno.
   6. ¿Crear un repositorio privado en GitHub y hacer push? Por defecto, **no**.

2. **Ejecuta el script** desde la carpeta del proyecto. La raíz del plugin está dos carpetas por encima del directorio base de esta skill:

   ```bash
   "<raíz del plugin>/scripts/new-project.sh" --lang r|python --objective "<objetivo>" \
     [--priority P2] [--tags "<etiquetas>"] [--stakeholders "<participantes>"]
   ```

   `--lang` es el lenguaje de programación. El idioma de los archivos sale de la configuración del vault. El script imprime una línea de estado por elemento y nunca incluye en el commit archivos que ya estaban en la carpeta, solo los que creó.
   - Código de salida 2: un argumento no válido o una carpeta inadecuada (la de inicio, `/`, el vault); el mensaje dice cuál es el caso.
   - Código de salida 3: otra carpeta con el mismo nombre ya es un proyecto (las entradas se identifican por el nombre de la carpeta). No se creó nada. Pide al usuario que cambie el nombre de esta carpeta o que elimine el enlace antiguo que indica el mensaje, si ese proyecto cambió de lugar.

3. **Atiende la línea `tracker`:**
   - `tracker not-created unclosed-comment`: `projects.md` tiene un comentario HTML (`<!--`) sin cerrar, así que una entrada nueva quedaría oculta en el panel. Dile al usuario dónde está y pídele que lo corrija; luego vuelve a ejecutar el script (conserva todo lo demás).
   - `tracker not-created no-vault`: ofrece setup-vault y vuelve a ejecutar.

4. **GitHub (solo si el usuario dijo que sí):** si `gh auth status` funciona, ejecuta `gh repo create "<nombre>" --private --source=. --remote=origin --push` y luego pon la URL del repositorio en el campo `Links` con projects-tracker. Si la carpeta ya estaba dentro de un repositorio (`git kept`: un clon, un worktree, un submódulo o una subcarpeta de un repositorio), no crees un repositorio en GitHub: ocultaría el remoto existente. Si `gh` no está instalado o no tiene la sesión iniciada, dilo y omite este paso.

5. **Regístralo** con log-activity: «Creé la estructura inicial del proyecto (<lenguaje>).»

6. **CLAUDE.md:** si la carpeta no lo tiene, ejecuta el comando integrado `/init` para escribirlo a partir de la nueva estructura.

7. **Responde** con un resumen breve: carpeta, lenguaje, qué se creó y qué se conservó, entrada en `projects.md` y repositorio de GitHub (creado u omitido).

## Si la carpeta ya es un repositorio

El script nunca ejecuta `git init` ni hace commits dentro de un repositorio existente, incluidos los worktrees, los submódulos y las subcarpetas de un repositorio. Agrega a `.gitignore`, en un bloque señalado, las rutas que creó, para que la estructura de investigación no entre en el historial de ese repositorio.

## Llenar los informes más adelante

Los dos informes se complementan: `findings.qmd` registra qué produjo el análisis y qué se concluye de ello; `stepBystep.qmd` registra cómo funciona el flujo de análisis y por qué. Cuando el usuario pida ayuda para escribir alguno, lee primero la guía correspondiente:

- `references/findings-qmd-guide.es.md`
- `references/stepbystep-qmd-guide.es.md`

## Qué evitar

- Sobrescribir un archivo existente: el script conserva lo que ya está.
- Elegir un nombre de proyecto distinto del de la carpeta.
- Crear un repositorio público.
