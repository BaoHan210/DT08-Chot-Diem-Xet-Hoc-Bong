-- DT08 - Vấn đề 4 - Trinh, 18/12/2026
-- PostgreSQL 18 / postgres. Chỉ chạy trên dt08_trigger_review MỚI,
-- đã chạy 01 -> 02 -> 03 -> 04 -> 05 -> 06 (bản rà soát) -> 07.
-- Mỗi PASS chỉ được in sau khi thực thi và kiểm tra kết quả; lỗi bất ngờ dừng.
-- ROLLBACK cuối hoàn tác dữ liệu (sequence có thể tăng).
BEGIN ISOLATION LEVEL READ COMMITTED;
SET LOCAL search_path TO pg_catalog, quan_ly_sinh_vien;
DO $guard$
BEGIN
    IF current_database() <> 'dt08_trigger_review' OR session_user <> 'postgres' THEN
        RAISE EXCEPTION 'Chi chay tren dt08_trigger_review bang postgres.';
    END IF;
    IF (SELECT count(*) FROM dang_ky_hoc_phan) <> 256
       OR (SELECT count(*) FROM hoc_ky WHERE trang_thai='DANG_MO') <> 3
       OR (SELECT count(*) FROM bang_quy_doi_diem) <> 8
       OR EXISTS (SELECT 1 FROM ket_qua_hoc_ky)
       OR EXISTS (SELECT 1 FROM lich_su_dieu_chinh_diem) THEN
        RAISE EXCEPTION 'Can CSDL moi da seed dung du lieu.';
    END IF;
    IF (SELECT count(*) FROM pg_trigger t JOIN pg_class c ON c.oid=t.tgrelid
        JOIN pg_namespace n ON n.oid=c.relnamespace
        WHERE n.nspname='quan_ly_sinh_vien' AND NOT t.tgisinternal AND t.tgenabled='O') <> 9 THEN
        RAISE EXCEPTION 'Can 9 trigger da bat trong ban ra soat.';
    END IF;
END;
$guard$;

-- Lưu lại kết quả để thống kê, chỉ tồn tại trong giao dịch test.
CREATE TEMP TABLE trinh_results(ma text PRIMARY KEY);
CREATE FUNCTION pg_temp.expect_error(p_ma text, p_sql text, p_state text, p_message text)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
    BEGIN
        EXECUTE p_sql;
    EXCEPTION WHEN OTHERS THEN
        IF SQLSTATE <> p_state OR position(p_message IN SQLERRM)=0 THEN
            RAISE EXCEPTION 'FAIL %: mong % / %, nhan % / %',
                p_ma,p_state,p_message,SQLSTATE,SQLERRM;
        END IF;
        INSERT INTO pg_temp.trinh_results VALUES (p_ma);
        RAISE NOTICE 'PASS %: chan dung loi [%] %',p_ma,SQLSTATE,SQLERRM;
        RETURN;
    END;
    RAISE EXCEPTION 'FAIL %: thao tac sai khong bi chan',p_ma;
END;
$$;
CREATE FUNCTION pg_temp.assert_ok(p_ma text,p_ok boolean)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
    IF p_ok IS DISTINCT FROM TRUE THEN RAISE EXCEPTION 'FAIL %',p_ma; END IF;
    INSERT INTO pg_temp.trinh_results VALUES (p_ma);
    RAISE NOTICE 'PASS %: du lieu dung ky vong',p_ma;
END;
$$;

-- 1. Sinh viên: BEFORE INSERT/UPDATE; email NULL hợp lệ.
INSERT INTO sinh_vien(ma_sv,ho_ten,ngay_sinh,gioi_tinh,ma_lop)
VALUES ('TR_TEST','Sinh vien kiem thu','2005-01-01','Nam','L01');
UPDATE sinh_vien SET ho_ten='Da cap nhat' WHERE ma_sv='TR_TEST';
SELECT pg_temp.assert_ok('TG01', EXISTS(SELECT 1 FROM sinh_vien WHERE ma_sv='TR_TEST' AND ho_ten='Da cap nhat' AND email IS NULL));
SELECT pg_temp.expect_error('TG02',$q$INSERT INTO sinh_vien(ma_sv,ho_ten,ngay_sinh,gioi_tinh,ma_lop) VALUES ('TR_BAD',E'\t','2005-01-01','Nam','L01')$q$,'23514','không được để trống');
SELECT pg_temp.expect_error('TG03',$q$UPDATE sinh_vien SET ngay_sinh=CURRENT_DATE WHERE ma_sv='TR_TEST'$q$,'23514','Ngày sinh phải nhỏ hơn');
SELECT pg_temp.assert_ok('TG04', EXISTS(SELECT 1 FROM sinh_vien WHERE ma_sv='TR_TEST' AND ngay_sinh='2005-01-01'));

-- 2. Học kỳ/lớp học phần: BEFORE INSERT/UPDATE/DELETE.
INSERT INTO hoc_ky(ma_hk,ten_hk,nam_hoc,ngay_bat_dau,ngay_ket_thuc)
VALUES ('TR_HK','HK kiem thu','2026-2027','2026-09-01','2027-01-01');
INSERT INTO lop_hoc_phan(ma_lop_hp,ma_mh,ma_hk,si_so_toi_da,trang_thai)
VALUES ('TR_HP','MH01','TR_HK',3,'MO_DANG_KY');
SELECT pg_temp.assert_ok('TG05', EXISTS(SELECT 1 FROM hoc_ky WHERE ma_hk='TR_HK' AND trang_thai='DANG_MO') AND EXISTS(SELECT 1 FROM lop_hoc_phan WHERE ma_lop_hp='TR_HP' AND trang_thai='MO_DANG_KY'));
SELECT pg_temp.expect_error('TG06',$q$INSERT INTO hoc_ky VALUES ('TR_BAD','Bad','2026-2027','2026-09-01','2027-01-01','DA_CHOT')$q$,'23514','Hoc ky moi');
SELECT pg_temp.expect_error('TG07',$q$INSERT INTO lop_hoc_phan(ma_lop_hp,ma_mh,ma_hk,si_so_toi_da,trang_thai) VALUES ('TR_BAD','MH01','TR_HK',3,'KET_THUC')$q$,'23514','Lop hoc phan moi');
SELECT pg_temp.expect_error('TG08',$q$UPDATE lop_hoc_phan SET trang_thai='DANG_HOC' WHERE ma_lop_hp='TR_HP'$q$,'42501','Chi duoc chuyen trang thai');
CALL sp_chuyen_trang_thai_lop_hoc_phan('TR_HP','DANG_HOC');
CALL sp_chuyen_trang_thai_lop_hoc_phan('TR_HP','KET_THUC');
SELECT pg_temp.assert_ok('TG09', EXISTS(SELECT 1 FROM lop_hoc_phan WHERE ma_lop_hp='TR_HP' AND trang_thai='KET_THUC'));
SELECT pg_temp.expect_error('TG10',$q$UPDATE lop_hoc_phan SET trang_thai='DANG_HOC' WHERE ma_lop_hp='TR_HP'$q$,'23514','Khong duoc mo lai');
DELETE FROM lop_hoc_phan WHERE ma_lop_hp='TR_HP';
DELETE FROM hoc_ky WHERE ma_hk='TR_HK';
SELECT pg_temp.assert_ok('TG11', NOT EXISTS(SELECT 1 FROM hoc_ky WHERE ma_hk='TR_HK') AND NOT EXISTS(SELECT 1 FROM lop_hoc_phan WHERE ma_lop_hp='TR_HP'));

-- 3. Sĩ số: AFTER INSERT/UPDATE/DELETE; kiểm tra dữ liệu sau thao tác.
INSERT INTO dang_ky_hoc_phan(ma_sv,ma_lop_hp,loai_dang_ky,trang_thai)
VALUES ('TR_TEST','HP03-02','HOC_MOI','DA_DANG_KY');
SELECT pg_temp.assert_ok('TG12', (SELECT count(*) FROM dang_ky_hoc_phan WHERE ma_lop_hp='HP03-02' AND trang_thai='DA_DANG_KY')=2);
SELECT pg_temp.expect_error('TG13',$q$INSERT INTO dang_ky_hoc_phan(ma_sv,ma_lop_hp,loai_dang_ky,trang_thai) VALUES ('TR_TEST','HP03-01','HOC_MOI','DA_DANG_KY')$q$,'23514','vuot qua si so toi da');
SELECT pg_temp.expect_error('TG14',$q$UPDATE dang_ky_hoc_phan SET ma_lop_hp='HP03-01' WHERE ma_sv='TR_TEST' AND ma_lop_hp='HP03-02'$q$,'23514','vuot qua si so toi da');
SELECT pg_temp.assert_ok('TG15', EXISTS(SELECT 1 FROM dang_ky_hoc_phan WHERE ma_sv='TR_TEST' AND ma_lop_hp='HP03-02') AND (SELECT count(*) FROM dang_ky_hoc_phan WHERE ma_lop_hp='HP03-01' AND trang_thai='DA_DANG_KY')=2);
SELECT pg_temp.expect_error('TG16',$q$UPDATE lop_hoc_phan SET si_so_toi_da=1 WHERE ma_lop_hp='HP03-01'$q$,'23514','Khong duoc giam si so');
SELECT pg_temp.expect_error('TG17',$q$INSERT INTO dang_ky_hoc_phan(ma_sv,ma_lop_hp,loai_dang_ky,trang_thai) VALUES ('TR_TEST','HP03-04','HOC_MOI','DA_DANG_KY')$q$,'23514','khong mo dang ky');
UPDATE dang_ky_hoc_phan SET trang_thai='DA_HUY' WHERE ma_sv='TR_TEST' AND ma_lop_hp='HP03-02';
SELECT pg_temp.assert_ok('TG18', (SELECT count(*) FROM dang_ky_hoc_phan WHERE ma_lop_hp='HP03-02' AND trang_thai='DA_DANG_KY')=1);
SELECT pg_temp.expect_error('TG19',$q$UPDATE dang_ky_hoc_phan SET trang_thai='DA_DANG_KY' WHERE ma_sv='TR_TEST' AND ma_lop_hp='HP03-02'$q$,'23514','Khong duoc dang ky lai');
-- DELETE bản ghi thử chưa chốt: số đăng ký giảm, không bị lỗi sĩ số.
INSERT INTO dang_ky_hoc_phan(ma_sv,ma_lop_hp,loai_dang_ky,trang_thai)
VALUES ('SV042','HP03-02','HOC_MOI','DA_DANG_KY');
DELETE FROM dang_ky_hoc_phan WHERE ma_sv='SV042' AND ma_lop_hp='HP03-02';
SELECT pg_temp.assert_ok('TG20', (SELECT count(*) FROM dang_ky_hoc_phan WHERE ma_lop_hp='HP03-02' AND trang_thai='DA_DANG_KY')=1);

-- 4. Điểm đã chốt: BEFORE INSERT/UPDATE/DELETE; giữ nguyên dữ liệu.
UPDATE dang_ky_hoc_phan SET diem_giua_ky=9,diem_cuoi_ky=9 WHERE ma_sv='SV005' AND ma_lop_hp='HP03-04';
CALL sp_chot_diem_hoc_phan('HP03-04');
SELECT pg_temp.assert_ok('TG21', EXISTS(SELECT 1 FROM dang_ky_hoc_phan WHERE ma_sv='SV005' AND ma_lop_hp='HP03-04' AND da_chot_diem AND diem_hoc_phan=8.9));
SELECT pg_temp.expect_error('TG22',$q$UPDATE dang_ky_hoc_phan SET diem_cuoi_ky=7 WHERE ma_sv='SV005' AND ma_lop_hp='HP03-04'$q$,'23514','Diem da chot chi duoc thay doi');
SELECT pg_temp.expect_error('TG23',$q$UPDATE dang_ky_hoc_phan SET da_chot_diem=FALSE WHERE ma_sv='SV005' AND ma_lop_hp='HP03-04'$q$,'23514','Khong duoc huy trang thai chot diem');
SELECT pg_temp.expect_error('TG24',$q$DELETE FROM dang_ky_hoc_phan WHERE ma_sv='SV005' AND ma_lop_hp='HP03-04'$q$,'23514','Khong duoc xoa dang ky da chot');
SELECT pg_temp.expect_error('TG25',$q$UPDATE dang_ky_hoc_phan SET ma_sv='TR_TEST' WHERE ma_sv='SV005' AND ma_lop_hp='HP03-04'$q$,'23514','Khong duoc thay doi thong tin dang ky da chot');
SELECT pg_temp.expect_error('TG26',$q$UPDATE lop_hoc_phan SET trong_so_chuyen_can=20,trong_so_cuoi_ky=50 WHERE ma_lop_hp='HP03-04'$q$,'23514','Khong duoc thay doi mon, hoc ky hoac trong so');
SELECT pg_temp.assert_ok('TG27', EXISTS(SELECT 1 FROM dang_ky_hoc_phan WHERE ma_sv='SV005' AND ma_lop_hp='HP03-04' AND da_chot_diem AND diem_hoc_phan=8.9));

-- 5. Trạng thái học kỳ và lịch sử: chốt, điều chỉnh thật qua Procedure.
SELECT pg_temp.expect_error('TG28',$q$UPDATE hoc_ky SET trang_thai='DA_CHOT' WHERE ma_hk='HK02'$q$,'42501','Chi duoc chot hoc ky');
CALL sp_chot_hoc_ky('HK02','TEST_TRINH');
SELECT pg_temp.assert_ok('TG29', (SELECT trang_thai FROM hoc_ky WHERE ma_hk='HK02')='DA_CHOT' AND (SELECT count(*) FROM ket_qua_hoc_ky WHERE ma_hk='HK02')=40);
SELECT pg_temp.expect_error('TG30',$q$UPDATE hoc_ky SET trang_thai='DANG_MO' WHERE ma_hk='HK02'$q$,'23514','Khong duoc mo lai hoc ky');
SELECT pg_temp.expect_error('TG31',$q$DELETE FROM hoc_ky WHERE ma_hk='HK02'$q$,'23514','Khong duoc xoa hoc ky');
SELECT pg_temp.expect_error('TG32',$q$UPDATE lop_hoc_phan SET ma_hk='HK02' WHERE ma_lop_hp='HP03-02'$q$,'23514','Khong duoc dua lop hoc phan vao hoc ky da chot');
SELECT pg_temp.expect_error('TG33',$q$INSERT INTO dang_ky_hoc_phan(ma_sv,ma_lop_hp,loai_dang_ky,trang_thai) VALUES ('TR_TEST','HP02-01','HOC_MOI','DA_DANG_KY')$q$,'23514','vao hoc ky da chot');
DO $$
DECLARE v_dk integer;
BEGIN
    SELECT ma_dk INTO STRICT v_dk FROM dang_ky_hoc_phan WHERE ma_sv='SV001' AND ma_lop_hp='HP02-01';
    CALL sp_dieu_chinh_diem(v_dk,3,3,3,session_user::varchar,'TR_TRIGGER_REVIEW');
END;
$$;
SELECT pg_temp.assert_ok('TG34', EXISTS(SELECT 1 FROM lich_su_dieu_chinh_diem h JOIN dang_ky_hoc_phan d USING(ma_dk) WHERE h.ly_do_dieu_chinh='TR_TRIGGER_REVIEW' AND h.diem_hp_cu=9 AND h.diem_hp_moi=3 AND d.diem_hoc_phan=3 AND d.da_chot_diem));
SELECT pg_temp.expect_error('TG35',$q$UPDATE lich_su_dieu_chinh_diem SET ly_do_dieu_chinh='Sua sai' WHERE ly_do_dieu_chinh='TR_TRIGGER_REVIEW'$q$,'23514','Khong duoc sua hoac xoa lich su');
SELECT pg_temp.expect_error('TG36',$q$DELETE FROM lich_su_dieu_chinh_diem WHERE ly_do_dieu_chinh='TR_TRIGGER_REVIEW'$q$,'23514','Khong duoc sua hoac xoa lich su');
SELECT pg_temp.expect_error('TG37',$q$INSERT INTO lich_su_dieu_chinh_diem(ma_dk,ma_kq_hk,diem_hp_cu,diem_hp_moi,diem_tb_he_10_cu,diem_tb_he_10_moi,diem_tb_he_4_cu,diem_tb_he_4_moi,ly_do_dieu_chinh,nguoi_dieu_chinh) SELECT ma_dk,ma_kq_hk,diem_hp_cu,diem_hp_moi,diem_tb_he_10_cu,diem_tb_he_10_moi,diem_tb_he_4_cu,diem_tb_he_4_moi,'Them sai','TEST' FROM lich_su_dieu_chinh_diem WHERE ly_do_dieu_chinh='TR_TRIGGER_REVIEW'$q$,'42501','Chi quy trinh dieu chinh diem');
SELECT pg_temp.assert_ok('TG38', (SELECT count(*) FROM lich_su_dieu_chinh_diem)=1 AND EXISTS(SELECT 1 FROM lich_su_dieu_chinh_diem WHERE ly_do_dieu_chinh='TR_TRIGGER_REVIEW' AND diem_hp_cu=9 AND diem_hp_moi=3));

-- 6. Quy đổi: BEFORE ROW bảo vệ mức đã dùng, AFTER STATEMENT kiểm tra toàn bảng.
UPDATE bang_quy_doi_diem SET diem_tu=diem_tu WHERE diem_chu='A';
SELECT pg_temp.assert_ok('TG39', (SELECT count(*) FROM bang_quy_doi_diem)=8 AND (SELECT diem_tu FROM bang_quy_doi_diem WHERE diem_chu='A')=8.5);
SELECT pg_temp.expect_error('TG40',$q$UPDATE bang_quy_doi_diem SET diem_tu=8.6 WHERE diem_chu='A'$q$,'23514','Khong duoc thay doi muc quy doi da duoc su dung');
SELECT pg_temp.expect_error('TG41',$q$DELETE FROM bang_quy_doi_diem WHERE diem_chu='A'$q$,'23514','Khong duoc thay doi muc quy doi da duoc su dung');
SELECT pg_temp.expect_error('TG42',$q$INSERT INTO bang_quy_doi_diem(diem_tu,diem_den,diem_chu,diem_he_4,xep_loai,dat) VALUES (8.5,8.5,'Z',4,'Test',TRUE)$q$,'23514','Bang quy doi phai co 8 muc');
-- Co lap trigger AFTER de kiem tra ca khoang trong/chong lan.
-- Chi tat BEFORE tren database test, trong giao dich se ROLLBACK.
ALTER TABLE bang_quy_doi_diem DISABLE TRIGGER trg_bao_ve_muc_quy_doi_da_dung;
SELECT pg_temp.expect_error('TG43',$q$UPDATE bang_quy_doi_diem SET diem_tu=8.6 WHERE diem_chu='A'$q$,'23514','bao phu duy nhat');
SELECT pg_temp.expect_error('TG44',$q$UPDATE bang_quy_doi_diem SET diem_tu=8.4 WHERE diem_chu='A'$q$,'23514','bao phu duy nhat');
ALTER TABLE bang_quy_doi_diem ENABLE TRIGGER trg_bao_ve_muc_quy_doi_da_dung;
SELECT pg_temp.assert_ok('TG45', (SELECT count(*) FROM bang_quy_doi_diem)=8 AND (SELECT diem_tu FROM bang_quy_doi_diem WHERE diem_chu='A')=8.5);

DO $$
DECLARE v_pass int;
BEGIN
    SELECT count(*) INTO v_pass FROM pg_temp.trinh_results;
    IF v_pass <> 45 THEN RAISE EXCEPTION 'FAIL: %/45',v_pass; END IF;
    RAISE NOTICE 'TONG KET TRINH TRIGGER: PASS=%/45; FAIL=0',v_pass;
END;
$$;
ROLLBACK;
