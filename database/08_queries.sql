
-- ============================================================
-- CV10 - XAY DUNG 6 TRUY VAN NGHIEP VU
-- De tai DT08: Chot diem va xet hoc bong
-- Nguoi thuc hien: Le Thi A Na
-- He quan tri CSDL: PostgreSQL 18
-- ============================================================

SET search_path TO quan_ly_sinh_vien, pg_catalog;

-- ============================================================
-- Q01. DANH SACH SINH VIEN THEO LOP
-- ============================================================

SELECT
    sv.ma_sv,
    sv.ho_ten,
    sv.ngay_sinh,
    sv.gioi_tinh,
    sv.email,
    l.ma_lop,
    l.ten_lop,
    l.nganh_hoc,
    sv.trang_thai
FROM sinh_vien AS sv
JOIN lop AS l
    ON sv.ma_lop = l.ma_lop
WHERE l.ma_lop = 'L01'
ORDER BY sv.ma_sv;


-- ============================================================
-- Q02. DANH SACH LOP HOC PHAN THEO HOC KY
-- ============================================================

SELECT
    lhp.ma_lop_hp,
    mh.ma_mh,
    mh.ten_mh,
    mh.so_tin_chi,
    hk.ma_hk,
    hk.ten_hk,
    hk.nam_hoc,
    lhp.ten_giang_vien,
    lhp.si_so_toi_da,
    lhp.trang_thai
FROM lop_hoc_phan AS lhp
JOIN mon_hoc AS mh
    ON lhp.ma_mh = mh.ma_mh
JOIN hoc_ky AS hk
    ON lhp.ma_hk = hk.ma_hk
WHERE hk.ma_hk = 'HK01'
ORDER BY lhp.ma_lop_hp;


-- ============================================================
-- Q03. KET QUA HOC TAP CUA MOT SINH VIEN
-- ============================================================

SELECT
    sv.ma_sv,
    sv.ho_ten,
    hk.ma_hk,
    hk.ten_hk,
    mh.ma_mh,
    mh.ten_mh,
    mh.so_tin_chi,
    mh.tinh_diem_tb,
    dk.loai_dang_ky,
    dk.diem_chuyen_can,
    dk.diem_giua_ky,
    dk.diem_cuoi_ky,
    dk.diem_hoc_phan,
    dk.diem_chu,
    dk.diem_he_4,
    dk.dat,
    dk.da_chot_diem
FROM dang_ky_hoc_phan AS dk
JOIN sinh_vien AS sv
    ON dk.ma_sv = sv.ma_sv
JOIN lop_hoc_phan AS lhp
    ON dk.ma_lop_hp = lhp.ma_lop_hp
JOIN mon_hoc AS mh
    ON lhp.ma_mh = mh.ma_mh
JOIN hoc_ky AS hk
    ON lhp.ma_hk = hk.ma_hk
WHERE sv.ma_sv = 'SV001'
    AND dk.trang_thai = 'DA_DANG_KY'
ORDER BY hk.ngay_bat_dau, mh.ma_mh;


-- ============================================================
-- Q04. THONG KE DIEM VA SO TIN CHI THEO HOC KY
-- ============================================================

SELECT
    hk.ma_hk,
    hk.ten_hk,
    hk.nam_hoc,
    COUNT(kq.ma_kq_hk) AS so_sinh_vien,
    COALESCE(
        SUM(kq.tong_tin_chi_dang_ky), 0
    ) AS tong_tin_chi_dang_ky,
    COALESCE(
        SUM(kq.tong_tin_chi_dat), 0
    ) AS tong_tin_chi_dat,
    COALESCE(
        SUM(kq.so_mon_khong_dat), 0
    ) AS tong_mon_khong_dat,
    ROUND(AVG(kq.diem_tb_he_10), 2)
        AS diem_tb_he_10,
    ROUND(AVG(kq.diem_tb_he_4), 2)
        AS diem_tb_he_4
FROM hoc_ky AS hk
LEFT JOIN ket_qua_hoc_ky AS kq
    ON hk.ma_hk = kq.ma_hk
    AND kq.trang_thai_chot = 'DA_CHOT'
GROUP BY
    hk.ma_hk,
    hk.ten_hk,
    hk.nam_hoc,
    hk.ngay_bat_dau
ORDER BY hk.ngay_bat_dau;


-- ============================================================
-- Q05. DANH SACH SINH VIEN KHONG DAT HOC PHAN
-- ============================================================

SELECT
    sv.ma_sv,
    sv.ho_ten,
    hk.ma_hk,
    hk.ten_hk,
    mh.ma_mh,
    mh.ten_mh,
    mh.so_tin_chi,
    dk.loai_dang_ky,
    dk.diem_hoc_phan,
    dk.diem_chu,
    dk.diem_he_4,
    dk.dat
FROM dang_ky_hoc_phan AS dk
JOIN sinh_vien AS sv
    ON dk.ma_sv = sv.ma_sv
JOIN lop_hoc_phan AS lhp
    ON dk.ma_lop_hp = lhp.ma_lop_hp
JOIN mon_hoc AS mh
    ON lhp.ma_mh = mh.ma_mh
JOIN hoc_ky AS hk
    ON lhp.ma_hk = hk.ma_hk
WHERE dk.trang_thai = 'DA_DANG_KY'
    AND dk.dat = FALSE
    AND dk.da_chot_diem = TRUE
    AND mh.tinh_diem_tb = TRUE
ORDER BY
    hk.ngay_bat_dau,
    sv.ma_sv,
    mh.ma_mh;


-- ============================================================
-- Q06. DANH SACH VA THU HANG XET HOC BONG
-- ============================================================

SELECT
    dx.ma_dot_xet,
    dx.ma_hk,
    sv.ma_sv,
    sv.ho_ten,
    kq.diem_tb_he_4,
    kq.diem_tb_he_10,
    kq.tong_tin_chi_dat,

    ROW_NUMBER() OVER (
        PARTITION BY dx.ma_dot_xet
        ORDER BY
            kq.diem_tb_he_4 DESC,
            kq.diem_tb_he_10 DESC,
            kq.tong_tin_chi_dat DESC,
            kq.ma_sv ASC
    ) AS thu_hang,

    kq.dat_hoc_bong,
    kq.loai_hoc_bong
FROM ket_qua_xet_hoc_bong AS kq
JOIN dot_xet_hoc_bong AS dx
    ON kq.ma_dot_xet = dx.ma_dot_xet
JOIN sinh_vien AS sv
    ON kq.ma_sv = sv.ma_sv
ORDER BY dx.ma_dot_xet, thu_hang;
