-- =========================================================
-- FUNCTION 1: TINH DIEM HOC PHAN THEO TRONG SO
-- Nguoi thuc hien: Han
-- =========================================================

-- Tac gia: Phan Thi Bao Han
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


-- CV12 - Nguyen Thi Trinh
-- Function quy doi diem he 10 sang diem chu va he 4.

-- Tac gia: Nguyen Thi Trinh
CREATE OR REPLACE FUNCTION quan_ly_sinh_vien.fn_quy_doi_diem(
    p_diem_hoc_phan NUMERIC
)
RETURNS TABLE (
    diem_chu VARCHAR(2),
    diem_he_4 NUMERIC(2,1),
    xep_loai VARCHAR(20),
    dat BOOLEAN
)
LANGUAGE plpgsql
STABLE
SET search_path TO pg_catalog, quan_ly_sinh_vien
AS $$
DECLARE
    v_diem NUMERIC;
BEGIN
    -- Kiem tra diem dau vao
    IF p_diem_hoc_phan IS NULL THEN
        RAISE EXCEPTION 'Diem hoc phan khong duoc de trong.';
    END IF;

    IF p_diem_hoc_phan NOT BETWEEN 0 AND 10 THEN
        RAISE EXCEPTION 'Diem hoc phan phai nam trong khoang tu 0 den 10.';
    END IF;

    -- Lam tron den 1 chu so thap phan
    v_diem := ROUND(p_diem_hoc_phan, 1);

    -- Tra cuu bang quy doi diem
    BEGIN
        SELECT
            q.diem_chu,
            q.diem_he_4,
            q.xep_loai,
            q.dat
        INTO STRICT
            diem_chu,
            diem_he_4,
            xep_loai,
            dat
        FROM bang_quy_doi_diem AS q
        WHERE v_diem BETWEEN q.diem_tu AND q.diem_den;

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE EXCEPTION
                'Khong tim thay muc quy doi cho diem %.', v_diem;

        WHEN TOO_MANY_ROWS THEN
            RAISE EXCEPTION
                'Bang quy doi bi chong lan tai diem %.', v_diem;
    END;

    RETURN NEXT;
END;
$$;
-- =========================================================
-- FUNCTION 3: DANH SACH SINH VIEN DU DIEU KIEN XET HOC BONG
-- Nguoi thuc hien: Ho Duong Thanh Viet (CV12)
-- =========================================================

-- Tac gia: Ho Duong Thanh Viet
CREATE OR REPLACE FUNCTION quan_ly_sinh_vien.fn_ds_du_dieu_kien_hoc_bong(
    p_ma_hk VARCHAR,
    p_diem_tb_toi_thieu NUMERIC(3,2),
    p_tin_chi_toi_thieu SMALLINT
)
RETURNS TABLE (
    ma_sv VARCHAR(20),
    ho_ten VARCHAR(100),
    diem_tb_he_10 NUMERIC(4,2),
    diem_tb_he_4 NUMERIC(3,2),
    tong_tin_chi_dat SMALLINT,
    thu_hang BIGINT
)
LANGUAGE plpgsql
STABLE
SET search_path TO pg_catalog, quan_ly_sinh_vien
AS $$
DECLARE
    v_ma_hk TEXT;
    v_trang_thai_hk VARCHAR(20);
BEGIN
    -- 1. Kiem tra tham so dau vao
    v_ma_hk := btrim(p_ma_hk);

    IF v_ma_hk IS NULL OR v_ma_hk = '' THEN
        RAISE EXCEPTION 'Ma hoc ky khong duoc de trong.'
            USING ERRCODE = '22023';
    END IF;

    IF p_diem_tb_toi_thieu IS NULL OR p_diem_tb_toi_thieu NOT BETWEEN 3.20 AND 4.00 THEN
        RAISE EXCEPTION 'Diem trung binh toi thieu phai nam trong khoang tu 3.20 den 4.00.'
            USING ERRCODE = '22023';
    END IF;

    IF p_tin_chi_toi_thieu IS NULL OR p_tin_chi_toi_thieu <= 0 THEN
        RAISE EXCEPTION 'So tin chi dat toi thieu phai lon hon 0.'
            USING ERRCODE = '22023';
    END IF;

    -- 2. Kiem tra hoc ky ton tai va da o trang thai DA_CHOT
    SELECT hk.trang_thai
    INTO v_trang_thai_hk
    FROM hoc_ky AS hk
    WHERE hk.ma_hk = v_ma_hk;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Khong tim thay hoc ky %.', v_ma_hk;
    END IF;

    IF v_trang_thai_hk <> 'DA_CHOT' THEN
        RAISE EXCEPTION 'Hoc ky % chua o trang thai DA_CHOT.', v_ma_hk;
    END IF;

    -- 3. Tra ve danh sach sinh vien du dieu kien va xep hang thong nhat
    RETURN QUERY
    SELECT
        sv.ma_sv,
        sv.ho_ten,
        kq.diem_tb_he_10,
        kq.diem_tb_he_4,
        kq.tong_tin_chi_dat,
        ROW_NUMBER() OVER (
            ORDER BY
                kq.diem_tb_he_4 DESC,
                kq.diem_tb_he_10 DESC,
                kq.tong_tin_chi_dat DESC,
                kq.ma_sv ASC
        ) AS thu_hang
    FROM ket_qua_hoc_ky AS kq
    JOIN sinh_vien AS sv
        ON kq.ma_sv = sv.ma_sv
    WHERE kq.ma_hk = v_ma_hk
      AND kq.trang_thai_chot = 'DA_CHOT'
      AND sv.trang_thai = 'DANG_HOC'
      AND kq.diem_tb_he_10 IS NOT NULL
      AND kq.diem_tb_he_4 IS NOT NULL
      AND kq.diem_tb_he_4 >= p_diem_tb_toi_thieu
      AND kq.tong_tin_chi_dat >= p_tin_chi_toi_thieu
    ORDER BY
        kq.diem_tb_he_4 DESC,
        kq.diem_tb_he_10 DESC,
        kq.tong_tin_chi_dat DESC,
        kq.ma_sv ASC;
END;
$$;