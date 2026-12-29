-- =====================================================================
-- Study 更新 SQL（2026-12-30：老師看學生進度）
-- 貼到 Supabase SQL Editor 按 Run 即可；可重複執行，不刪帳號／積分。
-- 也可以改跑合併版 supabase-update-all.sql（已含這份內容）。
-- =====================================================================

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
