


--Q1. List top 5 customers by total order amount.
--Retrieve the top 5 customers who have spent the most across all sales orders. Show CustomerID, CustomerName, and TotalSpent.


SELECT TOP 5
    c.CustomerID AS Customer_ID,
    c.Name AS Customer_Name,
    SUM(s.TotalAmount) AS Total_Spent
FROM
    salesorder s
INNER JOIN
    customer c
ON
    s.CustomerID = c.CustomerID
GROUP BY
    c.CustomerID,
    c.Name
ORDER BY
    TotalSpent DESC;

--Q2. Find the number of products supplied by each supplier.
--Display SupplierID, SupplierName, and ProductCount. Only include suppliers that have more than 10 products.

SELECT
    s.SupplierID,
    s.Name AS SupplierName,
    COUNT(DISTINCT pod.ProductID) AS ProductCount
FROM
    supplier s
INNER JOIN
    purchaseorder po
    ON s.SupplierID = po.SupplierID
INNER JOIN
    purchaseorderdetail pod
    ON po.OrderID = pod.OrderID
GROUP BY
    s.SupplierID,
    s.Name
HAVING
    COUNT(DISTINCT pod.ProductID) > 10;


--Q3. Identify products that have been ordered but never returned.
--Show ProductID, ProductName, and total order quantity.

SELECT
    p.ProductID AS Product_ID,
    p.Name AS Product_Name,
    SUM(sod.Quantity) AS Total_Order_Quantity
FROM
    salesorderdetail sod
INNER JOIN
    product p
    ON sod.ProductID = p.ProductID
LEFT JOIN
    returndetail rd
    ON sod.ProductID = rd.ProductID
WHERE
    rd.ProductID IS NULL
GROUP BY
    p.ProductID,
    p.Name;


--Q4. For each category, find the most expensive product.
--Display CategoryID, CategoryName, ProductName, and Price. Use a subquery to get the max price per category.

SELECT
    c.CategoryID AS Category_ID,
    c.Name AS Category_Name,
    p.Name AS Product_Name,
    p.Price
FROM
    product p
INNER JOIN category c ON p.CategoryID = c.CategoryID
WHERE
    p.Price = (
        SELECT
            MAX(p2.Price)
        FROM
            product p2
        WHERE
            p2.CategoryID = p.CategoryID
    )
ORDER BY
    c.CategoryID;



--Q5. List all sales orders with customer name, product name, category, and supplier.
--For each sales order, display:
--OrderID, CustomerName, ProductName, CategoryName, SupplierName, and Quantity.

SELECT
    so.OrderID,
    c.Name AS CustomerName,
    p.Name AS ProductName,
    cat.Name AS CategoryName,
    s.Name AS SupplierName,
    sod.Quantity
FROM
    salesorder so
INNER JOIN customer c ON so.CustomerID = c.CustomerID
INNER JOIN salesorderdetail sod ON so.OrderID = sod.OrderID
INNER JOIN product p ON sod.ProductID = p.ProductID
INNER JOIN category cat ON p.CategoryID = cat.CategoryID
INNER JOIN purchaseorderdetail pod ON p.ProductID = pod.ProductID
INNER JOIN purchaseorder po ON pod.OrderID = po.OrderID
INNER JOIN supplier s ON po.SupplierID = s.SupplierID
ORDER BY 
    so.OrderID;



--Q6. Find all shipments with details of warehouse, manager, and products shipped.
--Display:
--ShipmentID, WarehouseName, ManagerName, ProductName, QuantityShipped, and TrackingNumber.

SELECT
    sh.ShipmentID,
    l.Name AS WarehouseName,
    e.Name AS ManagerName,
    p.Name AS ProductName,
    sd.Quantity AS QuantityShipped,
    sh.TrackingNumber
FROM
    shipment sh
INNER JOIN shipmentdetail sd ON sh.ShipmentID = sd.ShipmentID
INNER JOIN product p ON sd.ProductID = p.ProductID
INNER JOIN warehouse w ON sh.WarehouseID = w.WarehouseID
INNER JOIN location l ON w.LocationID = l.LocationID
INNER JOIN employee e ON w.ManagerID = e.EmployeeID
ORDER BY
    sh.ShipmentID;


--Q7. Find the top 3 highest-value orders per customer using RANK(). Display CustomerID, CustomerName, OrderID, and TotalAmount.

SELECT
    CustomerID,
    CustomerName,
    OrderID,
    TotalAmount
FROM (
    SELECT
        c.CustomerID,
        c.Name AS CustomerName,
        so.OrderID,
        so.TotalAmount,
        RANK() OVER (
            PARTITION BY c.CustomerID
            ORDER BY so.TotalAmount DESC
        ) AS order_rank
    FROM salesorder so
    INNER JOIN customer c ON so.CustomerID = c.CustomerID
) ranked_orders
WHERE order_rank <= 3
ORDER BY CustomerID, TotalAmount DESC;



--Q8. For each product, show its sales history with the previous and next sales quantities (based on order date). Display ProductID, ProductName, OrderID, OrderDate, Quantity, PrevQuantity, and NextQuantity.

SELECT
    p.ProductID,
    p.Name AS ProductName,
    so.OrderID,
    so.OrderDate,
    sod.Quantity,
    LAG(sod.Quantity) OVER (
        PARTITION BY p.ProductID
        ORDER BY so.OrderDate
    ) AS PrevQuantity,
    LEAD(sod.Quantity) OVER (
        PARTITION BY p.ProductID
        ORDER BY so.OrderDate
    ) AS NextQuantity
FROM salesorderdetail sod
INNER JOIN salesorder so ON sod.OrderID = so.OrderID
INNER JOIN product p ON sod.ProductID = p.ProductID
ORDER BY p.ProductID, so.OrderDate;

--Q9. Create a view named vw_CustomerOrderSummary that shows for each customer:
--CustomerID, CustomerName, TotalOrders, TotalAmountSpent, and LastOrderDate.

CREATE VIEW vw_CustomerOrderSummary AS
SELECT
    c.CustomerID,
    c.Name AS CustomerName,
    COUNT(so.OrderID) AS TotalOrders,
    SUM(so.TotalAmount) AS TotalAmountSpent,
    MAX(so.OrderDate) AS LastOrderDate
FROM
    customer c
LEFT JOIN
    salesorder so
        ON c.CustomerID = so.CustomerID
GROUP BY
    c.CustomerID,
    c.Name;

SELECT name AS ViewName FROM sys.views;

SELECT * FROM vw_CustomerOrderSummary;





--Q10. Write a stored procedure sp_GetSupplierSales that takes a SupplierID as input and returns the total sales amount for all products supplied by that supplier.

CREATE PROCEDURE sp_GetSupplierSales
    @SupplierID INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        s.SupplierID,
        s.Name AS SupplierName,
        SUM(sod.Quantity * sod.UnitPrice) AS TotalSalesAmount
    FROM supplier s
    INNER JOIN purchaseorder po ON s.SupplierID = po.SupplierID
    INNER JOIN purchaseorderdetail pod ON po.OrderID = pod.OrderID
    INNER JOIN salesorderdetail sod ON pod.ProductID = sod.ProductID
    WHERE s.SupplierID = @SupplierID
    GROUP BY s.SupplierID, s.Name;
END;

EXEC sp_GetSupplierSales @SupplierID = 3;