// =============================================
// File: product-management.js
// Mô tả: JavaScript cho trang quản lý sản phẩm (Yêu cầu 3.1)
// Gọi các stored procedures: sp_Product_Insert, sp_Product_Update, sp_Product_Delete
// =============================================

let isEditMode = false;
let currentProductId = null;

// Khởi tạo khi trang được tải
document.addEventListener('DOMContentLoaded', function() {
    loadProducts();
    setupFormHandlers();
});

// Thiết lập xử lý form
function setupFormHandlers() {
    const form = document.getElementById('productForm');
    const btnCancel = document.getElementById('btnCancel');
    
    form.addEventListener('submit', handleFormSubmit);
    btnCancel.addEventListener('click', cancelEdit);
}

// Xử lý submit form
async function handleFormSubmit(e) {
    e.preventDefault();
    
    // Validate dữ liệu client-side
    const name = document.getElementById('productName').value.trim();
    const basePrice = parseFloat(document.getElementById('basePrice').value);
    
    if (!name) {
        showAlert('Tên sản phẩm không được để trống', 'danger');
        document.getElementById('productName').focus();
        return;
    }
    
    if (name.length > 150) {
        showAlert('Tên sản phẩm không được vượt quá 150 ký tự', 'danger');
        document.getElementById('productName').focus();
        return;
    }
    
    if (!basePrice || basePrice < 0) {
        showAlert('Giá sản phẩm phải lớn hơn hoặc bằng 0', 'danger');
        document.getElementById('basePrice').focus();
        return;
    }
    
    if (basePrice > 10000000) {
        showAlert('Giá sản phẩm không được vượt quá 10,000,000 VNĐ', 'danger');
        document.getElementById('basePrice').focus();
        return;
    }

    const formData = {
        name: name,
        description: document.getElementById('productDescription').value.trim() || null,
        base_price: basePrice,
        status: document.getElementById('productStatus').value
    };

    try {
        let result;
        if (isEditMode) {
            // Cập nhật sản phẩm - Gọi sp_Product_Update
            result = await callAPI(`/api/products/${currentProductId}`, 'PUT', formData);
            showAlert('Cập nhật sản phẩm thành công!', 'success');
        } else {
            // Thêm sản phẩm mới - Gọi sp_Product_Insert
            result = await callAPI('/api/products', 'POST', formData);
            showAlert('Thêm sản phẩm thành công!', 'success');
        }
        
        resetForm('productForm');
        cancelEdit();
        loadProducts();
    } catch (error) {
        const errorMsg = handleApiError(error);
        showAlert('Lỗi: ' + errorMsg, 'danger');
    }
}

// Tải danh sách sản phẩm
async function loadProducts() {
    try {
        const products = await callAPI('/api/products');
        displayProducts(products);
    } catch (error) {
        const errorMsg = handleApiError(error);
        showAlert('Lỗi khi tải danh sách sản phẩm: ' + errorMsg, 'danger');
        document.getElementById('productsTableBody').innerHTML = 
            '<tr><td colspan="6" class="text-center text-danger">Không thể tải dữ liệu</td></tr>';
    }
}

// Hiển thị danh sách sản phẩm
function displayProducts(products) {
    const tbody = document.getElementById('productsTableBody');
    
    if (!products || products.length === 0) {
        tbody.innerHTML = `
            <tr>
                <td colspan="6" class="empty-state">
                    <i class="bi bi-inbox"></i>
                    <p>Không có sản phẩm nào</p>
                </td>
            </tr>
        `;
        return;
    }

    tbody.innerHTML = products.map(product => {
        const statusClass = getStatusClass(product.status);
        const statusText = getStatusText(product.status);
        const productName = (product.product_name || product.name || 'N/A').replace(/'/g, "&#39;");
        
        return `
            <tr>
                <td><strong>#${product.product_id}</strong></td>
                <td><strong>${product.product_name || product.name || 'N/A'}</strong></td>
                <td>${(product.description || '-').substring(0, 50)}${product.description && product.description.length > 50 ? '...' : ''}</td>
                <td><strong>${formatCurrency(product.base_price || 0)}</strong></td>
                <td><span class="badge-status ${statusClass}">${statusText}</span></td>
                <td>
                    <button class="btn btn-edit-custom me-2" onclick="editProduct(${product.product_id})" title="Sửa">
                        <i class="bi bi-pencil"></i> Sửa
                    </button>
                    <button class="btn btn-danger-custom" onclick="deleteProduct(${product.product_id}, '${productName}')" title="Xóa">
                        <i class="bi bi-trash"></i> Xóa
                    </button>
                </td>
            </tr>
        `;
    }).join('');
}

// Chỉnh sửa sản phẩm
async function editProduct(productId) {
    try {
        const product = await callAPI(`/api/products/${productId}`);
        
        // Điền form
        document.getElementById('productId').value = product.product_id;
        document.getElementById('productName').value = product.name || product.product_name || '';
        document.getElementById('productDescription').value = product.description || '';
        document.getElementById('basePrice').value = product.base_price || 0;
        document.getElementById('productStatus').value = product.status || 'available';
        
        // Chuyển sang chế độ chỉnh sửa
        isEditMode = true;
        currentProductId = product.product_id;
        
        document.getElementById('formTitle').innerHTML = '<i class="bi bi-pencil"></i> Chỉnh sửa Sản phẩm';
        document.getElementById('btnSubmit').innerHTML = '<i class="bi bi-check-circle"></i> Cập nhật';
        document.getElementById('btnCancel').style.display = 'block';
        
        // Scroll to form
        document.querySelector('.form-card').scrollIntoView({ behavior: 'smooth', block: 'start' });
    } catch (error) {
        const errorMsg = handleApiError(error);
        showAlert('Lỗi khi tải thông tin sản phẩm: ' + errorMsg, 'danger');
    }
}

// Hủy chỉnh sửa
function cancelEdit() {
    isEditMode = false;
    currentProductId = null;
    resetForm('productForm');
    document.getElementById('formTitle').innerHTML = '<i class="bi bi-plus-circle"></i> Thêm Sản phẩm Mới';
    document.getElementById('btnSubmit').innerHTML = '<i class="bi bi-check-circle"></i> Lưu';
    document.getElementById('btnCancel').style.display = 'none';
}

// Xóa sản phẩm - Gọi sp_Product_Delete
async function deleteProduct(productId, productName) {
    if (!confirm(`Bạn có chắc chắn muốn xóa sản phẩm "${productName}"?\n\nLưu ý: Không thể xóa sản phẩm đã có trong đơn hàng, ưu đãi hoặc review.`)) {
        return;
    }

    try {
        await callAPI(`/api/products/${productId}`, 'DELETE');
        showAlert('Xóa sản phẩm thành công!', 'success');
        loadProducts();
    } catch (error) {
        const errorMsg = handleApiError(error);
        showAlert('Lỗi khi xóa sản phẩm: ' + errorMsg, 'danger');
    }
}

// Lấy class CSS cho trạng thái
function getStatusClass(status) {
    const statusMap = {
        'available': 'badge-available',
        'out_of_stock': 'badge-out_of_stock',
        'discontinued': 'badge-discontinued'
    };
    return statusMap[status] || 'badge-discontinued';
}

// Lấy text hiển thị cho trạng thái
function getStatusText(status) {
    const statusMap = {
        'available': 'Có sẵn',
        'out_of_stock': 'Hết hàng',
        'discontinued': 'Ngừng kinh doanh'
    };
    return statusMap[status] || status;
}

// formatCurrency đã được định nghĩa trong app.js

