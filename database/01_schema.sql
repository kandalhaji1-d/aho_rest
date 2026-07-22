/*=============================================================
 Restaurant POS Pro
 Database : PostgreSQL 18+
 File     : 01_schema.sql
 Part     : 01 / 15
=============================================================*/

---------------------------------------------------------------
-- Extensions
---------------------------------------------------------------

CREATE EXTENSION IF NOT EXISTS pgcrypto;

---------------------------------------------------------------
-- Schemas
---------------------------------------------------------------

CREATE SCHEMA IF NOT EXISTS auth;
CREATE SCHEMA IF NOT EXISTS restaurant;
CREATE SCHEMA IF NOT EXISTS menu;
CREATE SCHEMA IF NOT EXISTS sales;
CREATE SCHEMA IF NOT EXISTS system;

---------------------------------------------------------------
-- ENUMS
---------------------------------------------------------------

CREATE TYPE auth.user_status AS ENUM
(
    'ACTIVE',
    'INACTIVE',
    'LOCKED'
);

CREATE TYPE restaurant.table_status AS ENUM
(
    'AVAILABLE',
    'OCCUPIED',
    'RESERVED',
    'CLEANING'
);

CREATE TYPE menu.item_type AS ENUM
(
    'FOOD',
    'DRINK',
    'HOOKAH'
);

CREATE TYPE sales.order_status AS ENUM
(
    'OPEN',
    'PREPARING',
    'READY',
    'SERVED',
    'PAID',
    'CANCELLED'
);

CREATE TYPE sales.payment_method AS ENUM
(
    'CASH',
    'CARD',
    'MIXED'
);

CREATE TYPE restaurant.printer_type AS ENUM
(
    'CASHIER',
    'KITCHEN',
    'BAR',
    'HOOKAH'
);

CREATE TYPE system.log_level AS ENUM
(
    'INFO',
    'WARNING',
    'ERROR'
);

---------------------------------------------------------------
-- BASE TABLE TEMPLATE
---------------------------------------------------------------

COMMENT ON SCHEMA auth IS 'Authentication';
COMMENT ON SCHEMA restaurant IS 'Restaurant';
COMMENT ON SCHEMA menu IS 'Menu';
COMMENT ON SCHEMA sales IS 'Sales';
COMMENT ON SCHEMA system IS 'System';

---------------------------------------------------------------
-- ROLES
---------------------------------------------------------------

CREATE TABLE auth.roles
(
    id UUID PRIMARY KEY
        DEFAULT gen_random_uuid(),

    role_name VARCHAR(50)
        NOT NULL
        UNIQUE,

    description VARCHAR(255),

    is_active BOOLEAN
        NOT NULL
        DEFAULT TRUE,

    created_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    updated_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now()
);

COMMENT ON TABLE auth.roles IS 'System roles';

---------------------------------------------------------------
-- USERS
---------------------------------------------------------------

CREATE TABLE auth.users
(
    id UUID PRIMARY KEY
        DEFAULT gen_random_uuid(),

    role_id UUID
        NOT NULL,

    full_name VARCHAR(120)
        NOT NULL,

    username VARCHAR(60)
        NOT NULL
        UNIQUE,

    password_hash TEXT
        NOT NULL,

    phone VARCHAR(20),

    email VARCHAR(150),

    avatar TEXT,

    status auth.user_status
        NOT NULL
        DEFAULT 'ACTIVE',

    failed_login_count INTEGER
        NOT NULL
        DEFAULT 0,

    last_login TIMESTAMPTZ,

    is_deleted BOOLEAN
        NOT NULL
        DEFAULT FALSE,

    created_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    updated_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    CONSTRAINT fk_users_role
        FOREIGN KEY(role_id)
        REFERENCES auth.roles(id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT chk_username_length
        CHECK(length(trim(username))>=3),

    CONSTRAINT chk_fullname_length
        CHECK(length(trim(full_name))>=3)
);

---------------------------------------------------------------
-- INDEXES
---------------------------------------------------------------

CREATE INDEX idx_roles_name
ON auth.roles(role_name);

CREATE INDEX idx_users_role
ON auth.users(role_id);

CREATE INDEX idx_users_username
ON auth.users(username);

CREATE INDEX idx_users_status
ON auth.users(status);

CREATE INDEX idx_users_deleted
ON auth.users(is_deleted);

---------------------------------------------------------------
-- DEFAULT ROLES
---------------------------------------------------------------

INSERT INTO auth.roles
(
role_name,
description
)
VALUES
('Admin','System administrator'),
('Manager','Restaurant manager'),
('Cashier','Cashier'),
('Waiter','Waiter'),
('Kitchen','Kitchen staff'),
('Bar','Bar staff'),
('Hookah','Hookah staff');

---------------------------------------------------------------
-- DEFAULT ADMIN
---------------------------------------------------------------

INSERT INTO auth.users
(
role_id,
full_name,
username,
password_hash
)
VALUES
(
(
SELECT id
FROM auth.roles
WHERE role_name='Admin'
),

'Administrator',

'admin',

'$2b$12$ReplaceWithBCryptHash'
);

/*=============================================================
 Part 02 / 15
 Restaurant Tables
=============================================================*/

---------------------------------------------------------------
-- RESTAURANT TABLES
---------------------------------------------------------------

CREATE TABLE restaurant.tables
(
    id UUID PRIMARY KEY
        DEFAULT gen_random_uuid(),

    table_number INTEGER
        NOT NULL,

    table_name VARCHAR(60)
        NOT NULL,

    capacity SMALLINT
        NOT NULL
        DEFAULT 4,

    floor_name VARCHAR(50)
        NOT NULL
        DEFAULT 'Main Hall',

    status restaurant.table_status
        NOT NULL
        DEFAULT 'AVAILABLE',

    x_position INTEGER
        NOT NULL
        DEFAULT 0,

    y_position INTEGER
        NOT NULL
        DEFAULT 0,

    sort_order INTEGER
        NOT NULL
        DEFAULT 0,

    notes TEXT,

    is_active BOOLEAN
        NOT NULL
        DEFAULT TRUE,

    is_deleted BOOLEAN
        NOT NULL
        DEFAULT FALSE,

    created_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    updated_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    CONSTRAINT uq_table_number
        UNIQUE(table_number),

    CONSTRAINT uq_table_name
        UNIQUE(table_name),

    CONSTRAINT chk_capacity
        CHECK(capacity > 0),

    CONSTRAINT chk_table_number
        CHECK(table_number > 0),

    CONSTRAINT chk_sort_order
        CHECK(sort_order >= 0)
);

---------------------------------------------------------------
-- COMMENTS
---------------------------------------------------------------

COMMENT ON TABLE restaurant.tables
IS 'Restaurant dining tables';

COMMENT ON COLUMN restaurant.tables.table_number
IS 'Displayed table number';

COMMENT ON COLUMN restaurant.tables.table_name
IS 'Human readable table name';

COMMENT ON COLUMN restaurant.tables.capacity
IS 'Maximum guests';

COMMENT ON COLUMN restaurant.tables.floor_name
IS 'Restaurant floor';

COMMENT ON COLUMN restaurant.tables.status
IS 'Current table status';

COMMENT ON COLUMN restaurant.tables.x_position
IS 'Future floor plan X coordinate';

COMMENT ON COLUMN restaurant.tables.y_position
IS 'Future floor plan Y coordinate';

COMMENT ON COLUMN restaurant.tables.sort_order
IS 'Display order';

---------------------------------------------------------------
-- INDEXES
---------------------------------------------------------------

CREATE INDEX idx_tables_status
ON restaurant.tables(status);

CREATE INDEX idx_tables_active
ON restaurant.tables(is_active);

CREATE INDEX idx_tables_deleted
ON restaurant.tables(is_deleted);

CREATE INDEX idx_tables_floor
ON restaurant.tables(floor_name);

CREATE INDEX idx_tables_sort
ON restaurant.tables(sort_order);

---------------------------------------------------------------
-- DEFAULT TABLES
---------------------------------------------------------------

INSERT INTO restaurant.tables
(
    table_number,
    table_name,
    capacity,
    floor_name,
    sort_order
)
SELECT
    gs,
    'Table ' || gs,
    4,
    'Main Hall',
    gs
FROM generate_series(1,25) AS gs;

/*=============================================================
 Part 03 / 15
 Restaurant Printers
=============================================================*/

---------------------------------------------------------------
-- PRINTERS
---------------------------------------------------------------

CREATE TABLE restaurant.printers
(
    id UUID PRIMARY KEY
        DEFAULT gen_random_uuid(),

    printer_name VARCHAR(100)
        NOT NULL,

    printer_type restaurant.printer_type
        NOT NULL,

    ip_address INET
        NOT NULL,

    port INTEGER
        NOT NULL
        DEFAULT 9100,

    model VARCHAR(100),

    location VARCHAR(100),

    is_default BOOLEAN
        NOT NULL
        DEFAULT FALSE,

    is_online BOOLEAN
        NOT NULL
        DEFAULT TRUE,

    auto_print BOOLEAN
        NOT NULL
        DEFAULT TRUE,

    paper_width SMALLINT
        NOT NULL
        DEFAULT 80,

    copies SMALLINT
        NOT NULL
        DEFAULT 1,

    notes TEXT,

    is_active BOOLEAN
        NOT NULL
        DEFAULT TRUE,

    is_deleted BOOLEAN
        NOT NULL
        DEFAULT FALSE,

    created_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    updated_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    CONSTRAINT uq_printer_name
        UNIQUE(printer_name),

    CONSTRAINT uq_printer_ip
        UNIQUE(ip_address),

    CONSTRAINT chk_printer_port
        CHECK(port > 0 AND port <= 65535),

    CONSTRAINT chk_paper_width
        CHECK(paper_width IN (58,80)),

    CONSTRAINT chk_copies
        CHECK(copies > 0)
);

---------------------------------------------------------------
-- COMMENTS
---------------------------------------------------------------

COMMENT ON TABLE restaurant.printers
IS 'Network receipt printers';

COMMENT ON COLUMN restaurant.printers.printer_type
IS 'Cashier / Kitchen / Bar / Hookah';

COMMENT ON COLUMN restaurant.printers.ip_address
IS 'Printer LAN address';

COMMENT ON COLUMN restaurant.printers.port
IS 'RAW TCP printing port';

COMMENT ON COLUMN restaurant.printers.paper_width
IS '58mm or 80mm';

---------------------------------------------------------------
-- INDEXES
---------------------------------------------------------------

CREATE INDEX idx_printer_type
ON restaurant.printers(printer_type);

CREATE INDEX idx_printer_active
ON restaurant.printers(is_active);

CREATE INDEX idx_printer_deleted
ON restaurant.printers(is_deleted);

CREATE INDEX idx_printer_online
ON restaurant.printers(is_online);

---------------------------------------------------------------
-- DEFAULT PRINTERS
---------------------------------------------------------------

INSERT INTO restaurant.printers
(
    printer_name,
    printer_type,
    ip_address,
    port,
    model,
    location,
    is_default
)
VALUES
(
    'Cashier Printer',
    'CASHIER',
    '192.168.0.200',
    9100,
    'XPrinter',
    'Cashier',
    TRUE
),
(
    'Kitchen Printer',
    'KITCHEN',
    '192.168.0.201',
    9100,
    'XPrinter',
    'Kitchen',
    TRUE
),
(
    'Hookah Printer',
    'HOOKAH',
    '192.168.0.202',
    9100,
    'XPrinter',
    'Hookah',
    TRUE
);

/*=============================================================
 Part 04 / 15
 Menu Categories
=============================================================*/

---------------------------------------------------------------
-- MENU CATEGORIES
---------------------------------------------------------------

CREATE TABLE menu.categories
(
    id UUID PRIMARY KEY
        DEFAULT gen_random_uuid(),

    name VARCHAR(100)
        NOT NULL,

    name_ar VARCHAR(100),

    description TEXT,

    display_order INTEGER
        NOT NULL
        DEFAULT 1,

    color VARCHAR(20)
        DEFAULT '#2196F3',

    icon VARCHAR(100),

    is_active BOOLEAN
        NOT NULL
        DEFAULT TRUE,

    is_deleted BOOLEAN
        NOT NULL
        DEFAULT FALSE,

    created_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    updated_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    CONSTRAINT uq_category_name
        UNIQUE(name),

    CONSTRAINT chk_display_order
        CHECK(display_order >= 0)
);

---------------------------------------------------------------
-- COMMENTS
---------------------------------------------------------------

COMMENT ON TABLE menu.categories
IS 'Food, drinks and hookah categories';

COMMENT ON COLUMN menu.categories.display_order
IS 'Display order inside application';

COMMENT ON COLUMN menu.categories.color
IS 'Hex color';

COMMENT ON COLUMN menu.categories.icon
IS 'Flutter icon or asset name';

---------------------------------------------------------------
-- INDEXES
---------------------------------------------------------------

CREATE INDEX idx_category_active
ON menu.categories(is_active);

CREATE INDEX idx_category_deleted
ON menu.categories(is_deleted);

CREATE INDEX idx_category_order
ON menu.categories(display_order);

---------------------------------------------------------------
-- DEFAULT CATEGORIES
---------------------------------------------------------------

INSERT INTO menu.categories
(
    name,
    name_ar,
    display_order,
    color
)
VALUES
(
    'Food',
    'طعام',
    1,
    '#F44336'
),
(
    'Drinks',
    'مشروبات',
    2,
    '#2196F3'
),
(
    'Hookah',
    'أركيلة',
    3,
    '#4CAF50'
);

/*=============================================================
 Part 05 / 15
 Menu Items
=============================================================*/

---------------------------------------------------------------
-- MENU ITEMS
---------------------------------------------------------------

CREATE TABLE menu.items
(
    id UUID PRIMARY KEY
        DEFAULT gen_random_uuid(),

    category_id UUID
        NOT NULL,

    printer_id UUID
        NOT NULL,

    item_name VARCHAR(150)
        NOT NULL,

    item_name_ar VARCHAR(150),

    description TEXT,

    price NUMERIC(10,2)
        NOT NULL,

    cost_price NUMERIC(10,2)
        NOT NULL
        DEFAULT 0,

    barcode VARCHAR(100),

    image_url TEXT,

    item_type menu.item_type
        NOT NULL,

    preparation_time SMALLINT
        NOT NULL
        DEFAULT 10,

    calories INTEGER,

    display_order INTEGER
        NOT NULL
        DEFAULT 1,

    is_available BOOLEAN
        NOT NULL
        DEFAULT TRUE,

    is_featured BOOLEAN
        NOT NULL
        DEFAULT FALSE,

    is_deleted BOOLEAN
        NOT NULL
        DEFAULT FALSE,

    created_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    updated_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    CONSTRAINT fk_menu_category
        FOREIGN KEY(category_id)
        REFERENCES menu.categories(id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT fk_menu_printer
        FOREIGN KEY(printer_id)
        REFERENCES restaurant.printers(id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT chk_price
        CHECK(price >= 0),

    CONSTRAINT chk_cost
        CHECK(cost_price >= 0),

    CONSTRAINT chk_prepare
        CHECK(preparation_time >= 0),

    CONSTRAINT uq_item_name
        UNIQUE(item_name)
);

---------------------------------------------------------------
-- COMMENTS
---------------------------------------------------------------

COMMENT ON TABLE menu.items
IS 'Restaurant menu items';

COMMENT ON COLUMN menu.items.printer_id
IS 'Printer responsible for this item';

COMMENT ON COLUMN menu.items.item_type
IS 'Food / Drink / Hookah';

COMMENT ON COLUMN menu.items.cost_price
IS 'Purchase cost';

COMMENT ON COLUMN menu.items.preparation_time
IS 'Estimated preparation time in minutes';

---------------------------------------------------------------
-- INDEXES
---------------------------------------------------------------

CREATE INDEX idx_items_category
ON menu.items(category_id);

CREATE INDEX idx_items_printer
ON menu.items(printer_id);

CREATE INDEX idx_items_type
ON menu.items(item_type);

CREATE INDEX idx_items_available
ON menu.items(is_available);

CREATE INDEX idx_items_deleted
ON menu.items(is_deleted);

CREATE INDEX idx_items_featured
ON menu.items(is_featured);

CREATE INDEX idx_items_order
ON menu.items(display_order);

---------------------------------------------------------------
-- SAMPLE MENU ITEMS
---------------------------------------------------------------

INSERT INTO menu.items
(
    category_id,
    printer_id,
    item_name,
    item_name_ar,
    price,
    item_type,
    display_order
)
VALUES
(
    (SELECT id FROM menu.categories WHERE name='Food'),
    (SELECT id FROM restaurant.printers WHERE printer_type='KITCHEN'),
    'Chicken Kebab',
    'كباب دجاج',
    12000,
    'FOOD',
    1
),
(
    (SELECT id FROM menu.categories WHERE name='Drinks'),
    (SELECT id FROM restaurant.printers WHERE printer_type='CASHIER'),
    'Pepsi',
    'بيبسي',
    2000,
    'DRINK',
    2
),
(
    (SELECT id FROM menu.categories WHERE name='Hookah'),
    (SELECT id FROM restaurant.printers WHERE printer_type='HOOKAH'),
    'Double Apple',
    'تفاحتين',
    10000,
    'HOOKAH',
    3
);

/*=============================================================
 Part 06 / 15
 Sales Orders
=============================================================*/

---------------------------------------------------------------
-- ORDERS
---------------------------------------------------------------

CREATE TABLE sales.orders
(
    id UUID PRIMARY KEY
        DEFAULT gen_random_uuid(),

    order_number BIGINT
        GENERATED ALWAYS AS IDENTITY,

    table_id UUID
        NOT NULL,

    waiter_id UUID
        NOT NULL,

    guests_count SMALLINT
        NOT NULL
        DEFAULT 1,

    status sales.order_status
        NOT NULL
        DEFAULT 'OPEN',

    notes TEXT,

    kitchen_note TEXT,

    subtotal NUMERIC(12,2)
        NOT NULL
        DEFAULT 0,

    discount NUMERIC(12,2)
        NOT NULL
        DEFAULT 0,

    tax NUMERIC(12,2)
        NOT NULL
        DEFAULT 0,

    service_charge NUMERIC(12,2)
        NOT NULL
        DEFAULT 0,

    total NUMERIC(12,2)
        NOT NULL
        DEFAULT 0,

    opened_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    closed_at TIMESTAMPTZ,

    created_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    updated_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    CONSTRAINT fk_orders_table
        FOREIGN KEY(table_id)
        REFERENCES restaurant.tables(id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT fk_orders_waiter
        FOREIGN KEY(waiter_id)
        REFERENCES auth.users(id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT chk_guests
        CHECK(guests_count > 0),

    CONSTRAINT chk_subtotal
        CHECK(subtotal >= 0),

    CONSTRAINT chk_discount
        CHECK(discount >= 0),

    CONSTRAINT chk_tax
        CHECK(tax >= 0),

    CONSTRAINT chk_service_charge
        CHECK(service_charge >= 0),

    CONSTRAINT chk_total
        CHECK(total >= 0)
);

---------------------------------------------------------------
-- COMMENTS
---------------------------------------------------------------

COMMENT ON TABLE sales.orders
IS 'Restaurant orders';

COMMENT ON COLUMN sales.orders.order_number
IS 'Sequential order number';

COMMENT ON COLUMN sales.orders.table_id
IS 'Restaurant table';

COMMENT ON COLUMN sales.orders.waiter_id
IS 'User who created the order';

COMMENT ON COLUMN sales.orders.guests_count
IS 'Number of guests';

COMMENT ON COLUMN sales.orders.kitchen_note
IS 'Special kitchen instructions';

---------------------------------------------------------------
-- INDEXES
---------------------------------------------------------------

CREATE UNIQUE INDEX idx_orders_number
ON sales.orders(order_number);

CREATE INDEX idx_orders_table
ON sales.orders(table_id);

CREATE INDEX idx_orders_waiter
ON sales.orders(waiter_id);

CREATE INDEX idx_orders_status
ON sales.orders(status);

CREATE INDEX idx_orders_opened
ON sales.orders(opened_at);

CREATE INDEX idx_orders_closed
ON sales.orders(closed_at);

CREATE INDEX idx_orders_created
ON sales.orders(created_at);

/*=============================================================
 Part 07 / 15
 Sales Order Items
=============================================================*/

---------------------------------------------------------------
-- ORDER ITEMS
---------------------------------------------------------------

CREATE TABLE sales.order_items
(
    id UUID PRIMARY KEY
        DEFAULT gen_random_uuid(),

    order_id UUID
        NOT NULL,

    menu_item_id UUID
        NOT NULL,

    quantity NUMERIC(10,2)
        NOT NULL
        DEFAULT 1,

    unit_price NUMERIC(12,2)
        NOT NULL,

    discount NUMERIC(12,2)
        NOT NULL
        DEFAULT 0,

    tax NUMERIC(12,2)
        NOT NULL
        DEFAULT 0,

    total_price NUMERIC(12,2)
        NOT NULL,

    note TEXT,

    is_prepared BOOLEAN
        NOT NULL
        DEFAULT FALSE,

    prepared_at TIMESTAMPTZ,

    prepared_by UUID,

    is_served BOOLEAN
        NOT NULL
        DEFAULT FALSE,

    served_at TIMESTAMPTZ,

    served_by UUID,

    created_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    updated_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    CONSTRAINT fk_order_items_order
        FOREIGN KEY(order_id)
        REFERENCES sales.orders(id)
        ON UPDATE CASCADE
        ON DELETE CASCADE,

    CONSTRAINT fk_order_items_menu
        FOREIGN KEY(menu_item_id)
        REFERENCES menu.items(id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT fk_order_items_prepared_by
        FOREIGN KEY(prepared_by)
        REFERENCES auth.users(id)
        ON UPDATE CASCADE
        ON DELETE SET NULL,

    CONSTRAINT fk_order_items_served_by
        FOREIGN KEY(served_by)
        REFERENCES auth.users(id)
        ON UPDATE CASCADE
        ON DELETE SET NULL,

    CONSTRAINT chk_quantity
        CHECK(quantity > 0),

    CONSTRAINT chk_unit_price
        CHECK(unit_price >= 0),

    CONSTRAINT chk_discount
        CHECK(discount >= 0),

    CONSTRAINT chk_tax
        CHECK(tax >= 0),

    CONSTRAINT chk_total_price
        CHECK(total_price >= 0)
);

---------------------------------------------------------------
-- COMMENTS
---------------------------------------------------------------

COMMENT ON TABLE sales.order_items
IS 'Individual items inside an order';

COMMENT ON COLUMN sales.order_items.quantity
IS 'Ordered quantity';

COMMENT ON COLUMN sales.order_items.unit_price
IS 'Item price at ordering time';

COMMENT ON COLUMN sales.order_items.total_price
IS 'Final line total';

COMMENT ON COLUMN sales.order_items.note
IS 'Special instructions';

COMMENT ON COLUMN sales.order_items.is_prepared
IS 'Prepared by kitchen/bar/hookah';

COMMENT ON COLUMN sales.order_items.is_served
IS 'Delivered to customer';

---------------------------------------------------------------
-- INDEXES
---------------------------------------------------------------

CREATE INDEX idx_order_items_order
ON sales.order_items(order_id);

CREATE INDEX idx_order_items_menu
ON sales.order_items(menu_item_id);

CREATE INDEX idx_order_items_prepared
ON sales.order_items(is_prepared);

CREATE INDEX idx_order_items_served
ON sales.order_items(is_served);

CREATE INDEX idx_order_items_prepared_by
ON sales.order_items(prepared_by);

CREATE INDEX idx_order_items_served_by
ON sales.order_items(served_by);

CREATE INDEX idx_order_items_created
ON sales.order_items(created_at);

/*=============================================================
 Part 08 / 15
 Sales Invoices
=============================================================*/

---------------------------------------------------------------
-- INVOICES
---------------------------------------------------------------

CREATE TABLE sales.invoices
(
    id UUID PRIMARY KEY
        DEFAULT gen_random_uuid(),

    invoice_number BIGINT
        GENERATED ALWAYS AS IDENTITY,

    order_id UUID
        NOT NULL
        UNIQUE,

    cashier_id UUID
        NOT NULL,

    subtotal NUMERIC(12,2)
        NOT NULL
        DEFAULT 0,

    discount NUMERIC(12,2)
        NOT NULL
        DEFAULT 0,

    tax NUMERIC(12,2)
        NOT NULL
        DEFAULT 0,

    service_charge NUMERIC(12,2)
        NOT NULL
        DEFAULT 0,

    grand_total NUMERIC(12,2)
        NOT NULL
        DEFAULT 0,

    paid_amount NUMERIC(12,2)
        NOT NULL
        DEFAULT 0,

    remaining_amount NUMERIC(12,2)
        NOT NULL
        DEFAULT 0,

    is_paid BOOLEAN
        NOT NULL
        DEFAULT FALSE,

    printed BOOLEAN
        NOT NULL
        DEFAULT FALSE,

    printed_at TIMESTAMPTZ,

    notes TEXT,

    created_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    updated_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    CONSTRAINT fk_invoice_order
        FOREIGN KEY(order_id)
        REFERENCES sales.orders(id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT fk_invoice_cashier
        FOREIGN KEY(cashier_id)
        REFERENCES auth.users(id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT chk_invoice_subtotal
        CHECK(subtotal >= 0),

    CONSTRAINT chk_invoice_discount
        CHECK(discount >= 0),

    CONSTRAINT chk_invoice_tax
        CHECK(tax >= 0),

    CONSTRAINT chk_invoice_service
        CHECK(service_charge >= 0),

    CONSTRAINT chk_invoice_total
        CHECK(grand_total >= 0),

    CONSTRAINT chk_invoice_paid
        CHECK(paid_amount >= 0),

    CONSTRAINT chk_invoice_remaining
        CHECK(remaining_amount >= 0)
);

---------------------------------------------------------------
-- COMMENTS
---------------------------------------------------------------

COMMENT ON TABLE sales.invoices
IS 'Customer invoices';

COMMENT ON COLUMN sales.invoices.invoice_number
IS 'Sequential invoice number';

COMMENT ON COLUMN sales.invoices.cashier_id
IS 'Cashier who finalized invoice';

COMMENT ON COLUMN sales.invoices.grand_total
IS 'Final invoice amount';

COMMENT ON COLUMN sales.invoices.paid_amount
IS 'Total paid';

COMMENT ON COLUMN sales.invoices.remaining_amount
IS 'Remaining balance';

COMMENT ON COLUMN sales.invoices.printed
IS 'Receipt printed';

---------------------------------------------------------------
-- INDEXES
---------------------------------------------------------------

CREATE UNIQUE INDEX idx_invoice_number
ON sales.invoices(invoice_number);

CREATE INDEX idx_invoice_order
ON sales.invoices(order_id);

CREATE INDEX idx_invoice_cashier
ON sales.invoices(cashier_id);

CREATE INDEX idx_invoice_paid
ON sales.invoices(is_paid);

CREATE INDEX idx_invoice_created
ON sales.invoices(created_at);

CREATE INDEX idx_invoice_printed
ON sales.invoices(printed);

/*=============================================================
 Part 09 / 15
 Sales Payments
=============================================================*/

---------------------------------------------------------------
-- PAYMENTS
---------------------------------------------------------------

CREATE TABLE sales.payments
(
    id UUID PRIMARY KEY
        DEFAULT gen_random_uuid(),

    invoice_id UUID
        NOT NULL,

    payment_method sales.payment_method
        NOT NULL,

    amount NUMERIC(12,2)
        NOT NULL,

    received_amount NUMERIC(12,2)
        NOT NULL,

    change_amount NUMERIC(12,2)
        NOT NULL
        DEFAULT 0,

    reference_number VARCHAR(100),

    payment_note TEXT,

    received_by UUID
        NOT NULL,

    paid_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    created_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    updated_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    CONSTRAINT fk_payment_invoice
        FOREIGN KEY(invoice_id)
        REFERENCES sales.invoices(id)
        ON UPDATE CASCADE
        ON DELETE CASCADE,

    CONSTRAINT fk_payment_user
        FOREIGN KEY(received_by)
        REFERENCES auth.users(id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT chk_payment_amount
        CHECK(amount >= 0),

    CONSTRAINT chk_received_amount
        CHECK(received_amount >= 0),

    CONSTRAINT chk_change_amount
        CHECK(change_amount >= 0),

    CONSTRAINT chk_received_not_less
        CHECK(received_amount >= amount)
);

---------------------------------------------------------------
-- COMMENTS
---------------------------------------------------------------

COMMENT ON TABLE sales.payments
IS 'Invoice payment records';

COMMENT ON COLUMN sales.payments.payment_method
IS 'Cash / Card / Mixed';

COMMENT ON COLUMN sales.payments.reference_number
IS 'Bank receipt or transaction number';

COMMENT ON COLUMN sales.payments.received_by
IS 'Cashier who received payment';

COMMENT ON COLUMN sales.payments.change_amount
IS 'Money returned to customer';

---------------------------------------------------------------
-- INDEXES
---------------------------------------------------------------

CREATE INDEX idx_payments_invoice
ON sales.payments(invoice_id);

CREATE INDEX idx_payments_method
ON sales.payments(payment_method);

CREATE INDEX idx_payments_cashier
ON sales.payments(received_by);

CREATE INDEX idx_payments_paid_at
ON sales.payments(paid_at);

CREATE INDEX idx_payments_created
ON sales.payments(created_at);

---------------------------------------------------------------
-- PAYMENT SUMMARY VIEW
---------------------------------------------------------------

CREATE VIEW sales.v_invoice_paid_amount AS
SELECT
    invoice_id,
    COALESCE(SUM(amount),0) AS total_paid
FROM sales.payments
GROUP BY invoice_id;

/*=============================================================
 Part 10 / 15
 System Settings
=============================================================*/

---------------------------------------------------------------
-- SETTINGS
---------------------------------------------------------------

CREATE TABLE system.settings
(
    id UUID PRIMARY KEY
        DEFAULT gen_random_uuid(),

    setting_key VARCHAR(100)
        NOT NULL,

    setting_value TEXT
        NOT NULL,

    value_type VARCHAR(30)
        NOT NULL
        DEFAULT 'STRING',

    category VARCHAR(50)
        NOT NULL
        DEFAULT 'GENERAL',

    description TEXT,

    editable BOOLEAN
        NOT NULL
        DEFAULT TRUE,

    created_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    updated_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    CONSTRAINT uq_setting_key
        UNIQUE(setting_key),

    CONSTRAINT chk_value_type
        CHECK
        (
            value_type IN
            (
                'STRING',
                'INTEGER',
                'DOUBLE',
                'BOOLEAN',
                'JSON'
            )
        )
);

---------------------------------------------------------------
-- COMMENTS
---------------------------------------------------------------

COMMENT ON TABLE system.settings
IS 'Application configuration';

COMMENT ON COLUMN system.settings.setting_key
IS 'Unique setting key';

COMMENT ON COLUMN system.settings.setting_value
IS 'Stored value';

COMMENT ON COLUMN system.settings.value_type
IS 'Data type';

COMMENT ON COLUMN system.settings.category
IS 'Configuration category';

---------------------------------------------------------------
-- INDEXES
---------------------------------------------------------------

CREATE INDEX idx_settings_category
ON system.settings(category);

CREATE INDEX idx_settings_key
ON system.settings(setting_key);

---------------------------------------------------------------
-- DEFAULT SETTINGS
---------------------------------------------------------------

INSERT INTO system.settings
(
setting_key,
setting_value,
value_type,
category,
description
)
VALUES

(
'restaurant_name',
'Restaurant POS',
'STRING',
'GENERAL',
'Restaurant name'
),

(
'restaurant_phone',
'',
'STRING',
'GENERAL',
'Restaurant phone'
),

(
'restaurant_address',
'',
'STRING',
'GENERAL',
'Restaurant address'
),

(
'currency',
'IQD',
'STRING',
'GENERAL',
'Currency'
),

(
'tax_percent',
'0',
'DOUBLE',
'TAX',
'Tax percentage'
),

(
'service_charge_percent',
'0',
'DOUBLE',
'TAX',
'Service charge percentage'
),

(
'print_receipt_after_payment',
'true',
'BOOLEAN',
'PRINTING',
'Automatic receipt printing'
),

(
'language',
'en',
'STRING',
'SYSTEM',
'Default language'
),

(
'theme',
'light',
'STRING',
'SYSTEM',
'Application theme'
),

(
'backup_enabled',
'true',
'BOOLEAN',
'BACKUP',
'Automatic backup'
),

(
'backup_interval_hours',
'24',
'INTEGER',
'BACKUP',
'Backup interval'
);

/*=============================================================
 Part 11 / 15
 System Logs
=============================================================*/

---------------------------------------------------------------
-- LOGS
---------------------------------------------------------------

CREATE TABLE system.logs
(
    id UUID PRIMARY KEY
        DEFAULT gen_random_uuid(),

    log_level system.log_level
        NOT NULL,

    source_module VARCHAR(100)
        NOT NULL,

    action_name VARCHAR(100)
        NOT NULL,

    description TEXT,

    user_id UUID,

    table_name VARCHAR(100),

    record_id UUID,

    ip_address INET,

    device_name VARCHAR(100),

    application_version VARCHAR(30),

    extra_data JSONB,

    created_at TIMESTAMPTZ
        NOT NULL
        DEFAULT now(),

    CONSTRAINT fk_logs_user
        FOREIGN KEY(user_id)
        REFERENCES auth.users(id)
        ON UPDATE CASCADE
        ON DELETE SET NULL
);

---------------------------------------------------------------
-- COMMENTS
---------------------------------------------------------------

COMMENT ON TABLE system.logs
IS 'Application activity log';

COMMENT ON COLUMN system.logs.source_module
IS 'Module that generated the log';

COMMENT ON COLUMN system.logs.action_name
IS 'Performed action';

COMMENT ON COLUMN system.logs.record_id
IS 'Affected record';

COMMENT ON COLUMN system.logs.extra_data
IS 'Additional JSON information';

---------------------------------------------------------------
-- INDEXES
---------------------------------------------------------------

CREATE INDEX idx_logs_level
ON system.logs(log_level);

CREATE INDEX idx_logs_module
ON system.logs(source_module);

CREATE INDEX idx_logs_action
ON system.logs(action_name);

CREATE INDEX idx_logs_user
ON system.logs(user_id);

CREATE INDEX idx_logs_record
ON system.logs(record_id);

CREATE INDEX idx_logs_created
ON system.logs(created_at);

---------------------------------------------------------------
-- AUDIT VIEW
---------------------------------------------------------------

CREATE VIEW system.v_recent_logs AS
SELECT
    l.id,
    l.created_at,
    l.log_level,
    l.source_module,
    l.action_name,
    l.description,
    u.full_name AS user_name
FROM system.logs l
LEFT JOIN auth.users u
ON u.id = l.user_id
ORDER BY l.created_at DESC;

/*=============================================================
 Part 12 / 15
 Functions
=============================================================*/

---------------------------------------------------------------
-- UPDATE UPDATED_AT
---------------------------------------------------------------

CREATE OR REPLACE FUNCTION system.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS
$$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$;

---------------------------------------------------------------
-- CALCULATE ORDER TOTAL
---------------------------------------------------------------

CREATE OR REPLACE FUNCTION sales.calculate_order_totals(
    p_order_id UUID
)
RETURNS VOID
LANGUAGE plpgsql
AS
$$
DECLARE

    v_subtotal NUMERIC(12,2);

    v_discount NUMERIC(12,2);

    v_tax NUMERIC(12,2);

    v_service NUMERIC(12,2);

BEGIN

    SELECT
        COALESCE(SUM(total_price),0)
    INTO
        v_subtotal
    FROM sales.order_items
    WHERE order_id = p_order_id;

    SELECT
        discount,
        tax,
        service_charge
    INTO
        v_discount,
        v_tax,
        v_service
    FROM sales.orders
    WHERE id = p_order_id;

    UPDATE sales.orders
    SET

        subtotal = v_subtotal,

        total =
            v_subtotal
            - v_discount
            + v_tax
            + v_service,

        updated_at = now()

    WHERE id = p_order_id;

END;
$$;

---------------------------------------------------------------
-- CALCULATE INVOICE BALANCE
---------------------------------------------------------------

CREATE OR REPLACE FUNCTION sales.calculate_invoice_balance(
    p_invoice_id UUID
)
RETURNS VOID
LANGUAGE plpgsql
AS
$$
DECLARE

    v_total NUMERIC(12,2);

    v_paid NUMERIC(12,2);

BEGIN

    SELECT
        grand_total
    INTO
        v_total
    FROM sales.invoices
    WHERE id = p_invoice_id;

    SELECT
        COALESCE(SUM(amount),0)
    INTO
        v_paid
    FROM sales.payments
    WHERE invoice_id = p_invoice_id;

    UPDATE sales.invoices
    SET

        paid_amount = v_paid,

        remaining_amount =
            GREATEST(v_total - v_paid,0),

        is_paid =
            (v_paid >= v_total),

        updated_at = now()

    WHERE id = p_invoice_id;

END;
$$;

---------------------------------------------------------------
-- WRITE LOG
---------------------------------------------------------------

CREATE OR REPLACE FUNCTION system.write_log
(
    p_level system.log_level,
    p_module VARCHAR,
    p_action VARCHAR,
    p_description TEXT,
    p_user UUID DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
AS
$$
BEGIN

INSERT INTO system.logs
(
    log_level,
    source_module,
    action_name,
    description,
    user_id
)
VALUES
(
    p_level,
    p_module,
    p_action,
    p_description,
    p_user
);

END;
$$;

---------------------------------------------------------------
-- GET SETTING
---------------------------------------------------------------

CREATE OR REPLACE FUNCTION system.get_setting
(
    p_key VARCHAR
)
RETURNS TEXT
LANGUAGE plpgsql
AS
$$
DECLARE

    v_value TEXT;

BEGIN

SELECT
setting_value
INTO
v_value
FROM system.settings
WHERE setting_key=p_key;

RETURN v_value;

END;
$$;

/*=============================================================
 Part 13 / 15
 Triggers
=============================================================*/

---------------------------------------------------------------
-- UPDATED_AT TRIGGERS
---------------------------------------------------------------

CREATE TRIGGER trg_roles_updated_at
BEFORE UPDATE
ON auth.roles
FOR EACH ROW
EXECUTE FUNCTION system.set_updated_at();


CREATE TRIGGER trg_users_updated_at
BEFORE UPDATE
ON auth.users
FOR EACH ROW
EXECUTE FUNCTION system.set_updated_at();


CREATE TRIGGER trg_tables_updated_at
BEFORE UPDATE
ON restaurant.tables
FOR EACH ROW
EXECUTE FUNCTION system.set_updated_at();


CREATE TRIGGER trg_printers_updated_at
BEFORE UPDATE
ON restaurant.printers
FOR EACH ROW
EXECUTE FUNCTION system.set_updated_at();


CREATE TRIGGER trg_categories_updated_at
BEFORE UPDATE
ON menu.categories
FOR EACH ROW
EXECUTE FUNCTION system.set_updated_at();


CREATE TRIGGER trg_items_updated_at
BEFORE UPDATE
ON menu.items
FOR EACH ROW
EXECUTE FUNCTION system.set_updated_at();


CREATE TRIGGER trg_orders_updated_at
BEFORE UPDATE
ON sales.orders
FOR EACH ROW
EXECUTE FUNCTION system.set_updated_at();


CREATE TRIGGER trg_order_items_updated_at
BEFORE UPDATE
ON sales.order_items
FOR EACH ROW
EXECUTE FUNCTION system.set_updated_at();


CREATE TRIGGER trg_invoices_updated_at
BEFORE UPDATE
ON sales.invoices
FOR EACH ROW
EXECUTE FUNCTION system.set_updated_at();


CREATE TRIGGER trg_payments_updated_at
BEFORE UPDATE
ON sales.payments
FOR EACH ROW
EXECUTE FUNCTION system.set_updated_at();


CREATE TRIGGER trg_settings_updated_at
BEFORE UPDATE
ON system.settings
FOR EACH ROW
EXECUTE FUNCTION system.set_updated_at();

---------------------------------------------------------------
-- ORDER TOTAL TRIGGERS
---------------------------------------------------------------

CREATE OR REPLACE FUNCTION sales.trg_refresh_order_total()
RETURNS TRIGGER
LANGUAGE plpgsql
AS
$$
BEGIN

IF TG_OP='DELETE' THEN

    PERFORM sales.calculate_order_totals(OLD.order_id);

ELSE

    PERFORM sales.calculate_order_totals(NEW.order_id);

END IF;

RETURN NULL;

END;
$$;

CREATE TRIGGER trg_order_items_after_insert
AFTER INSERT
ON sales.order_items
FOR EACH ROW
EXECUTE FUNCTION sales.trg_refresh_order_total();

CREATE TRIGGER trg_order_items_after_update
AFTER UPDATE
ON sales.order_items
FOR EACH ROW
EXECUTE FUNCTION sales.trg_refresh_order_total();

CREATE TRIGGER trg_order_items_after_delete
AFTER DELETE
ON sales.order_items
FOR EACH ROW
EXECUTE FUNCTION sales.trg_refresh_order_total();

---------------------------------------------------------------
-- INVOICE BALANCE TRIGGERS
---------------------------------------------------------------

CREATE OR REPLACE FUNCTION sales.trg_refresh_invoice_balance()
RETURNS TRIGGER
LANGUAGE plpgsql
AS
$$
BEGIN

IF TG_OP='DELETE' THEN

    PERFORM sales.calculate_invoice_balance(OLD.invoice_id);

ELSE

    PERFORM sales.calculate_invoice_balance(NEW.invoice_id);

END IF;

RETURN NULL;

END;
$$;

CREATE TRIGGER trg_payment_after_insert
AFTER INSERT
ON sales.payments
FOR EACH ROW
EXECUTE FUNCTION sales.trg_refresh_invoice_balance();

CREATE TRIGGER trg_payment_after_update
AFTER UPDATE
ON sales.payments
FOR EACH ROW
EXECUTE FUNCTION sales.trg_refresh_invoice_balance();

CREATE TRIGGER trg_payment_after_delete
AFTER DELETE
ON sales.payments
FOR EACH ROW
EXECUTE FUNCTION sales.trg_refresh_invoice_balance();

/*=============================================================
 Part 14 / 15
 Views & Reports
=============================================================*/

---------------------------------------------------------------
-- ACTIVE TABLES
---------------------------------------------------------------

CREATE OR REPLACE VIEW restaurant.v_active_tables AS
SELECT
    id,
    table_number,
    table_name,
    capacity,
    floor_name,
    status
FROM restaurant.tables
WHERE
    is_active = TRUE
    AND is_deleted = FALSE;

---------------------------------------------------------------
-- ACTIVE MENU ITEMS
---------------------------------------------------------------

CREATE OR REPLACE VIEW menu.v_menu AS
SELECT

    i.id,

    c.name          AS category,

    i.item_name,

    i.item_name_ar,

    i.price,

    i.item_type,

    i.is_available,

    p.printer_name

FROM menu.items i

JOIN menu.categories c
ON c.id=i.category_id

JOIN restaurant.printers p
ON p.id=i.printer_id

WHERE

i.is_deleted=FALSE

ORDER BY

c.display_order,
i.display_order;

---------------------------------------------------------------
-- OPEN ORDERS
---------------------------------------------------------------

CREATE OR REPLACE VIEW sales.v_open_orders AS

SELECT

o.id,

o.order_number,

t.table_name,

u.full_name AS waiter,

o.status,

o.total,

o.opened_at

FROM sales.orders o

JOIN restaurant.tables t
ON t.id=o.table_id

JOIN auth.users u
ON u.id=o.waiter_id

WHERE

o.status<>'PAID'
AND
o.status<>'CANCELLED';

---------------------------------------------------------------
-- DAILY SALES
---------------------------------------------------------------

CREATE OR REPLACE VIEW sales.v_daily_sales AS

SELECT

DATE(created_at) AS sale_date,

COUNT(*) AS invoices,

SUM(grand_total) AS total_sales,

SUM(paid_amount) AS total_received

FROM sales.invoices

GROUP BY DATE(created_at)

ORDER BY sale_date DESC;

---------------------------------------------------------------
-- TOP SELLING ITEMS
---------------------------------------------------------------

CREATE OR REPLACE VIEW sales.v_top_items AS

SELECT

m.item_name,

SUM(oi.quantity) quantity,

SUM(oi.total_price) total_sales

FROM sales.order_items oi

JOIN menu.items m

ON m.id=oi.menu_item_id

GROUP BY

m.item_name

ORDER BY

quantity DESC;

---------------------------------------------------------------
-- CURRENT TABLE STATUS
---------------------------------------------------------------

CREATE OR REPLACE VIEW restaurant.v_table_status AS

SELECT

t.id,

t.table_number,

t.table_name,

t.status,

COUNT(o.id) active_orders

FROM restaurant.tables t

LEFT JOIN sales.orders o

ON
o.table_id=t.id
AND
o.status<>'PAID'
AND
o.status<>'CANCELLED'

GROUP BY

t.id,
t.table_number,
t.table_name,
t.status;

---------------------------------------------------------------
-- USER ACTIVITY
---------------------------------------------------------------

CREATE OR REPLACE VIEW system.v_user_activity AS

SELECT

u.full_name,

COUNT(l.id) log_count,

MAX(l.created_at) last_activity

FROM auth.users u

LEFT JOIN system.logs l

ON l.user_id=u.id

GROUP BY

u.full_name;

---------------------------------------------------------------
-- SALES BY WAITER
---------------------------------------------------------------

CREATE OR REPLACE VIEW sales.v_waiter_sales AS

SELECT

u.full_name,

COUNT(o.id) total_orders,

SUM(o.total) total_amount

FROM auth.users u

LEFT JOIN sales.orders o

ON o.waiter_id=u.id

GROUP BY

u.full_name;

---------------------------------------------------------------
-- MENU STATISTICS
---------------------------------------------------------------

CREATE OR REPLACE VIEW menu.v_menu_statistics AS

SELECT

c.name category,

COUNT(i.id) items,

AVG(i.price) average_price,

MIN(i.price) minimum_price,

MAX(i.price) maximum_price

FROM menu.categories c

LEFT JOIN menu.items i

ON i.category_id=c.id

GROUP BY

c.name;

---------------------------------------------------------------
-- UNPAID INVOICES
---------------------------------------------------------------

CREATE OR REPLACE VIEW sales.v_unpaid_invoices AS

SELECT

invoice_number,

grand_total,

paid_amount,

remaining_amount,

created_at

FROM sales.invoices

WHERE is_paid=FALSE;

/*=============================================================
 Part 15 / 15
 Seed Data - Validation - Final Optimization
=============================================================*/

---------------------------------------------------------------
-- DEFAULT ADMIN SETTINGS
---------------------------------------------------------------

UPDATE auth.users
SET
    status='ACTIVE'
WHERE username='admin';

---------------------------------------------------------------
-- SYSTEM STARTUP LOG
---------------------------------------------------------------

SELECT system.write_log
(
    'INFO',
    'SYSTEM',
    'DATABASE_CREATED',
    'Restaurant POS database installed successfully.',
    NULL
);

---------------------------------------------------------------
-- VALIDATION FUNCTIONS
---------------------------------------------------------------

CREATE OR REPLACE FUNCTION system.database_version()
RETURNS TEXT
LANGUAGE SQL
AS
$$
SELECT 'Restaurant POS Pro v1.0.0';
$$;

CREATE OR REPLACE FUNCTION system.database_installed_at()
RETURNS TIMESTAMPTZ
LANGUAGE SQL
AS
$$
SELECT now();
$$;

---------------------------------------------------------------
-- USEFUL VIEWS
---------------------------------------------------------------

CREATE OR REPLACE VIEW system.v_database_information AS
SELECT

system.database_version()      AS version,

current_database()             AS database_name,

current_user                   AS database_user,

version()                      AS postgresql_version,

now()                          AS server_time;

---------------------------------------------------------------
-- PERFORMANCE
---------------------------------------------------------------

ANALYZE auth.roles;
ANALYZE auth.users;

ANALYZE restaurant.tables;
ANALYZE restaurant.printers;

ANALYZE menu.categories;
ANALYZE menu.items;

ANALYZE sales.orders;
ANALYZE sales.order_items;
ANALYZE sales.invoices;
ANALYZE sales.payments;

ANALYZE system.settings;
ANALYZE system.logs;

---------------------------------------------------------------
-- FINAL COMMENTS
---------------------------------------------------------------

COMMENT ON DATABASE restaurant
IS 'Restaurant POS Professional Database';

---------------------------------------------------------------
-- INSTALLATION FINISHED
---------------------------------------------------------------

DO
$$
BEGIN

RAISE NOTICE '==============================================';
RAISE NOTICE 'Restaurant POS Pro Database Installed';
RAISE NOTICE 'Version : 1.0.0';
RAISE NOTICE 'Status  : SUCCESS';
RAISE NOTICE '==============================================';

END;
$$;

---------------------------------------------------------------
-- END OF FILE
---------------------------------------------------------------