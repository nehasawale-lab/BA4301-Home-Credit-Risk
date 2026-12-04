-- BA4301 | Home Credit Default Risk
-- Import application_train.csv using First line as column names.
-- If your table is application_train_clean, replace application_train throughout.

-- 1. Verify total rows.
SELECT COUNT(*) AS total_applications FROM application_train;

-- 2. Check the target distribution.
SELECT TARGET, COUNT(*) AS applications,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM application_train), 2) AS percentage
FROM application_train
GROUP BY TARGET
ORDER BY TARGET;

-- 3. Check applicant IDs and missing values.
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT NULLIF(TRIM(SK_ID_CURR), '')) AS unique_applicant_ids,
       COUNT(NULLIF(TRIM(SK_ID_CURR), '')) -
           COUNT(DISTINCT NULLIF(TRIM(SK_ID_CURR), '')) AS duplicate_id_rows,
       COUNT(*) - COUNT(NULLIF(TRIM(SK_ID_CURR), '')) AS missing_applicant_id,
       COUNT(*) - COUNT(NULLIF(TRIM(TARGET), '')) AS missing_target,
       COUNT(*) - COUNT(NULLIF(TRIM(AMT_INCOME_TOTAL), '')) AS missing_income,
       COUNT(*) - COUNT(NULLIF(TRIM(AMT_CREDIT), '')) AS missing_credit_amount,
       COUNT(*) - COUNT(NULLIF(TRIM(AMT_ANNUITY), '')) AS missing_annuity
FROM application_train;

-- 4. Compare repayment difficulty rates by contract type.
-- This SQLite import names the source column name_contract_ty.
SELECT name_contract_ty AS contract_type,
       COUNT(*) AS total_applications,
       SUM(target) AS applications_with_difficulty,
       ROUND(100.0 * AVG(target), 2) AS difficulty_rate_pct
FROM application_train
WHERE target IN (0, 1)
GROUP BY name_contract_ty
ORDER BY difficulty_rate_pct DESC;
