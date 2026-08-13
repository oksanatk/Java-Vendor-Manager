-- Drop existing tables and trigger function (in reverse dependency order for clean teardowns)
DROP TABLE IF EXISTS vendor_audit_logs CASCADE^^^
DROP TABLE IF EXISTS order_audit_logs CASCADE^^^
DROP TABLE IF EXISTS purchase_order_items CASCADE^^^
DROP TABLE IF EXISTS purchase_orders CASCADE^^^
DROP TABLE IF EXISTS inventory_items CASCADE^^^
DROP TABLE IF EXISTS compliance_logs CASCADE^^^
DROP TABLE IF EXISTS contracts CASCADE^^^
DROP TABLE IF EXISTS vendors CASCADE^^^
DROP FUNCTION IF EXISTS log_vendor_changes()^^^
DROP FUNCTION IF EXISTS log_order_status_changes()^^^

-- TABLES
CREATE TABLE VENDORS (
    id SERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    legal_name VARCHAR(255) NOT NULL,
    ueid VARCHAR(12) NOT NULL UNIQUE,
    cage_code VARCHAR(5) NOT NULL,
    contact_email VARCHAR(255) NOT NULL,
    is_deleted BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
 )^^^

CREATE INDEX idx_vendors_ueid ON VENDORS(ueid)^^^
CREATE INDEX idx_vendors_is_deleted ON VENDORS(is_deleted)^^^


CREATE TABLE COMPLIANCE_LOGS (
    id SERIAL PRIMARY KEY,
    vendor_id INT NOT NULL,
    vendor_status VARCHAR(20) NOT NULL CHECK (vendor_status in ('PASSED', 'FAILED', 'EXPIRED')),
    verification_source VARCHAR(100) DEFAULT 'SAM.GOV API',
    notes TEXT,
    checked_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_compliance_vendor FOREIGN KEY (vendor_id) REFERENCES VENDORS(id) ON DELETE RESTRICT
)^^^
CREATE INDEX idx_compliance_vendor_id ON COMPLIANCE_LOGS(vendor_id)^^^

CREATE TABLE INVENTORY_ITEMS (
    id SERIAL PRIMARY KEY,
    vendor_id INT NOT NULL, 
    sku VARCHAR(100) NOT NULL UNIQUE,
    item_name VARCHAR(255) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_inventory_vendor FOREIGN KEY (vendor_id) REFERENCES VENDORS(id)
)^^^
CREATE INDEX idx_inventory_vendor_id ON INVENTORY_ITEMS(vendor_id)^^^

CREATE TABLE CONTRACTS (
    id SERIAL PRIMARY KEY,
    contract_number VARCHAR(100) NOT NULL UNIQUE,
    title VARCHAR(255) NOT NULL,
    agency_name VARCHAR(150) NOT NULL,
    total_budget NUMERIC(15,2) NOT NULL,
    contract_start_date DATE NOT NULL,
    contract_end_date DATE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
)^^^

CREATE TABLE PURCHASE_ORDERS (
    id SERIAL PRIMARY KEY,
    po_number VARCHAR(50) NOT NULL UNIQUE,
    vendor_id INT NOT NULL,
    contract_id INT NOT NULL,
    po_status VARCHAR(50) NOT NULL CHECK (po_status in ('DRAFT', 'SUBMITTED', 'CANCELLATION REQUESTED', 'CANCELLED', 'FULFILLED')),
    total_amount NUMERIC(15, 2) NOT NULL DEFAULT 0.00,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_purchase_order_vendor FOREIGN KEY (vendor_id) REFERENCES VENDORS(id),
    CONSTRAINT fk_purchase_order_contract FOREIGN KEY (contract_id) REFERENCES CONTRACTS(id)
)^^^
CREATE INDEX idx_po_vendor_id ON PURCHASE_ORDERS(vendor_id)^^^
CREATE INDEX idx_po_contract_id ON PURCHASE_ORDERS(contract_id)^^^


CREATE TABLE PURCHASE_ORDER_ITEMS (
    purchase_order_id INT NOT NULL,
    inventory_item_id INT NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0),
    price_at_purchase NUMERIC(15,2) NOT NULL CHECK (price_at_purchase >= 0),
    CONSTRAINT fk_purchase_order_items_purchase_order FOREIGN KEY (purchase_order_id) REFERENCES PURCHASE_ORDERS(id),
    CONSTRAINT fk_purchase_order_items_item FOREIGN KEY (inventory_item_id) REFERENCES INVENTORY_ITEMS(id)
)^^^

CREATE TABLE ORDER_AUDIT_LOGS (
    id SERIAL PRIMARY KEY,
    purchase_order_id INT NOT NULL,
    old_status VARCHAR(50),
    new_status VARCHAR(50) NOT NULL,
    changed_by VARCHAR(100) DEFAULT 'Sally (Contracting Officer)',
    changed_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_order_audit_purchase_order FOREIGN KEY (purchase_order_id) REFERENCES PURCHASE_ORDERS(id)
)^^^
CREATE INDEX idx_order_audit_id ON ORDER_AUDIT_LOGS(purchase_order_id)^^^

CREATE TABLE VENDOR_AUDIT_LOGS (
    id SERIAL PRIMARY KEY,
    vendor_id INT NOT NULL,
    operation VARCHAR(10) NOT NULL, -- 'INSERT' or 'UPDATE'
    field_changed VARCHAR(50),
    old_value TEXT,
    new_value TEXT,
    changed_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_vendor_audit_vendor FOREIGN KEY (vendor_id) REFERENCES VENDORS(id)
)^^^
CREATE INDEX idx_vendor_audit_id ON VENDOR_AUDIT_LOGS(vendor_id)^^^

-- Trigger Function for Vendor Modifications
CREATE OR REPLACE FUNCTION log_vendor_changes()
RETURNS TRIGGER AS $$
BEGIN
    IF (TG_OP = 'INSERT') THEN
        INSERT INTO vendor_audit_logs(vendor_id, operation, field_changed, old_value, new_value)
        VALUES (NEW.id, 'INSERT', 'RECORD_CREATED', NULL, NEW.name);
        RETURN NEW;
    ELSIF (TG_OP = 'UPDATE') THEN
        IF OLD.name IS DISTINCT FROM NEW.name THEN
            INSERT INTO vendor_audit_logs(vendor_id, operation, field_changed, old_value, new_value)
            VALUES (NEW.id, 'UPDATE', 'name', OLD.name, NEW.name);
        END IF;
        IF OLD.contact_email IS DISTINCT FROM NEW.contact_email THEN
            INSERT INTO vendor_audit_logs(vendor_id, operation, field_changed, old_value, new_value)
            VALUES (NEW.id, 'UPDATE', 'contact_email', OLD.contact_email, NEW.contact_email);
        END IF;
        IF OLD.is_deleted IS DISTINCT FROM NEW.is_deleted THEN
            INSERT INTO vendor_audit_logs(vendor_id, operation, field_changed, old_value, new_value)
            VALUES (NEW.id, 'UPDATE', 'is_deleted', OLD.is_deleted::text, NEW.is_deleted::text);
        END IF;
        RETURN NEW;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql^^^

-- Attach Trigger to Vendors Table
CREATE TRIGGER trg_vendor_audit
AFTER INSERT OR UPDATE ON vendors
FOR EACH ROW
EXECUTE FUNCTION log_vendor_changes()^^^


-- Trigger Function to catch purchase_orders status updates
CREATE OR REPLACE FUNCTION log_order_status_changes()
RETURNS TRIGGER AS $$
BEGIN
    -- Only write to audit log if status actually changed
    IF (TG_OP = 'UPDATE') AND (OLD.status IS DISTINCT FROM NEW.status) THEN
        INSERT INTO order_audit_logs (
            purchase_order_id,
            old_status,
            new_status,
            changed_by,
            changed_at
        ) VALUES (
            NEW.id,
            OLD.status,
            NEW.status,
            'SYSTEM_TRIGGER (PostgreSQL)', -- Distinguishes DB updates from Java app updates
            CURRENT_TIMESTAMP
        );
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql^^^

-- Attach Trigger to purchase_orders table
CREATE TRIGGER trg_order_status_audit
AFTER UPDATE ON purchase_orders
FOR EACH ROW
EXECUTE FUNCTION log_order_status_changes()^^^
