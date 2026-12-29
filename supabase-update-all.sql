-- =====================================================================
-- Study 最新完整更新 SQL（2026-12-30：雲端穿著同步＋老師看學生進度）
--
-- 使用方式（只需要跑這一份，取代先前兩份更新 SQL）：
--   1. 打開 Supabase 專案 study 左邊選單的 SQL Editor
--   2. 按 New query，把這整份檔案內容貼上
--   3. 按右下角 Run，看到 Success 就完成了
--   4. 回到網站重新整理；老師在自己裝置登入一次，
--      先前只存在裝置上的新衣服會自動寫入雲端，
--      之後千睿的大廳與登入畫面都會顯示最新穿著。
--
-- 這份 SQL 可以重複執行，不會刪掉既有帳號、密碼、積分與穿著。
-- 內容合併：
--   * supabase-update-login-and-free-items.sql（登入點選＋女生免費 11 件）
--   * supabase-update-black-outfit-and-teacher.sql（黑色套裝 6 件＋老師改名）
--   * 本次修復：完整商店目錄（77 件，含全部免費單品）、
--     登入畫面公開穿著 RPC（未登入可讀顯示名稱／穿著含寵物／留言／
--     心情／積分，不含密碼雜湊與 token）、大廳同伴讀取與換裝寫入雲端、
--     主題顏色欄位與 study_set_theme（六種漸層主題記帳號雲端）、
--     老師看學生進度 RPC（只有老師帳號可讀千睿成績與錯題）。
-- =====================================================================

-- ---------- 完整商店目錄（價格以這裡為準，含女生免費 11 件與黑色套裝 6 件） ----------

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

-- Hoho 帳號顯示名稱改為「老師」（帳號名 Hoho、密碼、積分、穿著不變）
update public.study_profiles set name = '老師' where lower(username) = 'hoho';

-- ---------- 登入畫面角色（老師／千睿雲端最新穿著，未登入也可讀公開欄位） ----------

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

-- ---------- 讀取自己的資料＋大廳同伴公開欄位（對方最新穿著） ----------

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

-- ---------- 商店兌換／換裝（寫入雲端 equipped，只能改自己） ----------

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


-- ---------- 主題顏色（記帳號雲端；空字串＝未設定，用本機主題） ----------

alter table public.study_profiles
  add column if not exists theme text not null default '';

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

-- ---------- 開放前端呼叫 RPC（資料表本身不開放） ----------

revoke execute on function public.study_login_choices() from public;
revoke execute on function public.study_get_dynamic(bigint, text) from public;
revoke execute on function public.study_buy_item(bigint, text, text) from public;
revoke execute on function public.study_equip_item(bigint, text, text) from public;
revoke execute on function public.study_set_theme(bigint, text, text) from public;

grant execute on function public.study_login_choices() to anon, authenticated;
grant execute on function public.study_get_dynamic(bigint, text) to anon, authenticated;
grant execute on function public.study_buy_item(bigint, text, text) to anon, authenticated;
grant execute on function public.study_equip_item(bigint, text, text) to anon, authenticated;
grant execute on function public.study_set_theme(bigint, text, text) to anon, authenticated;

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
