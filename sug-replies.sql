-- ردود المالك على الاقتراحات والتسجيلات. شغّله مرة واحدة في Supabase > SQL Editor (المشروع txrfxpiakgggxouosrhr)
create table if not exists public.sug_replies(
 id bigserial primary key,
 to_who text not null check (length(btrim(to_who)) between 2 and 60),
 ref text,
 reply text not null check (length(reply) between 1 and 1000),
 created timestamptz default now());
alter table public.sug_replies enable row level security;
grant select, insert, delete on public.sug_replies to authenticated;
grant usage on sequence public.sug_replies_id_seq to authenticated;
drop policy if exists sr_ins on public.sug_replies; drop policy if exists sr_sel on public.sug_replies; drop policy if exists sr_del on public.sug_replies;
create policy sr_ins on public.sug_replies for insert to authenticated with check (public.me_role()='owner');
create policy sr_sel on public.sug_replies for select to authenticated using (public.me_role()='owner');
create policy sr_del on public.sug_replies for delete to authenticated using (public.me_role()='owner');

-- ردود الرسائل القديمة بلا اسم تُخزَّن بـ to_who = '**' فتظهر للجميع
-- الزائر يقرأ الردود الموجّهة لاسمه فقط عبر هذه الدالة (لا وصول مباشر للجدول)
create or replace function public.my_replies(nm text)
returns table(id bigint, ref text, reply text, created timestamptz)
language sql security definer set search_path = public as $$
 select r.id, r.ref, r.reply, r.created from public.sug_replies r
 where r.to_who = '**' or (length(btrim(nm)) >= 2 and lower(btrim(r.to_who)) = lower(btrim(nm)))
 order by r.id desc limit 50
$$;
revoke all on function public.my_replies(text) from public;
grant execute on function public.my_replies(text) to anon, authenticated;
