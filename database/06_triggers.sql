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
