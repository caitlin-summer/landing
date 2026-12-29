/* Phần chủ sửa trang (lưu ở bảng app_edits) + nhãn VIP.
   Danh sách APPS trong index.html là bản gốc; chỉ những gì chủ đổi mới được lưu trên Supabase.
   Nút sửa chỉ hiện với chủ, còn quyền ghi do Supabase (RLS) kiểm tra. */
(function () {
  const BASE = APPS.map(a => Object.assign({}, a, { key: a.url }));
  const TYPES = GROUPS.flatMap(g => g.types);
  const $ = id => document.getElementById(id);
  let state = { edits: [], allowed: new Set(), vips: new Set(), role: "" };
  const isUrl = u => /^https?:\/\/[^\s"'<>]+$/i.test(u || "");

  const TL = window.TLEdit = { editing: false, reload: null, load(s) { state = s; paint(); } };

  function merged() {
    const byKey = new Map(state.edits.map(e => [e.key, e]));
    const list = BASE.map(b => {
      const e = byKey.get(b.key);
      return Object.assign({}, b, e && e.data, { key: b.key, hidden: !!(e && e.hidden), base: b });
    });
    const known = new Set(BASE.map(b => b.key));
    state.edits.forEach(e => {
      if (known.has(e.key) || !e.data || !e.data.added) return;
      list.push(Object.assign({ desc: "", keywords: "", color: "yellow", url: e.key }, e.data, { key: e.key, hidden: e.hidden }));
    });
    return list.filter(a => a.title && isUrl(a.url));
  }

  function paint() {
    const owner = state.role === "owner";
    if (!owner) TL.editing = false;
    const list = merged().filter(a => TL.editing || !a.hidden);
    list.forEach(a => { a.locked = !state.allowed.has(a.url); a.vip = state.vips.has(a.url); });
    APPS.splice(0, APPS.length, ...list);
    $("editbar").hidden = !owner;
    $("editToggle").textContent = TL.editing ? "Xong" : "✏️ Sửa trang";
    $("editToggle").setAttribute("aria-pressed", String(TL.editing));
    $("addApp").hidden = $("editHint").hidden = !TL.editing;
    document.body.classList.toggle("editing", TL.editing);
    render();
  }

  /* ---------- Hộp sửa ---------- */
  const dlg = document.createElement("dialog");
  dlg.className = "sheet editor";
  dlg.innerHTML = `<form novalidate>
    <button type="button" class="x" data-act="cancel" aria-label="Đóng">✕</button>
    <h2></h2>
    <label class="pic"><span class="frame"></span><small>Đổi ảnh bìa</small><input name="file" type="file" accept="image/*"></label>
    <label class="field"><span>Tên app</span><input name="title" maxlength="80" autocomplete="off"></label>
    <label class="field"><span>Link</span><input name="url" type="url" placeholder="https://..." maxlength="500"></label>
    <fieldset><legend>Mục</legend><div class="chips">${TYPES.map(t => `<label><input type="radio" name="type" value="${esc(t)}"><span>${esc(t)}</span></label>`).join("")}</div></fieldset>
    <label class="field"><span>Mô tả ngắn (để tìm kiếm)</span><input name="desc" maxlength="200" autocomplete="off"></label>
    <label class="switch">👑 Chỉ VIP mới vào được<input name="vip" type="checkbox" role="switch"></label>
    <p class="msg" role="alert"></p>
    <button type="submit" class="btn main-btn save">Lưu thay đổi</button>
    <div class="more">
      <button type="button" data-act="hide"></button>
      <button type="button" data-act="reset">Về bản gốc</button>
      <button type="button" class="danger" data-act="delete">Xoá hẳn</button>
    </div>
  </form>`;
  document.body.appendChild(dlg);
  const form = dlg.querySelector("form"), f = form.elements, msg = dlg.querySelector(".msg");
  const btn = act => dlg.querySelector(`[data-act="${act}"]`);
  let cur = null, busy = false;
  const frame = dlg.querySelector(".frame");
  const preview = src => { frame.innerHTML = src ? `<img src="${esc(src)}" alt="">` : "＋"; };
  f.file.addEventListener("change", async () => {
    if (!f.file.files[0]) return;
    try { preview(await readImage(f.file.files[0])); msg.textContent = ""; }
    catch (e) { msg.textContent = e.message; }
  });

  function open(a) {
    cur = a;
    form.reset();
    msg.textContent = "";
    dlg.querySelector("h2").textContent = a ? "Sửa app" : "Thêm app";
    f.title.value = a ? a.title.trim() : "";
    f.url.value = a ? a.url : "";
    f.type.value = a ? a.type : (GROUPS.find(g => g.name === curGroup) || GROUPS[0]).types[0];
    f.desc.value = a ? a.desc || "" : "";
    f.vip.checked = !!(a && a.vip);
    preview(a && a.img);
    btn("hide").hidden = !a;
    btn("hide").textContent = a && a.hidden ? "Hiện lại" : "Ẩn khỏi trang";
    btn("reset").hidden = !(a && a.base && state.edits.some(e => e.key === a.key));
    btn("delete").hidden = !(a && !a.base);
    dlg.showModal();
    dlg.scrollTop = 0;
  }

  /* Cắt ảnh thành hình vuông 480px rồi nén lại cho nhẹ */
  function readImage(file) {
    return new Promise((res, rej) => {
      const url = URL.createObjectURL(file), img = new Image();
      img.onload = () => {
        const s = Math.min(img.width, img.height), c = document.createElement("canvas");
        c.width = c.height = 480;
        const x = c.getContext("2d");
        x.fillStyle = "#fff"; x.fillRect(0, 0, 480, 480);
        x.drawImage(img, (img.width - s) / 2, (img.height - s) / 2, s, s, 0, 0, 480, 480);
        URL.revokeObjectURL(url);
        res(c.toDataURL("image/jpeg", .8));
      };
      img.onerror = () => { URL.revokeObjectURL(url); rej(new Error("Không đọc được ảnh này.")); };
      img.src = url;
    });
  }

  const check = r => { if (r.error) throw r.error; return r; };

  async function run(job) {
    if (busy) return;
    busy = true; msg.textContent = "";
    try { await job(); dlg.close(); await TL.reload(); }
    catch (e) { msg.textContent = "Chưa lưu được: " + (e.message || e); }
    busy = false;
  }

  const oldData = () => ((cur && state.edits.find(e => e.key === cur.key)) || {}).data || {};

  form.addEventListener("submit", e => {
    e.preventDefault();
    const title = f.title.value.trim(), url = f.url.value.trim();
    if (!title) return (msg.textContent = "Bạn chưa nhập tên app.");
    if (!isUrl(url)) return (msg.textContent = "Link phải bắt đầu bằng https://");
    const key = cur ? cur.key : url;
    if (merged().some(a => a.key !== key && (a.url === url || a.key === url))) return (msg.textContent = "Link này đã có trên trang.");
    run(async () => {
      const all = { title, url, type: f.type.value, desc: f.desc.value.trim() };
      if (f.file.files[0]) all.img = await readImage(f.file.files[0]);
      else if (oldData().img) all.img = oldData().img;
      let data = all;
      if (cur && cur.base) {                           // app gốc: chỉ lưu chỗ khác bản gốc
        data = {};
        for (const k in all) if (all[k] !== String(cur.base[k] || "").trim() ) data[k] = all[k];
      } else data.added = true;
      check(await sb.from("games").upsert({ url, min_role: f.vip.checked ? "vip" : "free" }));
      check(await sb.from("app_edits").upsert({ key, data, hidden: !!(cur && cur.hidden), updated_at: new Date().toISOString() }));
    });
  });

  dlg.addEventListener("click", e => {
    if (e.target === dlg) return dlg.close();
    const b = e.target.closest("[data-act]");
    if (!b) return;
    const act = b.dataset.act;
    if (act === "cancel") return dlg.close();
    if (act === "hide") run(async () => {
      check(await sb.from("app_edits").upsert({ key: cur.key, data: oldData(), hidden: !cur.hidden, updated_at: new Date().toISOString() }));
    });
    if (act === "reset" && confirm("Trả app này về tên, link, ảnh gốc?")) run(async () => {
      check(await sb.from("app_edits").delete().eq("key", cur.key));
    });
    if (act === "delete" && confirm(`Xoá hẳn "${cur.title}"?`)) run(async () => {
      check(await sb.from("app_edits").delete().eq("key", cur.key));
      check(await sb.from("games").delete().eq("url", cur.url));
    });
  });

  $("editToggle").addEventListener("click", () => { TL.editing = !TL.editing; paint(); });
  $("addApp").addEventListener("click", () => open(null));
  function pick(e) {
    const card = TL.editing && e.target.closest("a.card");
    if (!card) return;
    e.preventDefault();
    const a = APPS.find(x => x.key === card.dataset.key);
    if (a && !dlg.open) open(a);
  }
  $("grid").addEventListener("click", pick);
  $("grid").addEventListener("auxclick", pick);
})();
