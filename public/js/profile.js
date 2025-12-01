// File: public/js/profile.js

let userId = null;
let currentUser = null;
let allRegionsData = [];

const getCurrentRole = () => localStorage.getItem('current_role') || 'customer';

document.addEventListener('DOMContentLoaded', () => {
    // 1. Kiểm tra đăng nhập
    const userRaw = localStorage.getItem('brew_user');
    if (!userRaw) {
        alert('Vui lòng đăng nhập để xem hồ sơ');
        window.location.href = '/login';
        return;
    }

    currentUser = JSON.parse(userRaw);

    userId = currentUser.User_ID || currentUser.user_id || currentUser.id; // Lưu ý: Lấy ID chính xác bất kể SQL trả về hoa hay thường
    const userRole = (currentUser.original_role || currentUser.role || '').toLowerCase();
    const currentRole = getCurrentRole();
    if (currentRole !== 'customer') {
        const addressTab = document.getElementById('nav-item-address');
        const history = document.getElementById('nav-item-history')
        if (addressTab || history) {
            addressTab.style.display = 'none'; // Ẩn tab đi
            history.style.display = 'none';
        }
        
        // Nếu lỡ đang ở tab address thì chuyển về tab info
        const addressContent = document.getElementById('tab-address');
        if (addressContent && addressContent.classList.contains('active')) {
             const triggerEl = document.querySelector('button[data-bs-target="#tab-info"]');
             bootstrap.Tab.getInstance(triggerEl).show();
        }
    }

    if (!userId) {
        alert('Lỗi dữ liệu đăng nhập. Vui lòng đăng nhập lại.');
        localStorage.removeItem('brew_user');
        window.location.href = '/login';
        return;
    }

    // Update UI Header ngay lập tức
    updateProfileUI(currentUser);

    // 2. Khởi chạy các hàm load dữ liệu song song
    loadProfile();
    loadAddresses();
    loadRegions();
    loadLoyaltyPoints(); // Function SQL
    loadOrderHistory();  // Procedure SQL

    // 3. Gán sự kiện Form
    const profileForm = document.getElementById('profileForm');
    if (profileForm) profileForm.addEventListener('submit', handleUpdateProfile);

    const addressForm = document.getElementById('addressForm');
    if (addressForm) addressForm.addEventListener('submit', handleAddAddress);
});

// --- HELPER UI ---
function updateProfileUI(user) {
    const fullName = (user.First_Name || user.full_name || '') + ' ' + (user.Last_Name || '');
    document.getElementById('profileNameDisplay').textContent = fullName.trim() || 'Người dùng';
    document.getElementById('profileEmailDisplay').textContent = user.Email || user.email || '';
    
    // Avatar chữ cái đầu
    const firstLetter = (fullName.trim() || 'U').charAt(0).toUpperCase();
    document.getElementById('profileAvatar').textContent = firstLetter;
}

function formatMoney(n) {
    return new Intl.NumberFormat('vi-VN', {style: 'currency', currency: 'VND'}).format(n);
}

function formatDate(d) {
    return new Date(d).toLocaleDateString('vi-VN');
}

// --- API FUNCTIONS ---

// 1. Tải thông tin cá nhân
async function loadProfile() {
    try {
        const res = await fetch(`/api/user/profile/${userId}`);
        const data = await res.json();
        
        if (data.success && data.data) {
            const info = data.data;
            // Update Form
            document.getElementById('firstName').value = info.First_Name || '';
            document.getElementById('lastName').value = info.Last_Name || '';
            document.getElementById('email').value = info.Email || '';
            document.getElementById('phone').value = info.Phone_no_User || ''; // Chú ý tên cột
            
            // Update Summary UI
            updateProfileUI(info);
        }
    } catch (err) { console.error('Lỗi tải hồ sơ:', err); }
}

// 2. Tải Điểm tích lũy (Gọi Function SQL: fn_CalculateLoyaltyPoints)
async function loadLoyaltyPoints() {
    try {
        const res = await fetch(`/api/user/loyalty/${userId}`);
        const data = await res.json();
        if(data.success) {
            const points = data.points || 0;
            document.getElementById('loyaltyPoints').innerText = points;
            
            // Hiệu ứng thanh progress (giả sử max 1000 điểm để lên hạng)
            const percent = Math.min((points / 1000) * 100, 100);
            document.getElementById('loyaltyProgress').style.width = `${percent}%`;
        }
    } catch(err) { console.error('Lỗi tải điểm:', err); }
}

// 3. Tải Lịch sử đơn hàng (Gọi Procedure SQL: sp_GetCustomerHistory)
async function loadOrderHistory() {
    try {
        const res = await fetch(`/api/user/history/${userId}`);
        const data = await res.json();
        const tbody = document.getElementById('historyBody');
        
        if(data.success && data.data.length > 0) {
            tbody.innerHTML = data.data.map(order => `
                <tr>
                    <td class="fw-bold">#${order.Order_ID}</td>
                    <td class="small text-muted">${formatDate(order.Order_time)}</td>
                    <td class="small">${order.BranchName}</td>
                    <td class="fw-bold text-primary">${formatMoney(order.Total_Amount)}</td>
                    <td>
                        <span class="badge rounded-pill ${order.Status === 'completed' ? 'badge-completed' : 'badge-pending'}">
                            ${order.Status}
                        </span>
                    </td>
                </tr>
            `).join('');
        } else {
            tbody.innerHTML = `<tr><td colspan="5" class="text-center py-4 text-muted">Bạn chưa có đơn hàng nào.</td></tr>`;
        }
    } catch(err) {
        document.getElementById('historyBody').innerHTML = `<tr><td colspan="5" class="text-center text-danger">Lỗi kết nối server.</td></tr>`;
    }
}

// 4. Tải danh sách địa chỉ
async function loadAddresses() {
    try {
        const res = await fetch(`/api/user/addresses/${userId}`);
        const data = await res.json();
        const container = document.getElementById('addressList');
        
        if (data.success) {
            if (data.data.length === 0) {
                container.innerHTML = '<p class="text-muted text-center">Chưa có địa chỉ nào.</p>';
                return;
            }
            container.innerHTML = data.data.map(addr => `
                <div class="card border-0 bg-light mb-2">
                    <div class="card-body py-2 px-3 d-flex align-items-center gap-3">
                        <i class="bi bi-house-door text-warning fs-4"></i>
                        <div>
                            <strong class="text-dark d-block">${addr.House_number} ${addr.Street_name}</strong>
                            <small class="text-muted">${addr.Ward ? addr.Ward + ', ' : ''} ${addr.District}, ${addr.City}</small>
                        </div>
                    </div>
                </div>
            `).join('');
        }
    } catch (err) { console.error('Lỗi tải địa chỉ:', err); }
}

// 5. Logic Update Profile
async function handleUpdateProfile(e) {
    e.preventDefault();
    const btn = e.target.querySelector('button');
    const oldText = btn.innerText;
    btn.disabled = true; btn.innerText = 'Đang lưu...';

    const payload = {
        user_id: userId, // [QUAN TRỌNG] Đảm bảo biến này không null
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
            alert('Cập nhật thành công!');
            
            // Cập nhật lại LocalStorage
            currentUser.First_Name = payload.first_name;
            currentUser.Last_Name = payload.last_name;
            currentUser.Phone = payload.phone; // Lưu tạm để hiển thị
            
            localStorage.setItem('brew_user', JSON.stringify(currentUser));
            updateProfileUI(currentUser);
        } else {
            alert('Lỗi: ' + data.message);
        }
    } catch (err) { 
        console.error(err);
        alert('Lỗi kết nối đến server'); 
    } 
    finally { 
        btn.disabled = false; 
        btn.innerText = oldText; 
    }
}

async function loadRegions() {
    try {
        const res = await fetch('/api/user/regions');
        const data = await res.json();
        
        if (data.success) {
            allRegionsData = data.data;

            const uniqueDistricts = [...new Set(allRegionsData.map(item => item.District))];
            
            uniqueDistricts.sort();

            const districtSelect = document.getElementById('districtSelect');
            districtSelect.innerHTML = '<option value="">Chọn Quận/Huyện</option>' + 
                uniqueDistricts.map(d => `<option value="${d}">${d}</option>`).join('');
            districtSelect.addEventListener('change', function() {
                loadWards(this.value);
            });
        }
    } catch (err) {
        console.error('Lỗi tải khu vực:', err);
    }
}

function loadWards(districtName) {
    const wardSelect = document.getElementById('wardSelect');
    
    // Reset
    wardSelect.innerHTML = '<option value="">Chọn Phường/Xã</option>';
    
    if (!districtName) {
        wardSelect.disabled = true;
        return;
    }

    // Lọc các phường thuộc quận đã chọn
    // Sử dụng logic sắp xếp thông minh (Phường số trước, Phường chữ sau)
    const wards = allRegionsData
        .filter(r => r.District === districtName)
        .sort((a, b) => a.Ward.localeCompare(b.Ward, 'vi', { numeric: true }));
    
    wardSelect.innerHTML += wards.map(w => 
        `<option value="${w.Ward}">${w.Ward}</option>`
    ).join('');
    
    wardSelect.disabled = false; // Mở khóa ô Phường
}


async function handleAddAddress(e) {
    e.preventDefault();
    const payload = {
        user_id: userId,
        house: document.getElementById('houseInput').value.trim(),
        street: document.getElementById('streetInput').value.trim(),
        region_id: document.getElementById('regionSelect').value
    };
    if (!payload.region_id) return alert('Vui lòng chọn khu vực');

    try {
        const res = await fetch('/api/user/address', {
            method: 'POST',
            headers: {'Content-Type': 'application/json'},
            body: JSON.stringify(payload)
        });
        if ((await res.json()).success) {
            alert('Thêm địa chỉ thành công');
            bootstrap.Modal.getInstance(document.getElementById('addAddressModal')).hide();
            e.target.reset();
            loadAddresses();
        } else alert('Lỗi khi thêm địa chỉ');
    } catch (err) { alert('Lỗi kết nối'); }
}


// // File: public/js/profile.js

// let userId = null;
// let currentUser = null;

// document.addEventListener('DOMContentLoaded', () => {
//     // 1. Kiểm tra đăng nhập ngay khi tải trang
//     const userRaw = localStorage.getItem('brew_user');
//     if (!userRaw) {
//         alert('Vui lòng đăng nhập để xem hồ sơ');
//         window.location.href = '/login';
//         return;
//     }

//     currentUser = JSON.parse(userRaw);
//     userId = currentUser.id;

//     // 2. Khởi chạy các hàm load dữ liệu
//     loadProfile();
//     loadAddresses();
//     loadRegions();

//     // 3. Gán sự kiện cho các Form
//     const profileForm = document.getElementById('profileForm');
//     if (profileForm) {
//         profileForm.addEventListener('submit', handleUpdateProfile);
//     }

//     const addressForm = document.getElementById('addressForm');
//     if (addressForm) {
//         addressForm.addEventListener('submit', handleAddAddress);
//     }
// });

// // --- CÁC HÀM XỬ LÝ ---

// // Hàm tải thông tin cá nhân
// async function loadProfile() {
//     try {
//         const res = await fetch(`/api/user/profile/${userId}`);
//         const data = await res.json();
        
//         if (data.success && data.data) {
//             const info = data.data;
//             document.getElementById('firstName').value = info.First_Name || '';
//             document.getElementById('lastName').value = info.Last_Name || '';
//             document.getElementById('email').value = info.Email || '';
//             document.getElementById('phone').value = info.Phone_no_User || '';
//         }
//     } catch (err) {
//         console.error('Lỗi tải hồ sơ:', err);
//     }
// }

// // Hàm xử lý cập nhật thông tin
// async function handleUpdateProfile(e) {
//     e.preventDefault();
//     const btn = e.target.querySelector('button');
//     const originalText = btn.innerHTML;
    
//     // Loading state
//     btn.innerHTML = '<span class="spinner-border spinner-border-sm"></span> Đang lưu...';
//     btn.disabled = true;

//     const payload = {
//         user_id: userId,
//         first_name: document.getElementById('firstName').value.trim(),
//         last_name: document.getElementById('lastName').value.trim(),
//         phone: document.getElementById('phone').value.trim()
//     };

//     try {
//         const res = await fetch('/api/user/profile', {
//             method: 'POST',
//             headers: { 'Content-Type': 'application/json' },
//             body: JSON.stringify(payload)
//         });
//         const data = await res.json();
        
//         if (data.success) {
//             alert('Cập nhật thông tin thành công!');
            
//             // Cập nhật lại LocalStorage để Header hiển thị tên mới ngay lập tức
//             currentUser.full_name = payload.first_name + ' ' + payload.last_name;
//             localStorage.setItem('brew_user', JSON.stringify(currentUser));
            
//             // Bắn sự kiện để auth-ui.js cập nhật tên trên Header
//             window.dispatchEvent(new CustomEvent('brew:userchange', { detail: currentUser }));
//         } else {
//             alert('Lỗi: ' + data.message);
//         }
//     } catch (err) {
//         alert('Có lỗi xảy ra khi cập nhật.');
//         console.error(err);
//     } finally {
//         btn.innerHTML = originalText;
//         btn.disabled = false;
//     }
// }

// // Hàm tải danh sách địa chỉ
// async function loadAddresses() {
//     try {
//         const res = await fetch(`/api/user/addresses/${userId}`);
//         const data = await res.json();
//         const container = document.getElementById('addressList');
        
//         if (data.success) {
//             if (data.data.length === 0) {
//                 container.innerHTML = '<p class="text-muted text-center py-3">Chưa có địa chỉ nào được lưu.</p>';
//                 return;
//             }

//             container.innerHTML = data.data.map(addr => `
//                 <div class="card border border-warning-subtle bg-light mb-2">
//                     <div class="card-body py-2 px-3">
//                         <div class="d-flex align-items-center gap-3">
//                             <div class="bg-white p-2 rounded-circle shadow-sm">
//                                 <i class="bi bi-house-door text-warning"></i>
//                             </div>
//                             <div>
//                                 <strong class="text-dark">${addr.House_number} ${addr.Street_name}</strong><br>
//                                 <small class="text-muted">${addr.Ward ? addr.Ward + ', ' : ''} ${addr.District}, ${addr.City}</small>
//                             </div>
//                         </div>
//                     </div>
//                 </div>
//             `).join('');
//         }
//     } catch (err) {
//         console.error('Lỗi tải địa chỉ:', err);
//     }
// }

// // Hàm tải danh sách Khu vực vào Select Box
// async function loadRegions() {
//     try {
//         const res = await fetch('/api/user/regions');
//         const data = await res.json();
//         const select = document.getElementById('regionSelect');
        
//         if (data.success) {
//             select.innerHTML = '<option value="">-- Chọn khu vực --</option>' + 
//             data.data.map(r => `
//                 <option value="${r.Region_ID}">
//                     ${r.District} - ${r.Ward} (${r.Region_Name})
//                 </option>
//             `).join('');
//         }
//     } catch (err) {
//         console.error('Lỗi tải khu vực:', err);
//     }
// }

// // Hàm xử lý thêm địa chỉ
// async function handleAddAddress(e) {
//     e.preventDefault();
    
//     const payload = {
//         user_id: userId,
//         house: document.getElementById('houseInput').value.trim(),
//         street: document.getElementById('streetInput').value.trim(),
//         region_id: document.getElementById('regionSelect').value
//     };

//     if (!payload.region_id) {
//         alert('Vui lòng chọn khu vực');
//         return;
//     }

//     try {
//         const res = await fetch('/api/user/address', {
//             method: 'POST',
//             headers: { 'Content-Type': 'application/json' },
//             body: JSON.stringify(payload)
//         });
//         const data = await res.json();

//         if (data.success) {
//             alert('Thêm địa chỉ thành công!');
            
//             // Ẩn modal bằng Bootstrap API
//             const modalEl = document.getElementById('addAddressModal');
//             const modal = bootstrap.Modal.getInstance(modalEl);
//             modal.hide();
            
//             // Reset form và tải lại danh sách
//             document.getElementById('addressForm').reset();
//             loadAddresses();
//         } else {
//             alert('Lỗi: ' + data.message);
//         }
//     } catch (err) {
//         alert('Không thể thêm địa chỉ.');
//         console.error(err);
//     }
// }