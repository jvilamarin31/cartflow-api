CREATE DATABASE `cartflow`
    DEFAULT CHARACTER SET utf8mb4
    COLLATE utf8mb4_general_ci;

USE `cartflow`;

CREATE TABLE `user` (
    `id` bigint(20) NOT NULL AUTO_INCREMENT,
    `email` varchar(100) NOT NULL COMMENT 'Identificador principal para el login',
    `password` varchar(100) NOT NULL COMMENT 'Se almacena hasheada',
    `name` varchar(100) NOT NULL,
    `phone_number` varchar(16) NULL,
    `role` varchar(20) NOT NULL COMMENT 'Rol del usuario: USER o ADMIN',
    `is_active` boolean NOT NULL DEFAULT FALSE,
    `email_verified` boolean NOT NULL DEFAULT FALSE COMMENT 'Estado de verificación del correo',
    `activation_blocked` boolean NOT NULL DEFAULT FALSE COMMENT 'Desactivación administrativa explícita',
    `token_version` bigint(20) NOT NULL DEFAULT 0 COMMENT 'Versión de credenciales JWT',
    `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
    `updated_at` timestamp DEFAULT NULL ON UPDATE current_timestamp(),
    `updated_by` bigint(20) DEFAULT NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `user_email_unique` (`email`),
    CONSTRAINT `user_token_version_check` CHECK (`token_version` >= 0),
    CONSTRAINT `user_activation_blocked_check`
        CHECK (`activation_blocked` IN (FALSE, TRUE)
            AND (`activation_blocked` = FALSE OR `is_active` = FALSE)),
    CONSTRAINT `user_updated_by_FK` FOREIGN KEY (`updated_by`) REFERENCES `user` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;


CREATE TABLE `email_verification_token` (
    `id` bigint(20) NOT NULL AUTO_INCREMENT,
    `user_id` bigint(20) NOT NULL,
    `token_hash` char(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL
        COMMENT 'SHA-256 hexadecimal del token aleatorio; nunca el token en claro',
    `purpose` varchar(10) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    `created_at` timestamp(3) NOT NULL DEFAULT current_timestamp(3),
    `expires_at` timestamp(3) NOT NULL,
    `used_at` timestamp(3) NULL DEFAULT NULL,
    `invalidated_at` timestamp(3) NULL DEFAULT NULL,
    `current_user_id` bigint(20) GENERATED ALWAYS AS (
        CASE WHEN `used_at` IS NULL AND `invalidated_at` IS NULL
            THEN `user_id` ELSE NULL END
    ) VIRTUAL,

    PRIMARY KEY (`id`),
    UNIQUE KEY `verification_token_hash_unique` (`token_hash`),
    UNIQUE KEY `verification_token_current_user_unique` (`current_user_id`),
    KEY `verification_token_user_purpose_created_idx` (`user_id`, `purpose`, `created_at`),

    CONSTRAINT `verification_token_purpose_check`
        CHECK (`purpose` IN ('INITIAL', 'RESEND')),
    CONSTRAINT `verification_token_expiration_check`
        CHECK (`expires_at` > `created_at`),
    CONSTRAINT `verification_token_lifecycle_check`
        CHECK ((`used_at` IS NULL OR `invalidated_at` IS NULL)
            AND (`used_at` IS NULL OR (`used_at` >= `created_at` AND `used_at` < `expires_at`))
            AND (`invalidated_at` IS NULL OR `invalidated_at` >= `created_at`)),
    CONSTRAINT `verification_token_user_FK`
        FOREIGN KEY (`user_id`) REFERENCES `user` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_general_ci;


CREATE TABLE `address` (
    `id` bigint(20) NOT NULL AUTO_INCREMENT,
    `user_id` bigint(20) NOT NULL,
    `label` varchar(50) DEFAULT NULL,
    `recipient_name` varchar(100) NOT NULL,
    `recipient_phone` varchar(16) NOT NULL,
    `department` varchar(100) NOT NULL,
    `city` varchar(100) NOT NULL,
    `address_line_1` varchar(255) NOT NULL,
    `address_line_2` varchar(255) DEFAULT NULL,
    `postal_code` varchar(10) DEFAULT NULL,
    `country_code` char(2) NOT NULL DEFAULT 'CO',
    `is_default` boolean NOT NULL DEFAULT FALSE,
    `created_at` timestamp NOT NULL DEFAULT current_timestamp(),

    PRIMARY KEY (`id`),

    KEY `address_user_FK` (`user_id`),

    CONSTRAINT `address_user_FK`
        FOREIGN KEY (`user_id`)
        REFERENCES `user` (`id`) ON DELETE CASCADE

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_general_ci;


CREATE TABLE `category` (
    `id` bigint(20) NOT NULL AUTO_INCREMENT,
    `name` varchar(100) NOT NULL,
    `description` text DEFAULT NULL,
    `is_active` boolean NOT NULL DEFAULT TRUE,
    `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
    `updated_at` timestamp DEFAULT NULL ON UPDATE current_timestamp(),
    `created_by` bigint(20) DEFAULT NULL,
    `updated_by` bigint(20) DEFAULT NULL,

    PRIMARY KEY (`id`),

    UNIQUE KEY `category_name_unique` (`name`),

    CONSTRAINT `category_created_by_FK`
        FOREIGN KEY (`created_by`)
        REFERENCES `user` (`id`) ON DELETE SET NULL,

    CONSTRAINT `category_updated_by_FK`
        FOREIGN KEY (`updated_by`)
        REFERENCES `user` (`id`) ON DELETE SET NULL

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_general_ci;


CREATE TABLE `product` (
    `id` bigint(20) NOT NULL AUTO_INCREMENT,
    `category_id` bigint(20) NOT NULL,
    `name` varchar(255) NOT NULL,
    `description` text DEFAULT NULL,
    `is_active` boolean NOT NULL DEFAULT FALSE,
    `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
    `updated_at` timestamp DEFAULT NULL ON UPDATE current_timestamp(),
    `created_by` bigint(20) DEFAULT NULL,
    `updated_by` bigint(20) DEFAULT NULL,

    PRIMARY KEY (`id`),

    KEY `product_category_FK` (`category_id`),

    CONSTRAINT `product_category_FK`
        FOREIGN KEY (`category_id`)
        REFERENCES `category` (`id`) ON DELETE RESTRICT,

    CONSTRAINT `product_created_by_FK`
        FOREIGN KEY (`created_by`)
        REFERENCES `user` (`id`) ON DELETE SET NULL,

    CONSTRAINT `product_updated_by_FK`
        FOREIGN KEY (`updated_by`)
        REFERENCES `user` (`id`) ON DELETE SET NULL

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_general_ci;


CREATE TABLE `attribute` (
    `id` bigint(20) NOT NULL AUTO_INCREMENT,
    `name` varchar(100) NOT NULL,
    `is_active` boolean NOT NULL DEFAULT TRUE,
    `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
    `updated_at` timestamp DEFAULT NULL ON UPDATE current_timestamp(),
    `created_by` bigint(20) DEFAULT NULL,
    `updated_by` bigint(20) DEFAULT NULL,

    PRIMARY KEY (`id`),

    UNIQUE KEY `attribute_name_unique` (`name`),

    CONSTRAINT `attribute_created_by_FK`
        FOREIGN KEY (`created_by`)
        REFERENCES `user` (`id`) ON DELETE SET NULL,

    CONSTRAINT `attribute_updated_by_FK`
        FOREIGN KEY (`updated_by`)
        REFERENCES `user` (`id`) ON DELETE SET NULL

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_general_ci;


CREATE TABLE `attribute_value` (
    `id` bigint(20) NOT NULL AUTO_INCREMENT,
    `attribute_id` bigint(20) NOT NULL,
    `value` varchar(100) NOT NULL,
    `is_active` boolean NOT NULL DEFAULT TRUE,
    `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
    `updated_at` timestamp DEFAULT NULL ON UPDATE current_timestamp(),
    `created_by` bigint(20) DEFAULT NULL,
    `updated_by` bigint(20) DEFAULT NULL,

    PRIMARY KEY (`id`),

    UNIQUE KEY `attribute_value_unique` (`attribute_id`, `value`),

    UNIQUE KEY `attribute_value_attribute_id_unique`
        (`attribute_id`, `id`),

    CONSTRAINT `attribute_value_attribute_FK`
        FOREIGN KEY (`attribute_id`)
        REFERENCES `attribute` (`id`) ON DELETE RESTRICT,

    CONSTRAINT `attribute_value_created_by_FK`
        FOREIGN KEY (`created_by`)
        REFERENCES `user` (`id`) ON DELETE SET NULL,

    CONSTRAINT `attribute_value_updated_by_FK`
        FOREIGN KEY (`updated_by`)
        REFERENCES `user` (`id`) ON DELETE SET NULL

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_general_ci;


CREATE TABLE `product_attribute` (
    `product_id` bigint(20) NOT NULL,
    `attribute_id` bigint(20) NOT NULL,

    PRIMARY KEY (`product_id`, `attribute_id`),

    KEY `product_attribute_attribute_idx` (`attribute_id`),

    CONSTRAINT `product_attribute_product_FK`
        FOREIGN KEY (`product_id`)
        REFERENCES `product` (`id`) ON DELETE CASCADE,

    CONSTRAINT `product_attribute_attribute_FK`
        FOREIGN KEY (`attribute_id`)
        REFERENCES `attribute` (`id`) ON DELETE RESTRICT

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_general_ci;


CREATE TABLE `product_variant` (
    `id` bigint(20) NOT NULL AUTO_INCREMENT,
    `product_id` bigint(20) NOT NULL,
    `sku` varchar(100) NOT NULL,
    `combination_key` varchar(512) NOT NULL,
    `price` decimal(10,2) NOT NULL,
    `stock` int(11) NOT NULL DEFAULT 0,
    `reserved_stock` int(11) NOT NULL DEFAULT 0,
    `is_active` boolean NOT NULL DEFAULT TRUE,
    `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
    `updated_at` timestamp DEFAULT NULL ON UPDATE current_timestamp(),
    `created_by` bigint(20) DEFAULT NULL,
    `updated_by` bigint(20) DEFAULT NULL,

    PRIMARY KEY (`id`),

    UNIQUE KEY `product_variant_sku_unique` (`sku`),

    UNIQUE KEY `product_variant_combination_unique`
        (`product_id`, `combination_key`),

    UNIQUE KEY `product_variant_id_product_unique`
        (`id`, `product_id`),

    CONSTRAINT `product_variant_price_check`
        CHECK (`price` > 0),

    CONSTRAINT `product_variant_stock_check`
        CHECK (`stock` >= 0),

    CONSTRAINT `product_variant_reserved_stock_check`
        CHECK (`reserved_stock` >= 0),

    CONSTRAINT `product_variant_stock_reservation_check`
        CHECK (`reserved_stock` <= `stock`),

    CONSTRAINT `product_variant_product_FK`
        FOREIGN KEY (`product_id`)
        REFERENCES `product` (`id`) ON DELETE RESTRICT,

    CONSTRAINT `product_variant_created_by_FK`
        FOREIGN KEY (`created_by`)
        REFERENCES `user` (`id`) ON DELETE SET NULL,

    CONSTRAINT `product_variant_updated_by_FK`
        FOREIGN KEY (`updated_by`)
        REFERENCES `user` (`id`) ON DELETE SET NULL

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_general_ci;


CREATE TABLE `variant_attribute_value` (
    `variant_id` bigint(20) NOT NULL,
    `product_id` bigint(20) NOT NULL,
    `attribute_id` bigint(20) NOT NULL,
    `attribute_value_id` bigint(20) NOT NULL,

    PRIMARY KEY (`variant_id`, `attribute_id`),

    KEY `vav_variant_product_idx`
        (`variant_id`, `product_id`),

    KEY `vav_product_attribute_idx`
        (`product_id`, `attribute_id`),

    KEY `vav_attribute_value_idx`
        (`attribute_id`, `attribute_value_id`),

    KEY `vav_value_idx`
        (`attribute_value_id`),

    CONSTRAINT `vav_variant_product_FK`
        FOREIGN KEY (`variant_id`, `product_id`)
        REFERENCES `product_variant` (`id`, `product_id`)
        ON DELETE CASCADE,

    CONSTRAINT `vav_product_attribute_FK`
        FOREIGN KEY (`product_id`, `attribute_id`)
        REFERENCES `product_attribute`
                   (`product_id`, `attribute_id`)
        ON DELETE RESTRICT,

    CONSTRAINT `vav_attribute_value_FK`
        FOREIGN KEY (`attribute_id`, `attribute_value_id`)
        REFERENCES `attribute_value` (`attribute_id`, `id`)
        ON DELETE RESTRICT

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_general_ci;


CREATE TABLE `product_image` (
    `id` bigint(20) NOT NULL AUTO_INCREMENT,
    `product_id` bigint(20) NOT NULL,
    `object_key` varchar(512)
        CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    `content_type` varchar(50) NOT NULL,
    `size_bytes` int(11) NOT NULL,
    `display_order` int(11) NOT NULL,
    `is_general` boolean NOT NULL DEFAULT TRUE,
    `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
    `updated_at` timestamp DEFAULT NULL ON UPDATE current_timestamp(),
    `created_by` bigint(20) DEFAULT NULL,
    `updated_by` bigint(20) DEFAULT NULL,

    PRIMARY KEY (`id`),

    UNIQUE KEY `product_image_object_key_unique`
        (`object_key`),

    UNIQUE KEY `product_image_order_unique`
        (`product_id`, `display_order`),

    UNIQUE KEY `product_image_id_product_unique`
        (`id`, `product_id`),

    CONSTRAINT `product_image_order_check`
        CHECK (`display_order` > 0),

    CONSTRAINT `product_image_size_check`
        CHECK (`size_bytes` > 0),

    CONSTRAINT `product_image_product_FK`
        FOREIGN KEY (`product_id`)
        REFERENCES `product` (`id`) ON DELETE RESTRICT,

    CONSTRAINT `product_image_created_by_FK`
        FOREIGN KEY (`created_by`)
        REFERENCES `user` (`id`) ON DELETE SET NULL,

    CONSTRAINT `product_image_updated_by_FK`
        FOREIGN KEY (`updated_by`)
        REFERENCES `user` (`id`) ON DELETE SET NULL

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_general_ci;


CREATE TABLE `variant_image` (
    `variant_id` bigint(20) NOT NULL,
    `image_id` bigint(20) NOT NULL,
    `product_id` bigint(20) NOT NULL,
    `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
    `created_by` bigint(20) DEFAULT NULL,

    PRIMARY KEY (`variant_id`, `image_id`),

    KEY `variant_image_variant_product_idx`
        (`variant_id`, `product_id`),

    KEY `variant_image_image_product_idx`
        (`image_id`, `product_id`),

    CONSTRAINT `variant_image_variant_product_FK`
        FOREIGN KEY (`variant_id`, `product_id`)
        REFERENCES `product_variant` (`id`, `product_id`)
        ON DELETE CASCADE,

    CONSTRAINT `variant_image_image_product_FK`
        FOREIGN KEY (`image_id`, `product_id`)
        REFERENCES `product_image` (`id`, `product_id`)
        ON DELETE CASCADE,

    CONSTRAINT `variant_image_created_by_FK`
        FOREIGN KEY (`created_by`)
        REFERENCES `user` (`id`) ON DELETE SET NULL

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_general_ci;


CREATE TABLE `cart` (
    `id` bigint(20) NOT NULL AUTO_INCREMENT,
    `user_id` bigint(20) NOT NULL,
    `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
    `updated_at` timestamp DEFAULT NULL ON UPDATE current_timestamp(),
    PRIMARY KEY (`id`),
    UNIQUE KEY `cart_user_unique` (`user_id`),
    CONSTRAINT `cart_user_FK` FOREIGN KEY (`user_id`) REFERENCES `user` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;


CREATE TABLE `cart_item` (
    `id` bigint(20) NOT NULL AUTO_INCREMENT,
    `cart_id` bigint(20) NOT NULL,
    `variant_id` bigint(20) NOT NULL,
    `quantity` int(11) NOT NULL,
    `version` bigint(20) NOT NULL DEFAULT 0,
    `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
    `updated_at` timestamp DEFAULT NULL ON UPDATE current_timestamp(),

    PRIMARY KEY (`id`),

    UNIQUE KEY `cart_variant_unique`
        (`cart_id`, `variant_id`),

    KEY `cart_item_variant_idx`
        (`variant_id`),

    CONSTRAINT `cart_item_quantity_check`
        CHECK (`quantity` > 0),

    CONSTRAINT `cart_item_version_check`
        CHECK (`version` >= 0),

    CONSTRAINT `cart_item_cart_FK`
        FOREIGN KEY (`cart_id`)
        REFERENCES `cart` (`id`) ON DELETE CASCADE,

    CONSTRAINT `cart_item_variant_FK`
        FOREIGN KEY (`variant_id`)
        REFERENCES `product_variant` (`id`) ON DELETE RESTRICT

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_general_ci;


CREATE TABLE `order` (
    `id` bigint(20) NOT NULL AUTO_INCREMENT,
    `user_id` bigint(20) NOT NULL,
    `payment_reference` varchar(100)
        CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    `customer_email` varchar(100) NOT NULL,
    `total_amount` decimal(16,2) NOT NULL,
    `currency` char(3)
        CHARACTER SET ascii COLLATE ascii_bin
        NOT NULL DEFAULT 'COP',
    `status` varchar(20)
        CHARACTER SET ascii COLLATE ascii_bin
        NOT NULL DEFAULT 'PENDING_PAYMENT',
    `reservation_status` varchar(20)
        CHARACTER SET ascii COLLATE ascii_bin
        NOT NULL DEFAULT 'RESERVED',
    `expires_at` timestamp(3) NOT NULL,
    `paid_at` timestamp(3) NULL DEFAULT NULL,
    `created_at` timestamp(3) NOT NULL
        DEFAULT current_timestamp(3),
    `updated_at` timestamp(3) NULL DEFAULT NULL
        ON UPDATE current_timestamp(3),

    `pending_user_id` bigint(20)
        GENERATED ALWAYS AS (
            CASE
                WHEN `status` = 'PENDING_PAYMENT'
                    THEN `user_id`
                ELSE NULL
            END
        ) VIRTUAL,

    PRIMARY KEY (`id`),

    UNIQUE KEY `order_payment_reference_unique`
        (`payment_reference`),

    UNIQUE KEY `order_pending_user_unique`
        (`pending_user_id`),

    KEY `order_user_created_idx`
        (`user_id`, `created_at`),

    KEY `order_status_expiration_idx`
        (`status`, `expires_at`),

    KEY `order_created_idx`
        (`created_at`),

    CONSTRAINT `order_total_amount_check`
        CHECK (`total_amount` > 0),

    CONSTRAINT `order_currency_check`
        CHECK (`currency` = 'COP'),

    CONSTRAINT `order_status_check`
        CHECK (`status` IN (
            'PENDING_PAYMENT',
            'PAID',
            'PAYMENT_FAILED',
            'EXPIRED',
            'CANCELLED'
        )),

    CONSTRAINT `order_reservation_status_check`
        CHECK (`reservation_status` IN (
            'RESERVED',
            'CONSUMED',
            'RELEASED'
        )),

    CONSTRAINT `order_status_reservation_check`
        CHECK (
            (`status` = 'PENDING_PAYMENT'
                AND `reservation_status` = 'RESERVED')
            OR
            (`status` = 'PAID'
                AND `reservation_status` = 'CONSUMED')
            OR
            (`status` IN (
                'PAYMENT_FAILED',
                'EXPIRED',
                'CANCELLED'
            ) AND `reservation_status` = 'RELEASED')
        ),

    CONSTRAINT `order_paid_at_check`
        CHECK (
            (`status` = 'PAID' AND `paid_at` IS NOT NULL)
            OR
            (`status` <> 'PAID' AND `paid_at` IS NULL)
        ),

    CONSTRAINT `order_user_FK`
        FOREIGN KEY (`user_id`)
        REFERENCES `user` (`id`) ON DELETE RESTRICT

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_general_ci;


CREATE TABLE `order_item` (
    `id` bigint(20) NOT NULL AUTO_INCREMENT,
    `order_id` bigint(20) NOT NULL,
    `variant_id` bigint(20) NOT NULL,
    `product_name` varchar(255) NOT NULL,
    `sku` varchar(100) NOT NULL,
    `attributes_snapshot` JSON NOT NULL,
    `quantity` int(11) NOT NULL,
    `unit_price` decimal(10,2) NOT NULL,
    `source_cart_item_id` bigint(20) NOT NULL,
    `source_cart_item_version` bigint(20) NOT NULL,
    `created_at` timestamp(3) NOT NULL DEFAULT current_timestamp(3),

    PRIMARY KEY (`id`),

    UNIQUE KEY `order_item_variant_unique` (`order_id`, `variant_id`),

    KEY `order_item_variant_idx` (`variant_id`),

    CONSTRAINT `order_item_quantity_check`
        CHECK (`quantity` > 0),

    CONSTRAINT `order_item_price_check`
        CHECK (`unit_price` > 0),

    CONSTRAINT `order_item_attributes_check`
        CHECK (JSON_TYPE(`attributes_snapshot`) = 'ARRAY'),

    CONSTRAINT `order_item_source_version_check`
        CHECK (`source_cart_item_version` >= 0),

    CONSTRAINT `order_item_order_FK`
        FOREIGN KEY (`order_id`)
        REFERENCES `order` (`id`) ON DELETE RESTRICT,

    CONSTRAINT `order_item_variant_FK`
        FOREIGN KEY (`variant_id`)
        REFERENCES `product_variant` (`id`) ON DELETE RESTRICT

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_general_ci;


CREATE TABLE `payment` (
    `id` bigint(20) NOT NULL AUTO_INCREMENT,
    `order_id` bigint(20) NOT NULL,
    `provider` varchar(20)
        CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'WOMPI',
    `environment` varchar(20)
        CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    `provider_transaction_id` varchar(100)
        CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    `provider_reference` varchar(100)
        CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    `amount` decimal(16,2) NOT NULL,
    `currency` char(3)
        CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    `status` varchar(20)
        CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    `payment_method` varchar(50) DEFAULT NULL,
    `finalized_at` timestamp(3) NULL DEFAULT NULL,
    `confirmed_at` timestamp(3) NULL DEFAULT NULL,
    `created_at` timestamp(3) NOT NULL DEFAULT current_timestamp(3),
    `updated_at` timestamp(3) NULL DEFAULT NULL
        ON UPDATE current_timestamp(3),

    `confirmed_order_id` bigint(20)
        GENERATED ALWAYS AS (
            CASE
                WHEN `confirmed_at` IS NOT NULL THEN `order_id`
                ELSE NULL
            END
        ) VIRTUAL,

    PRIMARY KEY (`id`),

    UNIQUE KEY `payment_transaction_unique`
        (`provider`, `environment`, `provider_transaction_id`),

    UNIQUE KEY `payment_confirmed_order_unique` (`confirmed_order_id`),

    KEY `payment_order_idx` (`order_id`),

    KEY `payment_status_updated_idx` (`status`, `updated_at`),

    CONSTRAINT `payment_provider_check`
        CHECK (`provider` = 'WOMPI'),

    CONSTRAINT `payment_environment_check`
        CHECK (`environment` IN ('SANDBOX', 'PRODUCTION')),

    CONSTRAINT `payment_amount_check`
        CHECK (`amount` >= 0),

    CONSTRAINT `payment_status_check`
        CHECK (`status` IN (
            'PENDING', 'APPROVED', 'DECLINED', 'VOIDED', 'ERROR'
        )),

    CONSTRAINT `payment_order_FK`
        FOREIGN KEY (`order_id`)
        REFERENCES `order` (`id`) ON DELETE RESTRICT

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_general_ci;


CREATE TABLE `order_address` (
    `order_id` bigint(20) NOT NULL,
    `recipient_name` varchar(100) NOT NULL,
    `recipient_phone` varchar(16) NOT NULL,
    `department` varchar(100) NOT NULL,
    `city` varchar(100) NOT NULL,
    `address_line_1` varchar(255) NOT NULL,
    `address_line_2` varchar(255) DEFAULT NULL,
    `postal_code` varchar(10) DEFAULT NULL,
    `country_code` char(2)
        CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'CO',

    PRIMARY KEY (`order_id`),

    CONSTRAINT `order_address_country_check`
        CHECK (`country_code` = 'CO'),

    CONSTRAINT `order_address_order_FK`
        FOREIGN KEY (`order_id`)
        REFERENCES `order` (`id`) ON DELETE RESTRICT

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_general_ci;


CREATE TABLE `payment_incident` (
    `id` bigint(20) NOT NULL AUTO_INCREMENT,
    `order_id` bigint(20) DEFAULT NULL,
    `provider` varchar(20)
        CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'WOMPI',
    `environment` varchar(20)
        CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    `provider_transaction_id` varchar(100)
        CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
    `provider_reference` varchar(100)
        CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
    `incident_key` char(64)
        CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    `incident_type` varchar(40)
        CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    `description` text NOT NULL,
    `evidence` text DEFAULT NULL,
    `status` varchar(20)
        CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'OPEN',
    `resolution_notes` text DEFAULT NULL,
    `resolution_evidence` text DEFAULT NULL,
    `resolved_by` bigint(20) DEFAULT NULL,
    `resolved_at` timestamp(3) NULL DEFAULT NULL,
    `created_at` timestamp(3) NOT NULL DEFAULT current_timestamp(3),
    `updated_at` timestamp(3) NULL DEFAULT NULL
        ON UPDATE current_timestamp(3),

    PRIMARY KEY (`id`),

    UNIQUE KEY `payment_incident_key_unique` (`incident_key`),

    KEY `payment_incident_order_status_idx` (`order_id`, `status`),

    KEY `payment_incident_status_created_idx` (`status`, `created_at`),

    KEY `payment_incident_transaction_idx`
        (`provider`, `environment`, `provider_transaction_id`),

    CONSTRAINT `payment_incident_provider_check`
        CHECK (`provider` = 'WOMPI'),

    CONSTRAINT `payment_incident_environment_check`
        CHECK (`environment` IN ('SANDBOX', 'PRODUCTION')),

    CONSTRAINT `payment_incident_type_check`
        CHECK (`incident_type` IN (
            'UNKNOWN_REFERENCE',
            'REFERENCE_MISMATCH',
            'AMOUNT_MISMATCH',
            'CURRENCY_MISMATCH',
            'DUPLICATE_PAYMENT',
            'LATE_APPROVAL',
            'PAYMENT_VOIDED_AFTER_CONFIRMATION',
            'UNKNOWN_PAYMENT_RESULT',
            'OTHER'
        )),

    CONSTRAINT `payment_incident_status_check`
        CHECK (`status` IN ('OPEN', 'RESOLVED')),

    CONSTRAINT `payment_incident_resolution_check`
        CHECK (
            (`status` = 'OPEN'
                AND `resolved_by` IS NULL
                AND `resolved_at` IS NULL)
            OR
            (`status` = 'RESOLVED'
                AND `resolved_by` IS NOT NULL
                AND `resolved_at` IS NOT NULL
                AND `resolution_notes` IS NOT NULL
                AND `resolution_evidence` IS NOT NULL)
        ),

    CONSTRAINT `payment_incident_order_FK`
        FOREIGN KEY (`order_id`)
        REFERENCES `order` (`id`) ON DELETE RESTRICT,

    CONSTRAINT `payment_incident_resolved_by_FK`
        FOREIGN KEY (`resolved_by`)
        REFERENCES `user` (`id`) ON DELETE RESTRICT

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_general_ci;


CREATE TABLE `support_ticket` (
    `id` bigint(20) NOT NULL AUTO_INCREMENT,
    `user_id` bigint(20) NOT NULL,
    `order_id` bigint(20) DEFAULT NULL,
    `category` varchar(30)
        CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    `subject` varchar(200) NOT NULL,
    `message` text NOT NULL,
    `status` varchar(20)
        CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'OPEN',
    `assigned_to` bigint(20) DEFAULT NULL,
    `assigned_at` timestamp(3) NULL DEFAULT NULL,
    `resolved_at` timestamp(3) NULL DEFAULT NULL,
    `closed_at` timestamp(3) NULL DEFAULT NULL,
    `created_at` timestamp(3) NOT NULL DEFAULT current_timestamp(3),
    `updated_at` timestamp(3) NULL DEFAULT NULL
        ON UPDATE current_timestamp(3),
    `updated_by` bigint(20) DEFAULT NULL,

    PRIMARY KEY (`id`),

    KEY `ticket_user_created_idx` (`user_id`, `created_at`),
    KEY `ticket_order_idx` (`order_id`),
    KEY `ticket_assigned_status_idx` (`assigned_to`, `status`),
    KEY `ticket_status_created_idx` (`status`, `created_at`),
    KEY `ticket_created_idx` (`created_at`),

    CONSTRAINT `support_ticket_category_check`
        CHECK (`category` IN ('ORDER_ISSUE', 'PAYMENT_ISSUE', 'ACCOUNT_ISSUE')),

    CONSTRAINT `support_ticket_category_order_check`
        CHECK (`category` = 'ACCOUNT_ISSUE' OR `order_id` IS NOT NULL),

    CONSTRAINT `support_ticket_subject_check`
        CHECK (CHAR_LENGTH(TRIM(`subject`)) BETWEEN 1 AND 200),

    CONSTRAINT `support_ticket_message_check`
        CHECK (CHAR_LENGTH(TRIM(`message`)) BETWEEN 1 AND 2000
            AND CHAR_LENGTH(`message`) <= 2000),

    CONSTRAINT `support_ticket_status_check`
        CHECK (`status` IN ('OPEN', 'IN_PROGRESS', 'RESOLVED', 'CLOSED')),

    CONSTRAINT `support_ticket_lifecycle_check`
        CHECK (
            (`status` = 'OPEN'
                AND `assigned_to` IS NULL
                AND `assigned_at` IS NULL
                AND `resolved_at` IS NULL
                AND `closed_at` IS NULL)
            OR
            (`status` = 'IN_PROGRESS'
                AND `assigned_to` IS NOT NULL
                AND `assigned_at` IS NOT NULL
                AND `resolved_at` IS NULL
                AND `closed_at` IS NULL)
            OR
            (`status` = 'RESOLVED'
                AND `assigned_to` IS NOT NULL
                AND `assigned_at` IS NOT NULL
                AND `resolved_at` IS NOT NULL
                AND `closed_at` IS NULL)
            OR
            (`status` = 'CLOSED'
                AND `assigned_to` IS NOT NULL
                AND `assigned_at` IS NOT NULL
                AND `resolved_at` IS NOT NULL
                AND `closed_at` IS NOT NULL
                AND `closed_at` >= `resolved_at`)
        ),

    CONSTRAINT `ticket_user_FK`
        FOREIGN KEY (`user_id`)
        REFERENCES `user` (`id`) ON DELETE RESTRICT,

    CONSTRAINT `ticket_order_FK`
        FOREIGN KEY (`order_id`)
        REFERENCES `order` (`id`) ON DELETE RESTRICT,

    CONSTRAINT `ticket_assigned_FK`
        FOREIGN KEY (`assigned_to`)
        REFERENCES `user` (`id`) ON DELETE RESTRICT,

    CONSTRAINT `ticket_updated_by_FK`
        FOREIGN KEY (`updated_by`)
        REFERENCES `user` (`id`) ON DELETE SET NULL

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_general_ci;


CREATE TABLE `support_ticket_reply` (
    `id` bigint(20) NOT NULL AUTO_INCREMENT,
    `ticket_id` bigint(20) NOT NULL,
    `author_id` bigint(20) NOT NULL,
    `is_admin_reply` boolean NOT NULL DEFAULT FALSE,
    `message` text NOT NULL,
    `created_at` timestamp(3) NOT NULL DEFAULT current_timestamp(3),

    PRIMARY KEY (`id`),

    KEY `support_reply_ticket_created_idx` (`ticket_id`, `created_at`, `id`),
    KEY `reply_author_idx` (`author_id`),

    CONSTRAINT `support_reply_admin_flag_check`
        CHECK (`is_admin_reply` IN (FALSE, TRUE)),

    CONSTRAINT `support_reply_message_check`
        CHECK (CHAR_LENGTH(TRIM(`message`)) BETWEEN 1 AND 2000
            AND CHAR_LENGTH(`message`) <= 2000),

    CONSTRAINT `reply_ticket_FK`
        FOREIGN KEY (`ticket_id`)
        REFERENCES `support_ticket` (`id`) ON DELETE RESTRICT,

    CONSTRAINT `reply_author_FK`
        FOREIGN KEY (`author_id`)
        REFERENCES `user` (`id`) ON DELETE RESTRICT

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_general_ci;


CREATE TABLE `notification` (
    `id` bigint(20) NOT NULL AUTO_INCREMENT,
    `order_id` bigint(20) DEFAULT NULL,
    `support_ticket_id` bigint(20) DEFAULT NULL,
    `event_key` varchar(128)
        CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    `type` varchar(30)
        CHARACTER SET ascii COLLATE ascii_bin
        NOT NULL,
    `recipient_email` varchar(100) NOT NULL,
    `status` varchar(20)
        CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'PENDING',
    `attempt_count` int(11) NOT NULL DEFAULT 0,
    `next_attempt_at` timestamp(3) NULL DEFAULT current_timestamp(3),
    `lease_expires_at` timestamp(3) NULL DEFAULT NULL,
    `claim_token` char(36)
        CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
    `last_error` varchar(1000) DEFAULT NULL,
    `sent_at` timestamp(3) NULL DEFAULT NULL,
    `created_at` timestamp(3) NOT NULL DEFAULT current_timestamp(3),
    `updated_at` timestamp(3) NULL DEFAULT NULL
        ON UPDATE current_timestamp(3),

    PRIMARY KEY (`id`),

    UNIQUE KEY `notification_order_type_unique` (`order_id`, `type`),

    UNIQUE KEY `notification_event_key_unique` (`event_key`),

    KEY `notification_ticket_idx` (`support_ticket_id`),

    KEY `notification_status_attempt_idx` (`status`, `next_attempt_at`),

    KEY `notification_status_lease_idx` (`status`, `lease_expires_at`),

    CONSTRAINT `notification_type_check`
        CHECK (`type` IN (
            'ORDER_CONFIRMATION',
            'TICKET_CREATED',
            'TICKET_CUSTOMER_REPLY',
            'TICKET_ADMIN_REPLY',
            'TICKET_RESOLVED',
            'TICKET_CLOSED'
        )),

    CONSTRAINT `notification_source_check`
        CHECK (
            (`type` = 'ORDER_CONFIRMATION'
                AND `order_id` IS NOT NULL
                AND `support_ticket_id` IS NULL)
            OR
            (`type` IN (
                'TICKET_CREATED', 'TICKET_CUSTOMER_REPLY', 'TICKET_ADMIN_REPLY',
                'TICKET_RESOLVED', 'TICKET_CLOSED'
            ) AND `order_id` IS NULL
                AND `support_ticket_id` IS NOT NULL)
        ),

    CONSTRAINT `notification_attempt_count_check`
        CHECK (`attempt_count` >= 0),

    CONSTRAINT `notification_status_check`
        CHECK (`status` IN ('PENDING', 'PROCESSING', 'SENT', 'FAILED')),

    CONSTRAINT `notification_lifecycle_check`
        CHECK (
            (`status` = 'PENDING'
                AND `next_attempt_at` IS NOT NULL
                AND `lease_expires_at` IS NULL
                AND `claim_token` IS NULL
                AND `sent_at` IS NULL)
            OR
            (`status` = 'PROCESSING'
                AND `next_attempt_at` IS NULL
                AND `lease_expires_at` IS NOT NULL
                AND `claim_token` IS NOT NULL
                AND `sent_at` IS NULL)
            OR
            (`status` = 'SENT'
                AND `next_attempt_at` IS NULL
                AND `lease_expires_at` IS NULL
                AND `claim_token` IS NULL
                AND `sent_at` IS NOT NULL)
            OR
            (`status` = 'FAILED'
                AND `next_attempt_at` IS NULL
                AND `lease_expires_at` IS NULL
                AND `claim_token` IS NULL
                AND `sent_at` IS NULL)
        ),

    CONSTRAINT `notification_order_FK`
        FOREIGN KEY (`order_id`)
        REFERENCES `order` (`id`) ON DELETE RESTRICT,

    CONSTRAINT `notification_ticket_FK`
        FOREIGN KEY (`support_ticket_id`)
        REFERENCES `support_ticket` (`id`) ON DELETE RESTRICT

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_general_ci;
