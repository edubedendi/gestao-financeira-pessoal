-- Anotações no Orçamento anual: numa célula (categoria + mês) ou na linha inteira (mes = 0)
-- Rodar uma vez no SQL Editor do Supabase.
create table if not exists public.orcamento_notas (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  ano integer not null,
  categoria_id uuid not null references public.categorias(id) on delete cascade,
  mes integer not null default 0,
  texto text not null,
  updated_at timestamp with time zone not null default now(),
  constraint orcamento_notas_pkey primary key (id),
  constraint orcamento_notas_unica unique (user_id, ano, categoria_id, mes),
  constraint orcamento_notas_mes_check check (mes >= 0 and mes <= 12)
);
alter table public.orcamento_notas enable row level security;
create policy "Usuário gerencia suas anotações do orçamento" on public.orcamento_notas as permissive for all to authenticated
  using (auth.uid() = user_id) with check (auth.uid() = user_id);
