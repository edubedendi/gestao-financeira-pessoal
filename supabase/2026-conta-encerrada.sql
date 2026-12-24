-- Encerrar conta: data em que a conta deixou de existir (ativo = false + encerrada_em).
-- Rodar uma vez no SQL Editor do Supabase.
alter table public.contas add column if not exists encerrada_em date;
