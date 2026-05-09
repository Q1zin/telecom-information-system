-- Расширения PostgreSQL
CREATE EXTENSION IF NOT EXISTS citext;
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- Перечисления (enum типы)
CREATE TYPE pbx_type            AS ENUM ('city', 'dept', 'inst');
CREATE TYPE gender              AS ENUM ('M', 'F');
CREATE TYPE phone_type          AS ENUM ('main', 'parallel', 'twin');
CREATE TYPE number_status       AS ENUM ('free', 'reserved', 'active', 'disconnected');
CREATE TYPE line_state          AS ENUM ('active', 'intercity_blocked', 'fully_disconnected');
CREATE TYPE invoice_status      AS ENUM ('unpaid', 'partial', 'paid', 'overdue');
CREATE TYPE debt_type           AS ENUM ('subscription', 'intercity');
CREATE TYPE notification_kind   AS ENUM ('subscription_overdue', 'intercity_overdue');
CREATE TYPE disconnection_kind  AS ENUM ('full', 'intercity');
CREATE TYPE installation_status AS ENUM ('queued', 'in_review', 'installed', 'rejected', 'cancelled');
CREATE TYPE public_phone_kind   AS ENUM ('public', 'payphone');
CREATE TYPE payment_kind        AS ENUM ('subscription', 'intercity', 'connection', 'penalty');
