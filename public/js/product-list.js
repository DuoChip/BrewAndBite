// =============================================
// File: product-list.js
// Mô tả: JavaScript cho trang danh sách sản phẩm (3.2)
// =============================================

let allProducts = [];
let filteredProducts = [];
let currentSort = 'price_asc';

// Khởi tạo khi trang được tải
document.addEventListener('DOMContentLoaded', function() {
    loadBranches();
    loadProducts();
    setupEventListeners();
});

// Thiết lập event listeners
function setupEventListeners() {
    // Tìm kiếm khi nhấn Enter
    document.getElementById('searchName').addEventListener('keypress', function(e) {
        if (e.key === 'Enter') {
            searchProducts();
        }
    });
    
    // Tự động tìm kiếm khi thay đổi filter
    ['filterStatus', 'minPrice', 'maxPrice', 'filterBranch'].forEach(id => {
        document.getElementById(id).addEventListener('change', searchProducts);
    });
}

// Tải danh sách chi nhánh
async function loadBranches() {
    try {
        const branches = await callAPI('/api/branches');
        const select = document.getElementById('filterBranch');
        branches.forEach(branch => {
            const option = document.createElement('option');
            option.value = branch.branch_id;
            option.textContent = branch.name;
            select.appendChild(option);
        });
    } catch (error) {
        console.error('Lỗi khi tải danh sách chi nhánh:', error);
    }
}

// Tải danh sách sản phẩm
async function loadProducts() {
    try {
        const products = await callAPI('/api/products');
        allProducts = products;
        filteredProducts = [...products];
        displayProducts(filteredProducts);
        updateResultCount();
    } catch (error) {
        const errorMsg = handleApiError(error);
        showAlert('Lỗi khi tải danh sách sản phẩm: ' + errorMsg, 'danger');
        document.getElementById('productsTableBody').innerHTML = 
            '<tr><td colspan="8" class="text-center text-danger">Không thể tải dữ liệu</td></tr>';
    }
}

// Tìm kiếm sản phẩm
async function searchProducts() {
    const searchName = document.getElementById('searchName').value.trim();
    const status = document.getElementById('filterStatus').value;
    const minPrice = document.getElementById('minPrice').value;
    const maxPrice = document.getElementById('maxPrice').value;
    const branchId = document.getElementById('filterBranch').value;

    // Xây dựng query string
    const params = new URLSearchParams();
    if (searchName) params.append('product_name', searchName);
    if (status) params.append('status', status);
    if (minPrice) params.append('min_price', minPrice);
    if (maxPrice) params.append('max_price', maxPrice);
    if (branchId) params.append('branch_id', branchId);

    try {
        const products = await callAPI(`/api/products?${params.toString()}`);
        filteredProducts = products;
        applySorting();
        updateResultCount();
    } catch (error) {
        const errorMsg = handleApiError(error);
        showAlert('Lỗi khi tìm kiếm: ' + errorMsg, 'danger');
    }
}

// Áp dụng sắp xếp
function applySorting() {
    currentSort = document.getElementById('sortBy').value;
    
    filteredProducts.sort((a, b) => {
        switch (currentSort) {
            case 'price_asc':
                return (a.base_price || 0) - (b.base_price || 0);
            case 'price_desc':
                return (b.base_price || 0) - (a.base_price || 0);
            case 'name_asc':
                return (a.product_name || a.name || '').localeCompare(b.product_name || b.name || '');
            case 'name_desc':
                return (b.product_name || b.name || '').localeCompare(a.product_name || a.name || '');
            default:
                return 0;
        }
    });
    
    displayProducts(filteredProducts);
}

// Hiển thị danh sách sản phẩm
function displayProducts(products) {
    const tbody = document.getElementById('productsTableBody');
    
    if (!products || products.length === 0) {
        tbody.innerHTML = '<tr><td colspan="8" class="text-center">Không tìm thấy sản phẩm nào</td></tr>';
        return;
    }

    tbody.innerHTML = products.map(product => {
        const statusClass = getStatusClass(product.status);
        const statusText = getStatusText(product.status);
        const stockStatus = getStockStatus(product.stock_quantity);
        
        return `
            <tr>
                <td>${product.product_id}</td>
                <td><strong>${product.product_name || product.name}</strong></td>
                <td>${product.description || '-'}</td>
                <td>${formatCurrency(product.base_price)}</td>
                <td>${product.branch_name || '-'}</td>
                <td>
                    <span class="badge ${stockStatus.class}">${stockStatus.text}</span>
                    ${product.stock_quantity !== undefined ? `(${product.stock_quantity})` : ''}
                </td>
                <td><span class="badge ${statusClass}">${statusText}</span></td>
                <td>
                    <button class="btn btn-sm btn-primary me-1" onclick="editProduct(${product.product_id})">
                        <i class="bi bi-pencil"></i>
                    </button>
                    <button class="btn btn-sm btn-danger" onclick="deleteProduct(${product.product_id}, '${product.product_name || product.name}')">
                        <i class="bi bi-trash"></i>
                    </button>
                </td>
            </tr>
        `;
    }).join('');
}

// Cập nhật số lượng kết quả
function updateResultCount() {
    const count = filteredProducts.length;
    document.getElementById('resultCount').textContent = 
        `Tìm thấy ${count} sản phẩm`;
}

// Đặt lại bộ lọc
function resetFilters() {
    document.getElementById('searchName').value = '';
    document.getElementById('filterStatus').value = '';
    document.getElementById('minPrice').value = '';
    document.getElementById('maxPrice').value = '';
    document.getElementById('filterBranch').value = '';
    document.getElementById('sortBy').value = 'price_asc';
    loadProducts();
}

// Chỉnh sửa sản phẩm (chuyển đến trang quản lý)
function editProduct(productId) {
    window.location.href = `/products/manage?edit=${productId}`;
}

// Xóa sản phẩm
async function deleteProduct(productId, productName) {
    if (!confirm(`Bạn có chắc chắn muốn xóa sản phẩm "${productName}"?`)) {
        return;
    }

    try {
        await callAPI(`/api/products/${productId}`, 'DELETE');
        showAlert('Xóa sản phẩm thành công!', 'success');
        searchProducts(); // Tải lại danh sách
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

// Lấy trạng thái tồn kho
function getStockStatus(quantity) {
    if (quantity === undefined || quantity === null) {
        return { class: 'bg-secondary', text: 'N/A' };
    }
    if (quantity > 50) {
        return { class: 'bg-success', text: 'Còn nhiều' };
    }
    if (quantity > 10) {
        return { class: 'bg-info', text: 'Còn hàng' };
    }
    if (quantity > 0) {
        return { class: 'bg-warning', text: 'Sắp hết' };
    }
    return { class: 'bg-danger', text: 'Hết hàng' };
}

