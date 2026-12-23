# research-vault

[English](README.md) | Español

Un plugin para Claude Code que registra los avances, las decisiones y los próximos pasos de tu investigación en Markdown simple, listos para la siguiente sesión.

Por Luis Mijangos

## Por qué

Cuando retomas un análisis, el código no basta: necesitas saber qué filtros elegiste, por qué falló una corrida y qué pensabas probar después. Reconstruir esos detalles lleva tiempo, sobre todo cuando alternas entre varios proyectos.

research-vault guarda esas notas en una carpeta que tanto tú como Claude pueden leer:

- `projects.md`: una lista de proyectos con el objetivo, el estado, la prioridad, la fecha límite, dónde te quedaste («Where I left off») y el próximo paso («Next step») de cada uno.
- `activity/`: un registro diario con entradas que llevan la hora, agrupadas por proyecto.
- Cinco archivos compartidos: `Learnings` (aprendizajes), `Problems solved` (problemas resueltos), `Ideas`, `Tips` (consejos) y `Decisions` (decisiones). Cada entrada se guarda también en el `KNOWLEDGE.md` del proyecto.
- Un panel que se abre en el navegador y muestra tus proyectos, tu actividad y el conocimiento guardado.

Cuando le pides a una sesión nueva que se ponga al día, la skill catch-up lee estas notas junto con el estado de Git del proyecto y te da un resumen breve. Al alcanzar un hito o terminar la sesión, Claude te ofrece registrar la actividad, guardar lo que aprendiste y actualizar la lista de proyectos.

El plugin sigue tres reglas:

1. Los cinco archivos compartidos contienen solo lo que tú decides guardar, con una oración por entrada. Como están separados del registro de actividad, es más fácil encontrar las lecciones y las decisiones.
2. El panel espera un formato de Markdown específico. Por ejemplo, omite sin avisar la línea `- Status: Active` porque al nombre del campo le faltan las marcas de negrita. Las skills escriben el formato requerido, y las pruebas comprueban sus ejemplos con el mismo analizador que usa el panel.
3. Antes de importar una referencia a Zotero, zotero-import comprueba que CrossRef y OpenAlex coincidan en su identificador digital de objeto (DOI) y que doi.org lo resuelva. Si la verificación falla, no importa nada.

Tú eliges dónde guardar la carpeta de notas (el «vault») y puedes leerla o editarla con cualquier editor de texto. Obsidian es opcional, por si quieres explorar los enlaces y las etiquetas como un grafo.

**Idioma:** el plugin funciona en español y en inglés. Eliges el idioma al crear el vault y puedes cambiarlo después. En español están las skills, el panel, las plantillas, los proyectos nuevos y las ofertas de Claude. Los nombres de archivos y campos (`Learnings.md`, `Status`, `Next step`) son los mismos en ambos idiomas: no los traduzcas en tus notas, porque el panel dejaría de reconocerlos.

## Instalación

En Claude Code:

```
/plugin marketplace add mijangos81/research-vault
/plugin install research-vault@research-vault
```

Luego inicia una sesión nueva y escribe «configura research-vault». La skill setup-vault te pregunta el idioma y dónde crear el vault (por defecto, `~/research-vault`). Al iniciar cada sesión, un hook le indica a Claude dónde está el vault y cuándo ofrecerte guardar notas. Otro hook permite que Claude lea los archivos de las skills del propio plugin sin pedirte permiso cada vez; no aprueba nada más. La instalación no modifica tu configuración actual de Claude Code.

## Un día de uso

1. Abre Claude Code en la carpeta de un proyecto y escribe «ponte al día». Claude resume dónde te quedaste, qué sigue y el trabajo hecho desde la última actualización de la lista de proyectos, incluidos los cambios sin commit o sin push.
2. Trabaja como siempre. Después de un resultado que valga la pena conservar, Claude te hace una oferta de una línea: `¿Registrar + capturar + actualizar proyecto? (r / c / p / todo / omitir)`.
3. Ejecuta `~/research-vault/start-dashboard.sh` para ver tus proyectos y tu actividad reciente en el panel. Si elegiste otra carpeta para el vault, ejecuta el script desde ahí.

## Skills

| Skill | Qué hace |
|---|---|
| `setup-vault` | Crea o actualiza el vault; nunca sobrescribe tus archivos. |
| `catch-up` | Retoma el proyecto actual en un solo paso a partir de la lista de proyectos, la actividad, el conocimiento guardado y Git. |
| `capture-knowledge` | Guarda un aprendizaje, un problema resuelto, una idea, un consejo o una decisión en el proyecto y en el archivo compartido correspondiente. |
| `log-activity` | Agrega una línea con la hora al archivo de actividad del día. |
| `projects-tracker` | Edita `projects.md` en el formato estricto que lee el panel, incluidas las actualizaciones de cada sesión. |
| `start-project` | Prepara un proyecto de investigación en R o Python: carpetas, plantillas de informes en Quarto, entrada en la lista de proyectos, primer commit y, si quieres, un repositorio privado en GitHub. |
| `zotero-import` | Verifica citas o DOI que pegues y los importa a Zotero. |

## Requisitos

- macOS (no se ha probado en Linux), con bash y Git.
- Python 3 para el panel y para zotero-import.
- Para zotero-import: Zotero de escritorio con el plugin Better BibTeX y la API local de Zotero activada (en la interfaz en inglés: Settings → Advanced → «Allow other applications on this computer to communicate with Zotero»).
- Opcional: la CLI de GitHub (`gh`), si quieres que start-project cree repositorios.

## Qué sale de tu computadora

- zotero-import envía los datos de la cita o el DOI a CrossRef, OpenAlex y doi.org para verificarlos. Si configuras un correo de contacto, los tres servicios lo reciben en el encabezado User-Agent de la solicitud (CrossRef y OpenAlex piden que los clientes de su API se identifiquen).
- start-project se conecta a GitHub solo si le pides crear un repositorio.
- El vault, la configuración (`~/.config/research-vault/config.json`) y el estado de los hooks (`~/.local/state/research-vault/`) se guardan localmente. Nada más hace llamadas de red.
- El contenido del vault que Claude lee se envía al modelo con el resto de la conversación, como cualquier archivo que lee Claude Code.

## Complementos opcionales

- [Obsidian](https://obsidian.md): abre la carpeta del vault para explorar las conexiones entre proyectos, etiquetas y días.
- [claude-mem](https://github.com/thedotmack/claude-mem): conserva automáticamente el historial de las sesiones; research-vault conserva las notas que tú decides guardar.

## Desarrollo

```
bash tests/run.sh               # pruebas de bash, Python y Node
claude plugin validate .
```

## Licencia

MIT. Consulta `LICENSE`.
