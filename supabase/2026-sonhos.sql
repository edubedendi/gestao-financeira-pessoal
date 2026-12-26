-- Nossos sonhos (aba Patrimônio): o que a família quer realizar. Não entra no patrimônio líquido.
-- valor_ate: preenchido quando o custo é uma faixa. ordem: posição na fila (menor = primeiro; aceita fração).
-- Rodar uma vez no SQL Editor do Supabase, antes de publicar o index.html.
create table if not exists public.sonhos (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  nome text not null,
  valor numeric(14,2),
  valor_ate numeric(14,2),
  para_quem text,
  motivo text,
  ordem double precision not null default 1,
  realizado_em date,
  valor_realizado numeric(14,2),
  created_at timestamp with time zone not null default now(),
  constraint sonhos_pkey primary key (id),
  constraint sonhos_valor_check check (valor >= 0),
  constraint sonhos_valor_ate_check check (valor_ate is null or (valor is not null and valor_ate > valor)),
  constraint sonhos_valor_realizado_check check (valor_realizado >= 0)
);
create index if not exists sonhos_user_idx on public.sonhos (user_id);
alter table public.sonhos enable row level security;
create policy "Usuário gerencia seus sonhos" on public.sonhos as permissive for all to authenticated
  using (auth.uid() = user_id) with check (auth.uid() = user_id);
