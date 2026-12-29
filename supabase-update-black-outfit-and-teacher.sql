-- Study 更新 SQL（2026-12-29：黑色系免費單品＋Hoho 顯示改「老師」）
-- 使用方式：Supabase 專案 study → SQL Editor → New query → 貼上全部 → Run。
-- 可以重複執行，不會刪掉既有帳號、密碼、積分與穿著。
-- 不跑這份網站也能用：新免費單品先記在本機、登入與大廳前端會顯示「老師」、
-- 原 Hoho 帳號照常輸入密碼登入；跑完後新單品換裝雲端同步（對方看得到），
-- 資料庫裡的顯示名稱也改為「老師」。

insert into public.study_catalog (item_key, slot, name, price) values
  ('hair-black-long-bangs', 'hair', '黑長直齊瀏海', 0),
  ('face-singing', 'face', '唱歌表情', 0),
  ('top-black-blazer', 'top', '黑色長版西裝外套', 0),
  ('bottom-black-wide', 'bottom', '黑色寬褲', 0),
  ('shoes-black-canvas', 'shoes', '黑白帆布鞋', 0),
  ('accessory-cateye-sunglasses', 'accessory', '貓眼墨鏡', 0)
on conflict (item_key) do update
  set slot = excluded.slot, name = excluded.name, price = excluded.price;

-- Hoho 帳號顯示名稱改為「老師」（帳號名 Hoho、密碼、積分、穿著不變）
update public.study_profiles set name = '老師' where lower(username) = 'hoho';

-- ---------- 登入畫面角色（老師／千睿目前穿著，未登入也可讀公開欄位） ----------

create or replace function public.study_login_choices()
returns jsonb
language sql
security definer
set search_path = public, extensions
as $$
  select jsonb_agg(choice order by ord)
  from (
    select 1 as ord, jsonb_build_object(
      'username', 'Hoho',
      'name', '老師',
      'exists', exists (select 1 from public.study_profiles where lower(username) in ('hoho', '老師')),
      'equipped', (select equipped from public.study_profiles where lower(username) in ('hoho', '老師') limit 1)
    ) as choice
    union all
    select 2, jsonb_build_object(
      'username', '千睿',
      'name', coalesce((select name from public.study_profiles where lower(username) = '千睿'), '千睿'),
      'exists', exists (select 1 from public.study_profiles where lower(username) = '千睿'),
      'equipped', (select equipped from public.study_profiles where lower(username) = '千睿')
    )
  ) choices;
$$;

revoke execute on function public.study_login_choices() from public;
grant execute on function public.study_login_choices() to anon, authenticated;

notify pgrst, 'reload schema';
