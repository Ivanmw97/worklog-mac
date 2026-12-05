# Cómo funciona

[← Volver al README](../README.md)

Qué puedes hacer en la app y cómo se comporta.

[Repos y proyectos](#repos-y-proyectos) · [Reuniones](#reuniones) · [Horas sin commits](#horas-sin-commits) · [Cronómetro](#cronómetro) · [Menú de la barra](#menú-de-la-barra) · [Informes y proformas](#informes-y-proformas)

## Repos y proyectos

- Al elegir una carpeta se buscan los repos que tenga dentro, hasta 6 niveles. No se entra en un repo ya encontrado, en carpetas ocultas ni en dependencias (`node_modules`, `Pods`, `build`…).
- Cada fila de la lista es un proyecto: un repo suelto o varios agrupados. Todas se pueden renombrar y quitar desde la lista («…» o clic derecho). Los nombres solo cambian en la app.
- «Ocultar» conserva las horas y se deshace desde Ajustes. «Borrar con sus horas» olvida la fila y sus repos y descarta sus correcciones; las carpetas y Git no se tocan.
- Varios repos pueden sumar en un mismo proyecto. Las horas guardadas conservan la ruta del repo, así que agrupar y desagrupar no las pierde.
- Un repo excluido no se lee y sus horas guardadas se ocultan hasta volver a incluirlo.
- Al eliminar un proyecto, las horas apuntadas directamente a él pasan a uno de sus repos.
- Los ajustes se guardan en `~/Library/Application Support/Worklog/settings.json`.

## Reuniones

- Se conecta en la sección «Reuniones» o en Ajustes › Estimación. Solo se leen los calendarios del Mac que marques, de los últimos 90 días.
- La semana se ve como un calendario, con cada reunión en el color de su proyecto. Mientras no haya calendario conectado se muestran ejemplos que no suman.
- Si el título nombra un proyecto, se propone solo. Si no, se pregunta una vez y la respuesta vale para ese título; «No es trabajo» también se recuerda.
- No cuentan los eventos de todo el día, los rechazados ni los que no han terminado.

## Horas sin commits

- «Añadir horas» sirve para investigación, reuniones y cualquier trabajo que no deja commits.
- Cada entrada admite un tipo de trabajo (de la lista o escrito a mano) y una descripción de varias líneas.
- Se pueden apuntar a un proyecto sin repos, creado desde el mismo formulario.
- «Dar por buena» confirma una estimación sin cambiarla y quita el aviso de commits muy seguidos.

## Cronómetro

- Se elige proyecto (y, si se quiere, tipo y descripción) desde el menú o con el botón «Cronómetro» de la ventana de horas. Al parar se guardan como una entrada editable.
- Sigue contando aunque se cierre la app, porque se guarda la hora de inicio en `~/Library/Application Support/Worklog/timer.json`. Tampoco se detiene si el Mac se duerme: conviene revisar las horas si se quedó encendido.
- Los commits del mismo proyecto hechos mientras corre quedan dentro de esas horas y la estimación no vuelve a contar ese rato. Si son de otro proyecto, se marca el solape.
- Si se borran las horas cronometradas, la estimación de sus commits vuelve a aparecer.
- Menos de un minuto no se guarda.
- La lista muestra primero lo más reciente. Al parar desde la ventana, las horas quedan seleccionadas y marcadas como «Recién guardado».

## Menú de la barra

- Arriba, el cronómetro; debajo, las horas de hoy y de la semana, por día y por proyecto.
- Los avisos de estimaciones sin revisar y de entradas con avisos abren la más reciente.
- Desde abajo se añaden horas, se abre el generador de PDF o la revisión de horas. Los iconos del pie vuelven a leer los commits, abren Ajustes y cierran la app.

## Informes y proformas

- Primero se elige el proyecto; después, arriba se ajustan el tipo de documento y el periodo (este mes, el anterior u otras fechas). Debajo hay tres pestañas: «Contenido» (solo para ese documento), «Cliente e importes» (con un botón para guardar en el proyecto y otro para los predeterminados) y «Apariencia». Hay vista previa y se guarda en PDF o CSV donde se quiera.
- Hay dos diseños de PDF, «Sencillo» y «Clásico». Cambian el aspecto, no las horas ni los importes, y se recuerda el último elegido. El CSV no cambia.
- En «Apariencia» se elige el color (solo en el diseño Clásico), se muestran u ocultan el logo, la fecha de emisión, la tarifa y el importe de cada línea, y se añade una nota final. Los cambios se guardan al momento en el estilo general o, si se activa, en el propio del proyecto. El CSV no cambia.
- «Informe de horas» no lleva importes. «Proforma» aplica la tarifa y, si se escribe, un porcentaje de impuesto.
- La proforma no es una factura y lo dice en cada página. No tiene numeración ni aplica reglas fiscales de ningún país: el idioma solo cambia textos y formatos.
- Por defecto entran solo las horas revisadas, añadidas a mano o cronometradas, y no se muestran los mensajes de commit.
- La tarifa es la del proyecto o, si no tiene, la general. Se guarda en los ajustes de la app y no en el repo, para no acabar en Git. Cambiarla no modifica los PDF ya guardados.
- Cada línea se redondea al minuto y al céntimo; los totales suman esas líneas.
- Las etiquetas están traducidas sin revisión de un hablante nativo.
