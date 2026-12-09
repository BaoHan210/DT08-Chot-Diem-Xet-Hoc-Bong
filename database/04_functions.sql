-- =========================================================
-- FUNCTION 1: TINH DIEM HOC PHAN THEO TRONG SO
-- Nguoi thuc hien: Han
-- =========================================================

CREATE OR REPLACE FUNCTION quan_ly_sinh_vien.fn_tinh_diem_hoc_phan(
    p_ma_lop_hp VARCHAR,
    p_diem_chuyen_can NUMERIC,
    p_diem_giua_ky NUMERIC,
    p_diem_cuoi_ky NUMERIC
)
RETURNS NUMERIC(3,1)
LANGUAGE plpgsql
STABLE
SET search_path TO pg_catalog, quan_ly_sinh_vien
AS $$
DECLARE
    v_trong_so_chuyen_can NUMERIC(5,2);
    v_trong_so_giua_ky NUMERIC(5,2);
    v_trong_so_cuoi_ky NUMERIC(5,2);
    v_diem NUMERIC;
BEGIN
    -- Kiem tra ma lop hoc phan
    IF p_ma_lop_hp IS NULL OR BTRIM(p_ma_lop_hp) = '' THEN
        RAISE EXCEPTION 'Ma lop hoc phan khong duoc de trong.';
    END IF;

    -- Kiem tra diem thanh phan
    IF p_diem_chuyen_can IS NULL
       OR p_diem_giua_ky IS NULL
       OR p_diem_cuoi_ky IS NULL THEN
        RAISE EXCEPTION 'Diem thanh phan khong duoc de trong.';
    END IF;

    IF p_diem_chuyen_can NOT BETWEEN 0 AND 10
       OR p_diem_giua_ky NOT BETWEEN 0 AND 10
       OR p_diem_cuoi_ky NOT BETWEEN 0 AND 10 THEN
        RAISE EXCEPTION 'Diem thanh phan phai nam trong khoang tu 0 den 10.';
    END IF;

    -- Lay trong so tu lop hoc phan
    SELECT
        lhp.trong_so_chuyen_can,
        lhp.trong_so_giua_ky,
        lhp.trong_so_cuoi_ky
    INTO
        v_trong_so_chuyen_can,
        v_trong_so_giua_ky,
        v_trong_so_cuoi_ky
    FROM lop_hoc_phan AS lhp
    WHERE lhp.ma_lop_hp = p_ma_lop_hp;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Khong tim thay lop hoc phan %.', p_ma_lop_hp;
    END IF;

    -- Tinh diem va lam tron 1 chu so thap phan
    v_diem := (
        p_diem_chuyen_can * v_trong_so_chuyen_can
        + p_diem_giua_ky * v_trong_so_giua_ky
        + p_diem_cuoi_ky * v_trong_so_cuoi_ky
    ) / 100;

    RETURN ROUND(v_diem, 1);
END;
$$;
