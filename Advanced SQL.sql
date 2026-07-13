-- Q1. What is a Common Table Expression (CTE), and how does it
-- improve SQL query readability?
--
-- A CTE is a temporary, named result set defined using the WITH
-- keyword, which exists only for the duration of the query that
-- references it. It works like a "virtual table" you can select
-- from, join, or filter within the main query.
--
-- It improves readability because:
--   - It breaks a complex query into logical, named steps instead
--     of nesting subqueries inside subqueries.
--   - It avoids repeating the same subquery logic multiple times.
--   - It can be made recursive, which is useful for hierarchical
--     data (e.g., org charts, category trees) that plain subqueries
--     cannot handle.
--
-- Example:
-- WITH HighScorers AS (
--     SELECT name, score FROM Student_Performance WHERE score > 80
-- )
-- SELECT * FROM HighScorers ORDER BY score DESC;


-- Q2. Why are some views updatable while others are read-only?
-- Explain with an example.
--
-- A view is just a stored SELECT query. It is updatable only when
-- the database can trace every column back to a single, unambiguous
-- row in one base table. This is generally true when the view:
--   - Is based on a single table (no JOINs).
--   - Does not use GROUP BY, aggregate functions (SUM, COUNT, AVG),
--     DISTINCT, or UNION.
--   - Includes the primary key of the base table.
--
-- A view becomes read-only when it involves joins across multiple
-- tables, aggregations, or computed/derived columns, because there
-- is no single, unambiguous base-table row for the database to
-- update.
--
-- Example:
--   CREATE VIEW vw_ProductPrices AS
--   SELECT ProductID, ProductName, Price FROM Products;
--   -- Updatable: single table, no aggregation.
--
--   CREATE VIEW vw_CategorySummary AS
--   SELECT Category, COUNT(*) AS TotalProducts, AVG(Price) AS AveragePrice
--   FROM Products GROUP BY Category;
--   -- Read-only: uses GROUP BY and aggregate functions.


-- Q3. What advantages do stored procedures offer compared to
-- writing raw SQL queries repeatedly?
--
--   - Reusability: written once, called many times with different
--     parameters, instead of retyping/copy-pasting SQL.
--   - Performance: precompiled and cached by the database, so
--     repeated calls run faster than ad-hoc SQL.
--   - Reduced network traffic: the client sends one CALL statement
--     instead of a full multi-line query each time.
--   - Security: users/apps can be granted permission to execute a
--     procedure without being given direct access to the underlying
--     tables, which reduces the risk of SQL injection and misuse.
--   - Maintainability: business logic lives in one place in the
--     database, so it's fixed once rather than in every application
--     that queries the data.


-- Q4. What is the purpose of triggers in a database? Mention one
-- use case where a trigger is essential.
--
-- A trigger is a block of SQL code that runs automatically in
-- response to an INSERT, UPDATE, or DELETE event on a table. Its
-- purpose is to enforce rules or automate actions that must always
-- happen, regardless of which application or user performs the
-- change, without relying on every application to remember to do it.
--
-- Essential use case: audit/archiving. For example, an AFTER DELETE
-- trigger on a Products table that automatically copies a deleted
-- row into a ProductArchive table before it's gone -- this guarantees
-- no deleted record is ever lost, even if the delete comes from a
-- different application, a script, or a manual query.


-- Q5. Explain the need for data modelling and normalization when
-- designing a database.
--
-- Data modelling is the process of defining entities, their
-- attributes, and the relationships between them before building
-- the database. Normalization is the process of organizing those
-- tables to reduce redundancy and dependency issues, typically by
-- splitting data into related tables (e.g., separating Products and
-- Sales instead of repeating product details on every sale row).
--
-- They matter because:
--   - They prevent data duplication (e.g., product name/price
--     stored once in Products, not repeated on every Sales row).
--   - They avoid update/insert/delete anomalies -- e.g., updating a
--     product's price in one place instead of hunting through every
--     row that mentions it.
--   - They enforce data integrity through relationships (foreign
--     keys), so a sale can't reference a product that doesn't exist.
--   - They make the database easier to scale, query, and maintain
--     as the application grows.


-- ============================================
-- DATASET SETUP (for Q6 - Q10)
-- ============================================

CREATE TABLE Products (
    ProductID INT PRIMARY KEY,
    ProductName VARCHAR(100),
    Category VARCHAR(50),
    Price DECIMAL(10,2)
);

INSERT INTO Products VALUES
(1, 'Keyboard', 'Electronics', 1200),
(2, 'Mouse', 'Electronics', 800),
(3, 'Chair', 'Furniture', 2500),
(4, 'Desk', 'Furniture', 5500);

CREATE TABLE Sales (
    SaleID INT PRIMARY KEY,
    ProductID INT,
    Quantity INT,
    SaleDate DATE,
    FOREIGN KEY (ProductID) REFERENCES Products(ProductID)
);

INSERT INTO Sales VALUES
(1, 1, 4, '2024-01-05'),
(2, 2, 10, '2024-01-06'),
(3, 3, 2, '2024-01-10'),
(4, 4, 1, '2024-01-11');


-- ============================================
-- Q6. CTE: total revenue per product (Price * Quantity),
-- only products where revenue > 3000
-- ============================================
WITH ProductRevenue AS (
    SELECT p.ProductID,
           p.ProductName,
           p.Price * s.Quantity AS Revenue
    FROM Products p
    JOIN Sales s ON p.ProductID = s.ProductID
)
SELECT ProductID, ProductName, Revenue
FROM ProductRevenue
WHERE Revenue > 3000;


-- ============================================
-- Q7. View: vw_CategorySummary
-- Category, TotalProducts, AveragePrice
-- ============================================
CREATE VIEW vw_CategorySummary AS
SELECT Category,
       COUNT(*) AS TotalProducts,
       AVG(Price) AS AveragePrice
FROM Products
GROUP BY Category;

-- Usage:
-- SELECT * FROM vw_CategorySummary;


-- ============================================
-- Q8. Updatable view: ProductID, ProductName, Price
-- Then update price of ProductID = 1 through the view
-- ============================================
CREATE VIEW vw_ProductPrices AS
SELECT ProductID, ProductName, Price
FROM Products;

-- This view is updatable (single table, no aggregation),
-- so we can update the base table through it:
UPDATE vw_ProductPrices
SET Price = 1300
WHERE ProductID = 1;

-- Verify:
-- SELECT * FROM Products WHERE ProductID = 1;


-- ============================================
-- Q9. Stored procedure: return all products in a given category
-- ============================================
DELIMITER //

CREATE PROCEDURE GetProductsByCategory(IN in_category VARCHAR(50))
BEGIN
    SELECT ProductID, ProductName, Category, Price
    FROM Products
    WHERE Category = in_category;
END //

DELIMITER ;

-- Usage:
-- CALL GetProductsByCategory('Electronics');


-- ============================================
-- Q10. AFTER DELETE trigger on Products -> archives into
-- ProductArchive (ProductID, ProductName, Category, Price, DeletedAt)
-- ============================================
CREATE TABLE ProductArchive (
    ProductID INT,
    ProductName VARCHAR(100),
    Category VARCHAR(50),
    Price DECIMAL(10,2),
    DeletedAt DATETIME
);

DELIMITER //

CREATE TRIGGER trg_ArchiveDeletedProduct
AFTER DELETE ON Products
FOR EACH ROW
BEGIN
    INSERT INTO ProductArchive (ProductID, ProductName, Category, Price, DeletedAt)
    VALUES (OLD.ProductID, OLD.ProductName, OLD.Category, OLD.Price, NOW());
END //

DELIMITER ;

-- Test:
-- DELETE FROM Products WHERE ProductID = 2;
-- SELECT * FROM ProductArchive;
