-- admin-fix.sql — شغّله كاملًا مرة واحدة في Supabase ← SQL Editor (آمن لو أعدت تشغيله، ولا يحذف أي بيانات).
-- 1) رفع الأدمن للخلفيات  2) جلسة واحدة لكل حساب مالك/أدمن  3) بريد بين المالك والأدمن
-- لا تشغّل staff-device-lock.sql: الموقع الحالي لا يدعمه وسيُقفل دخولك.

alter table public.staff add column if not exists sid text;

-- الصلاحيات تعمل فقط من آخر جلسة دخلت بالحساب
create or replace function public.session_ok() returns boolean language sql stable security definer set search_path=public as $$
 select coalesce((select sid is null or sid=auth.jwt()->>'session_id' from staff where email=auth.jwt()->>'email'),false)$$;
create or replace function public.claim_session() returns void language sql security definer set search_path=public as $$
 update staff set sid=auth.jwt()->>'session_id' where email=auth.jwt()->>'email'$$;
revoke all on function public.claim_session() from public, anon;
grant execute on function public.claim_session() to authenticated;

create or replace function public.me_role() returns text language sql stable security definer set search_path=public as $$
 select role from staff where email=auth.jwt()->>'email' and session_ok()$$;
create or replace function public.me_can(p text) returns boolean language sql stable security definer set search_path=public as $$
 select coalesce((select role='owner' or (p='up' and up) or (p='del' and del) or (p='stats' and stats)
                  from staff where email=auth.jwt()->>'email' and session_ok()),false)$$;
create or replace function public.me_list(lid bigint) returns boolean language sql stable security definer set search_path=public as $$
 select coalesce(lid is not null and (select role='owner' or (up and exists(select 1 from bg_allow a where a.list_id=lid and a.email=staff.email))
                  from staff where email=auth.jwt()->>'email' and session_ok()),false)$$;

-- الأدمن يرفع فقط إلى قائمة اختار المالك اسمه فيها (القوائم محفوظة كصف @@meta لا يكتبه إلا المالك)
create or replace function public.can_add_bg(n text) returns boolean language plpgsql stable security definer set search_path=public as $$
declare who text; j jsonb;
begin
 if me_role()='owner' then return true; end if;
 if not me_can('up') or n is null or n like '@@meta:%' then return false; end if;
 select name into who from staff where email=auth.jwt()->>'email';
 select url::jsonb into j from backgrounds where name='@@meta:meta/lists.json' order by id desc limit 1;
 return exists(select 1 from jsonb_array_elements(coalesce(j->'lists','[]'::jsonb)) l
   where starts_with(n,'@@'||(l->>'id')||'@@') and coalesce(l->'admins','[]'::jsonb) ? who);
end$$;

drop policy if exists b_add on public.backgrounds;
create policy b_add on public.backgrounds for insert with check (can_add_bg(name));
drop policy if exists b_del on public.backgrounds;
create policy b_del on public.backgrounds for delete using (me_can('del') and (me_role()='owner' or name not like '@@meta:%'));

drop policy if exists o_add on storage.objects;
create policy o_add on storage.objects for insert to authenticated with check (bucket_id='backgrounds' and public.me_can('up'));
drop policy if exists o_del on storage.objects;
create policy o_del on storage.objects for delete to authenticated using (bucket_id='backgrounds' and public.me_can('del'));
drop policy if exists "owner manage backgrounds storage" on storage.objects;
create policy "owner manage backgrounds storage" on storage.objects for all to authenticated
  using (bucket_id='backgrounds' and public.me_role()='owner') with check (bucket_id='backgrounds' and public.me_role()='owner');

-- البريد
create table if not exists public.staff_mail(
 id bigint generated always as identity primary key,
 admin_email text not null,
 from_owner boolean not null,
 body text not null check (length(body) between 1 and 1000),
 created timestamptz not null default now());
alter table public.staff_mail enable row level security;
grant select, insert, delete on public.staff_mail to authenticated;
drop policy if exists m_read on public.staff_mail;
create policy m_read on public.staff_mail for select using (me_role()='owner' or (me_role()='admin' and admin_email=auth.jwt()->>'email'));
drop policy if exists m_add on public.staff_mail;
create policy m_add on public.staff_mail for insert with check (
 (me_role()='owner' and from_owner) or (me_role()='admin' and not from_owner and admin_email=auth.jwt()->>'email'));
drop policy if exists m_del on public.staff_mail;
create policy m_del on public.staff_mail for delete using (me_role()='owner');

notify pgrst, 'reload schema';
