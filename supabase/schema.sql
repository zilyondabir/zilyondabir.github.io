-- Zilyonda Bir: Supabase veritabanı kurulumu
-- Supabase panelinde: SQL Editor → New query → bu dosyanın tamamını yapıştır → Run.
-- Tekrar çalıştırmak güvenlidir.

-- 1) Oyuncu cevapları: her oyuncu, her soruya günde en fazla bir kez sayılır.
create table if not exists public.answers (
  id          bigint generated always as identity primary key,
  created_at  timestamptz not null default now(),
  day         int  not null,
  question_id text not null check (char_length(question_id) between 1 and 32),
  answer_key  text not null check (char_length(answer_key) between 1 and 80),
  player_id   uuid not null,
  unique (player_id, question_id, day)
);
create index if not exists answers_question_answer on public.answers (question_id, answer_key);

-- 2) Listede olmayan cevaplar: listeye eklemeye değer olanları görmek için.
create table if not exists public.unknown_answers (
  question_id text not null check (char_length(question_id) between 1 and 32),
  answer_text text not null check (char_length(answer_text) between 1 and 60),
  times       int  not null default 1,
  first_seen  timestamptz not null default now(),
  last_seen   timestamptz not null default now(),
  primary key (question_id, answer_text)
);

-- 3) Tablolara doğrudan erişim kapalı. RLS açık ve hiç politika yok:
--    oyuncular tabloları okuyamaz, düzenleyemez, silemez.
--    Tek yol aşağıdaki iki fonksiyon.
alter table public.answers         enable row level security;
alter table public.unknown_answers enable row level security;
revoke all on public.answers, public.unknown_answers from anon, authenticated;

-- 4) Cevap gönder + o sorunun toplamlarını al.
--    p_answer boş (null) gelirse sadece toplamları döndürür (pas / süre doldu).
create or replace function public.submit_answer(p_player uuid, p_question text, p_answer text)
returns table (k text, n bigint)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_day int := ((now() at time zone 'Europe/Istanbul')::date - date '2026-01-01') + 1;
begin
  if char_length(p_question) not between 1 and 32 then
    raise exception 'invalid question';
  end if;
  if p_player is not null and p_answer is not null and char_length(p_answer) between 1 and 80 then
    insert into public.answers (day, question_id, answer_key, player_id)
    values (v_day, p_question, p_answer, p_player)
    on conflict (player_id, question_id, day) do nothing;
  end if;
  return query
    select a.answer_key, count(*)
    from public.answers a
    where a.question_id = p_question
    group by a.answer_key;
end;
$$;

-- 5) Tanınmayan bir cevabı kaydet (sayaç olarak).
create or replace function public.log_unknown(p_question text, p_text text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if char_length(p_question) not between 1 and 32 or char_length(p_text) not between 1 and 60 then
    return;
  end if;
  insert into public.unknown_answers (question_id, answer_text)
  values (p_question, p_text)
  on conflict (question_id, answer_text)
  do update set times = public.unknown_answers.times + 1, last_seen = now();
end;
$$;

revoke all on function public.submit_answer(uuid, text, text) from public;
revoke all on function public.log_unknown(text, text)         from public;
grant execute on function public.submit_answer(uuid, text, text) to anon, authenticated;
grant execute on function public.log_unknown(text, text)         to anon, authenticated;

-- Senin için faydalı sorgular (SQL Editor'da çalıştır):
--   En sık verilen cevaplar:
--     select question_id, answer_key, count(*) from answers group by 1,2 order by 3 desc limit 50;
--   Listeye eklemeye aday cevaplar:
--     select * from unknown_answers order by times desc limit 50;
