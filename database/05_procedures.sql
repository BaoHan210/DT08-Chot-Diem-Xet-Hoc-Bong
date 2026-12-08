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


-- CV11 - Hân - Tính và chốt điểm học phần.
CREATE OR REPLACE PROCEDURE quan_ly_sinh_vien.sp_chot_diem_hoc_phan(
    IN p_ma_lop_hp VARCHAR(20)
)
LANGUAGE plpgsql
SET search_path TO pg_catalog, quan_ly_sinh_vien
AS $procedure$
DECLARE
    v_lop_hp RECORD;
    v_dk RECORD;

    v_diem_hoc_phan NUMERIC(3,1);
    v_diem_chu VARCHAR(2);
    v_diem_he_4 NUMERIC(2,1);
    v_dat BOOLEAN;

    v_so_quy_doi INTEGER;
    v_so_da_chot INTEGER := 0;
    v_so_cho_chot INTEGER;
BEGIN
    -- 1. Kiểm tra tham số.
    IF NULLIF(btrim(p_ma_lop_hp), '') IS NULL THEN
        RAISE EXCEPTION 'Mã lớp học phần không được để trống.'
            USING ERRCODE = '22023';
    END IF;

    -- 2. Khóa lớp học phần.
    SELECT *
    INTO v_lop_hp
    FROM quan_ly_sinh_vien.lop_hoc_phan
    WHERE ma_lop_hp = p_ma_lop_hp
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Lớp học phần % không tồn tại.', p_ma_lop_hp;
    END IF;

    IF v_lop_hp.trang_thai <> 'KET_THUC' THEN
        RAISE EXCEPTION
            'Chỉ được chốt điểm khi lớp học phần % đã kết thúc.',
            p_ma_lop_hp;
    END IF;

    -- 3. Đếm số đăng ký chưa chốt.
    SELECT COUNT(*)
    INTO v_so_cho_chot
    FROM quan_ly_sinh_vien.dang_ky_hoc_phan
    WHERE ma_lop_hp = p_ma_lop_hp
      AND trang_thai = 'DA_DANG_KY'
      AND da_chot_diem = FALSE;

    IF v_so_cho_chot = 0 THEN
        RAISE EXCEPTION
            'Lớp học phần % không có đăng ký nào cần chốt điểm.',
            p_ma_lop_hp;
    END IF;

    -- 4. Khóa và xử lý từng đăng ký chưa chốt.
    FOR v_dk IN
        SELECT *
        FROM quan_ly_sinh_vien.dang_ky_hoc_phan
        WHERE ma_lop_hp = p_ma_lop_hp
          AND trang_thai = 'DA_DANG_KY'
          AND da_chot_diem = FALSE
        ORDER BY ma_dk
        FOR UPDATE
    LOOP
        -- 5. Kiểm tra đủ ba điểm thành phần.
        IF v_dk.diem_chuyen_can IS NULL
           OR v_dk.diem_giua_ky IS NULL
           OR v_dk.diem_cuoi_ky IS NULL THEN
            RAISE EXCEPTION
                'Sinh viên % chưa có đủ điểm thành phần.',
                v_dk.ma_sv;
        END IF;

        -- 6. Tính điểm học phần theo trọng số của lớp.
        v_diem_hoc_phan := ROUND(
            (
                v_dk.diem_chuyen_can
                    * v_lop_hp.trong_so_chuyen_can
                + v_dk.diem_giua_ky
                    * v_lop_hp.trong_so_giua_ky
                + v_dk.diem_cuoi_ky
                    * v_lop_hp.trong_so_cuoi_ky
            ) / 100,
            1
        );

        -- 7. Kiểm tra có đúng một mức quy đổi phù hợp.
        SELECT COUNT(*)
        INTO v_so_quy_doi
        FROM quan_ly_sinh_vien.bang_quy_doi_diem
        WHERE v_diem_hoc_phan BETWEEN diem_tu AND diem_den;

        IF v_so_quy_doi <> 1 THEN
            RAISE EXCEPTION
                'Điểm học phần % của sinh viên % không có đúng một mức quy đổi.',
                v_diem_hoc_phan, v_dk.ma_sv;
        END IF;

        -- 8. Lấy điểm chữ, điểm hệ 4 và trạng thái đạt.
        SELECT diem_chu, diem_he_4, dat
        INTO v_diem_chu, v_diem_he_4, v_dat
        FROM quan_ly_sinh_vien.bang_quy_doi_diem
        WHERE v_diem_hoc_phan BETWEEN diem_tu AND diem_den;

        -- 9. Cập nhật kết quả và chốt điểm.
        UPDATE quan_ly_sinh_vien.dang_ky_hoc_phan
        SET
            diem_hoc_phan = v_diem_hoc_phan,
            diem_chu = v_diem_chu,
            diem_he_4 = v_diem_he_4,
            dat = v_dat,
            da_chot_diem = TRUE
        WHERE ma_dk = v_dk.ma_dk;

        v_so_da_chot := v_so_da_chot + 1;
    END LOOP;

    RAISE NOTICE
        'Đã chốt điểm thành công cho % đăng ký thuộc lớp học phần %.',
        v_so_da_chot, p_ma_lop_hp;
END;
$procedure$;
