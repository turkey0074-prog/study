-- Study 更新 SQL（2026-12-29：登入點選角色＋女生免費單品）
-- 使用方式：Supabase 專案 study → SQL Editor → New query → 貼上全部 → Run。
-- 可以重複執行，不會刪掉既有帳號與積分。
-- 不跑這份網站也能用（登入點選照常、新免費單品先記在本機）；
-- 跑完後登入畫面會顯示兩隻角色目前的穿著，新單品換裝也會雲端同步、對方看得到。

insert into public.study_catalog (item_key, slot, name, price) values
  ('hair-chestnut-lowpony', 'hair', '栗子低馬尾', 0),
  ('hair-honey-longwave', 'hair', '蜂蜜長波浪髮', 0),
  ('hair-rose-twinbuns', 'hair', '玫瑰雙丸子頭', 0),
  ('face-cat', 'face', '貓咪嘴笑臉', 0),
  ('face-starry', 'face', '星星眼', 0),
  ('top-rose-cardigan', 'top', '玫瑰針織外套', 0),
  ('top-lilac-hoodie', 'top', '丁香帽T', 0),
  ('top-peach-blouse', 'top', '蜜桃襯衫', 0),
  ('bottom-rose-pleated', 'bottom', '玫瑰百褶長裙', 0),
  ('bottom-mint-skirt', 'bottom', '薄荷長裙', 0),
  ('bottom-blush-wide', 'bottom', '櫻花粉寬褲', 0)
on conflict (item_key) do update
  set slot = excluded.slot, name = excluded.name, price = excluded.price;

-- ---------- 登入畫面角色（Hoho／千睿目前穿著，未登入也可讀公開欄位） ----------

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
      'name', coalesce((select name from public.study_profiles where lower(username) = 'hoho'), 'Hoho'),
      'exists', exists (select 1 from public.study_profiles where lower(username) = 'hoho'),
      'equipped', (select equipped from public.study_profiles where lower(username) = 'hoho')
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
