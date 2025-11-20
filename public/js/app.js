// =============================================
// File: app.js
// Mô tả: JavaScript chung cho ứng dụng
// =============================================

// Hàm hiển thị thông báo
function showAlert(message, type = 'info', duration = 5000) {
    const alertContainer = document.getElementById('alertContainer');
    if (!alertContainer) return;

    const alertId = 'alert-' + Date.now();
    const alertHTML = `
        <div id="${alertId}" class="alert alert-${type} alert-dismissible fade show" role="alert">
            ${message}
            <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
        </div>
    `;
    
    alertContainer.innerHTML = alertHTML;
    
    // Tự động đóng sau duration
    if (duration > 0) {
        setTimeout(() => {
            const alertElement = document.getElementById(alertId);
            if (alertElement) {
                const bsAlert = new bootstrap.Alert(alertElement);
                bsAlert.close();
            }
        }, duration);
    }
}

// Hàm format số tiền
function formatCurrency(amount) {
    return new Intl.NumberFormat('vi-VN', {
        style: 'currency',
        currency: 'VND'
    }).format(amount);
}

// Hàm format ngày tháng
function formatDate(dateString) {
    if (!dateString) return '';
    const date = new Date(dateString);
    return date.toLocaleDateString('vi-VN', {
        year: 'numeric',
        month: '2-digit',
        day: '2-digit',
        hour: '2-digit',
        minute: '2-digit'
    });
}

// Hàm xử lý lỗi từ API
function handleApiError(error) {
    console.error('API Error:', error);
    
    // Nếu là object error từ API response
    if (error && typeof error === 'object') {
        if (error.message) {
            return error.message;
        }
        if (error.error) {
            return error.error;
        }
        if (error.details) {
            return error.details;
        }
    }
    
    // Nếu là string
    if (typeof error === 'string') {
        return error;
    }
    
    return 'Đã xảy ra lỗi không xác định';
}

// Hàm gọi API
async function callAPI(url, method = 'GET', data = null) {
    try {
        const options = {
            method: method,
            headers: {
                'Content-Type': 'application/json'
            }
        };

        if (data && method !== 'GET') {
            options.body = JSON.stringify(data);
        }

        const response = await fetch(url, options);
        
        // Kiểm tra nếu response không phải JSON
        const contentType = response.headers.get('content-type');
        if (!contentType || !contentType.includes('application/json')) {
            throw new Error(`Server trả về lỗi: ${response.status} ${response.statusText}`);
        }
        
        const result = await response.json();

        if (!response.ok || (result.success === false)) {
            throw result;
        }

        // Tự động trả về data nếu API trả về format { success: true, data: ... }
        if (result.success !== undefined && result.data !== undefined) {
            return result.data;
        }
        
        // Nếu là object có success nhưng không có data (ví dụ: POST/PUT response)
        if (result.success !== undefined) {
            return result;
        }

        // Trả về toàn bộ result nếu không có format chuẩn
        return result;
    } catch (error) {
        console.error('callAPI Error:', error);
        throw error;
    }
}

// Hàm validate form
function validateForm(formId) {
    const form = document.getElementById(formId);
    if (!form) return false;

    if (!form.checkValidity()) {
        form.classList.add('was-validated');
        return false;
    }

    return true;
}

// Hàm reset form
function resetForm(formId) {
    const form = document.getElementById(formId);
    if (form) {
        form.reset();
        form.classList.remove('was-validated');
    }
}

