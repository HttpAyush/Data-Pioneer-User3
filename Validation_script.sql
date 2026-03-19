
--Row Count Validation
SELECT 'ehr_raw' AS table_name, COUNT(*) FROM bronze.ehr_raw
UNION ALL
SELECT 'vitals_raw', COUNT(*) FROM bronze.vitals_raw
UNION ALL
SELECT 'labs_raw', COUNT(*) FROM bronze.labs_raw;


-- Null Check
-- ehr_raw
SELECT * FROM bronze.ehr_raw
WHERE patient_id IS NULL;

-- vitals_raw
SELECT * FROM bronze.vitals_raw
WHERE patientId IS NULL OR timestamp IS NULL;

-- labs_raw
SELECT * FROM bronze.labs_raw
WHERE patientId IS NULL OR test IS NULL;



--Duplicate Check
-- EHR duplicates
SELECT patient_id, COUNT(*)
FROM bronze.ehr_raw
GROUP BY patient_id
HAVING COUNT(*) > 1;

-- Vitals duplicates
SELECT patientId, timestamp, COUNT(*)
FROM bronze.vitals_raw
GROUP BY patientId, timestamp
HAVING COUNT(*) > 1;



--Data Type Check (Important since all are STRING)
SELECT *
FROM bronze.vitals_raw
WHERE TRY_TO_NUMBER(hr) IS NULL
   OR TRY_TO_NUMBER(ox) IS NULL;




-- 2. SILVER LAYER VALIDATION (Clean Data)
-- Row Count Match (Sanity Check)
SELECT
    (SELECT COUNT(*) FROM bronze.vitals_raw) AS bronze_count,
    (SELECT COUNT(*) FROM silver.clean_vitals) AS silver_count;



-- Null After Conversion
SELECT *
FROM silver.clean_vitals
WHERE hr IS NULL
   OR ox IS NULL
   OR sys IS NULL
   OR dia IS NULL;

--Timestamp Validation
SELECT *
FROM silver.clean_vitals
WHERE ts IS NULL;


-- Value Range Checks (VERY IMPORTANT)
SELECT *
FROM silver.clean_vitals
WHERE hr < 30 OR hr > 250
   OR ox < 50 OR ox > 100
   OR sys < 70 OR sys > 250
   OR dia < 40 OR dia > 150;



-- Labs Validation
SELECT *
FROM silver.clean_labs
WHERE lab_value IS NULL;




-- 3. BUSINESS LOGIC VALIDATION (Latest Records)
-- Ensure Only One Latest Record per Patient
SELECT patient_id, COUNT(*)
FROM silver.clean_vitals
GROUP BY patient_id
HAVING COUNT(*) > 1;


-- Latest Record Correctness
SELECT patient_id, MAX(ts)
FROM silver.clean_vitals
GROUP BY patient_id;




-- 4. PATIENT MASTER VALIDATION
-- Join Validation
SELECT *
FROM silver.patient_master
-- WHERE patient_id IS NULL;



-- Missing Data Check
SELECT *
FROM silver.patient_master
WHERE hr IS NULL OR ox IS NULL;


-- Row Explosion Check
SELECT patient_id, COUNT(*)
FROM silver.patient_master
GROUP BY patient_id
HAVING COUNT(*) > 5;




-- 5. GOLD LAYER VALIDATION (Anomalies)
-- Logical Validation
SELECT *
FROM gold.anomalies
WHERE 
    high_hr = TRUE AND hr <= 120
    OR low_ox = TRUE AND ox >= 92
    OR high_bp = TRUE AND sys <= 160;


-- Check At Least One Flag is TRUE
SELECT *
FROM gold.anomalies
WHERE NOT (high_hr OR low_ox OR high_bp);

-- Count of Each Anomaly
SELECT 
    COUNT_IF(high_hr) AS high_hr_cases,
    COUNT_IF(low_ox) AS low_ox_cases,
    COUNT_IF(high_bp) AS high_bp_cases
FROM gold.anomalies;


-- Create Validation Summary Table
CREATE OR REPLACE VIEW validation_summary AS
SELECT 'ehr_raw' AS table_name, COUNT(*) AS total_records FROM bronze.ehr_raw
UNION ALL
SELECT 'clean_vitals', COUNT(*) FROM silver.clean_vitals
UNION ALL
SELECT 'anomalies', COUNT(*) FROM gold.anomalies;
