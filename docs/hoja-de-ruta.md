# Hoja de ruta

Propuesta de trabajo para Worklog (Mac) y Worklog Web. En la versión 0.2.0 de Mac están las fuentes de actividad opcionales y los calendarios (parte de las fases 1 a 3); el resto está pendiente.

## Enfoque

Para desarrolladores, incluyendo el diseño y la investigación que forman parte de su trabajo. Horas propuestas a partir de la actividad, siempre como borrador que se revisa. Móvil, Windows y Linux quedan para el final.

## Principios

- Los datos se analizan en el dispositivo. El código no se sube.
- Cada fuente nueva se activa a mano y se puede desactivar.
- La estimación se recalcula; lo corregido por el usuario no se cambia.
- Cuentas y sincronización son opcionales.
- Los cambios de pantallas, campos, textos o flujos se acuerdan antes.

## Fase 1. Estimar mejor

Punto de partida: sesiones con 120 min de separación máxima y 30 min de margen previo. Los commits ya traen líneas y archivos cambiados, que el estimador no usa.

1. **Medición.** Comparar la estimación con las horas corregidas: error medio por entrada y desviación total por semana. Las entradas dadas por buenas sin cambios se cuentan aparte, porque favorecen a la estimación actual. Pruebas solo con datos inventados.
2. **Ajuste por proyecto.** Proponer separación y margen a partir de las correcciones, con un mínimo de datos antes de proponer nada.
3. **Reflog.** Usar cambios de rama y rebases como señal de actividad entre commits.
4. **Tamaño del cambio.** Probar si mejora el margen previo; los archivos generados y los commits de IA pueden distorsionarlo.

Cada paso se queda solo si reduce el error medido.

## Fase 2. Motor por fuentes

Separar la recogida de la estimación: cada fuente entrega eventos con un mismo formato (fuente, inicio, fin opcional, referencia, texto) y el estimador los agrupa. Git pasa a ser la primera fuente y debe dar exactamente los mismos resultados que hoy.

## Fase 3. Calendarios

- **Mac:** EventKit lee las cuentas añadidas en Calendario (iCloud, Google, Exchange, CalDAV) sin código de red propio. Pide permiso y se eligen los calendarios.
- **Archivos `.ics`:** importación para el resto de casos y para la web.
- Un evento se propone como entrada; reglas por calendario o título lo asignan a un proyecto. Los solapes se marcan, como ahora.

## Fase 4. Diseño e investigación

- Tipos de trabajo para diseño e investigación sobre las entradas actuales.
- Carpetas vigiladas (diseños, documentos, notas) asignadas a un proyecto.
- App y ventana activa: se decide aparte, por los permisos y la privacidad que implica.

## Fase 5. Consultar tiempos

Totales y comparativas por proyecto, tipo de trabajo, fuente y periodo, en Mac y en la web.

## Fase 6. Cuentas y sincronización

Opcional: sin cuenta todo sigue funcionando en local. Primero solo subida desde el Mac y lectura en la web. Datos mínimos: proyectos, horas y descripciones; tarifas y mensajes de commit solo si se activan. Backend propuesto: Java con Spring Boot. Cambia la sección de privacidad del README.

## Fase 7. Otras plataformas

iPhone y Android, Windows y Linux.

## Para que escale

- `WorklogCore` sigue dependiendo solo de Foundation; lo propio de macOS queda fuera.
- Formato de intercambio versionado entre Mac, web y backend, en lugar de depender solo del CSV.
- Casos de prueba de estimación en JSON, reutilizables si otra plataforma reimplementa las reglas.
- Antes de la fase 7 se decide si se comparte el núcleo en Swift o se reimplementa.

## Decisiones abiertas

- Peso de los eventos de calendario frente a los commits cuando coinciden.
- Qué carpetas se pueden vigilar y con qué detalle.
- Si este documento debe estar en el repositorio público.
