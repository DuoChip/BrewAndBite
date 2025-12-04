# ☕ Hệ thống Quản lý Brew & Bite (Full Stack)

## 📖 Mô tả
Ứng dụng web toàn diện quản lý chuỗi cửa hàng cà phê **Brew & Bite**, được xây dựng trên nền tảng **Node.js** (Express) kết nối trực tiếp với **MS SQL Server**. Hệ thống hỗ trợ đầy đủ quy trình từ đặt hàng, quản lý kho, báo cáo doanh thu đến tích điểm thành viên.

---

## 🛠 Yêu cầu hệ thống

- **Backend:** Node.js (v14 trở lên)
- **Database:** MS SQL Server (khuyến nghị bản 2019 hoặc 2022)
- **Package Manager:** npm hoặc yarn
- **Trình duyệt:** Chrome/Edge (Hỗ trợ tốt nhất cho CSS hiện đại)

---

## 📥 Hướng dẫn Cài đặt & Sử dụng (Chi tiết)

Để chạy dự án này trên máy local, bạn vui lòng làm theo các bước sau:

### 1. Clone dự án về máy
Mở Terminal hoặc Command Prompt và chạy lệnh sau để tải source code:

```bash
# Clone repository về máy
git clone https://github.com/thzii/DATABASE-assignment2.git

# Di chuyển vào thư mục dự án
cd DATABASE-assignment2
```

### 2. Cài đặt các thư viện (Dependencies)
Đảm bảo bạn đã cài đặt **Node.js** trên máy. Sau đó chạy:

```bash
npm install
```

### 3. Thiết lập Cơ sở dữ liệu (SQL Server)
1. Mở **SQL Server Management Studio (SSMS)**.
2. Tạo database mới tên là `BrewAndBite`.
3. Mở tất cả các file trong folder `/data` và chạy (`F5`) để:
    - Tạo toàn bộ bảng (`CREATE TABLE`).
    - Nạp dữ liệu mẫu chuẩn (`INSERT`).
    - Tạo các Stored Procedures, Functions và Triggers.
4. **Lưu ý:** Đảm bảo user kết nối (thường là `sa`) có quyền `db_owner` trên database này.

### 4. Cấu hình kết nối
Mở file `db.js` (hoặc `server.js` tùy cấu trúc của bạn) và chỉnh sửa thông tin đăng nhập SQL Server của bạn:

```javascript
const config = {
    user: '[username]',             // Tên đăng nhập SQL của bạn
    password: '[your_password]',   // Mật khẩu SQL của bạn
    server: 'localhost', 
    database: 'BrewAndBite',
    // ...
};
```

### 5. Khởi chạy ứng dụng
```bash
npm start
```
Mở trình duyệt và truy cập: `http://localhost:3001`

---

## 📂 Cấu trúc Dự án

```
DATABASE_ASSIGNMENT2/
├── public/                        # Giao diện Frontend (Static Files)
│   ├── assets/                    # Hình ảnh, logo
│   ├── css/                       # CSS (Bootstrap + Custom)
│   ├── gif/                       # Ảnh động Demo (Dùng cho README)
│   ├── js/                        # Logic xử lý phía Client
│   │   ├── app.js                 # Helper chung (Toast, Format tiền...)
│   │   ├── auth-ui.js             # Xử lý hiển thị User/Logout/Dropdown
│   │   ├── cart.js                # Logic giỏ hàng, checkout, voucher
│   │   ├── product-list.js        # Logic hiển thị danh sách món (Search/Filter)
│   │   ├── product-management.js  # Logic trang Admin (CRUD sản phẩm)
│   │   ├── profile.js             # Logic trang cá nhân, sổ địa chỉ
│   │   ├── reports.js             # Logic vẽ biểu đồ báo cáo
│   │   └── session.js             # Quản lý phiên đăng nhập (LocalStorage)
│   ├── about.html                 # Trang giới thiệu
│   ├── branches.html              # Danh sách chi nhánh
│   ├── cart.html                  # Giao diện Giỏ hàng
│   ├── deals.html                 # Trang Ưu đãi & Voucher
│   ├── home.html                  # Trang chủ (Landing Page)
│   ├── index.html                 # Trang Thực đơn chính
│   ├── login.html                 # Trang Đăng nhập / Đăng ký
│   ├── product-management.html    # Trang Quản lý (Dành cho Admin/Manager)
│   └── profile.html               # Trang Hồ sơ cá nhân
├── routes/                        # API Backend (Node.js Express)
│   ├── auth.js                    # API Đăng nhập/Đăng ký/Session
│   ├── branches.js                # API lấy danh sách chi nhánh
│   ├── cart.js                    # API thêm/xóa/sửa giỏ hàng
│   ├── products.js                # API CRUD sản phẩm & Category Count
│   ├── user.js                    # API thông tin user, địa chỉ
│   └── voucher.js                 # API áp dụng voucher, tính điểm VIP
├── utils/                         # Các hàm tiện ích server
├── db.js                          # Kết nối Database (Pool Connection)
├── package.json                   # Khai báo dependencies
└── server.js                      # File chạy chính của Server
```

---

## ✨ Các Chức năng chính

### 1. Phân quyền Người dùng (Role-based)
- **Khách hàng (Customer):** Mua hàng, xem lịch sử, tích điểm, quản lý địa chỉ.
- **Quản lý (Manager/Admin):** Truy cập trang Quản lý sản phẩm, Xem báo cáo doanh thu.
- **Nhân viên (Staff):** Phân công và giao hàng.
- **Cơ chế:** Tự động chuyển hướng và ẩn/hiện menu dựa trên Role khi đăng nhập.

### 2. Đặt hàng & Giỏ hàng thông minh
- **Chọn chi nhánh:** Khách hàng phải chọn chi nhánh trước khi đặt (để kiểm tra tồn kho chính xác tại đó).
- **Giỏ hàng:** 
  - Tự động lưu trạng thái `N'trong giỏ'` xuống Database (đồng bộ giữa các thiết bị).
  - Cảnh báo nếu thêm món từ chi nhánh khác (Gợi ý xóa giỏ cũ).
- **Voucher:** Áp dụng mã giảm giá trực tiếp, tự động tính lại tổng tiền.
- **Thanh toán:** Chuyển trạng thái đơn sang `N'đã đặt'`, tính điểm tích lũy ngay lập tức.

### 3. Thực đơn & Tìm kiếm (Advanced)
- **Bộ lọc đa năng:** Lọc theo Danh mục, Khoảng giá, Tên món.
- **Đếm số lượng (Real-time):** Hiển thị số lượng món trong từng danh mục (Sử dụng SQL Cursor/Loop ở backend để đếm chuẩn xác).
- **Sắp xếp:** Giá tăng/giảm, Tên A-Z.

### 4. Quản lý Hồ sơ & Địa chỉ (Cascading Dropdown)
- **Sổ địa chỉ:** Thêm mới địa chỉ với 2 cấp Dropdown: **Chọn Quận/Huyện** -> Tự động load danh sách **Phường/Xã** tương ứng (Dữ liệu chuẩn TP.HCM).
- **Lịch sử đơn hàng:** Xem lại các đơn đã đặt, trạng thái đơn, tổng tiền.
- **Thẻ thành viên:** Xem hạng thành viên và điểm tích lũy (Tính toán tự động bằng SQL Function).

### 5. Quản trị (Admin Dashboard)
- **CRUD Sản phẩm:** Thêm, Xóa, Sửa sản phẩm. 
  - *Trigger bảo mật:* Chỉ cho phép Manager thực hiện các thao tác này.

---

## 🎥 DEMO

### 1. Login
![Demo Login](./public/gif/login.gif)

### 1. Trang chủ
*(Dán GIF demo cảnh lướt menu, thêm vào giỏ, chọn chi nhánh và checkout tại đây)*
![Demo Home](./public/gif/home.gif)

### 2. Menu
*(Dán GIF demo cảnh thêm sửa xóa món trong giỏ, áp mã giảm giá)*
![Demo Menu](./public/gif/menu.gif)

### 3. Branch
*(Dán GIF demo cảnh vào profile, thêm địa chỉ chọn Quận -> ra Phường)*
![Demo Branch](./public/gif/branch.gif)

### 4. Deals
*(Dán GIF demo trang quản lý sản phẩm và xem biểu đồ báo cáo)*
![Demo Deals](./public/gif/deals.gif)

### 5. Cart
*(Dán GIF demo trang quản lý sản phẩm và xem biểu đồ báo cáo)*
![Demo Cart](./public/gif/cart.gif)

### 6. Info
*(Dán GIF demo trang quản lý sản phẩm và xem biểu đồ báo cáo)*
![Demo Info](./public/gif/info.png)

### 7. Profile
*(Dán GIF demo trang quản lý sản phẩm và xem biểu đồ báo cáo)*
![Demo Profile](./public/gif/profile.gif)

### 8. Deals
*(Dán GIF demo trang quản lý sản phẩm và xem biểu đồ báo cáo)*
![Demo Product Management](./public/gif/product-management.gif)
---

## 📝 API Endpoints Chính

### 1. NHÓM XÁC THỰC (AUTH)
*Dành cho quản lý User, đăng nhập, đăng ký*

| Method | Endpoint | Mô tả | Tham số (Body/Params) |
| :--- | :--- | :--- | :--- |
| **POST** | `/api/auth/login` | Đăng nhập hệ thống | `email`, `password` |
| **POST** | `/api/auth/register` | Đăng ký tài khoản mới | `full_name`, `email`, `password`, `phone` |

---

### 2. NHÓM SẢN PHẨM (PRODUCTS)
*Dành cho hiển thị Menu và quản lý Sản phẩm (Admin)*

| Method | Endpoint | Mô tả | Tham số (Body/Params) |
| :--- | :--- | :--- | :--- |
| **GET** | `/api/products` | Lấy danh sách sản phẩm (Search/Filter) | `product_name`, `min_price`, `max_price`, `status`, `branch_id` |
| **GET** | `/api/products/category-counts` | Đếm số lượng sản phẩm theo danh mục (Sử dụng SQL Cursor) | *Không có* |
| **GET** | `/api/products/:id` | Lấy chi tiết một sản phẩm (để sửa) | `id` (Param) |
| **POST** | `/api/products` | Thêm sản phẩm mới (Admin) | `name`, `base_price`, `status`, `branch_ids`... |
| **PUT** | `/api/products/:id` | Cập nhật thông tin sản phẩm (Admin) | `name`, `base_price`, `status`, `branch_list`... |
| **DELETE** | `/api/products/:id` | Xóa sản phẩm (Admin) | `id` (Param), `user_id` (Query) |

---

### 3. NHÓM GIỎ HÀNG & ĐẶT HÀNG (CART)
*Dành cho quy trình mua sắm của khách hàng*

| Method | Endpoint | Mô tả | Tham số (Body/Params) |
| :--- | :--- | :--- | :--- |
| **GET** | `/api/cart` | Lấy thông tin giỏ hàng hiện tại | `customer_id` (Query) |
| **POST** | `/api/cart/items` | Thêm sản phẩm vào giỏ (Upsert) | `customer_id`, `product_id`, `quantity`, `branch_id` |
| **PUT** | `/api/cart/items/:key` | Cập nhật số lượng món trong giỏ | `key` (order-product-branch), `quantity` |
| **DELETE** | `/api/cart/items/:itemKey` | Xóa một món khỏi giỏ | `itemKey` (Param) |
| **DELETE** | `/api/cart/clear` | Xóa toàn bộ giỏ hàng (Khi đổi chi nhánh) | `customer_id` (Query) |
| **POST** | `/api/cart/checkout` | Thanh toán đơn hàng (Chốt đơn) | `order_id` |

---

### 4. NHÓM NGƯỜI DÙNG & HỒ SƠ (USER)
*Dành cho trang Profile cá nhân*

| Method | Endpoint | Mô tả | Tham số (Body/Params) |
| :--- | :--- | :--- | :--- |
| **GET** | `/api/user/profile/:id` | Lấy thông tin cá nhân cơ bản | `id` (User ID) |
| **POST** | `/api/user/profile` | Cập nhật thông tin cá nhân | `user_id`, `first_name`, `last_name`, `phone` |
| **GET** | `/api/user/addresses/:id` | Lấy danh sách địa chỉ đã lưu | `id` (User ID) |
| **POST** | `/api/user/address` | Thêm địa chỉ mới | `user_id`, `house`, `street`, `region_id` |
| **GET** | `/api/user/regions` | Lấy danh sách Quận/Huyện/Phường/Xã | *Không có* |
| **GET** | `/api/user/loyalty/:userId` | Lấy điểm tích lũy thành viên | `userId` (Param) |
| **GET** | `/api/user/history/:userId` | Lấy lịch sử đơn hàng đã đặt | `userId` (Param) |

---

### 5. NHÓM KHUYẾN MÃI (VOUCHER & LOYALTY)
*Dành cho áp dụng mã giảm giá và tiến trình VIP*

| Method | Endpoint | Mô tả | Tham số (Body/Params) |
| :--- | :--- | :--- | :--- |
| **GET** | `/api/voucher/list` | Lấy danh sách voucher công khai (Ẩn VIP) | *Không có* |
| **GET** | `/api/voucher/info/:code` | Lấy thông tin chi tiết 1 voucher | `code` (Param) |
| **POST** | `/api/voucher/apply` | Áp dụng voucher vào đơn hàng | `order_id`, `voucher_code` |
| **DELETE** | `/api/voucher/remove/:orderId` | Gỡ bỏ voucher khỏi đơn hàng | `orderId` (Param) |
| **POST** | `/api/voucher/progress` | Lấy tiến trình chi tiêu tháng này (VIP Bar) | `customer_id` |
| **POST** | `/api/voucher/check-loyalty` | Kiểm tra điều kiện đạt VIP (Trigger logic) | `customer_id` |

---

### 6. NHÓM CHI NHÁNH (BRANCHES)
*Dành cho việc chọn chi nhánh mua hàng*

| Method | Endpoint | Mô tả | Tham số (Body/Params) |
| :--- | :--- | :--- | :--- |
| **GET** | `/api/branches` | Lấy danh sách tất cả chi nhánh | *Không có* |

---

## 👨‍💻 Tác giả
**Thực hiện bởi:**
- Đào Quang Dương - 2310579
- Phạm Đình Được - 2310761
- Trần Quốc Nam - 2312197
- Hà Bảo Nhi - 2312496
- Đặng Thị Thuý Vi - 2313877

**Bài tập lớn 2**: Hệ Cơ sở dữ liệu (Database Assignment 2)

Dưới đây là nội dung bổ sung cho file `README.md`. Bạn có thể thay thế mục **Cài đặt** cũ bằng mục chi tiết hơn dưới đây, và thêm mục **Hỗ trợ** vào cuối file.

---

## ❓ Thắc mắc & Báo lỗi (Issues)

Nếu bạn gặp bất kỳ lỗi nào trong quá trình cài đặt hoặc sử dụng, hoặc có câu hỏi về code, vui lòng tạo một **Issue** trên Repository này.

1. Vào tab **Issues** trên GitHub.
2. Nhấn nút **New Issue**.
3. Mô tả chi tiết lỗi bạn gặp phải (kèm ảnh chụp màn hình nếu có).

Chúng tôi sẽ cố gắng phản hồi sớm nhất có thể!