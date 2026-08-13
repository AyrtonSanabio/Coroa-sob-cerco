# Balanceamento da campanha

## Objetivo

Os numeros atuais nao pretendem ser finais. Eles garantem quatro propriedades para a campanha:

1. Arqueiros e Bombarda juntos sobrevivem a primeira onda.
2. Uma estrategia que reinveste em defesa consegue derrotar os quatro comandantes.
3. Escolhas economicas geram crescimento forte, mas ocupam o mesmo draft das cartas de dano.
4. Checkpoints retomam com aproximadamente 90% da forca de uma campanha normal, sem conceder vantagem no fim da partida.

## Economia inicial

- Ouro inicial: 180.
- Arqueiros: 70.
- Bombarda: 105.
- Cripta: 135; Estandarte: 110; Gelo: 130; Poleiro: 250.
- Venda normal: 75% de todo o valor investido.
- Direitos de Salvamento: 100%, com bloqueio do ponto durante uma onda.
- Bonus de onda: `28 + onda * 9 + entradas ativas * 6`.
- Cada inimigo tambem paga uma recompensa propria.

Arqueiros mais Bombarda deixam apenas 5 de ouro antes da primeira onda. Isso torna a abertura segura, mas adia o primeiro upgrade. O jogador tambem pode construir apenas Arqueiros e guardar capital, aceitando uma defesa pior contra grupos.

## Motor economico das cartas

### Dizimo das Torres

Cada torre rende 5 de ouro por onda para cada copia da carta. Com seis torres e tres copias, a renda adicional chega a 90 por onda.

### Carta de Recompensa

Cada copia adiciona 2 de ouro por abate. Grandes ondas tornam a carta progressivamente melhor.

### Tesouro Composto

Cada copia adiciona 10% de juros sobre o ouro guardado, com limite total de 35%. Gastar tudo em upgrades reduz o rendimento; guardar demais aumenta o risco de perder a tentativa.

### Sinergia de Realeza

- Duas cartas: +25% no bonus de conclusao da onda.
- Quatro cartas: +3 de ouro por abate.

O conjunto completo combina renda por capital, por construcao, por onda e por inimigo. A multiplicacao e intencional. O custo e passar varias ondas escolhendo cartas que nao aumentam o dano.

### Novos riscos economicos

- Leilao de Guerra: uma rejeitada custa 120 ouro depois da escolha normal.
- Divida de Rerrolagem: cada sorteio gratuito adiciona 5% de vida apenas a proxima onda.
- Espolios de Elite: comuns pagam 75%, elites e draconianos 175% e chefes 200%.
- Seguro do Heroi: ressurreicao imediata custa 500 ouro.
- Contrato de Risco: 25% mais inimigos por 60% mais bonus de conclusao.
- Juros da Casa Real: 8 por cada centena; uma nova construcao cancela os juros da preparacao.
- Marcha Forcada: 35% mais bonus de conclusao por 12% de velocidade inimiga.

As cartas de economia podem se multiplicar, mas cada uma cria vulnerabilidade imediata, custo de oportunidade ou aumento direto da onda.

## Estrutura das ondas

- Ondas 1-5: Legiao de Ferro em uma entrada.
- Ondas 6-10: segunda faccao e duas entradas.
- Ondas 11-15: terceira faccao e tres entradas.
- Ondas 16-20: quarta faccao e todas as entradas.
- Chefes aparecem nas ondas 5, 10, 15 e 20.
- O infinito aumenta vida e velocidade a cada bloco de cinco ondas e pode combinar chefes.
- O relogio e apenas informativo; eliminar os inimigos ou sofrer um vazamento sao as unicas formas de encerrar o combate.
- Determinacao impede atordoamento permanente de chefes sem remover a identidade das torres de controle.

O teste automatizado de campanha precisa vencer todas as ondas usando a mesma economia e as mesmas regras da partida normal. Se esse teste falhar depois de uma alteracao, a mudanca exige revisao deliberada de balanceamento.

A validacao atual cobre 1.039 verificacoes, 40 cenarios de abertura e uma campanha completa cuja onda mais longa durou 33,6 segundos na simulacao automatizada.

## Ameaca e retomada

- Cada nivel de ameaca adiciona 14% de vida e 2,5% de velocidade.
- A partir da ameaca 3 surgem reforcos extras.
- A partir da ameaca 4 chefes recebem 45% de vida adicional.
- Cada nivel multiplica o Renome recebido em 25%.
- Checkpoints nas ondas 6, 11 e 16 concedem defesa pronta, cartas simuladas e ouro para ajustes.

## Derrota por um golpe

Nao existe vida do rei, escudo inicial ou carga de seguranca. Um inimigo no fim da rota encerra a tentativa. Para manter a regra justa:

- a rota e sempre visivel;
- o jogador inicia cada onda manualmente;
- a zona critica recebe um alerta vermelho;
- velocidades aceleradas retornam automaticamente para `1x`;
- torres mostram alcance e prioridade de alvo;
- inimigos a distancia atacam o heroi, nunca as torres.
