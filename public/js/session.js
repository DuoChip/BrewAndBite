const BrewAuth = (() => {
    const STORAGE_KEY = 'brew_user';

    const getUser = () => {
        try {
            const raw = localStorage.getItem(STORAGE_KEY);
            return raw ? JSON.parse(raw) : null;
        } catch (err) {
            console.warn('Cannot parse user session', err);
            return null;
        }
    };

    const setUser = (user) => {
        if (user) {
            localStorage.setItem(STORAGE_KEY, JSON.stringify(user));
        } else {
            localStorage.removeItem(STORAGE_KEY);
        }
        window.dispatchEvent(new CustomEvent('brew:userchange', { detail: user || null }));
    };

    const clearUser = () => setUser(null);

    const renderNav = () => {
        const user = getUser();
        document.querySelectorAll('[data-nav-user]').forEach((link) => {
            if (user) {
                link.textContent = `👤 ${user.full_name || 'Tài khoản'}`;
                link.setAttribute('href', '#');
                link.classList.add('logged-in');
            } else {
                link.textContent = 'Đăng nhập';
                link.setAttribute('href', '/login');
                link.classList.remove('logged-in');
            }
        });

        document.querySelectorAll('[data-logout-btn]').forEach((btn) => {
            if (user) {
                btn.classList.remove('d-none');
                btn.onclick = () => {
                    clearUser();
                    window.location.href = '/';
                };
            } else {
                btn.classList.add('d-none');
                btn.onclick = null;
            }
        });
    };

    window.addEventListener('brew:userchange', renderNav);
    document.addEventListener('DOMContentLoaded', renderNav);

    return { getUser, setUser, clearUser };
})();

window.BrewAuth = BrewAuth;

