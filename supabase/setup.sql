-- Chạy 1 lần trong Supabase > SQL Editor

-- Quyền thành viên: 'free', 'vip' hoặc 'owner' (chủ). Người chơi chỉ được đọc, không tự sửa được.
create table public.profiles (
  id uuid primary key references auth.users on delete cascade,
  role text not null default 'free' check (role in ('free','vip','owner'))
);
alter table public.profiles enable row level security;
create policy "xem quyen cua minh" on public.profiles for select using (auth.uid() = id);

-- Email chủ tự được quyền 'owner', nhưng chỉ sau khi đã xác nhận qua thư
create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id) values (new.id) on conflict do nothing;
  if lower(new.email) = 'thuylinhpham5696@gmail.com' and new.email_confirmed_at is not null then
    update public.profiles set role = 'owner' where id = new.id;
  end if;
  return new;
end $$;
revoke execute on function public.handle_new_user() from public, anon, authenticated;
create trigger on_auth_user_created after insert or update of email, email_confirmed_at on auth.users
  for each row execute function public.handle_new_user();

-- Game nào cần hạng nào. Game không có trong bảng thì không ai thấy.
create table public.games (
  url text primary key,
  min_role text not null default 'free' check (min_role in ('free','vip'))
);
alter table public.games enable row level security;  -- chỉ đọc qua 2 hàm bên dưới

create function public.can_play(game_url text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.games g
    where g.url = game_url and (g.min_role = 'free' or exists (
      select 1 from public.profiles p where p.id = auth.uid() and p.role in ('vip','owner')))
  )
$$;

create function public.my_games() returns setof text
language sql stable security definer set search_path = '' as $$
  select url from public.games where public.can_play(url)
$$;

-- Khách (anon) cũng gọi được, nhưng chỉ nhận game free
revoke execute on function public.can_play(text), public.my_games() from public;
grant execute on function public.can_play(text), public.my_games() to anon, authenticated;

-- 11 game free chọn ngẫu nhiên, còn lại vip (đổi trong Table Editor)
insert into public.games (url, min_role) values
  ('https://teach-labo.github.io/bounce-words/', 'vip'),
  ('https://teach-labo.github.io/match/', 'vip'),
  ('https://teach-labo.github.io/dap-chuot/', 'free'),
  ('https://teach-labo.github.io/collecting-eggs/', 'vip'),
  ('https://teach-labo.github.io/dao-trung-vang/', 'vip'),
  ('https://teach-labo.github.io/ninja/', 'free'),
  ('https://teach-labo.github.io/ca-beo/', 'vip'),
  ('https://teach-labo.github.io/cau-ca/', 'vip'),
  ('https://teach-labo.github.io/tim-hinh-giong-nhau/', 'vip'),
  ('https://teach-labo.github.io/pikachu/', 'vip'),
  ('https://teach-labo.github.io/shooting-monster/', 'vip'),
  ('https://teach-labo.github.io/ban-trung-khung-long/', 'free'),
  ('https://teach-labo.github.io/ban-vit/', 'vip'),
  ('https://teach-labo.github.io/bus-party/', 'vip'),
  ('https://teach-labo.github.io/ke-hang/', 'free'),
  ('https://teach-labo.github.io/tim-diem-khac/', 'vip'),
  ('https://teach-labo.github.io/hung-la/', 'vip'),
  ('https://teach-labo.github.io/san-ga/', 'free'),
  ('https://teach-labo.github.io/dino/', 'vip'),
  ('https://teach-labo.github.io/snake/', 'vip'),
  ('https://teach-labo.github.io/disco/', 'vip'),
  ('https://teach-labo.github.io/water-sort/', 'free'),
  ('https://teach-labo.github.io/Xep-hinh/', 'free'),
  ('https://teach-labo.github.io/thao-nha/', 'vip'),
  ('https://teach-labo.github.io/Go-day/', 'vip'),
  ('https://teach-labo.github.io/Sort/', 'vip'),
  ('https://teach-labo.github.io/dap-keo/', 'vip'),
  ('https://teach-labo.github.io/Dua-xe/', 'vip'),
  ('https://teach-labo.github.io/Xep-qua/', 'vip'),
  ('https://teach-labo.github.io/merge/', 'free'),
  ('https://teach-labo.github.io/farm/', 'vip'),
  ('https://teach-labo.github.io/un-in/', 'vip'),
  ('https://teach-labo.github.io/xay-thap/', 'vip'),
  ('https://teach-labo.github.io/check-vocab/', 'vip'),
  ('https://teach-labo.github.io/colour-by-number/', 'vip'),
  ('https://teach-labo.github.io/writing-worksheet/', 'free'),
  ('https://teach-labo.github.io/dua-bi/', 'vip'),
  ('https://teach-labo.github.io/cho-duoi/', 'free'),
  ('https://teach-labo.github.io/duoi-cuu/', 'vip'),
  ('https://teach-labo.github.io/hai-qua/', 'vip'),
  ('https://teach-labo.github.io/vi-tien/', 'vip'),
  ('https://teach-labo.github.io/Phi-doi-bay/', 'vip'),
  ('https://teach-labo.github.io/tap-noi/', 'free');

-- Mã VIP dùng chung (không ghi mã thật vào file này vì repo công khai)
create table public.vip_codes (code text primary key);
alter table public.vip_codes enable row level security;
-- insert into public.vip_codes values ('ma-cua-ban');

create function public.is_vip_code(vip_code text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.vip_codes c where c.code = vip_code)
$$;

drop function public.my_games();
drop function public.can_play(text);
create function public.can_play(game_url text, vip_code text default null) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.games g
    where g.url = game_url and (g.min_role = 'free' or public.is_vip_code(vip_code) or exists (
      select 1 from public.profiles p where p.id = auth.uid() and p.role in ('vip','owner')))
  )
$$;
create function public.my_games(vip_code text default null) returns setof text
language sql stable security definer set search_path = '' as $$
  select url from public.games where public.can_play(url, vip_code)
$$;
revoke execute on function public.is_vip_code(text), public.can_play(text,text), public.my_games(text) from public;
grant execute on function public.is_vip_code(text), public.can_play(text,text), public.my_games(text) to anon, authenticated;

-- Chỉnh free/vip (28/12)
update public.games set min_role = case
  when url in ('https://teach-labo.github.io/merge/','https://teach-labo.github.io/writing-worksheet/') then 'vip' else 'free' end
where url in ('https://teach-labo.github.io/match/','https://teach-labo.github.io/collecting-eggs/','https://teach-labo.github.io/hung-la/',
  'https://teach-labo.github.io/dino/','https://teach-labo.github.io/disco/','https://teach-labo.github.io/snake/',
  'https://teach-labo.github.io/Go-day/','https://teach-labo.github.io/Sort/','https://teach-labo.github.io/hai-qua/',
  'https://teach-labo.github.io/check-vocab/','https://teach-labo.github.io/merge/','https://teach-labo.github.io/writing-worksheet/');


-- Chủ sửa trang (tên, link, ảnh, ẩn/thêm app) và nhãn VIP. Đã chạy trên Supabase: migration owner_page_edits
create table public.app_edits (
  key text primary key check (key ~* '^https?://'),
  data jsonb not null default '{}' check (jsonb_typeof(data) = 'object' and pg_column_size(data) < 300000),
  hidden boolean not null default false,
  updated_at timestamptz not null default now()
);
alter table public.app_edits enable row level security;
revoke all on public.app_edits from anon, authenticated;
grant select on public.app_edits to anon, authenticated;
grant insert, update, delete on public.app_edits to authenticated;
create policy "ai cung xem" on public.app_edits for select to anon, authenticated using (true);
create policy "chu them" on public.app_edits for insert to authenticated
  with check (exists (select 1 from public.profiles p where p.id = (select auth.uid()) and p.role = 'owner'));
create policy "chu sua" on public.app_edits for update to authenticated
  using (exists (select 1 from public.profiles p where p.id = (select auth.uid()) and p.role = 'owner'))
  with check (exists (select 1 from public.profiles p where p.id = (select auth.uid()) and p.role = 'owner'));
create policy "chu xoa" on public.app_edits for delete to authenticated
  using (exists (select 1 from public.profiles p where p.id = (select auth.uid()) and p.role = 'owner'));
create policy "chu quan ly game" on public.games for all to authenticated
  using (exists (select 1 from public.profiles p where p.id = (select auth.uid()) and p.role = 'owner'))
  with check (exists (select 1 from public.profiles p where p.id = (select auth.uid()) and p.role = 'owner'));
create function public.vip_games() returns setof text
language sql stable security definer set search_path = '' as $$
  select url from public.games where min_role = 'vip'
$$;
revoke execute on function public.vip_games() from public;
grant execute on function public.vip_games() to anon, authenticated;

-- Đợt mở miễn phí tất cả. Đã chạy trên Supabase: migration free_period.
-- Đổi ngày: update public.app_settings set free_until = '2027-03-01 00:00:00+07';  (để null là khoá VIP lại ngay)
create table public.app_settings (
  id boolean primary key default true check (id),
  free_until timestamptz
);
alter table public.app_settings enable row level security;
revoke all on public.app_settings from anon, authenticated;
grant select on public.app_settings to anon, authenticated;
grant update on public.app_settings to authenticated;
create policy "ai cung xem" on public.app_settings for select to anon, authenticated using (true);
create policy "chu sua" on public.app_settings for update to authenticated
  using (exists (select 1 from public.profiles p where p.id = (select auth.uid()) and p.role = 'owner'))
  with check (exists (select 1 from public.profiles p where p.id = (select auth.uid()) and p.role = 'owner'));
insert into public.app_settings (free_until) values ('2027-02-01 00:00:00+07');
create or replace function public.can_play(game_url text, vip_code text default null)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.games g
    where g.url = game_url and (g.min_role = 'free'
      or exists (select 1 from public.app_settings s where s.free_until > now())
      or public.is_vip_code(vip_code) or exists (
      select 1 from public.profiles p where p.id = auth.uid() and p.role in ('vip','owner')))
  )
$$;
