// =============================================
// File: product-management.js
// Mô tả: Quản lý sản phẩm & Phân phối chi nhánh (Full Logic)
// =============================================

// Hàm tiện ích (để tránh phụ thuộc app.js)
function formatCurrency(amount) { return new Intl.NumberFormat('vi-VN').format(amount); }
function showAlert(type, msg) {
    const container = document.getElementById('alertContainer');
    const alertType = type === 'success' ? 'success' : 'danger';
    const icon = type === 'success' ? 'check-circle-fill' : 'exclamation-triangle-fill';
    container.innerHTML = `<div class="alert alert-${alertType} alert-dismissible fade show"><i class="bi bi-${icon} me-2"></i> ${msg}<button type="button" class="btn-close" data-bs-dismiss="alert"></button></div>`;
    setTimeout(() => { const alert = container.querySelector('.alert'); if(alert) new bootstrap.Alert(alert).close(); }, 3000);
}

// IIFE để đóng gói code
(function() {
    let allProducts = [];
    let isEditing = false;

    document.addEventListener('DOMContentLoaded', () => {
        loadProducts();
        loadBranchesForForm(); // Tải danh sách chi nhánh vào form
        
        const form = document.getElementById('productForm');
        if (form) form.addEventListener('submit', handleFormSubmit);
        
        const btnCancel = document.getElementById('btnCancel');
        if (btnCancel) btnCancel.addEventListener('click', resetForm);

        // Xử lý nút "Chọn tất cả chi nhánh"
        const checkAll = document.getElementById('checkAllBranches');
        if (checkAll) {
            checkAll.addEventListener('change', function() {
                const checkboxes = document.querySelectorAll('.branch-option');
                checkboxes.forEach(cb => {
                    cb.checked = this.checked;
                    cb.disabled = this.checked; // Disable để user hiểu là "All"
                });
            });
        }
    });

    // 1. Tải danh sách Chi nhánh (Checkbox)
    async function loadBranchesForForm() {
        try {
            const res = await fetch('/api/branches');
            const data = await res.json();
            const container = document.getElementById('branchCheckboxes');
            if (!container) return;

            if (!data.success || !data.data.length) {
                container.innerHTML = '<div class="text-danger">Không tải được chi nhánh</div>';
                return;
            }

            container.innerHTML = data.data.map(b => `
                <div class="col-6">
                    <div class="form-check">
                        <!-- [ĐÃ SỬA] Thêm class form-check-input-custom -->
                        <input class="form-check-input branch-option form-check-input-custom" 
                            type="checkbox" value="${b.branch_id}" id="branch_${b.branch_id}" disabled checked>
                        <label class="form-check-label" for="branch_${b.branch_id}">${b.name}</label>
                    </div>
                </div>
            `).join('');
        } catch (err) { console.error(err); }
    }

    // 2. Tải danh sách Sản phẩm
    async function loadProducts() {
        try {
            const res = await fetch('/api/products');
            const data = await res.json();
            if (!data.success) throw new Error(data.message);
            allProducts = data.data || [];
            renderTable(allProducts);
        } catch (err) {
            document.getElementById('productsTableBody').innerHTML = `<tr><td colspan="6" class="text-center text-danger">Lỗi: ${err.message}</td></tr>`;
        }
    }

    function renderTable(products) {
        const tbody = document.getElementById('productsTableBody');
        if (!products.length) { 
            tbody.innerHTML = `<tr><td colspan="6" class="text-center text-muted py-4">Chưa có sản phẩm nào.</td></tr>`; 
            return; 
        }

        tbody.innerHTML = products.map(p => {
            // [SỬA] Mapping đúng tên cột từ SQL (Product_Name, Base_price, Status, Product_ID)
            const pID = p.Product_ID;
            
            // Tên cột trong SP là Product_Name (không phải name)
            const pName = p.Product_Name || p.Name || 'Sản phẩm';
            
            const pDesc = p.Description || '';
            const pPrice = p.Base_price || 0;
            const pStatus = p.Status;

            let badgeClass = 'badge-discontinued';
            let statusText = pStatus;

            // Logic hiển thị trạng thái (giữ nguyên hoặc chỉnh lại cho khớp với tiếng Việt trong DB)
            if(pStatus === 'Đang bán') { 
                badgeClass = 'badge-available'; 
            } else if(pStatus === 'Hết hàng') { 
                badgeClass = 'badge-out_of_stock'; 
            } else if(pStatus === 'Ngừng kinh doanh') { 
                badgeClass = 'badge-discontinued'; 
            }
            
            const safeName = (pName || '').replace(/'/g, "\\'");
            
            return `
                <tr>
                    <td><strong>#${pID}</strong></td>
                    <td><span class="fw-bold" style="color: #8B4513;">${pName}</span></td>
                    <td class="text-muted small">${pDesc.substring(0, 50)}...</td>
                    <td class="fw-bold">${formatCurrency(pPrice)}</td>
                    <td><span class="badge-status ${badgeClass}">${pStatus}</span></td>
                    <td>
                        <button class="btn btn-sm btn-edit-custom me-2" onclick="editProduct(${pID})"><i class="bi bi-pencil-square"></i> Sửa</button>
                        <button class="btn btn-sm btn-delete-custom" onclick="deleteProduct(${pID}, '${safeName}')"><i class="bi bi-trash"></i> Xóa</button>
                    </td>
                </tr>
            `;
        }).join('');
    }

    // 3. Xử lý Submit Form
    async function handleFormSubmit(e) {
        e.preventDefault();
        const userRaw = localStorage.getItem('brew_user');
        if (!userRaw) { window.location.href = '/login'; return; }
        const currentUser = JSON.parse(userRaw);

        // Validation: Kiểm tra chi nhánh
        let selectedBranches = [];
        const isAll = document.getElementById('checkAllBranches').checked;
        if (!isAll) {
            document.querySelectorAll('.branch-option:checked').forEach(cb => selectedBranches.push(cb.value));
            if (selectedBranches.length === 0) { showAlert('danger', 'Vui lòng chọn ít nhất 1 chi nhánh!'); return; }
        }
        const branchListStr = isAll ? 'ALL' : selectedBranches.join(',');

        const formData = {
            name: document.getElementById('productName').value.trim(),
            description: document.getElementById('productDescription').value.trim(),
            base_price: parseFloat(document.getElementById('basePrice').value),
            status: document.getElementById('productStatus').value,
            user_id: currentUser.id,
            branch_list: branchListStr
        };

        const btnSubmit = document.getElementById('btnSubmit');
        
        // Lưu lại trạng thái cũ để phòng trường hợp LỖI thì khôi phục lại
        const textBeforeSubmit = btnSubmit.innerHTML;
        const classBeforeSubmit = btnSubmit.className;

        // Chuyển sang trạng thái loading
        btnSubmit.disabled = true; 
        btnSubmit.innerHTML = '<span class="spinner-border spinner-border-sm"></span> Đang xử lý...';

        try {
            let url = '/api/products', method = 'POST';
            if (isEditing) {
                const id = document.getElementById('productId').value;
                url = `/api/products/${id}`; 
                method = 'PUT';
            }

            const res = await fetch(url, {
                method: method,
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify(formData)
            });
            const result = await res.json();
            if (!result.success) throw new Error(result.message);

            // THÀNH CÔNG: Thông báo & Reset form về trạng thái "Thêm mới"
            showAlert('success', result.message);
            resetForm(); // Hàm này sẽ set nút thành "Lưu sản phẩm"
            loadProducts();
            
            // [QUAN TRỌNG] Mở lại nút (text đã được resetForm xử lý đúng rồi)
            btnSubmit.disabled = false;

        } catch (err) {
            // THẤT BẠI: Thông báo & Khôi phục nút về trạng thái TRƯỚC KHI BẤM
            showAlert('danger', err.message || 'Có lỗi xảy ra.');
            
            btnSubmit.disabled = false; 
            btnSubmit.innerHTML = textBeforeSubmit; // Trả lại chữ "Cập nhật" hoặc "Lưu"
            btnSubmit.className = classBeforeSubmit;
        } 
    }

    // 4. Các hàm Global
    window.editProduct = async function(id) {
        // Tìm trong mảng allProducts (dùng Product_ID)
        const product = allProducts.find(p => p.Product_ID === id);
        if (!product) return;

        document.getElementById('productId').value = product.Product_ID;
        
        // [SỬA LỖI UNDEFINED Ở ĐÂY]
        // Ưu tiên lấy cột Product_Name hoặc Name (từ SQL), phòng hờ lấy name thường
        document.getElementById('productName').value = product.Product_Name || product.Name || product.product_name || product.name || '';
        
        document.getElementById('productDescription').value = product.Description || '';
        document.getElementById('basePrice').value = product.Base_price || 0;
        
        // Map status từ Tiếng Việt (DB) sang value của Select Box (Tiếng Anh)
        let selectVal = 'available';
        const statusLower = product.Status;
        
        if(statusLower === 'hết hàng') {
            selectVal = 'out_of_stock';
        } else if(statusLower === 'ngừng kinh doanh') {
            selectVal = 'discontinued';
        }
        // Mặc định là 'available' nếu trạng thái là 'Đang bán' hoặc 'Có sẵn'
        
        document.getElementById('productStatus').value = selectVal;

        // Reset Branch (Giả lập ALL vì logic lấy chi nhánh riêng cho từng sp khá phức tạp cho BTL)
        document.getElementById('checkAllBranches').checked = true;
        const checkboxes = document.querySelectorAll('.branch-option');
        checkboxes.forEach(cb => { 
            cb.checked = true; 
            cb.disabled = true; 
        });

        isEditing = true;
        document.getElementById('formTitle').innerHTML = `<i class="bi bi-pencil-square"></i> Cập nhật Sản phẩm #${id}`;
        const btn = document.getElementById('btnSubmit');
        btn.innerHTML = `<i class="bi bi-save"></i> Cập nhật`;
        btn.className = 'btn btn-warning text-dark fw-bold';
        document.getElementById('btnCancel').style.display = 'inline-block';
        
        // Cuộn lên đầu trang để user thấy form
        window.scrollTo({ top: 0, behavior: 'smooth' });
    };

    window.deleteProduct = async function(id, name) {
        if (!confirm(`Xóa sản phẩm "${name}"?`)) return;
        try {
            const res = await fetch(`/api/products/${id}`, { method: 'DELETE' });
            const result = await res.json();
            if (!result.success) throw new Error(result.message);
            showAlert('success', 'Đã xóa thành công!'); loadProducts();
        } catch (err) { showAlert('danger', err.message); }
    };

    window.resetForm = function() {
        // 1. Xóa dữ liệu trong các ô input
        document.getElementById('productForm').reset();
        document.getElementById('productId').value = '';
        
        // 2. Đặt lại biến trạng thái
        isEditing = false;

        // 3. Đổi lại Tiêu đề Form về "Thêm mới"
        document.getElementById('formTitle').innerHTML = `<i class="bi bi-plus-circle"></i> Thêm Sản phẩm Mới`;

        // 4. [QUAN TRỌNG] Đổi lại nút Submit về "Lưu sản phẩm" (Màu đỏ)
        const btn = document.getElementById('btnSubmit');
        btn.innerHTML = `<i class="bi bi-check-lg"></i> Lưu sản phẩm`;
        btn.className = 'btn btn-primary-custom'; // Trả lại class màu đỏ gốc

        // 5. Ẩn nút "Hủy bỏ" đi
        document.getElementById('btnCancel').style.display = 'none';
        
        // 6. Reset checkbox Chi nhánh về mặc định (Chọn tất cả)
        const checkAll = document.getElementById('checkAllBranches');
        if (checkAll) {
            checkAll.checked = true;
            document.querySelectorAll('.branch-option').forEach(cb => { 
                cb.checked = true; 
                cb.disabled = true; 
            });
        }
    };
})();