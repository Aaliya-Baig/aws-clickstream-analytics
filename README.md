# Clickstream Analytics on AWS (S3, Glue, Athena, Redshift)

I built a serverless analytics pipeline on AWS to answer a marketing question from a year of website clickstream data: **how does website traffic change through the year, and which months need marketing attention?**

I also designed a Canadian data lake architecture with a cost estimate for a 50-store retailer (RetailCo).

**Tools:** Amazon S3, AWS Glue (Crawler, Data Catalog), Amazon Athena, Amazon Redshift, AWS IAM, SQL, AWS Pricing Calculator
**Context:** INFO50954 Applied Data Analytics with AI and Cloud Platforms, Sheridan College (Fall 2026), built in the AWS Academy Learner Lab
**Certification:** [AWS Academy Cloud Foundations badge (Credly)](https://www.credly.com/badges/b4fc6776-68f6-46e3-a662-c74fc163c44b/public_url)

📄 Reports: [Clickstream analysis report (PDF)](reports/Clickstream-Analysis-Report.pdf) · [RetailCo business case (PDF)](reports/RetailCo-AWS-Business-Case.pdf)

---

## Part 1: Clickstream pipeline and analysis

### Pipeline

![Pipeline architecture](images/01-pipeline-architecture.png)

| Stage | Service | What I did |
|---|---|---|
| **Ingest** | Amazon S3 | Uploaded 5,243 website sessions (Jan to Dec 2024) to a private bucket with Block Public Access, versioning and encryption, partitioned as `Clickstream/year=2024/` |
| **Catalog** | AWS Glue | Ran a Crawler that inferred 9 columns and the year partition, and also wrote the table by hand in Athena for exact data types |
| **Query** | Amazon Athena | Wrote SQL to summarize traffic by month, then wrote follow-up queries to test each finding |
| **Compare** | Amazon Redshift | Loaded the same file with `COPY` and benchmarked it against Athena, then deleted the cluster |
| **Secure** | AWS IAM | Used an IAM role instead of access keys, so no credentials were stored in SQL or settings |

| S3 bucket | Glue Crawler |
|---|---|
| ![S3 bucket](images/02-s3-bucket.png) | ![Glue Crawler](images/03-glue-crawler.png) |

| Glue Data Catalog schema | Athena monthly query |
|---|---|
| ![Glue schema](images/04-glue-schema.png) | ![Athena query](images/05-athena-monthly-query.png) |

### Results

![Sessions by month](images/06-sessions-by-month.png)

1. **February was 2.5 times a normal month, and the rise was real.** It had 984 sessions against an average of 387 in other months. All session IDs were unique and visit length was normal, which rules out double counting. Social media rose fastest (5.1x).
2. **July and August were the quietest months,** 19% and 23% below a normal month.
3. **September's visit-length data is unreliable.** Average visit length dropped 70% (138 to 42 seconds) on every device and every day, starting exactly on 1 September and ending on 1 October, while pages per visit stayed normal. That pattern points to a tracking change, not a real change in behaviour.

### Recommended actions

1. **Make February repeatable:** rerun February's campaigns as a one-month test, with extra effort on social media.
2. **Check summer with a second year of data** before planning budget around a seasonal dip.
3. **Exclude September's visit-length figures** from reports until the web team confirms what changed.

### Athena vs Redshift (measured on the same file)

| | Athena | Redshift (1 x ra3.large) |
|---|---|---|
| `COUNT(*)` time | 749 ms | 142 ms |
| Pricing | $5 per TB scanned | $0.543 per hour, even when idle |
| Best fit | Occasional queries, small data | Many queries a day, large data |

Athena was the right choice for this workload: both engines answered in under a second, and Athena cost fractions of a cent.

### Using AI responsibly

I gave the monthly results to an AI tool (Claude) to look for patterns, then **wrote SQL queries to check each claim myself**. Two claims held up. One was wrong: the AI suggested February's spike was a counting error, and my data ruled that out. Another was overstated: it called the summer dip "seasonal", which one year of data cannot show.

🗂️ All SQL: [sql/clickstream-queries.sql](sql/clickstream-queries.sql) · Monthly results: [data/monthly-traffic-2024.csv](data/monthly-traffic-2024.csv)

---

## Part 2: RetailCo data lake design (business case)

RetailCo is a Canadian retailer with 50 stores that generates about 500 MB of point-of-sale data a day. The company needed three years of history, ad-hoc SQL, weekly dashboards for store managers, data kept in Canada (PIPEDA), and a budget under **$500 CAD a month**.

![RetailCo architecture](images/07-retailco-architecture.png)

**Design:** a serverless data lake in Canada (Central). Amazon S3 raw and curated zones, AWS Glue to convert CSV to Parquet, Amazon Athena for SQL, Amazon QuickSight for dashboards with row-level security per store, and IAM, KMS and CloudTrail for security.

**Cost:** **$277.98 USD (about $389 CAD) a month**, which is $111 CAD under budget. I built the estimate myself in the [AWS Pricing Calculator](https://calculator.aws/#/estimate?id=a0399ca21166187f126c2d0872e64a38e1669f29).

![Cost estimate](images/08-retailco-cost-estimate.png)

**Key trade-offs:**
- Athena instead of Redshift, because a weekly refresh plus occasional queries doesn't justify a cluster billing every hour
- Glue instead of EMR, because 500 MB a day doesn't need managed Spark clusters
- SSE-KMS instead of SSE-S3, so reading raw customer data needs key permission and every key use is logged

---

## What I learned

- **Folder structure in S3 matters.** My Athena results first landed inside the data folder, so Athena read them as data and counted 5,276 rows instead of 5,243. Moving results to their own prefix fixed it.
- **A Crawler saves work but guesses types.** It read dates as text, so I used the hand-written table for date filtering.
- **Choose services by workload, not by speed alone.** Redshift was 5 times faster, but Athena was the better fit and far cheaper for this job.
- **AI findings need checking.** Writing SQL to test each claim turned an AI summary into results I can stand behind.

*AWS account details and the bucket name have been removed from screenshots, reports and SQL. The course dataset is not included.*
