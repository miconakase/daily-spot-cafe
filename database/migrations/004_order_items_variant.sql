-- order_items links to the variant bought (variant_type_id ->
-- product_variants.variant_id) instead of storing the Hot/Iced text.
-- size_label and unit_price stay as a snapshot of what was charged, so old
-- orders don't change when prices or variants change later.
-- Also names the remaining auto-named indexes and foreign keys.
-- Run once after 003_erd_corrections.sql:
--   mysql -u root -padmin123 < database/migrations/004_order_items_variant.sql

USE daily_spot_cafe;

ALTER TABLE order_items
    ADD COLUMN variant_type_id INT NULL AFTER product_id;

-- Link existing order items to their variant by the options they stored
UPDATE order_items oi
JOIN product_variants pv
  ON pv.product_id = oi.product_id
 AND pv.variant_type <=> oi.variant_type
 AND pv.size_label <=> oi.size_label
SET oi.variant_type_id = pv.variant_id
WHERE oi.variant_type IS NOT NULL OR oi.size_label IS NOT NULL;

ALTER TABLE order_items
    DROP COLUMN variant_type,
    RENAME INDEX product_id TO idx_order_items_product,
    RENAME INDEX order_id TO idx_order_items_order,
    ADD INDEX idx_order_items_variant (variant_type_id),
    DROP FOREIGN KEY order_items_ibfk_1;

ALTER TABLE order_items
    ADD CONSTRAINT fk_order_items_order FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
    ADD CONSTRAINT fk_order_items_variant FOREIGN KEY (variant_type_id) REFERENCES product_variants(variant_id) ON DELETE SET NULL;

-- Name the other auto-named foreign keys the same way
ALTER TABLE product_variants DROP FOREIGN KEY product_variants_ibfk_1;
ALTER TABLE product_variants
    ADD CONSTRAINT fk_product_variants_product FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE;

ALTER TABLE password_resets DROP FOREIGN KEY password_resets_ibfk_1;
ALTER TABLE password_resets
    ADD CONSTRAINT fk_password_resets_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE;

ALTER TABLE login_attempts DROP FOREIGN KEY login_attempts_ibfk_1;
ALTER TABLE login_attempts
    ADD CONSTRAINT fk_login_attempts_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE;
