# Cómo llenar `reports/findings.qmd`

`findings.qmd` es el **registro de resultados** del proyecto: un documento al que solo se le agrega contenido y que recoge *qué produjo el análisis y qué se concluye de ello*. Un colaborador, o tú dentro de seis meses, debería poder leerlo y entender los resultados sin volver a ejecutar nada.

## La regla que lo define

**Resultados, no métodos.** Cómo funciona el flujo de análisis va en `stepBystep.qmd`. Si te descubres explicando cómo se ejecuta algo, llévalo allí; aquí di qué produjo y qué significa. Empieza con una entrada breve que lo aclare:

> Este documento registra los resultados de la estimación del tamaño efectivo de las poblaciones del río. Los métodos se describen en `stepBystep.qmd`; aquí se registra qué produjo el análisis y qué se concluye de ello.

## Estructura

El registro crece durante la vida del proyecto, así que es una serie de secciones numeradas e independientes, no un único apartado de Resultados y Discusión. Las primeras siguen el orden del flujo de análisis (muestras → filtrado → estimación → evaluación). Las posteriores son **entradas con fecha**, a medida que llegan nuevos análisis, correcciones y decisiones: `# 9. Nueva estimación de Ne sin parientes de primer grado (2026-03-02)`. Usa subsecciones `##` para el detalle.

## Qué contiene cada resultado, en este orden

1. **Qué se produjo:** el número, la tabla o el archivo, con su origen. Indica el script y las líneas, el archivo de salida y el valor de los parámetros. Quien lea debe poder encontrar de dónde salió cada número.
2. **Qué significa:** la interpretación de fondo (biológica, estadística, operativa). Un número solo no es un resultado.
3. **La consecuencia:** una decisión, una recomendación, un seguimiento, o «validado / pendiente».

## Tipos de sección que conviene reutilizar

- **Embudo por etapa:** cantidades de entrada → salida con porcentajes de retención, en un bloque de ancho fijo, y después la interpretación.
- **Tabla de estimaciones:** una fila por grupo, cada una interpretada; señala los casos especiales (con tope, NA) y qué implican para los pasos siguientes.
- **Registro de decisión:** qué se decidió, la evidencia y el motivo. Registra también lo descartado: experimento, resultado, decisión, lección.
- **Evaluación:** métricas en cada condición, con la celda decisiva en **negrita**, y luego una recomendación por orden de preferencia con sus ventajas y desventajas.
- **Error o auditoría (con fecha):** causa raíz, corrección y cómo reconocer el problema la próxima vez.
- **Estado:** una lista explícita de «validado / pendiente», para que se sepa qué tan firme es cada resultado.

## Tono

- Cuantifica en vez de calificar: «la retención subió al 34 %», no «mejoró considerablemente». Da el n y el umbral.
- Vincula cada afirmación con un script, un archivo o un parámetro.
- Di de qué corrida sale cada número (piloto o completa; con los datos de ajuste o con datos reservados) cuando importe.
- Indica las limitaciones en el mismo lugar, con su magnitud.
- Tablas para comparar; bloques de ancho fijo para embudos y cuantiles.

## Convenciones para un registro de larga duración

- **Lleva el detalle a archivos aparte** (un barrido de parámetros, un registro de depuración) y cita sus rutas; aquí quedan el resultado y su importancia.
- **Haz referencias cruzadas por número de sección.** Cuando una sección posterior ponga a prueba una predicción anterior, dilo («menor, como se predijo en §7»).
- **Deja a la vista las predicciones equivocadas.** Registra la contradicción y por qué engañó el razonamiento anterior; no lo borres.
- **Mantén una oración citable** con el resultado principal y precísala en su lugar conforme se acumule evidencia.
- **Enumera las decisiones cerradas** (umbrales, nombres, recodificaciones), para que las secciones posteriores no las reabran sin advertirlo.
- **Organiza los resultados inesperados como hipótesis numeradas** (H1, H2, …), cada una marcada como rechazada, con prueba decisiva o pendiente, junto con su evidencia.

## El encabezado

La plantilla genera un HTML autónomo, con secciones numeradas y tabla de contenido; incluye un bloque `pdf:` comentado para generar PDF. Conserva `number-sections: true`, porque las referencias cruzadas del registro usan los números de sección.
