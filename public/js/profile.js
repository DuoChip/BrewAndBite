// File: public/js/profile.js

let userId = null;
let currentUser = null;

document.addEventListener('DOMContentLoaded', () => {
    // 1. Kiểm tra đăng nhập ngay khi tải trang
    const userRaw = localStorage.getItem('brew_user');
    if (!userRaw) {
        alert('Vui lòng đăng nhập để xem hồ sơ');
        window.location.href = '/login';
        return;
    }

    currentUser = JSON.parse(userRaw);
    userId = currentUser.id;

    // 2. Khởi chạy các hàm load dữ liệu
    loadProfile();
    loadAddresses();
    loadRegions();

    // 3. Gán sự kiện cho các Form
    const profileForm = document.getElementById('profileForm');
    if (profileForm) {
        profileForm.addEventListener('submit', handleUpdateProfile);
    }

    const addressForm = document.getElementById('addressForm');
    if (addressForm) {
        addressForm.addEventListener('submit', handleAddAddress);
    }
});

// --- CÁC HÀM XỬ LÝ ---

// Hàm tải thông tin cá nhân
async function loadProfile() {
    try {
        const res = await fetch(`/api/user/profile/${userId}`);
        const data = await res.json();
        
        if (data.success && data.data) {
            const info = data.data;
            document.getElementById('firstName').value = info.First_Name || '';
            document.getElementById('lastName').value = info.Last_Name || '';
            document.getElementById('email').value = info.Email || '';
            document.getElementById('phone').value = info.Phone_no_User || '';
        }
    } catch (err) {
        console.error('Lỗi tải hồ sơ:', err);
    }
}

// Hàm xử lý cập nhật thông tin
async function handleUpdateProfile(e) {
    e.preventDefault();
    const btn = e.target.querySelector('button');
    const originalText = btn.innerHTML;
    
    // Loading state
    btn.innerHTML = '<span class="spinner-border spinner-border-sm"></span> Đang lưu...';
    btn.disabled = true;

    const payload = {
        user_id: userId,
        first_name: document.getElementById('firstName').value.trim(),
        last_name: document.getElementById('lastName').value.trim(),
        phone: document.getElementById('phone').value.trim()
    };

    try {
        const res = await fetch('/api/user/profile', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(payload)
        });
        const data = await res.json();
        
        if (data.success) {
            alert('Cập nhật thông tin thành công!');
            
            // Cập nhật lại LocalStorage để Header hiển thị tên mới ngay lập tức
            currentUser.full_name = payload.first_name + ' ' + payload.last_name;
            localStorage.setItem('brew_user', JSON.stringify(currentUser));
            
            // Bắn sự kiện để auth-ui.js cập nhật tên trên Header
            window.dispatchEvent(new CustomEvent('brew:userchange', { detail: currentUser }));
        } else {
            alert('Lỗi: ' + data.message);
        }
    } catch (err) {
        alert('Có lỗi xảy ra khi cập nhật.');
        console.error(err);
    } finally {
        btn.innerHTML = originalText;
        btn.disabled = false;
    }
}

// Hàm tải danh sách địa chỉ
async function loadAddresses() {
    try {
        const res = await fetch(`/api/user/addresses/${userId}`);
        const data = await res.json();
        const container = document.getElementById('addressList');
        
        if (data.success) {
            if (data.data.length === 0) {
                container.innerHTML = '<p class="text-muted text-center py-3">Chưa có địa chỉ nào được lưu.</p>';
                return;
            }

            container.innerHTML = data.data.map(addr => `
                <div class="card border border-warning-subtle bg-light mb-2">
                    <div class="card-body py-2 px-3">
                        <div class="d-flex align-items-center gap-3">
                            <div class="bg-white p-2 rounded-circle shadow-sm">
                                <i class="bi bi-house-door text-warning"></i>
                            </div>
                            <div>
                                <strong class="text-dark">${addr.House_number} ${addr.Street_name}</strong><br>
                                <small class="text-muted">${addr.Ward ? addr.Ward + ', ' : ''} ${addr.District}, ${addr.City}</small>
                            </div>
                        </div>
                    </div>
                </div>
            `).join('');
        }
    } catch (err) {
        console.error('Lỗi tải địa chỉ:', err);
    }
}

// Hàm tải danh sách Khu vực vào Select Box
async function loadRegions() {
    try {
        const res = await fetch('/api/user/regions');
        const data = await res.json();
        const select = document.getElementById('regionSelect');
        
        if (data.success) {
            select.innerHTML = '<option value="">-- Chọn khu vực --</option>' + 
            data.data.map(r => `
                <option value="${r.Region_ID}">
                    ${r.District} - ${r.Ward} (${r.Region_Name})
                </option>
            `).join('');
        }
    } catch (err) {
        console.error('Lỗi tải khu vực:', err);
    }
}

// Hàm xử lý thêm địa chỉ
async function handleAddAddress(e) {
    e.preventDefault();
    
    const payload = {
        user_id: userId,
        house: document.getElementById('houseInput').value.trim(),
        street: document.getElementById('streetInput').value.trim(),
        region_id: document.getElementById('regionSelect').value
    };

    if (!payload.region_id) {
        alert('Vui lòng chọn khu vực');
        return;
    }

    try {
        const res = await fetch('/api/user/address', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(payload)
        });
        const data = await res.json();

        if (data.success) {
            alert('Thêm địa chỉ thành công!');
            
            // Ẩn modal bằng Bootstrap API
            const modalEl = document.getElementById('addAddressModal');
            const modal = bootstrap.Modal.getInstance(modalEl);
            modal.hide();
            
            // Reset form và tải lại danh sách
            document.getElementById('addressForm').reset();
            loadAddresses();
        } else {
            alert('Lỗi: ' + data.message);
        }
    } catch (err) {
        alert('Không thể thêm địa chỉ.');
        console.error(err);
    }
}