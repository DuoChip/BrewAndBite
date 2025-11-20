(() => {
    const style = document.createElement('style');
    style.textContent = `
        .auth-actions {
            display: flex;
            align-items: center;
            gap: 0.75rem;
        }
        .auth-actions .login-btn {
            display: inline-flex;
            align-items: center;
            gap: 0.4rem;
            padding: 0.5rem 1.25rem;
            border-radius: 999px;
            font-weight: 600;
            text-decoration: none;
        }
        .auth-user {
            display: flex;
            align-items: center;
            gap: 0.65rem;
            background: rgba(255,255,255,0.8);
            border-radius: 999px;
            padding: 0.35rem 0.85rem;
        }
        .auth-user .auth-avatar {
            width: 36px;
            height: 36px;
            border-radius: 50%;
            background: #fff;
            color: #6c3a1f;
            font-weight: 600;
            display: flex;
            align-items: center;
            justify-content: center;
            text-transform: uppercase;
        }
        .auth-user .auth-meta {
            line-height: 1.1;
        }
        .auth-user .auth-meta small {
            font-size: 0.7rem;
            color: #6c6c6c;
            display: block;
        }
        .auth-user .logout-btn {
            border: none;
            background: transparent;
            color: #6c3a1f;
            font-weight: 600;
            display: inline-flex;
            align-items: center;
            gap: 0.35rem;
            cursor: pointer;
            padding: 0.25rem 0.5rem;
        }
        .auth-user .logout-btn:hover {
            color: #d9480f;
        }
    `;
    document.head.appendChild(style);

    let cachedUser;
    const getUser = () => {
        if (cachedUser === undefined) {
            const raw = localStorage.getItem('brew_user');
            if (!raw) {
                cachedUser = null;
            } else {
                try {
                    cachedUser = JSON.parse(raw);
                } catch (err) {
                    cachedUser = null;
                }
            }
        }
        return cachedUser;
    };

    const logout = () => {
        // Xóa tất cả dữ liệu liên quan đến user
        localStorage.removeItem('brew_user');
        cachedUser = null;
        
        // Dispatch event để các module khác biết user đã logout
        window.dispatchEvent(new CustomEvent('brew:logout', { 
            detail: { timestamp: Date.now() } 
        }));
        
        // Reload trang để clear tất cả state
        window.location.href = '/login';
    };

    const renderAuth = () => {
        const slots = document.querySelectorAll('.auth-actions');
        if (!slots.length) return;
        const user = getUser();
        let html = '';
        if (user) {
            const initials = (user.full_name || '')
                .split(' ')
                .filter(Boolean)
                .map(part => part.charAt(0))
                .slice(0, 2)
                .join('')
                .toUpperCase() || 'BB';
            html = `
                <div class="auth-user">
                    <!--<div class="auth-avatar">${initials}</div>-->
                    <div class="auth-meta">
                        <small>Xin chào</small>
                        <strong>${user.full_name || 'Khách'}</strong>
                    </div>
                    <button class="logout-btn" type="button">
                        <i class="bi bi-box-arrow-right"></i><span>Thoát</span>
                    </button>
                </div>
            `;
        } else {
            html = `<a class="login-btn" href="/login"><i class="bi bi-person-circle"></i> Đăng nhập</a>`;
        }
        slots.forEach(slot => {
            slot.innerHTML = html;
        });

        document.querySelectorAll('.auth-user .logout-btn').forEach(btn => {
            btn.addEventListener('click', logout);
        });
    };

    document.addEventListener('DOMContentLoaded', renderAuth);

    window.BrewAuth = {
        getUser,
        logout,
        refresh: () => {
            cachedUser = null;
            renderAuth();
        }
    };
})();

