CREATE DATABASE IF NOT EXISTS ProductionERP 
    CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE ProductionERP;
CREATE TABLE Materials (
    MaterialID INT AUTO_INCREMENT PRIMARY KEY,
    MaterialName VARCHAR(100) NOT NULL,
    UnitCost DECIMAL(18,2) NOT NULL
) ENGINE=InnoDB;
CREATE TABLE Products (
    ProductID INT AUTO_INCREMENT PRIMARY KEY,
    ProductName VARCHAR(100) NOT NULL,
    SellingPrice DECIMAL(18,2) NOT NULL
) ENGINE=InnoDB;
CREATE TABLE Specifications (
    SpecID INT AUTO_INCREMENT PRIMARY KEY,
    ProductID INT NOT NULL,
    MaterialID INT NOT NULL,
    QuantityPerUnit DECIMAL(18,4) NOT NULL,
    FOREIGN KEY (ProductID) REFERENCES Products(ProductID),
    FOREIGN KEY (MaterialID) REFERENCES Materials(MaterialID)
) ENGINE=InnoDB;
CREATE TABLE Customers (
    CustomerID INT AUTO_INCREMENT PRIMARY KEY,
    CustomerName VARCHAR(100) NOT NULL,
    ContactInfo VARCHAR(200)
) ENGINE=InnoDB;
CREATE TABLE SalesOrders (
    OrderID INT AUTO_INCREMENT PRIMARY KEY,
    CustomerID INT NOT NULL,
    OrderDate DATE NOT NULL,
    TotalAmount DECIMAL(18,2) DEFAULT NULL,
    FOREIGN KEY (CustomerID) REFERENCES Customers(CustomerID)
) ENGINE=InnoDB;
CREATE TABLE OrderDetails (
    OrderDetailID INT AUTO_INCREMENT PRIMARY KEY,
    OrderID INT NOT NULL,
    ProductID INT NOT NULL,
    Quantity INT NOT NULL,
    LineTotal DECIMAL(18,2) DEFAULT NULL,
    FOREIGN KEY (OrderID) REFERENCES SalesOrders(OrderID),
    FOREIGN KEY (ProductID) REFERENCES Products(ProductID)
) ENGINE=InnoDB;

-- 2. Вставка тестовых данных (без изменений)

INSERT INTO Materials (MaterialName, UnitCost) VALUES
    ('Древесина', 150.00),
    ('Металл', 320.00),
    ('Пластик', 80.00);
INSERT INTO Products (ProductName, SellingPrice) VALUES
    ('Стул', 2500.00),
    ('Стол', 4800.00),
    ('Шкаф', 8900.00);
INSERT INTO Specifications (ProductID, MaterialID, QuantityPerUnit) VALUES
    (1, 1, 1.5),
    (1, 2, 0.3),
    (2, 1, 2.0),
    (2, 3, 0.8),
    (3, 1, 3.0),
    (3, 2, 1.2);
INSERT INTO Customers (CustomerName, ContactInfo) VALUES
    ('ООО "Ромашка"', 'roma@mail.ru'),
    ('ИП Иванов', '+7-912-345-67-89'),
    ('ЗАО "Березка"', 'berezka@bk.ru');
INSERT INTO SalesOrders (CustomerID, OrderDate, TotalAmount) VALUES
    (1, '2026-05-15', NULL),
    (2, '2026-05-20', NULL),
    (3, '2026-05-25', NULL);
INSERT INTO OrderDetails (OrderID, ProductID, Quantity, LineTotal) VALUES
    (1, 1, 2, NULL),
    (1, 2, 1, NULL),
    (2, 3, 1, NULL),
    (3, 1, 3, NULL),
    (3, 3, 2, NULL);

-- 3. Хранимая процедура и триггеры (без изменений)

DELIMITER $$
DROP PROCEDURE IF EXISTS GetMaxOrdersReport$$
CREATE PROCEDURE GetMaxOrdersReport(IN StartDate DATE, IN EndDate DATE)
BEGIN
    DECLARE max_orders INT;
    DECLARE max_product_qty INT;
    DECLARE max_order_sum DECIMAL(18,2);
    DECLARE top_customer VARCHAR(100);

    SELECT COUNT(OrderID) INTO max_orders
    FROM SalesOrders
    WHERE OrderDate BETWEEN StartDate AND EndDate
    GROUP BY CustomerID
    ORDER BY COUNT(OrderID) DESC
    LIMIT 1;

    SELECT SUM(od.Quantity) INTO max_product_qty
    FROM OrderDetails od
    JOIN SalesOrders so ON od.OrderID = so.OrderID
    WHERE so.OrderDate BETWEEN StartDate AND EndDate
    GROUP BY od.OrderID
    ORDER BY SUM(od.Quantity) DESC
    LIMIT 1;

    SELECT SUM(so.TotalAmount) INTO max_order_sum
    FROM SalesOrders so
    WHERE so.OrderDate BETWEEN StartDate AND EndDate
    GROUP BY so.CustomerID
    ORDER BY SUM(so.TotalAmount) DESC
    LIMIT 1;

    SELECT c.CustomerName INTO top_customer
    FROM SalesOrders so
    JOIN Customers c ON so.CustomerID = c.CustomerID
    WHERE so.OrderDate BETWEEN StartDate AND EndDate
    GROUP BY c.CustomerName
    ORDER BY SUM(so.TotalAmount) DESC
    LIMIT 1;

    SELECT max_orders AS MaxOrdersCount,
           max_product_qty AS MaxProductQuantity,
           max_order_sum AS MaxOrderTotalSum,
           top_customer AS CustomerWithMaxSum;
END$$

DROP TRIGGER IF EXISTS trg_CalculateOrderTotal$$
CREATE TRIGGER trg_CalculateOrderTotal
AFTER INSERT ON OrderDetails
FOR EACH ROW
BEGIN
    UPDATE OrderDetails
    SET LineTotal = NEW.Quantity * (SELECT SellingPrice FROM Products WHERE ProductID = NEW.ProductID)
    WHERE OrderDetailID = NEW.OrderDetailID;

    UPDATE SalesOrders
    SET TotalAmount = (SELECT SUM(LineTotal) FROM OrderDetails WHERE OrderID = NEW.OrderID)
    WHERE OrderID = NEW.OrderID;
END$$

DROP TRIGGER IF EXISTS trg_UpdateOrderTotal$$
CREATE TRIGGER trg_UpdateOrderTotal
AFTER UPDATE ON OrderDetails
FOR EACH ROW
BEGIN
    IF NEW.Quantity <> OLD.Quantity OR NEW.ProductID <> OLD.ProductID THEN
        UPDATE OrderDetails
        SET LineTotal = NEW.Quantity * (SELECT SellingPrice FROM Products WHERE ProductID = NEW.ProductID)
        WHERE OrderDetailID = NEW.OrderDetailID;

        UPDATE SalesOrders
        SET TotalAmount = (SELECT SUM(LineTotal) FROM OrderDetails WHERE OrderID = NEW.OrderID)
        WHERE OrderID = NEW.OrderID;
    END IF;
END$$
DELIMITER ;

-- 4. БЛОК АРХИВАЦИИ ЗА МАЙ 2026 ГОДА

USE ProductionERP;
SET @archive_year = 2026;
SET @archive_month = 5;
SET @month_name = 'may';
SET @archive_table = CONCAT('Order_', @month_name);
SET @sql_create = CONCAT('
    CREATE TABLE IF NOT EXISTS `', @archive_table, '` (
        OrderID INT,
        CustomerID INT,
        OrderDate DATE,
        TotalAmount DECIMAL(18,2),
        ArchivedDate DATETIME DEFAULT CURRENT_TIMESTAMP
    ) ENGINE=InnoDB
');
PREPARE stmt FROM @sql_create;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
SET @sql_copy = CONCAT('
    INSERT INTO `', @archive_table, '` (OrderID, CustomerID, OrderDate, TotalAmount, ArchivedDate)
    SELECT OrderID, CustomerID, OrderDate, TotalAmount, NOW()
    FROM SalesOrders
    WHERE YEAR(OrderDate) = ', @archive_year, ' AND MONTH(OrderDate) = ', @archive_month, '
');
PREPARE stmt FROM @sql_copy;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
DELETE od FROM OrderDetails od
JOIN SalesOrders so ON od.OrderID = so.OrderID
WHERE YEAR(so.OrderDate) = @archive_year AND MONTH(so.OrderDate) = @archive_month;
SET @sql_delete = CONCAT('
    DELETE FROM SalesOrders
    WHERE YEAR(OrderDate) = ', @archive_year, ' AND MONTH(OrderDate) = ', @archive_month, '
');
PREPARE stmt FROM @sql_delete;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;