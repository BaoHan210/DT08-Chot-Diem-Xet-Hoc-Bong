# ĐT08 – Chốt điểm và xét học bổng

Đồ án môn Hệ quản trị cơ sở dữ liệu, triển khai bằng **PostgreSQL 18**. Hệ thống quản lý sinh viên, môn học, lớp học phần, đăng ký học phần, chốt điểm, chốt kết quả học kỳ, điều chỉnh điểm và xét học bổng. Các quy tắc nghiệp vụ được thực hiện bằng SQL, PL/pgSQL, ràng buộc, Function, Procedure và Trigger.

Mã nguồn: [DT08-Chot-Diem-Xet-Hoc-Bong](https://github.com/BaoHan210/DT08-Chot-Diem-Xet-Hoc-Bong).

## 1. Thành viên nhóm

| Thành viên | Phần việc chính |
| --- | --- |
| Phan Thị Bảo Hân | Tính và chốt điểm, bảo vệ điểm đã chốt, điều phối tích hợp, tổng hợp báo cáo và slide |
| Nguyễn Thị Ngọc Bình | Cấu trúc CSDL, chỉ mục, đăng ký học phần, kiểm tra thông tin sinh viên, rà soát & kiểm thử Function (`04_functions.sql`), sao lưu và phục hồi |
| Lê Thị A Na | View thường & Materialized View (`07_views.sql`), 12 truy vấn (`08_queries.sql`), chốt học kỳ và quản lý trạng thái học kỳ/lớp học phần |
| Nguyễn Thị Trinh | Dữ liệu mẫu, quy đổi điểm, điều chỉnh điểm, bảo vệ lịch sử điều chỉnh, rà soát & kiểm thử Trigger (`06_triggers.sql`, `tests/TRINH_trigger_review_tests.sql`), tổng hợp kiểm thử và README |
| Hồ Dương Thanh Việt | Xét học bổng, Materialized View, kiểm tra sĩ số và đăng ký đồng thời, kiểm thử tích hợp tổng thể (`09_tests.sql`), sao lưu/phục hồi tổng hợp (`backup/`) và hoàn thiện `README.md` |

## 2. Yêu cầu môi trường

- PostgreSQL 18 và pgAdmin 4; có thể dùng `psql`, `pg_dump`, `pg_restore` của PostgreSQL 18.
- Git để tải và cập nhật mã nguồn; VS Code hoặc trình soạn thảo để đọc các tệp SQL.
- Kết nối PostgreSQL bằng tài khoản quản trị `postgres` khi triển khai cục bộ. Các tệp 05 và 06 tạo vai trò chuyên trách, cấp quyền và thiết lập chủ sở hữu đối tượng.
- Sử dụng CSDL riêng để thử nghiệm. Không thực hiện kiểm thử phá dữ liệu trên CSDL đang sử dụng thực tế.

## 3. Cấu trúc dự án

```text
DT08-Chot-Diem-Xet-Hoc-Bong/
├── README.md
├── database/
│   ├── 00_create_database.sql
│   ├── 01_schema.sql
│   ├── 02_indexes.sql
│   ├── 03_seed_data.sql
│   ├── 04_functions.sql
│   ├── 05_procedures.sql
│   ├── 06_triggers.sql
│   ├── 07_views.sql
│   ├── 08_queries.sql
│   └── 09_tests.sql
├── backup/
│   ├── DT08_CV17_co_du_lieu.backup      # Bản sao lưu dữ liệu nền CV17
│   └── DT08_tonghop_backup.backup        # Bản sao lưu tổng hợp đã kiểm chứng (định dạng Custom)
├── docs/                                 # Tài liệu, báo cáo và ảnh minh chứng
├── slides/                               # Tài liệu trình bày
└── tests/
    └── TRINH_trigger_review_tests.sql    # Tệp kiểm thử chuyên sâu 45 ca Trigger
```

| Tệp | Chức năng |
| --- | --- |
| `00_create_database.sql` | Tạo CSDL và schema |
| `01_schema.sql` | Tạo 11 bảng, khóa chính, khóa ngoại, UNIQUE, CHECK và các ràng buộc |
| `02_indexes.sql` | Tạo 11 chỉ mục bổ sung; tổng 27 chỉ mục trên bảng |
| `03_seed_data.sql` | Khởi tạo dữ liệu danh mục, dữ liệu mẫu và các tình huống kiểm thử |
| `04_functions.sql` | 3 Function nghiệp vụ (`STABLE`) |
| `05_procedures.sql` | 5 Procedure nghiệp vụ chính và phân quyền điều chỉnh điểm |
| `06_triggers.sql` | 9 Trigger bảo vệ dữ liệu, phân quyền và 1 Procedure chuyển trạng thái lớp học phần |
| `07_views.sql` | 1 View, 1 Materialized View và 2 chỉ mục trên Materialized View |
| `08_queries.sql` | 12 truy vấn nghiệp vụ (`Q01–Q12`) |
| `09_tests.sql` | Kiểm thử tổng hợp tự động (đã tích hợp patch của Trinh) và phụ lục kiểm thử đồng thời thủ công |
| `tests/TRINH_trigger_review_tests.sql` | Bộ kiểm thử chuyên sâu 45 ca Trigger (`PASS=45/45; FAIL=0`) |

## 4. Cài đặt và triển khai bằng pgAdmin 4

### 4.1. Tải mã nguồn

```bash
git clone https://github.com/BaoHan210/DT08-Chot-Diem-Xet-Hoc-Bong.git
cd DT08-Chot-Diem-Xet-Hoc-Bong
```

Nếu đã clone, kiểm tra không có thay đổi chưa lưu vào Git trước khi chuyển nhánh và cập nhật:

```bash
git status
git switch main
git pull --ff-only origin main
```

Repository có thể yêu cầu đăng nhập và quyền truy cập GitHub của thành viên.

### 4.2. Chọn tên CSDL

- CSDL triển khai thông thường: `quan_ly_sinh_vien`, đúng tên trong tệp 00.
- CSDL kiểm thử tổng hợp: `dt08_test_tong_hop`, đúng điều kiện bảo vệ trong tệp 09.
- Cả hai sử dụng schema `quan_ly_sinh_vien`. Tên CSDL và tên schema là hai khái niệm khác nhau.

**Để chạy đầy đủ quy trình kiểm thử từ 00 đến 09, nên chọn CSDL kiểm thử mới `dt08_test_tong_hop` ngay từ đầu.** Nếu tên này đã tồn tại, dùng tên thử nghiệm mới và bản sao cục bộ của tệp 09 theo mục 6. Không xóa CSDL cũ hoặc bỏ điều kiện bảo vệ để chạy cho qua.

### 4.3. Thực hiện tệp 00 theo từng phần

1. Mở pgAdmin 4, kết nối `Servers → PostgreSQL 18`, đăng nhập `postgres`.
2. Nhấn chuột phải vào CSDL `postgres`, chọn **Query Tool**.
3. Mở `database/00_create_database.sql`. Chỉ thực thi câu lệnh `CREATE DATABASE` (bôi đen câu lệnh rồi nhấn F5), với Auto-commit bật và không nằm trong `BEGIN/COMMIT`.

   Nếu triển khai để kiểm thử, dùng câu lệnh tương ứng dưới đây thay cho phần tạo CSDL gốc; không lưu đè tệp 00:

```sql
CREATE DATABASE dt08_test_tong_hop
    WITH ENCODING = 'UTF8' TEMPLATE = template0;
```

4. Refresh mục Databases, mở Query Tool mới từ đúng CSDL vừa tạo. Chạy phần 2 và 3 của tệp 00:

```sql
CREATE SCHEMA IF NOT EXISTS quan_ly_sinh_vien;
SET search_path TO quan_ly_sinh_vien, public;
```

5. Kiểm tra kết nối:

```sql
SELECT current_database(), session_user, current_schema();
```

   CSDL phải đúng tên đã chọn, tài khoản `postgres`, schema `quan_ly_sinh_vien` (trong phiên vừa thiết lập `search_path`).

Không chạy toàn bộ tệp 00 trong một Query Tool vì các phần cần thực hiện trên hai kết nối khác nhau.

### 4.4. Chạy các tệp còn lại theo thứ tự

Trong Query Tool của CSDL mới, dùng **Open File** (`Ctrl + O`) để mở từng tệp và nhấn F5 một lần để thực thi toàn bộ (không chọn riêng một đoạn). Kiểm tra Messages không có lỗi trước khi chuyển tệp.

```text
01_schema.sql → 02_indexes.sql → 03_seed_data.sql → 04_functions.sql
→ 05_procedures.sql → 06_triggers.sql → 07_views.sql → 08_queries.sql
→ 09_tests.sql (chỉ trên CSDL kiểm thử)
```

Các tệp 01–03, 07 không phải quy trình cập nhật lặp lại trên CSDL đã triển khai. Không chạy lại seed nếu đã có dữ liệu mẫu. Nếu cần thử lại toàn bộ từ đầu, chuẩn bị CSDL thử nghiệm mới.

## 5. Dữ liệu và nghiệp vụ

### 5.1. Dữ liệu nền

| Bảng | Số bản ghi sau seed |
| --- | ---: |
| `lop` | 5 |
| `sinh_vien` | 42 |
| `mon_hoc` | 25 |
| `hoc_ky` | 3 |
| `lop_hoc_phan` | 13 |
| `bang_quy_doi_diem` | 8 |
| `dang_ky_hoc_phan` | 256 |
| `ket_qua_hoc_ky` | 0 |
| `lich_su_dieu_chinh_diem` | 0 |
| `dot_xet_hoc_bong` | 0 |
| `ket_qua_xet_hoc_bong` | 0 |

Dữ liệu cá nhân là dữ liệu mô phỏng. Có các tình huống học mới, học lại, cải thiện, hủy/rút học phần, đạt/không đạt và xét học bổng. HK01 và HK02 có dữ liệu đủ điều kiện chốt; HK03 chưa đủ điều kiện. Dữ liệu mẫu có các đăng ký đã chốt điểm nhưng kết quả học kỳ, lịch sử và kết quả học bổng chỉ được phát sinh khi chạy nghiệp vụ.

### 5.2. Function và quy đổi điểm

| Function | Mức độ ổn định | Chức năng |
| --- | --- | --- |
| `fn_tinh_diem_hoc_phan` | `STABLE` | Tính điểm theo trọng số của lớp học phần, làm tròn một chữ số thập phân |
| `fn_quy_doi_diem` | `STABLE` | Kiểm tra đầu vào 0–10, làm tròn và tra bảng quy đổi |
| `fn_ds_du_dieu_kien_hoc_bong` | `STABLE` | Lọc và xếp hạng sinh viên đủ điều kiện trong học kỳ đã chốt |

Điểm học phần được tính từ tổng điểm thành phần nhân trọng số tương ứng chia 100. Tổng trọng số là 100%. Bảng quy đổi sau khi làm tròn:

| Điểm hệ 10 | Điểm chữ | Điểm hệ 4 | Xếp loại | Đạt |
| --- | --- | ---: | --- | --- |
| 8.5–10.0 | A | 4.0 | Xuất sắc | Có |
| 8.0–8.4 | B+ | 3.5 | Giỏi | Có |
| 7.0–7.9 | B | 3.0 | Khá | Có |
| 6.5–6.9 | C+ | 2.5 | Trung bình khá | Có |
| 5.5–6.4 | C | 2.0 | Trung bình | Có |
| 5.0–5.4 | D+ | 1.5 | Trung bình yếu | Có |
| 4.0–4.9 | D | 1.0 | Yếu | Có |
| 0.0–3.9 | F | 0.0 | Kém | Không |

Ví dụ chỉ đọc dữ liệu:

```sql
SELECT quan_ly_sinh_vien.fn_tinh_diem_hoc_phan('HP02-01', 8, 9, 9);
SELECT * FROM quan_ly_sinh_vien.fn_quy_doi_diem(8.45);
```

Kết quả quy đổi của 8.45 là A, 4.0, Xuất sắc, `true`.

### 5.3. Procedure và Trigger

| Procedure | Chức năng |
| --- | --- |
| `sp_dang_ky_hoc_phan` | Kiểm tra đăng ký trùng, trạng thái, sĩ số; khóa lớp bằng `SELECT ... FOR UPDATE` |
| `sp_chot_diem_hoc_phan` | Tính và chốt điểm các đăng ký hợp lệ của một lớp học phần |
| `sp_chot_hoc_ky` | Kiểm tra điều kiện, tổng hợp kết quả và chốt học kỳ |
| `sp_dieu_chinh_diem` | Điều chỉnh điểm đã chốt, cập nhật GPA, tín chỉ và lưu lịch sử |
| `sp_xet_hoc_bong` | Lọc, xếp hạng và lưu kết quả đợt xét theo số suất |
| `sp_chuyen_trang_thai_lop_hoc_phan` | Chuyển trạng thái lớp học phần theo trình tự nghiệp vụ (tệp 06) |

Các nhóm Trigger kiểm tra thông tin sinh viên, bảo vệ điểm đã chốt, bảo vệ lịch sử điều chỉnh, kiểm tra sĩ số, bảo vệ trạng thái học kỳ/lớp học phần và kiểm tra bảng quy đổi điểm. Có 9 Trigger do nhóm triển khai, sử dụng 8 Function hỗ trợ để kiểm tra và bảo vệ dữ liệu. Ngoài ra, tệp `06_triggers.sql` còn định nghĩa Procedure `sp_chuyen_trang_thai_lop_hoc_phan` để chuyển trạng thái lớp học phần theo trình tự nghiệp vụ. Vai trò chuyên trách điều chỉnh điểm và trạng thái được tạo bởi tệp 05–06; không cấp quyền quản trị cho người dùng nghiệp vụ hoặc vô hiệu hóa Trigger để sửa dữ liệu trực tiếp.

Xếp hạng xét học bổng theo GPA hệ 4 giảm dần, GPA hệ 10 giảm dần, số tín chỉ đạt giảm dần và mã sinh viên tăng dần. Các điều kiện ngưỡng GPA, số tín chỉ tối thiểu, học kỳ đã chốt và trạng thái sinh viên được kiểm tra khi xét.

### 5.4. View và truy vấn

- `v_ket_qua_hoc_tap_tong_hop`: kết quả học tập theo sinh viên và học kỳ.
- `mv_thong_ke_xet_hoc_bong_hk`: thống kê học kỳ đã chốt; cần làm mới khi dữ liệu nguồn thay đổi (đã kiểm chứng từ `0 → 40` dòng sau `REFRESH`).
- `08_queries.sql`: 12 truy vấn nghiệp vụ (`Q01–Q12`), gồm: danh sách sinh viên theo lớp (`Q01`), lớp học phần theo học kỳ (`Q02`), kết quả của sinh viên (`Q03`), thống kê điểm/tín chỉ (`Q04`), danh sách không đạt (`Q05`), xếp hạng xét học bổng (`Q06`), truy vấn con tương quan (`Q07`), `GROUP BY / HAVING` (`Q08`), `UNION` (`Q09`), `INTERSECT` (`Q10`), `EXCEPT` (`Q11`), và `CTE / FILTER` (`Q12`).

```sql
REFRESH MATERIALIZED VIEW quan_ly_sinh_vien.mv_thong_ke_xet_hoc_bong_hk;
SELECT * FROM quan_ly_sinh_vien.mv_thong_ke_xet_hoc_bong_hk;
```

Trên dữ liệu mới seed, View/Materialized View kết quả học kỳ có thể chưa có bản ghi vì chưa chốt học kỳ. Đây không phải lỗi.

## 6. Kiểm thử và nghiệm thu

### 6.1. Chạy kiểm thử tự động

1. Đảm bảo đã triển khai 00–08 trên CSDL thử nghiệm mới, chưa chạy các Procedure làm thay đổi dữ liệu nền.
2. Kiểm tra `SELECT current_database(), session_user;` phải là `dt08_test_tong_hop`, `postgres`.
3. Mở `database/09_tests.sql` trong pgAdmin 4 và nhấn F5 một lần. Kiểm tra tất cả thông báo PASS, không có FAIL/ERROR ngoài dự kiến và kết thúc bằng `ROLLBACK`.
4. Kiểm thử chuyên sâu Trigger: tạo CSDL độc lập `dt08_trigger_review` (đã triển khai `01` → `07`), mở `tests/TRINH_trigger_review_tests.sql` và nhấn F5.

Nếu sử dụng CSDL thử nghiệm có tên khác, tạo bản sao ngoài mã nguồn bằng Git Bash (ví dụ tên đã tạo là `dt08_cv16_test`):

```bash
sed 's/dt08_test_tong_hop/dt08_cv16_test/g' database/09_tests.sql > ../09_tests_cv16_local.sql
```

Mở bản sao đó bằng Query Tool của đúng CSDL thử nghiệm mới. Không dùng bản sao cho CSDL thực tế; không lưu đè hoặc commit bản sửa tên cục bộ. Điều chỉnh tên tương ứng trong phần tạo CSDL của tệp 00 và trong bản sao tệp 09, giữ nguyên các ca kiểm thử và điều kiện bảo vệ còn lại.

| Nhóm | Số nhóm kiểm thử | Trạng thái |
| --- | ---: | --- |
| Bình – Thông tin sinh viên (`BINH01–04`) | 4 | `PASS=4/4` |
| Na – Trạng thái học kỳ/lớp học phần (`KT01–10`) | 10 | `PASS=10/10, FAIL=0/10` |
| Việt – Đăng ký và sĩ số (`VIET-TC1–4`, `VIET05–06`) | 6 | `PASS` toàn bộ |
| Hân – Tính/chốt điểm, rollback, Materialized View (`HAN01–07`) | 7 | `PASS` toàn bộ |
| Trinh – Quy đổi điểm (`TRINH01–05`) | 5 | `PASS` toàn bộ |
| Trinh – Bảo vệ lịch sử (`TRINH-LS01–11`) | 11 | `PASS` toàn bộ |
| Trinh – Điều chỉnh điểm (`TRINH06–08`) | 3 | `PASS` toàn bộ |
| Tích hợp xét học bổng (`HB01–08`) | 3 | `PASS` toàn bộ |
| **Tổng tự động trong `09_tests.sql`** | **49** | **100% PASS** |
| **Kiểm thử chuyên sâu Trigger (`TRINH_trigger_review_tests.sql`)** | **45** | **`PASS=45/45; FAIL=0`** |
| **Kiểm thử thủ công Truy vấn & VIEW (Na)** | **12** | **12/12 PASS** |
| **Kiểm thử thủ công Function (Bình)** | **11** | **11/11 PASS** |

Kết quả kiểm thử tổng hợp cập nhật ngày 21/12/2026 trên PostgreSQL 18: **49/49 nhóm tự động đạt**, **45/45 ca Trigger đạt**, **12/12 truy vấn `Q01–Q12` & 2 VIEW đạt** và **11/11 ca Function đạt**. Trong nhóm quy đổi có 101 giá trị điểm, 10 ca làm tròn và 3 đầu vào sai.

Các nhóm dùng SAVEPOINT và hoàn tác dữ liệu kiểm thử. Sequence/identity có thể tăng dù đã ROLLBACK. Khi gặp lỗi, dừng lại, chạy riêng `ROLLBACK;` trên phiên bị lỗi và kiểm tra nguyên nhân đầu tiên; không bỏ qua ca thất bại.

### 6.2. Ma trận đối chiếu kiểm thử theo từng đối tượng

Bảng dưới đây liên kết từng khai báo trong mã nguồn với ca kiểm thử hợp lệ, ca kiểm thử không hợp lệ và tệp thực thi tương ứng. Ma trận gồm **11 Function, 6 Procedure và 9 Trigger (26 đối tượng)**. Mã ca được giữ nguyên theo thông báo trong các tệp kiểm thử; một số Function trả về kiểu `TRIGGER` được kiểm thử gián tiếp thông qua Trigger gọi Function đó, không gọi độc lập.

#### 6.2.1. Function nghiệp vụ

| Đối tượng | Khai báo | Ca hợp lệ | Ca không hợp lệ | Hình thức / nguồn |
| --- | --- | --- | --- | --- |
| `fn_tinh_diem_hoc_phan` | `database/04_functions.sql` | HAN01 | HAN02, BINH-EX01 | Trực tiếp – `database/09_tests.sql` |
| `fn_quy_doi_diem` | `database/04_functions.sql` | TRINH01, TRINH02 | TRINH03, TRINH04, TRINH05, BINH-EX02 | Trực tiếp – `database/09_tests.sql` |
| `fn_ds_du_dieu_kien_hoc_bong` | `database/04_functions.sql` | HB02, HB08 | HB01, BINH-EX03 | Trực tiếp – `database/09_tests.sql` |

#### 6.2.2. Function hỗ trợ Trigger

Các Function dưới đây có `RETURNS TRIGGER`; việc kiểm thử được thực hiện bằng thao tác INSERT/UPDATE/DELETE/đổi trạng thái làm phát sinh Trigger tương ứng.

| Function | Trigger gọi Function | Ca hợp lệ | Ca không hợp lệ | Tệp kiểm thử |
| --- | --- | --- | --- | --- |
| `fn_kiem_tra_thong_tin_sinh_vien` | `trg_kiem_tra_thong_tin_sinh_vien` | TG01, TG04 | TG02, TG03 | `tests/TRINH_trigger_review_tests.sql` |
| `fn_bao_ve_diem_da_chot` | `trg_bao_ve_diem_da_chot` | TG21, TG27 | TG22–TG26 | `tests/TRINH_trigger_review_tests.sql` |
| `fn_bao_ve_lich_su_dieu_chinh_diem` | Hai Trigger lịch sử điều chỉnh điểm | TG34, TG38 | TG35–TG37 | `tests/TRINH_trigger_review_tests.sql` |
| `fn_kiem_tra_si_so_lop_hoc_phan` | `trg_kiem_tra_si_so_lop_hoc_phan` | TG12, TG15, TG18 | TG13, TG14, TG16, TG17, TG19 | `tests/TRINH_trigger_review_tests.sql` |
| `fn_bao_ve_trang_thai_hoc_ky` | `trg_bao_ve_trang_thai_hoc_ky` | TG29 | TG28, TG30, TG31 | `tests/TRINH_trigger_review_tests.sql` |
| `fn_bao_ve_trang_thai_lop_hoc_phan` | `trg_bao_ve_trang_thai_lop_hoc_phan` | TG09 | TG07, TG08, TG10 | `tests/TRINH_trigger_review_tests.sql` |
| `fn_bao_ve_muc_quy_doi_da_dung` | `trg_bao_ve_muc_quy_doi_da_dung` | TG39 | TG40, TG41 | `tests/TRINH_trigger_review_tests.sql` |
| `fn_kiem_tra_bang_quy_doi` | `trg_kiem_tra_bang_quy_doi` | TG39, TG45 | TG42–TG44 | `tests/TRINH_trigger_review_tests.sql` |

#### 6.2.3. Procedure

| Procedure | Khai báo | Ca hợp lệ | Ca không hợp lệ | Tệp kiểm thử |
| --- | --- | --- | --- | --- |
| `sp_dang_ky_hoc_phan` | `database/05_procedures.sql` | VIET-TC1 | VIET-TC2, VIET-TC3, VIET-TC4 | `database/09_tests.sql` |
| `sp_chot_diem_hoc_phan` | `database/05_procedures.sql` | HAN04 | HAN03 | `database/09_tests.sql` |
| `sp_chot_hoc_ky` | `database/05_procedures.sql` | KT05 | KT06, KT07 | `database/09_tests.sql` |
| `sp_dieu_chinh_diem` | `database/05_procedures.sql` | TRINH06 | TRINH07, TRINH08 | `database/09_tests.sql` |
| `sp_xet_hoc_bong` | `database/05_procedures.sql` | HB02, HB07, HB08 | HB01, HB04, HB05, HB06 | `database/09_tests.sql` |
| `sp_chuyen_trang_thai_lop_hoc_phan` | `database/06_triggers.sql` | KT01, KT04 | KT02, KT04 | `database/09_tests.sql` |

Lưu ý: `KT04` kiểm tra cả chuyển trạng thái hợp lệ và trường hợp yêu cầu chuyển lặp lại trạng thái hiện tại; vì vậy mã ca này xuất hiện ở cả hai cột.

#### 6.2.4. Trigger

| Trigger | Khai báo | Ca hợp lệ | Ca không hợp lệ | Tệp kiểm thử |
| --- | --- | --- | --- | --- |
| `trg_kiem_tra_thong_tin_sinh_vien` | `database/06_triggers.sql` | TG01, TG04 | TG02, TG03 | `tests/TRINH_trigger_review_tests.sql` |
| `trg_bao_ve_diem_da_chot` | `database/06_triggers.sql` | TG21, TG27 | TG22–TG26 | `tests/TRINH_trigger_review_tests.sql` |
| `trg_bao_ve_lich_su_dieu_chinh_diem` | `database/06_triggers.sql` | TG34, TG38 | TG35, TG36 | `tests/TRINH_trigger_review_tests.sql` |
| `trg_kiem_tra_them_lich_su_dieu_chinh_diem` | `database/06_triggers.sql` | TG34, TG38 | TG37 | `tests/TRINH_trigger_review_tests.sql` |
| `trg_kiem_tra_si_so_lop_hoc_phan` | `database/06_triggers.sql` | TG12, TG15, TG18 | TG13, TG14, TG16, TG17, TG19 | `tests/TRINH_trigger_review_tests.sql` |
| `trg_bao_ve_trang_thai_hoc_ky` | `database/06_triggers.sql` | TG29 | TG28, TG30, TG31 | `tests/TRINH_trigger_review_tests.sql` |
| `trg_bao_ve_trang_thai_lop_hoc_phan` | `database/06_triggers.sql` | TG09 | TG07, TG08, TG10 | `tests/TRINH_trigger_review_tests.sql` |
| `trg_bao_ve_muc_quy_doi_da_dung` | `database/06_triggers.sql` | TG39 | TG40, TG41 | `tests/TRINH_trigger_review_tests.sql` |
| `trg_kiem_tra_bang_quy_doi` | `database/06_triggers.sql` | TG39, TG45 | TG42–TG44 | `tests/TRINH_trigger_review_tests.sql` |

**Kết quả thực thi đã ghi nhận:** `database/09_tests.sql` hoàn thành các nhóm kiểm thử tổng hợp với 49/49 nhóm đạt; `tests/TRINH_trigger_review_tests.sql` đạt **45/45 ca Trigger, FAIL=0**. Ma trận trên thể hiện độ bao phủ theo đối tượng; số 45 là số ca kiểm thử Trigger, không phải số lượng Trigger được khai báo. Các ca TG43–TG44 cô lập kiểm tra toàn bảng quy đổi bằng cách tạm tắt Trigger bảo vệ từng dòng trong giao dịch kiểm thử; giao dịch được `ROLLBACK` sau khi hoàn tất.

### 6.3. Kiểm thử đồng thời

Phụ lục ở cuối `09_tests.sql` chứa hướng dẫn cho hai Query Tool độc lập (các câu lệnh được đặt trong comment, không tự chạy khi nhấn F5). Làm theo từng khối trên CSDL thử nghiệm, kiểm tra điều kiện nền trước khi thực hiện và hoàn nguyên sau thử nghiệm. Mục tiêu: hai sinh viên tranh một chỗ cuối, một đăng ký thành công và đăng ký còn lại bị từ chối vì đủ sĩ số. Lỗi timeout không được tính là PASS.

Kết quả kiểm thử đồng thời riêng của Việt không tính vào 49 nhóm tự động. Lưu riêng minh chứng của hai phiên nếu chạy lại trên phiên bản tích hợp.

### 6.4. Kiểm tra đối tượng và dữ liệu sau triển khai

```sql
SELECT c.relkind, COUNT(*) AS so_doi_tuong
FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'quan_ly_sinh_vien' AND c.relkind IN ('r','v','m')
GROUP BY c.relkind ORDER BY c.relkind;

SELECT c.relkind, COUNT(*) AS so_chi_muc
FROM pg_index i JOIN pg_class c ON c.oid = i.indrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'quan_ly_sinh_vien'
GROUP BY c.relkind ORDER BY c.relkind;

SELECT p.prokind, COUNT(*) AS so_routine
FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'quan_ly_sinh_vien'
GROUP BY p.prokind ORDER BY p.prokind;

SELECT COUNT(*) AS so_trigger
FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'quan_ly_sinh_vien' AND NOT t.tgisinternal;
```

Kỳ vọng: 11 bảng (`r`), 1 View (`v`), 1 Materialized View (`m`); 27 chỉ mục trên bảng và 2 trên Materialized View; 6 Procedure (`p`), 3 Function nghiệp vụ cùng 8 Function hỗ trợ Trigger (`f`, tổng cộng 11 Function); 9 Trigger không nội bộ. Đối chiếu số lượng bản ghi với CSDL nguồn tại thời điểm sao lưu.

Kiểm tra nhanh dữ liệu sau phục hồi trên `dt08_restore_kiemthu_20261221`:

```sql
SET search_path TO quan_ly_sinh_vien, pg_catalog;
SELECT
  (SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'quan_ly_sinh_vien' AND table_type = 'BASE TABLE') AS so_bang,
  (SELECT COUNT(*) FROM sinh_vien) AS so_sv,
  (SELECT COUNT(*) FROM mon_hoc) AS so_mon,
  (SELECT COUNT(*) FROM dang_ky_hoc_phan) AS so_dang_ky;
```

Kết quả xác nhận: **`so_bang = 11`**, **`so_sv = 42`**, **`so_mon = 25`**, **`so_dang_ky = 256`**.

## 7. Sao lưu và phục hồi (CV17 & Tổng hợp)

Sử dụng định dạng **Custom**. Chỉ sao lưu/khôi phục CSDL thuộc quyền quản lý của nhóm. Bản sao lưu tổng hợp đã được kiểm chứng phục hồi thành công tại `backup/DT08_tonghop_backup.backup`.

### 7.1. Bằng pgAdmin 4

- **Backup:** chuột phải vào CSDL nguồn (`dt08_test_tong_hop`) → **Backup...** → chọn đường dẫn tệp `backup/DT08_tonghop_backup.backup`, Format **Custom** → Backup. Lưu log thành công (`Process completed`).
- **Restore:** tạo CSDL đích mới, trống (`dt08_restore_kiemthu_20261221`); chuột phải vào CSDL đích → **Restore...** → chọn tệp `backup/DT08_tonghop_backup.backup`, định dạng Custom hoặc Custom/tar → Restore. Lưu log thành công (`Process completed`) và đối chiếu số liệu ở mục 7.3.
- Giữ thông tin chủ sở hữu và quyền như thiết kế. Các role của PostgreSQL là đối tượng toàn cụm và không nằm trong bản dump của một CSDL. Khi restore trên máy khác, quản trị viên cần chuẩn bị đúng các role và quyền theo tệp 05–06 trước khi restore; không thay bằng role superuser cho nghiệp vụ.

### 7.2. Bằng dòng lệnh

Ví dụ chạy ở thư mục gốc repository, với công cụ PostgreSQL 18 đã có trong PATH và kết nối máy cục bộ:

```bash
pg_dump -h localhost -p 5432 -U postgres -Fc -f backup/DT08_tonghop_backup.backup dt08_test_tong_hop
createdb -h localhost -p 5432 -U postgres -T template0 dt08_restore_kiemthu_20261221
pg_restore -U postgres --no-owner --no-privileges --exit-on-error -d dt08_restore_kiemthu_20261221 backup/DT08_tonghop_backup.backup
```

Thay tên CSDL nguồn thực tế nếu cần. Nhập mật khẩu khi công cụ yêu cầu, không đưa mật khẩu vào README hoặc Git. Không triển khai các bảng trước khi restore vào CSDL đích trống; không dùng tùy chọn xóa đối tượng trên CSDL đang sử dụng.

Sau restore, đối chiếu cấu trúc, dữ liệu, khóa, ràng buộc, chỉ mục, Function/Procedure/Trigger, View và truy vấn với CSDL nguồn; kiểm tra quyền sở hữu và quyền thực thi. Số bản ghi phục hồi phải khớp nguồn tại thời điểm sao lưu, không mặc định bằng số liệu seed nếu nguồn đã phát sinh nghiệp vụ. Lưu tệp sao lưu và ảnh/log theo CV17. Không đưa bản sao lưu chứa dữ liệu thật hay bí mật lên GitHub.

### 7.3. Kết quả kiểm chứng backup/restore

Bản sao lưu được sử dụng là `backup/DT08_tonghop_backup.backup`, định dạng Custom. Quá trình phục hồi được thực hiện trên một CSDL đích mới, độc lập với CSDL nguồn.

| Nội dung | Kết quả |
|---|---|
| CSDL nguồn | `dt08_test_tong_hop` |
| CSDL đích | `dt08_restore_kiemthu_20261221` |
| Phiên bản PostgreSQL | 18.6 |
| Phiên bản pg_dump | 18.6 |
| Số bảng sau phục hồi | 11 |
| Số Function | 11 |
| Số Procedure | 6 |
| Số Trigger không nội bộ | 9 |
| Số Index | 29 |
| Số Sequence | 5 |
| Số View và Materialized View | 2 |
| Số Constraint | 176 |
| Tổng số bản ghi của 11 bảng | 352 |

Kết quả kiểm tra cho thấy CSDL nguồn và CSDL đích có cùng số lượng bảng và tổng số bản ghi tại thời điểm đối chiếu. Các đối tượng Function, Procedure, Trigger, Index, Sequence, View và Constraint đều hiện diện sau phục hồi. Việc đối chiếu được thực hiện theo số lượng đối tượng và bản ghi, không thay thế cho kiểm tra checksum từng bản ghi.

## 8. Lỗi thường gặp

| Hiện tượng | Cách xử lý |
| --- | --- |
| `25P02` – current transaction is aborted | Chạy riêng `ROLLBACK;` trong đúng phiên Query Tool, tìm lỗi gốc rồi khắc phục |
| `relation already exists` | Đã có đối tượng hoặc chạy lặp script; kiểm tra CSDL và không xóa bảng tùy tiện |
| `CREATE DATABASE cannot run inside a transaction block` | Chạy riêng câu CREATE DATABASE trên CSDL postgres, ngoài giao dịch |
| Tệp 09 từ chối tên CSDL | Dùng CSDL thử đúng tên hoặc bản sao cục bộ theo mục 6.1 |
| Không tìm thấy schema/bảng | Kiểm tra tên kết nối, thứ tự chạy và search_path; dùng tên schema đầy đủ |
| Lỗi quyền hoặc role khi cài/restore | Dùng tài khoản quản trị để triển khai, kiểm tra role và quyền theo tệp 05–06 |
| Materialized View chưa cập nhật | Thực hiện REFRESH sau khi dữ liệu nguồn thay đổi |
| Có 29 chỉ mục thay vì 27 | Tách 27 chỉ mục trên bảng và 2 chỉ mục trên Materialized View |

## 9. Ghi chú phiên bản và tài liệu

README được đối chiếu và cập nhật ngày **21/12/2026** với mã nguồn đồ án DT08, kế hoạch phân công hoàn thiện, bản thiết kế CSDL cuối cùng, kết quả chạy `database/09_tests.sql`, `tests/TRINH_trigger_review_tests.sql` (`PASS=45/45; FAIL=0`), báo cáo kiểm thử thủ công Truy vấn & VIEW của Na (`Q01–Q12`), báo cáo kiểm thử Function của Bình (`11/11` ca) và kết quả sao lưu/phục hồi `backup/DT08_tonghop_backup.backup` trên PostgreSQL 18. Ở phiên bản này các Function nghiệp vụ đã tồn tại, nhưng không nên suy ra mọi Procedure đều gọi trực tiếp các Function tương ứng; việc đồng bộ triển khai với bản thiết kế cần được nhóm rà soát khi chỉnh sửa nghiệp vụ.

Tài liệu tham khảo: bản thiết kế CSDL cuối cùng của nhóm; tài liệu PostgreSQL 18 tại <https://www.postgresql.org/docs/18/>; tài liệu pgAdmin 4 tại <https://www.pgadmin.org/docs/>.