USE LmsTrainingLab;
GO
SET STATISTICS IO ON;
GO

-- 9.1
SELECT DISTINCT CategoryId
FROM dbo.BigTable;
GO

-- 9.2 
CREATE INDEX IX_BigTable_CategoryId ON dbo.BigTable (CategoryId);
GO

SELECT DISTINCT CategoryId
FROM dbo.BigTable;
GO

DROP INDEX IX_BigTable_CategoryId ON dbo.BigTable;
GO

-- 9.3 
SELECT DISTINCT Id
FROM dbo.BigTable;
GO