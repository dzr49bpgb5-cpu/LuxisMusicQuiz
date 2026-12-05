-- Hit-Duell: Bestenliste für neue Spielmodi freischalten (Sekunden-Raten, Jahrzehnt-Reise, Zufalls-Mix)
-- In Supabase unter "SQL Editor" komplett einfügen und auf "Run" klicken.

-- 1) Alte Prüfregeln für Spielmodus und Punkte entfernen (egal wie sie heißen)
do $$
declare c record;
begin
  for c in
    select con.conname
      from pg_constraint con
     where con.conrelid = 'public.scores'::regclass
       and con.contype = 'c'
       and (pg_get_constraintdef(con.oid) ilike '%mode%' or pg_get_constraintdef(con.oid) ilike '%points%')
  loop
    execute format('alter table public.scores drop constraint %I', c.conname);
  end loop;
end $$;

-- 2) Neue Regeln: erlaubte Spielmodi und sinnvolle Punktzahl
alter table public.scores add constraint scores_mode_check
  check (mode in ('time','year','artist','quiz','intro','reise','mix'));
alter table public.scores add constraint scores_points_check
  check (points between 0 and 1000);
