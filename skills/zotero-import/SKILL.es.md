# zotero-import

Agrega referencias a Zotero de una forma que no puede inventar un DOI ni elegir en silencio el artículo equivocado. El trabajo lo hace un script incluido, con una llamada por referencia; no reproduzcas sus pasos por tu cuenta, porque los errores de comillas en comandos improvisados ya han dañado BibTeX antes (`\textit` se convirtió en una tabulación).

Qué sale de la computadora: el texto de la cita o el DOI va a CrossRef, OpenAlex y doi.org. Todo lo demás se comunica con la aplicación local de Zotero en `127.0.0.1:23119`.

## Requisitos previos (compruébalos una vez por sesión, antes de la primera referencia)

- **Zotero de escritorio está abierto** y tiene instalado el plugin **Better BibTeX**.
- **La API local de Zotero está activada:** en la interfaz en inglés, Zotero Settings → Advanced → «Allow other applications on this computer to communicate with Zotero». Sin ella, la detección de duplicados pasa por alto las entradas existentes sin avisar.

```bash
curl -sf -m 3 -X POST "http://127.0.0.1:23119/better-bibtex/json-rpc" \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"user.groups","params":[],"id":1}' >/dev/null \
  && echo "Zotero + Better BibTeX: bien" || echo "Zotero + Better BibTeX: sin conexión (abre Zotero)"
curl -sf -m 3 "http://127.0.0.1:23119/api/users/0/items?limit=1" >/dev/null \
  && echo "API local: bien" || echo "API local: desactivada (se necesita para detectar duplicados)"
```

Si alguna falla, dile al usuario qué debe corregir y detente.

## Ejecución

El script está en la carpeta `scripts/` de esta skill (bajo la ruta «Base directory for this skill» que aparece al cargarla):

```bash
python3 "<carpeta de la skill>/scripts/import_reference.py" --citation "<texto completo de la cita>"
python3 "<carpeta de la skill>/scripts/import_reference.py" --doi 10.1080/03014223.2023.2182332
python3 "<carpeta de la skill>/scripts/import_reference.py" --doi <doi> --dry-run   # solo verifica, no escribe nada
```

Imprime un objeto JSON; por ejemplo:

```
{"status":"imported","doi":"10.1080/...","zotero_key":"6SUIIPZY","bib_appended":false,"soft_warnings":[]}
{"status":"already-present","doi":"10.1080/...","zotero_key":"6SUIIPZY"}
```

**El archivo .bib.** La mayoría de los usuarios tiene una exportación automática de su biblioteca con Better BibTeX; en ese caso Zotero reescribe el archivo pocos segundos después de cada importación, así que el script no lo toca por defecto. Usa `--append-bib` solo cuando el `.bib` no sea una exportación automática. La ruta sale de `--bib` o de `bib_path` en la configuración de research-vault (la define setup-vault); `--append-bib` sin ninguna de las dos termina con el código 2.

El correo de contacto (`crossref_email` en la configuración, opcional) se envía en el User-Agent de cada consulta, así que lo reciben CrossRef, OpenAlex y doi.org; CrossRef y OpenAlex piden que los clientes de su API se identifiquen.

## Cómo funciona la verificación

El script aplica seis comprobaciones en orden, y cada una evita un fallo que ya ocurrió:

1. **Los DOI salen solo de CrossRef.** CrossRef es el registro de DOI, así que un DOI que devuelve está registrado; nunca se construye ni se adivina.
2. **CrossRef y OpenAlex deben coincidir en el DOI.** Una búsqueda por título puede encontrar varios artículos reales con títulos parecidos; exigir que coincidan dos fuentes independientes detecta el artículo equivocado que el orden de resultados de CrossRef dejaría pasar.
3. **`https://doi.org/<DOI>` debe resolver.** Un DOI bien formado puede haberse retirado o no haberse finalizado nunca.
4. **Los campos deben coincidir con lo que dio el usuario.** Si el año es distinto o falta el apellido de un autor, se rechaza la coincidencia; las diferencias de volumen y páginas pasan como advertencias leves, porque las erratas de las revistas son frecuentes.
5. **Los duplicados se buscan antes de escribir**, por DOI y mediante la API local. La importación de Zotero no elimina duplicados, y la búsqueda de Better BibTeX compara títulos, no DOI.
6. **Ante la duda, no se importa.** El script devuelve `ambiguous` o `not-found` y no escribe nada.

## Resultados

| Estado | Qué hacer |
|---|---|
| `imported` | Grupo de importadas: DOI y clave de Zotero. |
| `already-present` | Grupo de omitidas: la clave que ya existe en Zotero. |
| `ambiguous` | Informa qué no coincidió (el DOI de CrossRef y el de OpenAlex, o el campo distinto) y pregunta al usuario. No lo reintentes a ciegas. |
| `not-found` | Informa la consulta interpretada y el motivo; sugiere pegar el DOI si lo tiene. |
| `import-failed` / conexión rechazada a mitad de un lote | El servidor local de Zotero se bloqueó (ha pasado tras varias importaciones seguidas). Pide al usuario que reinicie Zotero, espera a que funcione la comprobación de la API local y vuelve a ejecutar solo las referencias sin procesar. |

## Lotes

Para N referencias, llama al script N veces y presenta un solo informe:

```
Informe de importación a Zotero (4 referencias)

Importadas (2)
  - 10.1080/03014223.2023.2182332 — Beesley et al. 2023 (Zotero: 6SUIIPZY)
  - 10.1111/mec.16785 — García et al. 2023 (Zotero: ABC123XY)
Ya presentes (1)
  - 10.1093/bioinformatics/btab123 — clave existente XYZ456AB
Ambiguas (1)
  - «Population structure in ...» — CrossRef 10.1111/x, OpenAlex 10.1101/y
```

Termina con una línea que indique el total de cada grupo.

## Reglas

- Solo importa. Nunca modifiques ni borres entradas de Zotero; el usuario combina los duplicados en el panel Duplicate Items de Zotero.
- Una referencia por llamada al script; un elemento por solicitud de importación a Zotero.
- El BibTeX se obtiene por negociación de contenido del DOI (`Accept: application/x-bibtex`), que es la versión autorizada, nunca del JSON de CrossRef.
- Nunca omitas la coincidencia entre las dos fuentes ni la comprobación en doi.org, aunque el usuario tenga prisa.
