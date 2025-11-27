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
                        <input class="form-check-input branch-option" type="checkbox" value="${b.branch_id}" id="branch_${b.branch_id}" disabled checked>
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
        if (!products.length) { tbody.innerHTML = `<tr><td colspan="6" class="text-center text-muted py-4">Chưa có sản phẩm nào.</td></tr>`; return; }

        tbody.innerHTML = products.map(p => {
            let badgeClass = 'badge-discontinued', statusText = p.status;
            if(p.status === 'available') { badgeClass = 'badge-available'; statusText = 'Có sẵn'; }
            else if(p.status === 'out_of_stock') { badgeClass = 'badge-out_of_stock'; statusText = 'Hết hàng'; }
            else if(p.status === 'discontinued') { badgeClass = 'badge-discontinued'; statusText = 'Ngừng bán'; }
            
            const safeName = (p.name || p.product_name || '').replace(/'/g, "\\'");
            return `
                <tr>
                    <td><strong>#${p.product_id}</strong></td>
                    <td><span class="fw-bold" style="color: #8B4513;">${p.name || p.product_name}</span></td>
                    <td class="text-muted small">${(p.description || '').substring(0, 50)}...</td>
                    <td class="fw-bold">${formatCurrency(p.base_price)} ₫</td>
                    <td><span class="badge-status ${badgeClass}">${statusText}</span></td>
                    <td>
                        <button class="btn btn-sm btn-edit-custom me-2" onclick="editProduct(${p.product_id})"><i class="bi bi-pencil-square"></i> Sửa</button>
                        <button class="btn btn-sm btn-delete-custom" onclick="deleteProduct(${p.product_id}, '${safeName}')"><i class="bi bi-trash"></i> Xóa</button>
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

        // Lấy danh sách chi nhánh
        let selectedBranches = [];
        const isAll = document.getElementById('checkAllBranches').checked;
        if (!isAll) {
            document.querySelectorAll('.branch-option:checked').forEach(cb => selectedBranches.push(parseInt(cb.value)));
            if (selectedBranches.length === 0) { showAlert('danger', 'Vui lòng chọn ít nhất 1 chi nhánh!'); return; }
        }

        const formData = {
            name: document.getElementById('productName').value.trim(),
            description: document.getElementById('productDescription').value.trim(),
            base_price: document.getElementById('basePrice').value,
            status: document.getElementById('productStatus').value,
            user_id: currentUser.id,
            branch_ids: selectedBranches // Mảng ID hoặc rỗng (nếu All)
        };

        const btnSubmit = document.getElementById('btnSubmit');
        const originalText = btnSubmit.innerHTML;
        btnSubmit.disabled = true; btnSubmit.innerHTML = 'Đang lưu...';

        try {
            let url = '/api/products', method = 'POST';
            if (isEditing) {
                const id = document.getElementById('productId').value;
                url = `/api/products/${id}`; method = 'PUT';
            }

            const res = await fetch(url, {
                method: method,
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify(formData)
            });
            const result = await res.json();
            if (!result.success) throw new Error(result.message);

            showAlert('success', result.message);
            resetForm(); loadProducts();
        } catch (err) {
            showAlert('danger', err.message || 'Có lỗi xảy ra.');
        } finally {
            btnSubmit.disabled = false; btnSubmit.innerHTML = originalText;
        }
    }

    // 4. Các hàm Global
    window.editProduct = async function(id) {
        const product = allProducts.find(p => p.product_id === id);
        if (!product) return;

        document.getElementById('productId').value = product.product_id;
        document.getElementById('productName').value = product.name || product.product_name;
        document.getElementById('productDescription').value = product.description;
        document.getElementById('basePrice').value = product.base_price;
        document.getElementById('productStatus').value = product.status;

        // Xử lý Checkbox khi Sửa
        // Gọi API lấy danh sách chi nhánh của sản phẩm này (Tạm thời giả lập All nếu chưa có API)
        // Trong thực tế bạn cần: const branches = await fetch(`/api/products/${id}/branches`).json();
        // Ở đây mình reset về "Tất cả" để đơn giản hóa cho BTL
        document.getElementById('checkAllBranches').checked = true;
        document.querySelectorAll('.branch-option').forEach(cb => { cb.checked = true; cb.disabled = true; });

        isEditing = true;
        document.getElementById('formTitle').innerHTML = `<i class="bi bi-pencil-square"></i> Cập nhật Sản phẩm #${id}`;
        const btn = document.getElementById('btnSubmit');
        btn.innerHTML = `<i class="bi bi-save"></i> Cập nhật`;
        btn.className = 'btn btn-warning text-dark fw-bold';
        document.getElementById('btnCancel').style.display = 'inline-block';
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
        document.getElementById('productForm').reset();
        isEditing = false;
        document.getElementById('productId').value = '';
        document.getElementById('formTitle').innerHTML = `<i class="bi bi-plus-circle"></i> Thêm Sản phẩm Mới`;
        const btn = document.getElementById('btnSubmit');
        btn.innerHTML = `<i class="bi bi-check-lg"></i> Lưu sản phẩm`;
        btn.className = 'btn btn-primary-custom';
        document.getElementById('btnCancel').style.display = 'none';
        
        // Reset checkbox về "Tất cả"
        document.getElementById('checkAllBranches').checked = true;
        document.querySelectorAll('.branch-option').forEach(cb => { cb.checked = true; cb.disabled = true; });
    };
})();