-- Matriz GUT nos sonhos: notas de 1 a 5 em gravidade, urgência e tendência. Pontos = G × U × T (1 a 125).
-- As três notas ou nenhuma. Rodar uma vez no SQL Editor do Supabase, antes de publicar o index.html.
alter table public.sonhos add column if not exists gravidade smallint;
alter table public.sonhos add column if not exists urgencia smallint;
alter table public.sonhos add column if not exists tendencia smallint;
alter table public.sonhos drop constraint if exists sonhos_gut_check;
alter table public.sonhos add constraint sonhos_gut_check check (
  num_nulls(gravidade, urgencia, tendencia) in (0, 3)
  and gravidade between 1 and 5 and urgencia between 1 and 5 and tendencia between 1 and 5);
