let cartItems = [];
let currentUser = null;
let currentCartId = null;
let currentVoucher = null;

// --- CẤU HÌNH ICON (Copy từ products.html sang để đồng bộ) ---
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
        if (keywords.some(keyword => name.includes(keyword))) {
            // Trả về icon dạng text hoặc HTML tùy bạn chọn
            // Ở đây dùng Emoji cho gọn, nếu muốn dùng Bootstrap Icon thì return thẻ <i>...</i>
            return `<span style="font-size: 2rem;">${iconMap[category]}</span>`; 
        }
    }
    return `<span style="font-size: 2rem;">🍽️</span>`;
}
// -----------------------------------------------------------

const getCurrentUser = () => {
    // Luôn đọc lại từ localStorage để đảm bảo sync
    const stored = localStorage.getItem('brew_user');
    if (stored) {
        try {
            const parsed = JSON.parse(stored);
            // Nếu user thay đổi (khác customer_id), reset cart
            if (currentUser && currentUser.customer_id !== parsed.customer_id) {
                resetCart();
            }
            currentUser = parsed;
        } catch {
            currentUser = null;
            resetCart();
        }
    } else {
        // Không có user trong localStorage, reset cart
        if (currentUser !== null) {
            resetCart();
        }
        currentUser = null;
    }
    return currentUser;
};

// Reset tất cả biến cart khi logout hoặc đổi user
const resetCart = () => {
    cartItems = [];
    currentCartId = null;
    currentVoucher = null;
    // Clear UI nếu đang ở trang cart
    const cartItemsEl = document.getElementById('cartItems');
    const voucherInfoEl = document.getElementById('voucherInfo');
    const voucherCodeEl = document.getElementById('voucherCode');
    if (cartItemsEl) {
        cartItemsEl.innerHTML = '';
    }
    if (voucherInfoEl) {
        voucherInfoEl.innerHTML = '';
    }
    if (voucherCodeEl) {
        voucherCodeEl.value = '';
        voucherCodeEl.disabled = false;
    }
};

// Lắng nghe event logout
window.addEventListener('brew:logout', () => {
    resetCart();
});

// Lắng nghe event user change
window.addEventListener('brew:userchange', (event) => {
    if (!event.detail) {
        // User đã logout
        resetCart();
    } else {
        // User mới đăng nhập, reset cart để load lại
        resetCart();
    }
});

async function loadCart() {
    // Reset cart trước khi load để tránh hiển thị dữ liệu cũ
    const user = getCurrentUser();
    const customerId = user?.customer_id;
    const container = document.getElementById('cartItems');

    if (!customerId) {
        // Không có user, reset cart và hiển thị empty state
        resetCart();
        if (document.getElementById('cartCount')) {
            document.getElementById('cartCount').textContent = '0 món';
        }
        if (document.getElementById('cartSummary')) {
            document.getElementById('cartSummary').innerHTML = '';
        }
        if (container) {
            container.innerHTML = `
                <div class="empty-state">
                    <i class="bi bi-person-lock"></i>
                    <h5>Bạn chưa đăng nhập</h5>
                    <p>Vui lòng đăng nhập để xem giỏ hàng của bạn.</p>
                    <button class="primary-btn" onclick="window.location.href='/login'">
                        Đăng nhập ngay
                    </button>
                </div>
            `;
        }
        return;
    }

    try {
        // Load cart mới từ server
        const res = await fetch(`/api/cart?customer_id=${customerId}`);
        const data = await res.json();
        if (!data.success) throw new Error(data.message);
        
        // Cập nhật với dữ liệu mới
        cartItems = data.items || [];
        currentCartId = data.cartId;
        currentVoucher = data.voucher || null;
        renderCart(cartItems, data.summary || {}, currentVoucher);
    } catch (err) {
        document.getElementById('cartItems').innerHTML =
            `<p class="text-danger">${err.message || 'Không thể tải giỏ hàng.'}</p>`;
    }
}

function buildItemKey(item = {}) {
    if (item.item_key) return item.item_key;
    const orderId = item.order_id || item.orderId;
    const productId = item.product_id || item.productId;
    const branchId = item.branch_id || item.branchId;
    if (!orderId || !productId || !branchId) return '';
    return `${orderId}-${productId}-${branchId}`;
}

function renderCart(items, summary, voucher = null) {
    const container = document.getElementById('cartItems');
    const cartCount = document.getElementById('cartCount');
    const summaryEl = document.getElementById('cartSummary');
    const voucherSection = document.getElementById('voucherSection');

    if (!items.length) {
        cartCount.textContent = '0 món';
        summaryEl.innerHTML = '';
        voucherSection.style.display = 'none';
        container.innerHTML = items.map(item => {
            const itemKey = buildItemKey(item);
            const iName = item.name || item.Name;
            const iPrice = item.unit_price || item.Unit_price;
            const iTotal = item.line_total || item.Line_total;
            const iQty = item.quantity || item.Quantity;

            return `
            <div class="cart-item">
                <div class="info">
                    <h5>${iName}</h5>
                    <small class="text-muted">${formatCurrency(iPrice)} / món</small>
                </div>
                <div class="d-flex align-items-center gap-2 qty-controls">
                    <button onclick="changeQuantity('${itemKey}', ${iQty - 1})">-</button>
                    <strong>${iQty}</strong>
                    <button onclick="changeQuantity('${itemKey}', ${iQty + 1})">+</button>
                </div>
                <div class="text-end">
                    <div class="fw-bold">${formatCurrency(iTotal)}</div>
                    <button class="btn btn-link text-danger p-0" onclick="removeItem('${itemKey}')">
                        Xóa
                    </button>
                </div>
            </div>
        `;
        }).join('');
        return;
    }

    cartCount.textContent = `${items.length} món`;
    voucherSection.style.display = 'block';
    
    container.innerHTML = items.map(item => {
        const itemKey = buildItemKey(item);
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
                <button class="btn btn-link text-danger p-0" onclick="removeItem('${itemKey}')">
                    Xóa
                </button>
            </div>
        </div>
    `;
    }).join('');

    // Hiển thị voucher info
    const voucherInfoEl = document.getElementById('voucherInfo');
    if (voucher) {
        voucherInfoEl.innerHTML = `
            <div class="voucher-applied">
                <div>
                    <!-- DB lưu mã trong cột Name -->
                    <strong><i class="bi bi-tag-fill"></i> ${voucher.Name || voucher.voucher_code}</strong>
                    <small class="d-block">Giảm ${voucher.Discount_rate || voucher.discount_rate}%</small>
                </div>
                <button class="remove-btn" onclick="removeVoucher()">
                    <i class="bi bi-x"></i> Xóa
                </button>
            </div>
        `;
        document.getElementById('voucherCode').value = voucher.voucher_code;
        document.getElementById('voucherCode').disabled = true;
    } else {
        voucherInfoEl.innerHTML = '';
        document.getElementById('voucherCode').value = '';
        document.getElementById('voucherCode').disabled = false;
    }

    // Hiển thị summary với voucher
    const subtotal = summary.subtotal || 0;
    const discount = summary.discount || 0;
    const total = summary.total || subtotal;
    
    summaryEl.innerHTML = `
        <div class="d-flex justify-content-between mb-2">
            <span>Tạm tính</span>
            <strong>${formatCurrency(subtotal)}</strong>
        </div>
        ${voucher ? `
        <div class="d-flex justify-content-between mb-2 text-success">
            <span><i class="bi bi-tag"></i> Giảm giá (${voucher.discount_rate}%)</span>
            <strong>-${formatCurrency(discount)}</strong>
        </div>
        ` : ''}
        <div class="d-flex justify-content-between mt-3 pt-3 border-top">
            <span class="fw-bold fs-5">Tổng cộng</span>
            <strong class="fs-5 text-primary">${formatCurrency(total)}</strong>
        </div>
        <div class="text-end mt-3">
            <button class="primary-btn" onclick="checkout()">Thanh toán</button>
        </div>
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

function checkout() {
    alert('Tính năng thanh toán sẽ được triển khai trong bước tiếp theo.');
}

function formatCurrency(value) {
    return new Intl.NumberFormat('vi-VN', { style: 'currency', currency: 'VND' }).format(value || 0);
}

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
                // [QUAN TRỌNG - SỬA LẠI ĐOẠN NÀY]
                // Mapping tên biến cho khớp với Database
                const pID = item.Product_ID || item.product_id;
                
                // Trong DB cột tên là Name hoặc Product_Name
                const pName = item.Product_Name || item.Name || item.product_name || 'Món ngon'; 
                
                // Trong DB cột giá là Base_price
                const pPrice = item.Base_price || item.base_price || 0;

                // Lấy icon dựa trên tên món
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

function iconFromName(name = '') {
    const lower = name.toLowerCase();
    if (lower.includes('trà')) return '🍵';
    if (lower.includes('sinh tố') || lower.includes('đá')) return '🥤';
    if (lower.includes('bánh')) return '🍰';
    return '☕';
}

async function addToCart(productId) {
    const customerId = getCurrentUser()?.customer_id;
    if (!customerId) return window.location.href = '/login';
    try {
        const res = await fetch('/api/cart/items', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ customer_id: customerId, product_id: productId, quantity: 1 })
        });
        const data = await res.json();
        if (!data.success) throw new Error(data.message);
        await loadCart();
    } catch (err) {
        alert(err.message || 'Không thể thêm sản phẩm');
    }
}

// Áp dụng voucher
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

// Xóa voucher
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

// Cho phép nhấn Enter để áp dụng voucher
document.addEventListener('DOMContentLoaded', () => {
    const voucherInput = document.getElementById('voucherCode');
    if (voucherInput) {
        voucherInput.addEventListener('keypress', (e) => {
            if (e.key === 'Enter') {
                applyVoucher();
            }
        });
    }
});

window.onload = () => {
    loadCart();
    loadSuggestions();
};

