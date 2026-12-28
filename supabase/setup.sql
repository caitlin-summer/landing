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
  ('https://bounce-words.vercel.app/', 'vip'),
  ('https://turn-cards.netlify.app/', 'vip'),
  ('https://dapthu.netlify.app/', 'free'),
  ('https://collect-eggs.netlify.app/', 'vip'),
  ('https://gaptrung.vercel.app/', 'vip'),
  ('https://word-slice-omega.vercel.app/', 'free'),
  ('https://cabeo.vercel.app/', 'vip'),
  ('https://cauca.netlify.app/', 'vip'),
  ('https://caitlin-summer.github.io/tim-hinh-giong-nhau/', 'vip'),
  ('https://caitlin-summer.github.io/pikachu/', 'vip'),
  ('https://caitlin-summer.github.io/shooting-monster/', 'vip'),
  ('https://caitlin-summer.github.io/ban-trung-khung-long/', 'free'),
  ('https://caitlin-summer.github.io/ban-vit/', 'vip'),
  ('https://caitlin-summer.github.io/bus-party/', 'vip'),
  ('https://caitlin-summer.github.io/ke-hang/', 'free'),
  ('https://caitlin-summer.github.io/tim-diem-khac/', 'vip'),
  ('https://caitlin-summer.github.io/hung-la/', 'vip'),
  ('https://caitlin-summer.github.io/san-ga/', 'free'),
  ('https://caitlin-summer.github.io/dino/', 'vip'),
  ('https://caitlin-summer.github.io/snake/', 'vip'),
  ('https://caitlin-summer.github.io/disco/', 'vip'),
  ('https://caitlin-summer.github.io/water-sort/', 'free'),
  ('https://caitlin-summer.github.io/Xep-hinh/', 'free'),
  ('https://caitlin-summer.github.io/thao-nha/', 'vip'),
  ('https://caitlin-summer.github.io/Go-day/', 'vip'),
  ('https://caitlin-summer.github.io/Sort/', 'vip'),
  ('https://caitlin-summer.github.io/Clone-candy/', 'vip'),
  ('https://caitlin-summer.github.io/Dua-xe/', 'vip'),
  ('https://caitlin-summer.github.io/Xep-qua/', 'vip'),
  ('https://caitlin-summer.github.io/merge/', 'free'),
  ('https://caitlin-summer.github.io/farm/', 'vip'),
  ('https://caitlin-summer.github.io/un-in/', 'vip'),
  ('https://caitlin-summer.github.io/xay-thap/', 'vip'),
  ('https://checkvocab.netlify.app/', 'vip'),
  ('https://colour-by-numbers.vercel.app/', 'vip'),
  ('https://write-worksheet.vercel.app/', 'free'),
  ('https://duabi.netlify.app/', 'vip'),
  ('https://caitlin-summer.github.io/cho-duoi/', 'free'),
  ('https://caitlin-summer.github.io/duoi-cuu/', 'vip'),
  ('https://caitlin-summer.github.io/hai-qua/', 'vip'),
  ('https://aiwritepro-bt86ffhi.manus.space/', 'vip'),
  ('https://caitlin-summer.github.io/vi-tien/', 'vip'),
  ('https://caitlin-summer.github.io/tap-noi/', 'free');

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
  when url in ('https://caitlin-summer.github.io/merge/','https://write-worksheet.vercel.app/') then 'vip' else 'free' end
where url in ('https://turn-cards.netlify.app/','https://collect-eggs.netlify.app/','https://caitlin-summer.github.io/hung-la/',
  'https://caitlin-summer.github.io/dino/','https://caitlin-summer.github.io/disco/','https://caitlin-summer.github.io/snake/',
  'https://caitlin-summer.github.io/Go-day/','https://caitlin-summer.github.io/Sort/','https://caitlin-summer.github.io/hai-qua/',
  'https://checkvocab.netlify.app/','https://caitlin-summer.github.io/merge/','https://write-worksheet.vercel.app/');

update public.games set min_role='free' where url='https://aiwritepro-bt86ffhi.manus.space/';
