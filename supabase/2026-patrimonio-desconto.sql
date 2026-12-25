-- Desconto de negociação do bem (%): o total do Patrimônio considera o valor informado menos este percentual.
-- Veículos começam com 15%. Rodar uma vez no SQL Editor do Supabase, antes de publicar o index.html.
alter table public.patrimonio add column if not exists desconto_pct numeric(5,2) not null default 0;
alter table public.patrimonio drop constraint if exists patrimonio_desconto_check;
alter table public.patrimonio add constraint patrimonio_desconto_check check (desconto_pct >= 0 and desconto_pct <= 100);
update public.patrimonio set desconto_pct = 15 where tipo = 'veiculo';
