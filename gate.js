/* Cổng của trang chính: khách chơi game free, đăng nhập rồi thì thêm game đúng quyền */
(function () {
  const toLogin = () => location.replace("login.html");
  if (!window.sb) return toLogin();

  const box = document.getElementById("account");
  const ALL = APPS.slice();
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
    const [me, games] = await Promise.all([
      user ? sb.from("profiles").select("role").eq("id", user.id).single() : { data: { role: "guest" } },
      sb.rpc("my_games", { vip_code: code })
    ]);
    const failed = me.error || games.error;
    const allowed = new Set(failed ? [] : games.data);
    ALL.forEach(a => { a.locked = !allowed.has(a.url); });      // hiện đủ app, khoá app chưa có quyền
    document.getElementById("who").textContent = failed ? "Lỗi tải quyền" : (codeOk && me.data.role !== "owner" ? "VIP" : ({ owner: "Chủ", vip: "VIP", guest: "Khách" })[me.data.role] || "Miễn phí");
    box.title = user ? user.email : codeOk ? "Đang dùng mã VIP" : "Bạn đang dùng thử với tư cách khách";
    const btn = document.getElementById("logout"), label = signedIn ? "Đăng xuất" : "Đăng nhập";
    btn.title = label; btn.setAttribute("aria-label", label);
    render();
    if (failed) document.getElementById("empty").textContent = "Không tải được quyền thành viên. Hãy tải lại trang.";
    document.documentElement.classList.remove("locked");
  }

  /* Kiểm tra quyền lần nữa khi bấm vào game */
  async function play(e) {
    const card = e.target.closest("a.card");
    if (!card || card.classList.contains("locked-app")) return;   // app khoá: theo link sang trang đăng nhập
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
  load().catch(toLogin);
})();
