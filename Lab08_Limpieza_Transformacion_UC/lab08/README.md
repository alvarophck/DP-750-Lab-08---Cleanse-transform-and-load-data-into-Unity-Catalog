# Lab 08 - Limpiar, transformar y cargar datos en Unity Catalog

Práctica del módulo DP-750 sobre Azure Databricks (workspace `adb-dp750`, compute Serverless). El caso es el de Pristine Properties, una inmobiliaria holandesa con cuatro tablas: anuncios (`listings`), agentes (`agents`), ventas (`sales`) y estadísticas de mercado en formato ancho (`market_stats`).

Todo el trabajo está en el notebook `notebook/Lab08_Limpieza_Transformacion_UC.ipynb` y en los scripts de la carpeta `sql/`. Las capturas de la carpeta `img/` son las originales, sin recortar ni retocar.

## Incidencias y decisiones

- El catálogo del enunciado se llama `realestate_lab`. Como ya me pasó con otros labs, uso un catálogo propio, `realestate_lab_alvaro`, para no chocar con catálogos de otros usuarios. Todas las rutas del enunciado cambian solo en ese nombre.
- Los CSV del enunciado los he escrito yo en el volume `bronze.raw_files` con `dbutils.fs.put` y luego los he cargado con `spark.read` con `inferSchema` a las tablas bronze (33 anuncios, 8 agentes, 3 ventas y 7 filas de mercado).
- La cuenta no tiene ningún SQL warehouse disponible. Por eso el dashboard que genera el monitor de Data profiling se abre pero no puede mostrar datos (captura 12). Para ver las métricas de perfilado he consultado directamente la tabla de métricas que crea el monitor, `listings_profile_metrics` (captura 13).
- Los resultados de las celdas de limpieza, joins y pivot se calculan sobre la tabla ya depurada (`silver.listings_clean`, 28 filas), así que algunos números no coinciden con los del enunciado, que parte de los datos sin limpiar. Lo indico en cada apartado.

## Ejercicio 1 - Plataforma

Creo el catálogo, los esquemas `bronze` y `silver` y el volume. `SHOW SCHEMAS` confirma que existen.

![Esquemas creados](img/lab08_01.jpg)

Después cargo los cuatro CSV y compruebo los recuentos: 33 filas en `listings`, 8 en `agents`, 3 en `sales` y 7 en `market_stats`.

![Recuento de tablas](img/lab08_02.jpg)

## Ejercicio 2 - Perfilado de los datos

Primero calculo estadísticas con `ANALYZE TABLE ... COMPUTE STATISTICS FOR ALL COLUMNS` y reviso los tipos con `DESCRIBE TABLE EXTENDED`. `list_price` se ha inferido como `double`, que no es lo ideal para dinero y lo corrijo en el ejercicio 3.

![DESCRIBE EXTENDED de listings](img/lab08_03.jpg)

`DESCRIBE TABLE EXTENDED` sobre `list_price` muestra mínimo 129999.99, máximo 1249999.99, 2 nulos y 31 valores distintos.

![Estadísticas de list_price](img/lab08_04.jpg)

Con PySpark, `describe()` da recuento, media, desviación, mínimo y máximo por columna. Se ve que `bedrooms` tiene 29 valores no nulos de 33 y `bathrooms` 30.

![describe() de PySpark](img/lab08_05.jpg)

### Perfil de datos en Catalog Explorer

Esta parte no se hace en el notebook. En Catalog Explorer abro `realestate_lab_alvaro.bronze.listings`, pestaña Quality, y pulso Enable.

![Pestaña Quality](img/lab08_06.jpg)

En Data Quality Monitoring, bajo Data profiling, pulso Configure.

![Diálogo de Data Quality Monitoring](img/lab08_07.jpg)

En Create monitor elijo el tipo de perfil.

![Create monitor](img/lab08_08.jpg)

Selecciono Snapshot, que calcula las métricas sobre toda la tabla.

![Profile type Snapshot](img/lab08_09.jpg)

Tras pulsar Create el monitor queda en estado pendiente.

![Monitor pendiente](img/lab08_10.jpg)

Pasados unos minutos ya aparecen los botones View dashboard y View refresh history.

![Monitor activo](img/lab08_11.jpg)

Al abrir el dashboard, la cuenta no tiene SQL warehouse y el selector responde "No results found", así que no se pueden pintar los widgets.

![Dashboard sin SQL warehouse](img/lab08_12.jpg)

Como alternativa consulto la tabla de métricas del monitor. Aquí se ven recuentos, nulos y valores distintos de todas las columnas: `bedrooms` tiene 4 nulos, `bathrooms` 3, `list_price` 2 y `status` 1, y `property_id` aparece con 31 valores distintos sobre 33 filas. Ese recuento del monitor es una estimación aproximada: el número real de propiedades distintas es 30, como se comprueba en el ejercicio 4.

![Métricas del perfil](img/lab08_13.jpg)

## Ejercicio 3 - Tipos de datos

Comparo `DOUBLE` y `DECIMAL`. Con `DOUBLE`, `0.1 + 0.2 = 0.3` da `false` por el error de representación binaria; con `DECIMAL(2,1)` da `true`. Por eso el dinero se guarda como `DECIMAL`.

![DOUBLE frente a DECIMAL](img/lab08_14.jpg)

Creo `silver.listings_typed` con conversiones explícitas, `list_price` como `DECIMAL(12,2)`, `listing_date` como `DATE` y `last_updated` como `TIMESTAMP`.

![Esquema de listings_typed](img/lab08_15.jpg)

Para la zona horaria creo la vista temporal `viewing_appointments` con una columna `TIMESTAMP` y otra `TIMESTAMP_NTZ`. Con la sesión en `America/New_York` el `TIMESTAMP` se desplaza cuatro horas (10:00 pasa a 06:00) y el `TIMESTAMP_NTZ` no cambia.

![Zona horaria America/New_York](img/lab08_16.jpg)

Al volver a `UTC` ambos vuelven a mostrar 10:00, 14:30 y 09:15.

![Zona horaria UTC](img/lab08_17.jpg)

Por último, la vista `listings_enriched` tiene un `ARRAY<STRING>`, un `MAP<STRING,STRING>` y un `STRUCT`. Accedo a ellos con `amenities[0]`, `features['energy_label']` y `address.city`.

![Tipos complejos](img/lab08_18.jpg)

## Ejercicio 4 - Duplicados y valores nulos

Agrupando por `property_id` aparecen tres propiedades repetidas: PROP-001, PROP-002 y PROP-003, cada una con dos filas. El listado más reciente es el de mayor `listing_id` (6, 12 y 23).

![Propiedades duplicadas](img/lab08_19.jpg)

Para quedarme con la fila más reciente uso `QUALIFY ROW_NUMBER() OVER (PARTITION BY property_id ORDER BY listing_id DESC) = 1`. Pasa de 33 a 30 filas, una por propiedad.

![Deduplicación con QUALIFY](img/lab08_20.jpg)

En PySpark hago lo mismo con `dropDuplicates(["property_id"])` (33 a 30), elimino los anuncios sin precio con `dropna(subset=["list_price"])` (33 a 31) y compruebo `fillna` sobre `bedrooms`, `bathrooms` y `status`. La tabla final `silver.listings_clean` combina deduplicación, descarte de precios nulos y relleno de habitaciones y baños con 0: queda en 28 filas.

![Recuentos de la limpieza](img/lab08_21.jpg)

## Ejercicio 5 - Joins

El `INNER JOIN` entre `listings_clean` y `agents` devuelve las 28 filas, porque todos los anuncios tienen un agente válido.

![INNER JOIN](img/lab08_22.jpg)

Con `LEFT JOIN` busco dos cosas. Los agentes sin anuncios: solo el 108, Robert Mulder. Los anuncios sin venta: 25, que son los 28 anuncios limpios menos las 3 ventas registradas (PROP-005, PROP-011 y PROP-016). En el enunciado salen 30 porque parte de la tabla sin eliminar los anuncios sin precio.

![LEFT JOIN](img/lab08_23.jpg)

## Ejercicio 6 - Pivot y unpivot

`PIVOT` convierte los tipos de propiedad en columnas y cuenta los anuncios activos por ciudad. Las combinaciones que no existen quedan en `NULL`. Las cifras difieren de las del enunciado (por ejemplo, Ámsterdam tiene 2 apartamentos y no 3) porque ya no hay duplicados ni anuncios sin precio.

![PIVOT](img/lab08_24.jpg)

`UNPIVOT` hace la operación contraria sobre `market_stats`: pasa los doce meses a filas y deja `city`, `month` y `avg_price`, es decir, 7 ciudades por 12 meses = 84 filas.

![UNPIVOT](img/lab08_25.jpg)

## Contenido del zip

- `README.md`: este documento.
- `img/`: capturas originales.
- `sql/`: scripts SQL y PySpark por ejercicio.
- `notebook/Lab08_Limpieza_Transformacion_UC.ipynb`: notebook con el código de todos los ejercicios.
