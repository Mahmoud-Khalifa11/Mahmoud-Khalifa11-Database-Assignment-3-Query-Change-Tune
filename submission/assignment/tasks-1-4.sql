USE LmsTrainingLab;
GO

-- 1.1 + 1.2 + 1.3
DROP TABLE IF EXISTS #LateInvoices;

SELECT
    InvoiceNumber,
    StudentId,
    TotalAmount,
    PaidAmount,
    TotalAmount - PaidAmount                           AS RemainingAmount,
    DATEDIFF(DAY, DueAtUtc, SYSUTCDATETIME())          AS DaysLate,
    CASE
        WHEN DueAtUtc < DATEADD(MONTH, -2, SYSUTCDATETIME())
             OR TotalAmount - PaidAmount > 10000       THEN 'Urgent'
        WHEN DueAtUtc < DATEADD(MONTH, -1, SYSUTCDATETIME()) THEN 'Medium'
        ELSE 'Low'
    END                                                AS Priority
INTO #LateInvoices
FROM finance.Invoices
WHERE DueAtUtc < SYSUTCDATETIME()
  AND PaidAmount < TotalAmount;

SELECT *
FROM #LateInvoices
ORDER BY
    CASE Priority WHEN 'Urgent' THEN 1 WHEN 'Medium' THEN 2 ELSE 3 END,
    RemainingAmount DESC;


--/......................................../

-- 2.1
INSERT INTO academic.Departments (Code, Name, IsActive, CreatedAtUtc, IsDeleted)
VALUES ('DSAI', N'Data Science & Artificial Intelligence', 1, SYSUTCDATETIME(), 0);
GO

-- 2.2
DECLARE @DeptId INT = (SELECT Id FROM academic.Departments WHERE Code = 'DSAI');

INSERT INTO academic.Courses
    (DepartmentId, Code, Title, CreditHours, PassingScore, IsActive, CreatedAtUtc, Price)
VALUES
    (@DeptId, 'DSAI-101', N'Introduction to Data Analysis', 3, 60, 1, SYSUTCDATETIME(), 0);
GO

-- 2.3
INSERT INTO delivery.AcademicTerms
    (AcademicYear, TermCode, Name, StartDate, EndDate,
     RegistrationStartDate, RegistrationEndDate, Status)
VALUES
    (2027, 'SUMMER', N'Summer 2027',
     '2027-06-15', '2027-08-31',
     '2027-05-01', '2027-06-10', 1);
GO

-- 2.4
INSERT INTO communication.Announcements
    (SectionId, Title, Body, PublishedAtUtc, ExpiresAtUtc,
     CreatedByUserId, CreatedAtUtc, UpdatedAtUtc, Status)
VALUES
    (NULL, N'Summer 2027 Registration Opens on 1 May',
     N'Registration for the Summer 2027 term opens on 1 May 2027.',
     SYSUTCDATETIME(), NULL,
     4, SYSUTCDATETIME(), SYSUTCDATETIME(), 2);
GO

-- 2.5
INSERT INTO [identity].Roles (Code, Name, Description, IsSystem, IsDeleted)
VALUES ('TEACHING_ASSISTANT', N'Teaching Assistant', N'Teaching Assistants', 0, 0);
GO

--//.................................................................//

-- 3.1
CREATE SEQUENCE finance.InvoiceNumberSeq
    AS BIGINT
    START WITH 1
    INCREMENT BY 1
    NO CYCLE;
GO

-- 3.2
DECLARE @Seq BIGINT = NEXT VALUE FOR finance.InvoiceNumberSeq;
DECLARE @InvoiceNumber VARCHAR(50) =
    CONCAT('LAB-INV-', YEAR(SYSUTCDATETIME()), '-', RIGHT('000000' + CAST(@Seq AS VARCHAR(10)), 6));

DECLARE @StudentId BIGINT, @TermId BIGINT;
SELECT TOP 1 @StudentId = StudentId, @TermId = TermId
FROM finance.Invoices
ORDER BY Id DESC;

INSERT INTO finance.Invoices
    (InvoiceNumber, StudentId, TermId, CurrencyCode, IssuedAtUtc, DueAtUtc,
     TotalAmount, PaidAmount, CreatedAtUtc, Status)
VALUES
    (@InvoiceNumber, @StudentId, @TermId, 'EGP', SYSUTCDATETIME(),
     DATEADD(DAY, 30, SYSUTCDATETIME()), 4500, 0, SYSUTCDATETIME(), 1);

SELECT * FROM finance.Invoices WHERE InvoiceNumber = @InvoiceNumber;
GO

-- 3.3
BEGIN TRANSACTION;
    DECLARE @Taken BIGINT = NEXT VALUE FOR finance.InvoiceNumberSeq;
    SELECT @Taken AS NumberTakenInsideTransaction;
ROLLBACK TRANSACTION;

DECLARE @After BIGINT = NEXT VALUE FOR finance.InvoiceNumberSeq;
SELECT @After AS NextNumberAfterRollback;
GO

--//------------------------------------------//

-- 4
DECLARE @NewTermId    INT = (SELECT Id FROM delivery.AcademicTerms
                             WHERE AcademicYear = 2027 AND TermCode = 'SUMMER');

DECLARE @SourceTermId INT = (SELECT TOP 1 Id FROM delivery.AcademicTerms
                             WHERE Id <> @NewTermId
                             ORDER BY StartDate DESC);

INSERT INTO delivery.Sections
    (CourseId, TermId, SectionCode, Capacity, Location, CreatedAtUtc, DeliveryMode, Status)
SELECT
    CourseId, @NewTermId, SectionCode, Capacity, Location, SYSUTCDATETIME(), DeliveryMode, Status
FROM delivery.Sections
WHERE TermId = @SourceTermId;

--sections гАлоМои
SELECT *
FROM delivery.Sections
WHERE TermId = @NewTermId;