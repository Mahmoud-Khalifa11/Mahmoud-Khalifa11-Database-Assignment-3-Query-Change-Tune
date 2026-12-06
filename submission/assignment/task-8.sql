USE LmsTrainingLab;
GO

-- 8.0 
DROP TABLE IF EXISTS dbo.BigTable;
CREATE TABLE dbo.BigTable (
    Id         INT IDENTITY(1,1) PRIMARY KEY,
    CategoryId INT           NOT NULL,
    Amount     DECIMAL(12,2) NOT NULL,
    Note       CHAR(100)     NOT NULL
);
GO

INSERT INTO dbo.BigTable (CategoryId, Amount, Note)
VALUES (1, 1, REPLICATE('x', 100));

DECLARE @i INT = 0;
WHILE @i < 20
BEGIN
    INSERT INTO dbo.BigTable (CategoryId, Amount, Note)
    SELECT ABS(CHECKSUM(NEWID())) % 1000,
           ABS(CHECKSUM(NEWID())) % 1000000 / 100.0,
           Note
    FROM dbo.BigTable;
    SET @i += 1;
END;
GO

SELECT COUNT(*) AS TotalRows FROM dbo.BigTable;  
GO

-- 8.1 The problem
DECLARE @sql NVARCHAR(MAX) =
    N'SELECT Id, CategoryId, Amount, Note
      FROM dbo.BigTable
      WHERE Id <= @MaxId
      ORDER BY Amount DESC;';

EXEC sp_executesql @sql, N'@MaxId INT', @MaxId = 100;       
EXEC sp_executesql @sql, N'@MaxId INT', @MaxId = 1000000;   
GO

-- 8.2 
SELECT Id, CategoryId, Amount, Note
FROM dbo.BigTable
WHERE Id <= 1000000
ORDER BY Amount DESC
OPTION (RECOMPILE);
GO