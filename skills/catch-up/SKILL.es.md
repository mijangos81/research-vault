# catch-up

Informa al usuario del estado actual de un proyecto sin que tenga que volver a explicarlo. Todos los datos salen de archivos en disco; nunca completes lo que falte de memoria ni con suposiciones.

## Pasos

1. **Reúne la información.** Ejecuta el script desde la carpeta actual. La raíz del plugin está dos carpetas por encima del directorio base de esta skill (la línea «Base directory for this skill» que aparece al cargarla):

   ```bash
   "<raíz del plugin>/scripts/catch-up.sh"            # proyecto actual
   "<raíz del plugin>/scripts/catch-up.sh" --project <nombre>  # git y el conocimiento salen de la carpeta enlazada en el vault
   "<raíz del plugin>/scripts/catch-up.sh" --days 90  # amplía el periodo de actividad (por defecto, 30 días)
   ```

   Imprime seis secciones: `## project`, `## tracker`, `## activity`, `## knowledge`, `## git`, `## flags`.

2. **Atiende primero los avisos de `## flags`:**
   - `no-vault`: di que no hay un vault configurado y ofrece la skill setup-vault. Detente.
   - `no-project`: la sesión está en la carpeta de inicio, en el vault o en `/`. La sección tracker muestra los proyectos con estado Active; pregunta cuál y vuelve a ejecutar con `--project`.
   - `no-tracker-block`: el proyecto no tiene entrada en `projects.md`. Informa lo que muestran las secciones activity y git, y ofrece agregar la entrada (skill projects-tracker).
   - `tracker-may-be-stale`: hay actividad más reciente que la última fecha de `projects.md`. Dilo y ofrece actualizar «Where I left off» y «Next step».
   - `no-project-folder`: con `--project`, el vault no tiene un enlace a la carpeta de ese proyecto (`<vault>/knowledge/<nombre>.md`), así que se desconocen el estado de git y el conocimiento guardado. Informa solo las secciones tracker y activity, y di que la carpeta no está enlazada.
   - `not-a-git-repo`, `no-knowledge-file`: menciónalos solo si vienen al caso.

3. **Informa** con esta estructura, en menos de unas 150 palabras, con lenguaje claro y sin preámbulo:

   - **Estado:** el «Where I left off» de `projects.md`.
   - **Próximo paso:** el «Next step» de `projects.md`.
   - **Desde entonces:** las líneas de actividad posteriores a la fecha de `projects.md`, primero las más recientes (omítelo si no hay).
   - **Sin commit / sin push:** según la sección git, los archivos modificados o sin seguimiento y el número de commits sin push (omítelo si no hay nada pendiente).
   - **Conocimiento reciente:** una o dos entradas, solo si influyen en el próximo paso.

   Termina con una línea que ofrezca empezar el próximo paso, o actualizar `projects.md` si apareció el aviso de que puede estar desactualizado.

## Reglas

- Solo lectura: esta skill nunca edita archivos. Las actualizaciones se hacen con projects-tracker, capture-knowledge o log-activity.
- Si dos fuentes no coinciden (por ejemplo, `projects.md` dice que una rama ya se fusionó, pero git muestra que no), informa ambas y di cuál es más reciente.
- No le pegues al usuario las secciones sin procesar.
