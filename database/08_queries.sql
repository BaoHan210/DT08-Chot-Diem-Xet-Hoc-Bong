
-- ============================================================
-- CV10 - XAY DUNG VA HOAN THIEN 12 TRUY VAN NGHIEP VU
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

-- ============================================================
-- Q07. SINH VIEN CO GPA CAO HON TRUNG BINH HOC KY
-- Ky thuat: Truy van con (Subquery)
-- ============================================================

SELECT
    kq.ma_sv,
    sv.ho_ten,
    kq.ma_hk,
    kq.diem_tb_he_4
FROM ket_qua_hoc_ky AS kq
JOIN sinh_vien AS sv
    ON kq.ma_sv = sv.ma_sv
WHERE kq.trang_thai_chot = 'DA_CHOT'
    AND kq.diem_tb_he_4 > (
        SELECT AVG(kq2.diem_tb_he_4)
        FROM ket_qua_hoc_ky AS kq2
        WHERE kq2.ma_hk = kq.ma_hk
            AND kq2.trang_thai_chot = 'DA_CHOT'
    )
ORDER BY kq.ma_hk, kq.diem_tb_he_4 DESC, kq.ma_sv;


-- ============================================================
-- Q08. SINH VIEN CO TU HAI DANG KY HOC PHAN TRO LEN
-- Ky thuat: GROUP BY va HAVING
-- ============================================================

SELECT
    sv.ma_sv,
    sv.ho_ten,
    lhp.ma_hk,
    COUNT(*) AS so_hoc_phan_dang_ky
FROM sinh_vien AS sv
JOIN dang_ky_hoc_phan AS dk
    ON sv.ma_sv = dk.ma_sv
JOIN lop_hoc_phan AS lhp
    ON dk.ma_lop_hp = lhp.ma_lop_hp
WHERE dk.trang_thai = 'DA_DANG_KY'
GROUP BY sv.ma_sv, sv.ho_ten, lhp.ma_hk
HAVING COUNT(*) >= 2
ORDER BY lhp.ma_hk, so_hoc_phan_dang_ky DESC, sv.ma_sv;


-- ============================================================
-- Q09. SINH VIEN DANG KY HOC PHAN O HK01 HOAC HK02
-- Ky thuat: UNION
-- ============================================================

SELECT dk.ma_sv
FROM dang_ky_hoc_phan AS dk
JOIN lop_hoc_phan AS lhp
    ON dk.ma_lop_hp = lhp.ma_lop_hp
WHERE lhp.ma_hk = 'HK01'
    AND dk.trang_thai = 'DA_DANG_KY'

UNION

SELECT dk.ma_sv
FROM dang_ky_hoc_phan AS dk
JOIN lop_hoc_phan AS lhp
    ON dk.ma_lop_hp = lhp.ma_lop_hp
WHERE lhp.ma_hk = 'HK02'
    AND dk.trang_thai = 'DA_DANG_KY'

ORDER BY ma_sv;


-- ============================================================
-- Q10. SINH VIEN DANG KY HOC PHAN O CA HK01 VA HK02
-- Ky thuat: INTERSECT
-- ============================================================

SELECT dk.ma_sv
FROM dang_ky_hoc_phan AS dk
JOIN lop_hoc_phan AS lhp
    ON dk.ma_lop_hp = lhp.ma_lop_hp
WHERE lhp.ma_hk = 'HK01'
    AND dk.trang_thai = 'DA_DANG_KY'

INTERSECT

SELECT dk.ma_sv
FROM dang_ky_hoc_phan AS dk
JOIN lop_hoc_phan AS lhp
    ON dk.ma_lop_hp = lhp.ma_lop_hp
WHERE lhp.ma_hk = 'HK02'
    AND dk.trang_thai = 'DA_DANG_KY'

ORDER BY ma_sv;


-- ============================================================
-- Q11. SINH VIEN DANG KY O HK01 NHUNG KHONG DANG KY O HK02
-- Ky thuat: EXCEPT
-- ============================================================

SELECT dk.ma_sv
FROM dang_ky_hoc_phan AS dk
JOIN lop_hoc_phan AS lhp
    ON dk.ma_lop_hp = lhp.ma_lop_hp
WHERE lhp.ma_hk = 'HK01'
    AND dk.trang_thai = 'DA_DANG_KY'

EXCEPT

SELECT dk.ma_sv
FROM dang_ky_hoc_phan AS dk
JOIN lop_hoc_phan AS lhp
    ON dk.ma_lop_hp = lhp.ma_lop_hp
WHERE lhp.ma_hk = 'HK02'
    AND dk.trang_thai = 'DA_DANG_KY'

ORDER BY ma_sv;


-- ============================================================
-- Q12. THONG KE TINH HINH DANG KY HOC PHAN THEO HOC KY
-- Ky thuat: CTE (Common Table Expression)
-- ============================================================

WITH thong_ke_dang_ky AS (
    SELECT
        lhp.ma_hk,
        COUNT(*) AS tong_luot_dang_ky,
        COUNT(*) FILTER (
            WHERE dk.trang_thai = 'DA_DANG_KY'
        ) AS so_dang_ky_hieu_luc,
        COUNT(*) FILTER (
            WHERE dk.trang_thai = 'DA_HUY'
        ) AS so_da_huy,
        COUNT(*) FILTER (
            WHERE dk.trang_thai = 'RUT_HOC_PHAN'
        ) AS so_da_rut
    FROM dang_ky_hoc_phan AS dk
    JOIN lop_hoc_phan AS lhp
        ON dk.ma_lop_hp = lhp.ma_lop_hp
    GROUP BY lhp.ma_hk
)
SELECT
    hk.ma_hk,
    hk.ten_hk,
    COALESCE(tk.tong_luot_dang_ky, 0) AS tong_luot_dang_ky,
    COALESCE(tk.so_dang_ky_hieu_luc, 0) AS so_dang_ky_hieu_luc,
    COALESCE(tk.so_da_huy, 0) AS so_da_huy,
    COALESCE(tk.so_da_rut, 0) AS so_da_rut
FROM hoc_ky AS hk
LEFT JOIN thong_ke_dang_ky AS tk
    ON hk.ma_hk = tk.ma_hk
ORDER BY hk.ngay_bat_dau;