# Coroa sob Cerco

Tower defense roguelite medieval feito em Godot 4. A campanha jogavel possui 20 ondas e pode continuar em modo infinito.

## Executar

Use `run.bat` ou execute:

```powershell
A:\Tools\Godot\godot.cmd --path A:\Projetos\tower-defense-lite
```

## Controles

- Clique no mapa: movimenta o defensor escolhido.
- Clique em um ponto de construcao durante a preparacao: abre as opcoes de torre.
- Clique em uma torre: abre melhorias, prioridade de alvo e venda.
- `Q`, `W` e `R`: habilidades da classe escolhida.
- Guardiao: Golpe Sismico, Investida Real e Julgamento da Coroa.
- Artifice: Cravos, Sobrecarga e Maquina de Guerra.
- Feiticeiro: Campo Gelido, Maldicao e Chuva de Meteoros.
- Botoes `1x`, `2x` e `4x`: velocidade da simulacao quando desbloqueada.
- `M`: liga ou desliga toda a musica e os efeitos; a escolha fica salva.
- O relogio mostra apenas o tempo decorrido e nunca causa derrota.
- A preparacao entre ondas nao possui limite de tempo.

## Conteudo jogavel

- Vinte ondas, quatro comandantes e opcao de continuar no modo infinito.
- Relogio de tempo decorrido visivel; a onda termina ao eliminar todos os inimigos.
- Quatro entradas abertas progressivamente nas ondas 1, 6, 11 e 16.
- Guardiao, Artifice e Feiticeiro controlados por clique, com ataque automatico e tres habilidades cada.
- Oito torres: Arqueiros, Bombarda, Tempestade, Solar, Cripta Necromante, Estandarte Real, Bastiao de Gelo e Poleiro Draconico.
- Cada torre possui cinco niveis, duas especializacoes no nivel 3 e duas maestrias por especializacao no nivel 5.
- Legiao de Ferro, Clas Selvagens, Corte dos Mortos, Conclave Rubro e Dominio Draconico. Depois da primeira vitoria, quatro faccoes sao sorteadas por campanha.
- Draft de quatro cartas, trava durante rerrolamento, graus, evolucoes ramificadas, leilao de rejeitadas e Reliquias de chefe.
- Cartas de combate, heroi e economia com sinergias, combos condutivos/incendiarios e construcoes economicas de alto risco.
- Ouro por abate, bonus de onda, juros por centena, contratos opcionais e recompensas especiais de elites.
- Qualquer inimigo que toque o rei encerra a tentativa.
- Checkpoints nas ondas 6, 11 e 16 com tres pacotes de aproximadamente 90% do poder esperado.
- Seis niveis de ameaca, Renome multiplicado, save local e desbloqueios persistentes de `2x` e `4x`.
- Nove modelos 3D aprovados sobre a base 2D para herois, inimigos, torres e elementos do cenario.
- Texturas de floresta, pedra e madeira, sete familias de VFX e particulas ambientais.
- Trilha adaptativa, ambiente e 21 eventos sonoros mapeados para 15 arquivos aprovados do Laboratorio Arcano.

O desenho completo e os proximos marcos estao em `docs/DESIGN.md` e `docs/ROADMAP.md`.

## Validar

```powershell
A:\Tools\Godot\godot.cmd --headless --path A:\Projetos\tower-defense-lite --import
A:\Tools\Godot\godot.cmd --headless --path A:\Projetos\tower-defense-lite --script res://tests/test_runner.gd
A:\Tools\Godot\godot.cmd --headless --path A:\Projetos\tower-defense-lite --script res://tests/full_run.gd
A:\Tools\Godot\godot.cmd --headless --path A:\Projetos\tower-defense-lite --script res://tests/wave2_regression.gd
A:\Tools\Godot\godot.cmd --headless --audio-driver Dummy --path A:\Projetos\tower-defense-lite --script res://tests/arcano_assets.gd
A:\Tools\Godot\godot.cmd --headless --audio-driver Dummy --path A:\Projetos\tower-defense-lite -- --audio-smoke
A:\Tools\Godot\godot.cmd --headless --audio-driver Dummy --path A:\Projetos\tower-defense-lite -- --startup-smoke
```

`test_runner.gd` verifica audio, regras, cartas, economia, oito torres, classes, checkpoints, ameacas e infinito. `full_run.gd` joga as 20 ondas com uma estrategia automatizada de compras. `wave2_regression.gd` exercita 40 aberturas e escolhas pela interface e tambem valida a recuperacao de combate preso. `arcano_assets.gd` confirma os modelos, audios, texturas e VFX aprovados. `--audio-smoke` instancia os canais, a musica e uma sequencia representativa de efeitos. `--startup-smoke` mantem o menu ativo por 120 quadros e testa o encerramento limpo do mixer.
