/* Cổng của trang chính: mọi game đều miễn phí, đăng nhập chỉ để hiện tài khoản và cho chủ sửa trang */
(function () {
  const toLogin = () => location.replace("login.html");
  if (!window.sb) return toLogin();

  const $ = id => document.getElementById(id);
  let signedIn = false;

  async function load() {
    const { data: { user } } = await sb.auth.getUser();          // null = khách
    signedIn = !!user;
    const [me, edits] = await Promise.all([
      user ? sb.from("profiles").select("role").eq("id", user.id).single() : { data: null },
      sb.from("app_edits").select("key,data,hidden")
    ]);
    const role = me.data && me.data.role === "owner" ? "owner" : "";
    TLEdit.load({ edits: edits.data || [], role });            // áp phần chủ sửa
    showProfile(user, role);
    render();
    document.documentElement.classList.remove("locked");
  }

  /* Góc tài khoản: tên, gmail, hạng thành viên */
  function showProfile(user, role) {
    const meta = (user && user.user_metadata) || {};
    const email = (user && user.email) || "";
    const name = meta.full_name || meta.name || email.split("@")[0] || "Khách";
    $("meName").textContent = signedIn ? name : "Đăng nhập";
    $("meAva").textContent = $("pAva").textContent = (signedIn && [...name][0] || "?").toUpperCase();
    $("meBadge").hidden = role !== "owner";
    $("meBadge").textContent = role === "owner" ? "CHỦ" : "";
    $("meBadge").className = "badge-owner";
    $("pName").textContent = name;
    $("pEmail").textContent = email || "Bạn đang dùng với tư cách khách";
    $("who").textContent = role === "owner" ? "👑 Chủ trang" : signedIn ? "Thành viên" : "Tài khoản khách";
    $("logout").textContent = signedIn ? "Đăng xuất" : "Đăng nhập";
  }
  $("me").addEventListener("click", () => $("profile").showModal());
  $("profile").addEventListener("click", e => { if (e.target === $("profile") || e.target.closest("[data-close]")) $("profile").close(); });

  document.getElementById("logout").addEventListener("click", async () => {
    if (!signedIn) { location.href = "login.html"; return; }
    document.documentElement.classList.add("locked");
    await sb.auth.signOut({ scope: "local" });
    toLogin();
  });
  sb.auth.onAuthStateChange(ev => { if (ev === "SIGNED_OUT") toLogin(); });   // đăng xuất ở tab khác
  window.addEventListener("pageshow", e => { if (e.persisted) load(); });     // bấm nút Quay lại
  TLEdit.reload = load;
  load().catch(toLogin);
})();
