-- SMARTAN DATABASE (MySQL)
CREATE DATABASE IF NOT EXISTS smartan;
USE smartan;

CREATE DATABASE IF NOT EXISTS smartan;
USE smartan;

-- COUNTRY METADATA

CREATE TABLE country_metadata (
    country VARCHAR(255) PRIMARY KEY,
    population BIGINT,
    source VARCHAR(255)
);


-- DATA DICTIONARY
CREATE TABLE crossfit_dictionary (
    field_name VARCHAR(255) PRIMARY KEY,
    description TEXT,
    table_name VARCHAR(255),
    data_type VARCHAR(255)
);

-- ATHLETES MEN TABLE
CREATE TABLE athletes_men (
    height FLOAT,
    affiliateid VARCHAR(50),
    countryoforiginname VARCHAR(255),
    weight FLOAT,
    affiliatename VARCHAR(255),
    status VARCHAR(255),
    bibid VARCHAR(50),
    profilepics3key VARCHAR(255),
    competitorid VARCHAR(50) PRIMARY KEY,
    firstname VARCHAR(255),
    gender CHAR(1),
    age INT,
    lastname VARCHAR(255),
    countryoforigincode VARCHAR(10),
    competitorname VARCHAR(255),
    overallrank INT,
    overallscore INT,
    division VARCHAR(50),
    number_of_records INT
);

-- ATHLETES WOMEN TABLE (same columns)
CREATE TABLE athletes_women (
    height FLOAT,
    affiliateid VARCHAR(50),
    countryoforiginname VARCHAR(255),
    weight FLOAT,
    affiliatename VARCHAR(255),
    status VARCHAR(255),
    bibid VARCHAR(50),
    profilepics3key VARCHAR(255),
    competitorid VARCHAR(50) PRIMARY KEY,
    firstname VARCHAR(255),
    gender CHAR(1),
    age INT,
    lastname VARCHAR(255),
    countryoforigincode VARCHAR(10),
    competitorname VARCHAR(255),
    overallrank INT,
    overallscore INT,
    division VARCHAR(50),
    number_of_records INT
);

-- SCORES
CREATE TABLE scores (
    ordinal INT,
    breakdown VARCHAR(255),
    lane INT,
    `rank` INT,
    heat INT,
    points DECIMAL(10,2),
    scoredisplay VARCHAR(255),
    time VARCHAR(50),
    workoutrank INT,
    competitorid VARCHAR(50),
    number_of_records INT
);

CREATE OR REPLACE VIEW athlete_all AS
SELECT 
    competitorid,
    firstname,
    lastname,
    gender AS sex,
    age,
    height,
    weight,
    countryoforiginname AS country_name,
    countryoforigincode AS country_code,
    affiliatename,
    division,
    overallrank,
    overallscore
FROM athletes_men
UNION ALL
SELECT 
    competitorid,
    firstname,
    lastname,
    gender AS sex,
    age,
    height,
    weight,
    countryoforiginname AS country_name,
    countryoforigincode AS country_code,
    affiliatename,
    division,
    overallrank,
    overallscore
FROM athletes_women;

-- Basic Queries
-- 1.List all athletes from the United States, sorted by overall rank
SELECT competitorid, firstname, lastname, division, overallrank
FROM athlete_all
WHERE UPPER(country_code) = 'USA'
   OR UPPER(country_name) LIKE '%UNITED STATES%'
ORDER BY division, overallrank;

-- 2.Top 10 countries with most participants
SELECT country_name, country_code, COUNT(*) AS total_athletes
FROM athlete_all
GROUP BY country_name, country_code
ORDER BY total_athletes DESC
LIMIT 10;

-- 3.Average age, height, weight for male and female athletes
SELECT sex,
       AVG(age) AS avg_age,
       AVG(height) AS avg_height,
       AVG(weight) AS avg_weight
FROM athlete_all
GROUP BY sex;

-- Intermediate Queries 
-- 4. Athletes who scored maximum points in each workout
WITH max_points AS (
    SELECT ordinal AS workout_id, MAX(points) AS max_points
    FROM scores
    GROUP BY ordinal
)
SELECT m.workout_id, s.competitorid, a.firstname, a.lastname, s.points
FROM max_points m
JOIN scores s 
    ON s.ordinal = m.workout_id AND s.points = m.max_points
LEFT JOIN athlete_all a 
    ON a.competitorid = s.competitorid
ORDER BY workout_id;

-- 5. Percentage of athletes from each country relative to population
WITH athlete_counts AS (
    SELECT country_name, country_code, COUNT(*) AS num_athletes
    FROM athlete_all
    GROUP BY country_name, country_code
)
SELECT ac.country_name,
       ac.country_code,
       ac.num_athletes,
       cm.population,
       (ac.num_athletes / cm.population) * 100 AS pct_of_population
FROM athlete_counts ac
LEFT JOIN country_metadata cm
    ON cm.country = ac.country_name OR cm.country = ac.country_code;

-- 6.Athletes ranked in top 10 for at least 5 workouts
SELECT s.competitorid, a.firstname, a.lastname,
       COUNT(*) AS top10_finishes
FROM scores s
JOIN athlete_all a 
    ON a.competitorid = s.competitorid
WHERE s.`rank` <= 10
GROUP BY s.competitorid, a.firstname, a.lastname
HAVING COUNT(*) >= 5;

-- Advance Queries
-- 7.Correlation between height/weight/age and overall rank
SELECT 
  'height' AS attribute,
  (AVG(height * overallrank) - AVG(height) * AVG(overallrank)) /
  (STDDEV_POP(height) * STDDEV_POP(overallrank)) AS correlation
FROM athlete_all
WHERE height IS NOT NULL AND overallrank IS NOT NULL;

SELECT 
  'weight' AS attribute,
  (AVG(weight * overallrank) - AVG(weight) * AVG(overallrank)) /
  (STDDEV_POP(weight) * STDDEV_POP(overallrank)) AS correlation
FROM athlete_all
WHERE weight IS NOT NULL AND overallrank IS NOT NULL;

SELECT 
  'age' AS attribute,
  (AVG(age * overallrank) - AVG(age) * AVG(overallrank)) /
  (STDDEV_POP(age) * STDDEV_POP(overallrank)) AS correlation
FROM athlete_all
WHERE age IS NOT NULL AND overallrank IS NOT NULL;

-- 8.Running total of points per athlete (window function) 
SELECT 
    s.competitorid,
    a.firstname,
    a.lastname,
    s.ordinal AS workout_id,
    s.points,
    SUM(s.points) OVER (PARTITION BY s.competitorid ORDER BY s.ordinal) AS running_total
FROM scores s
LEFT JOIN athlete_all a 
    ON a.competitorid = s.competitorid
ORDER BY s.competitorid, s.ordinal;

-- 9.Comprehensive leaderboard 
SELECT 
    a.competitorid,
    a.firstname,
    a.lastname,
    a.division,
    a.overallrank,
    SUM(s.points) AS total_points,
    SUM(CASE WHEN s.`rank` <= 3 THEN 1 ELSE 0 END) AS top3_finishes,
    AVG(s.`rank`) AS avg_rank,
    COUNT(*) AS workouts_participated
FROM athlete_all a
LEFT JOIN scores s 
    ON s.competitorid = a.competitorid
GROUP BY a.competitorid, a.firstname, a.lastname, a.division, a.overallrank
ORDER BY total_points DESC;

-- 9. Country & affiliate performance hotspots
SELECT 
    country_name,
    country_code,
    COUNT(a.competitorid) AS num_athletes,
    AVG(s.points) AS avg_points
FROM athlete_all a
JOIN scores s 
    ON s.competitorid = a.competitorid
GROUP BY country_name, country_code
ORDER BY avg_points DESC;

-- 11.Efficiency = total_points / workouts participated 
WITH stats AS (
    SELECT 
        competitorid,
        SUM(points) AS total_points,
        COUNT(*) AS workouts_participated
    FROM scores
    GROUP BY competitorid
)
SELECT 
    a.competitorid,
    a.firstname,
    a.lastname,
    s.total_points,
    s.workouts_participated,
    (s.total_points / s.workouts_participated) AS efficiency
FROM stats s
JOIN athlete_all a 
    ON a.competitorid = s.competitorid
ORDER BY efficiency DESC;
