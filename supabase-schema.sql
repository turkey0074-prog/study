-- =====================================================================
-- Study（GitHub Pages 版）Supabase 建表 SQL
--
-- 使用方式（只需要做一次）：
--   1. 打開 Supabase 專案（study）左邊選單的 SQL Editor
--   2. 按 New query，把這整份檔案內容貼上
--   3. 按右下角 Run，看到 Success 就完成了
-- 之後打開網站註冊 Hoho 與千睿兩個帳號即可（帳號名請用 Hoho／千睿，
-- 大廳才會互相看見對方的娃娃）。
--
-- 安全設計：
--   * 密碼以 bcrypt 雜湊存入（pgcrypto crypt），資料庫不存明文密碼。
--   * 登入後發 30 天 session token，資料庫只存 token 的 SHA-256。
--   * 所有資料表啟用 RLS 且直接存取一律拒絕（下方 policies）；
--     前端只能呼叫 SECURITY DEFINER 的 RPC 函數，函數內驗證 token 後：
--       - Hoho／千睿可互讀對方的公開欄位（名字、積分、穿著、寵物、
--         留言、今天的心情）
--       - 每個人只能改自己的資料（換裝、留言、心情）
--       - owned_items／wrong_answers／quiz_results 只限本人讀寫
--       - 積分只能由答題（record_quiz，每答對一題 +5）增加、
--         由商店兌換（buy_item，價格以 study_catalog 為準）扣除
--   * 連續登入失敗 5 次鎖定 10 分鐘。
-- 這份 SQL 可以重複執行，不會刪掉既有帳號與積分。
-- =====================================================================

create extension if not exists pgcrypto with schema extensions;

-- ---------- 資料表 ----------

create table if not exists public.study_profiles (
  id bigint generated always as identity primary key,
  username text not null,
  name text not null,
  password_hash text not null,
  points integer not null default 0 check (points >= 0),
  equipped jsonb not null default '{"hair":"hair-cloud","face":"face-calm","top":"top-cream-knit","bottom":"bottom-mustard-wide","shoes":"shoes-cream-sneakers","accessory":"accessory-coffee","pet":"pet-none"}'::jsonb,
  message text not null default '',
  theme text not null default '',
  mood_label text not null default '',
  mood_score integer not null default 0,
  mood_x integer not null default 0,
  mood_y integer not null default 0,
  mood_date text not null default '',
  pin_attempts integer not null default 0,
  pin_locked_until timestamptz,
  session_token_hash text not null default '',
  session_expires_at timestamptz,
  created_at timestamptz not null default now()
);
create unique index if not exists study_profiles_username_lower_idx
  on public.study_profiles (lower(username));

create table if not exists public.study_catalog (
  item_key text primary key,
  slot text not null check (slot in ('hair','face','top','bottom','shoes','accessory','pet')),
  name text not null,
  price integer not null check (price >= 0)
);

create table if not exists public.study_owned_items (
  profile_id bigint not null references public.study_profiles(id) on delete cascade,
  item_key text not null references public.study_catalog(item_key),
  created_at timestamptz not null default now(),
  primary key (profile_id, item_key)
);

create table if not exists public.study_quiz_results (
  id bigint generated always as identity primary key,
  profile_id bigint not null references public.study_profiles(id) on delete cascade,
  subject text not null check (subject in ('chinese','social','science')),
  mode text not null,
  scope_label text not null default '',
  total integer not null check (total between 1 and 500),
  correct integer not null check (correct between 0 and 500),
  created_at timestamptz not null default now()
);

create table if not exists public.study_wrong_answers (
  id bigint generated always as identity primary key,
  profile_id bigint not null references public.study_profiles(id) on delete cascade,
  subject text not null check (subject in ('chinese','social','science')),
  mode text not null,
  scope_label text not null default '',
  question text not null,
  correct_answer text not null,
  user_answer text not null default '',
  resolved boolean not null default false,
  created_at timestamptz not null default now()
);

-- 商店目錄（價格以這裡為準，前端改不了）
insert into public.study_catalog (item_key, slot, name, price) values
  ('hair-black-long-bangs', 'hair', '黑長直中分', 0),
  ('hair-chestnut-lowpony', 'hair', '栗子低馬尾', 0),
  ('hair-honey-longwave', 'hair', '蜂蜜長波浪髮', 0),
  ('hair-rose-twinbuns', 'hair', '玫瑰雙丸子頭', 0),
  ('hair-cloud', 'hair', '黑色蓬鬆短髮', 0),
  ('hair-mushroom', 'hair', '蘑菇頭', 90),
  ('hair-sidepart', 'hair', '側分短髮', 0),
  ('hair-twinbuns', 'hair', '雙丸子頭', 120),
  ('hair-topknot', 'hair', '高丸子頭', 110),
  ('hair-twintails', 'hair', '柔順長髮', 140),
  ('hair-longwave', 'hair', '長波浪髮', 150),
  ('hair-centerpart', 'hair', '中分短髮', 0),
  ('hair-lowpony', 'hair', '低馬尾', 0),
  ('hair-shortbob', 'hair', '短鮑伯', 0),
  ('face-singing', 'face', '唱歌表情', 0),
  ('face-cat', 'face', '貓咪嘴笑臉', 0),
  ('face-starry', 'face', '星星眼', 0),
  ('face-calm', 'face', '慵懶半閉眼', 0),
  ('face-happy', 'face', '開心瞇眼', 60),
  ('face-sleepy', 'face', '溫柔睜眼', 60),
  ('face-wink', 'face', '俏皮眨眼', 80),
  ('face-surprised', 'face', '驚訝張嘴', 80),
  ('face-determined', 'face', '認真專注', 80),
  ('face-shy', 'face', '害羞臉紅', 0),
  ('face-thinking', 'face', '思考臉', 0),
  ('top-black-blazer', 'top', '黑色長版西裝外套', 0),
  ('top-rose-cardigan', 'top', '玫瑰針織外套', 0),
  ('top-lilac-hoodie', 'top', '丁香帽T', 0),
  ('top-peach-blouse', 'top', '蜜桃襯衫', 0),
  ('top-cream-knit', 'top', '黑色寬鬆毛衣', 0),
  ('top-striped', 'top', '條紋長袖上衣', 110),
  ('top-brick-sweater', 'top', '磚紅毛衣', 130),
  ('top-sage-jacket', 'top', '鼠尾草綠外套', 140),
  ('top-pink-hoodie', 'top', '粉紅帽T', 140),
  ('top-lavender-blouse', 'top', '薰衣草襯衫', 140),
  ('top-denim-jacket', 'top', '牛仔外套', 150),
  ('top-sky-cardigan', 'top', '霧藍針織外套', 150),
  ('top-black-coat', 'top', '黑色長大衣', 190),
  ('top-white-tee', 'top', '白色長袖上衣', 0),
  ('top-mist-hoodie', 'top', '霧藍衛衣', 0),
  ('top-pink-vest', 'top', '粉紅針織長袖', 0),
  ('top-cream-shirt', 'top', '奶油襯衫', 0),
  ('bottom-black-wide', 'bottom', '黑色寬褲', 0),
  ('bottom-rose-pleated', 'bottom', '玫瑰百褶長裙', 0),
  ('bottom-mint-skirt', 'bottom', '薄荷長裙', 0),
  ('bottom-blush-wide', 'bottom', '櫻花粉寬褲', 0),
  ('bottom-mustard-wide', 'bottom', '芥末黃寬褲', 0),
  ('bottom-denim-wide', 'bottom', '牛仔寬褲', 120),
  ('bottom-plaid', 'bottom', '格紋長褲', 130),
  ('bottom-cream-skirt', 'bottom', '奶油長裙', 130),
  ('bottom-pink-pleated', 'bottom', '粉紅百褶長裙', 140),
  ('bottom-sky-skirt', 'bottom', '淺藍長裙', 140),
  ('bottom-cargo', 'bottom', '炭灰工裝褲', 140),
  ('bottom-lavender-floral', 'bottom', '薰衣草碎花裙', 150),
  ('bottom-beige-wide', 'bottom', '米色寬褲', 0),
  ('bottom-denim-skirt', 'bottom', '牛仔長裙', 0),
  ('shoes-black-canvas', 'shoes', '黑白帆布鞋', 0),
  ('shoes-cream-sneakers', 'shoes', '白色球鞋', 0),
  ('shoes-brown-loafers', 'shoes', '咖啡樂福鞋', 70),
  ('shoes-sage-sneakers', 'shoes', '鼠尾草球鞋', 80),
  ('shoes-red-maryjanes', 'shoes', '磚紅瑪莉珍鞋', 80),
  ('shoes-black-boots', 'shoes', '黑色短靴', 100),
  ('accessory-cateye-sunglasses', 'accessory', '貓眼墨鏡', 0),
  ('accessory-none', 'accessory', '不戴配件', 0),
  ('accessory-coffee', 'accessory', '黃色馬克杯', 0),
  ('accessory-glasses', 'accessory', '圓框眼鏡', 80),
  ('accessory-scarf', 'accessory', '暖橘圍巾', 90),
  ('accessory-flower-bag', 'accessory', '小花斜背包', 90),
  ('accessory-backpack', 'accessory', '霧藍後背包', 100),
  ('accessory-headphones', 'accessory', '奶油耳機', 110),
  ('pet-none', 'pet', '先不帶寵物', 0),
  ('pet-honey-puppy', 'pet', '蜂蜜色小狗', 240),
  ('pet-cocoa-dachshund', 'pet', '可可臘腸狗', 260),
  ('pet-ink-cat', 'pet', '墨黑小貓', 280),
  ('pet-grey-cat', 'pet', '灰灰小貓', 280),
  ('pet-snow-cat', 'pet', '雪白蓬蓬貓', 300),
  ('pet-cream-bunny', 'pet', '奶油小兔', 260)
on conflict (item_key) do update
  set slot = excluded.slot, name = excluded.name, price = excluded.price;

-- ---------- RLS：直接存取資料表一律拒絕，只能走 RPC ----------
-- （互讀公開欄位／只能改自己／錯題成績只限本人的規則在 RPC 內執行，
--   比開放資料表讀取更嚴格；publishable key 外流也讀不到任何資料。）

alter table public.study_profiles enable row level security;
alter table public.study_catalog enable row level security;
alter table public.study_owned_items enable row level security;
alter table public.study_quiz_results enable row level security;
alter table public.study_wrong_answers enable row level security;

revoke all on public.study_profiles, public.study_catalog,
  public.study_owned_items, public.study_quiz_results,
  public.study_wrong_answers from anon, authenticated;

drop policy if exists "study deny direct access" on public.study_profiles;
create policy "study deny direct access" on public.study_profiles
  for all to anon, authenticated using (false) with check (false);
drop policy if exists "study deny direct access" on public.study_catalog;
create policy "study deny direct access" on public.study_catalog
  for all to anon, authenticated using (false) with check (false);
drop policy if exists "study deny direct access" on public.study_owned_items;
create policy "study deny direct access" on public.study_owned_items
  for all to anon, authenticated using (false) with check (false);
drop policy if exists "study deny direct access" on public.study_quiz_results;
create policy "study deny direct access" on public.study_quiz_results
  for all to anon, authenticated using (false) with check (false);
drop policy if exists "study deny direct access" on public.study_wrong_answers;
create policy "study deny direct access" on public.study_wrong_answers
  for all to anon, authenticated using (false) with check (false);

-- ---------- 內部輔助函數（不開放前端呼叫） ----------

create or replace function public.study_issue_session(p_profile_id bigint)
returns text
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_token text := encode(gen_random_bytes(32), 'hex');
begin
  update public.study_profiles
     set session_token_hash = encode(digest(v_token, 'sha256'), 'hex'),
         session_expires_at = now() + interval '30 days'
   where id = p_profile_id;
  return v_token;
end;
$$;

create or replace function public.study_session_ok(p_profile_id bigint, p_token text)
returns boolean
language sql
security definer
set search_path = public, extensions
as $$
  select exists (
    select 1 from public.study_profiles
     where id = p_profile_id
       and p_token is not null and p_token <> ''
       and session_token_hash = encode(digest(p_token, 'sha256'), 'hex')
       and session_expires_at > now()
  );
$$;

revoke execute on function public.study_issue_session(bigint) from public, anon, authenticated;
revoke execute on function public.study_session_ok(bigint, text) from public, anon, authenticated;

-- ---------- 註冊／登入 ----------

create or replace function public.study_register(p_username text, p_password text)
returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_username text := trim(coalesce(p_username, ''));
  v_id bigint;
  v_token text;
begin
  if length(v_username) < 2 then
    return jsonb_build_object('ok', false, 'id', 0, 'token', '', 'message', '帳號至少 2 個字');
  end if;
  if length(v_username) > 20 then
    return jsonb_build_object('ok', false, 'id', 0, 'token', '', 'message', '帳號最多 20 個字');
  end if;
  if v_username ~ '\s' then
    return jsonb_build_object('ok', false, 'id', 0, 'token', '', 'message', '帳號不能有空白');
  end if;
  if length(coalesce(p_password, '')) < 4 then
    return jsonb_build_object('ok', false, 'id', 0, 'token', '', 'message', '密碼至少 4 個字');
  end if;
  if length(p_password) > 64 then
    return jsonb_build_object('ok', false, 'id', 0, 'token', '', 'message', '密碼最多 64 個字');
  end if;
  if exists (select 1 from public.study_profiles where lower(username) = lower(v_username)) then
    return jsonb_build_object('ok', false, 'id', 0, 'token', '', 'message', '這個帳號已經有人用了，換一個吧。');
  end if;
  begin
    insert into public.study_profiles (username, name, password_hash)
    values (v_username, v_username, crypt(p_password, gen_salt('bf', 10)))
    returning id into v_id;
  exception when unique_violation then
    return jsonb_build_object('ok', false, 'id', 0, 'token', '', 'message', '這個帳號已經有人用了，換一個吧。');
  end;
  v_token := public.study_issue_session(v_id);
  return jsonb_build_object(
    'ok', true, 'id', v_id, 'token', v_token,
    'message', '註冊好了！你的角色已經準備好，去練習答題賺積分換造型吧。');
end;
$$;

create or replace function public.study_login(p_username text, p_password text)
returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_profile public.study_profiles%rowtype;
  v_attempts integer;
  v_token text;
begin
  select * into v_profile from public.study_profiles
   where lower(username) = lower(trim(coalesce(p_username, '')));
  if not found then
    return jsonb_build_object('ok', false, 'id', 0, 'token', '', 'message', '找不到這個帳號，先註冊一個吧。');
  end if;
  if v_profile.pin_locked_until is not null and v_profile.pin_locked_until > now() then
    return jsonb_build_object('ok', false, 'id', 0, 'token', '', 'message', '密碼錯誤太多次，先休息 10 分鐘再試。');
  end if;
  if crypt(coalesce(p_password, ''), v_profile.password_hash) <> v_profile.password_hash then
    v_attempts := v_profile.pin_attempts + 1;
    if v_attempts >= 5 then
      update public.study_profiles
         set pin_attempts = 0, pin_locked_until = now() + interval '10 minutes'
       where id = v_profile.id;
      return jsonb_build_object('ok', false, 'id', 0, 'token', '', 'message', '密碼錯誤太多次，先休息 10 分鐘再試。');
    end if;
    update public.study_profiles set pin_attempts = v_attempts where id = v_profile.id;
    return jsonb_build_object('ok', false, 'id', 0, 'token', '', 'message', '密碼不正確，再試一次。');
  end if;
  update public.study_profiles
     set pin_attempts = 0, pin_locked_until = null
   where id = v_profile.id;
  v_token := public.study_issue_session(v_profile.id);
  return jsonb_build_object('ok', true, 'id', v_profile.id, 'token', v_token, 'message', '');
end;
$$;

-- ---------- 讀取自己的資料＋大廳同伴公開欄位 ----------

create or replace function public.study_get_dynamic(p_profile_id bigint, p_token text)
returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_profile public.study_profiles%rowtype;
  v_is_pair boolean;
begin
  if p_profile_id is null or not public.study_session_ok(p_profile_id, p_token) then
    return jsonb_build_object('ok', false, 'profile', null,
      'companions', '[]'::jsonb, 'quizResults', '[]'::jsonb, 'wrongAnswers', '[]'::jsonb);
  end if;
  select * into v_profile from public.study_profiles where id = p_profile_id;
  v_is_pair := lower(v_profile.username) in ('hoho', '老師', '千睿');

  return jsonb_build_object(
    'ok', true,
    'profile', jsonb_build_object(
      'id', v_profile.id,
      'name', case when lower(v_profile.username) in ('hoho', '老師') then '老師' else v_profile.name end,
      'points', v_profile.points,
      'equipped', v_profile.equipped,
      'owned', coalesce((
        select jsonb_agg(item_key order by item_key)
          from public.study_owned_items where profile_id = v_profile.id), '[]'::jsonb),
      'mood', case when v_profile.mood_date <> '' then jsonb_build_object(
          'label', v_profile.mood_label, 'score', v_profile.mood_score,
          'x', v_profile.mood_x / 1000.0, 'y', v_profile.mood_y / 1000.0,
          'date', v_profile.mood_date)
        else null end,
      'message', v_profile.message,
      'theme', v_profile.theme
    ),
    -- 大廳同伴：只有 Hoho 與千睿互相看見公開欄位
    'companions', case when v_is_pair then coalesce((
        select jsonb_agg(jsonb_build_object(
            'id', c.id, 'name', case when lower(c.username) in ('hoho', '老師') then '老師' else c.name end, 'points', c.points,
            'equipped', c.equipped, 'message', c.message,
            'mood', case when c.mood_date <> '' then jsonb_build_object(
                'label', c.mood_label, 'score', c.mood_score, 'date', c.mood_date)
              else null end)
          order by c.id)
          from public.study_profiles c
         where c.id <> v_profile.id and lower(c.username) in ('hoho', '老師', '千睿')),
        '[]'::jsonb)
      else '[]'::jsonb end,
    'quizResults', coalesce((
        select jsonb_agg(row_to_json(q)::jsonb order by q.id desc) from (
          select id, subject, mode, scope_label as "scopeLabel", total, correct,
                 to_char(created_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"') as "createdAt"
            from public.study_quiz_results
           where profile_id = v_profile.id
           order by id desc limit 100) q),
        '[]'::jsonb),
    'wrongAnswers', coalesce((
        select jsonb_agg(row_to_json(w)::jsonb order by w.id desc) from (
          select id, subject, mode, scope_label as "scopeLabel", question,
                 correct_answer as "correctAnswer", user_answer as "userAnswer",
                 resolved,
                 to_char(created_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"') as "createdAt"
            from public.study_wrong_answers
           where profile_id = v_profile.id
           order by id desc limit 300) w),
        '[]'::jsonb)
  );
end;
$$;

-- ---------- 商店兌換／換裝（只能改自己） ----------

create or replace function public.study_buy_item(p_profile_id bigint, p_token text, p_item_key text)
returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_profile public.study_profiles%rowtype;
  v_item public.study_catalog%rowtype;
  v_balance integer;
begin
  if not public.study_session_ok(p_profile_id, p_token) then
    return jsonb_build_object('ok', false, 'message', '登入已過期，請重新登入。', 'pointsBalance', 0);
  end if;
  select * into v_item from public.study_catalog where item_key = p_item_key;
  select * into v_profile from public.study_profiles where id = p_profile_id for update;
  if not found or v_item.item_key is null then
    return jsonb_build_object('ok', false, 'message', '找不到這件裝備或角色。',
      'pointsBalance', coalesce(v_profile.points, 0));
  end if;
  if v_item.price = 0 or exists (
      select 1 from public.study_owned_items
       where profile_id = p_profile_id and item_key = p_item_key) then
    return jsonb_build_object('ok', false, 'message', '已經有這件了，直接穿上吧！',
      'pointsBalance', v_profile.points);
  end if;
  if v_profile.points < v_item.price then
    return jsonb_build_object('ok', false,
      'message', '積分還不夠，還差 ' || (v_item.price - v_profile.points) || ' 分，多練習幾題就能換了！',
      'pointsBalance', v_profile.points);
  end if;
  insert into public.study_owned_items (profile_id, item_key) values (p_profile_id, p_item_key);
  v_balance := v_profile.points - v_item.price;
  update public.study_profiles
     set points = v_balance,
         equipped = jsonb_set(equipped, array[v_item.slot], to_jsonb(p_item_key))
   where id = p_profile_id;
  return jsonb_build_object('ok', true,
    'message', '換到「' || v_item.name || '」了！', 'pointsBalance', v_balance);
end;
$$;

create or replace function public.study_equip_item(p_profile_id bigint, p_token text, p_item_key text)
returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_item public.study_catalog%rowtype;
begin
  if not public.study_session_ok(p_profile_id, p_token) then
    return jsonb_build_object('ok', false, 'message', '登入已過期，請重新登入。');
  end if;
  select * into v_item from public.study_catalog where item_key = p_item_key;
  if v_item.item_key is null then
    return jsonb_build_object('ok', false, 'message', '找不到這件裝備或角色。');
  end if;
  if v_item.price > 0 and not exists (
      select 1 from public.study_owned_items
       where profile_id = p_profile_id and item_key = p_item_key) then
    return jsonb_build_object('ok', false, 'message', '還沒兌換這件裝備。');
  end if;
  update public.study_profiles
     set equipped = jsonb_set(equipped, array[v_item.slot], to_jsonb(p_item_key))
   where id = p_profile_id;
  return jsonb_build_object('ok', true, 'message', '穿上「' || v_item.name || '」了！');
end;
$$;

-- ---------- 心情／留言（只能改自己） ----------

create or replace function public.study_record_mood(
  p_profile_id bigint, p_token text, p_label text, p_score integer,
  p_x integer, p_y integer, p_date text)
returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
begin
  if not public.study_session_ok(p_profile_id, p_token) then
    return jsonb_build_object('ok', false, 'message', '登入已過期，請重新登入。');
  end if;
  if p_score < 1 or p_score > 10 or p_x < -1000 or p_x > 1000 or p_y < -1000 or p_y > 1000
     or length(trim(coalesce(p_label, ''))) = 0 or length(p_label) > 20
     or coalesce(p_date, '') !~ '^\d{4}-\d{2}-\d{2}$' then
    return jsonb_build_object('ok', false, 'message', '心情資料不正確，請再試一次。');
  end if;
  update public.study_profiles
     set mood_label = trim(p_label), mood_score = p_score,
         mood_x = p_x, mood_y = p_y, mood_date = p_date
   where id = p_profile_id;
  return jsonb_build_object('ok', true,
    'message', '今天的心情記下來了：' || trim(p_label) || ' ' || p_score || '/10');
end;
$$;

create or replace function public.study_set_message(p_profile_id bigint, p_token text, p_message text)
returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_message text := trim(coalesce(p_message, ''));
begin
  if not public.study_session_ok(p_profile_id, p_token) then
    return jsonb_build_object('ok', false, 'message', '登入已過期，請重新登入。');
  end if;
  if length(v_message) > 60 then
    return jsonb_build_object('ok', false, 'message', '留言最多 60 個字');
  end if;
  update public.study_profiles set message = v_message where id = p_profile_id;
  return jsonb_build_object('ok', true,
    'message', case when v_message <> '' then '留言顯示在角色頭上了！' else '留言清除了。' end);
end;
$$;


create or replace function public.study_set_theme(p_profile_id bigint, p_token text, p_theme text)
returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
begin
  if not public.study_session_ok(p_profile_id, p_token) then
    return jsonb_build_object('ok', false, 'message', '登入已過期，請重新登入。');
  end if;
  if p_theme not in ('blue','peach','apricot','sage','lavender','milktea') then
    return jsonb_build_object('ok', false, 'message', '主題顏色不正確。');
  end if;
  update public.study_profiles set theme = p_theme where id = p_profile_id;
  return jsonb_build_object('ok', true, 'message', '主題顏色記下來了！');
end;
$$;

-- ---------- 測驗成績＋錯題＋積分（只限本人，答對一題 +5） ----------

create or replace function public.study_record_quiz(
  p_profile_id bigint, p_token text, p_subject text, p_mode text,
  p_scope_label text, p_total integer, p_correct integer, p_wrongs jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_id bigint;
  v_earned integer;
  v_balance integer;
begin
  if p_profile_id is null or not public.study_session_ok(p_profile_id, p_token) then
    raise exception '登入已過期，請重新登入。';
  end if;
  if p_subject not in ('chinese','social','science')
     or p_total < 1 or p_total > 500 or p_correct < 0 or p_correct > p_total
     or length(trim(coalesce(p_mode, ''))) = 0 then
    raise exception '成績資料不正確，請再試一次。';
  end if;
  insert into public.study_quiz_results (profile_id, subject, mode, scope_label, total, correct)
  values (p_profile_id, p_subject, left(trim(p_mode), 100),
          left(coalesce(p_scope_label, ''), 200), p_total, p_correct)
  returning id into v_id;

  if p_wrongs is not null and jsonb_typeof(p_wrongs) = 'array' then
    insert into public.study_wrong_answers
      (profile_id, subject, mode, scope_label, question, correct_answer, user_answer)
    select p_profile_id, p_subject, left(trim(p_mode), 100),
           left(coalesce(p_scope_label, ''), 200),
           left(w->>'question', 3000), left(w->>'correctAnswer', 1000),
           left(coalesce(w->>'userAnswer', ''), 1000)
      from jsonb_array_elements(p_wrongs) as w
     where coalesce(w->>'question', '') <> '' and coalesce(w->>'correctAnswer', '') <> ''
     limit 500;
  end if;

  v_earned := p_correct * 5;
  update public.study_profiles set points = points + v_earned
   where id = p_profile_id
  returning points into v_balance;
  return jsonb_build_object('id', v_id, 'pointsEarned', v_earned, 'pointsBalance', v_balance);
end;
$$;

create or replace function public.study_set_wrong_resolved(
  p_profile_id bigint, p_token text, p_wrong_id bigint, p_resolved boolean)
returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
begin
  if p_profile_id is null or not public.study_session_ok(p_profile_id, p_token) then
    raise exception '登入已過期，請重新登入。';
  end if;
  update public.study_wrong_answers
     set resolved = coalesce(p_resolved, false)
   where id = p_wrong_id and profile_id = p_profile_id;
  return jsonb_build_object('ok', found);
end;
$$;


-- ---------- 登入畫面角色（Hoho／千睿目前穿著，未登入也可讀公開欄位） ----------

create or replace function public.study_login_choices()
returns jsonb
language sql
security definer
set search_path = public, extensions
as $$
  -- 登入畫面公開欄位（未登入可讀）：顯示名稱、目前穿著（含寵物）、
  -- 留言、心情、積分；不回傳密碼雜湊、session token 等敏感欄位。
  select jsonb_agg(choice order by ord)
  from (
    select 1 as ord, jsonb_build_object(
      'username', 'Hoho',
      'name', '老師',
      'exists', t.id is not null,
      'equipped', t.equipped,
      'message', coalesce(t.message, ''),
      'points', coalesce(t.points, 0),
      'mood', case when t.mood_date <> '' then jsonb_build_object(
          'label', t.mood_label, 'score', t.mood_score, 'date', t.mood_date)
        else null end
    ) as choice
    from (select * from public.study_profiles
           where lower(username) in ('hoho', '老師')
           order by case when lower(username) = 'hoho' then 0 else 1 end, id
           limit 1) t
    union all
    select 1, jsonb_build_object(
      'username', 'Hoho', 'name', '老師', 'exists', false,
      'equipped', null, 'message', '', 'points', 0, 'mood', null)
    where not exists (select 1 from public.study_profiles
                       where lower(username) in ('hoho', '老師'))
    union all
    select 2, jsonb_build_object(
      'username', '千睿',
      'name', coalesce(s.name, '千睿'),
      'exists', s.id is not null,
      'equipped', s.equipped,
      'message', coalesce(s.message, ''),
      'points', coalesce(s.points, 0),
      'mood', case when s.mood_date <> '' then jsonb_build_object(
          'label', s.mood_label, 'score', s.mood_score, 'date', s.mood_date)
        else null end
    )
    from (select * from public.study_profiles
           where lower(username) = '千睿' order by id limit 1) s
    union all
    select 2, jsonb_build_object(
      'username', '千睿', 'name', '千睿', 'exists', false,
      'equipped', null, 'message', '', 'points', 0, 'mood', null)
    where not exists (select 1 from public.study_profiles
                       where lower(username) = '千睿')
  ) choices;
$$;

-- ---------- 開放前端呼叫 RPC（資料表本身不開放） ----------

revoke execute on function public.study_login_choices() from public;
revoke execute on function public.study_register(text, text) from public;
revoke execute on function public.study_login(text, text) from public;
revoke execute on function public.study_get_dynamic(bigint, text) from public;
revoke execute on function public.study_buy_item(bigint, text, text) from public;
revoke execute on function public.study_equip_item(bigint, text, text) from public;
revoke execute on function public.study_record_mood(bigint, text, text, integer, integer, integer, text) from public;
revoke execute on function public.study_set_message(bigint, text, text) from public;
revoke execute on function public.study_set_theme(bigint, text, text) from public;
revoke execute on function public.study_record_quiz(bigint, text, text, text, text, integer, integer, jsonb) from public;
revoke execute on function public.study_set_wrong_resolved(bigint, text, bigint, boolean) from public;

grant execute on function public.study_login_choices() to anon, authenticated;
grant execute on function public.study_register(text, text) to anon, authenticated;
grant execute on function public.study_login(text, text) to anon, authenticated;
grant execute on function public.study_get_dynamic(bigint, text) to anon, authenticated;
grant execute on function public.study_buy_item(bigint, text, text) to anon, authenticated;
grant execute on function public.study_equip_item(bigint, text, text) to anon, authenticated;
grant execute on function public.study_record_mood(bigint, text, text, integer, integer, integer, text) to anon, authenticated;
grant execute on function public.study_set_message(bigint, text, text) to anon, authenticated;
grant execute on function public.study_set_theme(bigint, text, text) to anon, authenticated;
grant execute on function public.study_record_quiz(bigint, text, text, text, text, integer, integer, jsonb) to anon, authenticated;
grant execute on function public.study_set_wrong_resolved(bigint, text, bigint, boolean) to anon, authenticated;

notify pgrst, 'reload schema';

-- ---------- 老師看學生進度（只有老師帳號可讀千睿的成績與錯題） ----------

create or replace function public.study_get_student_progress(p_profile_id bigint, p_token text)
returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_caller public.study_profiles%rowtype;
  v_student public.study_profiles%rowtype;
begin
  if p_profile_id is null or not public.study_session_ok(p_profile_id, p_token) then
    return jsonb_build_object('ok', false, 'message', '請先登入老師帳號。',
      'points', null, 'quizResults', '[]'::jsonb, 'wrongAnswers', '[]'::jsonb);
  end if;
  select * into v_caller from public.study_profiles where id = p_profile_id;
  if lower(v_caller.username) not in ('hoho', '老師') then
    return jsonb_build_object('ok', false, 'message', '只有老師帳號可以看學生進度。',
      'points', null, 'quizResults', '[]'::jsonb, 'wrongAnswers', '[]'::jsonb);
  end if;
  select * into v_student from public.study_profiles
   where lower(username) = '千睿' order by id limit 1;
  if not found then
    return jsonb_build_object('ok', false, 'message', '還找不到千睿的帳號，她註冊後這裡就會顯示進度。',
      'points', null, 'quizResults', '[]'::jsonb, 'wrongAnswers', '[]'::jsonb);
  end if;
  return jsonb_build_object(
    'ok', true,
    'message', '',
    'points', v_student.points,
    'quizResults', coalesce((
        select jsonb_agg(row_to_json(q)::jsonb order by q.id desc) from (
          select id, subject, mode, scope_label as "scopeLabel", total, correct,
                 to_char(created_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"') as "createdAt"
            from public.study_quiz_results
           where profile_id = v_student.id
           order by id desc limit 1000) q),
        '[]'::jsonb),
    'wrongAnswers', coalesce((
        select jsonb_agg(row_to_json(w)::jsonb order by w.id desc) from (
          select id, subject, mode, scope_label as "scopeLabel", question,
                 correct_answer as "correctAnswer", user_answer as "userAnswer",
                 resolved,
                 to_char(created_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"') as "createdAt"
            from public.study_wrong_answers
           where profile_id = v_student.id
           order by id desc limit 1000) w),
        '[]'::jsonb)
  );
end;
$$;

revoke execute on function public.study_get_student_progress(bigint, text) from public;
grant execute on function public.study_get_student_progress(bigint, text) to anon, authenticated;

notify pgrst, 'reload schema';
