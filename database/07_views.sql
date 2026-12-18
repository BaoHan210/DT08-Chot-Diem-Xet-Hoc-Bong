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
-- ============================================================
CREATE MATERIALIZED VIEW mv_thong_ke_xet_hoc_bong_hk AS
SELECT
    kq.ma_hk,
    hk.ten_hk,
    hk.nam_hoc,
    sv.ma_sv,
    sv.ho_ten,
    l.ma_lop,
    l.ten_lop,
    sv.trang_thai AS trang_thai_sv,
    kq.trang_thai_chot,
    kq.tong_tin_chi_dang_ky,
    kq.tong_tin_chi_dat,
    kq.so_mon_khong_dat,
    kq.diem_tb_he_10,
    kq.diem_tb_he_4,
    CASE
        WHEN kq.diem_tb_he_4 >= 3.60 THEN 'XUAT_SAC'
        WHEN kq.diem_tb_he_4 >= 3.20 THEN 'GIOI'
        ELSE NULL
    END AS loai_hoc_bong_du_kien
FROM ket_qua_hoc_ky AS kq
JOIN sinh_vien AS sv
    ON kq.ma_sv = sv.ma_sv
JOIN lop AS l
    ON sv.ma_lop = l.ma_lop
JOIN hoc_ky AS hk
    ON kq.ma_hk = hk.ma_hk
WHERE kq.trang_thai_chot = 'DA_CHOT'
  AND kq.diem_tb_he_4 IS NOT NULL
  AND kq.diem_tb_he_10 IS NOT NULL
WITH DATA;

CREATE UNIQUE INDEX uidx_mv_tk_hb_hk_sv
    ON mv_thong_ke_xet_hoc_bong_hk (ma_hk, ma_sv);

CREATE INDEX idx_mv_tk_hb_xep_hang
    ON mv_thong_ke_xet_hoc_bong_hk (
        ma_hk,
        diem_tb_he_4 DESC,
        diem_tb_he_10 DESC,
        tong_tin_chi_dat DESC,
        ma_sv ASC
    );

COMMENT ON MATERIALIZED VIEW mv_thong_ke_xet_hoc_bong_hk IS
    'Tong hop ket qua hoc ky da chot phuc vu thong ke va xet hoc bong';
COMMIT;

-- ============================================================
-- HUONG DAN SU DUNG MATERIALIZED VIEW
-- ============================================================
-- VIEW thuong phan anh du lieu hien tai tu cac bang goc.
-- MATERIALIZED VIEW luu du lieu tai thoi diem lam moi.
-- Sau khi chot hoc ky hoac dieu chinh diem, can thuc hien:
--
-- REFRESH MATERIALIZED VIEW
--     quan_ly_sinh_vien.mv_thong_ke_xet_hoc_bong_hk;
--
-- Loai hoc bong du kien chi phuc vu thong ke theo GPA.
-- Ket qua xet hoc bong chinh thuc do sp_xet_hoc_bong xu ly
-- theo trang thai sinh vien va tieu chi cua tung dot xet.