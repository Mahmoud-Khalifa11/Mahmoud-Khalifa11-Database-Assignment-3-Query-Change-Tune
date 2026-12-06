USE LmsTrainingLab;
GO

-- 11.1 
UPDATE academic.Courses
SET PassingScore = 65
WHERE DepartmentId = (SELECT Id FROM academic.Departments WHERE Code = 'DSAI');
GO


-- 11.2  
UPDATE delivery.Enrollments
SET FinalGrade = CASE
                     WHEN FinalScore >= 90 THEN 'A'
                     WHEN FinalScore >= 80 THEN 'B'
                     WHEN FinalScore >= 70 THEN 'C'
                     WHEN FinalScore >= 60 THEN 'D'
                     ELSE 'F'
                 END
WHERE CompletedAtUtc IS NOT NULL
  AND FinalScore IS NOT NULL;
GO

-- check
SELECT FinalGrade, COUNT(*) AS Total, MIN(FinalScore) AS MinScore, MAX(FinalScore) AS MaxScore
FROM delivery.Enrollments
WHERE CompletedAtUtc IS NOT NULL AND FinalScore IS NOT NULL
GROUP BY FinalGrade
ORDER BY FinalGrade;
GO

-- 11.3
DELETE FROM [identity].Roles
WHERE Code = 'TEACHING_ASSISTANT';
GO

-- 11.4
DROP TABLE IF EXISTS dbo.PaymentStaging;
CREATE TABLE dbo.PaymentStaging (
    Id            INT IDENTITY(1,1) PRIMARY KEY,
    InvoiceNumber VARCHAR(50)   NOT NULL,
    Amount        DECIMAL(12,2) NOT NULL,
    PaidAtUtc     DATETIME2     NOT NULL,
    SourceFile    NVARCHAR(200) NULL
);
GO

INSERT INTO dbo.PaymentStaging (InvoiceNumber, Amount, PaidAtUtc, SourceFile)
VALUES ('LAB-INV-2026-000001', 1500.00, SYSUTCDATETIME(), N'payments_2026-12-05.csv'),
       ('LAB-INV-2026-000001', 1000.00, SYSUTCDATETIME(), N'payments_2026-12-05.csv'),
       ('LAB-INV-2026-000001',  500.00, SYSUTCDATETIME(), N'payments_2026-12-05.csv');

SELECT COUNT(*) AS RowsAfterLoad FROM dbo.PaymentStaging;   -- 3

TRUNCATE TABLE dbo.PaymentStaging;

SELECT COUNT(*) AS RowsAfterTruncate FROM dbo.PaymentStaging;   -- 0
GO


-- 11.5  Clean up practice tables
-- before
SELECT name AS PracticeTablesBefore
FROM sys.tables
WHERE SCHEMA_NAME(schema_id) = 'dbo'
  AND name IN ('PaymentStaging', 'BigTable');

DROP TABLE IF EXISTS dbo.PaymentStaging;   -- Task 11.4
DROP TABLE IF EXISTS dbo.BigTable;         -- Tasks 8 and 9
DROP TABLE IF EXISTS #LateInvoices;        -- Task 1 

-- after
SELECT name AS PracticeTablesAfter
FROM sys.tables
WHERE SCHEMA_NAME(schema_id) = 'dbo'
  AND name IN ('PaymentStaging', 'BigTable');
GO

--/-----------------------------------------------------------------------------------------------------/
-- 12.1 history 
DROP TABLE IF EXISTS dbo.CoursePassMarkHistory;
CREATE TABLE dbo.CoursePassMarkHistory (
    Id           INT IDENTITY(1,1) PRIMARY KEY,
    CourseId     INT           NOT NULL,
    OldPassMark  DECIMAL(9,2)  NOT NULL,
    NewPassMark  DECIMAL(9,2)  NOT NULL,
    ChangedAtUtc DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),
    ChangedBy    NVARCHAR(128) NOT NULL DEFAULT SUSER_SNAME()
);
GO

-- 12.1 
UPDATE academic.Courses
SET PassingScore = 70
OUTPUT inserted.Id, deleted.PassingScore, inserted.PassingScore
INTO dbo.CoursePassMarkHistory (CourseId, OldPassMark, NewPassMark)
WHERE DepartmentId = (SELECT TOP 1 Id FROM academic.Departments WHERE Code <> 'DSAI' ORDER BY Id)
  AND PassingScore <> 70;

SELECT * FROM dbo.CoursePassMarkHistory;
GO

-- 12.2 
DROP TABLE IF EXISTS dbo.AnnouncementsArchive;
CREATE TABLE dbo.AnnouncementsArchive (
    Id              BIGINT        NOT NULL,
    SectionId       BIGINT        NULL,
    Title           NVARCHAR(MAX) NOT NULL,
    Body            NVARCHAR(MAX) NOT NULL,
    PublishedAtUtc  DATETIME2     NULL,
    ExpiresAtUtc    DATETIME2     NULL,
    CreatedByUserId BIGINT        NOT NULL,
    CreatedAtUtc    DATETIME2     NOT NULL,
    UpdatedAtUtc    DATETIME2     NOT NULL,
    Status          TINYINT       NOT NULL,
    ArchivedAtUtc   DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME()
);
GO


SELECT COUNT(*) AS ExpiredOver6Months
FROM communication.Announcements
WHERE ExpiresAtUtc < DATEADD(MONTH, -6, SYSUTCDATETIME());

-- 12.2 
DELETE FROM communication.Announcements
OUTPUT deleted.Id, deleted.SectionId, deleted.Title, deleted.Body, deleted.PublishedAtUtc,
       deleted.ExpiresAtUtc, deleted.CreatedByUserId, deleted.CreatedAtUtc,
       deleted.UpdatedAtUtc, deleted.Status
INTO dbo.AnnouncementsArchive
     (Id, SectionId, Title, Body, PublishedAtUtc, ExpiresAtUtc, CreatedByUserId, CreatedAtUtc, UpdatedAtUtc, Status)
WHERE ExpiresAtUtc < DATEADD(MONTH, -6, SYSUTCDATETIME());

SELECT COUNT(*) AS ArchivedRows FROM dbo.AnnouncementsArchive;
GO

--/-------------------------------------------------------------------------------------------------------------------/
-- 13.0 
DROP TABLE IF EXISTS dbo.WebsiteCourseCatalog;
CREATE TABLE dbo.WebsiteCourseCatalog (
    CourseId        INT           NOT NULL PRIMARY KEY,
    Code            VARCHAR(50)   NOT NULL,
    Title           NVARCHAR(500) NOT NULL,
    Credits         DECIMAL(9,2)  NOT NULL,
    IsVisible       BIT           NOT NULL,
    LastSyncedAtUtc DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

-- 13.0 
DECLARE @DeptId INT = (SELECT Id FROM academic.Departments WHERE Code = 'DSAI');
INSERT INTO academic.Courses (DepartmentId, Code, Title, CreditHours, PassingScore, IsActive, CreatedAtUtc, Price)
VALUES (@DeptId, 'DSAI-102', N'Data Visualization', 3, 65, 1, SYSUTCDATETIME(), 0);
GO

-- 13.1 
MERGE dbo.WebsiteCourseCatalog AS t
USING academic.Courses AS s
   ON t.CourseId = s.Id
WHEN NOT MATCHED BY TARGET AND s.IsActive = 1 THEN
    INSERT (CourseId, Code, Title, Credits, IsVisible)
    VALUES (s.Id, s.Code, s.Title, s.CreditHours, 1)
WHEN MATCHED AND (   t.Code      <> s.Code
                  OR t.Title     <> s.Title
                  OR t.Credits   <> s.CreditHours
                  OR t.IsVisible <> s.IsActive) THEN
    UPDATE SET t.Code            = s.Code,
               t.Title           = s.Title,
               t.Credits         = s.CreditHours,
               t.IsVisible       = s.IsActive,
               t.LastSyncedAtUtc = SYSUTCDATETIME()
WHEN NOT MATCHED BY SOURCE AND t.IsVisible = 1 THEN
    UPDATE SET t.IsVisible = 0, t.LastSyncedAtUtc = SYSUTCDATETIME()
OUTPUT $action          AS Action,
       inserted.CourseId AS CourseId,
       deleted.Title     AS OldTitle,  inserted.Title     AS NewTitle,
       deleted.IsVisible AS OldVisible, inserted.IsVisible AS NewVisible;
GO

-- 13.2 
UPDATE academic.Courses SET Title = N'Introduction to Data Analysis (Updated)' WHERE Code = 'DSAI-101';
UPDATE academic.Courses SET IsActive = 0 WHERE Code = 'DSAI-102';
GO

