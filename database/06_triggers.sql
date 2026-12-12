-- CV13 - Nguyễn Thị Ngọc Bình - Kiểm tra thông tin sinh viên.
-- Ghép khối này vào database/06_triggers.sql sau khi tạo schema.

CREATE OR REPLACE FUNCTION quan_ly_sinh_vien.fn_kiem_tra_thong_tin_sinh_vien()
RETURNS trigger
LANGUAGE plpgsql
AS $function$
BEGIN
    IF NEW.ngay_sinh >= CURRENT_DATE THEN
        RAISE EXCEPTION 'Ngày sinh phải nhỏ hơn ngày hiện tại.'
            USING ERRCODE = '23514';
    END IF;

    IF NEW.ma_sv ~ '^[[:space:]]*$'
        OR NEW.ho_ten ~ '^[[:space:]]*$'
        OR NEW.ma_lop ~ '^[[:space:]]*$'
        OR NEW.gioi_tinh ~ '^[[:space:]]*$'
        OR NEW.trang_thai ~ '^[[:space:]]*$'
    THEN
        RAISE EXCEPTION 'Mã sinh viên, họ tên, mã lớp, giới tính và trạng thái không được để trống.'
            USING ERRCODE = '23514';
    END IF;

    IF NEW.email ~ '^[[:space:]]*$' THEN
        RAISE EXCEPTION 'Email phải có nội dung nếu được cung cấp.'
            USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$function$;

CREATE OR REPLACE TRIGGER trg_kiem_tra_thong_tin_sinh_vien
BEFORE INSERT OR UPDATE ON quan_ly_sinh_vien.sinh_vien
FOR EACH ROW
EXECUTE FUNCTION quan_ly_sinh_vien.fn_kiem_tra_thong_tin_sinh_vien();

-- ============================================================
-- CV13 - Bao ve diem hoc phan da chot - Han
-- ============================================================

CREATE OR REPLACE FUNCTION quan_ly_sinh_vien.fn_bao_ve_diem_da_chot()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $function$
BEGIN
    -- Khong cho phep mo lai diem da chot.
    IF OLD.da_chot_diem IS TRUE
       AND NEW.da_chot_diem IS DISTINCT FROM TRUE THEN
        RAISE EXCEPTION
            'Khong duoc huy trang thai chot diem.'
            USING ERRCODE = '23514';
    END IF;

    -- Bao ve cac cot diem khi dang ky da duoc chot.
    IF OLD.da_chot_diem IS TRUE
       AND (
           NEW.diem_chuyen_can IS DISTINCT FROM OLD.diem_chuyen_can
           OR NEW.diem_giua_ky IS DISTINCT FROM OLD.diem_giua_ky
           OR NEW.diem_cuoi_ky IS DISTINCT FROM OLD.diem_cuoi_ky
           OR NEW.diem_hoc_phan IS DISTINCT FROM OLD.diem_hoc_phan
           OR NEW.diem_chu IS DISTINCT FROM OLD.diem_chu
           OR NEW.diem_he_4 IS DISTINCT FROM OLD.diem_he_4
           OR NEW.dat IS DISTINCT FROM OLD.dat
       )
       AND current_user <> 'dt08_dieu_chinh_owner' THEN
        RAISE EXCEPTION
            'Diem da chot chi duoc thay doi thong qua quy trinh dieu chinh diem duoc cap quyen.'
            USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$function$;

CREATE OR REPLACE TRIGGER trg_bao_ve_diem_da_chot
BEFORE UPDATE ON quan_ly_sinh_vien.dang_ky_hoc_phan
FOR EACH ROW
EXECUTE FUNCTION quan_ly_sinh_vien.fn_bao_ve_diem_da_chot();

-- ============================================================
-- CV13 - Nguyen Thi Trinh - Bao ve lich su dieu chinh diem
-- Chay sau 05_procedures.sql bang tai khoan quan tri CSDL.
-- ============================================================
BEGIN;

CREATE OR REPLACE FUNCTION quan_ly_sinh_vien.fn_bao_ve_lich_su_dieu_chinh_diem()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path TO pg_catalog, quan_ly_sinh_vien, pg_temp
AS $function$
BEGIN
    -- Lich su da ghi la bat bien, ke ca khi UPDATE khong doi gia tri.
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        RAISE EXCEPTION 'Khong duoc sua hoac xoa lich su dieu chinh diem.'
            USING ERRCODE = '23514';
    END IF;

    -- INSERT chi duoc phep qua vai tro so huu Procedure CV11.
    -- Ket hop voi GRANT/REVOKE va vai tro NOLOGIN cua 05_procedures.sql.
    IF current_user <> 'dt08_dieu_chinh_owner' THEN
        RAISE EXCEPTION 'Chi quy trinh dieu chinh diem duoc cap quyen moi duoc ghi lich su.'
            USING ERRCODE = '42501';
    END IF;

    -- Kiem tra dang ky va ket qua hoc ky cung sinh vien, cung hoc ky.
    -- Dang ky phai dang hoat dong, da chot va mon co tinh GPA.
    IF NOT EXISTS (
        SELECT 1
        FROM quan_ly_sinh_vien.dang_ky_hoc_phan AS d
        JOIN quan_ly_sinh_vien.lop_hoc_phan AS l
            ON l.ma_lop_hp = d.ma_lop_hp
        JOIN quan_ly_sinh_vien.mon_hoc AS m
            ON m.ma_mh = l.ma_mh
        JOIN quan_ly_sinh_vien.ket_qua_hoc_ky AS k
            ON k.ma_sv = d.ma_sv AND k.ma_hk = l.ma_hk
        WHERE d.ma_dk = NEW.ma_dk
          AND k.ma_kq_hk = NEW.ma_kq_hk
          AND d.trang_thai = 'DA_DANG_KY'
          AND d.da_chot_diem IS TRUE
          AND m.tinh_diem_tb IS TRUE
          AND k.trang_thai_chot = 'DA_CHOT'
    ) THEN
        RAISE EXCEPTION 'Lich su dieu chinh diem khong nhat quan voi dang ky va ket qua hoc ky.'
            USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$function$;

CREATE OR REPLACE TRIGGER trg_bao_ve_lich_su_dieu_chinh_diem
BEFORE UPDATE OR DELETE ON quan_ly_sinh_vien.lich_su_dieu_chinh_diem
FOR EACH ROW
EXECUTE FUNCTION quan_ly_sinh_vien.fn_bao_ve_lich_su_dieu_chinh_diem();

CREATE OR REPLACE TRIGGER trg_kiem_tra_them_lich_su_dieu_chinh_diem
BEFORE INSERT ON quan_ly_sinh_vien.lich_su_dieu_chinh_diem
FOR EACH ROW
EXECUTE FUNCTION quan_ly_sinh_vien.fn_bao_ve_lich_su_dieu_chinh_diem();

-- Khong thu hoi INSERT cua dt08_dieu_chinh_owner do CV11 cap.
REVOKE INSERT, UPDATE, DELETE, TRUNCATE
ON quan_ly_sinh_vien.lich_su_dieu_chinh_diem
FROM PUBLIC, dt08_dieu_chinh_executor;
-- ============================================================
-- CV13 - Kiem tra si so lop hoc phan - Viet
-- ============================================================

CREATE OR REPLACE FUNCTION quan_ly_sinh_vien.fn_kiem_tra_si_so_lop_hoc_phan()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO pg_catalog, quan_ly_sinh_vien, pg_temp
AS $function$
DECLARE
    v_ma_lhp VARCHAR(20);
    v_si_so_toi_da INTEGER;
    v_so_dang_ky BIGINT;
    v_can_kiem_tra BOOLEAN := FALSE;
BEGIN
    IF TG_OP = 'INSERT' THEN
        IF NEW.trang_thai = 'DA_DANG_KY' THEN
            v_can_kiem_tra := TRUE;
        END IF;
    ELSIF TG_OP = 'UPDATE' THEN
        -- Chi kiem tra khi thao tac co the lam tang so luong DA_DANG_KY
        IF NEW.trang_thai = 'DA_DANG_KY' AND (
            OLD.trang_thai IS DISTINCT FROM 'DA_DANG_KY'
            OR NEW.ma_lop_hp IS DISTINCT FROM OLD.ma_lop_hp
        ) THEN
            v_can_kiem_tra := TRUE;
        END IF;
    END IF;

    IF NOT v_can_kiem_tra THEN
        RETURN COALESCE(NEW, OLD);
    END IF;

    -- Khoa cac lop hoc phan lien quan theo thu tu ma_lop_hp tang dan de tranh deadlock
    IF TG_OP = 'UPDATE' AND OLD.ma_lop_hp IS DISTINCT FROM NEW.ma_lop_hp THEN
        PERFORM 1
        FROM quan_ly_sinh_vien.lop_hoc_phan
        WHERE ma_lop_hp IN (OLD.ma_lop_hp, NEW.ma_lop_hp)
        ORDER BY ma_lop_hp ASC
        FOR UPDATE;
    ELSE
        PERFORM 1
        FROM quan_ly_sinh_vien.lop_hoc_phan
        WHERE ma_lop_hp = NEW.ma_lop_hp
        FOR UPDATE;
    END IF;

    v_ma_lhp := NEW.ma_lop_hp;

    SELECT si_so_toi_da
    INTO v_si_so_toi_da
    FROM quan_ly_sinh_vien.lop_hoc_phan
    WHERE ma_lop_hp = v_ma_lhp;

    SELECT COUNT(*)
    INTO v_so_dang_ky
    FROM quan_ly_sinh_vien.dang_ky_hoc_phan
    WHERE ma_lop_hp = v_ma_lhp
      AND trang_thai = 'DA_DANG_KY';

    IF v_so_dang_ky > v_si_so_toi_da THEN
        RAISE EXCEPTION 'Lop hoc phan % vuot qua si so toi da (%/%).',
            v_ma_lhp, v_so_dang_ky, v_si_so_toi_da
            USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS trg_kiem_tra_si_so_lop_hoc_phan ON quan_ly_sinh_vien.dang_ky_hoc_phan;

CREATE TRIGGER trg_kiem_tra_si_so_lop_hoc_phan
AFTER INSERT OR UPDATE OR DELETE ON quan_ly_sinh_vien.dang_ky_hoc_phan
FOR EACH ROW
EXECUTE FUNCTION quan_ly_sinh_vien.fn_kiem_tra_si_so_lop_hoc_phan();

COMMIT;
-- ============================================================
-- CV13 - Le Thi A Na
-- Bao ve trang thai hoc ky va lop hoc phan
-- ============================================================

BEGIN;

-- 1. Tao cac vai tro chuyen trach.
DO $roles$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_catalog.pg_roles
        WHERE rolname = 'dt08_trang_thai_owner'
    ) THEN
        CREATE ROLE dt08_trang_thai_owner
            NOLOGIN NOSUPERUSER NOCREATEDB
            NOCREATEROLE NOREPLICATION NOBYPASSRLS;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_catalog.pg_roles
        WHERE rolname = 'dt08_trang_thai_executor'
    ) THEN
        CREATE ROLE dt08_trang_thai_executor
            NOLOGIN NOSUPERUSER NOCREATEDB
            NOCREATEROLE NOREPLICATION NOBYPASSRLS;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM pg_catalog.pg_roles
        WHERE rolname IN (
            'dt08_trang_thai_owner',
            'dt08_trang_thai_executor'
        )
        AND (
            rolcanlogin OR rolsuper
            OR rolcreaterole OR rolcreatedb
            OR rolreplication OR rolbypassrls
        )
    ) THEN
        RAISE EXCEPTION 'Vai tro trang thai khong an toan.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM pg_catalog.pg_auth_members a
        JOIN pg_catalog.pg_roles r
            ON r.oid = a.roleid
        WHERE r.rolname = 'dt08_trang_thai_owner'
    ) THEN
        RAISE EXCEPTION
            'Khong duoc cap vai tro owner cho tai khoan khac.';
    END IF;
END;
$roles$;

-- 2. Cap quyen truy cap schema.
GRANT USAGE ON SCHEMA quan_ly_sinh_vien
TO dt08_trang_thai_owner, dt08_trang_thai_executor;

-- 3. Cap quyen doc du lieu nghiep vu.
GRANT SELECT ON
    quan_ly_sinh_vien.hoc_ky,
    quan_ly_sinh_vien.lop_hoc_phan,
    quan_ly_sinh_vien.dang_ky_hoc_phan,
    quan_ly_sinh_vien.mon_hoc,
    quan_ly_sinh_vien.ket_qua_hoc_ky
TO dt08_trang_thai_owner;

-- 4. Cap quyen khoa dong va cap nhat trang thai.
GRANT UPDATE (trang_thai)
ON quan_ly_sinh_vien.hoc_ky
TO dt08_trang_thai_owner;

GRANT UPDATE (trang_thai)
ON quan_ly_sinh_vien.lop_hoc_phan
TO dt08_trang_thai_owner;

GRANT UPDATE (ma_dk)
ON quan_ly_sinh_vien.dang_ky_hoc_phan
TO dt08_trang_thai_owner;

-- 5. Cap quyen tong hop ket qua hoc ky.
GRANT INSERT, UPDATE, DELETE
ON quan_ly_sinh_vien.ket_qua_hoc_ky
TO dt08_trang_thai_owner;

GRANT USAGE ON SEQUENCE
    quan_ly_sinh_vien.ket_qua_hoc_ky_ma_kq_hk_seq
TO dt08_trang_thai_owner;

-- 6. Bao ve Procedure chot hoc ky cua CV11.
ALTER PROCEDURE
    quan_ly_sinh_vien.sp_chot_hoc_ky(VARCHAR, VARCHAR)
OWNER TO dt08_trang_thai_owner;

ALTER PROCEDURE
    quan_ly_sinh_vien.sp_chot_hoc_ky(VARCHAR, VARCHAR)
SECURITY DEFINER;

ALTER PROCEDURE
    quan_ly_sinh_vien.sp_chot_hoc_ky(VARCHAR, VARCHAR)
SET search_path TO pg_catalog, quan_ly_sinh_vien, pg_temp;

REVOKE ALL ON PROCEDURE
    quan_ly_sinh_vien.sp_chot_hoc_ky(VARCHAR, VARCHAR)
FROM PUBLIC;

GRANT EXECUTE ON PROCEDURE
    quan_ly_sinh_vien.sp_chot_hoc_ky(VARCHAR, VARCHAR)
TO dt08_trang_thai_executor;

COMMIT;

-- ============================================================
-- CV13 - Le Thi A Na
-- Trigger bao ve trang thai hoc ky
-- ============================================================

BEGIN;

CREATE OR REPLACE FUNCTION
    quan_ly_sinh_vien.fn_bao_ve_trang_thai_hoc_ky()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path TO pg_catalog, quan_ly_sinh_vien, pg_temp
AS $function$
BEGIN
    -- Hoc ky moi phai o trang thai DANG_MO.
    IF TG_OP = 'INSERT' THEN
        IF NEW.trang_thai IS DISTINCT FROM 'DANG_MO' THEN
            RAISE EXCEPTION
                'Hoc ky moi phai co trang thai DANG_MO.'
                USING ERRCODE = '23514';
        END IF;

        RETURN NEW;
    END IF;

    -- Khong duoc xoa hoc ky da chot.
    IF TG_OP = 'DELETE' THEN
        IF OLD.trang_thai = 'DA_CHOT' THEN
            RAISE EXCEPTION
                'Khong duoc xoa hoc ky da chot.'
                USING ERRCODE = '23514';
        END IF;

        RETURN OLD;
    END IF;

    -- Khong duoc mo lai hoc ky da chot.
    IF OLD.trang_thai = 'DA_CHOT'
       AND NEW.trang_thai IS DISTINCT FROM OLD.trang_thai
    THEN
        RAISE EXCEPTION
            'Khong duoc mo lai hoc ky da chot.'
            USING ERRCODE = '23514';
    END IF;

    -- Kiem tra khi chuyen sang DA_CHOT.
    IF OLD.trang_thai = 'DANG_MO'
       AND NEW.trang_thai = 'DA_CHOT'
    THEN
        -- Chi cho phep thong qua Procedure duoc cap quyen.
        IF current_user <> 'dt08_trang_thai_owner' THEN
            RAISE EXCEPTION
                'Chi duoc chot hoc ky thong qua Procedure duoc cap quyen.'
                USING ERRCODE = '42501';
        END IF;

        -- Tat ca lop hoc phan phai ket thuc.
        IF EXISTS (
            SELECT 1
            FROM quan_ly_sinh_vien.lop_hoc_phan
            WHERE ma_hk = OLD.ma_hk
              AND trang_thai <> 'KET_THUC'
        ) THEN
            RAISE EXCEPTION
                'Hoc ky con lop hoc phan chua ket thuc.'
                USING ERRCODE = '23514';
        END IF;

        -- Tat ca dang ky hoat dong phai hoan tat diem.
        IF EXISTS (
            SELECT 1
            FROM quan_ly_sinh_vien.dang_ky_hoc_phan AS d
            JOIN quan_ly_sinh_vien.lop_hoc_phan AS l
                ON l.ma_lop_hp = d.ma_lop_hp
            WHERE l.ma_hk = OLD.ma_hk
              AND d.trang_thai = 'DA_DANG_KY'
              AND (
                  d.da_chot_diem IS DISTINCT FROM TRUE
                  OR d.diem_chuyen_can IS NULL
                  OR d.diem_giua_ky IS NULL
                  OR d.diem_cuoi_ky IS NULL
                  OR d.diem_hoc_phan IS NULL
                  OR d.diem_chu IS NULL
                  OR d.diem_he_4 IS NULL
                  OR d.dat IS NULL
              )
        ) THEN
            RAISE EXCEPTION
                'Hoc ky con dang ky chua hoan tat diem.'
                USING ERRCODE = '23514';
        END IF;
    END IF;

    RETURN NEW;
END;
$function$;

CREATE OR REPLACE TRIGGER trg_bao_ve_trang_thai_hoc_ky
BEFORE INSERT OR UPDATE OR DELETE
ON quan_ly_sinh_vien.hoc_ky
FOR EACH ROW
EXECUTE FUNCTION
    quan_ly_sinh_vien.fn_bao_ve_trang_thai_hoc_ky();

REVOKE UPDATE ON quan_ly_sinh_vien.hoc_ky
FROM PUBLIC, dt08_trang_thai_executor;

REVOKE UPDATE (trang_thai)
ON quan_ly_sinh_vien.hoc_ky
FROM PUBLIC, dt08_trang_thai_executor;

COMMIT;
-- ============================================================
-- CV13 - Le Thi A Na
-- Trigger bao ve trang thai lop hoc phan
-- ============================================================

BEGIN;

CREATE OR REPLACE FUNCTION
    quan_ly_sinh_vien.fn_bao_ve_trang_thai_lop_hoc_phan()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path TO pg_catalog, quan_ly_sinh_vien, pg_temp
AS $function$
BEGIN
    -- Kiem tra hoc ky cua du lieu cu.
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        IF EXISTS (
            SELECT 1
            FROM quan_ly_sinh_vien.hoc_ky
            WHERE ma_hk = OLD.ma_hk
              AND trang_thai = 'DA_CHOT'
        ) THEN
            RAISE EXCEPTION
                'Khong duoc thay doi lop hoc phan cua hoc ky da chot.'
                USING ERRCODE = '23514';
        END IF;
    END IF;

    -- Kiem tra hoc ky cua du lieu moi.
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        IF EXISTS (
            SELECT 1
            FROM quan_ly_sinh_vien.hoc_ky
            WHERE ma_hk = NEW.ma_hk
              AND trang_thai = 'DA_CHOT'
        ) THEN
            RAISE EXCEPTION
                'Khong duoc dua lop hoc phan vao hoc ky da chot.'
                USING ERRCODE = '23514';
        END IF;
    END IF;

    -- Lop hoc phan moi phai mo dang ky.
    IF TG_OP = 'INSERT' THEN
        IF NEW.trang_thai IS DISTINCT FROM 'MO_DANG_KY' THEN
            RAISE EXCEPTION
                'Lop hoc phan moi phai co trang thai MO_DANG_KY.'
                USING ERRCODE = '23514';
        END IF;

        RETURN NEW;
    END IF;

    -- Xu ly thao tac xoa.
    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;

    -- Kiem tra viec chuyen trang thai.
    IF NEW.trang_thai IS DISTINCT FROM OLD.trang_thai THEN

        IF OLD.trang_thai = 'KET_THUC' THEN
            RAISE EXCEPTION
                'Khong duoc mo lai lop hoc phan da ket thuc.'
                USING ERRCODE = '23514';
        END IF;

        IF NOT (
            (OLD.trang_thai = 'MO_DANG_KY'
             AND NEW.trang_thai = 'DANG_HOC')
            OR
            (OLD.trang_thai = 'DANG_HOC'
             AND NEW.trang_thai = 'KET_THUC')
        ) THEN
            RAISE EXCEPTION
                'Chuyen trang thai lop hoc phan khong hop le.'
                USING ERRCODE = '23514';
        END IF;

        IF current_user <> 'dt08_trang_thai_owner' THEN
            RAISE EXCEPTION
                'Chi duoc chuyen trang thai lop hoc phan qua Procedure.'
                USING ERRCODE = '42501';
        END IF;

    END IF;

    RETURN NEW;
END;
$function$;

CREATE OR REPLACE TRIGGER
    trg_bao_ve_trang_thai_lop_hoc_phan
BEFORE INSERT OR UPDATE OR DELETE
ON quan_ly_sinh_vien.lop_hoc_phan
FOR EACH ROW
EXECUTE FUNCTION
    quan_ly_sinh_vien.fn_bao_ve_trang_thai_lop_hoc_phan();

COMMIT;
BEGIN;

CREATE OR REPLACE PROCEDURE quan_ly_sinh_vien.sp_chuyen_trang_thai_lop_hoc_phan(IN p_ma_lop_hp character varying, IN p_trang_thai_moi character varying)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'quan_ly_sinh_vien', 'pg_temp'
AS $procedure$
DECLARE
    v_ma_hk VARCHAR(20);
    v_trang_thai_hk VARCHAR(20);
    v_lop_hp quan_ly_sinh_vien.lop_hoc_phan%ROWTYPE;
BEGIN
    IF p_ma_lop_hp IS NULL
       OR BTRIM(p_ma_lop_hp) = ''
    THEN
        RAISE EXCEPTION
            'Ma lop hoc phan khong hop le.'
            USING ERRCODE = '22023';
    END IF;

    IF p_trang_thai_moi IS NULL
       OR p_trang_thai_moi NOT IN (
           'MO_DANG_KY',
           'DANG_HOC',
           'KET_THUC'
       )
    THEN
        RAISE EXCEPTION
            'Trang thai moi khong hop le.'
            USING ERRCODE = '22023';
    END IF;

    SELECT ma_hk
    INTO v_ma_hk
    FROM quan_ly_sinh_vien.lop_hoc_phan
    WHERE ma_lop_hp = p_ma_lop_hp;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Lop hoc phan % khong ton tai.',
            p_ma_lop_hp;
    END IF;

    -- Khoa hoc ky truoc.
    SELECT trang_thai
    INTO v_trang_thai_hk
    FROM quan_ly_sinh_vien.hoc_ky
    WHERE ma_hk = v_ma_hk
    FOR UPDATE;

    IF NOT FOUND
       OR v_trang_thai_hk <> 'DANG_MO'
    THEN
        RAISE EXCEPTION
            'Hoc ky khong o trang thai DANG_MO.';
    END IF;

    -- Khoa lop hoc phan.
    SELECT *
    INTO v_lop_hp
    FROM quan_ly_sinh_vien.lop_hoc_phan
    WHERE ma_lop_hp = p_ma_lop_hp
    FOR UPDATE;

    IF NOT FOUND
       OR v_lop_hp.ma_hk IS DISTINCT FROM v_ma_hk
    THEN
        RAISE EXCEPTION
            'Du lieu lop hoc phan da thay doi.';
    END IF;

    IF v_lop_hp.trang_thai = p_trang_thai_moi THEN
        RAISE EXCEPTION
            'Lop hoc phan da o trang thai yeu cau.'
            USING ERRCODE = '23514';
    END IF;

    -- Trigger se kiem tra quy tac chuyen trang thai.
    UPDATE quan_ly_sinh_vien.lop_hoc_phan
    SET trang_thai = p_trang_thai_moi
    WHERE ma_lop_hp = p_ma_lop_hp;

    RAISE NOTICE
        'Lop hoc phan %: % -> %.',
        p_ma_lop_hp,
        v_lop_hp.trang_thai,
        p_trang_thai_moi;
END;
$procedure$
;

ALTER PROCEDURE quan_ly_sinh_vien.sp_chuyen_trang_thai_lop_hoc_phan(VARCHAR, VARCHAR)
    OWNER TO dt08_trang_thai_owner;

REVOKE ALL ON PROCEDURE quan_ly_sinh_vien.sp_chuyen_trang_thai_lop_hoc_phan(VARCHAR, VARCHAR)
    FROM PUBLIC;

GRANT EXECUTE ON PROCEDURE quan_ly_sinh_vien.sp_chuyen_trang_thai_lop_hoc_phan(VARCHAR, VARCHAR)
    TO dt08_trang_thai_executor;

COMMIT;