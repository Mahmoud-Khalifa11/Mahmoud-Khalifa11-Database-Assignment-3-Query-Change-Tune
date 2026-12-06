USE LmsTrainingLab;
GO

-- My prediction (written BEFORE running the query)
-- 1- Clustered Index Scan on finance.Invoices: no index on DueAtUtc or PaidAmount,
--    so the whole table is read and the filter is applied as a predicate.
-- 2- Compute Scalar: calculates Remaining and Urgency.
-- 3- Top N Sort: ORDER BY Remaining DESC with TOP 15 keeps only the top 15 rows.
-- 4- Nested Loops + Clustered Index Seek on StudentProfiles (Id): only 15 rows reach the join.
-- Most logical reads should come from the Invoices scan.

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

SELECT TOP (15)
    i.InvoiceNumber,
    sp.StudentNumber,
    i.TotalAmount - i.PaidAmount AS Remaining,
    CASE WHEN i.DueAtUtc < DATEADD(DAY, -60, SYSUTCDATETIME()) THEN 'Urgent' ELSE 'Normal' END AS Urgency
FROM finance.Invoices AS i
INNER JOIN [identity].StudentProfiles AS sp ON sp.Id = i.StudentId
WHERE i.PaidAmount < i.TotalAmount
  AND i.DueAtUtc < SYSUTCDATETIME()
ORDER BY Remaining DESC;
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;