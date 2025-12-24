use energydb2;

select *from consumption;

----------------------------- Data Analysis Questions-------------------------
# --I General & Comparative Analysis

-#-1. What is the total emission per country for the most recent year available?

SELECT 
    country, SUM(emission) AS total_emission
FROM
    emission_3
WHERE
    year = (SELECT 
            MAX(year)
        FROM
            emission_3)
GROUP BY country
ORDER BY total_emission DESC;

-- 2.What are the top 5 countries by GDP in the most recent year?

SELECT 
    country, round(Value) as GDP
FROM
    gdp_3
WHERE
    year = (SELECT 
            MAX(year)
        FROM
            gdp_3)
ORDER BY Value DESC
LIMIT 5; 



-- 3.Compare energy production and consumption by country and year.

SELECT 
    p.country,
    p.year,
    SUM(p.production) AS total_production,
    SUM(c.consumption) AS total_consumption,
    (SUM(p.production) - SUM(c.consumption)) AS energy_balance
FROM production p
JOIN consumption c
    ON p.country = c.country
    AND p.year = c.year
GROUP BY p.country, p.year
ORDER BY p.country, p.year;

-- energy_balance > 0 → Energy surplus

-- energy_balance < 0 → Energy deficit

-- energy_balance = 0 → Balanced






-#-4. Which energy types contribute most to emissions across all countries?




SELECT 
    energy_type,
    SUM(emission) AS total_emission,
    ROUND(
        SUM(emission) * 100.0 / 
        (SELECT SUM(emission) FROM emission_3), 
        2
    ) AS emission_percentage
FROM emission_3
GROUP BY energy_type
ORDER BY total_emission DESC;




 







-- Trend Analysis Over Time
-- 1.How have global emissions changed year over year?

SELECT 
    year,
    SUM(emission) AS total_global_emission,
    SUM(emission) 
      - LAG(SUM(emission)) OVER (ORDER BY year) AS yoy_change
FROM emission_3
GROUP BY year
ORDER BY year;


-- 2.What is the trend in GDP for each country over the given years?



SELECT 
    Country,
    year,
    Value AS gdp,
   round( Value - LAG(Value) OVER (PARTITION BY Country ORDER BY year)) AS yoy_gdp_change
FROM gdp_3
ORDER BY Country, year;



-- 3.How has population growth affected total emissions in each country?
 
SELECT 
    e.country,
    e.year,
    p.Value AS population,
    SUM(e.emission) AS total_emission,
    ROUND(SUM(e.emission) / p.Value, 6) AS emission_per_capita
FROM emission_3 e
JOIN population p
    ON e.country = p.countries
    AND e.year = p.year
GROUP BY e.country, e.year, p.Value
ORDER BY e.country, e.year;


-- 4.Has energy consumption increased or decreased over the years for major economies?

SELECT 
    c.country,
    c.year,
    SUM(c.consumption) AS total_consumption
FROM consumption c
JOIN (
    SELECT Country
    FROM gdp_3
    WHERE year = (SELECT MAX(year) FROM gdp_3)
    ORDER BY Value DESC
    LIMIT 5
) top_gdp
    ON c.country = top_gdp.Country
GROUP BY c.country, c.year
ORDER BY c.country, c.year;



-- 5. What is the average yearly change in emissions per capita for each country?

SELECT 
    country,
    ROUND(AVG(yoy_change), 6) AS avg_yearly_change_per_capita
FROM (
    SELECT 
        country,
        year,
        per_capita_emission 
          - LAG(per_capita_emission) OVER (PARTITION BY country ORDER BY year)
          AS yoy_change
    FROM emission_3
) t
WHERE yoy_change IS NOT NULL
GROUP BY country
ORDER BY avg_yearly_change_per_capita DESC;


-- Ratio & Per Capita Analysis
#---1. What is the emission-to-GDP ratio for each country by year?

SELECT 
    e.country,
    e.year,
    SUM(e.emission) AS total_emission,
    g.Value AS gdp,
    ROUND(SUM(e.emission) / g.Value, 6) AS emission_to_gdp_ratio
FROM emission_3 e
JOIN gdp_3 g
    ON e.country = g.Country
    AND e.year = g.year
GROUP BY e.country, e.year, g.Value
ORDER BY e.country, e.year;


#-- 2.What is the energy consumption per capita for each country over the last decade?

SELECT 
    c.country,
    c.year,
    SUM(c.consumption) AS total_consumption,
    p.Value AS population,
    ROUND(SUM(c.consumption) / p.Value, 6) AS consumption_per_capita
FROM consumption c
JOIN population p
    ON c.country = p.countries
    AND c.year = p.year
WHERE c.year >= (SELECT MAX(year) - 9 FROM consumption)
GROUP BY c.country, c.year, p.Value
ORDER BY  consumption_per_capita desc;

#-- 3.How does energy production per capita vary across countries?

SELECT 
    pr.country,
    pr.year,
    SUM(pr.production) AS total_production,
    p.Value AS population,
    ROUND(SUM(pr.production) / p.Value, 6) AS production_per_capita
FROM production pr
JOIN population p
    ON pr.country = p.countries
    AND pr.year = p.year
GROUP BY pr.country, pr.year, p.Value
ORDER BY production_per_capita DESC;

#-- 4.Which countries have the highest energy consumption relative to GDP?

SELECT 
    c.country,
    c.year,
    SUM(c.consumption) AS total_consumption,
    g.Value AS gdp,
    ROUND(SUM(c.consumption) / g.Value, 6) AS consumption_to_gdp_ratio
FROM consumption c
JOIN gdp_3 g
    ON c.country = g.Country
    AND c.year = g.year
GROUP BY c.country, c.year, g.Value
ORDER BY consumption_to_gdp_ratio DESC;


#-- 5. What is the correlation between GDP growth and energy production growth?
SELECT 
    g1.Country,
    g1.year,
    (g1.Value - g2.Value) AS gdp_growth,
    (p1.total_production - p2.total_production) AS production_growth
FROM gdp_3 g1
JOIN gdp_3 g2
    ON g1.Country = g2.Country
    AND g1.year = g2.year + 1
JOIN (
    SELECT country, year, SUM(production) AS total_production
    FROM production
    GROUP BY country, year
) p1
    ON g1.Country = p1.country
    AND g1.year = p1.year
JOIN (
    SELECT country, year, SUM(production) AS total_production
    FROM production
    GROUP BY country, year
) p2
    ON g2.Country = p2.country
    AND g2.year = p2.year;



-- Global Comparisons

#---1. What are the top 10 countries by population and how do their emissions compare?

SELECT 
    p.countries AS country,
    p.Value AS population,
    SUM(e.emission) AS total_emission
FROM population p
JOIN emission_3 e
    ON p.countries = e.country
    AND p.year = e.year
WHERE p.year = (
    SELECT MAX(p2.year)
    FROM population p2
    JOIN emission_3 e2
        ON p2.year = e2.year
)
GROUP BY p.countries, p.Value
ORDER BY total_emission DESC
LIMIT 10;



-#--2. Which countries have improved (reduced) their per capita emissions the most over the last decade?(compare 2022 and 2023 per capita  emission difference) 
SELECT 
    e1.country,
    ROUND(
        e2.per_capita_emission - e1.per_capita_emission,
        6
    ) AS per_capita_emission_change
FROM emission_3 e1
JOIN emission_3 e2
    ON e1.country = e2.country
WHERE e1.year = (SELECT MIN(year) FROM emission_3)
  AND e2.year = (SELECT MAX(year) FROM emission_3)
ORDER BY per_capita_emission_change ASC;



#-- 3. What is the global share (%) of emissions by country?

SELECT 
    country,
    ROUND(
        SUM(emission) * 100.0 / 
        (SELECT SUM(emission) FROM emission_3),
        2
    ) AS emission_share_percentage
FROM emission_3
GROUP BY country
ORDER BY emission_share_percentage DESC;


#-- 4. What is the global average GDP, emission, and population by year?

SELECT
    g.year,
    ROUND(g.avg_gdp, 2) AS avg_gdp,
    ROUND(e.avg_emission, 2) AS avg_emission,
    ROUND(p.avg_population, 2) AS avg_population
FROM (
    SELECT 
        year, 
        AVG(Value) AS avg_gdp
    FROM gdp_3
    GROUP BY year
) g
JOIN (
    SELECT 
        year, 
        AVG(emission) AS avg_emission
    FROM emission_3
    GROUP BY year
) e 
    ON g.year = e.year
JOIN (
    SELECT 
        year, 
        AVG(Value) AS avg_population
    FROM population
    GROUP BY year
) p 
    ON g.year = p.year
ORDER BY g.year;


