-- DT08 - 09_tests.sql - Tong hop kiem thu (Trinh,Việt)
-- Chay TOAN BO bang pgAdmin 4, F5 mot lan, PostgreSQL 18.
-- Chi tren database dt08_test_tong_hop moi, tai khoan postgres.
-- Chay 01_schema -> 02_indexes -> 03_seed_data -> 04_functions ->
-- 05_procedures -> 06_triggers -> 07_views -> 08_queries truoc.
-- Cac nhom doc lap bang SAVEPOINT; ROLLBACK cuoi khong giu du lieu test.
-- Sequence/identity co the tang du rollback. Khong chay tren CSDL that.
-- Neu co ERROR/FAIL: dung, chay ROLLBACK; rieng, doc loi va sua/bao nhom.
-- Kiem thu hai phien: xem huong dan rieng, KHONG chay chung bang F5.
BEGIN ISOLATION LEVEL READ COMMITTED;
SET LOCAL search_path TO pg_catalog, quan_ly_sinh_vien;
DO $guard$
BEGIN
    IF current_database() <> 'dt08_test_tong_hop' OR session_user <> 'postgres' THEN
        RAISE EXCEPTION 'Chi chay tren dt08_test_tong_hop bang postgres.';
    END IF;
    IF (SELECT count(*) FROM hoc_ky WHERE trang_thai='DANG_MO') <> 3
       OR (SELECT count(*) FROM lop_hoc_phan) <> 13
       OR (SELECT count(*) FROM dang_ky_hoc_phan) <> 256
       OR (SELECT count(*) FROM mon_hoc) <> 25
       OR (SELECT count(*) FROM bang_quy_doi_diem) <> 8
       OR EXISTS (SELECT 1 FROM ket_qua_hoc_ky)
       OR EXISTS (SELECT 1 FROM lich_su_dieu_chinh_diem)
       OR EXISTS (SELECT 1 FROM dot_xet_hoc_bong) THEN
        RAISE EXCEPTION 'Du lieu nen khong dung; dung CSDL moi da seed.';
    END IF;
END;
$guard$;

-- ===== BINH =====
SAVEPOINT test_binh;
-- BINH: tai dung 4 nhom tu anh minh chung, khong phai file goc.
DO $binh$
BEGIN
    INSERT INTO sinh_vien(ma_sv,ho_ten,ngay_sinh,gioi_tinh,ma_lop)
    VALUES ('TEST_BINH','Sinh vien test','2005-01-01','Nam','L01');
    UPDATE sinh_vien SET ho_ten='Sinh vien da cap nhat' WHERE ma_sv='TEST_BINH';
    IF NOT EXISTS (SELECT 1 FROM sinh_vien WHERE ma_sv='TEST_BINH' AND ho_ten='Sinh vien da cap nhat') THEN
        RAISE EXCEPTION 'FAIL BINH01'; END IF;
    RAISE NOTICE 'PASS BINH01: them va cap nhat hop le';
    BEGIN
        INSERT INTO sinh_vien(ma_sv,ho_ten,ngay_sinh,gioi_tinh,ma_lop)
        VALUES ('TEST_BINH2',E'\t','2005-01-01','Nam','L01');
        RAISE EXCEPTION 'FAIL BINH02';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'Mã sinh viên, họ tên,%' THEN RAISE; END IF;
        RAISE NOTICE 'PASS BINH02: chan ho ten trong';
    END;
    BEGIN
        INSERT INTO sinh_vien(ma_sv,ho_ten,ngay_sinh,gioi_tinh,ma_lop)
        VALUES ('TEST_BINH3','Test',CURRENT_DATE,'Nam','L01');
        RAISE EXCEPTION 'FAIL BINH03';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM <> 'Ngày sinh phải nhỏ hơn ngày hiện tại.' THEN RAISE; END IF;
        RAISE NOTICE 'PASS BINH03: chan ngay sinh hom nay';
    END;
    BEGIN
        UPDATE sinh_vien SET ngay_sinh=CURRENT_DATE+1 WHERE ma_sv='TEST_BINH';
        RAISE EXCEPTION 'FAIL BINH04';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM <> 'Ngày sinh phải nhỏ hơn ngày hiện tại.' THEN RAISE; END IF;
        RAISE NOTICE 'PASS BINH04: chan ngay sinh tuong lai';
    END;
    IF NOT EXISTS (SELECT 1 FROM sinh_vien WHERE ma_sv='TEST_BINH' AND ngay_sinh='2005-01-01') THEN RAISE EXCEPTION 'FAIL BINH: du lieu sai'; END IF;
    RAISE NOTICE 'TONG KET BINH: PASS=4/4';
END;
$binh$;

ROLLBACK TO SAVEPOINT test_binh;
RELEASE SAVEPOINT test_binh;

-- ===== NA =====
SAVEPOINT test_na;
-- NA - kiem thu trang thai hoc ky va lop hoc phan, 12/12/2026
-- Baseline main 9846941; chay bang postgres tren CSDL test moi, seed CV09.
-- Moi nhom duoc rollback bang subtransaction; sequence co the tang.
-- Khi Trinh tich hop, dieu chinh ten CSDL test va giu cac khoi doc lap.

DO $na$
DECLARE
    v_pass integer := 0;
    v_fail integer := 0;
    v_hk jsonb;
    v_lhp jsonb;
    v_kq jsonb;
BEGIN
    IF current_database() <> 'dt08_test_tong_hop' THEN
        RAISE EXCEPTION 'Chi chay tren dt08_test_tong_hop';
    END IF;
    IF (SELECT COUNT(*) FROM quan_ly_sinh_vien.hoc_ky WHERE trang_thai='DANG_MO') <> 3
       OR (SELECT COUNT(*) FROM quan_ly_sinh_vien.lop_hoc_phan) <> 13
       OR (SELECT COUNT(*) FROM quan_ly_sinh_vien.ket_qua_hoc_ky) <> 0 THEN
        RAISE EXCEPTION 'Du lieu nen khong dung';
    END IF;
    SELECT jsonb_agg(to_jsonb(h) ORDER BY ma_hk) INTO v_hk FROM quan_ly_sinh_vien.hoc_ky h;
    SELECT jsonb_agg(to_jsonb(l) ORDER BY ma_lop_hp) INTO v_lhp FROM quan_ly_sinh_vien.lop_hoc_phan l;
    SELECT COALESCE(jsonb_agg(to_jsonb(k) ORDER BY ma_kq_hk),'[]'::jsonb) INTO v_kq FROM quan_ly_sinh_vien.ket_qua_hoc_ky k;

    -- KT01 - Chuyen trang thai hop le
    BEGIN
        CALL quan_ly_sinh_vien.sp_chuyen_trang_thai_lop_hoc_phan('HP03-01', 'DANG_HOC');
        IF NOT COALESCE(((SELECT trang_thai FROM quan_ly_sinh_vien.lop_hoc_phan WHERE ma_lop_hp='HP03-01') = 'DANG_HOC'), FALSE) THEN RAISE EXCEPTION 'Kiem tra du lieu khong dat'; END IF;
        CALL quan_ly_sinh_vien.sp_chuyen_trang_thai_lop_hoc_phan('HP03-01', 'KET_THUC');
        IF NOT COALESCE(((SELECT trang_thai FROM quan_ly_sinh_vien.lop_hoc_phan WHERE ma_lop_hp='HP03-01') = 'KET_THUC'), FALSE) THEN RAISE EXCEPTION 'Kiem tra du lieu khong dat'; END IF;
        RAISE EXCEPTION USING ERRCODE='ZNA01', MESSAGE='NA_ROLLBACK_OK';
    EXCEPTION
        WHEN SQLSTATE 'ZNA01' THEN
            v_pass := v_pass + 1;
            RAISE NOTICE 'PASS: KT01 - Chuyen trang thai hop le';
        WHEN OTHERS THEN
            v_fail := v_fail + 1;
            RAISE WARNING 'FAIL: KT01 - Chuyen trang thai hop le | % | %', SQLSTATE, SQLERRM;
    END;

    -- KT02 - Chuyen trang thai khong hop le
    BEGIN
        BEGIN
            CALL quan_ly_sinh_vien.sp_chuyen_trang_thai_lop_hoc_phan('HP03-02', 'KET_THUC');
            RAISE EXCEPTION 'FAIL: thao tac khong bi chan';
        EXCEPTION WHEN SQLSTATE '23514' THEN
            IF SQLERRM <> 'Chuyen trang thai lop hoc phan khong hop le.' THEN RAISE; END IF;
        END;
        BEGIN
            CALL quan_ly_sinh_vien.sp_chuyen_trang_thai_lop_hoc_phan('HP03-04', 'DANG_HOC');
            RAISE EXCEPTION 'FAIL: thao tac khong bi chan';
        EXCEPTION WHEN SQLSTATE '23514' THEN
            IF SQLERRM <> 'Khong duoc mo lai lop hoc phan da ket thuc.' THEN RAISE; END IF;
        END;
        BEGIN
            UPDATE quan_ly_sinh_vien.lop_hoc_phan SET trang_thai='DANG_HOC' WHERE ma_lop_hp='HP03-01';
            RAISE EXCEPTION 'FAIL: thao tac khong bi chan';
        EXCEPTION WHEN SQLSTATE '42501' THEN
            IF SQLERRM <> 'Chi duoc chuyen trang thai lop hoc phan qua Procedure.' THEN RAISE; END IF;
        END;
        RAISE EXCEPTION USING ERRCODE='ZNA01', MESSAGE='NA_ROLLBACK_OK';
    EXCEPTION
        WHEN SQLSTATE 'ZNA01' THEN
            v_pass := v_pass + 1;
            RAISE NOTICE 'PASS: KT02 - Chuyen trang thai khong hop le';
        WHEN OTHERS THEN
            v_fail := v_fail + 1;
            RAISE WARNING 'FAIL: KT02 - Chuyen trang thai khong hop le | % | %', SQLSTATE, SQLERRM;
    END;

    -- KT03 - INSERT sai trang thai
    BEGIN
        BEGIN
            INSERT INTO quan_ly_sinh_vien.hoc_ky(ma_hk,ten_hk,nam_hoc,ngay_bat_dau,ngay_ket_thuc,trang_thai) SELECT 'NA_TEST_HK',ten_hk,nam_hoc,ngay_bat_dau,ngay_ket_thuc,'DA_CHOT' FROM quan_ly_sinh_vien.hoc_ky WHERE ma_hk='HK03';
            RAISE EXCEPTION 'FAIL: thao tac khong bi chan';
        EXCEPTION WHEN SQLSTATE '23514' THEN
            IF SQLERRM <> 'Hoc ky moi phai co trang thai DANG_MO.' THEN RAISE; END IF;
        END;
        BEGIN
            INSERT INTO quan_ly_sinh_vien.lop_hoc_phan(ma_lop_hp,ma_mh,ma_hk,si_so_toi_da,trang_thai) SELECT 'NA_TEST_HP',ma_mh,ma_hk,si_so_toi_da,'KET_THUC' FROM quan_ly_sinh_vien.lop_hoc_phan WHERE ma_lop_hp='HP03-03';
            RAISE EXCEPTION 'FAIL: thao tac khong bi chan';
        EXCEPTION WHEN SQLSTATE '23514' THEN
            IF SQLERRM <> 'Lop hoc phan moi phai co trang thai MO_DANG_KY.' THEN RAISE; END IF;
        END;
        RAISE EXCEPTION USING ERRCODE='ZNA01', MESSAGE='NA_ROLLBACK_OK';
    EXCEPTION
        WHEN SQLSTATE 'ZNA01' THEN
            v_pass := v_pass + 1;
            RAISE NOTICE 'PASS: KT03 - INSERT sai trang thai';
        WHEN OTHERS THEN
            v_fail := v_fail + 1;
            RAISE WARNING 'FAIL: KT03 - INSERT sai trang thai | % | %', SQLSTATE, SQLERRM;
    END;

    -- KT04 - Dong lop dang hoc
    BEGIN
        CALL quan_ly_sinh_vien.sp_chuyen_trang_thai_lop_hoc_phan('HP03-03', 'KET_THUC');
        IF NOT COALESCE(((SELECT trang_thai FROM quan_ly_sinh_vien.lop_hoc_phan WHERE ma_lop_hp='HP03-03') = 'KET_THUC'), FALSE) THEN RAISE EXCEPTION 'Kiem tra du lieu khong dat'; END IF;
        BEGIN
            CALL quan_ly_sinh_vien.sp_chuyen_trang_thai_lop_hoc_phan('HP03-03', 'KET_THUC');
            RAISE EXCEPTION 'FAIL: thao tac khong bi chan';
        EXCEPTION WHEN SQLSTATE '23514' THEN
            IF SQLERRM <> 'Lop hoc phan da o trang thai yeu cau.' THEN RAISE; END IF;
        END;
        RAISE EXCEPTION USING ERRCODE='ZNA01', MESSAGE='NA_ROLLBACK_OK';
    EXCEPTION
        WHEN SQLSTATE 'ZNA01' THEN
            v_pass := v_pass + 1;
            RAISE NOTICE 'PASS: KT04 - Dong lop dang hoc';
        WHEN OTHERS THEN
            v_fail := v_fail + 1;
            RAISE WARNING 'FAIL: KT04 - Dong lop dang hoc | % | %', SQLSTATE, SQLERRM;
    END;

    -- KT05 - Chot hoc ky du dieu kien
    BEGIN
        CALL quan_ly_sinh_vien.sp_chot_hoc_ky('HK01', 'NA TEST');
        CALL quan_ly_sinh_vien.sp_chot_hoc_ky('HK02', 'NA TEST');
        IF NOT COALESCE(((SELECT COUNT(*) FROM quan_ly_sinh_vien.ket_qua_hoc_ky WHERE ma_hk='HK01')=8), FALSE) THEN RAISE EXCEPTION 'Kiem tra du lieu khong dat'; END IF;
        IF NOT COALESCE(((SELECT COUNT(*) FROM quan_ly_sinh_vien.ket_qua_hoc_ky WHERE ma_hk='HK02')=40), FALSE) THEN RAISE EXCEPTION 'Kiem tra du lieu khong dat'; END IF;
        IF NOT COALESCE(((SELECT COUNT(*) FROM quan_ly_sinh_vien.hoc_ky WHERE trang_thai='DA_CHOT' AND ma_hk IN ('HK01','HK02'))=2), FALSE) THEN RAISE EXCEPTION 'Kiem tra du lieu khong dat'; END IF;
        RAISE EXCEPTION USING ERRCODE='ZNA01', MESSAGE='NA_ROLLBACK_OK';
    EXCEPTION
        WHEN SQLSTATE 'ZNA01' THEN
            v_pass := v_pass + 1;
            RAISE NOTICE 'PASS: KT05 - Chot hoc ky du dieu kien';
        WHEN OTHERS THEN
            v_fail := v_fail + 1;
            RAISE WARNING 'FAIL: KT05 - Chot hoc ky du dieu kien | % | %', SQLSTATE, SQLERRM;
    END;

    -- KT06 - Con lop chua ket thuc
    BEGIN
        BEGIN
            CALL quan_ly_sinh_vien.sp_chot_hoc_ky('HK03', 'NA TEST');
            RAISE EXCEPTION 'FAIL: thao tac khong bi chan';
        EXCEPTION WHEN SQLSTATE 'P0001' THEN
            IF SQLERRM <> 'Hoc ky HK03 con lop hoc phan chua ket thuc.' THEN RAISE; END IF;
        END;
        RAISE EXCEPTION USING ERRCODE='ZNA01', MESSAGE='NA_ROLLBACK_OK';
    EXCEPTION
        WHEN SQLSTATE 'ZNA01' THEN
            v_pass := v_pass + 1;
            RAISE NOTICE 'PASS: KT06 - Con lop chua ket thuc';
        WHEN OTHERS THEN
            v_fail := v_fail + 1;
            RAISE WARNING 'FAIL: KT06 - Con lop chua ket thuc | % | %', SQLSTATE, SQLERRM;
    END;

    -- KT07 - Con dang ky chua hoan tat diem
    BEGIN
        CALL quan_ly_sinh_vien.sp_chuyen_trang_thai_lop_hoc_phan('HP03-01', 'DANG_HOC');
        CALL quan_ly_sinh_vien.sp_chuyen_trang_thai_lop_hoc_phan('HP03-01', 'KET_THUC');
        CALL quan_ly_sinh_vien.sp_chuyen_trang_thai_lop_hoc_phan('HP03-02', 'DANG_HOC');
        CALL quan_ly_sinh_vien.sp_chuyen_trang_thai_lop_hoc_phan('HP03-02', 'KET_THUC');
        CALL quan_ly_sinh_vien.sp_chuyen_trang_thai_lop_hoc_phan('HP03-03', 'KET_THUC');
        IF NOT COALESCE((NOT EXISTS (SELECT 1 FROM quan_ly_sinh_vien.lop_hoc_phan WHERE ma_hk='HK03' AND trang_thai<>'KET_THUC')), FALSE) THEN RAISE EXCEPTION 'Kiem tra du lieu khong dat'; END IF;
        BEGIN
            CALL quan_ly_sinh_vien.sp_chot_hoc_ky('HK03', 'NA TEST');
            RAISE EXCEPTION 'FAIL: thao tac khong bi chan';
        EXCEPTION WHEN SQLSTATE 'P0001' THEN
            IF SQLERRM <> 'Hoc ky HK03 con dang ky chua hoan tat diem.' THEN RAISE; END IF;
        END;
        IF NOT COALESCE(((SELECT COUNT(*) FROM quan_ly_sinh_vien.ket_qua_hoc_ky WHERE ma_hk='HK03')=0), FALSE) THEN RAISE EXCEPTION 'Kiem tra du lieu khong dat'; END IF;
        RAISE EXCEPTION USING ERRCODE='ZNA01', MESSAGE='NA_ROLLBACK_OK';
    EXCEPTION
        WHEN SQLSTATE 'ZNA01' THEN
            v_pass := v_pass + 1;
            RAISE NOTICE 'PASS: KT07 - Con dang ky chua hoan tat diem';
        WHEN OTHERS THEN
            v_fail := v_fail + 1;
            RAISE WARNING 'FAIL: KT07 - Con dang ky chua hoan tat diem | % | %', SQLSTATE, SQLERRM;
    END;

    -- KT08 - Bao ve hoc ky da chot
    BEGIN
        BEGIN
            UPDATE quan_ly_sinh_vien.hoc_ky SET trang_thai='DA_CHOT' WHERE ma_hk='HK01';
            RAISE EXCEPTION 'FAIL: thao tac khong bi chan';
        EXCEPTION WHEN SQLSTATE '42501' THEN
            IF SQLERRM <> 'Chi duoc chot hoc ky thong qua Procedure duoc cap quyen.' THEN RAISE; END IF;
        END;
        CALL quan_ly_sinh_vien.sp_chot_hoc_ky('HK01', 'NA TEST');
        BEGIN
            UPDATE quan_ly_sinh_vien.hoc_ky SET trang_thai='DANG_MO' WHERE ma_hk='HK01';
            RAISE EXCEPTION 'FAIL: thao tac khong bi chan';
        EXCEPTION WHEN SQLSTATE '23514' THEN
            IF SQLERRM <> 'Khong duoc mo lai hoc ky da chot.' THEN RAISE; END IF;
        END;
        BEGIN
            DELETE FROM quan_ly_sinh_vien.hoc_ky WHERE ma_hk='HK01';
            RAISE EXCEPTION 'FAIL: thao tac khong bi chan';
        EXCEPTION WHEN SQLSTATE '23514' THEN
            IF SQLERRM <> 'Khong duoc xoa hoc ky da chot.' THEN RAISE; END IF;
        END;
        BEGIN
            UPDATE quan_ly_sinh_vien.lop_hoc_phan SET trang_thai='DANG_HOC' WHERE ma_lop_hp='HP01-01';
            RAISE EXCEPTION 'FAIL: thao tac khong bi chan';
        EXCEPTION WHEN SQLSTATE '23514' THEN
            IF SQLERRM <> 'Khong duoc thay doi lop hoc phan cua hoc ky da chot.' THEN RAISE; END IF;
        END;
        BEGIN
            DELETE FROM quan_ly_sinh_vien.lop_hoc_phan WHERE ma_lop_hp='HP01-01';
            RAISE EXCEPTION 'FAIL: thao tac khong bi chan';
        EXCEPTION WHEN SQLSTATE '23514' THEN
            IF SQLERRM <> 'Khong duoc thay doi lop hoc phan cua hoc ky da chot.' THEN RAISE; END IF;
        END;
        BEGIN
            UPDATE quan_ly_sinh_vien.lop_hoc_phan SET ma_hk='HK01' WHERE ma_lop_hp='HP03-01';
            RAISE EXCEPTION 'FAIL: thao tac khong bi chan';
        EXCEPTION WHEN SQLSTATE '23514' THEN
            IF SQLERRM <> 'Khong duoc dua lop hoc phan vao hoc ky da chot.' THEN RAISE; END IF;
        END;
        BEGIN
            INSERT INTO quan_ly_sinh_vien.lop_hoc_phan(ma_lop_hp,ma_mh,ma_hk,si_so_toi_da,trang_thai) SELECT 'NA_TEST_HP',ma_mh,'HK01',si_so_toi_da,'MO_DANG_KY' FROM quan_ly_sinh_vien.lop_hoc_phan WHERE ma_lop_hp='HP03-03';
            RAISE EXCEPTION 'FAIL: thao tac khong bi chan';
        EXCEPTION WHEN SQLSTATE '23514' THEN
            IF SQLERRM <> 'Khong duoc dua lop hoc phan vao hoc ky da chot.' THEN RAISE; END IF;
        END;
        RAISE EXCEPTION USING ERRCODE='ZNA01', MESSAGE='NA_ROLLBACK_OK';
    EXCEPTION
        WHEN SQLSTATE 'ZNA01' THEN
            v_pass := v_pass + 1;
            RAISE NOTICE 'PASS: KT08 - Bao ve hoc ky da chot';
        WHEN OTHERS THEN
            v_fail := v_fail + 1;
            RAISE WARNING 'FAIL: KT08 - Bao ve hoc ky da chot | % | %', SQLSTATE, SQLERRM;
    END;

    -- KT09 - Phan quyen executor
    BEGIN
        IF NOT COALESCE((NOT has_column_privilege('dt08_trang_thai_executor','quan_ly_sinh_vien.hoc_ky','trang_thai','UPDATE')), FALSE) THEN RAISE EXCEPTION 'Kiem tra du lieu khong dat'; END IF;
        IF NOT COALESCE((NOT has_column_privilege('dt08_trang_thai_executor','quan_ly_sinh_vien.lop_hoc_phan','trang_thai','UPDATE')), FALSE) THEN RAISE EXCEPTION 'Kiem tra du lieu khong dat'; END IF;
        IF NOT COALESCE((has_function_privilege('dt08_trang_thai_executor','quan_ly_sinh_vien.sp_chot_hoc_ky(varchar,varchar)','EXECUTE')), FALSE) THEN RAISE EXCEPTION 'Kiem tra du lieu khong dat'; END IF;
        IF NOT COALESCE((has_function_privilege('dt08_trang_thai_executor','quan_ly_sinh_vien.sp_chuyen_trang_thai_lop_hoc_phan(varchar,varchar)','EXECUTE')), FALSE) THEN RAISE EXCEPTION 'Kiem tra du lieu khong dat'; END IF;
        SET LOCAL ROLE dt08_trang_thai_executor;
        CALL quan_ly_sinh_vien.sp_chuyen_trang_thai_lop_hoc_phan('HP03-01', 'DANG_HOC');
        CALL quan_ly_sinh_vien.sp_chot_hoc_ky('HK01', 'NA TEST');
        RESET ROLE;
        IF NOT COALESCE(((SELECT trang_thai FROM quan_ly_sinh_vien.lop_hoc_phan WHERE ma_lop_hp='HP03-01') = 'DANG_HOC'), FALSE) THEN RAISE EXCEPTION 'Kiem tra du lieu khong dat'; END IF;
        IF NOT COALESCE(((SELECT COUNT(*) FROM quan_ly_sinh_vien.ket_qua_hoc_ky WHERE ma_hk='HK01')=8), FALSE) THEN RAISE EXCEPTION 'Kiem tra du lieu khong dat'; END IF;
        RAISE EXCEPTION USING ERRCODE='ZNA01', MESSAGE='NA_ROLLBACK_OK';
    EXCEPTION
        WHEN SQLSTATE 'ZNA01' THEN
            v_pass := v_pass + 1;
            RAISE NOTICE 'PASS: KT09 - Phan quyen executor';
        WHEN OTHERS THEN
            v_fail := v_fail + 1;
            RAISE WARNING 'FAIL: KT09 - Phan quyen executor | % | %', SQLSTATE, SQLERRM;
    END;

    -- KT10 - Du lieu sau hoan tac
    BEGIN
        IF NOT COALESCE(((SELECT jsonb_agg(to_jsonb(h) ORDER BY ma_hk) FROM quan_ly_sinh_vien.hoc_ky h)=v_hk), FALSE) THEN RAISE EXCEPTION 'Kiem tra du lieu khong dat'; END IF;
        IF NOT COALESCE(((SELECT jsonb_agg(to_jsonb(l) ORDER BY ma_lop_hp) FROM quan_ly_sinh_vien.lop_hoc_phan l)=v_lhp), FALSE) THEN RAISE EXCEPTION 'Kiem tra du lieu khong dat'; END IF;
        IF NOT COALESCE(((SELECT COALESCE(jsonb_agg(to_jsonb(k) ORDER BY ma_kq_hk),'[]'::jsonb) FROM quan_ly_sinh_vien.ket_qua_hoc_ky k)=v_kq), FALSE) THEN RAISE EXCEPTION 'Kiem tra du lieu khong dat'; END IF;
        RAISE EXCEPTION USING ERRCODE='ZNA01', MESSAGE='NA_ROLLBACK_OK';
    EXCEPTION
        WHEN SQLSTATE 'ZNA01' THEN
            v_pass := v_pass + 1;
            RAISE NOTICE 'PASS: KT10 - Du lieu sau hoan tac';
        WHEN OTHERS THEN
            v_fail := v_fail + 1;
            RAISE WARNING 'FAIL: KT10 - Du lieu sau hoan tac | % | %', SQLSTATE, SQLERRM;
    END;
    RAISE NOTICE 'TONG KET NA: PASS=%/10, FAIL=%/10', v_pass, v_fail;
    IF v_pass <> 10 OR v_fail <> 0 THEN RAISE EXCEPTION 'FAIL NA: tong ket khong dat'; END IF;
END;
$na$;

ROLLBACK TO SAVEPOINT test_na;
RELEASE SAVEPOINT test_na;

-- ===== VIET =====
SAVEPOINT test_viet;


DO $test$
DECLARE
    v_pass integer := 0;
    v_fail integer := 0;
    v_ma_dk integer;
BEGIN
    -- [TC1] Dang ky hop le: SV042 (DANG_HOC) dang ky HP03-02 (MO_DANG_KY, con cho)
    BEGIN
        CALL quan_ly_sinh_vien.sp_dang_ky_hoc_phan('SV042', 'HP03-02', 'HOC_MOI', v_ma_dk);
        IF v_ma_dk IS NOT NULL AND EXISTS (SELECT 1 FROM dang_ky_hoc_phan WHERE ma_dk=v_ma_dk AND ma_sv='SV042' AND ma_lop_hp='HP03-02' AND trang_thai='DA_DANG_KY') THEN
            v_pass := v_pass + 1;
            RAISE NOTICE 'PASS VIET-TC1: Dang ky hop le (ma_dk = %)', v_ma_dk;
        ELSE
            v_fail := v_fail + 1;
            RAISE NOTICE 'FAIL VIET-TC1: ma_dk bi NULL';
        END IF;
    EXCEPTION WHEN OTHERS THEN
        v_fail := v_fail + 1;
        RAISE NOTICE 'FAIL VIET-TC1: % - %', SQLSTATE, SQLERRM;
    END;

    -- [TC2] Dang ky trung: SV001 da co dang ky HP03-01
    BEGIN
        CALL quan_ly_sinh_vien.sp_dang_ky_hoc_phan('SV001', 'HP03-01', 'HOC_MOI', v_ma_dk);
        v_fail := v_fail + 1;
        RAISE NOTICE 'FAIL VIET-TC2: Cho phep dang ky trung';
    EXCEPTION WHEN OTHERS THEN
        v_pass := v_pass + 1;
        IF SQLSTATE <> '23505' OR SQLERRM NOT LIKE '%đã có đăng ký%' THEN RAISE; END IF;
        RAISE NOTICE 'PASS VIET-TC2: Chan dang ky trung (% - %)', SQLSTATE, SQLERRM;
    END;

    -- [TC3] Lop dong dang ky: HP03-04 dang o trang thai KET_THUC
    BEGIN
        CALL quan_ly_sinh_vien.sp_dang_ky_hoc_phan('SV042', 'HP03-04', 'HOC_MOI', v_ma_dk);
        v_fail := v_fail + 1;
        RAISE NOTICE 'FAIL VIET-TC3: Cho phep dang ky lop da dong';
    EXCEPTION WHEN OTHERS THEN
        v_pass := v_pass + 1;
        IF SQLSTATE <> 'P0001' OR SQLERRM NOT LIKE '%không mở đăng ký%' THEN RAISE; END IF;
        RAISE NOTICE 'PASS VIET-TC3: Chan dang ky lop da dong (% - %)', SQLSTATE, SQLERRM;
    END;

    -- [TC4] Lop du si so: HP03-01 co si_so_toi_da = 2 va da du 2 SV (SV001, SV002)
    BEGIN
        CALL quan_ly_sinh_vien.sp_dang_ky_hoc_phan('SV042', 'HP03-01', 'HOC_MOI', v_ma_dk);
        v_fail := v_fail + 1;
        RAISE NOTICE 'FAIL VIET-TC4: Cho phep dang ky khi lop da du si so';
    EXCEPTION WHEN OTHERS THEN
        v_pass := v_pass + 1;
        IF SQLSTATE <> 'P0001' OR SQLERRM NOT LIKE '%đã đủ sĩ số%' THEN RAISE; END IF;
        RAISE NOTICE 'PASS VIET-TC4: Chan dang ky khi du si so (% - %)', SQLSTATE, SQLERRM;
    END;

    RAISE NOTICE 'TONG KET VIET (TUAN TU): PASS=%/4, FAIL=%', v_pass, v_fail;
    IF v_pass <> 4 OR v_fail <> 0 THEN RAISE EXCEPTION 'FAIL VIET'; END IF;
END;
$test$;


-- Bo sung ca Trigger si so (khong thay the kiem thu dong thoi).
DO $v$
BEGIN
    BEGIN
        INSERT INTO dang_ky_hoc_phan(ma_sv,ma_lop_hp,loai_dang_ky,trang_thai)
        VALUES ('SV042','HP03-01','HOC_MOI','DA_DANG_KY');
        RAISE EXCEPTION 'FAIL VIET05';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE '%vuot qua si so toi da%' THEN RAISE; END IF;
    END;
    IF (SELECT count(*) FROM dang_ky_hoc_phan WHERE ma_lop_hp='HP03-01' AND trang_thai='DA_DANG_KY') <> 2 THEN RAISE EXCEPTION 'FAIL VIET05'; END IF;
    RAISE NOTICE 'PASS VIET05: Trigger chan INSERT vuot si so';
    DELETE FROM dang_ky_hoc_phan WHERE ma_sv='SV042' AND ma_lop_hp='HP03-02';
    IF NOT FOUND THEN RAISE EXCEPTION 'FAIL VIET06'; END IF;
    RAISE NOTICE 'PASS VIET06: Trigger cho giam si so';
END;
$v$;

ROLLBACK TO SAVEPOINT test_viet;
RELEASE SAVEPOINT test_viet;

-- ===== HAN =====
SAVEPOINT test_han;
-- HAN: tai dung/bo sung kiem thu theo ma nguon, chua co file test goc.
DO $han$
DECLARE v_old jsonb; v_new jsonb;
BEGIN
    IF fn_tinh_diem_hoc_phan('HP02-01',8,9,9) IS DISTINCT FROM 8.9 THEN RAISE EXCEPTION 'FAIL HAN01'; END IF;
    RAISE NOTICE 'PASS HAN01: tinh diem co trong so';
    BEGIN
        PERFORM fn_tinh_diem_hoc_phan('HP02-01',NULL,9,9);
        RAISE EXCEPTION 'FAIL HAN02';
    EXCEPTION WHEN SQLSTATE 'P0001' THEN
        IF SQLERRM <> 'Diem thanh phan khong duoc de trong.' THEN RAISE; END IF;
    END;
    RAISE NOTICE 'PASS HAN02: chan diem thieu';
    -- Tao lop test MO_DANG_KY, dang ky truoc khi dong lop.
    -- Trigger ra soat 18/12 chan INSERT truc tiep vao lop da dong.
    INSERT INTO lop_hoc_phan(ma_lop_hp,ma_mh,ma_hk,si_so_toi_da,trang_thai)
    VALUES ('TR_HAN_HP','MH10','HK03',45,'MO_DANG_KY');
    INSERT INTO dang_ky_hoc_phan(ma_sv,ma_lop_hp,loai_dang_ky,trang_thai,diem_chuyen_can,diem_giua_ky,diem_cuoi_ky)
    VALUES ('SV005','TR_HAN_HP','HOC_MOI','DA_DANG_KY',8,9,9),
           ('SV042','TR_HAN_HP','HOC_MOI','DA_DANG_KY',8,NULL,NULL);
    CALL sp_chuyen_trang_thai_lop_hoc_phan('TR_HAN_HP','DANG_HOC');
    CALL sp_chuyen_trang_thai_lop_hoc_phan('TR_HAN_HP','KET_THUC');
    SELECT jsonb_agg(to_jsonb(d) ORDER BY ma_dk) INTO v_old FROM dang_ky_hoc_phan d WHERE ma_lop_hp='TR_HAN_HP';
    BEGIN
        CALL sp_chot_diem_hoc_phan('TR_HAN_HP');
        RAISE EXCEPTION 'FAIL HAN03';
    EXCEPTION WHEN SQLSTATE 'P0001' THEN
        IF SQLERRM NOT LIKE '%SV042 chưa có đủ điểm thành phần.%' THEN RAISE; END IF;
    END;
    SELECT jsonb_agg(to_jsonb(d) ORDER BY ma_dk) INTO v_new FROM dang_ky_hoc_phan d WHERE ma_lop_hp='TR_HAN_HP';
    IF v_new IS DISTINCT FROM v_old THEN RAISE EXCEPTION 'FAIL HAN03: rollback'; END IF;
    RAISE NOTICE 'PASS HAN03: rollback khi chot diem thieu thanh phan';
    UPDATE dang_ky_hoc_phan SET diem_giua_ky=9,diem_cuoi_ky=9 WHERE ma_sv='SV042' AND ma_lop_hp='TR_HAN_HP';
    CALL sp_chot_diem_hoc_phan('TR_HAN_HP');
    IF (SELECT count(*) FROM dang_ky_hoc_phan WHERE ma_lop_hp='TR_HAN_HP' AND da_chot_diem AND diem_hoc_phan=8.9 AND diem_chu='A' AND diem_he_4=4 AND dat) <> 2 THEN RAISE EXCEPTION 'FAIL HAN04'; END IF;
    RAISE NOTICE 'PASS HAN04: chot diem hop le';
    BEGIN
        UPDATE dang_ky_hoc_phan SET diem_cuoi_ky=7 WHERE ma_sv='SV005' AND ma_lop_hp='TR_HAN_HP';
        RAISE EXCEPTION 'FAIL HAN05';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'Diem da chot chi duoc thay doi%' THEN RAISE; END IF;
    END;
    RAISE NOTICE 'PASS HAN05: chan sua diem da chot';
    BEGIN
        UPDATE dang_ky_hoc_phan SET da_chot_diem=false WHERE ma_sv='SV005' AND ma_lop_hp='TR_HAN_HP';
        RAISE EXCEPTION 'FAIL HAN06';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM <> 'Khong duoc huy trang thai chot diem.' THEN RAISE; END IF;
    END;
    RAISE NOTICE 'PASS HAN06: chan huy chot diem';
    CALL sp_chot_hoc_ky('HK02','TEST_HAN');
    IF EXISTS (SELECT 1 FROM mv_thong_ke_xet_hoc_bong_hk WHERE ma_hk='HK02') THEN RAISE EXCEPTION 'FAIL HAN07: MV truoc refresh'; END IF;
    REFRESH MATERIALIZED VIEW mv_thong_ke_xet_hoc_bong_hk;
    IF (SELECT count(*) FROM mv_thong_ke_xet_hoc_bong_hk WHERE ma_hk='HK02') <> 40 THEN RAISE EXCEPTION 'FAIL HAN07: MV sau refresh'; END IF;
    RAISE NOTICE 'PASS HAN07: Materialized View truoc/sau REFRESH';
END;
$han$;

ROLLBACK TO SAVEPOINT test_han;
RELEASE SAVEPOINT test_han;

-- ===== QUYDOI =====
SAVEPOINT test_quydoi;
-- TRINH: quy doi diem (toan bo 101 gia tri; diem bien lam tron; dau vao sai).
DO $qd$
DECLARE t record; q record; v_mong text; v_he4 numeric;
BEGIN
    FOR t IN SELECT i FROM generate_series(0,100) g(i) LOOP
        SELECT * INTO STRICT q FROM fn_quy_doi_diem(t.i/10.0);
        v_mong := CASE WHEN t.i>=85 THEN 'A' WHEN t.i>=80 THEN 'B+' WHEN t.i>=70 THEN 'B' WHEN t.i>=65 THEN 'C+' WHEN t.i>=55 THEN 'C' WHEN t.i>=50 THEN 'D+' WHEN t.i>=40 THEN 'D' ELSE 'F' END;
        v_he4 := CASE v_mong WHEN 'A' THEN 4 WHEN 'B+' THEN 3.5 WHEN 'B' THEN 3 WHEN 'C+' THEN 2.5 WHEN 'C' THEN 2 WHEN 'D+' THEN 1.5 WHEN 'D' THEN 1 ELSE 0 END;
        IF q.diem_chu IS DISTINCT FROM v_mong OR q.diem_he_4 IS DISTINCT FROM v_he4 OR q.dat IS DISTINCT FROM (t.i>=40) THEN RAISE EXCEPTION 'FAIL TRINH01: %',t.i; END IF;
        IF q.xep_loai IS DISTINCT FROM (SELECT xep_loai FROM bang_quy_doi_diem WHERE diem_chu=v_mong) THEN RAISE EXCEPTION 'FAIL TRINH01: xep loai'; END IF;
    END LOOP;
    RAISE NOTICE 'PASS TRINH01: 101/101 gia tri quy doi';
    FOR t IN SELECT * FROM (VALUES (3.94,'F'),(3.95,'D'),(4.95,'D+'),(5.45,'C'),(6.45,'C+'),(6.95,'B'),(7.95,'B+'),(8.44,'B+'),(8.45,'A'),(9.99,'A')) x(diem,chu) LOOP
        IF (SELECT diem_chu FROM fn_quy_doi_diem(t.diem)) IS DISTINCT FROM t.chu THEN RAISE EXCEPTION 'FAIL TRINH02: %',t.diem; END IF;
    END LOOP;
    RAISE NOTICE 'PASS TRINH02: 10/10 ca lam tron';
    FOR t IN SELECT * FROM (VALUES (NULL::numeric),(-0.01),(10.01)) x(diem) LOOP
        BEGIN
            PERFORM * FROM fn_quy_doi_diem(t.diem);
            RAISE EXCEPTION 'FAIL TRINH03';
        EXCEPTION WHEN SQLSTATE 'P0001' THEN
            IF SQLERRM NOT IN ('Diem hoc phan khong duoc de trong.','Diem hoc phan phai nam trong khoang tu 0 den 10.') THEN RAISE; END IF;
        END;
    END LOOP;
    RAISE NOTICE 'PASS TRINH03: 3/3 dau vao sai';
    BEGIN
        -- Co lap Function: tam tat hai trigger trong subtransaction test.
        -- Ngoai le mong doi tu Function se rollback ca DDL va du lieu sai.
        ALTER TABLE bang_quy_doi_diem DISABLE TRIGGER trg_bao_ve_muc_quy_doi_da_dung;
        ALTER TABLE bang_quy_doi_diem DISABLE TRIGGER trg_kiem_tra_bang_quy_doi;
        UPDATE bang_quy_doi_diem SET diem_tu=8.6 WHERE diem_chu='A';
        PERFORM * FROM fn_quy_doi_diem(8.5);
        RAISE EXCEPTION 'FAIL TRINH04';
    EXCEPTION WHEN SQLSTATE 'P0001' THEN
        IF SQLERRM NOT LIKE 'Khong tim thay muc quy doi%' THEN RAISE; END IF;
    END;
    RAISE NOTICE 'PASS TRINH04: phat hien khoang trong';
    BEGIN
        -- Co lap Function: tam tat hai trigger trong subtransaction test.
        -- Ngoai le mong doi tu Function se rollback ca DDL va du lieu sai.
        ALTER TABLE bang_quy_doi_diem DISABLE TRIGGER trg_bao_ve_muc_quy_doi_da_dung;
        ALTER TABLE bang_quy_doi_diem DISABLE TRIGGER trg_kiem_tra_bang_quy_doi;
        UPDATE bang_quy_doi_diem SET diem_tu=8.4 WHERE diem_chu='A';
        PERFORM * FROM fn_quy_doi_diem(8.4);
        RAISE EXCEPTION 'FAIL TRINH05';
    EXCEPTION WHEN SQLSTATE 'P0001' THEN
        IF SQLERRM NOT LIKE 'Bang quy doi bi chong lan%' THEN RAISE; END IF;
    END;
    RAISE NOTICE 'PASS TRINH05: phat hien khoang chong lan';
END;
$qd$;

ROLLBACK TO SAVEPOINT test_quydoi;
RELEASE SAVEPOINT test_quydoi;

-- ===== TRINH =====
SAVEPOINT test_trinh;
-- CV13 - Kiem thu rieng tren dt08_test_tong_hop, dang nhap postgres.
-- Chay sau 01, 02, 03, 04, 05, 06. Khong ghep vao 06_triggers.sql.


DO $test$
DECLARE
    v_dk INTEGER;
    v_ls INTEGER;
    v_count BIGINT;
    v_snapshot JSONB;
BEGIN
    IF current_database() <> 'dt08_test_tong_hop' THEN
        RAISE EXCEPTION 'Chi chay kiem thu tren dt08_test_tong_hop.';
    END IF;
    IF EXISTS (SELECT 1 FROM hoc_ky WHERE ma_hk = 'HK02' AND trang_thai = 'DANG_MO') THEN
        CALL sp_chot_hoc_ky('HK02', session_user::VARCHAR);
    END IF;
    IF EXISTS (SELECT 1 FROM hoc_ky WHERE ma_hk = 'HK01' AND trang_thai = 'DANG_MO') THEN
        CALL sp_chot_hoc_ky('HK01', session_user::VARCHAR);
    END IF;
    SELECT ma_dk INTO STRICT v_dk FROM dang_ky_hoc_phan
    WHERE ma_sv = 'SV001' AND ma_lop_hp = 'HP02-01';
    SELECT count(*) INTO v_count FROM lich_su_dieu_chinh_diem;

    CALL sp_dieu_chinh_diem(v_dk, 3.0, 3.0, 3.0,
        session_user::VARCHAR, 'CV13_TEST_HOP_LE');
    SELECT ma_lich_su, to_jsonb(h) INTO STRICT v_ls, v_snapshot
    FROM lich_su_dieu_chinh_diem h
    WHERE ma_dk = v_dk AND ly_do_dieu_chinh = 'CV13_TEST_HOP_LE';
    IF (SELECT count(*) FROM lich_su_dieu_chinh_diem) <> v_count + 1
       OR NOT EXISTS (SELECT 1 FROM dang_ky_hoc_phan
            WHERE ma_dk = v_dk AND diem_hoc_phan = 3.0 AND da_chot_diem) THEN
        RAISE EXCEPTION 'FAIL: Procedure chua ghi diem va lich su dung.';
    END IF;
    RAISE NOTICE 'PASS TRINH-LS01: Procedure hop le ghi lich su thanh cong.';

    BEGIN
        UPDATE lich_su_dieu_chinh_diem SET ly_do_dieu_chinh = 'TEST_SUA'
        WHERE ma_lich_su = v_ls;
        RAISE EXCEPTION 'FAIL: UPDATE lich su duoc phep.';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM <> 'Khong duoc sua hoac xoa lich su dieu chinh diem.' THEN RAISE; END IF;
        RAISE NOTICE 'PASS TRINH-LS02: Chan UPDATE lich su.';
    END;

    BEGIN
        DELETE FROM lich_su_dieu_chinh_diem WHERE ma_lich_su = v_ls;
        RAISE EXCEPTION 'FAIL: DELETE lich su duoc phep.';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM <> 'Khong duoc sua hoac xoa lich su dieu chinh diem.' THEN RAISE; END IF;
        RAISE NOTICE 'PASS TRINH-LS03: Chan DELETE lich su.';
    END;

    BEGIN
        INSERT INTO lich_su_dieu_chinh_diem (
            ma_dk, ma_kq_hk, diem_hp_cu, diem_hp_moi,
            diem_tb_he_10_cu, diem_tb_he_10_moi,
            diem_tb_he_4_cu, diem_tb_he_4_moi,
            ly_do_dieu_chinh, nguoi_dieu_chinh
        )
        SELECT ma_dk, ma_kq_hk, diem_hp_cu, diem_hp_moi,
            diem_tb_he_10_cu, diem_tb_he_10_moi,
            diem_tb_he_4_cu, diem_tb_he_4_moi,
            'TEST_THEM_TRUC_TIEP', session_user::VARCHAR
        FROM lich_su_dieu_chinh_diem WHERE ma_lich_su = v_ls;
        RAISE EXCEPTION 'FAIL: INSERT truc tiep duoc phep.';
    EXCEPTION WHEN insufficient_privilege THEN
        IF SQLERRM <> 'Chi quy trinh dieu chinh diem duoc cap quyen moi duoc ghi lich su.' THEN RAISE; END IF;
        RAISE NOTICE 'PASS TRINH-LS04: Chan INSERT lich su truc tiep.';
    END;

    IF v_snapshot IS DISTINCT FROM (SELECT to_jsonb(h)
            FROM lich_su_dieu_chinh_diem h WHERE ma_lich_su = v_ls)
       OR (SELECT count(*) FROM lich_su_dieu_chinh_diem) <> v_count + 1 THEN
        RAISE EXCEPTION 'FAIL: Lich su bi thay doi sau cac lenh bi chan.';
    END IF;
    RAISE NOTICE 'PASS TRINH-LS05: Lich su van nguyen ven.';

    IF has_table_privilege('dt08_dieu_chinh_executor', 'quan_ly_sinh_vien.lich_su_dieu_chinh_diem', 'INSERT')
       OR has_table_privilege('dt08_dieu_chinh_executor', 'quan_ly_sinh_vien.lich_su_dieu_chinh_diem', 'UPDATE')
       OR has_table_privilege('dt08_dieu_chinh_executor', 'quan_ly_sinh_vien.lich_su_dieu_chinh_diem', 'DELETE')
       OR has_table_privilege('dt08_dieu_chinh_executor', 'quan_ly_sinh_vien.lich_su_dieu_chinh_diem', 'TRUNCATE') THEN
        RAISE EXCEPTION 'FAIL: Vai tro executor co quyen ghi lich su.';
    END IF;
    RAISE NOTICE 'PASS TRINH-LS06: Executor khong co quyen ghi/xoa lich su.';
END;
$test$;

-- Quan tri vien mo phong vai tro noi bo CHI trong giao dich kiem thu.
-- Khong cap vai tro owner cho tai khoan ung dung.
SET LOCAL ROLE dt08_dieu_chinh_owner;
DO $test$
DECLARE
    v_dk INTEGER;
    v_kq INTEGER;
    t RECORD;
BEGIN
    SELECT ma_dk INTO STRICT v_dk FROM quan_ly_sinh_vien.dang_ky_hoc_phan
    WHERE ma_sv = 'SV001' AND ma_lop_hp = 'HP02-01';
    SELECT ma_kq_hk INTO STRICT v_kq FROM quan_ly_sinh_vien.ket_qua_hoc_ky
    WHERE ma_sv = 'SV002' AND ma_hk = 'HK02';
    BEGIN
        INSERT INTO quan_ly_sinh_vien.lich_su_dieu_chinh_diem (
            ma_dk, ma_kq_hk, diem_hp_cu, diem_hp_moi,
            diem_tb_he_10_cu, diem_tb_he_10_moi,
            diem_tb_he_4_cu, diem_tb_he_4_moi,
            ly_do_dieu_chinh, nguoi_dieu_chinh
        ) VALUES (v_dk, v_kq, 9, 3, 9, 7.8, 4, 3.2,
            'TEST_SAI_SINH_VIEN', session_user::VARCHAR);
        RAISE EXCEPTION 'FAIL: Cho phep lich su sai sinh vien.';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM <> 'Lich su dieu chinh diem khong nhat quan voi dang ky va ket qua hoc ky.' THEN RAISE; END IF;
        RAISE NOTICE 'PASS TRINH-LS07: Chan lich su sai sinh vien.';
    END;
    FOR t IN SELECT * FROM (VALUES
        (8, 'HP02-01', 'HK01', 'Sai hoc ky'),
        (9, 'HP02-07', 'HK02', 'Dang ky da huy'),
        (10, 'HP02-06', 'HK02', 'Mon khong tinh GPA'),
        (11, 'HP03-01', 'HK02', 'Dang ky chua chot va sai hoc ky')
    ) AS x(stt, ma_lop_hp, ma_hk, mo_ta)
    LOOP
        SELECT d.ma_dk INTO STRICT v_dk FROM quan_ly_sinh_vien.dang_ky_hoc_phan d
        WHERE d.ma_sv = 'SV001' AND d.ma_lop_hp = t.ma_lop_hp;
        SELECT k.ma_kq_hk INTO STRICT v_kq FROM quan_ly_sinh_vien.ket_qua_hoc_ky k
        WHERE k.ma_sv = 'SV001' AND k.ma_hk = t.ma_hk;
        BEGIN
            INSERT INTO quan_ly_sinh_vien.lich_su_dieu_chinh_diem (
                ma_dk, ma_kq_hk, diem_hp_cu, diem_hp_moi,
                diem_tb_he_10_cu, diem_tb_he_10_moi,
                diem_tb_he_4_cu, diem_tb_he_4_moi,
                ly_do_dieu_chinh, nguoi_dieu_chinh
            ) VALUES (v_dk, v_kq, 9, 3, 9, 7.8, 4, 3.2,
                'TEST_LIEN_KET', session_user::VARCHAR);
            RAISE EXCEPTION 'FAIL: Cho phep lich su khong hop le: %.', t.mo_ta;
        EXCEPTION WHEN check_violation THEN
            IF SQLERRM <> 'Lich su dieu chinh diem khong nhat quan voi dang ky va ket qua hoc ky.' THEN RAISE; END IF;
            RAISE NOTICE 'PASS TRINH-LS%: Chan %.', t.stt, t.mo_ta;
        END;
    END LOOP;
END;
$test$;
RESET ROLE;
-- Tich hop: Procedure dieu chinh + hoc bong + rollback.
DO $tichhop$
DECLARE v_dk integer; v_dot integer; v_old jsonb; v_kq jsonb; v_ls bigint; v_hb jsonb; v_const text; v_count bigint;
BEGIN
    SELECT ma_dk INTO STRICT v_dk FROM dang_ky_hoc_phan WHERE ma_sv='SV001' AND ma_lop_hp='HP02-01';
    IF NOT EXISTS (SELECT 1 FROM ket_qua_hoc_ky WHERE ma_sv='SV001' AND ma_hk='HK02' AND diem_tb_he_10=7.8 AND diem_tb_he_4=3.2 AND trang_thai_chot='DA_CHOT') THEN RAISE EXCEPTION 'FAIL TRINH06'; END IF;
    RAISE NOTICE 'PASS TRINH06: GPA sau dieu chinh';
    BEGIN
        CALL sp_dieu_chinh_diem(v_dk,8,8,8,session_user::varchar,'');
        RAISE EXCEPTION 'FAIL TRINH07';
    EXCEPTION WHEN invalid_parameter_value THEN NULL; END;
    RAISE NOTICE 'PASS TRINH07: chan ly do trong';
    SELECT to_jsonb(d) INTO v_old FROM dang_ky_hoc_phan d WHERE ma_dk=v_dk;
    SELECT to_jsonb(k) INTO v_kq FROM ket_qua_hoc_ky k WHERE ma_sv='SV001' AND ma_hk='HK02';
    SELECT count(*) INTO v_ls FROM lich_su_dieu_chinh_diem;
    BEGIN
        ALTER TABLE lich_su_dieu_chinh_diem ADD CONSTRAINT test_dt08_atomic CHECK (ly_do_dieu_chinh <> 'TEST_ATOMIC') NOT VALID;
        CALL sp_dieu_chinh_diem(v_dk,9,9,9,session_user::varchar,'TEST_ATOMIC');
        RAISE EXCEPTION 'FAIL TRINH08';
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS v_const=CONSTRAINT_NAME;
        IF v_const IS DISTINCT FROM 'test_dt08_atomic' THEN RAISE; END IF;
    END;
    IF v_old IS DISTINCT FROM (SELECT to_jsonb(d) FROM dang_ky_hoc_phan d WHERE ma_dk=v_dk)
       OR v_kq IS DISTINCT FROM (SELECT to_jsonb(k) FROM ket_qua_hoc_ky k WHERE ma_sv='SV001' AND ma_hk='HK02')
       OR v_ls <> (SELECT count(*) FROM lich_su_dieu_chinh_diem) THEN RAISE EXCEPTION 'FAIL TRINH08: du lieu thay doi'; END IF;
    RAISE NOTICE 'PASS TRINH08: rollback dieu chinh khi loi ghi lich su';
    BEGIN
        PERFORM * FROM fn_ds_du_dieu_kien_hoc_bong('HK03',3.2,15::smallint);
        RAISE EXCEPTION 'FAIL HB01';
    EXCEPTION WHEN SQLSTATE 'P0001' THEN
        IF SQLERRM <> 'Hoc ky HK03 chua o trang thai DA_CHOT.' THEN RAISE; END IF;
    END;
    BEGIN
        CALL sp_xet_hoc_bong('HK03',3.2,15::smallint,'TEST',v_dot,2::smallint);
        RAISE EXCEPTION 'FAIL HB01';
    EXCEPTION WHEN SQLSTATE 'P0001' THEN
        IF SQLERRM NOT LIKE 'Hoc ky HK03 chua o trang thai DA_CHOT,%' THEN RAISE; END IF;
    END;
    RAISE NOTICE 'PASS HB01: tu choi xet hoc bong hoc ky mo';
    SELECT count(*) INTO v_count FROM fn_ds_du_dieu_kien_hoc_bong('HK02',3.2,15::smallint);
    IF v_count < 2 THEN RAISE EXCEPTION 'FAIL HB02: du lieu nen khong du'; END IF;
    CALL sp_xet_hoc_bong('HK02',3.2,15::smallint,'TEST',v_dot,2::smallint);
    IF (SELECT count(*) FROM ket_qua_xet_hoc_bong WHERE ma_dot_xet=v_dot) <> v_count
       OR (SELECT count(*) FROM ket_qua_xet_hoc_bong WHERE ma_dot_xet=v_dot AND dat_hoc_bong) <> 2
       OR EXISTS (SELECT 1 FROM fn_ds_du_dieu_kien_hoc_bong('HK02',3.2,15::smallint) f
          LEFT JOIN ket_qua_xet_hoc_bong h ON h.ma_sv=f.ma_sv AND h.ma_dot_xet=v_dot
          WHERE h.dat_hoc_bong IS DISTINCT FROM (f.thu_hang<=2)) THEN RAISE EXCEPTION 'FAIL HB02'; END IF;
    RAISE NOTICE 'PASS HB02: danh sach, xep hang va gioi han suat';
    SELECT jsonb_agg(to_jsonb(h) ORDER BY ma_sv) INTO v_hb FROM ket_qua_xet_hoc_bong h WHERE ma_dot_xet=v_dot;
    CALL sp_dieu_chinh_diem(v_dk,9,9,9,session_user::varchar,'TEST_BAO_TOAN');
    IF v_hb IS DISTINCT FROM (SELECT jsonb_agg(to_jsonb(h) ORDER BY ma_sv) FROM ket_qua_xet_hoc_bong h WHERE ma_dot_xet=v_dot) THEN RAISE EXCEPTION 'FAIL HB03'; END IF;
    RAISE NOTICE 'PASS HB03: bao toan ket qua hoc bong cu';
    -- HB04: Tu choi diem trung binh toi thieu ngoai khoang cho phep
    BEGIN
        CALL sp_xet_hoc_bong('HK02',3.19,15::smallint,'TEST',v_dot,2::smallint);
        RAISE EXCEPTION 'FAIL HB04: chap nhan diem trung binh khong hop le';
    EXCEPTION WHEN invalid_parameter_value THEN
        NULL;
    END;
    RAISE NOTICE 'PASS HB04: tu choi diem trung binh toi thieu khong hop le';

    -- HB05: Tu choi so tin chi toi thieu khong hop le
    BEGIN
        CALL sp_xet_hoc_bong('HK02',3.20,0::smallint,'TEST',v_dot,2::smallint);
        RAISE EXCEPTION 'FAIL HB05: chap nhan so tin chi khong hop le';
    EXCEPTION WHEN invalid_parameter_value THEN
        NULL;
    END;
    RAISE NOTICE 'PASS HB05: tu choi so tin chi toi thieu khong hop le';

    -- HB06: Tu choi so suat hoc bong khong hop le
    BEGIN
        CALL sp_xet_hoc_bong('HK02',3.20,15::smallint,'TEST',v_dot,0::smallint);
        RAISE EXCEPTION 'FAIL HB06: chap nhan so suat hoc bong khong hop le';
    EXCEPTION WHEN invalid_parameter_value THEN
        NULL;
    END;
    RAISE NOTICE 'PASS HB06: tu choi so suat hoc bong khong hop le';

    -- HB07: Kiem tra so suat hoc bong mac dinh bang 10
	CALL sp_xet_hoc_bong(
	    p_ma_hk => 'HK02',
	    p_diem_tb_toi_thieu => 3.20,
	    p_tin_chi_toi_thieu => 15::smallint,
	    p_nguoi_thuc_hien => 'TEST_DEFAULT',
	    p_ma_dot_xet => v_dot
	);

	-- Kiem tra tham so mac dinh duoc luu dung.
	IF (
	    SELECT so_suat_hoc_bong
	    FROM dot_xet_hoc_bong
	    WHERE ma_dot_xet = v_dot
	) <> 10 THEN
	    RAISE EXCEPTION
	        'FAIL HB07: so suat hoc bong mac dinh khong bang 10';
	END IF;

	-- Kiem tra so nguoi thuc te duoc nhan hoc bong.
	IF (
	    SELECT COUNT(*)
	    FROM ket_qua_xet_hoc_bong
	    WHERE ma_dot_xet = v_dot
	      AND dat_hoc_bong = TRUE
	) <> LEAST(
	    10,
	    (
	        SELECT COUNT(*)
	        FROM fn_ds_du_dieu_kien_hoc_bong(
	            'HK02',
	            3.20,
	            15::smallint
	        )
	    )
	) THEN
	    RAISE EXCEPTION
	        'FAIL HB07: so nguoi nhan hoc bong khong dung voi mac dinh 10';
	END IF;

	RAISE NOTICE
	    'PASS HB07: mac dinh 10 suat va so nguoi nhan hoc bong hop le';

    -- HB08: Kiem tra xu ly dong hang tai ranh gioi suat hoc bong.
    -- SV001 va SV002 co cung GPA he 4, GPA he 10 va tin chi dat.
    -- Khi chi co 1 suat, SV001 duoc uu tien do ma SV tang dan.

    -- Kiem tra Function tra ve SV001 truoc SV002.
    IF (
        SELECT ma_sv
        FROM fn_ds_du_dieu_kien_hoc_bong(
            'HK02', 3.20, 15::smallint
        )
        LIMIT 1
    ) <> 'SV001' THEN
        RAISE EXCEPTION
            'FAIL HB08: SV001 khong dung thu hang 1';
    END IF;

    IF (
        SELECT ma_sv
        FROM fn_ds_du_dieu_kien_hoc_bong(
            'HK02', 3.20, 15::smallint
        )
        OFFSET 1
        LIMIT 1
    ) <> 'SV002' THEN
        RAISE EXCEPTION
            'FAIL HB08: SV002 khong dung thu hang 2';
    END IF;

    -- Xet hoc bong voi duy nhat 1 suat.
    CALL sp_xet_hoc_bong(
        p_ma_hk => 'HK02',
        p_diem_tb_toi_thieu => 3.20,
        p_tin_chi_toi_thieu => 15::smallint,
        p_nguoi_thuc_hien => 'TEST_TIE_BREAK',
        p_ma_dot_xet => v_dot,
        p_so_suat_hoc_bong => 1::smallint
    );

    -- Kiem tra Procedure uu tien SV001.
    IF NOT EXISTS (
        SELECT 1
        FROM ket_qua_xet_hoc_bong
        WHERE ma_dot_xet = v_dot
          AND ma_sv = 'SV001'
          AND dat_hoc_bong = TRUE
    ) THEN
        RAISE EXCEPTION
            'FAIL HB08: SV001 khong duoc nhan hoc bong';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM ket_qua_xet_hoc_bong
        WHERE ma_dot_xet = v_dot
          AND ma_sv = 'SV002'
          AND dat_hoc_bong = FALSE
    ) THEN
        RAISE EXCEPTION
            'FAIL HB08: SV002 khong bi loai o ranh gioi 1 suat';
    END IF;

    RAISE NOTICE
        'PASS HB08: xu ly dong hang tai ranh gioi 1 suat hoc bong';
END;
$tichhop$;

ROLLBACK TO SAVEPOINT test_trinh;
RELEASE SAVEPOINT test_trinh;

-- Ca dong thoi chay rieng (xem HUONG_DAN_TEST_DONG_THOI.md).
DO $finish$
BEGIN
    IF (SELECT count(*) FROM dang_ky_hoc_phan) <> 256 OR EXISTS (SELECT 1 FROM ket_qua_hoc_ky) OR EXISTS (SELECT 1 FROM lich_su_dieu_chinh_diem) OR EXISTS (SELECT 1 FROM dot_xet_hoc_bong) THEN RAISE EXCEPTION 'FAIL: du lieu sau hoan tac'; END IF;
    RAISE NOTICE 'KET THUC: Kiem tra du lieu nen sau cac nhom. Doi chieu tat ca PASS, khong co ERROR/FAIL.';
END;
$finish$;
-- ============================================================
-- BO SUNG CA BIEN FUNCTION (BINH) VA TRUY VAN Q07-Q12 (NA)
-- ============================================================
DO $$
DECLARE
    v_cnt integer;
    v_tong integer;
    v_hl integer;
    v_huy integer;
    v_rut integer;
BEGIN
    -- 1. Binh: 3 ca bien cu the (11, 10.1, 3.19)
    BEGIN
        PERFORM fn_tinh_diem_hoc_phan('HP02-01', 11, 9, 9);
        RAISE EXCEPTION 'FAIL BINH-EX01: khong chan diem 11';
    EXCEPTION WHEN SQLSTATE 'P0001' THEN
        RAISE NOTICE 'PASS BINH-EX01: chan diem thanh phan 11 (P0001)';
    END;

    BEGIN
        PERFORM * FROM fn_quy_doi_diem(10.1);
        RAISE EXCEPTION 'FAIL BINH-EX02: khong chan diem 10.1';
    EXCEPTION WHEN SQLSTATE 'P0001' THEN
        RAISE NOTICE 'PASS BINH-EX02: chan diem hoc phan 10.1 (P0001)';
    END;

    BEGIN
        PERFORM * FROM fn_ds_du_dieu_kien_hoc_bong('HK02', 3.19, 15::smallint);
        RAISE EXCEPTION 'FAIL BINH-EX03: khong chan nguong 3.19';
    EXCEPTION WHEN SQLSTATE '22023' THEN
        RAISE NOTICE 'PASS BINH-EX03: chan nguong GPA 3.19 (22023)';
    END;

    -- 2. Na: Q08-Q12 tren du lieu nen (khong can chot HK02)
    SELECT COUNT(*) INTO v_cnt FROM (
        SELECT sv.ma_sv, sv.ho_ten, lhp.ma_hk
        FROM sinh_vien sv
        JOIN dang_ky_hoc_phan dk ON sv.ma_sv = dk.ma_sv
        JOIN lop_hoc_phan lhp ON dk.ma_lop_hp = lhp.ma_lop_hp
        WHERE dk.trang_thai = 'DA_DANG_KY'
        GROUP BY sv.ma_sv, sv.ho_ten, lhp.ma_hk
        HAVING COUNT(*) >= 2
    ) t;
    IF v_cnt <> 40 THEN RAISE EXCEPTION 'FAIL NA-Q08: ky vong 40, thuc te %', v_cnt; END IF;
    RAISE NOTICE 'PASS NA-Q08: GROUP BY/HAVING = 40 dong';

    SELECT COUNT(*) INTO v_cnt FROM (
        SELECT dk.ma_sv FROM dang_ky_hoc_phan dk JOIN lop_hoc_phan lhp ON dk.ma_lop_hp = lhp.ma_lop_hp
        WHERE lhp.ma_hk = 'HK01' AND dk.trang_thai = 'DA_DANG_KY'
        UNION
        SELECT dk.ma_sv FROM dang_ky_hoc_phan dk JOIN lop_hoc_phan lhp ON dk.ma_lop_hp = lhp.ma_lop_hp
        WHERE lhp.ma_hk = 'HK02' AND dk.trang_thai = 'DA_DANG_KY'
    ) t;
    IF v_cnt <> 41 THEN RAISE EXCEPTION 'FAIL NA-Q09: ky vong 41, thuc te %', v_cnt; END IF;
    RAISE NOTICE 'PASS NA-Q09: UNION = 41 ma SV';

    SELECT COUNT(*) INTO v_cnt FROM (
        SELECT dk.ma_sv FROM dang_ky_hoc_phan dk JOIN lop_hoc_phan lhp ON dk.ma_lop_hp = lhp.ma_lop_hp
        WHERE lhp.ma_hk = 'HK01' AND dk.trang_thai = 'DA_DANG_KY'
        INTERSECT
        SELECT dk.ma_sv FROM dang_ky_hoc_phan dk JOIN lop_hoc_phan lhp ON dk.ma_lop_hp = lhp.ma_lop_hp
        WHERE lhp.ma_hk = 'HK02' AND dk.trang_thai = 'DA_DANG_KY'
    ) t;
    IF v_cnt <> 8 THEN RAISE EXCEPTION 'FAIL NA-Q10: ky vong 8, thuc te %', v_cnt; END IF;
    RAISE NOTICE 'PASS NA-Q10: INTERSECT = 8 ma SV';

    SELECT COUNT(*) INTO v_cnt FROM (
        SELECT dk.ma_sv FROM dang_ky_hoc_phan dk JOIN lop_hoc_phan lhp ON dk.ma_lop_hp = lhp.ma_lop_hp
        WHERE lhp.ma_hk = 'HK01' AND dk.trang_thai = 'DA_DANG_KY'
        EXCEPT
        SELECT dk.ma_sv FROM dang_ky_hoc_phan dk JOIN lop_hoc_phan lhp ON dk.ma_lop_hp = lhp.ma_lop_hp
        WHERE lhp.ma_hk = 'HK02' AND dk.trang_thai = 'DA_DANG_KY'
    ) t;
    IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL NA-Q11: ky vong 0, thuc te %', v_cnt; END IF;
    RAISE NOTICE 'PASS NA-Q11: EXCEPT = 0 dong';

    WITH tk AS (
        SELECT
            COUNT(*) AS tong,
            COUNT(*) FILTER (WHERE dk.trang_thai = 'DA_DANG_KY') AS hl,
            COUNT(*) FILTER (WHERE dk.trang_thai = 'DA_HUY') AS huy,
            COUNT(*) FILTER (WHERE dk.trang_thai = 'RUT_HOC_PHAN') AS rut
        FROM dang_ky_hoc_phan dk
    )
    SELECT tong, hl, huy, rut INTO v_tong, v_hl, v_huy, v_rut FROM tk;
    IF v_tong <> 256 OR v_hl <> 254 OR v_huy <> 1 OR v_rut <> 1 THEN
        RAISE EXCEPTION 'FAIL NA-Q12: tong=%, hl=%, huy=%, rut=%', v_tong, v_hl, v_huy, v_rut;
    END IF;
    RAISE NOTICE 'PASS NA-Q12: CTE/FILTER (256 tong: 254 hieu luc, 1 huy, 1 rut)';

    -- 3. Na: Q07 tren ket qua HK02 da chot (chay trong subtransaction nen khong anh huong du lieu nen)
    BEGIN
        CALL sp_chot_hoc_ky('HK02', 'Test Q07');
        SELECT COUNT(*) INTO v_cnt
        FROM ket_qua_hoc_ky kq
        WHERE kq.trang_thai_chot = 'DA_CHOT'
          AND kq.diem_tb_he_4 > (
              SELECT AVG(kq2.diem_tb_he_4)
              FROM ket_qua_hoc_ky kq2
              WHERE kq2.ma_hk = kq.ma_hk AND kq2.trang_thai_chot = 'DA_CHOT'
          );
        IF v_cnt <> 14 THEN RAISE EXCEPTION 'FAIL NA-Q07: ky vong 14, thuc te %', v_cnt; END IF;
        RAISE NOTICE 'PASS NA-Q07: truy van con tuong quan = 14 SV HK02';
        -- Co tinh rollback subtransaction chot HK02 sau khi kiem tra xong
        RAISE EXCEPTION USING ERRCODE = 'P9999';
    EXCEPTION WHEN SQLSTATE 'P9999' THEN
        NULL;
    END;
END;
$$;
ROLLBACK;

-- ===== PHU LUC: KIEM THU DONG THOI THU CONG (KHONG TU DONG CHAY) =====
-- # DT08 — Kiểm thử đồng thời (Việt/Hân)
-- 
-- Chỉ chạy trên database mới `dt08_test_tong_hop`, sau khi 09_tests.sql chạy xong và ROLLBACK. Không thực hiện trên CSDL sử dụng thật. Dùng hai tab Query Tool kết nối cùng database, tài khoản postgres. Không chạy tất cả các khối dưới đây cùng lúc. Kiểm tra `SELECT current_database();` ở cả hai tab.
-- 
-- ## 1. Chuẩn bị và khóa chỗ cuối (tab A)
-- 
-- HP03-02 có một đăng ký mẫu SV003; đặt sĩ số 2 trong giao dịch riêng để còn một chỗ. Chỉ chạy khi lớp đang MO_DANG_KY và SV041/SV042 chưa đăng ký lớp này.
-- 
-- ```sql
-- SELECT ma_sv, trang_thai FROM quan_ly_sinh_vien.dang_ky_hoc_phan WHERE ma_lop_hp='HP03-02';
-- SELECT ma_lop_hp, si_so_toi_da, trang_thai FROM quan_ly_sinh_vien.lop_hoc_phan WHERE ma_lop_hp='HP03-02';
-- ```
-- 
-- Nếu kết quả đúng dữ liệu mẫu, chạy ở tab A:
-- 
-- ```sql
-- UPDATE quan_ly_sinh_vien.lop_hoc_phan SET si_so_toi_da=2 WHERE ma_lop_hp='HP03-02';
-- ```
-- 
-- Khi đã commit thay đổi sĩ số, chạy riêng khối sau, chưa COMMIT:
-- 
-- ```sql
-- BEGIN ISOLATION LEVEL READ COMMITTED;
-- CALL quan_ly_sinh_vien.sp_dang_ky_hoc_phan('SV041','HP03-02','HOC_MOI',NULL);
-- ```
-- 
-- ## 2. Tab B tranh chỗ cuối
-- 
-- ```sql
-- SET lock_timeout='30s';
-- DO $$
-- DECLARE v_dk integer;
-- BEGIN
--     CALL quan_ly_sinh_vien.sp_dang_ky_hoc_phan('SV042','HP03-02','HOC_MOI',v_dk);
--     RAISE EXCEPTION 'FAIL: Phien B dang ky thanh cong';
-- EXCEPTION WHEN SQLSTATE 'P0001' THEN
--     IF SQLERRM NOT LIKE '%đã đủ sĩ số%' THEN RAISE; END IF;
--     RAISE NOTICE 'PASS DONG THOI: Phien B bi chan do du si so: %',SQLERRM;
-- END;
-- $$;
-- ```
-- 
-- Khi B đang chờ, quay lại A ngay và chạy riêng `COMMIT;` (không đợi quá 30 giây). Chụp Messages ở B sau khi lệnh hoàn tất. Lỗi timeout không được tính PASS. Nếu lỗi bất thường, ROLLBACK tab nào còn giao dịch mở.
-- 
-- ## 3. Kiểm tra kết quả và phục hồi
-- 
-- ```sql
-- SELECT count(*) FILTER (WHERE trang_thai='DA_DANG_KY') AS si_so,
--        count(*) FILTER (WHERE ma_sv='SV041') AS phien_a,
--        count(*) FILTER (WHERE ma_sv='SV042') AS phien_b
-- FROM quan_ly_sinh_vien.dang_ky_hoc_phan WHERE ma_lop_hp='HP03-02';
-- ```
-- 
-- Kỳ vọng 2, 1, 0. Chụp ảnh. Sau khi cả hai phiên đã kết thúc giao dịch, hoàn tác dữ liệu thử (chỉ database thử, giả định dữ liệu nền như ở bước 1):
-- 
-- ```sql
-- BEGIN;
-- DELETE FROM quan_ly_sinh_vien.dang_ky_hoc_phan WHERE ma_sv='SV041' AND ma_lop_hp='HP03-02';
-- UPDATE quan_ly_sinh_vien.lop_hoc_phan SET si_so_toi_da=45 WHERE ma_lop_hp='HP03-02';
-- COMMIT;
-- RESET lock_timeout;
-- ```
-- 
-- Nếu lần chạy không đúng trình tự hoặc trạng thái nền không còn như seed, tạo lại database kiểm thử thay vì sửa dữ liệu thật.
-- 
-- Kết quả thực tế của Việt đã có ảnh phiên B bị chặn ở HP03-01; bài này là ca tái kiểm thử độc lập trên baseline mới, chưa có kết quả thực tế.
