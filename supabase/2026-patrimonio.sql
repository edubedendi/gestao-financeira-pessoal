-- Aba Patrimônio: bens e dívidas, com o histórico de valores de cada um.
-- Bem vendido ou dívida quitada: encerrado_em preenchido (sai do total, fica no histórico).
-- lancamentos.fora_do_resultado: dinheiro que entrou por venda de bem; conta no saldo, não no resultado do mês.
-- Rodar uma vez no SQL Editor do Supabase.
create table if not exists public.patrimonio (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  tipo text not null,
  nome text not null,
  credor text,
  observacao text,
  encerrado_em date,
  valor_encerramento numeric(14,2),
  lancamento_id uuid references public.lancamentos(id) on delete set null,
  created_at timestamp with time zone not null default now(),
  constraint patrimonio_pkey primary key (id),
  constraint patrimonio_tipo_check check (tipo in ('imovel', 'veiculo', 'outro', 'divida'))
);
create table if not exists public.patrimonio_valores (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  patrimonio_id uuid not null references public.patrimonio(id) on delete cascade,
  data date not null,
  valor numeric(14,2) not null,
  origem text,
  created_at timestamp with time zone not null default now(),
  constraint patrimonio_valores_pkey primary key (id),
  constraint patrimonio_valores_unico unique (patrimonio_id, data),
  constraint patrimonio_valores_valor_check check (valor >= 0)
);
create index if not exists patrimonio_lancamento_idx on public.patrimonio (lancamento_id);
alter table public.patrimonio enable row level security;
alter table public.patrimonio_valores enable row level security;
create policy "Usuário gerencia seu patrimônio" on public.patrimonio as permissive for all to authenticated
  using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "Usuário gerencia os valores do seu patrimônio" on public.patrimonio_valores as permissive for all to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id and exists (select 1 from public.patrimonio p where p.id = patrimonio_id and p.user_id = auth.uid()));
alter table public.lancamentos add column if not exists fora_do_resultado boolean not null default false;
