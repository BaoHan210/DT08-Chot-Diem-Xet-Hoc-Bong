-- =====================================================
-- TEP: 00_create_database.sql
-- DE TAI: DT08 - CHOT DIEM VA XET HOC BONG
-- HE QTCSDL: PostgreSQL 18
-- =====================================================

-- =====================================================
-- PHAN 1: TAO CO SO DU LIEU
-- Thuc hien khi ket noi vao database postgres
-- =====================================================

CREATE DATABASE quan_ly_sinh_vien
    WITH
    ENCODING = 'UTF8'
    TEMPLATE = template0;

-- =====================================================
-- PHAN 2: TAO SCHEMA
-- Thuc hien sau khi ket noi vao database
-- quan_ly_sinh_vien
-- =====================================================

CREATE SCHEMA IF NOT EXISTS quan_ly_sinh_vien;

-- =====================================================
-- PHAN 3: THIET LAP SCHEMA MAC DINH
-- =====================================================

SET search_path TO quan_ly_sinh_vien, public;
