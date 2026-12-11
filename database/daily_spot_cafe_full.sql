-- ============================================================================
-- Daily Spot Cafe: complete database (structure + sample data) in one file.
-- Includes the ERD corrections (migrations 003 and 004), so no migrations are
-- needed after running this.
--
-- WARNING: this DROPS the daily_spot_cafe database first. All existing
-- data (orders, users, products) is deleted. Back up before running if needed.
--
-- Run:  mysql -u root -p < database/daily_spot_cafe_full.sql
--   or  MySQL Workbench / phpMyAdmin: open this file and execute it all.
--
-- Sample logins (change these before real use):
--   Admin     username: admin      password: Admin@12345
--             http://localhost/daily-spot-cafe/admin/auth/login.php
--   Customer  username: juan       password: Customer@123
--             http://localhost/daily-spot-cafe/public/auth/login.php
-- ============================================================================

DROP DATABASE IF EXISTS daily_spot_cafe;


CREATE DATABASE IF NOT EXISTS daily_spot_cafe
    CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE daily_spot_cafe;

-- The code checks role_id directly (1 = admin); this table names the values.
-- roles and users reference each other, so checks are off while roles is created.
SET FOREIGN_KEY_CHECKS = 0;
CREATE TABLE IF NOT EXISTS roles (
    role_id     INT PRIMARY KEY,
    role_name   VARCHAR(45) NOT NULL,
    role_desc   VARCHAR(255) NULL,
    created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by  INT NULL,
    updated_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    updated_by  INT NULL,
    CONSTRAINT fk_roles_created_by FOREIGN KEY (created_by) REFERENCES users(user_id) ON DELETE SET NULL,
    CONSTRAINT fk_roles_updated_by FOREIGN KEY (updated_by) REFERENCES users(user_id) ON DELETE SET NULL
);
SET FOREIGN_KEY_CHECKS = 1;
INSERT IGNORE INTO roles (role_id, role_name, role_desc) VALUES
    (1, 'Admin', 'Manages the menu, orders, contacts and messages'),
    (2, 'Customer', 'Orders from the menu and manages their own profile');

CREATE TABLE IF NOT EXISTS users (
    user_id     INT AUTO_INCREMENT PRIMARY KEY,
    username    VARCHAR(100) NOT NULL UNIQUE,
    password    VARCHAR(255) NOT NULL,
    role_id     INT NOT NULL DEFAULT 2,
    created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_users_role FOREIGN KEY (role_id) REFERENCES roles(role_id)
);

-- One row per user; user_id mirrors users.user_id.
CREATE TABLE IF NOT EXISTS user_details (
    user_id       INT NOT NULL PRIMARY KEY,
    first_name    VARCHAR(100) DEFAULT '',
    middle_name   VARCHAR(100) DEFAULT '',
    last_name     VARCHAR(100) DEFAULT '',
    suffix        VARCHAR(20)  DEFAULT '',
    phone_number  VARCHAR(30)  DEFAULT '',
    email         VARCHAR(255) DEFAULT '',
    created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_user_details_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS categories (
    category_id    INT AUTO_INCREMENT PRIMARY KEY,
    category_name  VARCHAR(100) NOT NULL,
    description    TEXT,
    is_active      TINYINT(1) NOT NULL DEFAULT 1,
    has_variants   TINYINT(1) NOT NULL DEFAULT 0, -- Iced/Hot
    has_sizes      TINYINT(1) NOT NULL DEFAULT 0, -- Grande/Venti
    created_at     TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS products (
    product_id         INT AUTO_INCREMENT PRIMARY KEY,
    product_name       VARCHAR(150) NOT NULL,
    price              DECIMAL(10,2) NOT NULL DEFAULT 0,
    short_description  VARCHAR(255) DEFAULT '',
    long_description   TEXT,
    category_id        INT,
    is_published       TINYINT(1) NOT NULL DEFAULT 1,
    is_available       TINYINT(1) NOT NULL DEFAULT 1,
    img_url            VARCHAR(255) DEFAULT '',
    created_at         TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX (category_id),
    CONSTRAINT fk_products_category FOREIGN KEY (category_id) REFERENCES categories(category_id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS product_variants (
    variant_id    INT AUTO_INCREMENT PRIMARY KEY,
    product_id    INT NOT NULL,
    variant_type  VARCHAR(50) NULL,  -- 'Iced', 'Hot', or NULL
    size_label    VARCHAR(50) NULL,  -- 'Grande', 'Venti', or NULL
    price         DECIMAL(10,2) NOT NULL DEFAULT 0,
    is_available  TINYINT(1) NOT NULL DEFAULT 1,
    CONSTRAINT fk_product_variants_product FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE
);

-- payment_status: Pending | Paid | Refunded
-- payment_type:   COD | QRPH  (shown as "Cash on Pickup" and "QR PH")
-- order_status:   Pending | Processing | Ready | Completed | Cancelled
CREATE TABLE IF NOT EXISTS orders (
    order_id          INT AUTO_INCREMENT PRIMARY KEY,
    user_id           INT,
    payment_status    VARCHAR(20) NOT NULL DEFAULT 'Pending',
    payment_type      VARCHAR(20) NOT NULL DEFAULT 'COD',
    reference_number  VARCHAR(50) NULL, -- QR PH payment reference
    total_amount    DECIMAL(10,2) NOT NULL DEFAULT 0,
    order_status    VARCHAR(20) NOT NULL DEFAULT 'Pending',
    notes           TEXT,
    created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX (user_id),
    CONSTRAINT fk_orders_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE SET NULL
);

-- size_label and unit_price are a snapshot of what was charged, so old
-- orders don't change when a price or variant changes later.
CREATE TABLE IF NOT EXISTS order_items (
    order_item_id    INT AUTO_INCREMENT PRIMARY KEY,
    order_id         INT NOT NULL,
    product_id       INT NULL, -- NULL once the product is deleted
    variant_type_id  INT NULL, -- product_variants.variant_id; NULL for products without options
    size_label       VARCHAR(50) NULL,
    quantity         INT NOT NULL DEFAULT 1,
    unit_price       DECIMAL(10,2) NOT NULL DEFAULT 0,
    INDEX idx_order_items_order (order_id),
    INDEX idx_order_items_product (product_id),
    INDEX idx_order_items_variant (variant_type_id),
    CONSTRAINT fk_order_items_order FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
    CONSTRAINT fk_order_items_product FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE SET NULL,
    CONSTRAINT fk_order_items_variant FOREIGN KEY (variant_type_id) REFERENCES product_variants(variant_id) ON DELETE SET NULL
);

-- Also auto-created by src/model/Notification.php
CREATE TABLE IF NOT EXISTS notifications (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    title       VARCHAR(255) NOT NULL,
    message     TEXT NOT NULL,
    type        VARCHAR(50) DEFAULT 'info',
    is_read     TINYINT(1) DEFAULT 0,
    created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Contact form submissions
CREATE TABLE IF NOT EXISTS messages (
    message_id  INT AUTO_INCREMENT PRIMARY KEY,
    user_id     INT NULL,
    name        VARCHAR(150) NOT NULL,
    email       VARCHAR(255) NOT NULL,
    subject     VARCHAR(200) NOT NULL,
    message     TEXT NOT NULL,
    is_read     TINYINT(1) NOT NULL DEFAULT 0,
    created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX (user_id),
    CONSTRAINT fk_messages_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS password_resets (
    reset_id    INT AUTO_INCREMENT PRIMARY KEY,
    user_id     INT NOT NULL,
    token_hash  CHAR(64) NOT NULL UNIQUE,
    expires_at  DATETIME NOT NULL,
    used_at     DATETIME NULL,
    created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_password_resets_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

-- Failed logins per existing user (see src/model/LoginAttempt.php)
CREATE TABLE IF NOT EXISTS login_attempts (
    user_id       INT PRIMARY KEY,
    failed_count  INT NOT NULL DEFAULT 0,
    locked_until  DATETIME NULL,
    updated_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_login_attempts_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

-- ============================================================================
-- Sample menu
-- ============================================================================

-- Categories ---------------------------------------------------------------
INSERT INTO categories (category_name, description, is_active, has_variants, has_sizes) VALUES
    ('Coffee',     'Espresso-based drinks made with locally roasted beans.', 1, 1, 1);
SET @coffee = LAST_INSERT_ID();
INSERT INTO categories (category_name, description, is_active, has_variants, has_sizes) VALUES
    ('Non-Coffee', 'Chocolate, matcha and other caffeine-light favorites.',  1, 1, 1);
SET @noncoffee = LAST_INSERT_ID();
INSERT INTO categories (category_name, description, is_active, has_variants, has_sizes) VALUES
    ('Frappe',     'Blended iced drinks topped with whipped cream.',         1, 0, 1);
SET @frappe = LAST_INSERT_ID();
INSERT INTO categories (category_name, description, is_active, has_variants, has_sizes) VALUES
    ('Pastries',   'Freshly baked every morning.',                           1, 0, 0);
SET @pastries = LAST_INSERT_ID();
INSERT INTO categories (category_name, description, is_active, has_variants, has_sizes) VALUES
    ('All-Day Meals', 'Filipino and Western plates served all day.',         1, 0, 0);
SET @meals = LAST_INSERT_ID();

-- Coffee (Hot/Iced x Grande/Venti) ------------------------------------------
INSERT INTO products (product_name, price, short_description, long_description, category_id) VALUES
    ('Americano', 110, 'Espresso with hot water for a clean, bold cup.',
     'Two shots of our house espresso topped with water. Simple, strong and smooth.', @coffee);
SET @p = LAST_INSERT_ID();
INSERT INTO product_variants (product_id, variant_type, size_label, price) VALUES
    (@p, 'Hot', 'Grande', 110), (@p, 'Hot', 'Venti', 130), (@p, 'Iced', 'Grande', 120), (@p, 'Iced', 'Venti', 140);

INSERT INTO products (product_name, price, short_description, long_description, category_id) VALUES
    ('Cafe Latte', 140, 'Espresso with steamed milk and light foam.',
     'A creamy classic made with double espresso and fresh steamed milk.', @coffee);
SET @p = LAST_INSERT_ID();
INSERT INTO product_variants (product_id, variant_type, size_label, price) VALUES
    (@p, 'Hot', 'Grande', 140), (@p, 'Hot', 'Venti', 160), (@p, 'Iced', 'Grande', 150), (@p, 'Iced', 'Venti', 170);

INSERT INTO products (product_name, price, short_description, long_description, category_id) VALUES
    ('Caramel Macchiato', 160, 'Vanilla, milk and espresso finished with caramel drizzle.',
     'Layered vanilla syrup, steamed milk and espresso, finished with a buttery caramel drizzle.', @coffee);
SET @p = LAST_INSERT_ID();
INSERT INTO product_variants (product_id, variant_type, size_label, price) VALUES
    (@p, 'Hot', 'Grande', 160), (@p, 'Hot', 'Venti', 180), (@p, 'Iced', 'Grande', 170), (@p, 'Iced', 'Venti', 190);

INSERT INTO products (product_name, price, short_description, long_description, category_id) VALUES
    ('Spanish Latte', 155, 'Sweet and creamy latte with condensed milk.',
     'Espresso and milk sweetened with condensed milk. A local favorite.', @coffee);
SET @p = LAST_INSERT_ID();
INSERT INTO product_variants (product_id, variant_type, size_label, price) VALUES
    (@p, 'Hot', 'Grande', 155), (@p, 'Hot', 'Venti', 175), (@p, 'Iced', 'Grande', 165), (@p, 'Iced', 'Venti', 185);

-- Non-Coffee (Hot/Iced x Grande/Venti) --------------------------------------
INSERT INTO products (product_name, price, short_description, long_description, category_id) VALUES
    ('Matcha Latte', 150, 'Ceremonial-grade matcha whisked with milk.',
     'Earthy Japanese matcha balanced with fresh milk and a touch of sweetness.', @noncoffee);
SET @p = LAST_INSERT_ID();
INSERT INTO product_variants (product_id, variant_type, size_label, price) VALUES
    (@p, 'Hot', 'Grande', 150), (@p, 'Hot', 'Venti', 170), (@p, 'Iced', 'Grande', 160), (@p, 'Iced', 'Venti', 180);

INSERT INTO products (product_name, price, short_description, long_description, category_id) VALUES
    ('Tablea Chocolate', 130, 'Rich chocolate made from native cacao tablea.',
     'Made with Batangas tablea for a thick, deeply chocolatey drink.', @noncoffee);
SET @p = LAST_INSERT_ID();
INSERT INTO product_variants (product_id, variant_type, size_label, price) VALUES
    (@p, 'Hot', 'Grande', 130), (@p, 'Hot', 'Venti', 150), (@p, 'Iced', 'Grande', 140), (@p, 'Iced', 'Venti', 160);

-- Frappe (Grande/Venti only) ------------------------------------------------
INSERT INTO products (product_name, price, short_description, long_description, category_id) VALUES
    ('Java Chip Frappe', 175, 'Coffee, chocolate chips and milk blended with ice.',
     'Blended coffee with mocha sauce and chocolate chips, topped with whipped cream.', @frappe);
SET @p = LAST_INSERT_ID();
INSERT INTO product_variants (product_id, variant_type, size_label, price) VALUES
    (@p, NULL, 'Grande', 175), (@p, NULL, 'Venti', 195);

INSERT INTO products (product_name, price, short_description, long_description, category_id) VALUES
    ('Strawberry Cream Frappe', 170, 'Strawberry puree blended with milk and ice.',
     'A caffeine-free blend of sweet strawberries and cream, topped with whipped cream.', @frappe);
SET @p = LAST_INSERT_ID();
INSERT INTO product_variants (product_id, variant_type, size_label, price) VALUES
    (@p, NULL, 'Grande', 170), (@p, NULL, 'Venti', 190);

-- Pastries (single price) ---------------------------------------------------
INSERT INTO products (product_name, price, short_description, long_description, category_id) VALUES
    ('Butter Croissant', 95,  'Flaky, buttery and baked fresh daily.',
     'Laminated dough baked until golden with a soft, airy center.', @pastries),
    ('Ensaymada',        75,  'Soft brioche topped with butter, sugar and cheese.',
     'A Filipino classic: pillowy bread with buttercream, sugar and grated cheese.', @pastries),
    ('Banana Bread',     85,  'Moist loaf slice with toasted walnuts.',
     'Made with ripe bananas and walnuts. Great with a hot Americano.', @pastries),
    ('Blueberry Cheesecake', 165, 'Creamy baked cheesecake with blueberry topping.',
     'New York-style cheesecake on a graham crust, finished with blueberry compote.', @pastries);

-- All-Day Meals (single price) ----------------------------------------------
INSERT INTO products (product_name, price, short_description, long_description, category_id) VALUES
    ('Tapsilog',            220, 'Beef tapa, garlic rice and fried egg.',
     'Sweet-savory cured beef served with garlic fried rice, sunny-side-up egg and vinegar dip.', @meals),
    ('Chicken Pesto Pasta', 245, 'Penne in basil pesto with grilled chicken.',
     'Al dente penne tossed in basil pesto with grilled chicken and parmesan.', @meals),
    ('Clubhouse Sandwich',  210, 'Triple-decker with chicken, ham, egg and fries.',
     'Toasted bread layered with chicken, ham, egg, lettuce and tomato, served with fries.', @meals);

-- ============================================================================
-- Sample accounts (passwords are bcrypt hashes of the ones listed at the top)
-- ============================================================================
INSERT INTO users (username, password, role_id) VALUES
    ('admin', '$2y$10$0MdybA7rR8R9mbG8NMWUrev7iWMmL0z5cDpB7NLD.6HP9zKwY37s6', 1);
SET @admin = LAST_INSERT_ID();
INSERT INTO user_details (user_id, first_name, last_name, email, phone_number) VALUES
    (@admin, 'Admin', 'Administrator', 'admin@dailyspotcafe.test', '0917 000 0001');

INSERT INTO users (username, password, role_id) VALUES
    ('juan', '$2y$10$U7I7/PiJHwSAkMk8Cs2idesERLwGJXkTWO3t2iwmLRfly5ifWeTcy', 2);
SET @juan = LAST_INSERT_ID();
INSERT INTO user_details (user_id, first_name, last_name, email, phone_number) VALUES
    (@juan, 'Juan', 'Dela Cruz', 'juan@dailyspotcafe.test', '0917 123 4567');

-- The admin account set up the roles
UPDATE roles SET created_by = @admin, updated_by = @admin;

-- ============================================================================
-- Sample orders for juan: one paid (counts as sales), one awaiting payment
-- ============================================================================
SET @americano = (SELECT product_id FROM products WHERE product_name = 'Americano');
SET @iced_venti = (SELECT variant_id FROM product_variants
                   WHERE product_id = @americano AND variant_type = 'Iced' AND size_label = 'Venti');
SET @croissant = (SELECT product_id FROM products WHERE product_name = 'Butter Croissant');

INSERT INTO orders (user_id, payment_status, payment_type, total_amount, order_status, notes) VALUES
    (@juan, 'Paid', 'COD', 375.00, 'Completed', 'Less ice please');
SET @o = LAST_INSERT_ID();
INSERT INTO order_items (order_id, product_id, variant_type_id, size_label, quantity, unit_price) VALUES
    (@o, @americano, @iced_venti, 'Venti', 2, 140.00),
    (@o, @croissant, NULL, NULL, 1, 95.00);

INSERT INTO orders (user_id, payment_status, payment_type, total_amount, order_status) VALUES
    (@juan, 'Pending', 'COD', 140.00, 'Pending');
SET @o = LAST_INSERT_ID();
INSERT INTO order_items (order_id, product_id, variant_type_id, size_label, quantity, unit_price) VALUES
    (@o, @americano, @iced_venti, 'Venti', 1, 140.00);
