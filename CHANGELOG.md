Dưới đây là file **CHANGELOG.md** tổng hợp chi tiết toàn bộ các thay đổi bạn đã thực hiện cho dự án **Brew & Bite** trong phiên làm việc vừa qua.

---

# 📋 CHANGELOG - Brew & Bite Project

Tài liệu ghi lại các thay đổi về Cấu trúc dữ liệu (Database), Logic nghiệp vụ (Backend) và Giao diện người dùng (Frontend).

---

## [Unreleased] - 2025-12-02

### 🚀 Tính năng mới (New Features)
*   **Cascading Dropdown cho Địa chỉ:**
    *   Trong trang Profile, thay thế ô nhập khu vực cũ bằng 2 dropdown phụ thuộc nhau: **Chọn Quận/Huyện** -> Tự động lọc **Phường/Xã** tương ứng.
    *   Dữ liệu sử dụng danh sách hành chính hiện hành của TP.HCM.
*   **Hệ thống Thông báo (Toast Notification):**
    *   Loại bỏ `alert()` trình duyệt gây phiền nhiễu.
    *   Thêm `custom-toast` (thông báo nổi) góc phải màn hình, tự động biến mất sau 1.5 giây.

### 💄 Cải thiện Giao diện (UI/UX)
*   **Quy trình Đặt hàng (Checkout Flow):**
    *   Sau khi thanh toán thành công: **Không reload trang**, **Không xóa Chi nhánh đã chọn**.
    *   Giỏ hàng tự động được làm trống (do trạng thái đơn hàng chuyển từ `trong giỏ` -> `đã đặt`), giúp khách hàng có thể đặt tiếp đơn mới ngay lập tức.
*   **Phân quyền hiển thị Profile:**
    *   Ẩn tab **"Sổ địa chỉ"** đối với các tài khoản không phải là Khách hàng thuần túy (Role != `Customer`) để làm gọn giao diện quản lý.

### 🐛 Sửa lỗi (Bug Fixes)
*   **Fix API `/progress` (Thanh tiến trình VIP):**
    *   Sửa lỗi **hardcode** tháng 11 trong code Node.js.
    *   Cập nhật logic lấy tháng/năm hiện tại động theo thời gian thực.
*   **Fix Stored Procedures tính toán chi tiêu (`sp_GetLoyaltyProgress`, `sp_CheckLoyaltyEligibility`):**
    *   **Lỗi:** Trả về 0 do `INNER JOIN` với bảng `Payment` (trong khi quy trình checkout web chưa tạo record thanh toán).
    *   **Khắc phục:** Bỏ `JOIN Payment`, chỉ lọc theo `Order.Status = N'đã đặt'`.
    *   Sửa công thức tính giảm giá: `(1 - Rate/100.0)` thay vì `(1 - Rate)`.

### 🗃️ Cơ sở dữ liệu (Database Changes)
*   **Thay đổi cấu trúc bảng `Branch`:**
    *   Xóa khóa ngoại tham chiếu tới bảng `Address`.
    *   Chuyển cột `Address` sang kiểu `NVARCHAR(255)` để nhập địa chỉ thủ công (Text).
*   **Làm sạch & Chuẩn hóa dữ liệu:**
    *   Xóa sạch bảng `Region` cũ.
    *   Nạp lại dữ liệu **Full Phường/Xã/Quận/Huyện** của TP.HCM (dữ liệu hiện hành, không dùng danh sách sáp nhập mới).
*   **Cập nhật Logic tính điểm (`fn_CalculateLoyaltyPoints`):**
    *   Tính trên **Tổng tiền gốc (Subtotal)** trước khi trừ Voucher.
    *   Sử dụng hàm `FLOOR` để làm tròn xuống (10.000đ = 1 điểm, 19.000đ = 1 điểm).
*   **Cập nhật `sp_Checkout_Order`:**
    *   STATUS = 'đã đặt' để lọc ra những Order đã được "Thanh toán".
    *   Đồng bộ thời gian ghi nhận đơn hàng bằng `GETDATE()` (Local Server Time) thay vì `SYSUTCDATETIME()` để khớp với hàm tính điểm.
    *   Tự động cập nhật điểm tích lũy vào bảng `Customer` ngay sau khi thanh toán.

### ⚙️ Backend Logic
*   **User Registration:** Tự động tạo bản ghi trong bảng `Customer` cho mọi User mới đăng ký, đảm bảo tính nhất quán dữ liệu.

---

> **Lưu ý cho Developer:**
> Khi triển khai lại Database, vui lòng chạy script **"All-in-One Clean Script"** phiên bản mới nhất để đảm bảo cấu trúc bảng `Branch` là `NVARCHAR` và dữ liệu `Region` được nạp đầy đủ.