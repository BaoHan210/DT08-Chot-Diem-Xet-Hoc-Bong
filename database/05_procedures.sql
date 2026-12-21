-- CV11 - Nguyễn Thị Ngọc Bình - Đăng ký học phần.
-- Ghép khối CREATE PROCEDURE này vào database/05_procedures.sql của nhóm.
-- Ví dụ: CALL quan_ly_sinh_vien.sp_dang_ky_hoc_phan('SV042', 'HP03-02', 'HOC_MOI', NULL);
-- Tac gia: Nguyen Thi Ngoc Binh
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
-- Tac gia: Phan Thi Bao Han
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


-- ============================================================
-- CV11 - Le Thi A Na - Chot ket qua hoc ky
-- PostgreSQL 18
-- ============================================================
-- Tac gia: Le Thi A Na
CREATE OR REPLACE PROCEDURE
    quan_ly_sinh_vien.sp_chot_hoc_ky(
        IN p_ma_hk VARCHAR,
        IN p_nguoi_chot VARCHAR
    )
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO pg_catalog, quan_ly_sinh_vien, pg_temp
AS $procedure$
DECLARE
    v_trang_thai_hk VARCHAR(20);
    v_so_ket_qua BIGINT;
BEGIN

    -- 1. Kiem tra tham so dau vao.
    IF NULLIF(btrim(p_ma_hk), '') IS NULL THEN
        RAISE EXCEPTION 'Ma hoc ky khong duoc de trong.'
            USING ERRCODE = '22023';
    END IF;

    IF NULLIF(btrim(p_nguoi_chot), '') IS NULL
       OR length(btrim(p_nguoi_chot)) > 100 THEN
        RAISE EXCEPTION 'Nguoi chot khong hop le.'
            USING ERRCODE = '22023';
    END IF;

    IF current_setting('transaction_isolation')
        <> 'read committed' THEN
        RAISE EXCEPTION
            'Chot hoc ky yeu cau giao dich READ COMMITTED.';
    END IF;

    -- 2. Khoa hoc ky va kiem tra trang thai.
    SELECT trang_thai
    INTO v_trang_thai_hk
    FROM hoc_ky
    WHERE ma_hk = p_ma_hk
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Hoc ky % khong ton tai.', p_ma_hk;
    END IF;

    IF v_trang_thai_hk <> 'DANG_MO' THEN
        RAISE EXCEPTION
            'Hoc ky % khong o trang thai DANG_MO.', p_ma_hk;
    END IF;

    -- 3. Khoa cac lop hoc phan theo thu tu ma.
    PERFORM ma_lop_hp
    FROM lop_hoc_phan
    WHERE ma_hk = p_ma_hk
    ORDER BY ma_lop_hp
    FOR UPDATE;

    -- 4. Kiem tra tat ca lop hoc phan da ket thuc.
    IF EXISTS (
        SELECT 1
        FROM lop_hoc_phan
        WHERE ma_hk = p_ma_hk
          AND trang_thai <> 'KET_THUC'
    ) THEN
        RAISE EXCEPTION
            'Hoc ky % con lop hoc phan chua ket thuc.',
            p_ma_hk;
    END IF;

    -- 5. Khoa cac dang ky hoc phan lien quan.
    PERFORM dk.ma_dk
    FROM dang_ky_hoc_phan AS dk
    JOIN lop_hoc_phan AS lhp
        ON dk.ma_lop_hp = lhp.ma_lop_hp
    WHERE lhp.ma_hk = p_ma_hk
    ORDER BY dk.ma_dk
    FOR UPDATE OF dk;

    -- 6. Kiem tra diem cua cac dang ky dang hoat dong.
    -- Ap dung ca mon khong tinh GPA.
    IF EXISTS (
        SELECT 1
        FROM dang_ky_hoc_phan AS dk
        JOIN lop_hoc_phan AS lhp
            ON dk.ma_lop_hp = lhp.ma_lop_hp
        WHERE lhp.ma_hk = p_ma_hk
          AND dk.trang_thai = 'DA_DANG_KY'
          AND (
              dk.da_chot_diem = FALSE
              OR dk.diem_chuyen_can IS NULL
              OR dk.diem_giua_ky IS NULL
              OR dk.diem_cuoi_ky IS NULL
              OR dk.diem_hoc_phan IS NULL
              OR dk.diem_chu IS NULL
              OR dk.diem_he_4 IS NULL
              OR dk.dat IS NULL
          )
    ) THEN
        RAISE EXCEPTION
            'Hoc ky % con dang ky chua hoan tat diem.',
            p_ma_hk;
    END IF;

    -- 7. Khong ghi de ket qua da chot.
    IF EXISTS (
        SELECT 1
        FROM ket_qua_hoc_ky
        WHERE ma_hk = p_ma_hk
          AND trang_thai_chot = 'DA_CHOT'
    ) THEN
        RAISE EXCEPTION
            'Hoc ky % da co ket qua duoc chot.',
            p_ma_hk;
    END IF;

    -- 8. Tong hop GPA va tin chi theo sinh vien.
    INSERT INTO ket_qua_hoc_ky (
        ma_sv,
        ma_hk,
        tong_tin_chi_dang_ky,
        tong_tin_chi_dat,
        so_mon_khong_dat,
        diem_tb_he_10,
        diem_tb_he_4,
        trang_thai_chot,
        ngay_chot,
        nguoi_chot
    )
    SELECT
        dk.ma_sv,
        p_ma_hk,

        SUM(mh.so_tin_chi),

        COALESCE(
            SUM(mh.so_tin_chi) FILTER (
                WHERE mh.tinh_diem_tb = TRUE
                  AND dk.dat = TRUE
            ), 0
        ),

        COUNT(*) FILTER (
            WHERE mh.tinh_diem_tb = TRUE
              AND dk.dat = FALSE
        ),

        SUM(
            dk.diem_hoc_phan * mh.so_tin_chi
        ) FILTER (
            WHERE mh.tinh_diem_tb = TRUE
        )
        /
        NULLIF(
            SUM(mh.so_tin_chi) FILTER (
                WHERE mh.tinh_diem_tb = TRUE
            ), 0
        ),

        SUM(
            dk.diem_he_4 * mh.so_tin_chi
        ) FILTER (
            WHERE mh.tinh_diem_tb = TRUE
        )
        /
        NULLIF(
            SUM(mh.so_tin_chi) FILTER (
                WHERE mh.tinh_diem_tb = TRUE
            ), 0
        ),

        'DA_CHOT',
        CURRENT_TIMESTAMP,
        btrim(p_nguoi_chot)

    FROM dang_ky_hoc_phan AS dk
    JOIN lop_hoc_phan AS lhp
        ON dk.ma_lop_hp = lhp.ma_lop_hp
    JOIN mon_hoc AS mh
        ON lhp.ma_mh = mh.ma_mh

    WHERE lhp.ma_hk = p_ma_hk
      AND dk.trang_thai = 'DA_DANG_KY'

    GROUP BY dk.ma_sv

    HAVING COUNT(*) FILTER (
        WHERE mh.tinh_diem_tb = TRUE
    ) > 0

    ON CONFLICT (ma_sv, ma_hk)
    DO UPDATE SET
        tong_tin_chi_dang_ky =
            EXCLUDED.tong_tin_chi_dang_ky,
        tong_tin_chi_dat =
            EXCLUDED.tong_tin_chi_dat,
        so_mon_khong_dat =
            EXCLUDED.so_mon_khong_dat,
        diem_tb_he_10 =
            EXCLUDED.diem_tb_he_10,
        diem_tb_he_4 =
            EXCLUDED.diem_tb_he_4,
        trang_thai_chot =
            EXCLUDED.trang_thai_chot,
        ngay_chot =
            EXCLUDED.ngay_chot,
        nguoi_chot =
            EXCLUDED.nguoi_chot;

    GET DIAGNOSTICS v_so_ket_qua = ROW_COUNT;

    -- 9. Loai bo ket qua tam khong con du dieu kien.
    DELETE FROM ket_qua_hoc_ky AS kq
    WHERE kq.ma_hk = p_ma_hk
      AND kq.trang_thai_chot = 'CHUA_CHOT'
      AND NOT EXISTS (
          SELECT 1
          FROM dang_ky_hoc_phan AS dk
          JOIN lop_hoc_phan AS lhp
              ON dk.ma_lop_hp = lhp.ma_lop_hp
          JOIN mon_hoc AS mh
              ON lhp.ma_mh = mh.ma_mh
          WHERE dk.ma_sv = kq.ma_sv
            AND lhp.ma_hk = p_ma_hk
            AND dk.trang_thai = 'DA_DANG_KY'
            AND mh.tinh_diem_tb = TRUE
      );

    -- 10. Chi dong hoc ky khi tong hop thanh cong.
    UPDATE hoc_ky
    SET trang_thai = 'DA_CHOT'
    WHERE ma_hk = p_ma_hk;

    RAISE NOTICE
        'Chot hoc ky % thanh cong. So ket qua: %.',
        p_ma_hk, v_so_ket_qua;
END;
$procedure$;


-- ============================================================
-- CV11 - Nguyen Thi Trinh - Dieu chinh diem da chot
-- PostgreSQL 18. Chay khoi nay bang tai khoan quan tri CSDL.
-- Vai tro NOLOGIN so huu procedure va vai tro duoc cap EXECUTE.
-- Khong cap tu dong vai tro nay cho bat ky tai khoan ung dung nao.
-- ============================================================
BEGIN;
DO $roles$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'dt08_dieu_chinh_owner') THEN
        CREATE ROLE dt08_dieu_chinh_owner NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'dt08_dieu_chinh_executor') THEN
        CREATE ROLE dt08_dieu_chinh_executor NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS;
    END IF;
    IF EXISTS (
        SELECT 1 FROM pg_catalog.pg_roles
        WHERE rolname IN ('dt08_dieu_chinh_owner', 'dt08_dieu_chinh_executor')
          AND (rolcanlogin OR rolsuper OR rolcreaterole OR rolcreatedb OR rolreplication OR rolbypassrls)
    ) THEN
        RAISE EXCEPTION 'Vai tro dieu chinh diem khong an toan; can quan tri vien kiem tra.';
    END IF;
    IF EXISTS (
        SELECT 1 FROM pg_catalog.pg_auth_members a
        JOIN pg_catalog.pg_roles r ON r.oid = a.roleid
        WHERE r.rolname = 'dt08_dieu_chinh_owner'
    ) THEN
        RAISE EXCEPTION 'Khong cap vai tro so huu procedure cho tai khoan khac.';
    END IF;
END;
$roles$;

GRANT USAGE ON SCHEMA quan_ly_sinh_vien TO dt08_dieu_chinh_owner, dt08_dieu_chinh_executor;
GRANT SELECT ON quan_ly_sinh_vien.hoc_ky, quan_ly_sinh_vien.lop_hoc_phan,
    quan_ly_sinh_vien.mon_hoc, quan_ly_sinh_vien.dang_ky_hoc_phan,
    quan_ly_sinh_vien.ket_qua_hoc_ky, quan_ly_sinh_vien.bang_quy_doi_diem
    TO dt08_dieu_chinh_owner;
-- PostgreSQL yeu cau UPDATE tren it nhat mot cot de khoa dong.
GRANT UPDATE (ma_hk) ON quan_ly_sinh_vien.hoc_ky TO dt08_dieu_chinh_owner;
GRANT UPDATE (ma_lop_hp) ON quan_ly_sinh_vien.lop_hoc_phan TO dt08_dieu_chinh_owner;
GRANT UPDATE (diem_chuyen_can, diem_giua_ky, diem_cuoi_ky,
    diem_hoc_phan, diem_chu, diem_he_4, dat)
    ON quan_ly_sinh_vien.dang_ky_hoc_phan TO dt08_dieu_chinh_owner;
GRANT UPDATE (tong_tin_chi_dang_ky, tong_tin_chi_dat, so_mon_khong_dat,
    diem_tb_he_10, diem_tb_he_4)
    ON quan_ly_sinh_vien.ket_qua_hoc_ky TO dt08_dieu_chinh_owner;
GRANT INSERT ON quan_ly_sinh_vien.lich_su_dieu_chinh_diem TO dt08_dieu_chinh_owner;
GRANT USAGE ON SEQUENCE quan_ly_sinh_vien.lich_su_dieu_chinh_diem_ma_lich_su_seq TO dt08_dieu_chinh_owner;

-- Tac gia: Phan Thi Bao Han
CREATE OR REPLACE PROCEDURE quan_ly_sinh_vien.sp_dieu_chinh_diem(
    IN p_ma_dk INTEGER,
    IN p_diem_chuyen_can NUMERIC,
    IN p_diem_giua_ky NUMERIC,
    IN p_diem_cuoi_ky NUMERIC,
    IN p_nguoi_dieu_chinh VARCHAR,
    IN p_ly_do_dieu_chinh TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO pg_catalog, quan_ly_sinh_vien, pg_temp
AS $procedure$
DECLARE
    v_ma_hk VARCHAR(20);
    v_ma_sv VARCHAR(20);
    v_ma_lop_hp VARCHAR(20);
    v_trang_thai_hk VARCHAR(20);
    v_dk dang_ky_hoc_phan%ROWTYPE;
    v_lhp lop_hoc_phan%ROWTYPE;
    v_kq_cu ket_qua_hoc_ky%ROWTYPE;
    v_kq_moi ket_qua_hoc_ky%ROWTYPE;
    v_cc NUMERIC(3,1);
    v_gk NUMERIC(3,1);
    v_ck NUMERIC(3,1);
    v_diem_hp NUMERIC(3,1);
    v_quy_doi RECORD;
    v_so_quy_doi BIGINT;
    v_tinh_gpa BOOLEAN;
BEGIN
    -- 1. Xac thuc nguoi goi qua tai khoan PostgreSQL, khong tin ten tu ung dung.
    IF NOT pg_has_role(session_user, 'dt08_dieu_chinh_executor', 'MEMBER') THEN
        RAISE EXCEPTION 'Tai khoan % khong co quyen dieu chinh diem.', session_user
            USING ERRCODE = '42501';
    END IF;
    IF p_nguoi_dieu_chinh IS DISTINCT FROM session_user::VARCHAR THEN
        RAISE EXCEPTION 'Nguoi dieu chinh phai trung tai khoan dang nhap PostgreSQL.'
            USING ERRCODE = '42501';
    END IF;
    IF p_ma_dk IS NULL OR p_ma_dk <= 0
       OR NULLIF(btrim(p_ly_do_dieu_chinh), '') IS NULL
       OR p_diem_chuyen_can IS NULL OR p_diem_giua_ky IS NULL OR p_diem_cuoi_ky IS NULL
       OR p_diem_chuyen_can NOT BETWEEN 0 AND 10
       OR p_diem_giua_ky NOT BETWEEN 0 AND 10
       OR p_diem_cuoi_ky NOT BETWEEN 0 AND 10 THEN
        RAISE EXCEPTION 'Ma dang ky, ly do hoac diem thanh phan khong hop le.'
            USING ERRCODE = '22023';
    END IF;
    IF current_setting('transaction_isolation') <> 'read committed' THEN
        RAISE EXCEPTION 'Dieu chinh diem yeu cau giao dich READ COMMITTED.'
            USING ERRCODE = '0A000';
    END IF;
    -- Luu diem theo NUMERIC(3,1) cua schema, tinh tu gia tri se luu.
    v_cc := p_diem_chuyen_can;
    v_gk := p_diem_giua_ky;
    v_ck := p_diem_cuoi_ky;

    -- 2. Xac dinh va khoa hoc ky truoc, theo thu tu cua sp_chot_hoc_ky.
    SELECT d.ma_sv, d.ma_lop_hp, l.ma_hk
    INTO v_ma_sv, v_ma_lop_hp, v_ma_hk
    FROM dang_ky_hoc_phan d JOIN lop_hoc_phan l USING (ma_lop_hp)
    WHERE d.ma_dk = p_ma_dk;
    IF NOT FOUND THEN RAISE EXCEPTION 'Ma dang ky % khong ton tai.', p_ma_dk; END IF;

    SELECT trang_thai INTO v_trang_thai_hk
    FROM hoc_ky WHERE ma_hk = v_ma_hk FOR UPDATE;
    IF NOT FOUND OR v_trang_thai_hk <> 'DA_CHOT' THEN
        RAISE EXCEPTION 'Hoc ky % chua chot ket qua.', v_ma_hk;
    END IF;
    SELECT * INTO v_lhp FROM lop_hoc_phan
    WHERE ma_lop_hp = v_ma_lop_hp FOR SHARE;
    IF NOT FOUND OR v_lhp.ma_hk <> v_ma_hk OR v_lhp.trang_thai <> 'KET_THUC' THEN
        RAISE EXCEPTION 'Lop hoc phan khong con hop le.';
    END IF;
    -- Khoa tat ca dang ky cua sinh vien trong hoc ky theo thu tu ma.
    PERFORM d.ma_dk FROM dang_ky_hoc_phan d
    JOIN lop_hoc_phan l USING (ma_lop_hp)
    WHERE d.ma_sv = v_ma_sv AND l.ma_hk = v_ma_hk
    ORDER BY d.ma_dk FOR UPDATE OF d;
    SELECT * INTO v_dk FROM dang_ky_hoc_phan WHERE ma_dk = p_ma_dk;
    IF NOT FOUND OR v_dk.ma_sv <> v_ma_sv OR v_dk.ma_lop_hp <> v_ma_lop_hp THEN
        RAISE EXCEPTION 'Dang ky da thay doi, hay thu lai.' USING ERRCODE = '40001';
    END IF;
    IF v_dk.trang_thai <> 'DA_DANG_KY' OR NOT v_dk.da_chot_diem THEN
        RAISE EXCEPTION 'Chi dieu chinh dang ky dang hoat dong va da chot diem.';
    END IF;
    SELECT tinh_diem_tb INTO v_tinh_gpa FROM mon_hoc WHERE ma_mh = v_lhp.ma_mh;
    IF NOT FOUND OR v_tinh_gpa IS DISTINCT FROM TRUE THEN
        RAISE EXCEPTION 'Khong dieu chinh theo quy trinh nay voi mon khong tinh GPA.';
    END IF;
    SELECT * INTO v_kq_cu FROM ket_qua_hoc_ky
    WHERE ma_sv = v_ma_sv AND ma_hk = v_ma_hk FOR UPDATE;
    IF NOT FOUND OR v_kq_cu.trang_thai_chot <> 'DA_CHOT' THEN
        RAISE EXCEPTION 'Khong tim thay ket qua hoc ky da chot tuong ung.';
    END IF;
    IF EXISTS (
        SELECT 1 FROM dang_ky_hoc_phan d JOIN lop_hoc_phan l USING (ma_lop_hp)
        WHERE d.ma_sv = v_ma_sv AND l.ma_hk = v_ma_hk AND d.trang_thai = 'DA_DANG_KY'
          AND (NOT d.da_chot_diem OR num_nonnulls(d.diem_chuyen_can, d.diem_giua_ky,
               d.diem_cuoi_ky, d.diem_hoc_phan, d.diem_chu, d.diem_he_4, d.dat) <> 7)
    ) THEN RAISE EXCEPTION 'Hoc ky con dang ky chua hoan tat diem.'; END IF;

    -- 3. Tam dung cong thuc cua Hân do 04_functions.sql chua co trong ban 8d77464.
    -- Khi CV10 duoc tich hop, doi chieu va dung Function chung cua nhom.
    IF v_lhp.trong_so_chuyen_can NOT BETWEEN 0 AND 100
       OR v_lhp.trong_so_giua_ky NOT BETWEEN 0 AND 100
       OR v_lhp.trong_so_cuoi_ky NOT BETWEEN 0 AND 100
       OR v_lhp.trong_so_chuyen_can + v_lhp.trong_so_giua_ky + v_lhp.trong_so_cuoi_ky <> 100 THEN
        RAISE EXCEPTION 'Trong so lop hoc phan khong hop le.';
    END IF;
    v_diem_hp := ROUND((v_cc * v_lhp.trong_so_chuyen_can
        + v_gk * v_lhp.trong_so_giua_ky + v_ck * v_lhp.trong_so_cuoi_ky) / 100, 1);
    SELECT COUNT(*) INTO v_so_quy_doi FROM bang_quy_doi_diem
    WHERE v_diem_hp BETWEEN diem_tu AND diem_den;
    IF v_so_quy_doi <> 1 THEN RAISE EXCEPTION 'Khong co dung mot muc quy doi.'; END IF;
    SELECT diem_chu, diem_he_4, dat INTO STRICT v_quy_doi FROM bang_quy_doi_diem
    WHERE v_diem_hp BETWEEN diem_tu AND diem_den;

    -- 4. Cap nhat diem, giu nguyen trang thai da chot.
    UPDATE dang_ky_hoc_phan SET diem_chuyen_can = v_cc, diem_giua_ky = v_gk,
        diem_cuoi_ky = v_ck, diem_hoc_phan = v_diem_hp, diem_chu = v_quy_doi.diem_chu,
        diem_he_4 = v_quy_doi.diem_he_4, dat = v_quy_doi.dat
    WHERE ma_dk = p_ma_dk;

    -- 5. Tong hop lai theo dung cong thuc sp_chot_hoc_ky cua Na.
    UPDATE ket_qua_hoc_ky k SET tong_tin_chi_dang_ky = t.tc_dk,
        tong_tin_chi_dat = t.tc_dat, so_mon_khong_dat = t.mon_truot,
        diem_tb_he_10 = t.gpa10, diem_tb_he_4 = t.gpa4
    FROM (
        SELECT SUM(m.so_tin_chi) AS tc_dk,
               COALESCE(SUM(m.so_tin_chi) FILTER (WHERE m.tinh_diem_tb AND d.dat), 0) AS tc_dat,
               COUNT(*) FILTER (WHERE m.tinh_diem_tb AND NOT d.dat) AS mon_truot,
               SUM(d.diem_hoc_phan * m.so_tin_chi) FILTER (WHERE m.tinh_diem_tb)
                   / NULLIF(SUM(m.so_tin_chi) FILTER (WHERE m.tinh_diem_tb), 0) AS gpa10,
               SUM(d.diem_he_4 * m.so_tin_chi) FILTER (WHERE m.tinh_diem_tb)
                   / NULLIF(SUM(m.so_tin_chi) FILTER (WHERE m.tinh_diem_tb), 0) AS gpa4
        FROM dang_ky_hoc_phan d JOIN lop_hoc_phan l USING (ma_lop_hp)
        JOIN mon_hoc m USING (ma_mh)
        WHERE d.ma_sv = v_ma_sv AND l.ma_hk = v_ma_hk AND d.trang_thai = 'DA_DANG_KY'
    ) t WHERE k.ma_kq_hk = v_kq_cu.ma_kq_hk
    RETURNING k.* INTO STRICT v_kq_moi;

    -- 6. Luu lich su dung gia tri da luu, khong ghi de hoc bong da xet.
    INSERT INTO lich_su_dieu_chinh_diem (
        ma_dk, ma_kq_hk, diem_hp_cu, diem_hp_moi,
        diem_tb_he_10_cu, diem_tb_he_10_moi, diem_tb_he_4_cu, diem_tb_he_4_moi,
        ly_do_dieu_chinh, nguoi_dieu_chinh
    ) VALUES (p_ma_dk, v_kq_cu.ma_kq_hk, v_dk.diem_hoc_phan, v_diem_hp,
        v_kq_cu.diem_tb_he_10, v_kq_moi.diem_tb_he_10, v_kq_cu.diem_tb_he_4, v_kq_moi.diem_tb_he_4,
        btrim(p_ly_do_dieu_chinh), session_user::VARCHAR);
    RAISE NOTICE 'Dieu chinh diem thanh cong: ma dang ky %, diem cu %, diem moi %.',
        p_ma_dk, v_dk.diem_hoc_phan, v_diem_hp;
    -- Khong COMMIT, ROLLBACK hay nuot loi trong procedure.
END;
$procedure$;

ALTER PROCEDURE quan_ly_sinh_vien.sp_dieu_chinh_diem(INTEGER, NUMERIC, NUMERIC, NUMERIC, VARCHAR, TEXT)
    OWNER TO dt08_dieu_chinh_owner;
REVOKE ALL ON PROCEDURE quan_ly_sinh_vien.sp_dieu_chinh_diem(INTEGER, NUMERIC, NUMERIC, NUMERIC, VARCHAR, TEXT) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE quan_ly_sinh_vien.sp_dieu_chinh_diem(INTEGER, NUMERIC, NUMERIC, NUMERIC, VARCHAR, TEXT)
    TO dt08_dieu_chinh_executor;
-- Nhom can gan role executor cho tai khoan duoc uy quyen, khong cap UPDATE/INSERT truc tiep.
-- Trigger CV12 phai tuong thich voi owner NOLOGIN va co che phan quyen nay.
-- ============================================================
-- CV11 - Ho Duong Thanh Viet - Xet hoc bong hoc ky
-- PostgreSQL 18
-- ============================================================
DROP PROCEDURE IF EXISTS quan_ly_sinh_vien.sp_xet_hoc_bong(
    VARCHAR, NUMERIC, SMALLINT, SMALLINT, VARCHAR
);

-- Tac gia: Ho Duong Thanh Viet
CREATE OR REPLACE PROCEDURE quan_ly_sinh_vien.sp_xet_hoc_bong(
    IN p_ma_hk VARCHAR,
    IN p_diem_tb_toi_thieu NUMERIC(3,2),
    IN p_tin_chi_toi_thieu SMALLINT,
    IN p_nguoi_thuc_hien VARCHAR,
    OUT p_ma_dot_xet INTEGER,
    IN p_so_suat_hoc_bong SMALLINT DEFAULT 10
)
LANGUAGE plpgsql
SET search_path TO pg_catalog, quan_ly_sinh_vien
AS $procedure$
DECLARE
    v_trang_thai_hk VARCHAR(20);
    v_so_du_dieu_kien INTEGER := 0;
    v_so_dat INTEGER := 0;
BEGIN
    -- 1. Kiem tra tham so dau vao theo rang buoc bang dot_xet_hoc_bong
    IF NULLIF(btrim(p_ma_hk), '') IS NULL
       OR NULLIF(btrim(p_nguoi_thuc_hien), '') IS NULL
       OR length(btrim(p_nguoi_thuc_hien)) > 100 THEN
        RAISE EXCEPTION 'Tham so ma hoc ky hoac nguoi thuc hien khong hop le.'
            USING ERRCODE = '22023';
    END IF;

    IF p_diem_tb_toi_thieu IS NULL OR p_diem_tb_toi_thieu NOT BETWEEN 3.20 AND 4.00 THEN
        RAISE EXCEPTION 'Diem trung binh toi thieu phai nam trong khoang 3.20 den 4.00.'
            USING ERRCODE = '22023';
    END IF;

    IF p_tin_chi_toi_thieu IS NULL OR p_tin_chi_toi_thieu <= 0 THEN
        RAISE EXCEPTION 'Tin chi toi thieu phai lon hon 0.'
            USING ERRCODE = '22023';
    END IF;

    IF p_so_suat_hoc_bong IS NULL OR p_so_suat_hoc_bong <= 0 THEN
        RAISE EXCEPTION 'So suat hoc bong phai lon hon 0.'
            USING ERRCODE = '22023';
    END IF;

    IF current_setting('transaction_isolation') <> 'read committed' THEN
        RAISE EXCEPTION 'Xet hoc bong yeu cau giao dich READ COMMITTED.'
            USING ERRCODE = '0A000';
    END IF;

    -- 2. Khoa va kiem tra trang thai hoc ky (chi xet khi hoc ky da DA_CHOT)
    SELECT trang_thai
    INTO v_trang_thai_hk
    FROM hoc_ky
    WHERE ma_hk = btrim(p_ma_hk)
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Hoc ky % khong ton tai.', p_ma_hk;
    END IF;

    IF v_trang_thai_hk <> 'DA_CHOT' THEN
        RAISE EXCEPTION 'Hoc ky % chua o trang thai DA_CHOT, khong the xet hoc bong.', p_ma_hk;
    END IF;

    -- 3. Tao dot xet hoc bong moi
    INSERT INTO dot_xet_hoc_bong (
        ma_hk,
        diem_tb_toi_thieu,
        tin_chi_toi_thieu,
        so_suat_hoc_bong,
        nguoi_thuc_hien
    )
    VALUES (
        btrim(p_ma_hk),
        p_diem_tb_toi_thieu,
        p_tin_chi_toi_thieu,
        p_so_suat_hoc_bong,
        btrim(p_nguoi_thuc_hien)
    )
    RETURNING ma_dot_xet INTO p_ma_dot_xet;

    -- 4. Loc sinh vien du dieu kien (DANG_HOC, ket qua DA_CHOT, dat nguong GPA & tin chi),
    --    xep hang theo quy tac tie-break va xac dinh suat/loai hoc bong
    WITH danh_sach_dat_nguong AS (
        SELECT
            kq.ma_sv,
            kq.diem_tb_he_4,
            kq.diem_tb_he_10,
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
        WHERE kq.ma_hk = btrim(p_ma_hk)
          AND kq.trang_thai_chot = 'DA_CHOT'
          AND sv.trang_thai = 'DANG_HOC'
          AND kq.diem_tb_he_4 IS NOT NULL
          AND kq.diem_tb_he_10 IS NOT NULL
          AND kq.diem_tb_he_4 >= p_diem_tb_toi_thieu
          AND kq.tong_tin_chi_dat >= p_tin_chi_toi_thieu
    ),
    ket_qua_tinh AS (
        SELECT
            ma_sv,
            diem_tb_he_4,
            diem_tb_he_10,
            tong_tin_chi_dat,
            (thu_hang <= p_so_suat_hoc_bong) AS dat_hb,
            CASE
                WHEN thu_hang <= p_so_suat_hoc_bong AND diem_tb_he_4 >= 3.60 THEN 'XUAT_SAC'
                WHEN thu_hang <= p_so_suat_hoc_bong AND diem_tb_he_4 >= 3.20 AND diem_tb_he_4 < 3.60 THEN 'GIOI'
                ELSE NULL
            END AS loai_hb
        FROM danh_sach_dat_nguong
    )
    INSERT INTO ket_qua_xet_hoc_bong (
        ma_dot_xet,
        ma_sv,
        diem_tb_he_4,
        diem_tb_he_10,
        tong_tin_chi_dat,
        dat_hoc_bong,
        loai_hoc_bong
    )
    SELECT
        p_ma_dot_xet,
        ma_sv,
        diem_tb_he_4,
        diem_tb_he_10,
        tong_tin_chi_dat,
        dat_hb,
        loai_hb
    FROM ket_qua_tinh;

    SELECT
        COUNT(*),
        COUNT(*) FILTER (WHERE dat_hoc_bong = TRUE)
    INTO v_so_du_dieu_kien, v_so_dat
    FROM ket_qua_xet_hoc_bong
    WHERE ma_dot_xet = p_ma_dot_xet;

    RAISE NOTICE
        'Xet hoc bong hoc ky % hoan tat (ma dot: %, du dieu kien: %, dat hoc bong: %/%).',
        btrim(p_ma_hk), p_ma_dot_xet, v_so_du_dieu_kien, v_so_dat, p_so_suat_hoc_bong;
END;
$procedure$;
COMMIT;
