-- Ejercicio 1: plataforma (catalogo propio realestate_lab_alvaro porque realestate_lab puede estar ocupado)
CREATE CATALOG IF NOT EXISTS realestate_lab_alvaro;
CREATE SCHEMA IF NOT EXISTS realestate_lab_alvaro.bronze;
CREATE SCHEMA IF NOT EXISTS realestate_lab_alvaro.silver;
CREATE VOLUME IF NOT EXISTS realestate_lab_alvaro.bronze.raw_files;
SHOW SCHEMAS IN realestate_lab_alvaro;

-- Ejercicio 2: perfilado
ANALYZE TABLE realestate_lab_alvaro.bronze.listings COMPUTE STATISTICS FOR ALL COLUMNS;
DESCRIBE TABLE EXTENDED realestate_lab_alvaro.bronze.listings;
DESCRIBE TABLE EXTENDED realestate_lab_alvaro.bronze.listings list_price;

-- Metricas del monitor Snapshot (tabla generada por Data profiling)
SELECT column_name, data_type, count, num_nulls, distinct_count, min, max
FROM realestate_lab_alvaro.bronze.listings_profile_metrics
WHERE column_name <> ':table'
ORDER BY column_name;
