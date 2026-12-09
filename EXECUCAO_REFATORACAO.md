# Execução da refatoração de partidas

Referência: PLANO_REFATORACAO_PARTIDAS.md e diretrizes visuais da conversa.
Execução autorizada pelo usuário em 14/11/2026. Usar português nos nomes novos,
preservar imagens, estrutura de pastas e alterações anteriores do checkout.

## Etapas e verificações

- [x] Catálogo: migrar JSON para versão 2, IDs únicos, caminhos válidos, BR42 fiel
  à imagem, retirar HI03 duplicada e renumerar somente IDs. Testar contagens
  97/79/76, existência das imagens e validação de regras.
- [x] Jogadores: IDs persistentes com migração de SharedPreferences, edição sem
  trocar identidade, configuração independente de assentos, turnos e início.
- [x] Partida: sorteio sem reposição, compra/resolução/fim de turno separados,
  decisões idempotentes, inversão e afastamentos por ciclos da mesa.
- [x] Regras: escolhas e respostas condicionais, extras, efeitos cumulativos,
  imunidade de HI65, coins limitados a zero e vitória com sete, cartas guardadas.
- [x] Interface: configurar 2 a 5 jogadores, decisões, efeitos, saldo, cronômetro
  que pausa em segundo plano e reinício limpo; manter seleção em três colunas.
- [x] Visual: branco/cinza/azul pastel, gradiente discreto, sombra suave, parallax
  com perspectiva/reflexo e retorno por mola, preservando arrasto de avanço.
- [x] Verificação: flutter test e flutter analyze; revisão final independente.

## Interfaces

CartaProvider carrega e valida o catálogo. CartaModel contém regras tipadas.
JogadoresController persiste cadastros. ConfiguracaoPartida separa roda física,
ordem e primeiro jogador. SorteadorController consome IDs sem reposição.
TurnosController controla sequência/ciclos. EfeitosController controla duração
e imunidade. PartidaController coordena comandos e decisões. SorteadorProvider
notifica a interface, sem repetir regras.

## Decisões de implementação

- Trabalhar no checkout atual para preservar as mudanças não commitadas; sem
  commits ou publicação durante a implementação.
- HI02 fica; HI03 sai do catálogo. Os IDs são renumerados, os caminhos das
  imagens são preservados para não trocar a ilustração de nenhuma carta.
- Resolver o último cartão antes de encerrar por falta de cartas; cartas
  guardadas podem ser utilizadas até esse encerramento, sem reciclar descarte.
- Retorno de afastamento ocorre na vez do alvo depois de transcorridos os
  ciclos exigidos. O ciclo termina ao retornar ao primeiro jogador; afastados
  também contam como posições percorridas. Inversão não altera assentos.
- HI58 agenda o afastamento para a próxima participação, preservando a compra
  extra imediata. Afastamento imediato cancela compras ainda pendentes.
- HI65 pula a participação e impede novos efeitos durante sua vigência;
  efeitos anteriores ficam preservados e suas durações continuam contando.
- Usos simultâneos de cartas guardadas são processados na ordem dos comandos,
  cada carta uma única vez. Interface permite uso fora do turno do dono.
- Na falta de alvos suficientes, pedir um alvo. Sem nenhum elegível, informar
  a impossibilidade e resolver sem bloquear a partida.
- Nenhuma escolha gera consentimento automático: resultados reais são
  informados pelo grupo quando alteram o estado da partida.
- Pedido adicional: histórico por botão e arrasto à direita. Rever não desfaz
  turnos, coins ou efeitos; voltar ao presente não consome outra carta. Também
  é possível rever a última carta após o encerramento, inclusive em monte unitário.
- Afastamentos e vencedores coletivos aceitam de um até todos os elegíveis;
  a redução para um alvo vale somente para escolhas de quantidade fixa.

## Progresso

Leitura do plano e das 12 respostas concluída. Checkout inicial com alterações
preexistentes; preservá-las durante a integração.

Catálogo: teste inicialmente falhou por ausência da versão 2; passou após a
migração. Persistência: cadastros antigos recebem IDs diferentes e persistentes;
editar nome/avatar preserva o ID. Os testes da partida cobrem extras, inversões,
afastamentos coletivos, imunidade, ausência de alvos e expiração por ciclos.

Revisão independente de código concluída. Três achados corrigidos e testados:
retomada após todos afastados por tempo; remoção do próximo jogador escolhido;
e seleção de vários vencedores. Os dois primeiros tiveram reprodução com teste
falhando antes da correção. O caso coletivo já havia sido identificado no teste
de afastamentos e corrigido durante a revisão.

Testes adicionais: parallax com retorno ao centro; histórico sem reaplicar coins;
cronômetros e efeitos pausados em segundo plano; configuração de jogadores pela
tela; encerramento e reinício; revisão após encerramento de monte unitário.

Validação final: 35 testes passaram com `flutter test test --no-pub
--concurrency=1 --timeout=30s --reporter expanded`; `flutter analyze --no-pub`
terminou sem apontamentos; `flutter build apk --debug --no-pub` compilou o APK
em `build/app/outputs/flutter-apk/app-debug.apk`. `git diff --check` não indicou
erros de whitespace. README atualizado com fluxo, regras, arquitetura, histórico,
parallax, catálogo e instruções para executar, testar e gerar o APK.

As alterações foram inicialmente mantidas no checkout. Depois da validação e
dos ajustes visuais, o usuário solicitou criar e enviar a branch `mudancas-CODEX`.

## Simplificação visual solicitada depois da refatoração

- Removidos os botões de navegação entre cartas, incluindo retorno ao presente;
  avançar e voltar usam somente arrastos. A tela de encerramento também aceita
  arrasto para rever a última carta.
- Removidos o aviso de histórico e os textos permanentes de instrução, rodada
  e sentido. A carta ganhou espaço; decisões necessárias continuam aparecendo.
- Efeitos, cartas guardadas, avisos e participantes ficam no menu superior.
- Coins aparecem somente no Hipoteticamente, inclusive na lista de participantes.
  O painel principal mostra apenas o saldo de quem está jogando.
- Criação de cronômetros visuais comentada no controller e acesso removido da
  interface. Afastamentos por tempo mantêm o controle interno e a pausa em
  segundo plano, evitando bloquear a partida quando todos estão afastados.
- README e testes atualizados para a navegação somente por gestos.

Validação da simplificação: 38 testes passaram, análise sem apontamentos e
rebuild instalado e aberto no celular 2207117BPG conectado ao PC.

## Paleta unificada

A página principal de baralhos/avatar passou a fornecer as cores compartilhadas
em `PaletaAplicativo`: fundo C5D1D9, cabeçalho A2B4C0, superfície D4DBE0,
destaque 173158, texto 333333 e branco. Telas de início, configuração, seleção,
partida, jogadores, Sobre, regras e modais usam a mesma paleta. Imagens de
cartas, avatares, capas e vídeo preservados.
