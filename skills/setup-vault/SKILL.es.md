# setup-vault

Crea la carpeta del vault, copia en ella las plantillas sin sobrescribir nada que el usuario haya escrito y registra su ubicación en el archivo de configuración de research-vault.

## Pasos

1. **Pregunta todo una sola vez, en un mismo mensaje:**
   - ¿Dónde debe estar el vault? Por defecto, `~/research-vault`. Sirve cualquier carpeta, incluso una sincronizada con la nube.
   - Idioma: español (`es`) o inglés (`en`). Por defecto, el idioma en que escribe el usuario. Define el idioma de los archivos nuevos, del panel y de las ofertas de cada sesión.
   - Opcional: un correo de contacto para las consultas de referencias. zotero-import lo envía en cada consulta a CrossRef, OpenAlex y doi.org; CrossRef y OpenAlex se lo piden a los clientes de su API. Por defecto, ninguno.
   - Opcional: la ruta de un archivo `.bib` que zotero-import deba tratar como la exportación de la biblioteca. Por defecto, ninguna.

   Si el contexto de la sesión ya indica un vault y el usuario solo quiere actualizarlo, omite las preguntas y usa esa ruta.

2. **Ejecuta el script de instalación.** La raíz del plugin está dos carpetas por encima del directorio base de esta skill (la línea «Base directory for this skill» que aparece al cargarla):

   ```bash
   "<raíz del plugin>/scripts/setup-vault.sh" "<ruta del vault>" --language es [--crossref-email "<correo>"] [--bib "<ruta>"]
   ```

   Pon todas las rutas entre comillas. El código de salida 2 indica que la ruta es un archivo, que está dentro de la carpeta del plugin o que un argumento no es válido: explícaselo al usuario y pide otro valor.

3. **Informa en pocas líneas:** la ruta del vault, cuántos archivos se crearon, se conservaron y se actualizaron, y la ruta del archivo de configuración (la última línea del script).

4. **Explica cómo usarlo:**
   - El panel se abre con `"<vault>/start-dashboard.sh"` (requiere Python 3; se detiene con Ctrl-C).
   - Opcional: abrir la carpeta del vault en Obsidian para ver el grafo. Nada depende de Obsidian; todos los archivos son Markdown simple.
   - Las sesiones nuevas detectan el vault automáticamente. Los proyectos se inician con la skill start-project; los que ya existen se agregan con projects-tracker.

## Reglas

- Nunca borres ni sobrescribas los archivos compartidos del usuario, `projects.md` ni los registros de actividad. El script solo actualiza `projects-dashboard.html`, `parser.js` y `start-dashboard.sh`.
- Para cambiar de idioma, ejecuta el script con la misma ruta y otro `--language`. Cambian el panel, las ofertas y los archivos nuevos; lo que ya está escrito no se traduce.
- Para mover un vault, ejecuta el script con la ruta nueva y pide al usuario que traslade a mano los archivos que ya tenía. No los muevas tú.
