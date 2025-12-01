// START OF FILE public/js/reports.js

let revenueChartInstance = null;
let categoryChartInstance = null;

document.addEventListener('DOMContentLoaded', () => {
    initDates();
    loadBranches();
    loadReportData();
});

function initDates() {
    const today = new Date();
    const firstDay = new Date(today.getFullYear(), today.getMonth(), 1); // Đầu tháng
    
    document.getElementById('startDate').valueAsDate = firstDay;
    document.getElementById('endDate').valueAsDate = today;
}

function formatCurrency(val) {
    return new Intl.NumberFormat('vi-VN', { style: 'currency', currency: 'VND' }).format(val);
}

async function loadBranches() {
    try {
        const res = await fetch('/api/branches');
        const data = await res.json();
        if (data.success) {
            const select = document.getElementById('branchSelect');
            data.data.forEach(b => {
                const opt = document.createElement('option');
                opt.value = b.branch_id;
                opt.textContent = b.name;
                select.appendChild(opt);
            });
        }
    } catch (err) { console.error('Lỗi tải chi nhánh', err); }
}

async function loadReportData() {
    const startDate = document.getElementById('startDate').value;
    const endDate = document.getElementById('endDate').value;
    const branchId = document.getElementById('branchSelect').value;

    const query = new URLSearchParams({
        start: startDate,
        end: endDate,
        branch_id: branchId
    }).toString();

    // Hiển thị trạng thái loading (nếu cần)
    document.getElementById('totalRevenue').textContent = '...';

    try {
        const res = await fetch(`/api/reports/summary?${query}`);
        const data = await res.json();

        if (data.success) {
            updateSummaryCards(data.summary);
            renderRevenueChart(data.chartData);
            renderCategoryChart(data.categoryData);
            renderTopProducts(data.topProducts);
        } else {
            alert('Lỗi tải dữ liệu: ' + data.message);
        }
    } catch (err) {
        console.error(err);
        alert('Không thể kết nối đến server báo cáo.');
    }
}

function updateSummaryCards(summary) {
    document.getElementById('totalRevenue').textContent = formatCurrency(summary.revenue || 0);
    document.getElementById('totalOrders').textContent = (summary.orders || 0).toLocaleString('vi-VN');
    document.getElementById('totalProductsSold').textContent = (summary.products || 0).toLocaleString('vi-VN');
}

function renderRevenueChart(chartData) {
    const ctx = document.getElementById('revenueChart').getContext('2d');
    
    if (revenueChartInstance) revenueChartInstance.destroy();

    revenueChartInstance = new Chart(ctx, {
        type: 'line',
        data: {
            labels: chartData.map(d => new Date(d.date).toLocaleDateString('vi-VN')),
            datasets: [{
                label: 'Doanh thu (VNĐ)',
                data: chartData.map(d => d.revenue),
                borderColor: '#8B4513',
                backgroundColor: 'rgba(139, 69, 19, 0.1)',
                borderWidth: 2,
                fill: true,
                tension: 0.3
            }]
        },
        options: {
            responsive: true,
            plugins: {
                legend: { display: false }
            },
            scales: {
                y: { beginAtZero: true }
            }
        }
    });
}

function renderCategoryChart(catData) {
    const ctx = document.getElementById('categoryChart').getContext('2d');
    
    if (categoryChartInstance) categoryChartInstance.destroy();

    categoryChartInstance = new Chart(ctx, {
        type: 'doughnut',
        data: {
            labels: catData.map(d => d.category),
            datasets: [{
                data: catData.map(d => d.revenue),
                backgroundColor: [
                    '#8B4513', '#D2691E', '#CD853F', '#DEB887', '#F4A460', '#A0522D'
                ]
            }]
        },
        options: {
            responsive: true,
            plugins: {
                legend: { position: 'bottom' }
            }
        }
    });
}

function renderTopProducts(products) {
    const tbody = document.getElementById('topProductsTable');
    if (!products.length) {
        tbody.innerHTML = '<tr><td colspan="4" class="text-center text-muted">Không có dữ liệu</td></tr>';
        return;
    }

    tbody.innerHTML = products.map((p, index) => `
        <tr>
            <td><span class="badge bg-secondary rounded-circle">${index + 1}</span></td>
            <td class="fw-bold">${p.name}</td>
            <td>${p.quantity}</td>
            <td class="text-success">${formatCurrency(p.revenue)}</td>
        </tr>
    `).join('');
}