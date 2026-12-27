/* Kết nối Supabase dùng chung cho index.html và login.html */
(function () {
  const c = window.CAITLIN_SUPABASE || {};
  window.sb = c.url && c.anonKey && window.supabase ? window.supabase.createClient(c.url, c.anonKey) : null;
})();
