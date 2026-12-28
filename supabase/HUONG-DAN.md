# Cài đăng nhập cho Caitlin

Project `caitlin` (Singapore) đã tạo, đã chạy `setup.sql`, `config.js` đã điền.

Còn phải làm trên Dashboard:
1. Authentication > URL Configuration: Site URL và Redirect URL = `https://caitlin-summer.github.io/teach-lab/login.html`.
2. Giữ bật "Confirm email" (quyền chủ dựa vào việc xác nhận thư).
3. Muốn người khác đăng ký được: cài SMTP riêng ở Authentication > Emails.

## Quản lý
- Đổi mã VIP: Table Editor > `vip_codes` > sửa `code`.
- Nâng VIP: Table Editor > `profiles` > đổi `role` thành `vip`.
- Khoá game cho VIP: bảng `games` > đổi `min_role` thành `vip`.
- Thêm game mới: thêm vào `APPS` trong `index.html` VÀ thêm 1 dòng cùng url vào bảng `games`.

## Giới hạn
Các game là trang công khai riêng. Ai có sẵn link vẫn mở thẳng được.
Muốn chặn hẳn thì từng game cũng phải kiểm tra đăng nhập, và mã nguồn không nên để công khai.
