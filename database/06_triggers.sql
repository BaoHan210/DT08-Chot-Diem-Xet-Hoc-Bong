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
