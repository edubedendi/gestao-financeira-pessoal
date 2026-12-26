-- Holerites: mais de um recibo por mês (salário, complemento, férias, 13º), com data de pagamento e FGTS.
-- As tabelas holerites e holerite_itens já existiam, vazias. Só registro: não gera lançamento.
-- Rodar uma vez no SQL Editor do Supabase, antes de publicar o index.html.
alter table public.holerites
  add column if not exists tipo text not null default 'salario',
  add column if not exists data_pagamento date not null,
  add column if not exists fgts numeric(12,2),
  drop constraint if exists holerites_user_id_mes_ano_key,
  add constraint holerites_recibo_key unique (user_id, ano, mes, tipo, data_pagamento),
  add constraint holerites_tipo_check check (tipo in ('salario', 'complemento', 'ferias', 'decimo_adiant', 'decimo'));
