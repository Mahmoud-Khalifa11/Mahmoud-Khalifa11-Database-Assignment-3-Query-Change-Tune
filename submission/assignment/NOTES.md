## Task 6 - Reading the plan

### Where my prediction was wrong
- I expected Nested Loops with 15 Clustered Index Seeks after the sort. Instead SQL Server used an
  Adaptive Join and joined all 401,643 qualifying invoices BEFORE the Top N Sort. The sort is on
  Remaining (from Invoices) but TOP cannot be pushed below an INNER JOIN, because the join could remove rows.
- I did not expect a parallel plan (Parallelism / Gather Streams).
- I expected a Clustered Index Scan on StudentProfiles; SQL Server used a NonClustered Index Scan on the
  unique index (narrower, and it covers Id and StudentNumber).
- I expected the estimate to be close. Estimated 205,331 rows vs actual 401,643 on Invoices.
- Correct: Clustered Index Scan on Invoices, Compute Scalar, Top N Sort, Top.

### Statistics (screenshot: task06-statistics.png)
| Table | Scan count | Logical reads | Physical reads | Read-ahead reads |
|---|---|---|---|---|
| Invoices | 13 | 11,007 | 2 | 10,449 |
| StudentProfiles | 13 | 2,343 | 2 | 2,208 |
| Worktable | 0 | 0 | 0 | 0 |

- Scan count 13: the plan is parallel, so each thread scans part of the table (likely 12 workers + 1 coordinator).
- Logical reads: 8 KB pages read from memory. Total 13,350 pages (about 104 MB) to return 15 rows.
- Physical reads 2 / read-ahead reads: pages read from disk. Read-ahead is SQL Server prefetching
  pages in bulk for a sequential scan, so physical reads stay low.
- Worktable 0: no spill to tempdb.
- CPU time 450 ms > elapsed time 372 ms: several threads ran at the same time.
- Parse and compile time: 22 ms elapsed (building the plan, not running it).

### Operators (right to left, screenshot: task06-plan.png)
1. **Clustered Index Scan (Invoices, PK_Invoices)** - 78% of cost, 0.180 s. Reads every row, then applies
   the predicate PaidAmount < TotalAmount AND DueAtUtc < SYSUTCDATETIME(). A seek was impossible: there is no
   index on DueAtUtc, and PaidAmount < TotalAmount compares two columns. Actual 401,643 vs estimated 205,331.
   SQL Server cannot use statistics for a column-to-column comparison, so it guesses.
2. **Compute Scalar** - calculates Remaining (TotalAmount - PaidAmount). The left Compute Scalar calculates
   the Urgency CASE after TOP, so it runs on only 15 rows.
3. **NonClustered Index Scan (StudentProfiles, unique index)** - 17% of cost. A narrow index is cheaper to
   read than the whole clustered index. Actual 306,325 of 419,597 estimated rows.
4. **Adaptive Join (Inner Join)** - decides at run time between Hash Match and Nested Loops, based on how many
   rows come from the first input. Here the row count was above its threshold, so it used the hash path.
   The Clustered Index Seek (the Nested Loops path) ran 0 times. Its 100% cost label is only an estimate for
   that unused branch.
5. **Sort (Top N Sort)** - 3% of cost. Keeps only the top 15 rows by Remaining DESC instead of sorting everything.
6. **Parallelism (Gather Streams)** - merges the rows from all threads into one stream.
7. **Top** - returns the first 15 rows. **SELECT** - returns them to the client.