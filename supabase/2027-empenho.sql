-- Quadro de empenho no Início: quando a dívida será paga e se é uma conta avulsa com data marcada (IPVA, matrícula...).
-- vence_so_mes = só se sabe o mês (vence_em guarda o último dia dele).
-- Rodar uma vez no SQL Editor do Supabase, antes de publicar o index.html.
alter table public.patrimonio add column if not exists vence_em date;
alter table public.patrimonio add column if not exists vence_so_mes boolean not null default false;
alter table public.patrimonio add column if not exists compromisso boolean not null default false;
