# Bebaralho Cearense

Aplicativo Flutter para jogar Bebaralho Cearense, Hipoteticamente e Bebaralho BR. O jogo foi idealizado em 2021, e o aplicativo também serve como projeto de estudo em Flutter.

## Como jogar

1. Escolha um baralho e, se desejar, toque em **Editar baralho**. A seleção tem três colunas; toque para incluir ou remover e segure para ampliar.
2. Toque na capa do baralho para configurar de **2 a 6 jogadores**, com nomes e avatares. Os cadastros ficam salvos no aparelho.
3. Organize os assentos da roda, a ordem dos turnos e o primeiro jogador. A ordem e o primeiro jogador podem ser sorteados separadamente.
4. Toque em **COMEÇAR**. A tela destaca a carta e quem joga, mostrando uma indicação quando houver compra extra pendente e, somente no Hipoteticamente, os coins.
5. Responda às decisões solicitadas pelo aplicativo. Ações presenciais são realizadas pelo grupo; resultados são informados quando afetam o estado do jogo.
6. Deslize a carta para a esquerda para avançar, comprar uma extra pendente ou encerrar o turno. Deslize para a direita para rever a carta anterior. A navegação entre cartas não usa botões.

As cartas são consumidas sem reposição. Quando o monte termina, o aplicativo informa compras extras que não puderam ser atendidas e encerra após a resolução da última carta. **Nova partida** reaproveita a configuração, mas descarta coins, efeitos, afastamentos, decisões e cartas guardadas da partida anterior.

## Recursos da partida

- Turnos com sentido horário ou anti-horário, escolha do próximo jogador e afastamentos por ciclos da mesa.
- Roda física separada da ordem dos turnos: trocar assentos não muda a sequência de participação.
- Compras extras imediatas no mesmo turno. Afastamento imediato cancela compras ainda pendentes.
- Efeitos cumulativos, com imunidade temporária para o desafio da pedra do Hipoteticamente.
- Coins com saldo mínimo zero. No Hipoteticamente, alcançar **7 coins** anuncia o vencedor e encerra a partida.
- Cartas guardadas utilizáveis fora do próprio turno; cartas transferíveis podem ser presenteadas. Cada uso é consumido uma única vez.
- Resultados de desafios e votações informados pelo grupo, sem atribuir recompensas automaticamente por ações que o aplicativo não consegue observar.
- Cronômetros visuais desativados e sua criação comentada no código. O controle interno dos afastamentos por tempo permanece ativo e pausa quando o aplicativo sai do primeiro plano.
- Abra **Opções da partida → Participantes** para adicionar jogadores no Cearense e no BR, inclusive ao jogar sem ordem. No Hipoteticamente, novas entradas ficam para a próxima partida. Em partidas com ordem, a saída mantém o mínimo de dois participantes e o jogador atual deve passar a vez antes de sair.

## Cartas anteriores e efeito 3D

Deslize para a direita para rever cartas já jogadas e para a esquerda para avançar até a carta atual. Também é possível rever cartas após o encerramento. A tela não exibe aviso de histórico nem botões de navegação.

O histórico serve para consulta: **não desfaz turnos, não altera coins e não reaplica regras**. O saldo de coins aparece somente no Hipoteticamente. Efeitos, cartas guardadas e participantes ficam no menu de opções do canto superior, liberando espaço para a carta.

As cartas acompanham o toque com inclinação nos eixos X e Y, perspectiva, reflexo discreto e retorno por mola ao soltar. O efeito respeita a preferência do sistema por animações reduzidas. As imagens e suas proporções são preservadas.

Todas as páginas e modais compartilham a paleta da página principal, com fundo cinza-azulado (`#C5D1D9`), cabeçalhos (`#A2B4C0`), superfícies (`#D4DBE0`), branco e destaques em azul-escuro (`#173158`). As cores ficam centralizadas em `PaletaAplicativo`, no arquivo `lib/core/theme/theme.dart`.

## Catálogo

O arquivo `assets/cartas.json`, declarado no `pubspec.yaml`, é a fonte de cartas e regras. O formato atual usa `versaoSchema: 2`, IDs únicos e operações estruturadas.

| Baralho | Cartas | IDs |
|---|---:|---|
| Bebaralho Cearense | 98 | CE01 a CE98 |
| Hipoteticamente | 79 | HI01 a HI79 |
| Bebaralho BR | 76 | BR01 a BR76 |

A antiga HI03 foi retirada do catálogo por duplicar HI02. Os IDs seguintes foram renumerados; **os caminhos das imagens continuam com os números originais**, evitando trocar ilustrações. A BR42 tem o nome e a instrução de “Fiuk vendendo guitarra”, de acordo com sua imagem atual. Nenhuma BR77 foi criada.

A relação entre cartas e comportamentos está em [REGRAS_CARTAS.md](REGRAS_CARTAS.md). O script `migrar_catalogo.cjs` registra a migração do formato legado e impede reaplicá-la sobre um catálogo já migrado; não é necessário executá-lo para usar o aplicativo.

## Estrutura

```text
lib/
  main.dart
  core/theme/theme.dart
  models/
    carta_model.dart           # Cartas e regras tipadas
    player_model.dart          # Cadastro e identidade dos jogadores
    partida_model.dart         # Configuração, decisões e estado da partida
  features/
    home/home_page.dart
    sorteador/
      controller/
        sorteador_controller.dart  # Seleção e consumo do monte
        jogadores_controller.dart  # Persistência e migração dos cadastros
        turnos_controller.dart     # Ordem, sentido e ciclos
        efeitos_controller.dart    # Duração, afastamentos e imunidade
        partida_controller.dart    # Coordenação das regras e decisões
        sorteador_provider.dart    # Notificações, histórico e ciclo de vida
      provider/carta_provider.dart # Carregamento e validação do catálogo
      presentation/
        pages/                     # Configuração, seleção e partida
        widgets/
          carta_widget.dart        # Imagem e interação 3D
          painel_partida.dart      # Decisões e acesso aos detalhes da partida
assets/cartas.json
test/
```

O projeto utiliza Flutter/Dart, `material_ui`, Provider, SharedPreferences, `video_player` e `package_info_plus`. Nomes novos priorizam português; convenções do Flutter e sufixos como `controller` e `provider` são mantidos.

## Executar

Instale Flutter e os componentes indicados por `flutter doctor`, com versões compatíveis com o `pubspec.yaml`. Para Android, configure o Android SDK e o ambiente Java exigido pela instalação do Flutter.

```sh
flutter pub get
flutter doctor
flutter devices
flutter run
```

## Validar

```sh
flutter analyze
flutter test
```

Os testes cobrem catálogo e imagens, migração de jogadores, decisões repetidas, inversões, afastamentos coletivos, imunidade, falta de alvos, compras extras sem cartas, coins e vitória, efeitos após inversão, afastamentos temporizados em segundo plano, reinício, configuração pelas telas, navegação por arrasto, ausência de controles desativados, coins exclusivos do Hipoteticamente e parallax.

## Gerar APK de depuração

```sh
flutter build apk --debug
```

Saída: `build/app/outputs/flutter-apk/app-debug.apk`.

O planejamento e as decisões de implementação estão em [PLANO_REFATORACAO_PARTIDAS.md](PLANO_REFATORACAO_PARTIDAS.md) e [EXECUCAO_REFATORACAO.md](EXECUCAO_REFATORACAO.md).
