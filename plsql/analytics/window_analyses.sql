/*
================================================================================
SCRIPT      : window_analyses.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Four analytical queries using Oracle Window Functions (RANK,
              DENSE_RANK, LAG, SUM() OVER, AVG() OVER) answering key poultry
              nutrition and commercial sales business questions.
================================================================================
*/

SET DEFINE OFF
SET LINESIZE 200
SET PAGESIZE 100

PROMPT ========================================================================
PROMPT ANALYSIS 1: RANK() & DENSE_RANK() - Top Laying Hens Within Each Diet Group
PROMPT Business Question: Which hens rank highest in cumulative eggs laid per
PROMPT crude protein diet, so management can select superior genetic/diet pairs?
PROMPT ========================================================================
SELECT
    d.diet_id,
    d.crude_protein_pct,
    h.hen_id,
    SUM(ep.eggs_laid) AS total_eggs,
    RANK() OVER (PARTITION BY d.diet_id ORDER BY SUM(ep.eggs_laid) DESC) AS diet_rank,
    DENSE_RANK() OVER (ORDER BY SUM(ep.eggs_laid) DESC) AS overall_flock_rank
FROM diet d
JOIN hen h ON d.diet_id = h.diet_id
JOIN egg_production ep ON h.hen_id = ep.hen_id
GROUP BY d.diet_id, d.crude_protein_pct, h.hen_id
ORDER BY d.diet_id, diet_rank
FETCH FIRST 15 ROWS ONLY;

PROMPT ========================================================================
PROMPT ANALYSIS 2: LAG() - Week-over-Week Laying Drop Detection (Early Health Alert)
PROMPT Business Question: Which hens experienced a sharp drop (>= 3 eggs/week)
PROMPT compared to the previous week, indicating possible stress or illness?
PROMPT ========================================================================
SELECT *
FROM (
    SELECT
        hen_id,
        week_no,
        eggs_laid,
        LAG(eggs_laid, 1, 0) OVER (PARTITION BY hen_id ORDER BY week_no) AS prev_week_eggs,
        eggs_laid - LAG(eggs_laid, 1, 0) OVER (PARTITION BY hen_id ORDER BY week_no) AS weekly_delta
    FROM egg_production
)
WHERE weekly_delta <= -3 AND week_no > 2
ORDER BY weekly_delta ASC, hen_id, week_no
FETCH FIRST 15 ROWS ONLY;

PROMPT ========================================================================
PROMPT ANALYSIS 3: SUM() OVER - Running Cumulative Revenue by District Over Time
PROMPT Business Question: How does cumulative sales revenue accumulate over time
PROMPT across Rwandan districts to guide logistics and delivery prioritization?
PROMPT ========================================================================
SELECT
    c.district,
    so.order_date,
    so.order_id,
    so.total_amount_rwf,
    SUM(so.total_amount_rwf) OVER (
        PARTITION BY c.district
        ORDER BY so.order_date, so.order_id
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS district_running_revenue_rwf
FROM sales_order so
JOIN customer c ON so.customer_id = c.customer_id
WHERE so.order_status = 'COMPLETED'
ORDER BY c.district, so.order_date, so.order_id
FETCH FIRST 20 ROWS ONLY;

PROMPT ========================================================================
PROMPT ANALYSIS 4: AVG() OVER - 3-Week Moving Average Egg Yield per Diet Group
PROMPT Business Question: What is the smoothed 3-week production trend per diet
PROMPT so procurement can forecast egg tray supply 2-3 weeks ahead?
PROMPT ========================================================================
SELECT
    h.diet_id,
    ep.week_no,
    ROUND(AVG(ep.eggs_laid), 2) AS weekly_avg_eggs,
    ROUND(AVG(AVG(ep.eggs_laid)) OVER (
        PARTITION BY h.diet_id
        ORDER BY ep.week_no
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ), 2) AS moving_3wk_avg_eggs
FROM egg_production ep
JOIN hen h ON ep.hen_id = h.hen_id
GROUP BY h.diet_id, ep.week_no
HAVING ep.week_no BETWEEN 20 AND 26
ORDER BY h.diet_id, ep.week_no;
