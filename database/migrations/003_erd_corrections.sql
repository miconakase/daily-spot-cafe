-- ERD corrections from the design review: role descriptions and audit
-- columns, user_details.created_at, foreign keys for every relationship,
-- and login_attempts keyed by user_id instead of username.
-- Run once after 002_roles_and_qrph.sql:
--   mysql -u root -padmin123 < database/migrations/003_erd_corrections.sql

USE daily_spot_cafe;

-- roles: description plus who/when created and last updated
ALTER TABLE roles
    ADD COLUMN role_desc   VARCHAR(255) NULL AFTER role_name,
    ADD COLUMN created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    ADD COLUMN created_by  INT NULL,
    ADD COLUMN updated_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    ADD COLUMN updated_by  INT NULL,
    ADD CONSTRAINT fk_roles_created_by FOREIGN KEY (created_by) REFERENCES users(user_id) ON DELETE SET NULL,
    ADD CONSTRAINT fk_roles_updated_by FOREIGN KEY (updated_by) REFERENCES users(user_id) ON DELETE SET NULL;

UPDATE roles SET role_desc = 'Manages the menu, orders, contacts and messages' WHERE role_id = 1;
UPDATE roles SET role_desc = 'Orders from the menu and manages their own profile' WHERE role_id = 2;

ALTER TABLE user_details
    ADD COLUMN created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP AFTER email;

-- Foreign keys. SET NULL keeps sales history and messages when a user,
-- product or category is deleted.
ALTER TABLE products
    ADD CONSTRAINT fk_products_category FOREIGN KEY (category_id) REFERENCES categories(category_id) ON DELETE SET NULL;

ALTER TABLE orders
    ADD CONSTRAINT fk_orders_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE SET NULL;

ALTER TABLE order_items
    MODIFY product_id INT NULL,
    ADD CONSTRAINT fk_order_items_product FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE SET NULL;

ALTER TABLE messages
    ADD CONSTRAINT fk_messages_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE SET NULL;

-- login_attempts: keyed by user_id. Rows only hold temporary lockouts, so
-- the table is recreated rather than converted.
DROP TABLE IF EXISTS login_attempts;
CREATE TABLE login_attempts (
    user_id       INT PRIMARY KEY,
    failed_count  INT NOT NULL DEFAULT 0,
    locked_until  DATETIME NULL,
    updated_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);
