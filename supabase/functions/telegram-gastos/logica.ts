// Regras do lançamento por áudio, sem rede: o que foi entendido -> lista para confirmar -> o que gravar.

export type Item = {
  descricao: string; valor: number | null; data: string; dataInformada: boolean;
  forma: string | null; cartaoFalado: string | null; cartao_id: string | null; parcelas: number;
  categoria_id: string | null; favorecido_id: string | null;
};
export type Listas = { categorias: any[]; favorecidos: any[]; cartoes: any[]; contas: any[] };

const MESES = ["janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho", "agosto", "setembro", "outubro", "novembro", "dezembro"];
export const FORMAS: Record<string, string> = { debito: "débito", pix: "Pix", cartao: "crédito", dinheiro: "dinheiro", ticket: "Ticket" };

export const normal = (t: string) => (t || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().replace(/[^a-z0-9]+/g, " ").trim();
export const html = (t: string) => (t || "").replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
export const real = (v: number) => "R$ " + v.toFixed(2).replace(".", ",").replace(/\B(?=(\d{3})+(?!\d))/g, ".");
const dm = (d: string) => d.slice(8, 10) + "/" + d.slice(5, 7);
const centavos = (v: number) => Math.round(v * 100) / 100;

export function nomeCategoria(id: string | null, categorias: any[]): string {
  const c = categorias.find((x) => x.id === id);
  if (!c) return "";
  const pai = c.parent_id && categorias.find((x) => x.id === c.parent_id);
  return pai ? pai.nome + " > " + c.nome : c.nome;
}
// Só as que se pode escolher: quem tem subcategoria não entra sozinha. Detalhe de holerite nunca é gasto do dia a dia
export function categoriasParaEscolher(categorias: any[]): string[] {
  return categorias.filter((c) => c.tipo === "despesa" && !categorias.some((s) => s.parent_id === c.id))
    .map((c) => nomeCategoria(c.id, categorias)).filter((n) => !/holerite/i.test(n)).sort();
}

function distancia(a: string, b: string): number {
  let ant = Array.from({ length: b.length + 1 }, (_, j) => j);
  for (let i = 1; i <= a.length; i++) {
    const at = [i];
    for (let j = 1; j <= b.length; j++) at[j] = Math.min(ant[j] + 1, at[j - 1] + 1, ant[j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1));
    ant = at;
  }
  return ant[b.length];
}
// Nome falado -> favorecido cadastrado. Em dúvida entre dois, não escolhe
export function acharFavorecido(falado: string, favorecidos: any[]): any | null {
  const d = normal(falado);
  if (d.length < 3) return null;
  const lista = favorecidos.map((f) => ({ f, n: normal(f.nome) })).filter((x) => x.n.length >= 3);
  const igual = lista.find((x) => x.n === d);
  if (igual) return igual.f;
  const dentro = lista.filter((x) => (" " + d + " ").includes(" " + x.n + " ")).sort((a, b) => b.n.length - a.n.length);
  if (dentro.length) return dentro[0].f;
  const contem = d.length >= 4 ? lista.filter((x) => (" " + x.n + " ").includes(" " + d + " ")) : [];
  if (contem.length === 1) return contem[0].f;
  if (contem.length > 1) return null;
  const c = d.replace(/ /g, "");
  if (c.length < 5) return null;
  const perto = lista.map((x) => { const n = x.n.replace(/ /g, ""); return { f: x.f, r: distancia(c, n) / Math.max(c.length, n.length) }; })
    .filter((x) => x.r <= 0.2).sort((a, b) => a.r - b.r);
  return perto.length && (perto.length === 1 || perto[0].r < perto[1].r) ? perto[0].f : null;
}

export function acharCartao(falado: string | null, cartoes: any[]): string | null {
  if (cartoes.length === 1) return cartoes[0].id;
  const palavras = normal(falado || "").split(" ").filter((p) => p.length > 2 && !["cartao", "credito", "banco"].includes(p));
  if (!palavras.length) return null;
  const batem = cartoes.filter((c) => { const n = " " + normal(c.nome) + " "; return palavras.every((p) => n.includes(" " + p + " ")); });
  return batem.length === 1 ? batem[0].id : null;
}

// Resposta do modelo -> itens conferidos. Nada do que ele devolve é aceito sem checar
export function montarItens(resposta: any, L: Listas, hoje: string, anteriores: Item[] = []): Item[] {
  const limite = new Date(Date.parse(hoje + "T12:00:00Z") - 90 * 864e5).toISOString().slice(0, 10);
  return (Array.isArray(resposta?.gastos) ? resposta.gastos : []).slice(0, 40).map((g: any) => {
    const ant = anteriores[Number(g.item_anterior) - 1];
    const descricao = String(g.lugar || "").trim().slice(0, 80) || "Gasto";
    const parcelas = Math.min(48, Math.max(1, Math.trunc(Number(g.parcelas)) || 1));
    let valor: number | null = Number(g.valor);
    if (!isFinite(valor) || valor <= 0 || valor > 1e6) valor = null;
    else valor = centavos(g.valor_por_parcela ? valor * parcelas : valor);
    const dataOk = /^\d{4}-\d{2}-\d{2}$/.test(g.data || "") && !isNaN(Date.parse(g.data)) && g.data <= hoje && g.data >= limite;
    const forma = FORMAS[g.forma] ? g.forma : null;
    const fav = acharFavorecido(descricao, L.favorecidos);
    const daFala = L.categorias.find((c) => c.tipo === "despesa" && normal(nomeCategoria(c.id, L.categorias)) === normal(g.categoria || ""));
    const padrao = fav && L.categorias.find((c) => c.id === fav.categoria_padrao_id && c.tipo === "despesa");
    // Na correção, a categoria que já estava na lista continua valendo se o modelo a repetiu
    const categoria = daFala && (g.categoria_falada || daFala.id === ant?.categoria_id) ? daFala : (padrao || daFala);
    const cartaoFalado = g.cartao ? String(g.cartao) : null;
    let cartao_id = forma === "cartao" ? acharCartao(cartaoFalado, L.cartoes) : null;
    if (forma === "cartao" && !cartao_id && ant?.cartao_id && !(cartaoFalado && cartaoFalado !== ant.cartaoFalado)) cartao_id = ant.cartao_id;
    return { descricao, valor, data: dataOk ? g.data : (ant ? ant.data : hoje), dataInformada: dataOk ? true : !!ant?.dataInformada,
      forma, cartaoFalado, cartao_id, parcelas: forma === "cartao" ? parcelas : 1,
      categoria_id: categoria?.id || null, favorecido_id: fav?.id || null };
  });
}

// Mesma conta do app (calcularFatura): depois do dia do fechamento, cai na fatura do mês seguinte
export function faturaDaCompra(data: string, cartao: any): { ano: number; mes: number } {
  let ano = Number(data.slice(0, 4)), mes = Number(data.slice(5, 7));
  if (Number(data.slice(8, 10)) > Number(cartao.dia_fechamento)) { mes++; if (mes > 12) { mes = 1; ano++; } }
  return { ano, mes };
}

export function falta(itens: Item[]): "valor" | "data" | "forma" | "cartao" | null {
  if (itens.some((i) => !i.valor)) return "valor";
  if (itens.some((i) => !i.dataInformada)) return "data";   // comprovante guardado: supor que foi hoje erra a data
  if (itens.some((i) => !i.forma)) return "forma";
  if (itens.some((i) => i.forma === "cartao" && !i.cartao_id)) return "cartao";
  return null;
}

export function textoDaLista(itens: Item[], L: Listas): string {
  const total = itens.reduce((t, i) => t + (i.valor || 0), 0);
  const linhas = itens.map((i, k) => {
    const cartao = L.cartoes.find((c) => c.id === i.cartao_id);
    let como = i.forma ? FORMAS[i.forma] : "❓ como pagou?";
    if (i.forma === "cartao") {
      if (cartao) { const f = faturaDaCompra(i.data, cartao); como += " " + cartao.nome + ", fatura de " + MESES[f.mes - 1]; }
      else como += " (❓ qual cartão?)";
      if (i.parcelas > 1) como += ", " + i.parcelas + "x";
    }
    const fav = L.favorecidos.find((f) => f.id === i.favorecido_id);
    return `${k + 1}. <b>${html(fav ? fav.nome : i.descricao)}</b> · ${i.valor ? real(i.valor) : "❓ valor"}\n` +
      `    ${i.dataInformada ? dm(i.data) : "❓ que dia?"} · ${html(como)}\n` +
      `    ${html(nomeCategoria(i.categoria_id, L.categorias) || "sem categoria")}`;
  });
  const f = falta(itens);
  const pergunta = f === "valor" ? "Falta o valor. Fale ou escreva, por exemplo: \"o 1 foi 45,90\"."
    : f === "data" ? "De que dia são os que estão com ❓? Toque abaixo ou responda, por exemplo: \"o 1 foi dia 18\"."
    : f === "forma" ? "Como você pagou os que estão com ❓?" : f === "cartao" ? "Em qual cartão?" : "Está certo?";
  return `🎙️ Entendi ${itens.length} ${itens.length === 1 ? "gasto" : "gastos"}, total <b>${real(total)}</b>\n\n${linhas.join("\n")}\n\n${pergunta}`;
}

export function botoes(lote: string, itens: Item[], L: Listas): any {
  const b = (text: string, d: string) => ({ text, callback_data: d + ":" + lote });
  const fim = [b("✏️ Corrigir", "corrigir"), b("❌ Descartar", "descartar")];
  const f = falta(itens);
  const linhas: any[] = [];
  if (f === "data") linhas.push([b("Hoje", "d-0"), b("Ontem", "d-1"), b("Anteontem", "d-2")]);
  else if (f === "forma") linhas.push([b("Débito", "f-debito"), b("Pix", "f-pix")], [b("Crédito", "f-cartao"), b("Dinheiro", "f-dinheiro"), b("Ticket", "f-ticket")]);
  else if (f === "cartao") for (const c of L.cartoes) linhas.push([b("💳 " + c.nome, "c-" + c.id.slice(0, 8))]);
  else if (!f) linhas.push([b("✅ Confirmar" + (itens.length > 1 ? " tudo" : ""), "confirmar")]);
  return { inline_keyboard: [...linhas, fim] };
}

export function paraGravar(itens: Item[], L: Listas, quem: string): { lancamentos: any[]; anotacoes: any[] } {
  const lancamentos: any[] = [], anotacoes: any[] = [];
  for (const i of itens) {
    const fav = L.favorecidos.find((f) => f.id === i.favorecido_id);
    const descricao = fav ? fav.nome : i.descricao;
    const base = { descricao, categoria_id: i.categoria_id, favorecido_id: i.favorecido_id };
    const nota = "🎙️ ditado no Telegram" + (quem ? " por " + quem : "");
    if (i.forma === "debito" || i.forma === "pix") {
      anotacoes.push({ ...base, data_compra: i.data, data_informada: i.dataInformada, valor: i.valor, forma_pagamento: i.forma, quem });
    } else if (i.forma === "cartao") {
      const cartao = L.cartoes.find((c) => c.id === i.cartao_id);
      const f = faturaDaCompra(i.data, cartao), n = i.parcelas, grupo = n > 1 ? crypto.randomUUID() : null;
      const cada = centavos(i.valor! / n);
      for (let p = 0; p < n; p++) {
        const m = f.mes - 1 + p, ano = f.ano + Math.floor(m / 12), mes = (m % 12) + 1;
        const dia = Math.min(n > 1 ? 15 : Number(cartao.dia_vencimento), new Date(Date.UTC(ano, mes, 0)).getUTCDate());
        lancamentos.push({ ...base, descricao: n > 1 ? `${descricao} (${p + 1}/${n})` : descricao,
          valor: p === n - 1 ? centavos(i.valor! - cada * (n - 1)) : cada,
          data: `${ano}-${String(mes).padStart(2, "0")}-${String(dia).padStart(2, "0")}`, data_compra: i.data,
          cartao_id: cartao.id, forma_pagamento: "cartao", observacao: nota,
          parcela_atual: n > 1 ? p + 1 : null, total_parcelas: n > 1 ? n : null, parcela_grupo_id: grupo });
      }
    } else {
      // Dinheiro não sai de nenhuma conta do app; Ticket sai da conta própria. Nenhum dos dois vem no extrato
      const ticket = i.forma === "ticket" ? L.contas.find((c) => /ticket|alimentac/.test(normal(c.nome))) : null;
      lancamentos.push({ ...base, valor: i.valor, data: i.data, conta_id: ticket?.id || null,
        forma_pagamento: i.forma === "ticket" ? "debito" : "dinheiro", observacao: nota, conciliado: true });
    }
  }
  return { lancamentos, anotacoes };
}

export function resumoGravado(itens: Item[]): string {
  const n = (fs: string[]) => itens.filter((i) => fs.includes(i.forma!)).length;
  const p: string[] = [];
  const espera = n(["debito", "pix"]), cartao = n(["cartao"]), direto = n(["dinheiro", "ticket"]);
  if (cartao) p.push(`💳 ${cartao} na fatura`);
  if (direto) p.push(`💵 ${direto} ${direto === 1 ? "lançado" : "lançados"} direto`);
  if (espera) p.push(`🏦 ${espera} ${espera === 1 ? "anotado, esperando" : "anotados, esperando"} o extrato`);
  return p.join("\n");
}
