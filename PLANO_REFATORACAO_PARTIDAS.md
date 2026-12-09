
1. Como o projeto funciona hoje

O fluxo em uso é:

Escolher baralho → selecionar imagens → embaralhar → mostrar cartas → terminar

- SorteadorController monta caminhos usando quantidades fixas. A identidade de cada carta ainda é seu caminho de imagem.
- SorteadorProvider avisa a interface sobre mudanças.
- A seleção de cartas e o sorteio sem repetição já funcionam.
- A tela da partida controla animação e avanço, mas não conhece jogadores, turnos ou regras.
- PlayerSelectionPage salva nome e avatar no SharedPreferences, com limite de 5 jogadores. Não há ID estável, organização da roda ou escolha do primeiro jogador.
- Existe um CartaModel e um CartaProvider que lê JSON, mas não estão integrados ao jogo atual. Esse provider sorteia novamente entre as disponíveis, permitindo repetição.
- assets/cartas.json não está declarado nos assets do pubspec.yaml.

Encontrei estas inconsistências:

| Situação | Tratamento proposto |
|---|---|
| JSON com 97 CE, 80 HI e 76 BR; controller espera 77 BR | Quantidade passa a vir do catálogo. Não existe assets/bebaralho-br/77.png; não criar carta 77 por suposição. |
| Chave baralho-cearense | Padronizar como bebaralho-cearense. |
| Caminhos começam com /assets/ | Normalizar para assets/. Todas as imagens referenciadas existem após essa normalização. |
| IDs numéricos repetidos entre baralhos | Migrar para CE01…CE97, HI01…HI80 e BR01…BR76, mantendo também o identificador do baralho. |
| BR42 sem efeito e com nome divergente da imagem atual | Corrigir nome e texto somente após sua aprovação, conforme abaixo. |
| HI02 e HI03 têm texto idêntico | Manter como cartas distintas até você confirmar se é intencional. |
| Flags não representam corretamente o conteúdo | Substituir por regras explícitas, revisadas carta por carta. |

Exemplos do último problema: HI05 e HI10 podem afastar o jogador dependendo da resposta, mas interrompeOrdem está falso. BR35 marca interrupção de ordem, embora seu texto determine silêncio, sem dizer que perde a vez. CE34 menciona uma rodada, mas sua flag de duração está vazia.

2. Estrutura recomendada e tradeoffs

Sugiro esta divisão, sem mover arquivos ou criar novas pastas:

| Responsabilidade | Local proposto |
|---|---|
| Definições de carta, baralho e regras tipadas | Evoluir lib/models/carta_model.dart |
| Jogador com ID estável, nome e avatar | Evoluir lib/models/player_model.dart |
| Configuração e estado da partida | Novos arquivos em lib/models/ |
| Carregar e validar o catálogo, sem sortear | Refatorar o atual features/sorteador/provider/carta_provider.dart |
| Persistir jogadores e migrar cadastros antigos | Arquivo em features/sorteador/controller/, aproveitando a página existente |
| Embaralhar IDs selecionados e consumir cartas sem reposição | Manter SorteadorController com responsabilidade reduzida |
| Determinar próximo jogador, sentido e afastamentos | turnos_controller.dart, na pasta atual de controllers |
| Aplicar, suspender e encerrar efeitos | efeitos_controller.dart, na mesma pasta |
| Coordenar compras, decisões e encerramento | partida_controller.dart, na mesma pasta |
| Expor o estado à interface | Evoluir o SorteadorProvider existente |

O cadastro do jogador não deve guardar coins ou efeitos da partida. Essas informações pertencem ao estado daquela partida, referenciadas pelo ID do jogador.

Também manteria três dados separados:

- Roda física: IDs em ordem de assento; determina esquerda, direita e eventuais trocas de lugar.
- Ordem dos turnos: sequência de participação, mantida ou sorteada.
- Primeiro jogador: ponto de partida nessa sequência, escolhido ou sorteado independentemente.

O estado da partida guardaria: participantes, seleção de cartas, monte embaralhado, cartas consumidas, jogador atual, compras pendentes, decisões pendentes, efeitos ativos, cartas guardadas, coins e motivo de encerramento.

O principal tradeoff é ter alguns arquivos pequenos a mais, em troca de conseguir testar as regras sem abrir telas. Evitaria um sistema genérico de scripts: usaríamos um conjunto fechado de operações, como afastar, inverter_sentido, comprar_extra, alterar_coins, trocar_posicoes e guardar_carta.

Avançar uma carta e encerrar um turno seriam comandos diferentes. Uma compra extra permanece com o mesmo jogador. Uma regra ou decisão só pode ser aplicada uma vez, inclusive diante de toques repetidos.

A interface mostraria decisões na própria tela quando necessárias. Cartas que apenas orientam uma ação do mundo real não ganhariam uma confirmação adicional; o grupo realiza a ação e encerra o turno normalmente.
3. Proposta de evolução do JSON

Proponho um documento com versaoSchema, uma lista de baralhos e cartas contendo:

- Identidade: baralhoId + id.
- Apresentação: nome, imagem e texto original.
- Regras: operações tipadas, escolhas, alvos e consequências.
- Duração: evento inicial, unidade de contagem e evento de término.
- Conflitos: quais efeitos são incompatíveis e se devem ser substituídos ou suspensos.
- Revisão: ambiguidades pendentes, separadas das regras executáveis.

Estes exemplos mostram o formato. As pendências são editoriais e precisariam ser resolvidas antes de habilitar a execução automática da respectiva carta.

{
  "versaoSchema": 2,
  "baralhos": [
    {
      "id": "bebaralho-cearense",
      "cartas": [
        {
          "id": "CE03",
          "nome": "Glitter",
          "imagem": "assets/bebaralho-cearense/3.jpg",
          "texto": "Diga quem você acha que merece passar uma rodada fora do jogo e por quê. O escolhido fica uma rodada sem jogar.",
          "regras": [
            {
              "tipo": "escolher_jogadores",
              "chave": "afastado",
              "quantidade": 1,
              "elegibilidade": null
            },
            {
              "tipo": "afastar",
              "alvo": { "escolha": "afastado" },
              "duracao": {
                "quantidade": 1,
                "unidade": null,
                "inicio": null,
                "termino": null
              }
            }
          ],
          "pendencias": [
            "Pode escolher a si mesmo ou alguém já afastado?",
            "Definir contagem e retorno do afastamento."
          ]
        }
      ]
    },
    {
      "id": "hipoteticamente",
      "cartas": [
        {
          "id": "HI07",
          "nome": "Pergunta",
          "imagem": "assets/hipoteticamente/7.png",
          "texto": "Uma pessoa que tu não suporta quer sua ajuda, você ajudaria? Sim: beba. Não: ganhe um coin. Talvez: diga a situação que ajudaria.",
          "regras": [
            {
              "tipo": "resposta",
              "opcoes": [
                {
                  "id": "sim",
                  "consequencias": [
                    { "tipo": "orientacao", "texto": "Beba." }
                  ]
                },
                {
                  "id": "nao",
                  "consequencias": [
                    {
                      "tipo": "alterar_coins",
                      "alvo": { "referencia": "jogador_atual" },
                      "quantidade": 1
                    }
                  ]
                },
                {
                  "id": "talvez",
                  "consequencias": [
                    {
                      "tipo": "orientacao",
                      "texto": "Diga a situação que ajudaria."
                    }
                  ]
                }
              ]
            }
          ],
          "pendencias": []
        },
        {
          "id": "HI55",
          "nome": "Coringa",
          "imagem": "assets/hipoteticamente/55.png",
          "texto": "VOLTOU! Troca o sentido do jogo: se está horário, agora é anti-horário. (Coin.)",
          "regras": [
            { "tipo": "inverter_sentido" }
          ],
          "pendencias": [
            "Confirmar a consequência da indicação '(Coin.)'."
          ]
        },
        {
          "id": "HI69",
          "nome": "Desafio",
          "imagem": "assets/hipoteticamente/69.png",
          "texto": "Em algum momento do game você deve miar e todos os outros devem fazer \"PSPSPS\". O último a falar deve virar a bebida. Fique com esta carta até que aconteça.",
          "regras": [
            {
              "tipo": "guardar_carta",
              "alvo": { "referencia": "jogador_atual" },
              "consumir_apos_uso": true,
              "momento_de_uso": null,
              "ao_usar": [
                {
                  "tipo": "orientacao",
                  "texto": "Mie. Os outros participantes devem fazer PSPSPS; o último vira a bebida."
                }
              ]
            }
          ],
          "pendencias": [
            "Confirmar se pode ser usada durante o turno de outra pessoa."
          ]
        }
      ]
    }
  ]
}

Para BR37, a regra estruturada combinaria afastamento + evento de retorno + duas compras no turno de retorno + política de conflito. Não preencheria esses campos antes de esclarecer o significado de rodada e de “sobrescreve as outras”.

Durações usariam unidades específicas, por exemplo: participacoes_do_alvo, ciclos_da_mesa, tempo_real, ate_uso e ate_fim_da_partida. Os eventos inicial e final seriam explícitos; não apenas rodadas: 3.

Para a BR42, a imagem atual contém “Fiuk vendendo guitarra” e a instrução de postar um storie dizendo que vende a guitarra para pagar o aluguel; caso não consiga, beber. Proponho:

- Nome: Fiuk vendendo guitarra.
- Texto: transcrição fiel da imagem atual.
- Regra: orientação ao grupo, sem inventar pontuação ou efeito sobre turnos.

Você autoriza essa correção da BR42 e a migração do JSON para o formato proposto, depois de fecharmos as decisões abaixo?

4. Decisões que realmente mudam o jogo

Estas são as respostas necessárias, com os casos reais que motivam cada uma:

1. Rodada e afastamento. “Uma rodada sem jogar” significa perder a próxima participação do jogador ou ficar fora até terminar um ciclo da mesa? ate terminar o ciclo da mesa e voltar pra vez dele. O turno em que recebe a carta conta? sim BR17 diz “volte na próxima rodada”, enquanto CE02 diz “passe uma rodada sem jogar”: são equivalentes? sim é a mesma coisa. Recomendo distinguir explicitamente essas situações no JSON.

2. Contagem com inversões e escolhas de próximo jogador. Se rodada for um ciclo da mesa, ele termina quando todos tiveram uma oportunidade ou quando a vez retorna ao primeiro jogador?  Participações puladas contam? Isso evita durações imprevisíveis após HI55 e BR17. a rodada ou o ciclo de mesa sao a mesma coisa, a ideia é que as pessoas vao estar em uma roda, o primeiro começa e depois vai seguindo no sentido horario, isso vai acontecer de em algum momento voltar para o jogador inicial e esse é o final do ciclo .

3. Retorno e compras extras. Em BR37, “puxe duas cartas” significa duas no total no turno de retorno? significa que ele vai ter que pegar mais duas cartas naquele momento. Em HI58, “uma carta extra nesta rodada” deve ser comprada imediatamente, no mesmo turno? imediatamente. Extras podem gerar outros extras? podem, depende da carta que vem depois. Se a carta afastar quem ainda tem compras pendentes, essas compras continuam ou são canceladas? sao canceladas.

4. Escolher o próximo jogador e inverter. Em BR17, o escolhido recebe um turno completo? sim. Depois dele, seguimos a partir de sua posição ou retomamos a sequência interrompida?a partir da sua posição. A inversão de HI55 vale já para o próximo turno? Recomendo que inverter nunca altere a roda física. inverter só vai mudar a ordem do jogo para ser exatamente o contrario, tipo a carta de inverter do UNO.

5. Fim do monte. Se faltar carta para uma compra extra, recomendo resolver as cartas disponíveis, informar a compra não atendida e encerrar após resolver a última carta, sem reciclar o descarte. Concorda? faz como quiser. Cartas guardadas ainda poderiam ser usadas antes desse encerramento? pode.
6. Conflitos e afastados. “Sobrescreve as outras”, em BR35 e BR37, cancela todos os efeitos daquele jogador ou apenas os incompatíveis? Efeitos substituídos voltam depois? Durante afastamento, durações continuam contando? O afastado ainda pode ser alvo, votar ou sofrer consequências coletivas? HI65 impede interação, mas não diz explicitamente que perde a vez. os efeitos são cumulativos. no caso da HI65 é só como se o jogador tivesse virado uma pedra e nao conseguisse se mover ou interagir entao nenhuma das outras cartas vai fazer efeito nele enquanto nao passar o tempo de ser uma pedra. 
7. Coins, vitória e pontuação. As imagens de regras do Hipoteticamente dizem 7 coins para vencer. Isso deve encerrar automaticamente a partida? sium, deve avisar quem ganhou e encerrar “Ponto” e “coin” significam a mesma coisa? sim. O saldo pode ficar negativo? não, deve zerar.. As marcações isoladas “(Coin.)” concedem quanto e em qual condição? as que tem coin deve aparecer um botão na tela para que o usuario deposite a resposta da pessoa, qual opção ela escolheu. Há cartas dizendo “não vale nada” e, ao mesmo tempo, contendo essa marcação. significa que se a pessoa responder ela ganha uma coin. também deve contar como coin caso a pessoa responda (ação manual do usuario).

8. Cartas guardadas. Podem ser usadas fora do próprio turno? O que acontece se dois jogadores quiserem usar ao mesmo tempo? HI69 explicitamente fica guardada; HI56 permite usar ou presentear, mas não define claramente armazenamento, transferência ou validade. podem ser usadas ao mesmo tempo. 
9. Roda física e participantes. Mantemos o limite de cinco? sim Qual o mínimo para começar? 2. Jogadores podem entrar ou sair no meio? se for o hipoteticamente entao não pode entrar no meio. mas os outros podem.. HI60 manda trocar de lugar e pontos: a troca altera somente os assentos ou também a ordem dos turnos? somente os assentos. Como identificar “a pessoa à frente” quando há número ímpar? nesse caso deixe que a pessoa diga quem é o jogador no app.. Para escolhas de duas ou três pessoas, qual a regra quando não existem alvos suficientes? escolhe um só.
10. Durações em minutos e decisões do grupo. CE76 prevê 20 minutos, BR53 prevê 30 e outras cartas trazem desafios de segundos/minutos. O app deve cronometrar esses períodos? sim, deve ter um botão de cronometro que mostra na tela, pode ser um modal. A contagem pausa ao colocar o app em segundo plano? sim. Para desafio, votação ou cumprimento de efeito com recompensa, proponho o grupo informar o resultado somente quando isso afetar coins, turnos ou efeitos. ok
11. Regras adicionais do Hipoteticamente. Suas imagens de regras separam perguntas, desafios e coringas e também mencionam saída do jogo por mentira. Usaremos um único monte embaralhado, como hoje, ou escolha de categoria? unico monte. A saída por mentira entra no controle do app? não. Essas regras não estão modeladas nas cartas atuais.
12. Conteúdo pendente. HI02 e HI03 permanecem duas cartas iguais? Para conteúdos ainda ambíguos, recomendo bloquear a automação até revisão, em vez de executar só parte da consequência silenciosamente. a HI02 e HI03 sao iguais, mas deve haver somente UMA delas. pode remover uma e excluir e atualizar os numeros. 

5. Migração em etapas, mantendo o app funcional

1. Fechar as decisões e aprovar o JSON. Produzir a relação carta → comportamento → pendências, preservando os textos originais.
2. Introduzir o catálogo validado. Corrigir identificadores, caminhos e BR42; declarar o asset; trocar as quantidades fixas pela leitura do JSON. Manter a seleção em três colunas e as animações atuais.
3. Migrar jogadores. Gerar IDs estáveis para os cadastros existentes e preservá-los ao editar nome/avatar. Acrescentar configuração da roda, ordem e primeiro jogador na página existente.
4. Introduzir a partida e os turnos básicos. Separar comprar, resolver e encerrar turno. Manter o sorteio sem reposição e o encerramento do monte.
5. Adicionar as regras por grupos. Primeiro escolhas e consequências condicionais; depois afastamentos, inversões, compras extras, efeitos temporários, conflitos, coins e cartas guardadas. Cada grupo entra com testes.
6. Integrar a interface e retirar a lógica duplicada. Mostrar jogador atual, compras pendentes e efeitos; bloquear avanço apenas diante de decisões necessárias. Reiniciar criando um estado de partida novo.

A validação incluirá os cenários que você pediu, além de todos afastados, ausência de alvos suficientes, toque duplicado, compra extra sem cartas e expiração de efeitos após inversão. No reinício, a configuração poderá ser reaproveitada, mas coins, afastamentos, efeitos, decisões e cartas guardadas da partida anterior serão descartados