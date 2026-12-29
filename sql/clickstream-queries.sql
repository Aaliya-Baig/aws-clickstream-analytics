-- Clickstream analytics on AWS: SQL used in the labs and the final analysis
-- Engine: Amazon Athena (Presto/Trino SQL) unless marked as Amazon Redshift
-- Table: clickstream, partitioned by year, stored as CSV in Amazon S3
-- Bucket name and account ID replaced with placeholders

-- Lab 2: create the table by hand (Athena)
CREATE EXTERNAL TABLE clickstream (
  session_id                 STRING,
  session_date               DATE,
  session_timestamp          TIMESTAMP,
  landing_page               STRING,
  referral_source            STRING,
  device_type                STRING,
  session_duration_seconds   INT,
  pages_visited              INT,
  bounced                    INT
)
PARTITIONED BY (year STRING)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
LOCATION 's3://<your-bucket>/Clickstream/'
TBLPROPERTIES ('skip.header.line.count'='1');

-- Lab 2: register the year=2024 partition
MSCK REPAIR TABLE clickstream;

-- Lab 2: checks and practice queries
SELECT * FROM clickstream LIMIT 10;

SELECT COUNT(*) FROM clickstream;

SELECT session_id, session_date, landing_page, session_duration_seconds
FROM clickstream
WHERE referral_source = 'Email' AND session_duration_seconds > 120
ORDER BY session_duration_seconds DESC
LIMIT 20;

SELECT landing_page, COUNT(*) AS sessions
FROM clickstream
GROUP BY landing_page
ORDER BY sessions DESC;

SELECT COUNT(*) AS june_sessions
FROM clickstream
WHERE session_date BETWEEN DATE '2024-06-01' AND DATE '2024-06-30';

-- Lab 3: query the Crawler-created table
SELECT * FROM info50954_glue.clickstream LIMIT 10;

SELECT COUNT(*) FROM info50954_glue.clickstream;

-- Monthly query (Query 15): result exported as clickstream_monthly_traffic.csv for the AI tool
SELECT DATE_TRUNC('month', session_date) AS session_month,
       COUNT(*) AS sessions,
       ROUND(AVG(session_duration_seconds), 1) AS avg_duration_seconds,
       ROUND(AVG(pages_visited), 2) AS avg_pages_visited,
       SUM(bounced) AS bounces
FROM info50954_analytics.clickstream
GROUP BY 1
ORDER BY 1;

-- Query 16: Claim 1, February vs a normal month
SELECT SUM(CASE WHEN month(session_date) = 2 THEN 1 ELSE 0 END) AS feb_sessions,
       ROUND(SUM(CASE WHEN month(session_date) <> 2 THEN 1 ELSE 0 END) / 11.0, 1) AS avg_other_months
FROM info50954_analytics.clickstream;

-- Query 17: Claim 2, September vs other months
SELECT CASE WHEN month(session_date) = 9 THEN 'September' ELSE 'Other months' END AS period,
       COUNT(*) AS sessions,
       ROUND(AVG(session_duration_seconds), 1) AS avg_duration_seconds
FROM info50954_analytics.clickstream
GROUP BY 1;

-- Query 18: Claim 3, February by referral source and duplicate check
SELECT referral_source,
       SUM(CASE WHEN month(session_date) = 2 THEN 1 ELSE 0 END) AS feb_sessions,
       ROUND(SUM(CASE WHEN month(session_date) <> 2 THEN 1 ELSE 0 END) / 11.0, 1) AS avg_other_months,
       COUNT(DISTINCT session_id) AS unique_sessions_all_year
FROM info50954_analytics.clickstream
GROUP BY referral_source
ORDER BY feb_sessions DESC;

-- Query 19: September by device
SELECT device_type,
       ROUND(AVG(CASE WHEN month(session_date) = 9 THEN session_duration_seconds END), 1) AS september_avg,
       ROUND(AVG(CASE WHEN month(session_date) <> 9 THEN session_duration_seconds END), 1) AS other_months_avg
FROM info50954_analytics.clickstream
GROUP BY device_type
ORDER BY device_type;

-- Query 20: shortest and longest daily averages
SELECT CASE WHEN month(session_date) = 9 THEN 'September' ELSE 'Other months' END AS period,
       ROUND(MIN(daily_avg), 1) AS shortest_day_avg,
       ROUND(MAX(daily_avg), 1) AS longest_day_avg
FROM (SELECT session_date, AVG(session_duration_seconds) AS daily_avg
      FROM info50954_analytics.clickstream
      GROUP BY session_date)
GROUP BY 1;

-- Query 21: yearly averages with and without September
SELECT ROUND(AVG(session_duration_seconds), 1) AS yearly_avg_with_september,
       ROUND(AVG(CASE WHEN month(session_date) <> 9 THEN session_duration_seconds END), 1) AS yearly_avg_without_september,
       ROUND(AVG(pages_visited), 2) AS avg_pages_all_year,
       ROUND(AVG(CASE WHEN month(session_date) = 9 THEN pages_visited END), 2) AS avg_pages_september
FROM info50954_analytics.clickstream;

-- Query 22: daily averages around September
SELECT session_date,
       COUNT(*) AS visits,
       ROUND(AVG(session_duration_seconds), 1) AS avg_visit_seconds
FROM info50954_analytics.clickstream
WHERE session_date BETWEEN DATE '2024-08-29' AND DATE '2024-10-03'
GROUP BY session_date
ORDER BY session_date;

-- Lab 4: Amazon Redshift (Query Editor v2)
CREATE TABLE clickstream (
  session_id VARCHAR(64),
  session_date DATE,
  session_timestamp TIMESTAMP,
  landing_page VARCHAR(128),
  referral_source VARCHAR(128),
  device_type VARCHAR(64),
  session_duration_seconds INTEGER,
  pages_visited INTEGER,
  bounced INTEGER
);

COPY clickstream
FROM 's3://<your-bucket>/Clickstream/year=2024/'
IAM_ROLE 'arn:aws:iam::<account-id>:role/LabRole'
CSV
IGNOREHEADER 1
TIMEFORMAT 'auto';

SELECT COUNT(*) FROM clickstream;

SELECT landing_page, COUNT(*) AS sessions
FROM clickstream
GROUP BY landing_page
ORDER BY sessions DESC
LIMIT 10;
