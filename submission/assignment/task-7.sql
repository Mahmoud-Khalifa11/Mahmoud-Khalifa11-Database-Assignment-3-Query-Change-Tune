USE LmsTrainingLab;
GO

-- Indexes script
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Users_Email')
    CREATE INDEX IX_Users_Email ON [identity].Users (Email) INCLUDE (FirstName, LastName);
GO

SET STATISTICS IO ON;
GO

-- 7.1 BEFORE
SELECT Id, Email
FROM [identity].Users
WHERE YEAR(CreatedAtUtc) = 2026 AND MONTH(CreatedAtUtc) = 3;

-- 7.1 AFTER
SELECT Id, Email
FROM [identity].Users
WHERE CreatedAtUtc >= '2026-03-01' AND CreatedAtUtc < '2026-04-01';

-- 7.2 BEFORE
SELECT Id, InvoiceId, Amount
FROM finance.Payments
WHERE DATEDIFF(DAY, PaidAtUtc, SYSUTCDATETIME()) <= 30;

-- 7.2 AFTER
SELECT Id, InvoiceId, Amount
FROM finance.Payments
WHERE PaidAtUtc >= DATEADD(DAY, -30, CAST(SYSUTCDATETIME() AS DATE));

-- 7.3 BEFORE
SELECT Id, FirstName, LastName
FROM [identity].Users
WHERE LEFT(LastName, 3) = N'Abd';

-- 7.3 AFTER
SELECT Id, FirstName, LastName
FROM [identity].Users
WHERE LastName LIKE N'Abd%';

-- 7.4 BEFORE
SELECT * FROM operations.AuditLogs WHERE Id + 1 = 50001;

-- 7.4 AFTER
SELECT * FROM operations.AuditLogs WHERE Id = 50000;


-- 7.5 BEFORE
SELECT Id, TotalAmount, PaidAmount
FROM finance.Invoices
WHERE InvoiceNumber = N'LAB-INV-2026-000001';

-- 7.5 AFTER
SELECT Id, TotalAmount, PaidAmount
FROM finance.Invoices
WHERE InvoiceNumber = 'LAB-INV-2026-000001';

-- 7.6 BEFORE
DECLARE @Email NVARCHAR(320) = (SELECT TOP 1 Email FROM [identity].Users ORDER BY Id);

SELECT Id, FirstName, LastName
FROM [identity].Users
WHERE UPPER(Email) = UPPER(@Email);

-- 7.6 AFTER
SELECT Id, FirstName, LastName
FROM [identity].Users
WHERE Email = @Email;
GO

-- 7.7 BEFORE
DECLARE @LastName NVARCHAR(100) = N'Hassan';

SELECT Id, FirstName, Email
FROM [identity].Users
WHERE (@LastName IS NULL OR LastName = @LastName);

-- 7.7 AFTER
SELECT Id, FirstName, Email
FROM [identity].Users
WHERE (@LastName IS NULL OR LastName = @LastName)
OPTION (RECOMPILE);
GO

-- 7.8 BEFORE
SELECT Id, Email
FROM [identity].Users
WHERE CONVERT(VARCHAR(10), CreatedAtUtc, 120) = '2026-03-15';

-- 7.8 AFTER
SELECT Id, Email
FROM [identity].Users
WHERE CreatedAtUtc >= '2026-03-15' AND CreatedAtUtc < '2026-03-16';
GO
