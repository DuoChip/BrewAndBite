# Báo cáo Cập nhật Hệ thống & Hướng dẫn Kết nối Database
**Dự án:** Brew & Bite (BTL2 - Hệ Cơ sở dữ liệu)  
**Ngày cập nhật:** 23/11/2025

---

## PHẦN 1: TỔNG HỢP CÁC THAY ĐỔI (CHANGELOG)

Dưới đây là danh sách các thay đổi kiến trúc và logic đã được thực hiện để đáp ứng các yêu cầu nghiệp vụ (phân quyền, ràng buộc toàn vẹn, trigger).

### 1. Cơ sở dữ liệu (SQL Server)

#### A. Cấu trúc Bảng (Schema)
* **Loại bỏ bảng `AppUser`:** Hợp nhất quy trình xác thực vào bảng chính `Users` để tránh dư thừa dữ liệu và sai lệch ID.
* **Cập nhật bảng `Users`:**
    * Thay đổi ràng buộc cột `phone`: Chuyển từ `CONSTRAINT UNIQUE` sang **Filtered Unique Index** (`WHERE phone IS NOT NULL`).
    * *Lý do:* Cho phép nhiều tài khoản có giá trị `NULL` (chưa cập nhật SĐT) mà không bị lỗi trùng lặp.

#### B. Thủ tục & Trigger (Logic)
* **SP `sp_User_Login`:**
    * Cập nhật để trả về đồng thời `system_role` (từ bảng Users) và `role_in_store` (từ bảng Store_Personnel).
* **SP `sp_User_Register`:**
    * Sửa logic để Insert trực tiếp vào `Users` và tự động tạo dòng tương ứng trong `Customer` hoặc các bảng con khác.
* **Trigger `trg_Check_Product_Manager_Permission` (Yêu cầu 2.2):**
    * *Cơ chế:* Kích hoạt sau khi `INSERT` hoặc `UPDATE` trên bảng `Product`.
    * *Logic:* Kiểm tra cột `last_modified_by`. Nếu người thực hiện là nhân viên cửa hàng nhưng không có chức vụ `manager`, hệ thống sẽ **Rollback** và báo lỗi.

#### C. Dữ liệu mẫu (Seeding)
    1.  Xóa sạch dữ liệu rác và reset ID tự tăng.
    2.  Khởi tạo bộ tài khoản chuẩn: **Manager, Staff, Admin, Support, Shipper, Customer**.

---

### 2. Backend (Node.js / Express)

* **Logic Phân quyền (`routes/auth.js`):**
    * Xây dựng cơ chế ưu tiên Role: `Effective Role` = `Store Role` (nếu có) OR `System Role`.
    * Đảm bảo trả về đúng vai trò (ví dụ: `staff`, `manager`) thay vì vai trò chung chung (`store_personnel`).
* **CRUD Sản phẩm (`routes/products.js`):**
    * Cập nhật API để nhận `user_id` từ client và truyền xuống Stored Procedure (phục vụ Trigger).

---

### 3. Frontend (Giao diện & Trải nghiệm)

* **Đồng bộ Header:**
    * Áp dụng thiết kế Header chuẩn (Logo, Menu, Active state) cho tất cả các trang.
    * Sửa lỗi CSS (Z-Index, White-space) để menu không bị vỡ dòng hay bị che khuất.
* **Hệ thống Menu Động (`auth-ui.js`):**
    * Tự động ẩn các mục thừa (Giỏ hàng, Về chúng tôi) với nhân viên.
    * Tự động thêm nút **"Quản lý SP"** (Màu đỏ/cam) nếu là Manager.
    * Thêm tính năng **"Chuyển chế độ"** (Làm việc <-> Mua sắm) cho nhân viên.
* **Bảo mật trang (`product-management.html`):**
    * Thêm script chặn truy cập trái phép ngay tại thẻ `<head>` (đá về Login nếu không phải Manager).
* **Trang Login:**
    * Thêm Modal chọn vai trò khi Manager đăng nhập.
    * Fix lỗi lưu cache role cũ (`localStorage.removeItem`).