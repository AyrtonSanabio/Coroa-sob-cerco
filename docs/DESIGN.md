# Coroa sob Cerco - Documento de design

## Premissa

O jogador protege um rei no centro de uma fortaleza medieval fantastica. Quatro estradas convergem para o trono. Uma entrada comeca ativa e as demais abrem nas ondas 6, 11 e 16. Se qualquer inimigo tocar diretamente no rei, a tentativa termina.

O jogador combina duas formas de defesa:

1. Torres permanentes e invulneraveis, construidas apenas nos intervalos.
2. Um heroi movido por clique, que para em uma posicao e ataca automaticamente como uma torre ambulante.

## Estrutura da tentativa completa

- Preparacao sem cronometro.
- Combate em tempo real com relogio de tempo decorrido, sem derrota por tempo.
- Chefes possuem Determinacao: controles repetidos perdem duracao ate ativarem uma janela de imunidade.
- Escolha de uma entre quatro cartas depois de cada onda, com uma carta travavel durante o rerrolamento.
- Chefes nas ondas 5, 10, 15 e 20.
- Vitoria formal na onda 20, com opcao de continuar no modo infinito.
- A cada cinco ondas infinitas, o jogador recebe uma bencao e os inimigos recebem uma mutacao.

## Mapa

- Base 2D vista de cima com modelos 3D ortograficos sobrepostos sem alterar colisao, rotas ou selecao.
- Quatro pontos internos cobrem mais de uma estrada.
- Tres pontos especificos por estrada.
- Total planejado: 16 pontos de construcao.
- Torres normalmente sao vendidas por 75% do investimento. Direitos de Salvamento devolvem 100%, mas bloqueiam o ponto durante uma onda.

## Classes de heroi

As tres classes ficam disponiveis desde o inicio no jogo completo.

### Guardiao

- Defesa aumentada enquanto permanece parado.
- Golpe Sismico: dano e atordoamento ao redor do heroi.
- Investida Real: deslocamento direcionado que atordoa inimigos atravessados.
- Julgamento da Coroa: grande dano e controle em uma area ampla.

### Artifice

- Aumenta a velocidade das torres proximas.
- Coloca armadilhas temporarias.
- Acelera uma torre escolhida.
- Invoca uma maquina de guerra temporaria.

### Feiticeiro

- Ataques causam pequenas explosoes.
- Cria um campo de lentidao.
- Amaldicoa inimigos para receberem mais dano.
- Invoca uma chuva de meteoros.

O heroi nao bloqueia rotas. Apenas inimigos especificos conseguem ataca-lo enquanto continuam avancando. Ao morrer, ele reaparece depois de alguns segundos.

## Torres completas

### Torre de Arqueiros

- Patrulheiros: velocidade, disparos multiplos e criticos.
- Grande Balista: alcance, dano alto e perfuracao.

### Bombarda

- Morteiro Alquimico: explosoes amplas e fogo persistente.
- Grande Trebuchet: disparos lentos, impacto e atordoamento.

### Torre da Tempestade

- Pinaculo Relampejante: correntes entre muitos inimigos.
- Sino do Trovao: controle e atordoamentos fortes.

### Torre Solar

- Farol do Julgamento: feixe concentrado crescente.
- Prisma Sagrado: feixes divididos entre varios alvos.

### Cripta Necromante

- Legiao Ossea: recolhe almas e as converte em disparos espectrais adicionais.
- Poco de Maldicoes: aplica e espalha vulnerabilidade.

### Estandarte Real

- Estandarte de Guerra: aura de dano e cadencia para torres proximas.
- Casa da Moeda: gera ouro ao concluir ondas.

### Bastiao de Gelo

- Glaciar: lentidao intensa e controle de grupos terrestres.
- Canhao de Cristal: estilhaca inimigos que ja estejam lentos.

### Poleiro Draconico

- Dragao de Fogo: explosoes e queimadura persistente.
- Dragao da Tempestade: relampagos encadeados e cargas condutivas.

Cada torre possui cinco niveis: construcao, melhoria basica, especializacao no nivel 3, mecanismo no nivel 4 e escolha entre duas maestrias no nivel 5. Nao existem resistencias de dano; a escolha depende de alcance, cadencia, area, controle, suporte, economia e prioridade de alvo.

## Economia roguelite

Ouro vem de inimigos derrotados e do bonus de conclusao da onda. Nao existe uma construcao economica basica. A economia agressiva surge por cartas, por exemplo:

- Torres geram ouro ao terminar a onda.
- Abates de determinados tipos de torre pagam recompensas adicionais.
- Ouro guardado rende juros.
- Contratos aumentam a renda futura sem melhorar o dano imediato.
- Leilao permite comprar uma carta rejeitada por 120 ouro.
- Rerrolamentos podem ser gratuitos em troca de +5% de vida na onda seguinte.
- Comuns podem pagar menos para multiplicar recompensas de elites, draconianos e chefes.
- Seguro permite ressuscitar o heroi imediatamente por 500 ouro.
- Juros da Casa Real pagam 8 por centena, mas construir uma torre zera os juros daquela preparacao.

Escolher economia deixa as proximas ondas mais perigosas, mas pode criar uma vantagem exponencial se o jogador sobreviver. A intencao e permitir partidas em que um bom conjunto economico compre muitos upgrades, sem garantir que o investimento sobreviva ao curto prazo.

## Cartas

- Quatro opcoes depois de cada onda, escolhidas da biblioteca global aleatoria.
- Pelo menos uma melhoria de torre em cada oferta.
- O jogador pode travar uma carta para preserva-la durante um rerrolamento.
- Um novo sorteio gratuito a cada cinco ondas.
- Raridades comum, rara e lendaria.
- Chefes concedem uma escolha normal de carta e uma Reliquia separada que define a construcao da partida.
- Cartas possuem tres graus; ao atingir o terceiro, ramificam entre duas evolucoes.
- Categorias visiveis ativam bonus ao atingir duas e quatro cartas.

Categorias iniciais: Disparos, Cerco, Guardiao e Realeza. Cartas devem priorizar alteracoes de comportamento e combinacoes, usando aumentos numericos apenas como apoio.

Combinacoes transformativas implementadas:

- Campo Estatico: inimigos eletrificados ficam condutivos e Bombardas detonam a carga.
- Cacada Premiada: um alvo marcado vale muito ouro, mas recebe vida adicional.
- Flechas Incendiarias: Arqueiros espalham o fogo aplicado por Bombardas.
- Flechas do Relampago: Arqueiros podem eletrificar alvos.
- Linha de Comando: torres proximas do heroi recebem cadencia.
- Marcha Forcada: ondas concedem mais ouro, mas inimigos ficam mais rapidos.

## Faccoes

Cinco faccoes existem no conjunto completo. Cada tentativa, depois da introducao, escolhe quatro delas para ocupar as quatro entradas.

- Legiao de Ferro: escudos e maquinas de cerco.
- Clas Selvagens: velocidade, grandes grupos e divisao de unidades.
- Corte dos Mortos: ressurreicao.
- Conclave Rubro: feiticeiros que fortalecem e transportam aliados.
- Dominio Draconico: draconianos, feiticeiros draconianos, wyverns e um grande dragao.

Unidades voadoras seguem as rotas, mas ignoram efeitos no chao. Apenas arqueiros, feiticeiros, draconianos e outras unidades marcadas atacam o heroi.

## Progressao permanente

- Renome libera cartas alternativas, aparencias, registros, velocidades, checkpoints e niveis de ameaca.
- Nao existem aumentos permanentes diretos de dano.
- `2x` e liberado ao derrotar o primeiro chefe.
- `4x` e liberado ao vencer a onda 20.
- Inicios nas ondas 6, 11 e 16 usam pacotes com aproximadamente 90% do poder esperado para aquele ponto.
- Partidas iniciadas por checkpoint possuem pontuacao separada.
- Niveis de ameaca aumentam o ganho de Renome e liberam medalhas, visuais e titulos.

Quando um inimigo entra na zona critica do rei, a velocidade retorna automaticamente para `1x`.

## Direcao visual

- Medieval fantastico hibrido: tabuleiro e indicadores em 2D, com personagens, torres e aderecos 3D texturizados vistos por camera ortografica.
- Animacoes curtas em quatro direcoes para herois e inimigos.
- Torres quase estaticas, com projeteis e efeitos carregando a leitura do ataque.
- Interface de pergaminho, pedra escura, ouro envelhecido e vermelho real.

## Direcao sonora

- Trilha medieval discreta e continua entre menu e partida.
- Efeitos distintos para interface, economia, ondas, torres, classes, perigo e resultados.
- Disparos usam limites de repeticao para manter a leitura em `2x` e `4x`.
- A implementacao atual usa somente os arquivos de audio ja aprovados e usados no Laboratorio Arcano, com musica adaptativa de exploracao/combate, ambiente, impactos, interface e vinhetas.
- `M` silencia musica e efeitos, com a preferencia armazenada no save local.

## Estado atual

Os sistemas descritos acima estao implementados em uma campanha completa de 20 ondas, incluindo tres classes, oito torres de cinco niveis, cinco faccoes, draft de quatro cartas, economia expandida, checkpoints, ameacas, modo infinito e integracao audiovisual do acervo aprovado. Tutorial, refinamento da composicao 3D e balanceamento extensivo continuam reservados para acabamento.
