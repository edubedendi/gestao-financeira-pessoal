-- Gastos ditados no Telegram (função telegram-gastos).
-- anotacoes: débito e Pix confirmados no Telegram, esperando a linha do extrato. Não mexem no saldo.
--   Pendente = lancamento_id nulo. Se o lançamento for apagado, a anotação volta a ficar pendente.
-- telegram_pessoas / telegram_lotes: uso interno do robô (sem política: só a service role acessa).
-- Rodar uma vez no SQL Editor do Supabase.
create table if not exists public.anotacoes (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  data_compra date not null,
  data_informada boolean not null default true,
  descricao text not null,
  valor numeric(14,2) not null,
  forma_pagamento text not null,
  categoria_id uuid references public.categorias(id) on delete set null,
  favorecido_id uuid references public.favorecidos(id) on delete set null,
  quem text,
  lancamento_id uuid references public.lancamentos(id) on delete set null,
  created_at timestamp with time zone not null default now(),
  constraint anotacoes_pkey primary key (id),
  constraint anotacoes_valor_check check (valor > 0),
  constraint anotacoes_forma_check check (forma_pagamento in ('debito', 'pix'))
);
create index if not exists anotacoes_pendentes_idx on public.anotacoes (user_id) where lancamento_id is null;
create index if not exists anotacoes_lancamento_idx on public.anotacoes (lancamento_id);
create index if not exists anotacoes_categoria_idx on public.anotacoes (categoria_id);
create index if not exists anotacoes_favorecido_idx on public.anotacoes (favorecido_id);
alter table public.anotacoes enable row level security;
create policy "Usuário gerencia suas anotações" on public.anotacoes as permissive for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

create table if not exists public.telegram_pessoas (
  id bigint not null,                         -- número interno da pessoa no Telegram
  user_id uuid not null references auth.users(id) on delete cascade,
  nome text,
  situacao text not null default 'pedido',
  created_at timestamp with time zone not null default now(),
  constraint telegram_pessoas_pkey primary key (id),
  constraint telegram_pessoas_situacao_check check (situacao in ('pedido', 'autorizada', 'recusada'))
);
alter table public.telegram_pessoas enable row level security;

create table if not exists public.telegram_lotes (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  update_id bigint not null,                  -- o Telegram pode reenviar a mesma mensagem
  chat_id bigint not null,
  mensagem_id bigint,
  quem text,
  itens jsonb not null default '[]'::jsonb,
  situacao text not null default 'lendo',
  corrigindo boolean not null default false,
  created_at timestamp with time zone not null default now(),
  constraint telegram_lotes_pkey primary key (id),
  constraint telegram_lotes_update_unico unique (update_id),
  constraint telegram_lotes_situacao_check check (situacao in ('lendo', 'aberto', 'confirmado', 'descartado', 'sem_gastos'))
);
create index if not exists telegram_lotes_abertos_idx on public.telegram_lotes (chat_id, created_at) where situacao = 'aberto';
alter table public.telegram_lotes enable row level security;

-- Grava tudo de uma vez, ou nada: tocar duas vezes em Confirmar não duplica.
create or replace function public.confirmar_lote_telegram(p_lote uuid, p_lancamentos jsonb, p_anotacoes jsonb)
returns boolean language plpgsql security invoker set search_path = '' as $$
declare v_user uuid;
begin
  update public.telegram_lotes set situacao = 'confirmado', corrigindo = false
   where id = p_lote and situacao = 'aberto' returning user_id into v_user;
  if v_user is null then return false; end if;
  insert into public.lancamentos (user_id, data, descricao, valor, tipo, categoria_id, favorecido_id, cartao_id, conta_id,
      forma_pagamento, observacao, data_compra, conciliado, parcela_atual, total_parcelas, parcela_grupo_id)
  select v_user, x.data, x.descricao, x.valor, 'despesa', x.categoria_id, x.favorecido_id, x.cartao_id, x.conta_id,
      x.forma_pagamento, x.observacao, x.data_compra, coalesce(x.conciliado, false), x.parcela_atual, x.total_parcelas, x.parcela_grupo_id
    from jsonb_to_recordset(p_lancamentos) as x(data date, descricao text, valor numeric, categoria_id uuid, favorecido_id uuid,
      cartao_id uuid, conta_id uuid, forma_pagamento text, observacao text, data_compra date, conciliado boolean,
      parcela_atual integer, total_parcelas integer, parcela_grupo_id uuid);
  insert into public.anotacoes (user_id, data_compra, data_informada, descricao, valor, forma_pagamento, categoria_id, favorecido_id, quem)
  select v_user, x.data_compra, x.data_informada, x.descricao, x.valor, x.forma_pagamento, x.categoria_id, x.favorecido_id, x.quem
    from jsonb_to_recordset(p_anotacoes) as x(data_compra date, data_informada boolean, descricao text, valor numeric,
      forma_pagamento text, categoria_id uuid, favorecido_id uuid, quem text);
  return true;
end $$;
revoke all on function public.confirmar_lote_telegram(uuid, jsonb, jsonb) from public, anon, authenticated;
grant execute on function public.confirmar_lote_telegram(uuid, jsonb, jsonb) to service_role;
