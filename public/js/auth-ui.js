(() => {
    const style = document.createElement('style');
    style.textContent = `
        .auth-actions { display: flex; align-items: center; gap: 0.75rem; }
        .auth-user { display: flex; align-items: center; gap: 0.65rem; background: rgba(255,255,255,0.9); border-radius: 999px; padding: 0.35rem 0.85rem; box-shadow: 0 2px 5px rgba(0,0,0,0.1); }
        .auth-user .auth-meta { line-height: 1.1; padding-right: 10px; border-right: 1px solid #ddd; white-space: nowrap; text-align: right; }
        .auth-user .auth-meta small { font-size: 0.7rem; color: #6c6c6c; display: block; }
        .role-badge { font-size: 0.75rem; color: #6c757d; font-weight: 500; }
        .switch-role-btn { border: none; background: #E3F2FD; color: #0D47A1; font-weight: 600; font-size: 0.85rem; display: inline-flex; align-items: center; gap: 0.35rem; cursor: pointer; padding: 0.4rem 0.8rem; border-radius: 20px; transition: all 0.2s; margin-left: 5px; white-space: nowrap; }
        .switch-role-btn:hover { background: #BBDEFB; }
        .logout-btn { border: none; background: transparent; color: #dc3545; font-weight: 600; cursor: pointer; padding: 0.25rem 0.5rem; }
        .login-btn { display: inline-flex; align-items: center; gap: 0.4rem; padding: 0.5rem 1.25rem; border-radius: 999px; font-weight: 600; text-decoration: none; background: #8B4513; color: white; white-space: nowrap; }
        .nav-link-manager { color: #dc3545 !important; font-weight: 700; } 
    `;
    document.head.appendChild(style);

    // --- UTILS ---
    const getUser = () => { try { return JSON.parse(localStorage.getItem('brew_user')); } catch (e) { return null; } };
    const getCurrentRole = () => localStorage.getItem('current_role') || 'customer';

    const logout = () => {
        localStorage.removeItem('brew_user');
        localStorage.removeItem('current_role');
        window.dispatchEvent(new CustomEvent('brew:logout')); // Bắn sự kiện cho cart.js lắng nghe để clear giỏ
        window.location.href = '/login';
    };

    // --- HÀM CHUYỂN ĐỔI VAI TRÒ (Switch Toggle) ---
    const switchRole = () => {
        const user = getUser();
        if (!user) return;
        
        const currentRole = getCurrentRole();
        
        if (currentRole === 'customer') {
            // Đang là khách -> Chuyển sang làm việc (lấy role gốc của user)
            localStorage.setItem('current_role', user.role);
            
            if (user.role === 'manager' || user.role === 'admin') {
                window.location.href = '/products/manage';
            } else {
                location.reload(); // Staff/Shipper reload để cập nhật menu
            }
        } else {
            // Đang làm việc -> Chuyển sang mua sắm
            localStorage.setItem('current_role', 'customer');
            window.location.href = '/';
        }
    };

    // --- CẬP NHẬT NAVBAR THEO ROLE ---
    const updateNavbarByRole = () => {
        const role = getCurrentRole();
        const navbar = document.querySelector('.navbar-nav.mx-auto');
        if (!navbar) return;

        // 1. Xóa link quản lý cũ (nếu có)
        const oldLinks = navbar.querySelectorAll('.js-injected-link');
        oldLinks.forEach(link => link.remove());

        // 2. Tìm các link cần ẩn/hiện
        const cartLink = navbar.querySelector('a[href="/cart"]');
        const aboutLink = navbar.querySelector('a[href="/about"]');

        if (role !== 'customer') {
            // --- CHẾ ĐỘ NHÂN VIÊN ---
            if (cartLink) cartLink.style.display = 'none'; // Ẩn giỏ hàng
            
            // Nếu là Manager/Admin -> Thêm link "Quản lý sản phẩm"
            if (role === 'manager' || role === 'admin') {
                const isManagePage = window.location.pathname.includes('/products/manage');
                const manageLink = document.createElement('a');
                manageLink.className = `nav-link nav-link-custom js-injected-link nav-link-manager ${isManagePage ? 'active' : ''}`;
                manageLink.href = "/products/manage";
                manageLink.innerHTML = `<i class="bi bi-gear-fill"></i> Quản lý`;
                navbar.appendChild(manageLink);
            }
        } else {
            // --- CHẾ ĐỘ KHÁCH HÀNG ---
            if (cartLink) cartLink.style.display = ''; // Hiện lại giỏ hàng
        }
    };

    // --- RENDER USER INFO GÓC PHẢI ---
    const renderAuth = () => {
        const slots = document.querySelectorAll('.auth-actions');
        if (!slots.length) return;
        
        const user = getUser();
        const currentRole = getCurrentRole();
        
        if (user) {
            // Check xem user có phải nhân viên không để hiện nút Switch
            const staffRoles = ['manager', 'admin', 'store_personnel', 'staff', 'shipper'];
            const isStaffUser = staffRoles.includes(user.role);
            const isWorkingMode = currentRole !== 'customer';

            let switchBtnHtml = '';
            if (isStaffUser) {
                switchBtnHtml = `
                    <button class="switch-role-btn" id="btnSwitchMode" title="Chuyển chế độ">
                        <i class="bi ${isWorkingMode ? 'bi-cart' : 'bi-briefcase'}"></i> 
                        ${isWorkingMode ? 'Về mua sắm' : 'Vào làm việc'}
                    </button>
                `;
            }

            const html = `
                <div class="auth-user">
                    <div class="auth-meta">
                        <small>Xin chào</small>
                        <strong>${user.full_name}</strong>
                        ${isStaffUser ? `<br><span class="role-badge">${isWorkingMode ? 'Đang làm việc' : 'Khách hàng'}</span>` : ''}
                    </div>
                    ${switchBtnHtml}
                    <button class="logout-btn" id="btnLogout" title="Đăng xuất"><i class="bi bi-box-arrow-right"></i></button>
                </div>
            `;
            
            slots.forEach(slot => {
                slot.innerHTML = html;
                // Gán sự kiện sau khi render HTML
                const btnSwitch = slot.querySelector('#btnSwitchMode');
                const btnLogout = slot.querySelector('#btnLogout');
                if(btnSwitch) btnSwitch.onclick = switchRole;
                if(btnLogout) btnLogout.onclick = logout;
            });
        } else {
            slots.forEach(slot => {
                slot.innerHTML = `<a class="login-btn" href="/login"><i class="bi bi-person-circle"></i> Đăng nhập</a>`;
            });
        }
        updateNavbarByRole();
    };

    // --- INIT ---
    document.addEventListener('DOMContentLoaded', renderAuth);
    // Lắng nghe sự kiện login thành công để re-render ngay lập tức
    window.addEventListener('brew:userchange', renderAuth);
})();