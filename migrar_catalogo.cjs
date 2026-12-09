// Migração única: não renomeia nem altera as imagens originais.
const fs = require('node:fs');
const operacao = (tipo, parametros = {}) => ({tipo, ...parametros});
const escolher = (parametros = {}) => operacao('escolher_jogadores', {
  chave: 'alvo', quantidade: 1, incluir_atual: false,
  titulo: 'Escolha o jogador', ...parametros,
});
const saldo = (quantidade = 1, alvo = 'atual') => operacao('alterar_coins', {quantidade, alvo});
const afastar = (parametros = {}) => operacao('afastar', {ciclos: 1, alvo: 'atual', ...parametros});
const efeito = (descricao, parametros = {}) => operacao('efeito_temporario', {
  descricao, ciclos: 1, alvo: 'atual', ...parametros,
});
const resposta = (titulo, alternativas) => operacao('resposta', {titulo,
  opcoes: alternativas.map(([rotulo, regras], indice) => ({id: String(indice), rotulo, regras})),
});
const cumprir = regras => resposta('O jogador vai cumprir a ação ou beber?', [
  ['Cumprir a ação', regras], ['Beber', []],
]);
const resultado = (regras, titulo = 'Qual foi o resultado?') => resposta(titulo, [
  ['Conseguiu / aprovado', regras], ['Não conseguiu', []],
]);
const cronometro = (segundos, descricao) => operacao('cronometro', {segundos, descricao});

function regrasCearenses(numero) {
  return ({
    1: [cronometro(3600, 'Caixa de perguntas')],
    2: [afastar()],
    3: [escolher({incluir_atual: true}), afastar({alvo: 'alvo'})],
    7: [escolher({quantidade: 2})],
    13: [escolher({titulo: 'Quem está à sua frente?'})],
    29: [resposta('O jogador contou uma fofoca?', [
      ['Contou', []], ['Vai lavar a louça', [afastar()]], ['Não há louça: beber', []],
    ])],
    34: [cumprir([escolher(), efeito('Bajular a pessoa escolhida')])],
    45: [cumprir([escolher(), efeito('Paparazzi com o celular', {alvo: 'alvo'})])],
    47: [cronometro(60, 'Chorar')],
    54: [afastar()],
    58: [resposta('Há participantes bêbados?', [
      ['Selecionar', [escolher({chave: 'afastados', quantidade: 5, quantidade_variavel: true, incluir_atual: true,
        titulo: 'Quem está bêbado?'}), afastar({alvo: 'afastados'})]], ['Não há', []],
    ])],
    60: [efeito('Falar apenas com sinais')],
    71: [cumprir([efeito('Falar em outra língua')])],
    75: [cumprir([cronometro(3600, 'Stories da foto')])],
    76: [cumprir([efeito('Redes sociais com a pessoa à esquerda', {ciclos: 0, segundos: 1200}),
      cronometro(1200, 'Redes sociais')])],
    80: [escolher({quantidade: 2})], 83: [escolher()],
    86: [efeito('Falar apenas em francês', {ciclos: 2})],
    88: [efeito('Imitar uma galinha', {ciclos: 2})],
    91: [escolher()], 92: [efeito('Comunicar-se apenas piando')],
  })[numero] || [];
}

function regrasBrasileiras(numero) {
  return ({
    15: [cumprir([efeito('Falar em alemão')])],
    17: [escolher({chave: 'proximo', titulo: 'Quem compra a próxima carta?'}),
      operacao('escolher_proximo', {alvo: 'proximo'}), afastar()],
    23: [afastar({ciclos: 2})],
    26: [cumprir([efeito('Imitar o Sid')])],
    28: [cumprir([efeito('Imitar um publicitário de SP', {ciclos: 4})])],
    35: [efeito('Ficar sem falar', {ciclos: 3})],
    37: [afastar({extras_retorno: 2})],
    38: [escolher(), efeito('Servir a pessoa que comprou a carta', {ciclos: 5, alvo: 'alvo'})],
    40: [escolher(), efeito('Celular com a pessoa que comprou a carta', {ciclos: 3, alvo: 'alvo'})],
    44: [cronometro(10, 'Citar cinco capitais')],
    48: [cronometro(30, 'Citar vinte animais')],
    49: [efeito('Imitar o Bolsonaro')], 50: [cronometro(7, 'Fugir de toque físico')],
    51: [escolher(), efeito('Repetir as ações da pessoa que comprou a carta', {ciclos: 0, alvo: 'alvo'})],
    52: [cumprir([efeito('Falar com sotaque carioca', {ciclos: 3})])],
    53: [escolher({titulo: 'Quem está à sua frente?'}),
      efeito('Celular com a pessoa à frente', {ciclos: 0, segundos: 1800}), cronometro(1800, 'Celular emprestado')],
    57: [cronometro(30, 'Mímica')], 59: [escolher({quantidade: 3})],
    62: [escolher({titulo: 'Escolha a participante'}), efeito('Imitar um hétero top', {alvo: 'alvo'})],
    64: [cronometro(10, 'Citar cinco jogadores')], 75: [cronometro(15, 'Citar três capitais do Norte')],
  })[numero] || [];
}

function regrasHipoteticas(numero, texto) {
  if ([1, 2, 77, 78, 79, 80].includes(numero)) {
    const presentes = {
      1: [],
      2: [efeito('Ficar sem falar', {ciclos: 2})],
      77: [escolher(), efeito('Cumprir ação escolhida', {alvo: 'alvo'})],
      78: [escolher()],
      79: [escolher(), operacao('transferir_coin', {origem: 'alvo', destino: 'atual'})],
      80: [efeito('Falar em outro idioma')],
    };
    return [resposta('Shot ou presente misterioso?', [['Shot', []], ['Presente misterioso', presentes[numero]]])];
  }
  if (numero >= 4 && numero <= 17) {
    let rotulos = ['Sim', 'Não', 'Talvez'];
    let regras = [[], [], []];
    if ([4, 15, 16].includes(numero)) regras[0] = [saldo()];
    if ([6, 7, 8, 11, 14].includes(numero)) regras[1] = [saldo()];
    if (numero === 5) regras[2] = [afastar()];
    if (numero === 9) regras[0] = [escolher(), efeito('Bajular a pessoa escolhida')];
    if (numero === 10) {
      rotulos = ['Gato', 'Cachorro', 'Os dois'];
      regras = [[saldo()], [saldo(-1)], [afastar({proxima_participacao: true})]];
    }
    if (numero === 11) regras[0] = [saldo(-1)];
    if (numero === 12) {
      rotulos = ['Furries', 'Kpopers', 'Podcasters']; regras = [[], [escolher()], [saldo(-1)]];
    }
    if (numero === 13) regras[2] = [escolher(), efeito('Imitar a pessoa escolhida')];
    if (numero === 17) regras[2] = [saldo(-1)];
    return [resposta('Qual opção o jogador escolheu?', rotulos.map((rotulo, indice) => [rotulo, regras[indice]]))];
  }
  const especiais = {
    24: [resultado([saldo()], 'Todos concordaram?')],
    26: [cronometro(120, 'Relato'), resultado([saldo()], 'O jogador respondeu?')],
    30: [resultado([saldo()], 'A maioria concordou?')],
    34: [resultado([saldo()], 'O jogador respondeu?')],
    35: [cronometro(120, 'Palestrinha'), resultado([saldo()], 'O jogador respondeu?')],
    36: [resultado([saldo()], 'O jogador contou a história?')],
    37: [escolher()],
    38: [cronometro(60, 'Palestrinha'), resultado([saldo()], 'O jogador respondeu?')],
    49: [resultado([saldo()], 'O jogador contou a história toda?')], 50: [escolher()],
    53: [cronometro(60, 'Descrever a si mesmo'), resultado([saldo()])],
    54: [efeito('Palavra proibida escolhida pelo grupo', {ciclos: 4, alvo: 'todos'})],
    55: [operacao('inverter_sentido'), resultado([saldo()], 'O jogador respondeu / cumpriu?')],
    56: [operacao('guardar_carta', {transferivel: true, descricao: 'Passe livre: use ou presenteie', ao_usar: []})],
    57: [escolher({incluir_atual: true}), resultado([saldo()], 'O jogador cumpriu?')],
    58: [afastar({proxima_participacao: true}), operacao('comprar_extra', {quantidade: 1}),
      resultado([saldo()], 'O jogador cumpriu?')],
    59: [efeito('Palavra secreta escolhida pelos outros', {ciclos: 0})],
    60: [resposta('Há um ex na roda?', [['Sim: escolher', [escolher(),
      operacao('trocar_posicoes', {alvo: 'alvo'}), operacao('trocar_coins', {alvo: 'alvo'})]], ['Não', []]])],
    61: [efeito('Falar apenas em inglês ou espanhol', {ciclos: 3, recompensa: 1})],
    62: [escolher(), afastar({ciclos: 0, segundos: 600}), afastar({alvo: 'alvo', ciclos: 0, segundos: 600}),
      cronometro(600, 'Conversa reservada')],
    63: [escolher(), efeito('Desenho no rosto sem olhar', {ciclos: 0, alvo: 'alvo'})],
    64: [efeito('Celulares no centro com volume no máximo', {ciclos: 0, alvo: 'todos'}), resultado([saldo()], 'O jogador cumpriu?')],
    65: [afastar({imune: true})],
    66: [escolher(), resultado([saldo(), saldo(1, 'alvo')], 'O beijo aconteceu?')],
    67: [escolher({chave: 'vencedor', incluir_atual: true, titulo: 'Quem venceu o desafio de piscar?'}), saldo(1, 'vencedor')],
    68: [cronometro(60, 'Desafio do beijo'), resposta('Qual foi o resultado?', [
      ['Beijou outra pessoa', [escolher(), saldo(2), saldo(1, 'alvo')]],
      ['Não conseguiu', []], ['Beijou o parceiro: anulada', []],
    ])],
    69: [operacao('guardar_carta', {descricao: 'Miar e fazer PSPSPS', ao_usar: []})],
    70: [cronometro(60, 'Cena de filme'), resposta('Alguém acertou?', [
      ['Ninguém acertou', [saldo(2)]], ['Alguém acertou', [escolher({chave: 'vencedor'}), saldo(1, 'vencedor')]],
    ])],
    71: [resultado([saldo()], 'Todos aprovaram?')], 72: [resultado([saldo()], 'Todos aprovaram?')],
    73: [resposta('Alguém acertou a verdade?', [['Ninguém acertou', [saldo()]],
      ['Acertaram', [escolher({chave: 'vencedores', quantidade: 5, quantidade_variavel: true, titulo: 'Quem acertou?'}), saldo(1, 'vencedores')]]])],
    74: [efeito('Falar como dublagem de TV americana')], 75: [efeito('Falar através de mímica')],
  };
  if (especiais[numero]) return especiais[numero];
  if (texto.toLowerCase().includes('coin')) return [resultado([saldo()], 'O jogador respondeu / cumpriu?')];
  return [];
}

const caminho = 'assets/cartas.json';
const documento = JSON.parse(fs.readFileSync(caminho, 'utf8').replace(/^\uFEFF/, ''));
if (documento.versaoSchema === 2) throw Error('Catálogo já migrado; nenhuma alteração realizada.');
const novo = {versaoSchema: 2, baralhos: []};
const relacao = ['# Relação entre cartas e regras', '',
  'Textos e imagens originais preservados, exceto correção aprovada de BR42.',
  'HI03 original retirada por duplicação de HI02. IDs renumerados; caminhos das imagens preservados.',
  'Resultados e escolhas reais são informados pelo grupo. Não há pendências editoriais bloqueando cartas.', ''];
for (const [chave, cartas] of Object.entries(documento)) {
  const identificador = chave === 'baralho-cearense' ? 'bebaralho-cearense' : chave;
  const prefixo = {'bebaralho-cearense': 'CE', hipoteticamente: 'HI', 'bebaralho-br': 'BR'}[identificador];
  const baralho = {id: identificador, cartas: []};
  relacao.push(`## ${identificador}`, '', '| Carta | Imagem original | Comportamento |', '|---|---|---|');
  for (const original of cartas) {
    const numero = original.id;
    if (prefixo === 'HI' && numero === 3) continue;
    let texto = original.efeito;
    let nome = original.nome;
    if (prefixo === 'BR' && numero === 42) {
      nome = 'Fiuk vendendo guitarra';
      texto = 'Poste um storie dizendo que está vendendo sua guitarra para pagar o aluguel; se não conseguir, beba.';
    }
    let regras = prefixo === 'CE' ? regrasCearenses(numero) : prefixo === 'BR' ? regrasBrasileiras(numero) : regrasHipoteticas(numero, texto);
    if (!regras.length) regras = [operacao('orientacao', {texto})];
    const carta = {id: `${prefixo}${String(baralho.cartas.length + 1).padStart(2, '0')}`,
      baralhoId: identificador, nome, imagem: original.imagem.replace(/^\//, ''), texto,
      categoria: {action: 'acao', out: 'afastamento'}[original.tipo] || original.tipo,
      regras, pendencias: []};
    baralho.cartas.push(carta);
    relacao.push(`| ${carta.id} — ${nome} | ${numero} | ${regras.map(regra => regra.tipo).join(', ')} |`);
  }
  novo.baralhos.push(baralho);
  relacao.push('');
}
fs.writeFileSync(caminho, JSON.stringify(novo, null, 2) + '\n');
fs.writeFileSync('REGRAS_CARTAS.md', relacao.join('\n'));
