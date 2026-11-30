# Changelog

## 2026-11-30 - Acervo audiovisual aprovado do Laboratorio Arcano

- Integrados nove modelos 3D previamente aprovados, usados em herois, inimigos, torres, castelo e aderecos do mapa.
- Mantida a jogabilidade 2D; a camada 3D e ortografica, transparente e nao intercepta cliques.
- Solo, patio do castelo, trono e menu receberam texturas do acervo aprovado.
- Sete texturas VFX passaram a reforcar impactos, explosoes, gelo, maldicao, habilidades e particulas ambientais.
- Os 21 eventos sonoros agora usam 15 arquivos aprovados, com ambiente e musica adaptativa de exploracao/combate.
- Adicionado `tests/arcano_assets.gd`; suite com 1.071 checks, campanha completa e 40 cenarios de onda 2 permanecem aprovados.
- Capturas reais salvas em `evidencias/coroa_menu_arcano.png` e `evidencias/coroa_sob_cerco_arcano.png`.

## 2026-08-10 - Audio procedural

- Adicionada trilha medieval procedural em loop, preservada na transicao entre menu e partida.
- Adicionados 21 efeitos para interface, economia, ondas, cartas, construcoes, torres, habilidades, perigo, vitoria e derrota.
- Disparos usam um pool de 20 canais e limites por tipo para evitar sobreposicao excessiva em `2x` e `4x`.
- A tecla `M` alterna o mudo global e salva a preferencia no perfil local.
- Fechamento pela janela ou botao `SAIR` encerra o mixer antes de finalizar o processo.
- Criados teste automatizado da geracao PCM e comando `--audio-smoke` para validar canais, musica e eventos representativos.

## 2026-08-10 - Draft expandido, economia e quatro novas torres

- Draft ampliado para quatro cartas com uma carta travavel durante o rerrolamento.
- Leilao de Guerra permite comprar por 120 ouro uma das tres cartas rejeitadas.
- Cartas selecionadas receberam graus; dez cartas de torre ramificam entre duas evolucoes no grau 3.
- Chefes concedem uma Reliquia separada; Coracao Draconico torna queimaduras criticas e acelera inimigos.
- Implementadas sete cartas economicas escolhidas: leilao, rerrolagem com divida, espolios, venda integral, Seguro de 500 ouro, Contrato de Risco e juros por centena.
- Implementadas Flecha Perfurante, Marca do Cacador, Ruptura de Armadura, Pavio Longo, Polaridade, Sobrecarga, Capacitor, Aterramento, Raio Executor e Rede de Espelhos.
- Campo Estatico, Cacada Premiada, Flechas Incendiarias, Flechas do Relampago, Linha de Comando e Marcha Forcada conectam torres e economia.
- Todas as torres passaram a cinco niveis, com especializacao no nivel 3, mecanismo no nivel 4 e duas maestrias finais no nivel 5.
- Adicionadas Cripta Necromante, Estandarte Real, Bastiao de Gelo e Poleiro Draconico, cada uma com duas especializacoes e quatro maestrias.
- Interface recebeu painel rolavel de oito torres, quatro cartas responsivas, estados de leilao/evolucao/reliquia e botoes contextuais de risco e ressurreicao.
- Validado por 1.039 checks, 40 cenarios de regressao, campanha completa de 20 ondas com maior onda em 33,6s e capturas renderizadas em 1280x720.

## 2026-08-10 - Hotfix de combate preso

- Investigado relato de travamento na onda 2; nenhum crash do Godot apareceu nos eventos do Windows.
- Criado teste que percorre 18 combinacoes de abertura e carta usando os botoes reais da interface; todas concluem a onda 2.
- Projeteis agora expiram caso fiquem orfaos ou recebam uma posicao invalida.
- Combates sem progresso por seis segundos sao diagnosticados e recuperados automaticamente.
- Barra de estado passou a mostrar invasores em campo e ainda por surgir.
- Eventos de inicio, conclusao, derrota e recuperacao sao gravados em `user://runtime.log`; o log do Godot fica em `user://logs/coroa.log`.
- Suite principal, campanha de 20 ondas, regressao da onda 2 e launcher validados no disco A.
- Corrigida falha real em `_cleanup_arrays`: referencias de inimigos liberados causavam erro de conversao no `filter`, impedindo a conclusao da onda mesmo depois de todos os abates.
- A conclusao agora depende apenas de todos os surgimentos terem ocorrido e nao restar inimigo vivo; projeteis residuais sao descartados ao finalizar.
- Relogio alterado para mostrar apenas tempo decorrido; removidas derrota por tempo e Investida Final.
- Chefes agora possuem Determinacao, com duracao reduzida de controle e imunidade temporaria contra repeticao.
- Habilidades receberam tooltips dinamicos com dano, area, porcentagem, duracao, restricoes e recarga atuais.
- Campanha automatizada confirmou maior duracao de onda em 35,04 segundos.

## 2026-08-09 - Campanha completa e rejogabilidade

- Campanha expandida para 20 ondas, quatro entradas progressivas e chefes nas ondas 5, 10, 15 e 20.
- Torres da Tempestade e Solar adicionadas com duas especializacoes e ataques proprios.
- Artifice e Feiticeiro adicionados ao Guardiao, cada um com tres habilidades.
- Clas Selvagens, Corte dos Mortos, Conclave Rubro e Dominio Draconico adicionados, incluindo divisao, ressurreicao, teleporte, auras, invocacoes e voo.
- Checkpoints nas ondas 6, 11 e 16 com pacotes Equilibrado, Cerco e Arcano.
- Seis niveis de ameaca, multiplicadores de Renome e progressao persistente.
- Modo infinito apos a onda 20 com mutacoes progressivas e chefes combinados.
- Testes ampliados para 937 verificacoes e campanha automatizada integral.

## 2026-08-09 - Vertical slice inicial

- Projeto Godot 4 criado com lancador para o runtime ja instalado em `A:/Tools/Godot`.
- Menu e mapa medieval desenhados proceduralmente, sem dependencia de assets externos.
- Guardiao controlado por clique com ataque automatico, tres habilidades, vida, morte e renascimento.
- Dezesseis pontos de construcao, duas torres, quatro niveis, duas especializacoes por torre, venda e prioridades de alvo.
- Legiao de Ferro com Soldado, Batedor, Besteiro e Comandante.
- Cinco ondas, chefe, derrota em um unico contato com o rei e vitoria do vertical slice.
- Draft de cartas com raridade, garantia de torre, rerrolagem e sinergias 2/4.
- Economia de risco com renda por construcao, recompensas, juros e bonus compostos.
- Progresso local com Renome e desbloqueio de velocidade `2x`.
- Testes automatizados de regras, integracao e tentativa completa.
