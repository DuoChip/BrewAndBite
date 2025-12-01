(() => {
    // 1. Inject CSS mới cho Dropdown đẹp mắt
    const style = document.createElement('style');
    style.textContent = `
        /* Container User */
        .auth-actions { display: flex; align-items: center; gap: 0.75rem; }
        
        /* Nút Login khi chưa đăng nhập */
        .login-btn { display: inline-flex; align-items: center; gap: 0.4rem; padding: 0.5rem 1.25rem; border-radius: 999px; font-weight: 600; text-decoration: none; background: #8B4513; color: white; white-space: nowrap; transition: 0.2s; }
        .login-btn:hover { background: #6C3A1F; color: white; }

        /* Dropdown User */
        .user-dropdown-btn {
            border: 1px solid transparent;
            background: transparent;
            padding: 4px 12px 4px 4px;
            border-radius: 30px;
            transition: all 0.2s;
            display: flex;
            align-items: center;
            gap: 10px;
        }
        .user-dropdown-btn:hover, .user-dropdown-btn.show {
            background-color: #fff;
            box-shadow: 0 2px 10px rgba(0,0,0,0.08);
            border-color: #eee;
        }
        
        /* Avatar giả lập */
        .user-avatar {
            width: 40px; 
            height: 40px; 
            background-color: #8B4513; 
            color: white; 
            border-radius: 50%; 
            display: flex; 
            align-items: center; 
            justify-content: center;
            font-size: 1.2rem;
        }

        /* Dropdown Menu Custom */
        .custom-dropdown-menu {
            border: none;
            box-shadow: 0 10px 30px rgba(0,0,0,0.1);
            border-radius: 15px;
            padding: 10px;
            min-width: 220px;
            margin-top: 10px !important;
        }
        .custom-dropdown-item {
            border-radius: 10px;
            padding: 10px 15px;
            font-weight: 500;
            color: #431407;
            display: flex;
            align-items: center;
            gap: 10px;
        }
        .custom-dropdown-item:hover {
            background-color: #FFF6EA;
            color: #8B4513;
        }
        .custom-dropdown-item.text-danger:hover {
            background-color: #FEE2E2;
            color: #DC3545;
        }
        
        /* Link quản lý trên thanh menu */
        .nav-link-manager { color: #dc3545 !important; font-weight: 700; } 
    `;
    document.head.appendChild(style);

    // --- UTILS ---
    const getUser = () => { try { return JSON.parse(localStorage.getItem('brew_user')); } catch (e) { return null; } };
    const getCurrentRole = () => localStorage.getItem('current_role') || 'customer';

    const logout = () => {
        localStorage.removeItem('brew_user');
        localStorage.removeItem('current_role');
        window.dispatchEvent(new CustomEvent('brew:logout'));
        window.location.href = '/login';
    };

    // --- HÀM CHUYỂN ĐỔI VAI TRÒ (Switch Toggle) ---
    const switchRole = () => {
        const user = getUser();
        if (!user) return;
        
        const currentRole = getCurrentRole();
        
        if (currentRole === 'customer') {
            // Chuyển sang làm việc
            localStorage.setItem('current_role', user.role); // role gốc (manager/staff...)
            if (user.role === 'manager' || user.role === 'admin') {
                window.location.href = '/products/manage';
            } else {
                location.reload();
            }
        } else {
            // Chuyển sang mua sắm
            localStorage.setItem('current_role', 'customer');
            window.location.href = '/';
        }
    };

    // --- CẬP NHẬT NAVBAR THEO ROLE ---
    const updateNavbarByRole = () => {
        const role = getCurrentRole();
        const navbar = document.querySelector('.navbar-nav.mx-auto');
        if (!navbar) return;

        const oldLinks = navbar.querySelectorAll('.js-injected-link');
        oldLinks.forEach(link => link.remove());

        const cartLink = navbar.querySelector('a[href="/cart"]');
        const aboutLink = navbar.querySelector('a[href="/about"]');

        if (role !== 'customer') {
            if (cartLink) cartLink.style.display = 'none';
            
            if (role === 'manager' || role === 'admin' || role === 'staff') {
                const isManagePage = window.location.pathname.includes('/products/manage');
                const manageLink = document.createElement('a');
                manageLink.className = `nav-link nav-link-custom js-injected-link nav-link-manager ${isManagePage ? 'active' : ''}`;
                manageLink.href = "/products/manage";
                manageLink.innerHTML = `<i class="bi bi-gear-fill"></i> Quản lý`;
                navbar.appendChild(manageLink);
            }
        } else {
            if (cartLink) cartLink.style.display = '';
        }
    };

    // --- RENDER USER INFO (DROPDOWN) ---
    const renderAuth = () => {
        const slots = document.querySelectorAll('.auth-actions');
        if (!slots.length) return;
        
        const user = getUser();
        const currentRole = getCurrentRole();
        
        if (user) {
            const staffRoles = ['manager', 'admin', 'store_personnel', 'staff', 'shipper'];
            const isStaffUser = staffRoles.includes(user.role);
            const isWorkingMode = currentRole !== 'customer';

            // Lấy chữ cái đầu của tên để làm Avatar
            const firstLetter = user.full_name ? user.full_name.charAt(0).toUpperCase() : 'U';

            // Tạo HTML cho Dropdown
            const html = `
                <div class="dropdown">
                    <button class="user-dropdown-btn" type="button" data-bs-toggle="dropdown" aria-expanded="false">
                        <div class="user-avatar">${firstLetter}</div>
                        <div class="text-start d-none d-sm-block" style="line-height: 1.2;">
                            <div class="fw-bold text-dark" style="font-size: 0.9rem;">${user.full_name}</div>
                            <small class="text-muted" style="font-size: 0.75rem;">
                                ${isWorkingMode ? 'Đang làm việc' : 'Khách hàng'}
                            </small>
                        </div>
                        <i class="bi bi-chevron-down text-muted small ms-1"></i>
                    </button>
                    
                    <ul class="dropdown-menu dropdown-menu-end custom-dropdown-menu">
                        <!-- Link đến trang Profile -->
                        <li>
                            <a class="dropdown-item custom-dropdown-item" href="/profile">
                                <i class="bi bi-person-vcard fs-5"></i> Hồ sơ cá nhân
                            </a>
                        </li>
                        
                        <!-- Nút chuyển vai trò (Chỉ hiện nếu là nhân viên) -->
                        ${isStaffUser ? `
                        <li>
                            <button class="dropdown-item custom-dropdown-item" id="btnSwitchMode">
                                <i class="bi ${isWorkingMode ? 'bi-cart-fill' : 'bi-briefcase-fill'} fs-5 text-primary"></i> 
                                ${isWorkingMode ? 'Về mua sắm' : 'Vào làm việc'}
                            </button>
                        </li>
                        ` : ''}
                        
                        <li><hr class="dropdown-divider"></li>
                        
                        <!-- Nút đăng xuất -->
                        <li>
                            <button class="dropdown-item custom-dropdown-item text-danger" id="btnLogout">
                                <i class="bi bi-box-arrow-right fs-5"></i> Đăng xuất
                            </button>
                        </li>
                    </ul>
                </div>
            `;
            
            slots.forEach(slot => {
                slot.innerHTML = html;
                
                // Gán sự kiện click
                const btnSwitch = slot.querySelector('#btnSwitchMode');
                const btnLogout = slot.querySelector('#btnLogout');
                
                if(btnSwitch) btnSwitch.onclick = switchRole;
                if(btnLogout) btnLogout.onclick = logout;
            });
        } else {
            // Chưa đăng nhập
            slots.forEach(slot => {
                slot.innerHTML = `<a class="login-btn" href="/login"><i class="bi bi-person-circle"></i> Đăng nhập</a>`;
            });
        }
        updateNavbarByRole();
    };

    // --- INIT ---
    document.addEventListener('DOMContentLoaded', renderAuth);
    window.addEventListener('brew:userchange', renderAuth);

    // Export global
    window.BrewAuth = { getUser, logout };
})();