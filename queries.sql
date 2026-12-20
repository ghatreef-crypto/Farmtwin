-- FarmTwin - Queries by Ghatreef

USE FarmTwin;

-- Q1: Show All Farmers
SELECT * FROM Farmer;

-- Q2: Show Farmers from Peshawar
SELECT * FROM Farmer WHERE City = 'Peshawar';

-- Q3: Show Workers Sorted by Salary
SELECT * FROM Worker ORDER BY Salary DESC;

-- Q4: Show Total Sale
SELECT SUM(TotalAmount) AS Total_Sale FROM Sale;

-- Q5: Show Total Sale of Each Product
SELECT ProductID, SUM(TotalAmount) AS Total
FROM Sale GROUP BY ProductID;

-- Q6: Show Products with Sale More Than 17000
SELECT ProductID, SUM(TotalAmount) AS Total
FROM Sale GROUP BY ProductID
HAVING SUM(TotalAmount) > 17000;

-- Q7: Farmer and Farm JOIN
SELECT Farmer.Name, Farm.FarmName
FROM Farmer JOIN Farm ON Farmer.FarmerID = Farm.FarmerID;

-- Q8: Farm and Crop JOIN
SELECT Farm.FarmName, Crop.CropName
FROM Farm JOIN Crop ON Farm.FarmID = Crop.FarmID;

-- Q9: Product and Sale JOIN
SELECT Product.ProductName, Sale.Quantity, Sale.TotalAmount
FROM Product JOIN Sale ON Product.ProductID = Sale.ProductID;

-- Q10: LEFT JOIN - All Farms with or without Crop
SELECT Farm.FarmName, Crop.CropName
FROM Farm LEFT JOIN Crop ON Farm.FarmID = Crop.FarmID;

-- Q11: Most Expensive Product (Subquery)
SELECT * FROM Product
WHERE Price = (SELECT MAX(Price) FROM Product);

-- Q12: Farms with Expense More Than 10000 (Subquery)
SELECT FarmName FROM Farm
WHERE FarmID IN (SELECT FarmID FROM Expense WHERE Amount > 10000);

-- Q13: Names of Farmers and Workers Together (UNION)
SELECT Name FROM Farmer
UNION
SELECT Name FROM Worker;

-- Q14: Total Expense of Each Farm
SELECT FarmID, SUM(Amount) AS Total_Expense
FROM Expense GROUP BY FarmID;

-- Q15: REPORT - Total Sale of Each Farmer
SELECT Farmer.Name AS Farmer_Name, SUM(Sale.TotalAmount) AS Total_Sale
FROM Farmer
JOIN Farm ON Farmer.FarmerID = Farm.FarmerID
JOIN Crop ON Farm.FarmID = Crop.FarmID
JOIN Product ON Crop.CropID = Product.CropID
JOIN Sale ON Product.ProductID = Sale.ProductID
GROUP BY Farmer.Name
ORDER BY Total_Sale DESC;
