// =============================================
// File: sales-report.js
// Mô tả: JavaScript cho trang báo cáo doanh thu (3.3)
// =============================================

// Khởi tạo khi trang được tải
document.addEventListener('DOMContentLoaded', function() {
    loadBranches();
    setDefaultDates();
    loadSalesReport();
});

// Thiết lập ngày mặc định (30 ngày gần nhất)
function setDefaultDates() {
    const endDate = new Date();
    const startDate = new Date();
    startDate.setDate(startDate.getDate() - 30);
    
    document.getElementById('endDate').value = endDate.toISOString().split('T')[0];
    document.getElementById('startDate').value = startDate.toISOString().split('T')[0];
}

// Tải danh sách chi nhánh
async function loadBranches() {
    try {
        const branches = await callAPI('/api/branches');
        const select = document.getElementById('reportBranch');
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

// Tải báo cáo doanh thu
async function loadSalesReport() {
    const branchId = document.getElementById('reportBranch').value;
    const startDate = document.getElementById('startDate').value;
    const endDate = document.getElementById('endDate').value;
    const minTotalSales = document.getElementById('minTotalSales').value;

    // Xây dựng query string
    const params = new URLSearchParams();
    if (branchId) params.append('branch_id', branchId);
    if (startDate) params.append('start_date', startDate);
    if (endDate) params.append('end_date', endDate);
    if (minTotalSales) params.append('min_total_sales', minTotalSales);

    try {
        const sales = await callAPI(`/api/reports/sales?${params.toString()}`);
        displaySalesReport(sales);
        updateSummary(sales);
    } catch (error) {
        const errorMsg = handleApiError(error);
        showAlert('Lỗi khi tải báo cáo: ' + errorMsg, 'danger');
        document.getElementById('salesTableBody').innerHTML = 
            '<tr><td colspan="8" class="text-center text-danger">Không thể tải dữ liệu</td></tr>';
    }
}

// Hiển thị báo cáo doanh thu
function displaySalesReport(sales) {
    const tbody = document.getElementById('salesTableBody');
    
    if (!sales || sales.length === 0) {
        tbody.innerHTML = '<tr><td colspan="8" class="text-center">Không có dữ liệu</td></tr>';
        return;
    }

    tbody.innerHTML = sales.map(item => {
        return `
            <tr>
                <td><strong>${item.branch_name}</strong></td>
                <td>${item.product_name}</td>
                <td class="text-center">${item.total_orders}</td>
                <td class="text-center">${item.total_quantity_sold}</td>
                <td class="text-end"><strong>${formatCurrency(item.total_revenue)}</strong></td>
                <td class="text-end">${formatCurrency(item.avg_unit_price)}</td>
                <td class="text-end">${formatCurrency(item.min_unit_price)}</td>
                <td class="text-end">${formatCurrency(item.max_unit_price)}</td>
            </tr>
        `;
    }).join('');
}

// Cập nhật thống kê tổng quan
function updateSummary(sales) {
    if (!sales || sales.length === 0) {
        document.getElementById('totalRevenue').textContent = '0 VNĐ';
        document.getElementById('totalOrders').textContent = '0';
        document.getElementById('totalProducts').textContent = '0';
        document.getElementById('totalQuantity').textContent = '0';
        return;
    }

    const totalRevenue = sales.reduce((sum, item) => sum + (item.total_revenue || 0), 0);
    const totalOrders = sales.reduce((sum, item) => sum + (item.total_orders || 0), 0);
    const totalProducts = new Set(sales.map(item => item.product_id)).size;
    const totalQuantity = sales.reduce((sum, item) => sum + (item.total_quantity_sold || 0), 0);

    document.getElementById('totalRevenue').textContent = formatCurrency(totalRevenue);
    document.getElementById('totalOrders').textContent = totalOrders.toLocaleString('vi-VN');
    document.getElementById('totalProducts').textContent = totalProducts.toLocaleString('vi-VN');
    document.getElementById('totalQuantity').textContent = totalQuantity.toLocaleString('vi-VN');
}

// Đặt lại bộ lọc
function resetReportFilters() {
    document.getElementById('reportBranch').value = '';
    setDefaultDates();
    document.getElementById('minTotalSales').value = '';
    loadSalesReport();
}

// Tính điểm tích lũy khách hàng (gọi hàm)
async function calculateLoyaltyPoints() {
    const customerId = document.getElementById('customerId').value;
    const startDate = document.getElementById('loyaltyStartDate').value;
    const endDate = document.getElementById('loyaltyEndDate').value;

    if (!customerId) {
        showAlert('Vui lòng nhập ID khách hàng', 'warning');
        return;
    }

    // Xây dựng query string
    const params = new URLSearchParams();
    params.append('customer_id', customerId);
    if (startDate) params.append('start_date', startDate);
    if (endDate) params.append('end_date', endDate);

    try {
        const result = await callAPI(`/api/customers/${customerId}/loyalty-points?${params.toString()}`);
        
        const resultDiv = document.getElementById('loyaltyResult');
        resultDiv.innerHTML = `
            <div class="alert alert-success">
                <h6><i class="bi bi-star-fill"></i> Kết quả tính điểm tích lũy:</h6>
                <p class="mb-1"><strong>ID Khách hàng:</strong> ${result.customer_id}</p>
                <p class="mb-1"><strong>Tổng điểm tích lũy:</strong> <span class="badge bg-success fs-6">${result.total_points} điểm</span></p>
                ${startDate ? `<p class="mb-0"><strong>Khoảng thời gian:</strong> ${startDate} đến ${endDate || 'hiện tại'}</p>` : ''}
            </div>
        `;
    } catch (error) {
        const errorMsg = handleApiError(error);
        showAlert('Lỗi khi tính điểm tích lũy: ' + errorMsg, 'danger');
        document.getElementById('loyaltyResult').innerHTML = '';
    }
}

