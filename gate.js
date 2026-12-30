/* Cổng của trang chính: khách chơi game free, đăng nhập rồi thì thêm game đúng quyền */
(function () {
  const toLogin = () => location.replace("login.html");
  if (!window.sb) return toLogin();

  const $ = id => document.getElementById(id);
  const vipCode = () => { try { return localStorage.getItem("caitlin_vip"); } catch (e) { return null; } };
  let signedIn = false;                                       // có tài khoản hoặc đã nhập mã VIP

  async function load() {
    const { data: { user } } = await sb.auth.getUser();          // null = khách
    const code = vipCode();
    let codeOk = false;
    if (code) {
      const r = await sb.rpc("is_vip_code", { vip_code: code });
      codeOk = r.data === true;
      if (r.data === false) localStorage.removeItem("caitlin_vip");   // mã đã bị đổi
    }
    signedIn = !!user || codeOk;
    const [me, games, vips, edits, cfg] = await Promise.all([
      user ? sb.from("profiles").select("role").eq("id", user.id).single() : { data: { role: "guest" } },
      sb.rpc("my_games", { vip_code: code }),
      sb.rpc("vip_games"),
      sb.from("app_edits").select("key,data,hidden"),
      sb.from("app_settings").select("free_until")
    ]);
    const failed = me.error || games.error;
    const allowed = new Set(failed ? [] : games.data);
    const role = failed ? "" : me.data.role === "owner" ? "owner" : codeOk || me.data.role === "vip" ? "vip" : me.data.role;
    // hiện đủ app (đã áp phần chủ sửa), khoá app chưa có quyền, gắn nhãn app VIP
    TLEdit.load({ edits: edits.data || [], allowed, vips: new Set(vips.data || []), role });
    showProfile(user, role, failed);
    showFree(cfg.data && cfg.data[0] && cfg.data[0].free_until);
    render();
    if (failed) document.getElementById("empty").textContent = "Không tải được quyền thành viên. Hãy tải lại trang.";
    document.documentElement.classList.remove("locked");
  }

  /* Đợt mở miễn phí: ngày hết hạn nằm trong bảng app_settings, Supabase tự khoá lại khi hết hạn */
  function showFree(until) {
    const end = until ? new Date(until) : null, on = !!end && end > new Date();
    $("freeNote").hidden = !on;
    if (on) $("freeNote").textContent = "🎉 Đang mở miễn phí tất cả đến hết " + new Date(end - 1000).toLocaleDateString("vi-VN", { timeZone: "Asia/Ho_Chi_Minh" });
  }

  /* Góc tài khoản: tên, gmail, hạng thành viên */
  function showProfile(user, role, failed) {
    const meta = (user && user.user_metadata) || {};
    const email = (user && user.email) || "";
    const name = meta.full_name || meta.name || email.split("@")[0] || (role === "vip" ? "Khách VIP" : "Khách");
    const initial = (signedIn && [...name][0] || "?").toUpperCase();
    const badge = role === "owner" ? "CHỦ" : role === "vip" ? "VIP" : "";
    $("meName").textContent = signedIn ? name : "Đăng nhập";
    $("meAva").textContent = $("pAva").textContent = initial;
    $("meBadge").hidden = !badge;
    $("meBadge").textContent = badge;
    $("meBadge").className = role === "owner" ? "badge-owner" : "badge-vip";
    $("pName").textContent = name;
    $("pEmail").textContent = email || (signedIn ? "Đang dùng mã VIP" : "Bạn đang dùng thử với tư cách khách");
    $("who").textContent = failed ? "Lỗi tải quyền" : ({ owner: "👑 Chủ trang", vip: "👑 Thành viên VIP", guest: "Tài khoản khách" })[role] || "Thành viên miễn phí";
    $("getVip").hidden = role !== "free" && role !== "guest";
    $("logout").textContent = signedIn ? "Đăng xuất" : "Đăng nhập";
  }
  $("me").addEventListener("click", () => $("profile").showModal());
  $("profile").addEventListener("click", e => { if (e.target === $("profile") || e.target.closest("[data-close]")) $("profile").close(); });

  /* Kiểm tra quyền lần nữa khi bấm vào game */
  async function play(e) {
    const card = e.target.closest("a.card");
    if (!card || TLEdit.editing || card.classList.contains("locked-app")) return;   // app khoá: theo link sang trang đăng nhập
    e.preventDefault();
    const url = card.getAttribute("href");
    const tab = window.open("", "_blank");            // mở ngay lúc bấm để điện thoại không chặn
    if (tab) tab.opener = null;
    const { data: ok, error } = await sb.rpc("can_play", { game_url: url, vip_code: vipCode() });
    if (error || ok !== true) {
      if (tab) tab.close();
      alert(error ? "Không kiểm tra được quyền, hãy thử lại." : "Tài khoản của bạn chưa có quyền dùng mục này.");
      return load();
    }
    if (tab) tab.location.replace(url); else location.href = url;
  }
  const grid = document.getElementById("grid");
  grid.addEventListener("click", play);
  grid.addEventListener("auxclick", e => { if (e.button === 1) play(e); });

  document.getElementById("logout").addEventListener("click", async () => {
    if (!signedIn) { location.href = "login.html"; return; }
    localStorage.removeItem("caitlin_vip");
    document.documentElement.classList.add("locked");
    await sb.auth.signOut({ scope: "local" });
    toLogin();
  });
  sb.auth.onAuthStateChange(ev => { if (ev === "SIGNED_OUT") toLogin(); });   // đăng xuất ở tab khác
  window.addEventListener("storage", e => { if (e.key === "caitlin_vip" && !e.newValue) toLogin(); });
  window.addEventListener("pageshow", e => { if (e.persisted) load(); });     // bấm nút Quay lại
  TLEdit.reload = load;
  load().catch(toLogin);
})();
