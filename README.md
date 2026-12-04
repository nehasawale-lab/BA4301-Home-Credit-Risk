# BA4301 — Home Credit Risk Analysis

**Domain:** Finance & Banking  
**Tools:** SQLite, R, Power BI

## Project overview

This project analyzes 307,511 loan applications to identify patterns in repayment difficulty. SQLite was used to validate and summarize the data, R was used to build and evaluate a logistic regression model, and Power BI was used to create an interactive report with an income-type filter.

## Key findings

- 24,825 applications (8.07%) were labeled as having repayment difficulty.
- The observed rate was 8.35% for cash loans and 5.48% for revolving loans.
- The logistic regression model achieved a ROC AUC of 0.723 on 76,879 held-out applications.

## Power BI dashboard

![Power BI dashboard](dashboard.png)

## Project files

- `BA4301_Home_Credit_SQL.sql` — SQLite queries
- `BA4301_SQL_Evidence.pdf` — SQL outputs and findings
- `BA4301_Home_Credit_Analysis.R` — R analysis and model code
- `BA4301_R_Evidence.pdf` — Charts and model evaluation

## Data source

[Home Credit Default Risk — Kaggle](https://www.kaggle.com/competitions/home-credit-default-risk/data)

Download `application_train.csv` from Kaggle to reproduce the analysis.# BA4301-Home-Credit-Risk
