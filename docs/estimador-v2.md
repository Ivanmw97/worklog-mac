# Estimador v2: especificación

Propuesta sin implementar. Los valores son hipótesis iniciales, no medidas, y no se ajustan a los datos de un usuario concreto.

## Punto de partida

El estimador actual une commits separados por 120 min o menos, suma 30 min antes del primero y termina en el último. No hay todavía datos fiables para medir su precisión: las correcciones existentes son de prueba.

Causas posibles, sin confirmar: margen previo fijo, trabajo posterior al último commit, cortes en pausas sin commits y trabajo que Git no ve.

## Calcular desde varios lados

Con solo commits hay que adivinar. La mejora principal es reunir marcas de actividad independientes, muchas ya guardadas en el equipo.

| Fuente | Qué aporta | Por comprobar |
|---|---|---|
| `reflog` | Operaciones de Git entre commits | Caduca con el tiempo |
| Historial local del editor (VS Code, JetBrains, Android Studio) | Guardados de archivos | Formato y retención de cada editor |
| Sesiones de asistentes de código | Trabajo con IA sin commits | Formato de cada herramienta |
| Historial de terminal | Comandos | Solo sirve si guarda la hora |
| Compilaciones (Xcode, Gradle) | Actividad por proyecto | Qué queda registrado |
| Archivos modificados | Cambios sin confirmar | Solo la última modificación |
| Calendario | Reuniones | Permiso |

### Fusión

1. Cada fuente entrega marcas o tramos con su proyecto. Nunca contenido.
2. Marcas separadas por 15 min o menos forman un tramo observado.
3. El tiempo observado manda. Las reglas de margen y cierre solo rellenan donde no hay señales.
4. Los tramos se unen sin contar dos veces el mismo minuto.
5. La confianza sube cuando coinciden fuentes independientes.
6. La actividad de un asistente sin intervención de la persona se marca aparte y no suma sola.

Cada fuente se activa a mano, se lee en el dispositivo y se guarda solo hora, proyecto y fuente.

### Referencia para validar

Sesiones controladas: trabajar con el cronómetro en marcha, anotando las pausas, y comparar después v1, v2 y cada fuente por separado. Las pruebas de la app no cuentan.

## Reglas

Se aplican cuando solo hay commits y para rellenar entre tramos observados.

### 1. Señales

| Señal | Uso | Entrega |
|---|---|---|
| Commit (fecha de autor) | Ancla principal | v2.0 |
| Cronómetro | Tiempo medido; cubre la estimación | v2.0 |
| `reflog` de `HEAD` (checkout, reset, rebase, amend) | Actividad entre commits | v2.1 |
| Calendario y archivos modificados | Actividad sin Git | fases 3 y 4 |

La fecha de commit no cuenta como actividad: cambia al reescribir el historial. Del `reflog` no cuentan `clone`, `fetch` ni `pull`.

### 2. Ráfagas

Commits separados por 2 min o menos del anterior forman un solo momento de actividad. Sus líneas se suman.

### 3. Tamaño

`líneas` = añadidas + borradas, sin archivos generados: bloqueos de dependencias (`package-lock.json`, `yarn.lock`, `pnpm-lock.yaml`, `Podfile.lock`, `Package.resolved`, `Cargo.lock`), `dist/`, `build/`, `*.min.*` y binarios. Requiere conservar las líneas por archivo al leer `--numstat`.

### 4. Margen previo

`L = 20 + 25 · log2(1 + líneas / 50)` minutos, con máximo 180.

| Líneas | 0 | 50 | 150 | 350 | 3150 o más |
|---|---|---|---|---|---|
| Margen (min) | 20 | 45 | 70 | 95 | 170 a 180 |

### 5. Unir o cortar

Dos momentos separados por `g` minutos son la misma sesión si `g ≤ max(90, L del segundo + C)`, con `C = 10`. Una señal intermedia divide el hueco y la regla se aplica a cada tramo.

### 6. Cierre

Cada sesión suma `C = 10` min tras su último momento de actividad.

### 7. Límites

- Ningún minuto cuenta dos veces: el margen no empieza antes del final de la sesión anterior, y el cierre no pasa del inicio de la siguiente.
- Lo medido por el cronómetro no se vuelve a estimar.
- El tiempo previo a un commit se asigna a su proyecto, como ahora.

### 8. Rango y confianza

Cada entrada calcula mínimo, probable y máximo.

- **Mínimo:** huecos de más de 60 min cortados y margen de 15 min.
- **Probable:** las reglas anteriores.
- **Máximo:** huecos de hasta 240 min unidos y margen `1,5 · L`, con máximo 240.
- **Confianza baja:** ráfaga al inicio de sesión, o máximo mayor que el doble del mínimo.

Enseñarlo en la app cambia la pantalla: se acuerda aparte.

## Primera simulación

`python3 scripts/simulacion.py`: 5000 jornadas inventadas por perfil, editor disponible en el 80 %. Sesgo respecto al tiempo trabajado inventado:

| Perfil | v1 | v2 | Fusión |
|---|---|---|---|
| Commits frecuentes | +4 % | +29 % | −1 % |
| Pocos commits grandes | −49 % | +1 % | −13 % |
| Con asistente de IA | +13 % | +58 % | +2 % |
| Investigación | −75 % | −60 % | −44 % |

- **Las reglas v2 de este documento inflan las horas** con commits frecuentes o con IA. No se implementan con estos valores.
- La fusión queda más equilibrada, pero depende de la cobertura: sin historial del editor equivale a v2.
- Los sesgos medios esconden errores por día de entre el 14 % y el 44 % en la fusión.
- Son resultados sobre supuestos propios. Sirven para descartar reglas, no para afirmar precisión.

La fusión simulada añade 5 min a cada tramo observado y usa el margen por tamaño solo en tramos sin más señales.

## Fusión implementada

`FusionEstimator`, solo accesible con `worklog-cli --compare`; la app sigue usando v1.

- Fuentes: `reflog` (sin las entradas de commit, clonado ni descarga), historial local de VS Code y mensajes escritos en Claude Code.
- Marcas separadas 15 min o menos forman un tramo; se añaden 5 min a cada extremo.
- Un tramo con solo commits suma 30 min antes, o se une al anterior si hay 90 min o menos.
- No incluye todavía correcciones ni cronómetro.

Sustituye a la fusión de la primera simulación, que usaba el margen por tamaño. Sesgo con editor en el 80 %: −7 %, −24 %, −8 % y −47 % (mismo orden de perfiles). Sin editor: 0 %, −51 %, +9 % y −75 %. Prefiere quedarse corta a inflar.

## Escenarios de aceptación

Datos inventados. `C` incluido.

| # | Situación | Resultado probable |
|---|---|---|
| 1 | Un commit de 50 líneas | 55 min |
| 2 | Commits de 50 y 0 líneas separados 60 min | 115 min |
| 3 | Commits de 50 y 0 líneas separados 150 min | dos sesiones: 55 y 30 min |
| 4 | Como 3, con una señal de `reflog` a mitad | una sesión de 205 min |
| 5 | Commits de 50 y 3150 líneas separados 150 min | una sesión de 205 min |
| 6 | 5 commits en 2 min que suman 350 líneas | 107 min, confianza baja |
| 7 | 50 líneas de código y 5000 en `package-lock.json` | 55 min |
| 8 | Cronómetro que cubre un commit | solo cuentan las horas medidas |
| 9 | Commit reescrito con la misma fecha de autor | mismo resultado |
| 10 | Dos sesiones muy próximas a su margen | sin solapes |

## Compatibilidad

- Las correcciones guardadas no cambian: siguen ligadas a sus commits.
- v1 se conserva hasta comparar. `worklog-cli --accuracy` mostrará ambas.
- Los ajustes actuales de separación y margen solo afectan a v1. Qué ajustes tendrá v2 en la app se decide antes de activarlo.

## Cuándo sustituye a v1

1. Pasan los escenarios.
2. Reduce el error frente a horas cronometradas o corregidas con seguridad, sin haber cambiado valores para lograrlo.
3. No empeora el sesgo hasta inflar horas: facturar de más es peor que quedarse corto.

## Entregas

0. **Sondeo:** comprobar qué fuentes existen, cuánta historia guardan y cuántas marcas dan. Solo recuentos y fechas.
1. **v2.0:** ráfagas, archivos generados, margen variable, cierre y comparación en el CLI.
2. **v2.1:** motor de fusión con `reflog` y las dos fuentes que mejor salgan del sondeo.
3. **v2.2:** rango y confianza.
