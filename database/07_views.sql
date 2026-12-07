-- ============================================================
-- CV10 - XAY DUNG VIEW VA MATERIALIZED VIEW
-- De tai DT08: Chot diem va xet hoc bong
-- He quan tri CSDL: PostgreSQL 18
-- Schema: quan_ly_sinh_vien
-- Nguoi thuc hien VIEW: Le Thi A Na
-- ============================================================

BEGIN;

SET LOCAL search_path TO quan_ly_sinh_vien, pg_catalog;

-- ============================================================
-- 1. VIEW KET QUA HOC TAP TONG HOP
-- Nguoi thuc hien: Le Thi A Na
-- ============================================================

CREATE OR REPLACE VIEW v_ket_qua_hoc_tap_tong_hop AS
SELECT
    sv.ma_sv,
    sv.ho_ten,
    l.ma_lop,
    l.ten_lop,
    hk.ma_hk,
    hk.ten_hk,
    hk.nam_hoc,
    kq.tong_tin_chi_dang_ky,
    kq.tong_tin_chi_dat,
    kq.so_mon_khong_dat,
    kq.diem_tb_he_10,
    kq.diem_tb_he_4,
    kq.trang_thai_chot,
    kq.ngay_chot,
    kq.nguoi_chot
FROM ket_qua_hoc_ky AS kq
JOIN sinh_vien AS sv
    ON kq.ma_sv = sv.ma_sv
JOIN lop AS l
    ON sv.ma_lop = l.ma_lop
JOIN hoc_ky AS hk
    ON kq.ma_hk = hk.ma_hk;

COMMENT ON VIEW v_ket_qua_hoc_tap_tong_hop IS
    'Hien thi ket qua hoc tap tong hop cua sinh vien theo hoc ky';

-- ============================================================
-- 2. MATERIALIZED VIEW
-- Nguoi thuc hien: Ho Duong Thanh Viet
-- Cho tich hop sau khi hoan thanh.
-- ============================================================

COMMIT;