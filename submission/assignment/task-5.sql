USE LmsTrainingLab;
GO

-- 5.1
SELECT Code        AS [Course Code],
       Title       AS [Course Title],
       CreditHours AS [Credit Hours]
FROM academic.Courses
ORDER BY CreditHours DESC, Title ASC;

-- 5.2
SELECT TOP (5) Id, StudentNumber
FROM [identity].StudentProfiles
ORDER BY NEWID();

-- 5.3  
SELECT Id, Email
FROM [identity].Users
WHERE DATALENGTH(Email) <> DATALENGTH(LTRIM(RTRIM(Email)));

-- 5.4  
SELECT Id, Email
FROM [identity].Users
WHERE Email COLLATE Latin1_General_CS_AS <> LOWER(Email);

-- 5.5
SELECT Id, Email
FROM [identity].Users
WHERE Email NOT LIKE '%@%'
   OR Email LIKE '@%'
   OR SUBSTRING(Email, CHARINDEX('@', Email) + 1, 320) NOT LIKE '%.%';

-- 5.6
SELECT DISTINCT LOWER(LTRIM(RTRIM(SUBSTRING(Email, CHARINDEX('@', Email) + 1, 320)))) AS Provider
FROM [identity].Users
WHERE Email LIKE '%@%'
ORDER BY Provider;

-- 5.7 
SELECT Id, Email, LastLoginAtUtc
FROM [identity].Users
ORDER BY CASE WHEN LastLoginAtUtc IS NULL THEN 1 ELSE 0 END,
         LastLoginAtUtc DESC;

-- 5.8  
SELECT Id, InvoiceId, Amount, PaidAtUtc
FROM finance.Payments
WHERE PaidAtUtc >= '2026-10-01' AND PaidAtUtc < '2026-11-01';

-- 5.9
SELECT Id, InvoiceId, Amount,
       PaidAtUtc AT TIME ZONE 'UTC' AT TIME ZONE 'Egypt Standard Time' AS PaidAtCairo
FROM finance.Payments
WHERE DATEPART(HOUR, PaidAtUtc AT TIME ZONE 'UTC' AT TIME ZONE 'Egypt Standard Time') < 5;

-- 5.10 
SELECT Id, SectionId, SessionDate, StartsAtUtc, EndsAtUtc, Topic
FROM attendance.AttendanceSessions
WHERE DATEDIFF(DAY, '19000101', SessionDate) % 7 = 4;

-- 5.11 
SELECT Id, FirstName, LastName, PhoneNumber
FROM [identity].Users
WHERE PhoneNumber LIKE '01[0125][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
   OR PhoneNumber LIKE '+201[0125][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]';

-- 5.12 
SELECT Id, FirstName, LastName,
       CASE WHEN LEN(PhoneNumber) > 5
            THEN LEFT(PhoneNumber, 3) + REPLICATE('*', LEN(PhoneNumber) - 5) + RIGHT(PhoneNumber, 2)
            ELSE PhoneNumber
       END AS MaskedPhone
FROM [identity].Users
WHERE PhoneNumber IS NOT NULL;


-- 5.13
SELECT InvoiceNumber,
       TRY_CAST(RIGHT(InvoiceNumber, CHARINDEX('-', REVERSE(InvoiceNumber)) - 1) AS BIGINT) AS RunningNumber
FROM finance.Invoices
WHERE InvoiceNumber LIKE '%-%'
ORDER BY RunningNumber;


-- 5.14
SELECT Id, Title,
       CASE WHEN EstimatedMinutes IS NULL THEN 'Not set'
            WHEN EstimatedMinutes < 60    THEN CONCAT(EstimatedMinutes, ' min')
            ELSE CONCAT(EstimatedMinutes / 60, ' h ', EstimatedMinutes % 60, ' min')
       END AS LessonLength
FROM content.Lessons;

-- 5.15 
SELECT Id, Title, Body
FROM communication.Announcements
WHERE Title LIKE N'%[%]%' OR Body LIKE N'%[%]%';

-- 5.16
SELECT TOP (5) WITH TIES InvoiceNumber, TotalAmount
FROM finance.Invoices
ORDER BY TotalAmount DESC;

-- 5.17
SELECT TOP (10) PERCENT Id, InvoiceId, Amount
FROM finance.Payments
ORDER BY Amount DESC;

-- 5.18  
SELECT Id, SectionCode, TermId, Capacity, Location
FROM delivery.Sections
WHERE Location <> N'Hall A' OR Location IS NULL;

-- 5.19
SELECT InvoiceNumber, TotalAmount, PaidAmount,
       TotalAmount - PaidAmount AS RemainingAmount,
       CASE WHEN PaidAmount > 0 THEN 'Partially Paid' ELSE 'Not Paid' END AS PaymentState,
       CASE WHEN DueAtUtc < SYSUTCDATETIME() THEN 'Overdue' ELSE 'Not Overdue' END AS OverdueState,
       ISNULL(CAST(ROUND(PaidAmount * 100.0 / NULLIF(TotalAmount, 0), 1) AS DECIMAL(5,1)), 0) AS PercentPaid
FROM finance.Invoices
WHERE PaidAmount < TotalAmount
ORDER BY TotalAmount - PaidAmount DESC;

-- 5.20 
SELECT Id, Email, FirstName, LastName, CreatedAtUtc
FROM [identity].Users
ORDER BY CreatedAtUtc DESC, Id DESC
OFFSET 40 ROWS FETCH NEXT 20 ROWS ONLY;

-- 5.21
DECLARE @LastId BIGINT = 1000;
SELECT TOP (50) *
FROM operations.AuditLogs
WHERE Id > @LastId
ORDER BY Id;

-- 5.22
SELECT TOP (10) Id, InvoiceId, Amount, PaidAtUtc
FROM finance.Payments
ORDER BY PaidAtUtc DESC, Id DESC;

-- 5.23
SELECT TOP (10)
       UPPER(TRIM(Title))              AS LessonTitle,
       LEN(UPPER(TRIM(Title)))         AS TitleLength,
       CASE WHEN MAX(EstimatedMinutes) IS NULL THEN 'Not set'
            WHEN MAX(EstimatedMinutes) <= 15   THEN 'Quick'
            WHEN MAX(EstimatedMinutes) <= 45   THEN 'Standard'
            ELSE 'Long'
       END                             AS LessonType
FROM content.Lessons
WHERE IsPublished = 1
  AND LEN(TRIM(Title)) > 40
GROUP BY UPPER(TRIM(Title))
ORDER BY LEN(UPPER(TRIM(Title))) DESC, LessonTitle;


-- 5.24
SELECT TOP (12)
       CONVERT(CHAR(7), DueAtUtc, 126) AS DueMonth,
       CurrencyCode,
       CASE WHEN PaidAmount > 0 THEN 'Partially Paid' ELSE 'Not Paid' END AS PaymentState,
       COUNT(*)                         AS InvoiceCount,
       SUM(TotalAmount - PaidAmount)    AS TotalRemaining
FROM finance.Invoices
WHERE DueAtUtc < SYSUTCDATETIME() AND PaidAmount < TotalAmount
GROUP BY CONVERT(CHAR(7), DueAtUtc, 126),
         CurrencyCode,
         CASE WHEN PaidAmount > 0 THEN 'Partially Paid' ELSE 'Not Paid' END
ORDER BY DueMonth DESC, CurrencyCode, PaymentState;

