-- Yumio - Squad 5 - 02_data_seed.sql: about 90 days of data.
-- All people, phones and barcodes are fictional;
-- every demo account signs in with the password: yumio123
USE yumio;
SET SQL_SAFE_UPDATES = 0;  -- Workbench turns this on; the bulk updates below need it off
SET @h = '$2y$12$hU8.ceYNAt.40rCv90FIpOgIgsvLaM8upKrNFc9b3U9SNEITWPGIW';

INSERT INTO stores (store_id, store_name, district, address_line, is_active) VALUES
(1,'Yumio Besiktas','Beşiktaş','Barbaros Bulvarı 10',TRUE),
(2,'Yumio Kadikoy','Kadıköy','Moda Caddesi 25',TRUE),
(3,'Yumio Sisli','Şişli','Halaskargazi Caddesi 40',TRUE),
(4,'Yumio Uskudar','Üsküdar','Hakimiyeti Milliye Caddesi 5',FALSE),
(5,'Yumio Atasehir','Ataşehir','Ataturk Caddesi 12',TRUE),
(6,'Yumio Bakirkoy','Bakırköy','Istanbul Caddesi 30',TRUE);

INSERT INTO users (user_id, full_name, email, phone, password_hash, role, store_id) VALUES
(1,'Admin Demo','admin@example.com','+900000000001',@h,'ADMIN',NULL),
(2,'Chef Elif','elif@example.com','+900000000002',@h,'CREATOR',NULL),
(3,'Chef Mert','mert@example.com','+900000000003',@h,'CREATOR',NULL),
(4,'Picker Besiktas','picker1@example.com','+900000000004',@h,'PICKER',1),
(5,'Courier Besiktas','courier1@example.com','+900000000005',@h,'COURIER',1),
(6,'Picker Kadikoy','picker2@example.com','+900000000006',@h,'PICKER',2),
(7,'Courier Kadikoy','courier2@example.com','+900000000007',@h,'COURIER',2),
(8,'Picker Sisli','picker3@example.com','+900000000008',@h,'PICKER',3),
(9,'Courier Sisli','courier3@example.com','+900000000009',@h,'COURIER',3),
(10,'Ayşe Demo','ayse@example.com','+900000000010',@h,'CUSTOMER',NULL),
(11,'Burak Demo','burak@example.com','+900000000011',@h,'CUSTOMER',NULL),
(12,'Ceren Demo','ceren@example.com','+900000000012',@h,'CUSTOMER',NULL),
(13,'Deniz Demo','deniz@example.com','+900000000013',@h,'CUSTOMER',NULL),
(14,'Picker Atasehir','picker5@example.com','+900000000014',@h,'PICKER',5),
(15,'Courier Atasehir','courier5@example.com','+900000000015',@h,'COURIER',5),
(16,'Picker Bakirkoy','picker6@example.com','+900000000016',@h,'PICKER',6),
(17,'Courier Bakirkoy','courier6@example.com','+900000000017',@h,'COURIER',6),
(18,'Chef Nil','nil@example.com','+900000000018',@h,'CREATOR',NULL),
(19,'Chef Bora','bora@example.com','+900000000019',@h,'CREATOR',NULL),
(20,'Zeynep Yilmaz','zeynep.yilmaz20@example.com','+900000000020',@h,'CUSTOMER',NULL),
(21,'Emre Dogan','emre.dogan21@example.com','+900000000021',@h,'CUSTOMER',NULL),
(22,'Elif Aksoy','elif.aksoy22@example.com','+900000000022',@h,'CUSTOMER',NULL),
(23,'Can Kaya','can.kaya23@example.com','+900000000023',@h,'CUSTOMER',NULL),
(24,'Merve Koc','merve.koc24@example.com','+900000000024',@h,'CUSTOMER',NULL),
(25,'Kaan Tekin','kaan.tekin25@example.com','+900000000025',@h,'CUSTOMER',NULL),
(26,'Selin Demir','selin.demir26@example.com','+900000000026',@h,'CUSTOMER',NULL),
(27,'Ozan Kurt','ozan.kurt27@example.com','+900000000027',@h,'CUSTOMER',NULL),
(28,'Ece Bulut','ece.bulut28@example.com','+900000000028',@h,'CUSTOMER',NULL),
(29,'Arda Celik','arda.celik29@example.com','+900000000029',@h,'CUSTOMER',NULL),
(30,'Defne Ozkan','defne.ozkan30@example.com','+900000000030',@h,'CUSTOMER',NULL),
(31,'Baris Keskin','baris.keskin31@example.com','+900000000031',@h,'CUSTOMER',NULL),
(32,'Irem Sahin','irem.sahin32@example.com','+900000000032',@h,'CUSTOMER',NULL),
(33,'Onur Simsek','onur.simsek33@example.com','+900000000033',@h,'CUSTOMER',NULL),
(34,'Melis Acar','melis.acar34@example.com','+900000000034',@h,'CUSTOMER',NULL),
(35,'Tolga Aydin','tolga.aydin35@example.com','+900000000035',@h,'CUSTOMER',NULL),
(36,'Nehir Polat','nehir.polat36@example.com','+900000000036',@h,'CUSTOMER',NULL),
(37,'Umut Duman','umut.duman37@example.com','+900000000037',@h,'CUSTOMER',NULL),
(38,'Pelin Arslan','pelin.arslan38@example.com','+900000000038',@h,'CUSTOMER',NULL),
(39,'Yigit Erdem','yigit.erdem39@example.com','+900000000039',@h,'CUSTOMER',NULL),
(40,'Asli Yilmaz','asli.yilmaz40@example.com','+900000000040',@h,'CUSTOMER',NULL),
(41,'Koray Dogan','koray.dogan41@example.com','+900000000041',@h,'CUSTOMER',NULL),
(42,'Derya Aksoy','derya.aksoy42@example.com','+900000000042',@h,'CUSTOMER',NULL),
(43,'Serkan Kaya','serkan.kaya43@example.com','+900000000043',@h,'CUSTOMER',NULL),
(44,'Naz Koc','naz.koc44@example.com','+900000000044',@h,'CUSTOMER',NULL),
(45,'Zeynep Acar','zeynep.acar45@example.com','+900000000045',@h,'CUSTOMER',NULL),
(46,'Emre Aydin','emre.aydin46@example.com','+900000000046',@h,'CUSTOMER',NULL),
(47,'Elif Polat','elif.polat47@example.com','+900000000047',@h,'CUSTOMER',NULL),
(48,'Can Duman','can.duman48@example.com','+900000000048',@h,'CUSTOMER',NULL),
(49,'Merve Arslan','merve.arslan49@example.com','+900000000049',@h,'CUSTOMER',NULL),
(50,'Kaan Erdem','kaan.erdem50@example.com','+900000000050',@h,'CUSTOMER',NULL),
(51,'Selin Yilmaz','selin.yilmaz51@example.com','+900000000051',@h,'CUSTOMER',NULL),
(52,'Ozan Dogan','ozan.dogan52@example.com','+900000000052',@h,'CUSTOMER',NULL),
(53,'Ece Aksoy','ece.aksoy53@example.com','+900000000053',@h,'CUSTOMER',NULL),
(54,'Arda Kaya','arda.kaya54@example.com','+900000000054',@h,'CUSTOMER',NULL),
(55,'Defne Koc','defne.koc55@example.com','+900000000055',@h,'CUSTOMER',NULL),
(56,'Baris Tekin','baris.tekin56@example.com','+900000000056',@h,'CUSTOMER',NULL),
(57,'Irem Demir','irem.demir57@example.com','+900000000057',@h,'CUSTOMER',NULL),
(58,'Onur Kurt','onur.kurt58@example.com','+900000000058',@h,'CUSTOMER',NULL),
(59,'Melis Bulut','melis.bulut59@example.com','+900000000059',@h,'CUSTOMER',NULL),
(60,'Tolga Celik','tolga.celik60@example.com','+900000000060',@h,'CUSTOMER',NULL),
(61,'Nehir Ozkan','nehir.ozkan61@example.com','+900000000061',@h,'CUSTOMER',NULL),
(62,'Umut Keskin','umut.keskin62@example.com','+900000000062',@h,'CUSTOMER',NULL),
(63,'Pelin Sahin','pelin.sahin63@example.com','+900000000063',@h,'CUSTOMER',NULL),
(64,'Yigit Simsek','yigit.simsek64@example.com','+900000000064',@h,'CUSTOMER',NULL),
(65,'Asli Acar','asli.acar65@example.com','+900000000065',@h,'CUSTOMER',NULL),
(66,'Koray Aydin','koray.aydin66@example.com','+900000000066',@h,'CUSTOMER',NULL),
(67,'Derya Polat','derya.polat67@example.com','+900000000067',@h,'CUSTOMER',NULL),
(68,'Serkan Duman','serkan.duman68@example.com','+900000000068',@h,'CUSTOMER',NULL),
(69,'Naz Arslan','naz.arslan69@example.com','+900000000069',@h,'CUSTOMER',NULL);

INSERT INTO addresses (address_id, user_id, label, district, address_line, latitude, longitude) VALUES
(1,10,'Home','Beşiktaş','Demo Sokak 1',41.043000,29.009000),
(2,11,'Home','Kadıköy','Demo Sokak 2',40.990000,29.028000),
(3,12,'Home','Kadıköy','Demo Sokak 3',40.987000,29.030000),
(4,13,'Home','Şişli','Demo Sokak 4',41.060000,28.987000),
(5,10,'Work','Kadıköy','Demo Sokak 5',40.991000,29.025000),
(6,13,'Summer','Üsküdar','Demo Sokak 6',41.023000,29.015000),
(7,20,'Home','Beşiktaş','Demo Sokak 7',41.037000,29.005000),
(8,21,'Home','Şişli','Demo Sokak 8',41.056000,28.985000),
(9,22,'Home','Beşiktaş','Demo Sokak 9',41.041000,29.009000),
(10,23,'Home','Ataşehir','Demo Sokak 10',40.984000,29.109000),
(11,24,'Home','Kadıköy','Demo Sokak 11',40.992000,29.032000),
(12,25,'Home','Bakırköy','Demo Sokak 12',40.983000,28.869000),
(13,26,'Home','Şişli','Demo Sokak 13',41.066000,28.985000),
(14,27,'Home','Kadıköy','Demo Sokak 14',40.984000,29.028000),
(15,28,'Home','Ataşehir','Demo Sokak 15',40.980000,29.109000),
(16,29,'Home','Kadıköy','Demo Sokak 16',40.988000,29.032000),
(17,30,'Home','Kadıköy','Demo Sokak 17',40.990000,29.024000),
(18,31,'Home','Ataşehir','Demo Sokak 18',40.986000,29.105000),
(19,32,'Home','Kadıköy','Demo Sokak 19',40.994000,29.028000),
(20,33,'Home','Beşiktaş','Demo Sokak 20',41.049000,29.011000),
(21,34,'Home','Şişli','Demo Sokak 21',41.054000,28.991000),
(22,35,'Home','Beşiktaş','Demo Sokak 22',41.039000,29.005000),
(23,36,'Home','Ataşehir','Demo Sokak 23',40.982000,29.105000),
(24,37,'Home','Kadıköy','Demo Sokak 24',40.990000,29.028000),
(25,38,'Home','Bakırköy','Demo Sokak 25',40.981000,28.875000),
(26,39,'Home','Şişli','Demo Sokak 26',41.064000,28.991000),
(27,40,'Home','Kadıköy','Demo Sokak 27',40.996000,29.024000),
(28,41,'Home','Bakırköy','Demo Sokak 28',40.973000,28.871000),
(29,42,'Home','Şişli','Demo Sokak 29',41.056000,28.987000),
(30,43,'Home','Kadıköy','Demo Sokak 30',40.988000,29.030000),
(31,44,'Home','Ataşehir','Demo Sokak 31',40.984000,29.111000),
(32,45,'Home','Kadıköy','Demo Sokak 32',40.992000,29.024000),
(33,46,'Home','Beşiktaş','Demo Sokak 33',41.047000,29.007000),
(34,47,'Home','Şişli','Demo Sokak 34',41.066000,28.987000),
(35,48,'Home','Beşiktaş','Demo Sokak 35',41.037000,29.011000),
(36,49,'Home','Ataşehir','Demo Sokak 36',40.980000,29.111000),
(37,50,'Home','Şişli','Demo Sokak 37',41.058000,28.983000),
(38,51,'Home','Beşiktaş','Demo Sokak 38',41.043000,29.007000),
(39,52,'Home','Ataşehir','Demo Sokak 39',40.986000,29.107000),
(40,53,'Home','Kadıköy','Demo Sokak 40',40.994000,29.030000),
(41,54,'Home','Bakırköy','Demo Sokak 41',40.985000,28.877000),
(42,55,'Home','Şişli','Demo Sokak 42',41.054000,28.983000),
(43,56,'Home','Kadıköy','Demo Sokak 43',40.986000,29.026000),
(44,57,'Home','Ataşehir','Demo Sokak 44',40.982000,29.107000),
(45,58,'Home','Kadıköy','Demo Sokak 45',40.990000,29.030000),
(46,59,'Home','Beşiktaş','Demo Sokak 46',41.045000,29.013000),
(47,60,'Home','Ataşehir','Demo Sokak 47',40.988000,29.103000),
(48,61,'Home','Kadıköy','Demo Sokak 48',40.996000,29.026000),
(49,62,'Home','Beşiktaş','Demo Sokak 49',41.037000,29.009000),
(50,63,'Home','Şişli','Demo Sokak 50',41.056000,28.989000),
(51,64,'Home','Beşiktaş','Demo Sokak 51',41.041000,29.013000),
(52,65,'Home','Ataşehir','Demo Sokak 52',40.984000,29.103000),
(53,66,'Home','Kadıköy','Demo Sokak 53',40.992000,29.026000),
(54,67,'Home','Bakırköy','Demo Sokak 54',40.983000,28.873000),
(55,68,'Home','Şişli','Demo Sokak 55',41.066000,28.989000),
(56,69,'Home','Kadıköy','Demo Sokak 56',40.984000,29.032000);

INSERT INTO products (product_id, barcode, product_name, category, pack_size, pack_unit, price) VALUES
(1,'8690000000011','Mushrooms 250 g','PRODUCE',250,'g',54.90),
(2,'8690000000028','Fresh Cream 200 ml','DAIRY',200,'ml',45.00),
(3,'8690000000035','Cooking Cream 200 ml','DAIRY',200,'ml',39.90),
(4,'8690000000042','Penne Pasta 500 g','DRY_GOODS',500,'g',32.50),
(5,'8690000000059','Parmesan 100 g','DAIRY',100,'g',119.90),
(6,'8690000000066','Garlic 100 g','PRODUCE',100,'g',24.90),
(7,'8690000000073','Olive Oil 500 ml','DRY_GOODS',500,'ml',219.00),
(8,'8690000000080','Chicken Breast 500 g','MEAT',500,'g',159.90),
(9,'8690000000097','Yoghurt 500 g','DAIRY',500,'g',49.90),
(10,'8690000000103','Curry Powder 50 g','SPICES',50,'g',29.90),
(11,'8690000000110','Rice 1000 g','DRY_GOODS',1000,'g',84.90),
(12,'8690000000127','Red Lentils 1000 g','DRY_GOODS',1000,'g',69.90),
(13,'8690000000134','Onions 1000 g','PRODUCE',1000,'g',27.90),
(14,'8690000000141','Butter 250 g','DAIRY',250,'g',129.90),
(15,'8690000000158','Eggs 10 pcs','DAIRY',10,'pcs',74.90),
(16,'8690000000165','Tomatoes 500 g','PRODUCE',500,'g',34.90),
(17,'8690000000172','Green Peppers 250 g','PRODUCE',250,'g',29.90),
(18,'8690000000189','Sparkling Water 1000 ml','BEVERAGE',1000,'ml',19.90),
(19,'8690000001019','Ground Beef 500 g','MEAT',500,'g',289.90),
(20,'8690000001020','Potatoes 1000 g','PRODUCE',1000,'g',29.90),
(21,'8690000001021','Carrots 500 g','PRODUCE',500,'g',19.90),
(22,'8690000001022','Lemons 500 g','PRODUCE',500,'g',34.90),
(23,'8690000001023','Cucumbers 500 g','PRODUCE',500,'g',27.90),
(24,'8690000001024','Parsley 50 g','PRODUCE',50,'g',12.90),
(25,'8690000001025','Feta Cheese 500 g','DAIRY',500,'g',169.90),
(26,'8690000001026','Milk 1000 ml','DAIRY',1000,'ml',39.90),
(27,'8690000001027','Flour 1000 g','DRY_GOODS',1000,'g',34.90),
(28,'8690000001028','Bulgur 1000 g','DRY_GOODS',1000,'g',44.90),
(29,'8690000001029','Chickpeas 1000 g','DRY_GOODS',1000,'g',79.90),
(30,'8690000001030','Tomato Paste 350 g','DRY_GOODS',350,'g',54.90),
(31,'8690000001031','Spaghetti 500 g','DRY_GOODS',500,'g',29.90),
(32,'8690000001032','Cumin 50 g','SPICES',50,'g',27.90),
(33,'8690000001033','Black Pepper 50 g','SPICES',50,'g',39.90),
(34,'8690000001034','Salmon Fillet 300 g','MEAT',300,'g',329.90),
(35,'8690000001035','Orange Juice 1000 ml','BEVERAGE',1000,'ml',64.90),
(36,'8690000001036','Ayran 1000 ml','BEVERAGE',1000,'ml',44.90),
(37,'8690000001037','Frozen Peas 450 g','FROZEN',450,'g',49.90),
(38,'8690000001038','Vanilla Ice Cream 500 ml','FROZEN',500,'ml',119.90),
(39,'8690000001039','Dark Chocolate 80 g','OTHER',80,'g',59.90),
(40,'8690000001040','Margarine 250 g','DAIRY',250,'g',49.90);

INSERT INTO inventory (store_id, product_id, stock_qty)
SELECT s.store_id, p.product_id, 5000 FROM stores s CROSS JOIN products p WHERE s.is_active;

INSERT INTO recipes (recipe_id, creator_id, title, description, video_url, duration_sec, servings, prep_minutes) VALUES
(1,2,'Creamy Mushroom Pasta','One-pan pasta.','https://cdn.example.com/reels/1.mp4',40,2,20),
(2,2,'Chicken Curry with Rice','Mild weeknight curry.','https://cdn.example.com/reels/2.mp4',60,4,35),
(3,3,'Red Lentil Soup','Classic soup.','https://cdn.example.com/reels/3.mp4',45,4,30),
(4,3,'Menemen','Turkish breakfast eggs.','https://cdn.example.com/reels/4.mp4',35,2,15),
(5,3,'Garlic Butter Toast','Still being written.','https://cdn.example.com/reels/5.mp4',20,2,10),
(6,18,'Spaghetti Bolognese','Slow-cooked meat sauce.','https://cdn.example.com/reels/6.mp4',55,4,45),
(7,18,'Lemon Salmon','Ready in one pan.','https://cdn.example.com/reels/7.mp4',38,2,20),
(8,18,'Chickpea Stew','Budget-friendly and filling.','https://cdn.example.com/reels/8.mp4',50,4,40),
(9,19,'Beef Meatballs with Bulgur','Family dinner.','https://cdn.example.com/reels/9.mp4',62,4,40),
(10,19,'Shepherd Salad','No cooking needed.','https://cdn.example.com/reels/10.mp4',25,2,10),
(11,2,'Chocolate Pancakes','Sunday breakfast.','https://cdn.example.com/reels/11.mp4',42,4,25),
(12,18,'Creamy Potato Soup','Comfort food.','https://cdn.example.com/reels/12.mp4',48,4,35),
(13,3,'Feta Omelette','Five minutes, one pan.','https://cdn.example.com/reels/13.mp4',22,1,8),
(14,19,'Roast Chicken and Vegetables','Tray bake.','https://cdn.example.com/reels/14.mp4',58,4,70);

INSERT INTO recipe_ingredients (recipe_id, product_id, amount, display_text, substitute_product_id, sort_order) VALUES
(1,4,200,'200 g penne',NULL,1),(1,1,200,'200 g mushrooms',NULL,2),(1,2,200,'200 ml fresh cream',3,3),
(1,5,40,'40 g parmesan',NULL,4),(1,6,10,'2 cloves garlic',NULL,5),
(2,8,600,'600 g chicken breast',NULL,1),(2,9,200,'200 g yoghurt',NULL,2),(2,10,15,'1 tbsp curry powder',NULL,3),
(2,11,300,'300 g rice',NULL,4),(2,13,150,'1 onion',NULL,5),
(3,12,250,'250 g red lentils',NULL,1),(3,13,150,'1 onion',NULL,2),(3,14,30,'30 g butter',NULL,3),
(4,15,4,'4 eggs',NULL,1),(4,16,400,'400 g tomatoes',NULL,2),(4,17,150,'150 g green peppers',NULL,3),
(4,14,20,'20 g butter',NULL,4),
(5,6,20,'4 cloves garlic',NULL,1),(5,14,50,'50 g butter',NULL,2),
(6,31,400,'400 g spaghetti',4,1),
(6,19,400,'400 g ground beef',NULL,2),
(6,30,70,'2 tbsp tomato paste',NULL,3),
(6,13,150,'1 onion',NULL,4),
(6,6,10,'2 cloves garlic',NULL,5),
(7,34,300,'2 salmon fillets',NULL,1),
(7,22,100,'1 lemon',NULL,2),
(7,14,30,'30 g butter',40,3),
(7,24,10,'A handful of parsley',NULL,4),
(8,29,400,'400 g chickpeas',NULL,1),
(8,13,150,'1 onion',NULL,2),
(8,30,50,'1 tbsp tomato paste',NULL,3),
(8,32,5,'1 tsp cumin',NULL,4),
(9,19,500,'500 g ground beef',NULL,1),
(9,28,300,'300 g bulgur',11,2),
(9,13,150,'1 onion',NULL,3),
(9,24,20,'Half a bunch of parsley',NULL,4),
(9,32,5,'1 tsp cumin',NULL,5),
(10,16,400,'4 tomatoes',NULL,1),
(10,23,300,'3 cucumbers',NULL,2),
(10,17,100,'1 green pepper',NULL,3),
(10,22,50,'Half a lemon',NULL,4),
(10,7,30,'2 tbsp olive oil',NULL,5),
(11,27,250,'250 g flour',NULL,1),
(11,26,400,'400 ml milk',NULL,2),
(11,15,2,'2 eggs',NULL,3),
(11,39,80,'80 g dark chocolate',NULL,4),
(12,20,800,'800 g potatoes',NULL,1),
(12,2,200,'200 ml fresh cream',3,2),
(12,13,150,'1 onion',NULL,3),
(12,21,100,'1 carrot',NULL,4),
(13,15,3,'3 eggs',NULL,1),
(13,25,60,'60 g feta cheese',NULL,2),
(13,14,10,'10 g butter',40,3),
(13,24,5,'Some parsley',NULL,4),
(14,8,1000,'1 kg chicken',NULL,1),
(14,20,600,'600 g potatoes',NULL,2),
(14,21,300,'300 g carrots',NULL,3),
(14,7,40,'3 tbsp olive oil',NULL,4);

-- Moderation: recipe 5 stays a draft (2 ingredients), recipe 14 waits for review.
SET @app_user_id = NULL;
UPDATE recipes SET status = 'PENDING_REVIEW' WHERE recipe_id <> 5;
SET @app_user_id = 1;
UPDATE recipes SET status = 'APPROVED' WHERE recipe_id NOT IN (5,14);
UPDATE users   SET created_at = NOW() - INTERVAL 100 DAY + INTERVAL user_id HOUR WHERE user_id > 0;
UPDATE recipes SET created_at = NOW() - INTERVAL IF(recipe_id <= 5, 92, 96) DAY + INTERVAL recipe_id HOUR WHERE recipe_id > 0;
UPDATE recipes SET created_at = NOW() - INTERVAL 1 DAY WHERE recipe_id = 14;
UPDATE audit_log l JOIN recipes r ON r.recipe_id = l.entity_id AND l.entity = 'recipes'
SET l.created_at = r.created_at + INTERVAL IF(l.new_value = 'APPROVED', 5, 1) HOUR;

-- ---------------------------------------------------------------------------------------------
-- Orders are created by the real checkout, payment and delivery procedures, so every row obeys
-- every business rule. The helper then moves them back in time.
-- h() is a repeatable "random" number from 0 to k-1: the data set is the same on every computer.
-- ---------------------------------------------------------------------------------------------
DELIMITER $$
CREATE FUNCTION h(n INT, salt VARCHAR(10), k INT) RETURNS INT DETERMINISTIC NO SQL
  RETURN MOD(CRC32(CONCAT(salt, ':', n, ':', salt)), k)$$

CREATE PROCEDURE seed_cart_recipe(IN p_user INT, IN p_recipe INT, IN p_servings INT)
  INSERT INTO cart_items (user_id, product_id, quantity, source_recipe_id)
  SELECT n.u, n.p, n.q, n.r
  FROM (SELECT p_user AS u, ri.product_id AS p, p_recipe AS r,
               LEAST(10, GREATEST(1, CEIL(ri.amount * p_servings / r.servings / p.pack_size))) AS q
        FROM recipe_ingredients ri JOIN recipes r ON r.recipe_id = ri.recipe_id
        JOIN products p ON p.product_id = ri.product_id WHERE ri.recipe_id = p_recipe) AS n
  ON DUPLICATE KEY UPDATE quantity = LEAST(10, cart_items.quantity + n.q)$$

CREATE PROCEDURE seed_order(IN p_user INT, IN p_address INT, IN p_placed DATETIME, IN p_minutes INT, IN p_final VARCHAR(20))
BEGIN
  DECLARE v_total DECIMAL(10,2);
  DECLARE v_store, v_picker, v_courier INT;
  CALL sp_checkout(p_user, p_address, UUID(), @o);
  SELECT store_id INTO v_store FROM orders WHERE order_id = @o;
  SELECT MAX(IF(role = 'PICKER', user_id, NULL)), MAX(IF(role = 'COURIER', user_id, NULL))
    INTO v_picker, v_courier FROM users WHERE store_id = v_store;
  IF p_final <> 'EXPIRED' THEN
    SELECT total INTO v_total FROM v_order_totals WHERE order_id = @o;
    CALL sp_capture_payment(@o, v_total, IF(h(@o, 'm', 100) < 75, 'CARD', 'WALLET'), CONCAT('demo-', @o),
                            IF(h(@o, 'm', 100) < 75, LPAD(h(@o, 'l4', 10000), 4, '0'), NULL));
  END IF;
  UPDATE orders SET placed_at = p_placed, payment_deadline = p_placed + INTERVAL 10 MINUTE WHERE order_id = @o;
  UPDATE payments SET created_at = p_placed + INTERVAL 1 MINUTE WHERE order_id = @o;
  IF p_final IN ('PICKING','DELIVERED') THEN CALL sp_advance_order(v_picker, @o, 'PICKING'); END IF;
  IF p_final = 'DELIVERED' THEN
    CALL sp_advance_order(v_courier, @o, 'OUT_FOR_DELIVERY');
    CALL sp_advance_order(v_courier, @o, 'DELIVERED');
    UPDATE orders SET delivered_at = p_placed + INTERVAL p_minutes MINUTE WHERE order_id = @o;
  ELSEIF p_final = 'CANCELLED' THEN
    CALL sp_cancel_order(p_user, @o);
  ELSEIF p_final = 'EXPIRED' THEN
    CALL sp_expire_orders();
  END IF;
END$$

CREATE PROCEDURE seed_demo(IN p_user INT, IN p_address INT, IN p_recipe INT, IN p_servings INT, IN p_days INT, IN p_minute INT, IN p_final VARCHAR(20))
BEGIN
  CALL seed_cart_recipe(p_user, p_recipe, p_servings);
  CALL seed_order(p_user, p_address, TIMESTAMP(CURDATE() - INTERVAL p_days DAY, MAKETIME(22, p_minute, 0)), 17, p_final);
END$$

CREATE PROCEDURE seed_history()
BEGIN
  DECLARE d INT DEFAULT 89;
  DECLARE i, cnt, n, v_user, v_addr, v_store, v_extra, v_pick INT DEFAULT 0;
  DECLARE v_sub DECIMAL(12,2);
  WHILE d >= 1 DO
    -- growing demand, busier weekends
    SET cnt = 2 + FLOOR((89 - d) / 25) + IF(WEEKDAY(CURDATE() - INTERVAL d DAY) >= 5, 2, 0) + h(d, 'cnt', 3), i = 0;
    WHILE i < cnt DO
      SET n = n + 1;
      -- a few loyal customers order often; customers 66-69 never order
      SET v_user = 20 + FLOOR(46 * POW(h(n, 'user', 100) / 100, 1.7));
      SELECT a.address_id, s.store_id INTO v_addr, v_store
      FROM addresses a JOIN stores s ON s.district = a.district WHERE a.user_id = v_user;

      IF h(n, 'type', 10) < 8 THEN     -- 80 % of the baskets start from a reel
        CALL seed_cart_recipe(v_user, ELT(1 + h(n, 'rec', 20), 1,1,1,1,2,2,2,3,3,4,4,4,6,6,7,8,9,10,11,12), ELT(1 + h(n, 'srv', 5), 2,2,4,4,6));
        IF h(n, 'two', 10) < 2 THEN CALL seed_cart_recipe(v_user, ELT(1 + h(n, 'rec2', 4), 13,10,12,11), 2); END IF;
        SET v_extra = h(n, 'ext', 3);
      ELSE
        SET v_extra = 3 + h(n, 'ext', 4);
      END IF;
      WHILE v_extra > 0 DO
        SET v_pick = 1 + h(n * 10 + v_extra, 'prod', 40);
        INSERT INTO cart_items (user_id, product_id, quantity) VALUES (v_user, v_pick, 1 + h(n + v_extra, 'qty', 2))
        ON DUPLICATE KEY UPDATE quantity = LEAST(10, quantity + 1);
        SET v_extra = v_extra - 1;
      END WHILE;
      SELECT COALESCE(MAX(subtotal), 0) INTO v_sub FROM v_cart_totals WHERE user_id = v_user;
      IF v_sub < 150 THEN              -- BR-02: the customer tops the basket up
        INSERT INTO cart_items (user_id, product_id, quantity) VALUES (v_user, 25, 1) ON DUPLICATE KEY UPDATE quantity = LEAST(10, quantity + 1);
      END IF;

      CALL seed_order(v_user, v_addr,
        TIMESTAMP(CURDATE() - INTERVAL d DAY, MAKETIME(
          ELT(1 + FLOOR((i + h(n, 'slot', 100) / 100) / cnt * 18), 9,10,11,12,12,13,14,15,16,17,18,18,19,19,19,20,20,21), h(n, 'min', 60), h(n, 'sec', 60))),
        ELT(v_store, 15, 17, 21, 20, 19, 24) + h(n, 'del', 11) - 3,
        CASE WHEN h(n, 'end', 100) < 5 THEN 'CANCELLED' WHEN h(n, 'end', 100) < 9 THEN 'EXPIRED' ELSE 'DELIVERED' END);
      SET i = i + 1;
    END WHILE;
    -- the four customers used in the live demo
    CASE d
      WHEN 6 THEN CALL seed_demo(10,1,1,2,6,10,'DELIVERED');
      WHEN 5 THEN CALL seed_demo(11,2,1,4,5,10,'DELIVERED');
      WHEN 4 THEN CALL seed_demo(12,3,2,4,4,10,'DELIVERED');
      WHEN 3 THEN CALL seed_demo(13,4,4,2,3,10,'DELIVERED');
      WHEN 2 THEN CALL seed_demo(10,1,3,4,2,10,'DELIVERED');
      WHEN 1 THEN CALL seed_demo(11,2,2,8,1,10,'DELIVERED'); CALL seed_demo(12,3,4,2,1,15,'CANCELLED');
      ELSE BEGIN END;
    END CASE;
    SET d = d - 1;
  END WHILE;
  -- one open order for the picker console
  CALL seed_cart_recipe(13, 2, 4);
  CALL seed_order(13, 4, NOW() - INTERVAL 5 MINUTE, NULL, 'PICKING');
END$$
DELIMITER ;

CALL seed_history();

-- Ratings: about half of the customers rate a dish they received; some dishes are liked more.
INSERT INTO recipe_ratings (recipe_id, customer_id, score, comment, created_at)
SELECT x.recipe_id, x.customer_id, x.score,
       CASE WHEN h(x.k, 'com', 3) > 0 THEN NULL
            ELSE ELT(x.score, 'Did not work for me.', 'Too much effort.', 'Fine, needed more salt.', 'Tasty and quick.', 'We cook this every week now.') END,
       x.delivered_at + INTERVAL 3 HOUR
FROM (SELECT oi.source_recipe_id AS recipe_id, o.customer_id, MIN(o.delivered_at) AS delivered_at,
             oi.source_recipe_id * 1000 + o.customer_id AS k,
             GREATEST(1, LEAST(5, ELT(oi.source_recipe_id, 5,5,4,5,3,4,5,3,4,3,5,4,4,4) + ELT(1 + h(oi.source_recipe_id * 1000 + o.customer_id, 'sc', 6), 0,0,0,-1,-1,-2)
               + IF(h(o.customer_id, 'kind', 4) = 0, 1, 0))) AS score
      FROM orders o JOIN order_items oi ON oi.order_id = o.order_id AND oi.source_recipe_id IS NOT NULL
      WHERE o.status = 'DELIVERED' AND o.customer_id >= 20
      GROUP BY oi.source_recipe_id, o.customer_id) x
WHERE h(x.k, 'rate', 100) < 50 AND x.delivered_at + INTERVAL 3 HOUR < NOW();
INSERT INTO recipe_ratings (recipe_id, customer_id, score, comment) VALUES
(1,10,5,'Very easy.'),(1,11,4,NULL),(2,12,5,'Great sauce.'),(4,13,4,NULL),(3,10,3,'Needed more salt.');

-- The audit rows were written just now; move them to the time of the event they describe.
UPDATE audit_log l JOIN orders o ON o.order_id = l.entity_id AND l.entity = 'orders'
SET l.created_at = CASE l.new_value
  WHEN 'CONFIRMED' THEN o.placed_at + INTERVAL 1 MINUTE
  WHEN 'PICKING' THEN o.placed_at + INTERVAL 3 MINUTE
  WHEN 'OUT_FOR_DELIVERY' THEN o.placed_at + INTERVAL 8 MINUTE
  WHEN 'DELIVERED' THEN o.delivered_at
  WHEN 'EXPIRED' THEN o.payment_deadline + INTERVAL 1 MINUTE
  ELSE o.placed_at + INTERVAL 2 MINUTE END;

-- Today's shelves. Fresh cream is sold out in Besiktas (substitute demo), garlic in Sisli (skip demo).
UPDATE inventory SET stock_qty = IF(store_id = 2, 20, 3) + h(store_id * 100 + product_id, 'stock', 50) WHERE store_id > 0;
UPDATE inventory SET stock_qty = 0 WHERE (store_id, product_id) IN ((1,2),(3,6),(5,34),(6,38),(6,24));

-- Price changes: old orders keep the old price (BR-09). Margarine is archived.
SET @app_user_id = 1;
UPDATE products SET price = 48.00  WHERE product_id = 2;
UPDATE products SET price = 129.90 WHERE product_id = 5;
UPDATE products SET price = 174.90 WHERE product_id = 8;
UPDATE products SET price = 309.90 WHERE product_id = 19;
UPDATE products SET is_active = FALSE WHERE product_id = 40;
SET @app_user_id = NULL;

DROP PROCEDURE seed_history; DROP PROCEDURE seed_demo; DROP PROCEDURE seed_order; DROP PROCEDURE seed_cart_recipe; DROP FUNCTION h;
SET SQL_SAFE_UPDATES = 1;

SELECT 'users' AS table_name, COUNT(*) AS row_count FROM users UNION ALL SELECT 'addresses', COUNT(*) FROM addresses
UNION ALL SELECT 'stores', COUNT(*) FROM stores UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'inventory', COUNT(*) FROM inventory UNION ALL SELECT 'recipes', COUNT(*) FROM recipes
UNION ALL SELECT 'recipe_ingredients', COUNT(*) FROM recipe_ingredients UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items UNION ALL SELECT 'payments', COUNT(*) FROM payments
UNION ALL SELECT 'invoices', COUNT(*) FROM invoices UNION ALL SELECT 'recipe_ratings', COUNT(*) FROM recipe_ratings
UNION ALL SELECT 'audit_log', COUNT(*) FROM audit_log;
