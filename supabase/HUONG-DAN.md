# Cài đăng nhập cho Caitlin

1. Tạo project ở supabase.com.
2. SQL Editor: dán toàn bộ `setup.sql` rồi bấm Run.
3. Authentication > URL Configuration: đặt Site URL và Redirect URL là địa chỉ trang `login.html`.
4. Project Settings > API: chép Project URL và khoá anon/publishable vào `config.js`.

## Quản lý
- Nâng VIP: Table Editor > `profiles` > đổi `role` thành `vip`.
- Khoá game cho VIP: bảng `games` > đổi `min_role` thành `vip`.
- Thêm game mới: thêm vào `APPS` trong `index.html` VÀ thêm 1 dòng cùng url vào bảng `games`.

## Giới hạn
Các game là trang công khai riêng. Ai có sẵn link vẫn mở thẳng được.
Muốn chặn hẳn thì từng game cũng phải kiểm tra đăng nhập, và mã nguồn không nên để công khai.
