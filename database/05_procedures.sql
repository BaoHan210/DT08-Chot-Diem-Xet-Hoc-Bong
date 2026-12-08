-- CV11 - Nguyễn Thị Ngọc Bình - Đăng ký học phần.
-- Ghép khối CREATE PROCEDURE này vào database/05_procedures.sql của nhóm.
-- Ví dụ: CALL quan_ly_sinh_vien.sp_dang_ky_hoc_phan('SV042', 'HP03-02', 'HOC_MOI', NULL);
CREATE OR REPLACE PROCEDURE quan_ly_sinh_vien.sp_dang_ky_hoc_phan(
    IN p_ma_sv VARCHAR,
    IN p_ma_lop_hp VARCHAR,
    IN p_loai_dang_ky VARCHAR,
    OUT p_ma_dk INTEGER
)
LANGUAGE plpgsql
SET search_path TO pg_catalog, quan_ly_sinh_vien
AS $procedure$
DECLARE
    v_ma_hk quan_ly_sinh_vien.hoc_ky.ma_hk%TYPE;
    v_ma_hk_da_khoa quan_ly_sinh_vien.hoc_ky.ma_hk%TYPE;
    v_trang_thai_hk quan_ly_sinh_vien.hoc_ky.trang_thai%TYPE;
    v_lop_hp quan_ly_sinh_vien.lop_hoc_phan%ROWTYPE;
    v_trang_thai_sv quan_ly_sinh_vien.sinh_vien.trang_thai%TYPE;
    v_so_dang_ky BIGINT;
BEGIN
    IF NULLIF(btrim(p_ma_sv), '') IS NULL OR NULLIF(btrim(p_ma_lop_hp), '') IS NULL THEN
        RAISE EXCEPTION 'Mã sinh viên và mã lớp học phần là bắt buộc.'
            USING ERRCODE = '22023';
    END IF;

    IF p_loai_dang_ky IS NULL OR p_loai_dang_ky NOT IN ('HOC_MOI', 'HOC_LAI', 'CAI_THIEN') THEN
        RAISE EXCEPTION 'Loại đăng ký phải là HOC_MOI, HOC_LAI hoặc CAI_THIEN.'
            USING ERRCODE = '22023';
    END IF;

    -- Phép đếm sau khi chờ khóa cần nhìn thấy đăng ký vừa được giao dịch khác ghi.
    IF current_setting('transaction_isolation') IN ('repeatable read', 'serializable') THEN
        RAISE EXCEPTION 'Đăng ký học phần yêu cầu giao dịch READ COMMITTED.'
            USING ERRCODE = '0A000';
    END IF;

    SELECT ma_hk INTO v_ma_hk
    FROM quan_ly_sinh_vien.lop_hoc_phan
    WHERE ma_lop_hp = p_ma_lop_hp;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Lớp học phần % không tồn tại.', p_ma_lop_hp;
    END IF;

    -- Cùng thứ tự với chốt học kỳ: khóa học kỳ trước, lớp học phần sau.
    SELECT ma_hk, trang_thai INTO v_ma_hk_da_khoa, v_trang_thai_hk
    FROM quan_ly_sinh_vien.hoc_ky
    WHERE ma_hk = v_ma_hk
    FOR SHARE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Học kỳ của lớp học phần % đã thay đổi. Hãy đăng ký lại.', p_ma_lop_hp
            USING ERRCODE = '40001';
    END IF;

    SELECT * INTO v_lop_hp
    FROM quan_ly_sinh_vien.lop_hoc_phan
    WHERE ma_lop_hp = p_ma_lop_hp
    FOR UPDATE;

    IF NOT FOUND OR v_lop_hp.ma_hk <> v_ma_hk_da_khoa THEN
        RAISE EXCEPTION 'Lớp học phần % đã thay đổi. Hãy đăng ký lại.', p_ma_lop_hp
            USING ERRCODE = '40001';
    END IF;

    IF v_trang_thai_hk <> 'DANG_MO' THEN
        RAISE EXCEPTION 'Học kỳ % đã đóng đăng ký.', v_ma_hk_da_khoa;
    END IF;

    IF v_lop_hp.trang_thai <> 'MO_DANG_KY' THEN
        RAISE EXCEPTION 'Lớp học phần % không mở đăng ký.', p_ma_lop_hp;
    END IF;

    SELECT trang_thai INTO v_trang_thai_sv
    FROM quan_ly_sinh_vien.sinh_vien
    WHERE ma_sv = p_ma_sv
    FOR SHARE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Sinh viên % không tồn tại.', p_ma_sv;
    END IF;

    IF v_trang_thai_sv <> 'DANG_HOC' THEN
        RAISE EXCEPTION 'Sinh viên % phải có trạng thái DANG_HOC.', p_ma_sv;
    END IF;

    IF EXISTS (
        SELECT 1 FROM quan_ly_sinh_vien.dang_ky_hoc_phan
        WHERE ma_sv = p_ma_sv AND ma_lop_hp = p_ma_lop_hp
    ) THEN
        RAISE EXCEPTION 'Sinh viên % đã có đăng ký lớp học phần %.', p_ma_sv, p_ma_lop_hp
            USING ERRCODE = '23505';
    END IF;

    SELECT count(*) INTO v_so_dang_ky
    FROM quan_ly_sinh_vien.dang_ky_hoc_phan
    WHERE ma_lop_hp = p_ma_lop_hp AND trang_thai = 'DA_DANG_KY';

    IF v_so_dang_ky >= v_lop_hp.si_so_toi_da THEN
        RAISE EXCEPTION 'Lớp học phần % đã đủ sĩ số (%/%).',
            p_ma_lop_hp, v_so_dang_ky, v_lop_hp.si_so_toi_da;
    END IF;

    INSERT INTO quan_ly_sinh_vien.dang_ky_hoc_phan
        (ma_sv, ma_lop_hp, loai_dang_ky, trang_thai)
    VALUES
        (p_ma_sv, p_ma_lop_hp, p_loai_dang_ky, 'DA_DANG_KY')
    RETURNING ma_dk INTO p_ma_dk;
END;
$procedure$;
