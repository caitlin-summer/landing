-- Chạy 1 lần trong Supabase > SQL Editor

-- Quyền thành viên: 'free' hoặc 'vip'. Người chơi chỉ được đọc, không tự sửa được.
create table public.profiles (
  id uuid primary key references auth.users on delete cascade,
  role text not null default 'free' check (role in ('free','vip'))
);
alter table public.profiles enable row level security;
create policy "xem quyen cua minh" on public.profiles for select using (auth.uid() = id);

create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id) values (new.id);
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();
insert into public.profiles (id) select id from auth.users on conflict do nothing;

-- Game nào cần hạng nào. Game không có trong bảng thì không ai thấy.
create table public.games (
  url text primary key,
  min_role text not null default 'free' check (min_role in ('free','vip'))
);
alter table public.games enable row level security;  -- chỉ đọc qua 2 hàm bên dưới

create function public.can_play(game_url text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.games g join public.profiles p on p.id = auth.uid()
    where g.url = game_url and (g.min_role = 'free' or p.role = 'vip')
  )
$$;

create function public.my_games() returns setof text
language sql stable security definer set search_path = '' as $$
  select url from public.games where public.can_play(url)
$$;

revoke execute on function public.can_play(text), public.my_games() from public, anon;
grant execute on function public.can_play(text), public.my_games() to authenticated;

-- Đổi 'free' thành 'vip' cho game trả phí (sửa ở đây hoặc trong Table Editor)
insert into public.games (url, min_role) values
  ('https://bounce-words.vercel.app/', 'free'),
  ('https://turn-cards.netlify.app/', 'free'),
  ('https://dapthu.netlify.app/', 'free'),
  ('https://collect-eggs.netlify.app/', 'free'),
  ('https://gaptrung.vercel.app/', 'free'),
  ('https://word-slice-omega.vercel.app/', 'free'),
  ('https://cabeo.vercel.app/', 'free'),
  ('https://cauca.netlify.app/', 'free'),
  ('https://caitlin-summer.github.io/tim-hinh-giong-nhau/', 'free'),
  ('https://caitlin-summer.github.io/pikachu/', 'free'),
  ('https://caitlin-summer.github.io/shooting-monster/', 'free'),
  ('https://caitlin-summer.github.io/ban-trung-khung-long/', 'free'),
  ('https://caitlin-summer.github.io/ban-vit/', 'free'),
  ('https://caitlin-summer.github.io/bus-party/', 'free'),
  ('https://caitlin-summer.github.io/ke-hang/', 'free'),
  ('https://caitlin-summer.github.io/tim-diem-khac/', 'free'),
  ('https://caitlin-summer.github.io/hung-la/', 'free'),
  ('https://caitlin-summer.github.io/san-ga/', 'free'),
  ('https://caitlin-summer.github.io/dino/', 'free'),
  ('https://caitlin-summer.github.io/snake/', 'free'),
  ('https://caitlin-summer.github.io/disco/', 'free'),
  ('https://caitlin-summer.github.io/water-sort/', 'free'),
  ('https://caitlin-summer.github.io/Xep-hinh/', 'free'),
  ('https://caitlin-summer.github.io/thao-nha/', 'free'),
  ('https://caitlin-summer.github.io/Go-day/', 'free'),
  ('https://caitlin-summer.github.io/Sort/', 'free'),
  ('https://caitlin-summer.github.io/Clone-candy/', 'free'),
  ('https://caitlin-summer.github.io/Dua-xe/', 'free'),
  ('https://caitlin-summer.github.io/Xep-qua/', 'free'),
  ('https://caitlin-summer.github.io/merge/', 'free'),
  ('https://caitlin-summer.github.io/farm/', 'free'),
  ('https://caitlin-summer.github.io/un-in/', 'free'),
  ('https://caitlin-summer.github.io/xay-thap/', 'free'),
  ('https://checkvocab.netlify.app/', 'free'),
  ('https://colour-by-numbers.vercel.app/', 'free'),
  ('https://write-worksheet.vercel.app/', 'free'),
  ('https://duabi.netlify.app/', 'free'),
  ('https://caitlin-summer.github.io/cho-duoi/', 'free'),
  ('https://caitlin-summer.github.io/duoi-cuu/', 'free'),
  ('https://caitlin-summer.github.io/hai-qua/', 'free'),
  ('https://aiwritepro-bt86ffhi.manus.space/', 'free'),
  ('https://caitlin-summer.github.io/vi-tien/', 'free'),
  ('https://caitlin-summer.github.io/tap-noi/', 'free');
