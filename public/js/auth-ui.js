(() => {
    const style = document.createElement('style');
    style.textContent = `
        .auth-actions {
            display: flex;
            align-items: center;
            gap: 0.75rem;
        }
        .auth-user {
            display: flex;
            align-items: center;
            gap: 0.65rem;
            background: rgba(255,255,255,0.9);
            border-radius: 999px;
            padding: 0.35rem 0.85rem;
            box-shadow: 0 2px 5px rgba(0,0,0,0.1);
        }
        .auth-user .auth-meta {
            line-height: 1.1;
            padding-right: 10px;
            border-right: 1px solid #ddd;
            white-space: nowrap;
            text-align: right;
        }
        .auth-user .auth-meta small {
            font-size: 0.7rem;
            color: #6c6c6c;
            display: block;
        }
        .role-badge {
            font-size: 0.75rem;
            color: #6c757d;
            background: transparent;
            padding: 0;
            border-radius: 0;
            margin-top: 0px;
            display: inline-block;
            font-weight: 500;
        }
        .switch-role-btn {
            border: none;
            background: #E3F2FD;
            color: #0D47A1;
            font-weight: 600;
            font-size: 0.85rem;
            display: inline-flex;
            align-items: center;
            gap: 0.35rem;
            cursor: pointer;
            padding: 0.4rem 0.8rem;
            border-radius: 20px;
            transition: all 0.2s;
            margin-left: 5px;
            white-space: nowrap;
        }
        .switch-role-btn:hover { background: #BBDEFB; }
        .logout-btn {
            border: none;
            background: transparent;
            color: #dc3545;
            font-weight: 600;
            display: inline-flex;
            align-items: center;
            gap: 0.35rem;
            cursor: pointer;
            padding: 0.25rem 0.5rem;
        }
        .logout-btn:hover { color: #a71d2a; }
        .login-btn {
            display: inline-flex;
            align-items: center;
            gap: 0.4rem;
            padding: 0.5rem 1.25rem;
            border-radius: 999px;
            font-weight: 600;
            text-decoration: none;
            background: #8B4513; 
            color: white;
            white-space: nowrap;
        }
        /* Style đặc biệt cho Link Quản lý được thêm bằng JS */
        .nav-link-manager {
            color: #5B2C25 !important; /* Màu đỏ nổi bật */
        } 
    `;
    document.head.appendChild(style);

    // --- CÁC HÀM TIỆN ÍCH ---
    const getUser = () => {
        try {
            return JSON.parse(localStorage.getItem('brew_user'));
        } catch (e) { return null; }
    };

    const getCurrentRole = () => localStorage.getItem('current_role') || 'customer';

    const logout = () => {
        localStorage.removeItem('brew_user');
        localStorage.removeItem('current_role');
        window.dispatchEvent(new CustomEvent('brew:logout'));
        window.location.href = '/login';
    };

    const switchRole = () => {
        const user = getUser();
        if (!user) return;
        const currentRole = getCurrentRole();
        
        if (currentRole === 'customer') {
            // Chuyển sang chế độ làm việc (lấy role gốc)
            // Ưu tiên role_in_store (manager/staff) -> rồi mới đến system role (store_personnel)
            const targetRole = user.store_role || user.role; 
            localStorage.setItem('current_role', targetRole);
            
            if (['manager', 'admin'].includes(targetRole)) {
                window.location.href = '/products/manage';
            } else {
                // Staff/Shipper chuyển chế độ thì load lại trang hiện tại để cập nhật Menu
                location.reload();
            }
        } else {
            // Chuyển về chế độ khách
            localStorage.setItem('current_role', 'customer');
            window.location.href = '/';
        }
    };

    // --- HÀM QUAN TRỌNG: CẬP NHẬT MENU DỰA THEO ROLE ---
    const updateNavbarByRole = () => {
        const role = getCurrentRole();
        const navbar = document.querySelector('.navbar-nav.mx-auto');
        if (!navbar) return;

        // 1. Xóa các link cũ do JS thêm vào (để tránh trùng lặp khi re-render)
        const oldManagerLinks = navbar.querySelectorAll('.js-injected-link');
        oldManagerLinks.forEach(link => link.remove());

        // 2. Logic cho NHÂN VIÊN / SHIPPER (Chế độ làm việc)
        if (role !== 'customer') {
            // A. Ẩn các mục không cần thiết: Giỏ hàng, Về chúng tôi
            // Tìm thẻ a có href="/cart" và href="/about"
            const cartLink = navbar.querySelector('a[href="/cart"]');
            const aboutLink = navbar.querySelector('a[href="/about"]');
            
            if (cartLink) cartLink.style.display = 'none';
            if (aboutLink) aboutLink.style.display = 'none';

            // B. Thêm Link "Quản lý Sản phẩm" NẾU là MANAGER/ADMIN
            if (role === 'manager' || role === 'admin') {
                // Kiểm tra xem đang ở trang nào để active
                const isManagePage = window.location.pathname.includes('/products/manage');
                
                const manageLink = document.createElement('a');
                manageLink.className = `nav-link nav-link-custom js-injected-link nav-link-manager ${isManagePage ? 'active' : ''}`;
                manageLink.href = "/products/manage";
                manageLink.innerHTML = `<i class="bi bi-gear-fill"></i> Quản lý sản phẩm`;
                
                // Chèn vào cuối danh sách menu
                navbar.appendChild(manageLink);
            }
        } 
        // 3. Logic cho KHÁCH HÀNG (Hoặc chưa đăng nhập)
        else {
            // Hiện lại các link đã ẩn
            const cartLink = navbar.querySelector('a[href="/cart"]');
            const aboutLink = navbar.querySelector('a[href="/about"]');
            if (cartLink) cartLink.style.display = ''; // Reset về mặc định
            if (aboutLink) aboutLink.style.display = '';
        }
    };

    // --- RENDER USER INFO ---
    const renderAuth = () => {
        const slots = document.querySelectorAll('.auth-actions');
        if (!slots.length) return;
        
        const user = getUser();
        const role = getCurrentRole();
        let html = '';

        if (user) {
            // Xác định user có quyền hệ thống không (để hiện nút chuyển đổi)
            const privilegedRoles = ['manager', 'admin', 'store_personnel', 'shipper', 'staff', 'support'];
            // Kiểm tra role gốc trong user object
            const systemRole = user.role; // store_personnel, shipper...
            const isPrivileged = privilegedRoles.includes(systemRole);
            
            const isWorkingMode = role !== 'customer';

            // Nút chuyển đổi
            let switchBtnHtml = '';
            if (isPrivileged) {
                switchBtnHtml = `
                    <button class="switch-role-btn" id="btnSwitchMode" title="${isWorkingMode ? 'Về mua sắm' : 'Vào làm việc'}">
                        <i class="bi ${isWorkingMode ? 'bi-cart' : 'bi-briefcase'}"></i> 
                        ${isWorkingMode ? 'Mua sắm' : 'Làm việc'}
                    </button>
                `;
            }

            html = `
                <div class="auth-user">
                    <div class="auth-meta">
                        <small>Xin chào</small>
                        <strong>${user.full_name || 'User'}</strong>
                        ${isPrivileged ? `<br><span class="role-badge">${isWorkingMode ? 'Đang làm việc' : 'Khách hàng'}</span>` : ''}
                    </div>
                    ${switchBtnHtml}
                    <button class="logout-btn" id="btnLogout" title="Đăng xuất"><i class="bi bi-box-arrow-right"></i></button>
                </div>
            `;
        } else {
            html = `<a class="login-btn" href="/login"><i class="bi bi-person-circle"></i> Đăng nhập</a>`;
        }

        slots.forEach(slot => slot.innerHTML = html);

        // Gán sự kiện
        if (user) {
            const btnLogout = document.getElementById('btnLogout');
            if (btnLogout) btnLogout.addEventListener('click', logout);
            const btnSwitch = document.getElementById('btnSwitchMode');
            if (btnSwitch) btnSwitch.addEventListener('click', switchRole);
        }

        // CẬP NHẬT NAVBAR SAU KHI RENDER AUTH
        updateNavbarByRole();
    };

    // --- INIT ---
    document.addEventListener('DOMContentLoaded', renderAuth);
    window.addEventListener('brew:userchange', renderAuth);

    // Export global
    window.BrewAuth = { getUser, logout };
})();