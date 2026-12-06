-- CV08 - Tạo 11 chỉ mục bổ sung trên PostgreSQL 18.
-- Chạy sau 01_schema.sql trên cùng cơ sở dữ liệu.
-- ma_hk đứng đầu chỉ mục xếp hạng, vì vậy bỏ idx_kqhk_ma_hk
-- để giữ đúng 11 chỉ mục bổ sung và tổng cộng 27 chỉ mục.
BEGIN;

SET LOCAL search_path TO quan_ly_sinh_vien, pg_catalog;

CREATE INDEX idx_sinh_vien_ma_lop
    ON sinh_vien (ma_lop);

CREATE INDEX idx_lhp_ma_mh
    ON lop_hoc_phan (ma_mh);

CREATE INDEX idx_lhp_ma_hk
    ON lop_hoc_phan (ma_hk);

CREATE INDEX idx_dkhp_ma_lop_hp
    ON dang_ky_hoc_phan (ma_lop_hp);

CREATE INDEX idx_dkhp_ma_sv_trang_thai
    ON dang_ky_hoc_phan (ma_sv, trang_thai);

CREATE INDEX idx_dkhp_diem_chu
    ON dang_ky_hoc_phan (diem_chu);

CREATE INDEX idx_lsdc_ma_dk
    ON lich_su_dieu_chinh_diem (ma_dk);

CREATE INDEX idx_lsdc_ma_kq_hk
    ON lich_su_dieu_chinh_diem (ma_kq_hk);

CREATE INDEX idx_dxh_b_ma_hk
    ON dot_xet_hoc_bong (ma_hk);

CREATE INDEX idx_kqxh_b_ma_sv
    ON ket_qua_xet_hoc_bong (ma_sv);

CREATE INDEX dx_kqhk_xep_hang_hoc_bong
    ON ket_qua_hoc_ky (ma_hk, diem_tb_he_4 DESC, diem_tb_he_10 DESC, tong_tin_chi_dat DESC, ma_sv ASC);

COMMIT;
