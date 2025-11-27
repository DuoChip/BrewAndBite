-- 03_sample_data_checked.sql (CLEANED, RUN AFTER 01_create_tables_checked.sql)
USE BrewAndBite;
GO

/* -------------------------
   1) REGIONS (>=5)
   ------------------------- */
INSERT INTO dbo.Region (region_name, city, district, ward)
SELECT v.region_name, v.city, v.district, v.ward
FROM (VALUES
  ('District 1 - Central','Ho Chi Minh','District 1','Ben Nghe'),
  ('District 3 - Center','Ho Chi Minh','District 3','Ward 6'),
  ('District 7','Ho Chi Minh','District 7','Tan Phu'),
  ('Thu Duc','Ho Chi Minh','Thu Duc','Linh Trung'),
  ('Binh Thanh','Ho Chi Minh','Binh Thanh','Ward 11')
) v(region_name,city,district,ward)
WHERE NOT EXISTS (SELECT 1 FROM dbo.Region r WHERE r.region_name = v.region_name);
GO

/* -------------------------
   2) ADDRESS (>=5) - explicit mapping by region_name
   ------------------------- */
-- For safety, map addresses to regions by matching region_name substrings.
INSERT INTO dbo.Address (region_id, house_number, street_name)
SELECT r.region_id, v.house_number, v.street_name
FROM dbo.Region r
JOIN (VALUES
  ('District 1 - Central','12A','Nguyen Hue'),
  ('District 3 - Center','45','Vo Van Tan'),
  ('District 7','8','Crescent Mall Rd'),
  ('Thu Duc','100','DT 743'),
  ('Binh Thanh','22','Pham Viet Chanh')
) v(region_key, house_number, street_name) ON r.region_name = v.region_key
WHERE NOT EXISTS (SELECT 1 FROM dbo.Address a WHERE a.street_name = v.street_name AND a.house_number = v.house_number);
GO

/* -------------------------
   3) BRANCH (>=5) - map to the addresses we just inserted (one-to-one)
   ------------------------- */
;WITH AddrNumbered AS (
  SELECT address_id, ROW_NUMBER() OVER (ORDER BY address_id) AS rn
  FROM dbo.Address
)
INSERT INTO dbo.Branch (name, phone, working_time, status, address_id)
SELECT v.name, v.phone, v.working_time, v.status, a.address_id
FROM (
  VALUES
    (1,'Brew & Bite D1','0281234567','07:00-22:00','open'),
    (2,'Brew & Bite D3','0281234568','07:00-22:00','open'),
    (3,'Brew & Bite Crescent','0281234569','07:00-22:00','open'),
    (4,'Brew & Bite ThuDuc','0281234570','07:00-21:00','open'),
    (5,'Brew & Bite BinhThanh','0281234571','07:00-21:00','open')
) v(rn,name,phone,working_time,status)
JOIN AddrNumbered a ON a.rn = v.rn
WHERE NOT EXISTS (SELECT 1 FROM dbo.Branch b WHERE b.name = v.name);
GO

/* -------------------------
   4) CATEGORY (>=5)
   ------------------------- */
INSERT INTO dbo.Category (name, description)
SELECT v.name, v.description
FROM (VALUES
  ('Coffee','Hot & iced coffee drinks'),
  ('Tea','Tea based drinks'),
  ('Pastry','Cakes and pastries'),
  ('Smoothie','Fruit smoothies'),
  ('Snack','Light snacks and sides')
) v(name,description)
WHERE NOT EXISTS (SELECT 1 FROM dbo.Category c WHERE c.name = v.name);
GO

/* -------------------------
   5) PRODUCT (>=5)
   ------------------------- */
INSERT INTO dbo.Product (name, description, base_price, status)
SELECT v.name, v.description, v.base_price, v.status
FROM (VALUES
  ('Americano','Black coffee',30.00,'available'),
  ('Cacao Latte','Coffee with milk',40.00,'available'),
  ('Matcha Latte','Matcha + milk',45.00,'available'),
  ('Blueberry Muffin','Muffin with blueberry',25.00,'available'),
  ('Iced Tea','Lemon iced tea',20.00,'available')
) v(name,description,base_price,status)
WHERE NOT EXISTS (SELECT 1 FROM dbo.Product p WHERE p.name = v.name);
GO

/* -------------------------
   6) OFFER (stock per product per branch) (>=5)
   - create offers for products at top 3 branches, then add two more specific combos
   ------------------------- */
INSERT INTO dbo.Offer (product_id, branch_id, stock_quantity)
SELECT p.product_id, b.branch_id,
       CASE 
         WHEN p.name='Americano' THEN 50 
         WHEN p.name='Latte' THEN 30 
         WHEN p.name='Matcha Latte' THEN 20 
         WHEN p.name='Blueberry Muffin' THEN 15 
         ELSE 40 END
FROM dbo.Product p
CROSS JOIN (SELECT TOP (3) branch_id FROM dbo.Branch ORDER BY branch_id) b
WHERE NOT EXISTS (
  SELECT 1 FROM dbo.Offer o WHERE o.product_id = p.product_id AND o.branch_id = b.branch_id
);
-- Add two more distinct offers to reach >=5 rows
INSERT INTO dbo.Offer (product_id, branch_id, stock_quantity)
SELECT p.product_id, br.branch_id,
       CASE WHEN p.name='Americano' THEN 20 ELSE 10 END
FROM dbo.Product p
CROSS JOIN (SELECT TOP (2) branch_id FROM dbo.Branch ORDER BY branch_id DESC) br
WHERE p.name IN ('Americano','Latte')
  AND NOT EXISTS (SELECT 1 FROM dbo.Offer o WHERE o.product_id = p.product_id AND o.branch_id = br.branch_id);
GO

/* -------------------------
   7) VOUCHER (>=5)
   ------------------------- */
INSERT INTO dbo.Voucher (name, discount_rate, condition_text, validity_start, validity_end)
SELECT v.name, v.discount_rate, v.condition_text, v.validity_start, v.validity_end
FROM (VALUES
  ('NEWUSER10',10.00,'10% off for new users','2025-01-01','2025-12-31'),
  ('SUMMER5',5.00,'5% off summer promo','2025-06-01','2025-08-31'),
  ('FESTIVE15',15.00,'15% festive discount','2025-12-01','2025-12-31'),
  ('WELCOME20',20.00,'20% welcome','2025-01-01','2025-12-31'),
  ('WEEKEND5',5.00,'5% weekend promo','2025-01-01','2026-12-31')
) v(name,discount_rate,condition_text,validity_start,validity_end)
WHERE NOT EXISTS (SELECT 1 FROM dbo.Voucher x WHERE x.name = v.name);
GO

/* -------------------------
   8) APPLYVOUCHER (>=5)
   ------------------------- */
INSERT INTO dbo.ApplyVoucher (voucher_id, branch_id)
SELECT v.voucher_id, b.branch_id
FROM dbo.Voucher v
CROSS JOIN (SELECT TOP (3) branch_id FROM dbo.Branch ORDER BY branch_id) b
WHERE NOT EXISTS (SELECT 1 FROM dbo.ApplyVoucher av WHERE av.voucher_id = v.voucher_id AND av.branch_id = b.branch_id);
GO

/* -------------------------
   9) USERS (>=20) safe inserts
   ------------------------- */
INSERT INTO dbo.Users (username, email, password_hash, first_name, last_name, phone, role)
SELECT u.username, u.email, u.password_hash, u.first_name, u.last_name, u.phone, u.role
FROM (VALUES
 ('manager',     'manager@brewandbite.com', '123456', 'Manager', '', '0909000001', 'store_personnel'),
 ('staff',       'staff@brewandbite.com',   '123456', 'Staff',   '', '0909000002', 'store_personnel'),
 ('store_admin', 'admin@brewandbite.com',   '123456', 'Admin',   '', '0909000003', 'store_personnel'),
 ('support',     'support@brewandbite.com', '123456', 'Support', '', '0909000004', 'store_personnel'),
 ('shipper',     'shipper@brewandbite.com', '123456', 'Shipper', '', '0909123456', 'shipper'),
 ('customer',    'customer@gmail.com',      '123456', 'Customer','', '0909888888', 'customer')
) u(username,email,password_hash,first_name,last_name,phone,role)
WHERE NOT EXISTS (SELECT 1 FROM dbo.Users x WHERE x.email = u.email);
GO

/* -------------------------
   10) CUSTOMER (>=5)
   ------------------------- */
INSERT INTO dbo.Customer (user_id, loyalty_points, register_date)
SELECT u.user_id,
       CASE WHEN u.username='customer' THEN 120 WHEN u.username='bob' THEN 50 WHEN u.username='charlie' THEN 10 WHEN u.username='david' THEN 5 ELSE 0 END,
       CONVERT(date,SYSUTCDATETIME())
FROM dbo.Users u
WHERE u.username IN ('customer')
  AND NOT EXISTS (SELECT 1 FROM dbo.Customer c WHERE c.user_id = u.user_id);
GO

/* -------------------------
   11) SHIPPER (>=5)
   ------------------------- */
INSERT INTO dbo.Shipper (user_id, plate_no, active_status)
SELECT u.user_id,
       CASE u.username WHEN 'shipper' THEN '51A-11111' WHEN 'ship2' THEN '51B-22222' WHEN 'ship3' THEN '51C-33333' WHEN 'ship4' THEN '51D-44444' ELSE '51E-55555' END,
       1
FROM dbo.Users u
WHERE u.username IN ('shipper')
  AND NOT EXISTS (SELECT 1 FROM dbo.Shipper s WHERE s.user_id = u.user_id);
GO

/* -------------------------
   12) STORE_PERSONNEL (>=5)
   ------------------------- */
INSERT INTO dbo.Store_Personnel (user_id, role_in_store, work_at_branch_id)
SELECT u.user_id,
       CASE WHEN u.username='manager' THEN 'manager' WHEN u.username='staff' THEN 'staff' WHEN u.username='admin' THEN 'admin' WHEN u.username='support' THEN 'support' END,
       (SELECT TOP 1 branch_id FROM dbo.Branch ORDER BY branch_id)
FROM dbo.Users u
WHERE u.username IN ('manager','staff','admin','support')
  AND NOT EXISTS (SELECT 1 FROM dbo.Store_Personnel sp WHERE sp.user_id = u.user_id);
GO

/* -------------------------
   13) ORDERS (>=5)
   ------------------------- */
-- Create a few orders for the customers inserted above
INSERT INTO dbo.Orders (order_time, note, customer_id, delivered_to_address_id, voucher_id, status)
SELECT DATEADD(DAY, -ROW_NUMBER() OVER (ORDER BY (SELECT NULL)), GETDATE()), 
       CASE WHEN ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) = 1 THEN 'Leave at reception' WHEN ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) = 2 THEN 'No sugar' ELSE 'Pickup' END,
       c.customer_id,
       (SELECT TOP 1 address_id FROM dbo.Address ORDER BY address_id),
       (SELECT TOP 1 voucher_id FROM dbo.Voucher),
       CASE WHEN ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) <= 3 THEN 'completed' ELSE 'placed' END
FROM dbo.Customer c
WHERE NOT EXISTS (SELECT 1 FROM dbo.Orders o WHERE o.customer_id = c.customer_id);
GO

/* -------------------------
   14) ORDER_DETAIL (>=7) - only insert when Offer exists
   ------------------------- */
INSERT INTO dbo.Order_Detail (order_id, product_id, branch_id, quantity, unit_price)
SELECT o.order_id, p.product_id, b.branch_id, 1, p.base_price
FROM dbo.Orders o
CROSS JOIN dbo.Product p
CROSS JOIN (SELECT TOP 1 branch_id FROM dbo.Branch ORDER BY branch_id) b
WHERE NOT EXISTS (
  SELECT 1 FROM dbo.Order_Detail od WHERE od.order_id = o.order_id AND od.product_id = p.product_id AND od.branch_id = b.branch_id
)
AND EXISTS (
  SELECT 1 FROM dbo.Offer ofr WHERE ofr.product_id = p.product_id AND ofr.branch_id = b.branch_id
);
GO

/* -------------------------
   15) PAYMENT (>=5)
   ------------------------- */
INSERT INTO dbo.Payment (order_id, method, status, charge_date, amount)
SELECT o.order_id,
       CASE WHEN o.status='completed' THEN 'card' ELSE 'cash' END,
       CASE WHEN o.status='completed' THEN 'success' ELSE 'pending' END,
       DATEADD(MINUTE,5,o.order_time),
       ISNULL(o.total_base_price, 50.00)
FROM dbo.Orders o
WHERE NOT EXISTS (SELECT 1 FROM dbo.Payment p WHERE p.order_id = o.order_id);
GO

/* -------------------------
   16) DELIVERY_RECORD (>=5) - for payments with success
   ------------------------- */
INSERT INTO dbo.Delivery_record (order_id, start_time, delivered_time, status, note, deliver_shipper_id)
SELECT 
    o.order_id,
    DATEADD(MINUTE, 10, o.order_time),
    NULL,
    'pending',
    'Awaiting shipping',
    (SELECT TOP 1 shipper_id FROM dbo.Shipper ORDER BY NEWID())
FROM dbo.Orders o
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.Delivery_record d WHERE d.order_id = o.order_id
);
GO


/* -------------------------
   17) REVIEW (>=5) - only for products actually bought in completed orders
   ------------------------- */
INSERT INTO dbo.Review (customer_id, product_id, content, rating)
SELECT DISTINCT o.customer_id, od.product_id, 'Good product', 5
FROM dbo.Orders o
JOIN dbo.Order_Detail od ON o.order_id = od.order_id
WHERE o.status = 'completed'
  AND NOT EXISTS (SELECT 1 FROM dbo.Review r WHERE r.customer_id = o.customer_id AND r.product_id = od.product_id);
GO

/* -------------------------
   18) ASSIGN_TO (shipper -> region) (>=5)
   ------------------------- */
INSERT INTO dbo.Assign_to (shipper_id, region_id)
SELECT s.shipper_id, r.region_id
FROM dbo.Shipper s
CROSS JOIN (SELECT TOP (5) region_id FROM dbo.Region ORDER BY region_id) r
WHERE NOT EXISTS (SELECT 1 FROM dbo.Assign_to a WHERE a.shipper_id = s.shipper_id AND a.region_id = r.region_id);
GO

/* -------------------------
   19) HANDLE (>=5)
   ------------------------- */
INSERT INTO dbo.Handle (order_id, personnel_id, handled_at)
SELECT TOP (5) o.order_id, sp.personnel_id, DATEADD(MINUTE,1,o.order_time)
FROM dbo.Orders o
CROSS JOIN dbo.Store_Personnel sp
WHERE NOT EXISTS (SELECT 1 FROM dbo.Handle h WHERE h.order_id = o.order_id AND h.personnel_id = sp.personnel_id)
ORDER BY o.order_id;
GO

/* -------------------------
   20) USEVOUCHER (guarded)
   ------------------------- */
INSERT INTO dbo.UseVoucher (order_id, voucher_id, applied_amount)
SELECT o.order_id,
       v.voucher_id,
       ROUND(ISNULL(o.total_base_price,0) * v.discount_rate / 100.0, 2)
FROM dbo.Orders o
CROSS APPLY (
    SELECT TOP 1 voucher_id, discount_rate
    FROM dbo.Voucher
    WHERE name IN ('NEWUSER10','WEEKEND5','FESTIVE15')
    ORDER BY discount_rate DESC
) v
WHERE NOT EXISTS (SELECT 1 FROM dbo.UseVoucher uv WHERE uv.order_id = o.order_id);


-- Final: recompute Orders.total_base_price from Order_Detail sums (safe)
UPDATE o
SET total_base_price = ISNULL(od.tot, 0.00)
FROM dbo.Orders o
LEFT JOIN (
    SELECT order_id, SUM(quantity * unit_price) AS tot
    FROM dbo.Order_Detail
    GROUP BY order_id
) od ON o.order_id = od.order_id;
GO

-- Quick sanity counts
SELECT 'Users' AS tbl, COUNT(*) AS cnt FROM dbo.Users
UNION ALL SELECT 'Region', COUNT(*) FROM dbo.Region
UNION ALL SELECT 'Address', COUNT(*) FROM dbo.Address
UNION ALL SELECT 'Branch', COUNT(*) FROM dbo.Branch
UNION ALL SELECT 'Category', COUNT(*) FROM dbo.Category
UNION ALL SELECT 'Product', COUNT(*) FROM dbo.Product
UNION ALL SELECT 'Offer', COUNT(*) FROM dbo.Offer
UNION ALL SELECT 'Voucher', COUNT(*) FROM dbo.Voucher
UNION ALL SELECT 'ApplyVoucher', COUNT(*) FROM dbo.ApplyVoucher
UNION ALL SELECT 'Customer', COUNT(*) FROM dbo.Customer
UNION ALL SELECT 'Shipper', COUNT(*) FROM dbo.Shipper
UNION ALL SELECT 'Store_Personnel', COUNT(*) FROM dbo.Store_Personnel
UNION ALL SELECT 'Orders', COUNT(*) FROM dbo.Orders
UNION ALL SELECT 'Order_Detail', COUNT(*) FROM dbo.Order_Detail
UNION ALL SELECT 'Payment', COUNT(*) FROM dbo.Payment
UNION ALL SELECT 'Delivery_record', COUNT(*) FROM dbo.Delivery_record
UNION ALL SELECT 'Review', COUNT(*) FROM dbo.Review
UNION ALL SELECT 'Assign_to', COUNT(*) FROM dbo.Assign_to
UNION ALL SELECT 'Handle', COUNT(*) FROM dbo.Handle
UNION ALL SELECT 'UseVoucher', COUNT(*) FROM dbo.UseVoucher;
GO
