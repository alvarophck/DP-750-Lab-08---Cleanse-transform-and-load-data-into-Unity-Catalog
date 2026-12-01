-- Ejercicio 5: joins
SELECT l.property_id, l.city, l.property_type, l.list_price, a.agent_name, a.agency
FROM realestate_lab_alvaro.silver.listings_clean l
INNER JOIN realestate_lab_alvaro.bronze.agents a ON l.agent_id = a.agent_id
ORDER BY l.property_id;

SELECT 'agent_without_listings' AS check_name, CAST(a.agent_id AS STRING) AS value
FROM realestate_lab_alvaro.bronze.agents a
LEFT JOIN realestate_lab_alvaro.silver.listings_clean l ON a.agent_id = l.agent_id
WHERE l.listing_id IS NULL
UNION ALL
SELECT 'unsold_listings', CAST(COUNT(*) AS STRING)
FROM realestate_lab_alvaro.silver.listings_clean l
LEFT JOIN realestate_lab_alvaro.bronze.sales s ON l.property_id = s.property_id
WHERE s.sale_id IS NULL;

-- Ejercicio 6: pivot y unpivot
SELECT * FROM (
  SELECT city, property_type, listing_id FROM realestate_lab_alvaro.silver.listings_clean WHERE status = 'Active'
) PIVOT (COUNT(listing_id) FOR property_type IN ('Apartment', 'House', 'Studio', 'Villa'))
ORDER BY city;

SELECT * FROM realestate_lab_alvaro.bronze.market_stats
UNPIVOT (avg_price FOR month IN (Jan, Feb, Mar, Apr, May, Jun, Jul, Aug, Sep, Oct, Nov, Dec))
ORDER BY city;
