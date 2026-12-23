# Cómo llenar `reports/stepBystep.qmd`

`stepBystep.qmd` es el **documento de métodos** del proyecto: explica, con la calidad de un manuscrito, *cómo funciona el flujo de análisis y por qué se diseñó así*. Complementa a `findings.qmd`, que registra lo que produjo.

## La regla que lo define

**Método y justificación, no resultados.** Los números de cada corrida y la historia de las decisiones van en `findings.qmd`. Quien quiera saber «qué encontramos» va allí; quien quiera saber «cómo lo reproduzco y por qué este estimador» viene aquí. Puede haber un resumen breve de resultados preliminares; el detalle va en el registro de resultados.

## Estructura

Se lee como los Métodos de un artículo científico; eso lo hace reproducible y obliga a defender cada decisión de diseño:

1. **Entrada** (un párrafo sin numerar): el problema, el enfoque y la arquitectura del flujo de análisis.
2. **Antecedentes y decisiones de diseño:** primero las restricciones y luego las decisiones que se derivan de ellas, cada una justificada y citada. Incluye al menos una **alternativa descartada y por qué se descartó**.
3. **Descripción general del flujo de análisis:** cada script o paso, con su función en una línea.
4. **Métodos:** una subsección numerada por paso, con el script en el encabezado: `## 2. Filtrado de SNP (02_filter.R)`.
5. **Disponibilidad de software y datos:** las versiones de las herramientas y, donde importe, por qué importa la versión.
6. **Referencias:** lista completa en formato autor-año.

## Qué contiene cada subsección de métodos

1. **Qué hace el paso**, en prosa científica («Se conservaron los loci con un call rate de al menos 0.95»).
2. **La definición formal:** el estimador o modelo como ecuación, si existe.
3. **Los parámetros y sus valores por defecto**, con el mismo nombre que en el código (`MIN_CALL_RATE = 0.95`), para que el documento sirva también de referencia de parámetros.
4. **La justificación, con citas:** por qué este estimador, umbral o diseño.
5. **Los obstáculos para la reproducibilidad** que pueden impedir repetir bien el paso, con su motivo. Por ejemplo: un ordenamiento que trataba los nombres de los cromosomas como texto ponía `chr10` antes de `chr2` y desplazaba las ventanas, hasta que se corrigió el orden.

## Tono

- Registro de manuscrito: presente para lo que hace el método, pasado para lo que se ejecutó; casi siempre en tercera persona.
- Las citas sostienen el diseño: una decisión sin cita ni motivo parece arbitraria.
- Ecuaciones en bloque para los estimadores definidos; notación matemática en línea para los símbolos.
- Nombra el código con precisión: scripts, parámetros, rutas de salida.
- Anota con fecha los cambios de método dentro del paso correspondiente, presentados como cambio de método y con su justificación.

## stepBystep y findings

| | `stepBystep.qmd` | `findings.qmd` |
|---|---|---|
| Responde | ¿Cómo funciona y por qué? | ¿Qué produjo y qué se deriva de ello? |
| Registro | Sección de métodos: con citas, casi todo impersonal | Bitácora: basada en evidencia y orientada a decisiones |
| Se apoya en | La literatura y el método formal | Scripts, archivos y corridas |
| Estructura | Secciones estables | Secciones numeradas que solo se agregan; las posteriores, con fecha |
| Cambia | Poco, cuando cambia el método | Con frecuencia, conforme llegan resultados |

## El encabezado

La plantilla define `bibliography: references.bib` (en `reports/`) para que aparezcan las citas, además de las secciones numeradas y la tabla de contenido. Conserva las tres cosas.
