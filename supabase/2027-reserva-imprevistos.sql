-- Reserva para imprevistos no orçamento (percentual da sobra orçada, mês a mês)
-- Rodar uma vez no SQL Editor do Supabase.
create table if not exists public.orcamento_imprevistos (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null default auth.uid(),
  ano integer not null,
  mes integer not null,
  percentual numeric(5,2) not null default 0,
  created_at timestamp with time zone not null default now(),
  constraint orcamento_imprevistos_pkey PRIMARY KEY (id),
  constraint orcamento_imprevistos_user_id_ano_mes_key UNIQUE (user_id, ano, mes),
  constraint orcamento_imprevistos_mes_check CHECK (((mes >= 1) AND (mes <= 12))),
  constraint orcamento_imprevistos_percentual_check CHECK (((percentual >= 0) AND (percentual <= 100)))
);
alter table public.orcamento_imprevistos enable row level security;
alter table public.orcamento_imprevistos add constraint orcamento_imprevistos_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
create policy "Usuário gerencia sua reserva de imprevistos" on public.orcamento_imprevistos as PERMISSIVE for ALL to authenticated using ((auth.uid() = user_id)) with check ((auth.uid() = user_id));
