-- Holerite com o desenho do papel: código e referência de cada item; empresa, cargo, bases e link do PDF em detalhes.
-- Rodar uma vez no SQL Editor do Supabase, antes de publicar o index.html.
alter table public.holerites add column if not exists detalhes jsonb;
alter table public.holerite_itens add column if not exists codigo text, add column if not exists referencia text;
