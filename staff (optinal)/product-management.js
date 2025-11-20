// =============================================
// File: product-management.js
// Mô tả: JavaScript cho trang quản lý sản phẩm (3.1)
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
    
    if (!validateForm('productForm')) {
        return;
    }

    const formData = {
        name: document.getElementById('productName').value.trim(),
        description: document.getElementById('productDescription').value.trim(),
        base_price: parseFloat(document.getElementById('basePrice').value),
        status: document.getElementById('productStatus').value
    };

    // Validate dữ liệu
    if (!formData.name) {
        showAlert('Tên sản phẩm không được để trống', 'danger');
        return;
    }

    if (formData.base_price <= 0) {
        showAlert('Giá sản phẩm phải lớn hơn 0', 'danger');
        return;
    }

    try {
        let result;
        if (isEditMode) {
            // Cập nhật sản phẩm
            result = await callAPI(`/api/products/${currentProductId}`, 'PUT', formData);
            showAlert('Cập nhật sản phẩm thành công!', 'success');
        } else {
            // Thêm sản phẩm mới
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
        tbody.innerHTML = '<tr><td colspan="6" class="text-center">Không có sản phẩm nào</td></tr>';
        return;
    }

    tbody.innerHTML = products.map(product => {
        const statusClass = getStatusClass(product.status);
        const statusText = getStatusText(product.status);
        
        return `
            <tr>
                <td>${product.product_id}</td>
                <td><strong>${product.product_name || product.name}</strong></td>
                <td>${product.description || '-'}</td>
                <td>${formatCurrency(product.base_price)}</td>
                <td><span class="badge ${statusClass}">${statusText}</span></td>
                <td>
                    <button class="btn btn-sm btn-primary me-1" onclick="editProduct(${product.product_id})">
                        <i class="bi bi-pencil"></i> Sửa
                    </button>
                    <button class="btn btn-sm btn-danger" onclick="deleteProduct(${product.product_id}, '${product.product_name || product.name}')">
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
        
        // Điền form (xử lý cả product_name và name)
        document.getElementById('productId').value = product.product_id;
        document.getElementById('productName').value = product.name || product.product_name || '';
        document.getElementById('productDescription').value = product.description || '';
        document.getElementById('basePrice').value = product.base_price;
        document.getElementById('productStatus').value = product.status;
        
        // Chuyển sang chế độ chỉnh sửa
        isEditMode = true;
        currentProductId = product.product_id;
        
        document.getElementById('formTitle').innerHTML = '<i class="bi bi-pencil"></i> Chỉnh sửa Sản phẩm';
        document.getElementById('btnSubmit').innerHTML = '<i class="bi bi-check-circle"></i> Cập nhật';
        document.getElementById('btnCancel').style.display = 'block';
        
        // Scroll to form
        document.getElementById('productForm').scrollIntoView({ behavior: 'smooth', block: 'start' });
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

// Xóa sản phẩm
async function deleteProduct(productId, productName) {
    if (!confirm(`Bạn có chắc chắn muốn xóa sản phẩm "${productName}"?\n\nLưu ý: Không thể xóa sản phẩm đã có trong đơn hàng.`)) {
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
        'available': 'status-available',
        'out_of_stock': 'status-out_of_stock',
        'discontinued': 'status-discontinued'
    };
    return statusMap[status] || 'bg-secondary';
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

