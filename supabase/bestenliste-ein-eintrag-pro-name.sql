-- Hit-Duell: Bestenliste mit nur einem Eintrag pro Name und Liste
-- Liste = Spielmodus + Schwierigkeit + Rundenlänge. Es zählt immer der Rekord.
-- In Supabase unter "SQL Editor" komplett einfügen und auf "Run" klicken.

-- 1) Doppelte Einträge aufräumen: pro Name (Groß-/Kleinschreibung egal) und Liste
--    bleibt nur der beste, bei Gleichstand der ältere.
delete from public.scores s
using public.scores t
where lower(trim(s.name)) = lower(trim(t.name))
  and s.mode = t.mode and s.diff = t.diff and s.len = t.len
  and (s.points < t.points or (s.points = t.points and s.id > t.id));

-- 2) Ab jetzt kann es pro Name und Liste nur noch einen Eintrag geben.
create unique index if not exists scores_one_per_name
  on public.scores (lower(trim(name)), mode, diff, len);

-- 3) Eintragen läuft nur noch über diese Funktion:
--    neuer Name -> neuer Eintrag, besseres Ergebnis -> Rekord aktualisieren,
--    schlechteres Ergebnis -> bleibt wie es ist.
create or replace function public.submit_score(
  p_name text, p_mode text, p_diff text, p_len int, p_points int, p_device text default null)
returns table(r_id bigint, r_points int, r_improved boolean)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id bigint;
  v_old int;
begin
  p_name := trim(p_name);
  select s.id, s.points into v_id, v_old
    from public.scores s
   where lower(trim(s.name)) = lower(p_name)
     and s.mode = p_mode and s.diff = p_diff and s.len = p_len;

  if v_id is null then
    insert into public.scores (name, mode, diff, len, points, device)
    values (p_name, p_mode, p_diff, p_len, p_points, p_device)
    returning id into v_id;
    return query select v_id, p_points, true;
  elsif p_points > v_old then
    update public.scores s
       set points = p_points, created_at = now(), name = p_name, device = p_device
     where s.id = v_id;
    return query select v_id, p_points, true;
  else
    return query select v_id, v_old, false;
  end if;
end;
$$;

revoke all on function public.submit_score(text, text, text, int, int, text) from public;
grant execute on function public.submit_score(text, text, text, int, int, text) to anon, authenticated;

-- 4) Direktes Eintragen an der Funktion vorbei sperren (Lesen bleibt erlaubt).
drop policy if exists "Ergebnis eintragen" on public.scores;
revoke insert on public.scores from anon, authenticated;
