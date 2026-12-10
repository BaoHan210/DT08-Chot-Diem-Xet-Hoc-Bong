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
