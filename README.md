# Hệ thống Quản lý Brew & Bite 

## Mô tả
Ứng dụng web quản lý hệ thống Brew & Bite, kết nối với MS SQL Server 
## Yêu cầu hệ thống

### Backend
- Node.js (v14 trở lên)
- MS SQL Server (từ 2012 mà phổ biến sài 2022, mới nhất 2025 ) 
- npm hoặc yarn

## Cài đặt

### 1. Cài đặt Database

1. Mở SQL Server Management Studio (SSMS)
2. Chạy file `01_create_tables_checked.sql` để tạo database và các bảng
3. Chạy file `03_sample_data_checked.sql` để nhập dữ liệu mẫu
4. Lần lượt chạy các file thủ tục/hàm:
    - 'createTable.sql'
    chạy xong này nhớ connect sang db BrewAndBite
    - 'sampleData.sql'
    - '2.1.sql'
   - `05_procedures_query.sql`
   - `06_functions.sql`
   - `07_procedures_crud_product.sql`
   - `08_procedures_cart.sql`
   - `09_auth.sql`
## luc chay database nho reload trong ssms
### 2. Cài đặt Backend

```bash
# Cài đặt dependencies
npm install

# Hoặc
yarn install
```

### 3. Cấu hình kết nối Database

Mở file `server.js` và cập nhật thông tin kết nối:

```javascript
const config = {
    user: 'sa',                    // Tên đăng nhập SQL Server
    password: 'YourPassword123',    // Mật khẩu
    server: 'localhost',            // Địa chỉ server
    database: 'BrewAndBite',       // Tên database
    options: {
        encrypt: false,
        trustServerCertificate: true, // chạy win chơi chơi 
        enableArithAbort: true
    }
};
```
##nhớ bật port, pipe đồ của server lên. lúc tạo user ròi chỉnh mode sang SQL Server nhớ restart :00
### 4. Chạy ứng dụng

```bash
# Chạy server
npm start

# Hoặc chạy với nodemon (tự động restart khi có thay đổi)
npm run dev
```

Server sẽ chạy tại: `http://localhost:3000`

## Cấu trúc dự án

```đọc vui thôi thay đỏi hơi nhiều ròi
btl2/
├── server.js                      # Backend server (Express + mssql)
├── package.json                   # Dependencies
├── 01_create_tables_checked.sql   # Tạo database và bảng
├── 03_sample_data_checked.sql     # Dữ liệu mẫu
├── 05_procedures_query.sql        # Stored procedures truy vấn
├── 06_functions.sql               # Functions tính toán
├── 07_procedures_crud_product.sql # CRUD Product (2.1)
├── 08_procedures_cart.sql         # Stored procedures giỏ hàng
├── 09_auth.sql                    # Bảng AppUser + proc đăng nhập
├── public/                        # Frontend files
│   ├── home.html                  # Trang chủ/giới thiệu
│   ├── index.html                 # Thực đơn (3.2)
│   ├── product-management.html    # Quản lý sản phẩm (3.1)
│   ├── reports.html / sales-report.html # Báo cáo (3.3)
│   ├── cart.html                  # Giỏ hàng
│   ├── deals.html                 # Ưu đãi hot
│   ├── branches.html              # Chi nhánh
│   ├── login.html                 # Đăng nhập/Đăng ký
│   ├── css/
│   │   └── style.css              # CSS chung
│   └── js/
│       ├── app.js                 # JavaScript chung
│       ├── product-management.js  # JS cho quản lý sản phẩm
│       ├── product-list.js        # (legacy) helper
│       ├── sales-report.js        # JS cho báo cáo
│       └── cart.js                # JS cho giỏ hàng
└── README.md                       # File này
```

## Các chức năng đã hiện thực

### 3.1. Quản lý Sản phẩm (bỏ roi) 
- **URL:** `http://localhost:3000/products/manage`
- **Chức năng:**
  - Thêm sản phẩm mới (gọi `sp_Product_Insert`)
  - Sửa thông tin sản phẩm (gọi `sp_Product_Update`)
  - Xóa sản phẩm (gọi `sp_Product_Delete`)
  - Validate dữ liệu đầu vào
  - Hiển thị thông báo lỗi cụ thể

### 3.2. Danh sách Sản phẩm
- **URL:** `http://localhost:3000/products`
- **Chức năng:**
  - Tìm kiếm sản phẩm theo tên (gọi `sp_SearchProducts`)
  - Lọc theo trạng thái, giá, chi nhánh; sắp xếp theo giá/tên
  - Thêm nhanh vào giỏ hàng (gọi `sp_Cart_AddItem`)
  - Hiển thị gợi ý món tương tự

### 3.3. Báo cáo Doanh thu (bỏ roi) 
- **URL:** `http://localhost:3000/reports/sales`
- **Chức năng:**
  - Thống kê doanh thu sản phẩm theo chi nhánh (gọi `sp_ProductSalesByBranch`)
  - Lọc theo chi nhánh, khoảng thời gian, doanh thu tối thiểu
  - Tính điểm tích lũy khách hàng (gọi `fn_CalculateLoyaltyPoints`)
  - Hiển thị thống kê tổng quan

### Giỏ hàng 
- **URL:** `http://localhost:3000/cart`
- **Chức năng:** xem giỏ hàng khách, thêm/xoá/cập nhật số lượng (gọi `sp_Cart_*`)

### Đăng nhập / Đăng ký
- **URL:** `http://localhost:3000/login`
- **Chức năng:** gọi `sp_User_Login` và `sp_User_Register` thông qua API `/api/auth`
- **Tài khoản mẫu:** `coffee@brewandbite.com / 12345678` (được tạo bởi `09_auth.sql`)

## API Endpoints

### Products
- `GET /api/products` - Lấy danh sách sản phẩm (có filter)
- `GET /api/products/:id` - Lấy thông tin một sản phẩm
- `POST /api/products` - Thêm sản phẩm mới
- `PUT /api/products/:id` - Cập nhật sản phẩm
- `DELETE /api/products/:id` - Xóa sản phẩm

### Reports v (kp view cua customer)
- `GET /api/reports/sales` - Báo cáo doanh thu
- `GET /api/customers/:id/loyalty-points` - Tính điểm tích lũy
- `GET /api/orders/:id/total` - Tính tổng đơn hàng với giảm giá

### Branches
- `GET /api/branches` - Lấy danh sách chi nhánh

### Cart
- `GET /api/cart?customer_id=1`
- `POST /api/cart/items`
- `PUT /api/cart/items/:orderDetailId`
- `DELETE /api/cart/items/:orderDetailId`

### Auth
- `POST /api/auth/login`
- `POST /api/auth/register`

## Lưu ý

1. **Kết nối Database:** Đảm bảo SQL Server đang chạy và thông tin kết nối trong `server.js` chính xác
2. **Stored Procedures:** Cần chạy các file SQL để tạo stored procedures và functions trước khi sử dụng
3. **Port:** Mặc định server chạy trên port 3000, có thể thay đổi trong `server.js`

## Troubleshooting

### Lỗi kết nối database
- Kiểm tra SQL Server đang chạy
- Kiểm tra thông tin đăng nhập trong `server.js`
- Kiểm tra firewall và network

### Lỗi stored procedure không tồn tại
- Chạy lại các file SQL để tạo stored procedures
- Kiểm tra tên database có đúng là `BrewAndBite`

## Tác giả
viiu



