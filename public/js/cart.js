let cartItems = [];
let currentUser = null;
let currentCartId = null;
let currentVoucher = null;
let branchModalInstance = null; // Biến giữ instance của Modal

// Biến lưu sản phẩm đang chờ thêm (sau khi chọn chi nhánh sẽ thêm ngay)
window.pendingAddToCartProductId = null;

// --- CẤU HÌNH ICON ---
const categoryKeywords = {
    coffee: ['cafe', 'cà phê', 'coffee', 'americano', 'cappuccino', 'espresso', 'mocha', 'macchiato', 'bạc xỉu', 'phin', 'nâu', 'đen', 'cold brew', 'robusta', 'arabica'],
    tea: ['tea', 'oolong', 'sen', 'lài', 'cam', 'sả', 'hoa cúc', 'đào', 'vải', 'nhãn', 'chanh', 'tắc', 'matcha'],
    juice: ['đá xay', 'smoothie', 'sinh tố', 'nước ép', 'juice', 'crush', 'ice blended', 'chanh tuyết', 'táo', 'dưa hấu'],
    milk: ['trà sữa', 'milk', 'yogurt', 'sữa chua', 'chocolate', 'cacao', 'kem', 'đánh ngọt', 'trân châu', 'khoai môn'],
    dessert: ['bánh', 'cake', 'muffin', 'croissant', 'tiramisu', 'cookie', 'ngọt', 'snack', 'ăn nhẹ', 'mousse', 'toast']
};

function getIcon(productName) {
    const name = (productName || '').toLowerCase();
    const iconMap = { coffee: '☕', tea: '🍵', juice: '🥤', milk: '🧋', dessert: '🍰' };
    for (const [category, keywords] of Object.entries(categoryKeywords)) {
        if (keywords.some(keyword => name.includes(keyword))) return `<span style="font-size: 2rem;">${iconMap[category]}</span>`; 
    }
    return `<span style="font-size: 2rem;">🍽️</span>`;
}

// --- UTILS ---
const getCurrentUser = () => {
    const stored = localStorage.getItem('brew_user');
    if (stored) {
        try {
            const parsed = JSON.parse(stored);
            if (currentUser && currentUser.customer_id !== parsed.customer_id) resetCart();
            currentUser = parsed;
        } catch { currentUser = null; resetCart(); }
    } else { if (currentUser !== null) resetCart(); currentUser = null; }
    return currentUser;
};

const resetCart = () => {
    cartItems = [];
    currentCartId = null;
    currentVoucher = null;
    const ids = ['cartItems', 'voucherInfo'];
    ids.forEach(id => { if(document.getElementById(id)) document.getElementById(id).innerHTML = ''; });
    if(document.getElementById('voucherCode')) document.getElementById('voucherCode').value = '';
};

// --- BRANCH LOGIC (QUAN TRỌNG) ---

// 1. Hàm mở Modal chọn chi nhánh
async function openBranchModal() {
    const modalEl = document.getElementById('branchModal');
    if (!modalEl) return; // Không có modal trong HTML thì thôi

    // Load danh sách chi nhánh từ API
    try {
        const container = document.getElementById('branchListModal');
        if (container) container.innerHTML = '<div class="text-center py-3"><div class="spinner-border text-warning"></div></div>';

        const res = await fetch('/api/branches');
        const data = await res.json();
        
        if (data.success && container) {
            container.innerHTML = data.data.map(b => `
                <button class="btn btn-outline-dark text-start p-3 rounded-3 mb-2 w-100 d-flex justify-content-between align-items-center" 
                        onclick="selectBranch(${b.branch_id}, '${b.name}')">
                    <div>
                        <div class="fw-bold">${b.name}</div>
                        <small class="text-success"><i class="bi bi-circle-fill" style="font-size: 8px;"></i> ${b.status}</small>
                    </div>
                    <i class="bi bi-chevron-right text-muted"></i>
                </button>
            `).join('');
        }
    } catch (err) { console.error('Lỗi tải chi nhánh', err); }

    // Hiển thị Modal
    if (!branchModalInstance) {
        branchModalInstance = new bootstrap.Modal(modalEl);
    }
    branchModalInstance.show();
}

// 2. Hàm xử lý khi user chọn 1 chi nhánh
window.selectBranch = function(branchId, branchName) {
    // Lưu vào LocalStorage
    localStorage.setItem('selected_branch_id', branchId);
    localStorage.setItem('selected_branch_name', branchName);
    
    // Ẩn Modal
    if (branchModalInstance) branchModalInstance.hide();

    // Cập nhật giao diện
    updateBranchDisplay();

    // Nếu đang đợi add to cart -> Thực hiện luôn
    if (window.pendingAddToCartProductId) {
        addToCart(window.pendingAddToCartProductId);
        window.pendingAddToCartProductId = null; 
    } else {
        // Nếu không làm gì thì reload trang để menu cập nhật theo chi nhánh (nếu có logic lọc)
        // location.reload();
    }
};

// 3. Cập nhật tên chi nhánh trên giao diện giỏ hàng
function updateBranchDisplay() {
    const bName = localStorage.getItem('selected_branch_name');
    const el = document.getElementById('cartBranchName');
    
    if(el) {
        if (bName) {
            el.textContent = bName;
            el.className = 'fw-bold text-success';
        } else {
            el.textContent = 'Chưa chọn chi nhánh';
            el.className = 'fw-bold text-danger';
        }
    }
}

// 4. Hàm nút "Đổi" chi nhánh
function changeBranch() {
    if(confirm('Đổi chi nhánh có thể ảnh hưởng đến giỏ hàng hiện tại. Bạn có chắc không?')) {
        localStorage.removeItem('selected_branch_id');
        localStorage.removeItem('selected_branch_name');
        
        // Chuyển hướng về trang sản phẩm
        updateBranchDisplay()
        openBranchModal(); 
        // Lưu ý: Sau khi chuyển trang, window.onload sẽ chạy và tự mở modal lên
    }
}

// --- CART LOGIC ---

async function addToCart(productId) {
    const user = getCurrentUser();
    const customerId = user?.customer_id;
    if (!customerId) return window.location.href = '/login';

    // [KIỂM TRA] Đã chọn chi nhánh chưa?
    let branchId = localStorage.getItem('selected_branch_id');
    
    if (!branchId) {
        // Chưa chọn -> Hiện Modal
        window.pendingAddToCartProductId = productId; // Nhớ món
        openBranchModal();
        return; 
    }

    // Đã có branchId -> Gọi API
    try {
        const res = await fetch('/api/cart/items', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ 
                customer_id: customerId, 
                product_id: productId, 
                quantity: 1,
                branch_id: parseInt(branchId)
            })
        });
        
        const data = await res.json();
        
        if (!data.success) {
            // Xử lý lỗi đặc biệt từ Server
            if (data.message.includes('hết hàng') || data.message.includes('ngừng kinh doanh')) {
                if(confirm(`${data.message}\n\nBạn có muốn chọn chi nhánh khác không?`)) {
                    openBranchModal(); // Mở lại modal để chọn chi nhánh khác
                }
            } else if (data.message.includes('chi nhánh khác')) {
                if(confirm('Giỏ hàng đang chứa món của chi nhánh khác.\n\nBạn có muốn XÓA GIỎ HÀNG CŨ để bắt đầu đặt món tại chi nhánh này không?')) {
                    // 1. Gọi API xóa giỏ cũ
                    await fetch(`/api/cart/clear?customer_id=${customerId}`, { method: 'DELETE' });
                    
                    // 2. Gọi lại hàm thêm món này (Đệ quy)
                    await addToCart(productId);
                }
            } else {
                throw new Error(data.message);
            }
            return;
        }
        
        await loadCart();
        showToast('Đã thêm món vào giỏ!', 'success');
    } catch (err) {
        alert(err.message || 'Không thể thêm sản phẩm');
    }
}

function showToast(message, type = 'success') {
    let container = document.getElementById('toast-container');
    if (!container) {
        container = document.createElement('div');
        container.id = 'toast-container';
        document.body.appendChild(container);
    }
    const toast = document.createElement('div');
    toast.className = `custom-toast ${type}`;
    const icon = type === 'success' ? 'bi-check-circle-fill' : 'bi-exclamation-triangle-fill';
    
    toast.innerHTML = `
        <i class="bi ${icon}"></i>
        <span>${message}</span>
    `;
    container.appendChild(toast);
    requestAnimationFrame(() => {
        toast.classList.add('show');
    });

    setTimeout(() => {
        toast.classList.remove('show');
        setTimeout(() => {
            if (container.contains(toast)) container.removeChild(toast);
        }, 400); 
    }, 1500);
}


async function loadCart() {
    const user = getCurrentUser();
    const customerId = user?.customer_id;
    const container = document.getElementById('cartItems');

    if (!customerId) {
        // Empty state logic...
        if(container) container.innerHTML = `<div class="empty-state">...Bạn chưa đăng nhập...</div>`;
        return;
    }

    try {
        const res = await fetch(`/api/cart?customer_id=${customerId}`);
        const data = await res.json();
        if (!data.success) throw new Error(data.message);
        
        cartItems = data.items || [];
        currentCartId = data.cartId;
        currentVoucher = data.voucher || null;
        renderCart(cartItems, data.summary || {}, currentVoucher);
    } catch (err) {
        if(container) container.innerHTML = `<p class="text-danger">${err.message}</p>`;
    }
}

function renderCart(items, summary, voucher = null) {
    const container = document.getElementById('cartItems');
    if(!container) return; // Tránh lỗi nếu không ở trang cart

    if (!items.length) {
        // Render Empty Cart...
        document.getElementById('cartCount').textContent = '0 món';
        document.getElementById('cartSummary').innerHTML = '';
        document.getElementById('voucherSection').style.display = 'none';
        container.innerHTML = `
            <div class="empty-state">
                <i class="bi bi-cart-x"></i>
                <h5>Giỏ hàng trống</h5>
                <a href="/products" class="primary-btn text-decoration-none mt-3 d-inline-block">Xem thực đơn</a>
            </div>`;
        return;
    }

    document.getElementById('cartCount').textContent = `${items.length} món`;
    document.getElementById('voucherSection').style.display = 'block';
    
    container.innerHTML = items.map(item => {
        const itemKey = item.item_key;
        return `
        <div class="cart-item">
            <div class="info">
                <h5>${item.name}</h5>
                <small class="text-muted">${formatCurrency(item.unit_price)} / món</small>
            </div>
            <div class="d-flex align-items-center gap-2 qty-controls">
                <button onclick="changeQuantity('${itemKey}', ${item.quantity - 1})">-</button>
                <strong>${item.quantity}</strong>
                <button onclick="changeQuantity('${itemKey}', ${item.quantity + 1})">+</button>
            </div>
            <div class="text-end">
                <div class="fw-bold">${formatCurrency(item.line_total)}</div>
                <button class="btn btn-link text-danger p-0" onclick="removeItem('${itemKey}')">Xóa</button>
            </div>
        </div>`;
    }).join('');

    // Voucher Info
    const voucherInfoEl = document.getElementById('voucherInfo');
    if (voucher) {
        voucherInfoEl.innerHTML = `<div class="voucher-applied"><div><strong><i class="bi bi-tag-fill"></i> ${voucher.voucher_code}</strong><small class="d-block">Giảm ${voucher.discount_rate}%</small></div><button class="remove-btn" onclick="removeVoucher()"><i class="bi bi-x"></i> Xóa</button></div>`;
        document.getElementById('voucherCode').disabled = true;
        document.getElementById('voucherCode').value = voucher.voucher_code;
    } else {
        voucherInfoEl.innerHTML = '';
        document.getElementById('voucherCode').disabled = false;
        document.getElementById('voucherCode').value = '';
    }

    // Summary
    const subtotal = summary.subtotal || 0;
    const discount = summary.discount || 0;
    const total = summary.total || subtotal;
    
    document.getElementById('cartSummary').innerHTML = `
        <div class="d-flex justify-content-between mb-2"><span>Tạm tính</span><strong>${formatCurrency(subtotal)}</strong></div>
        ${voucher ? `<div class="d-flex justify-content-between mb-2 text-success"><span><i class="bi bi-tag"></i> Giảm giá (${voucher.discount_rate}%)</span><strong>-${formatCurrency(discount)}</strong></div>` : ''}
        <div class="d-flex justify-content-between mt-3 pt-3 border-top"><span class="fw-bold fs-5">Tổng cộng</span><strong class="fs-5 text-primary">${formatCurrency(total)}</strong></div>
        <div class="text-end mt-3"><button class="primary-btn" onclick="checkout()">Thanh toán</button></div>
    `;
}
async function changeQuantity(itemKey, newQty) {
    if (newQty < 0) return;
    const customerId = getCurrentUser()?.customer_id;
    if (!customerId) return window.location.href = '/login';
    const body = { quantity: newQty };
    try {
        const res = await fetch(`/api/cart/items/${itemKey}`, {
            method: 'PUT',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(body)
        });
        const data = await res.json();
        if (!data.success) throw new Error(data.message);
        await loadCart();
    } catch (err) {
        alert(err.message || 'Không thể cập nhật giỏ hàng');
    }
}

async function removeItem(itemKey) {
    const customerId = getCurrentUser()?.customer_id;
    if (!customerId) return window.location.href = '/login';
    try {
        const res = await fetch(`/api/cart/items/${itemKey}`, { method: 'DELETE' });
        const data = await res.json();
        if (!data.success) throw new Error(data.message);
        await loadCart();
    } catch (err) {
        alert(err.message || 'Không thể xóa sản phẩm');
    }
}

async function applyVoucher() {
    if (!currentCartId) {
        alert('Vui lòng thêm sản phẩm vào giỏ hàng trước');
        return;
    }
    
    const voucherCode = document.getElementById('voucherCode').value.trim();
    if (!voucherCode) {
        alert('Vui lòng nhập mã giảm giá');
        return;
    }
    
    try {
        const res = await fetch('/api/voucher/apply', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
                order_id: currentCartId,
                voucher_code: voucherCode
            })
        });
        const data = await res.json();
        if (!data.success) throw new Error(data.message);
        
        await loadCart();
    } catch (err) {
        alert(err.message || 'Không thể áp dụng mã giảm giá');
    }
}

async function removeVoucher() {
    if (!currentCartId) return;
    
    if (!confirm('Bạn có chắc chắn muốn xóa mã giảm giá?')) {
        return;
    }
    
    try {
        const res = await fetch(`/api/voucher/remove/${currentCartId}`, {
            method: 'DELETE'
        });
        const data = await res.json();
        if (!data.success) throw new Error(data.message);
        
        await loadCart();
    } catch (err) {
        alert(err.message || 'Không thể xóa mã giảm giá');
    }
}

function formatCurrency(val) { return new Intl.NumberFormat('vi-VN', { style: 'currency', currency: 'VND' }).format(val); }

async function loadSuggestions() {
    try {
        const res = await fetch('/api/products');
        const data = await res.json();
        
        if (!data.success) throw new Error();
        
        // Lấy ngẫu nhiên 4 sản phẩm
        const items = (data.data || []).slice(0, 4);
        const grid = document.getElementById('suggestGrid');
        
        if (grid) {
            grid.innerHTML = items.map(item => {
                const pID = item.Product_ID || item.product_id;
                const pName = item.Product_Name || item.Name || 'Món ngon'; 
                const pPrice = item.Base_price || 0;
                const icon = getIcon(pName); 

                return `
                <div class="col-sm-6 col-lg-3">
                    <div class="suggest-card">
                        <div class="icon mb-2">${icon}</div>
                        <h6 class="fw-bold mb-1">${pName}</h6>
                        <p class="text-muted small mb-3">${formatCurrency(pPrice)}</p>
                        <button class="btn btn-sm btn-outline-primary rounded-pill px-3" 
                                onclick="addToCart(${pID})">
                            <i class="bi bi-plus-lg"></i> Thêm
                        </button>
                    </div>
                </div>
            `}).join('');
        }
    } catch (e) {
        const grid = document.getElementById('suggestGrid');
        if (grid) grid.innerHTML = '<div class="col-12 text-muted text-center">Không thể tải đề xuất.</div>';
    }
}

async function checkout() { 
    if (!currentCartId) {
        alert('Giỏ hàng trống!');
        return;
    }

    if (!confirm('Xác nhận đặt hàng?')) return;

    const btn = document.querySelector('.primary-btn'); // Nút thanh toán
    if(btn) {
        btn.innerHTML = '<span class="spinner-border spinner-border-sm"></span> Đang xử lý...';
        btn.disabled = true;
    }

    try {
        const res = await fetch('/api/cart/checkout', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ order_id: currentCartId })
        });

        const data = await res.json();
        if (data.success) {
            showToast('Đặt hàng thành công!', 'success');
            await loadCart();
        } else {
            throw new Error(data.message);
        }
    } catch (err) {
        alert(err.message || 'Lỗi khi thanh toán');
        if(btn) {
            btn.innerHTML = 'Thanh toán';
            btn.disabled = false;
        }
    }
}

// =================================================
// MAIN INIT
// =================================================
window.onload = () => {
    loadCart();
    loadSuggestions();
    updateBranchDisplay();

    // 2. [QUAN TRỌNG] Kiểm tra xem đã chọn chi nhánh chưa
    // Nếu chưa chọn, tự động bật Modal lên ngay lập tức
    const currentBranchId = localStorage.getItem('selected_branch_id');
    if (!currentBranchId) {
        // Chỉ hiện modal ở trang Menu hoặc Cart (để tránh phiền ở trang chủ)
        if (window.location.pathname.includes('/products') || window.location.pathname.includes('/cart')) {
            openBranchModal();
        }
    }
};