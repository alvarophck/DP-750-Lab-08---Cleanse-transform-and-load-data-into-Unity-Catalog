-- Ejercicio 3: DECIMAL frente a DOUBLE
SELECT 0.1D + 0.2D = 0.3D AS double_equal,
       CAST(0.1 AS DECIMAL(2,1)) + CAST(0.2 AS DECIMAL(2,1)) = CAST(0.3 AS DECIMAL(2,1)) AS decimal_equal;

-- Tabla silver con tipos explicitos
CREATE OR REPLACE TABLE realestate_lab_alvaro.silver.listings_typed AS
SELECT CAST(listing_id AS INT) AS listing_id, CAST(property_id AS STRING) AS property_id,
       CAST(agent_id AS INT) AS agent_id, CAST(city AS STRING) AS city,
       CAST(property_type AS STRING) AS property_type, CAST(bedrooms AS INT) AS bedrooms,
       CAST(bathrooms AS INT) AS bathrooms, CAST(sqm AS INT) AS sqm,
       CAST(list_price AS DECIMAL(12,2)) AS list_price, CAST(listing_date AS DATE) AS listing_date,
       CAST(status AS STRING) AS status, CAST(last_updated AS TIMESTAMP) AS last_updated
FROM realestate_lab_alvaro.bronze.listings;
DESCRIBE TABLE realestate_lab_alvaro.silver.listings_typed;

-- TIMESTAMP frente a TIMESTAMP_NTZ
CREATE OR REPLACE TEMP VIEW viewing_appointments AS
SELECT * FROM VALUES
 ('PROP-001', TIMESTAMP '2025-03-15 10:00:00', TIMESTAMP_NTZ '2025-03-15 10:00:00'),
 ('PROP-002', TIMESTAMP '2025-03-16 14:30:00', TIMESTAMP_NTZ '2025-03-16 14:30:00'),
 ('PROP-003', TIMESTAMP '2025-03-17 09:15:00', TIMESTAMP_NTZ '2025-03-17 09:15:00')
AS t(property_id, appt_ts, appt_ntz);
SET TIME ZONE 'America/New_York';
SELECT property_id, appt_ts, appt_ntz FROM viewing_appointments;
SET TIME ZONE 'UTC';
SELECT property_id, appt_ts, appt_ntz FROM viewing_appointments;

-- Tipos complejos
CREATE OR REPLACE TEMP VIEW listings_enriched AS
SELECT * FROM VALUES
 ('PROP-001', array('garden','garage'), map('energy_label','A','heating','gas'), named_struct('street','Damrak 1','city','Amsterdam','postal_code','1012LG')),
 ('PROP-002', array('balcony','elevator'), map('energy_label','B','heating','district'), named_struct('street','Coolsingel 10','city','Rotterdam','postal_code','3011AD')),
 ('PROP-003', array('pool','garden','garage'), map('energy_label','C','heating','electric'), named_struct('street','Oudegracht 5','city','Utrecht','postal_code','3511AB'))
AS t(property_id, amenities, features, address);
SELECT property_id, amenities[0] AS first_amenity, features['energy_label'] AS energy_label, address.city AS city
FROM listings_enriched;
