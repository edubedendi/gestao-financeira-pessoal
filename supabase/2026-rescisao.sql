-- Rescisão estimada (aba Holerite): só o que o holerite não traz. Uma linha por pessoa.
-- fgts_saldo/fgts_data: saldo para fins rescisórios do extrato do FGTS. emprego_anterior_desde: conta para o seguro-desemprego.
-- Rodar uma vez no SQL Editor do Supabase, antes de publicar o index.html.
create table if not exists public.rescisao_config (
  id uuid not null default gen_random_uuid(),   -- o backup semanal ordena por id
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  fgts_saldo numeric(12,2),
  fgts_data date,
  saque_aniversario boolean not null default false,
  emprego_anterior_desde date,
  constraint rescisao_config_pkey primary key (user_id),
  constraint rescisao_config_fgts_check check (fgts_saldo is null or (fgts_saldo >= 0 and fgts_data is not null))
);
alter table public.rescisao_config enable row level security;
create policy "Usuário gerencia sua rescisão" on public.rescisao_config as permissive for all to authenticated
  using (auth.uid() = user_id) with check (auth.uid() = user_id);
