-- التسجيلات الصوتية الواردة للمالك. شغّله مرة واحدة في Supabase > SQL Editor (المشروع txrfxpiakgggxouosrhr)
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('voice','voice',false,5242880,array['audio/webm','audio/mp4','audio/ogg','audio/mpeg','video/webm'])
on conflict (id) do update set public=false,file_size_limit=5242880,allowed_mime_types=excluded.allowed_mime_types;

create table if not exists public.voice_notes(
 id bigserial primary key, who text, path text not null check(length(path)<80), dur int, created timestamptz default now());
alter table public.voice_notes enable row level security;
grant insert on public.voice_notes to anon,authenticated;
grant select,delete on public.voice_notes to authenticated;
grant usage on sequence public.voice_notes_id_seq to anon,authenticated;

drop policy if exists vn_ins on public.voice_notes; drop policy if exists vn_sel on public.voice_notes; drop policy if exists vn_del on public.voice_notes;
create policy vn_ins on public.voice_notes for insert to anon,authenticated with check (true);
create policy vn_sel on public.voice_notes for select to authenticated using (public.me_role()='owner');
create policy vn_del on public.voice_notes for delete to authenticated using (public.me_role()='owner');

drop policy if exists v_ins on storage.objects; drop policy if exists v_sel on storage.objects; drop policy if exists v_del on storage.objects;
create policy v_ins on storage.objects for insert to anon,authenticated with check (bucket_id='voice');
create policy v_sel on storage.objects for select to authenticated using (bucket_id='voice' and public.me_role()='owner');
create policy v_del on storage.objects for delete to authenticated using (bucket_id='voice' and public.me_role()='owner');
