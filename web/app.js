// Shared frontend API helper for BalKadam Website + User Portal + RBAC Admin
// Automatically uses the same origin when served by NestJS / Nginx on AWS.
window.BS = (() => {
  const API_BASE =
    window.location.protocol === 'file:' ? 'http://localhost:3000' : window.location.origin;

  function getToken() {
    return localStorage.getItem('bs_auth_token') || '';
  }

  function setSession(data) {
    if (data.authToken) localStorage.setItem('bs_auth_token', data.authToken);
    if (data.user) localStorage.setItem('bs_user', JSON.stringify(data.user));
  }

  function getUser() {
    try {
      return JSON.parse(localStorage.getItem('bs_user') || 'null');
    } catch {
      return null;
    }
  }

  function logout(redirect = 'login.html') {
    localStorage.removeItem('bs_auth_token');
    localStorage.removeItem('bs_user');
    if (redirect) window.location.href = redirect;
  }

  async function api(path, options = {}) {
    const token = getToken();
    const headers = {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
      ...(options.headers || {}),
    };
    const res = await fetch(`${API_BASE}${path}`, { ...options, headers });
    const text = await res.text();
    let json = {};
    try {
      json = text ? JSON.parse(text) : {};
    } catch {
      json = { raw: text };
    }
    if (!res.ok) {
      const msg = Array.isArray(json.message)
        ? json.message.join(', ')
        : json.message || `Request failed (${res.status})`;
      throw new Error(msg);
    }
    return json;
  }

  function showMsg(el, text, isError = false) {
    if (!el) return;
    el.className = `msg ${isError ? 'err' : 'ok'}`;
    el.textContent = text;
  }

  function esc(str) {
    return String(str ?? '').replace(/[&<>"']/g, (ch) => ({
      '&': '&amp;',
      '<': '&lt;',
      '>': '&gt;',
      '"': '&quot;',
      "'": '&#39;',
    }[ch]));
  }

  return { API_BASE, getToken, setSession, getUser, logout, api, showMsg, esc };
})();
