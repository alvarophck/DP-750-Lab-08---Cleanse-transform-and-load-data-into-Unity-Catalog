-- Ejercicio 4: duplicados
SELECT property_id, COUNT(*) AS num_rows, MAX(listing_id) AS latest_listing_id
FROM realestate_lab_alvaro.bronze.listings GROUP BY property_id HAVING COUNT(*) > 1 ORDER BY property_id;

CREATE OR REPLACE TABLE realestate_lab_alvaro.silver.listings_dedup AS
SELECT * FROM realestate_lab_alvaro.silver.listings_typed
QUALIFY ROW_NUMBER() OVER (PARTITION BY property_id ORDER BY listing_id DESC) = 1;

SELECT (SELECT COUNT(*) FROM realestate_lab_alvaro.silver.listings_typed) AS before_rows,
       COUNT(*) AS after_rows, COUNT(DISTINCT property_id) AS distinct_properties
FROM realestate_lab_alvaro.silver.listings_dedup;
