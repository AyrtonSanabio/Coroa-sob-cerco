# Acervo do Laboratorio Arcano em Coroa sob Cerco

Integracao realizada em 30/11/2026. Nenhum modelo ou audio externo foi pesquisado ou acrescentado.

## Criterio de aprovacao

- Modelos: IDs 7, 18, 25, 27, 32, 36, 38, 39 e 54, registrados como aprovados sem ressalva em `A:\Projetos\arena-magia-voz\docs\VITRINE_MODELOS_20261121.md` e usados no jogo conforme `MODELOS_NO_JOGO_E_INTERFACE_20261122.md` e `ENTREGA_LOTE_COMPLETO_20261123.md`.
- Audio: somente arquivos que ja estavam em `Assets/Resources/Audio` do Laboratorio Arcano, pasta reservada aos sons aprovados pela regra de `docs/BIBLIA_AUDIO.md`.
- VFX e texturas: arquivos locais ja usados pelos sistemas do Laboratorio Arcano.
- Creditos e licencas foram preservados em `assets/licenses/`.

## Aplicacao

| ID | Modelo | Uso |
|---:|---|---|
| 7 | cartoon-fallen-tree | adereco de floresta |
| 18 | log-cabin | torre e adereco |
| 25 | low-poly-forest-boulder | torre e adereco de pedra |
| 27 | Magic Ring Blue | torres arcanas e nucleo do castelo |
| 32 | medieval-brazier | torres e quatro cantos do castelo |
| 36 | mushroom-boy | Artifice e inimigos leves |
| 38 | mushroom-warrior | Guardiao e inimigos de linha |
| 39 | mushrooms-blue-oyster | vegetacao de cenario |
| 54 | truffle-man | Feiticeiro e inimigos de alcance |

A camada 3D e exclusivamente visual. Vida, colisao, rotas, selecao, alcance, dano e balanceamento continuam nos objetos 2D existentes.

## Validacao

- `tests/test_runner.gd`: 1.071 verificacoes.
- `tests/full_run.gd`: campanha automatizada de 20 ondas concluida.
- `tests/wave2_regression.gd`: 40 cenarios concluidos.
- `tests/arcano_assets.gd`: nove modelos, sete VFX, 15 audios e camada 3D confirmados.
- Capturas: `evidencias/coroa_menu_arcano.png` e `evidencias/coroa_sob_cerco_arcano.png`.

A selecao dos assets herda a aprovacao do Laboratorio Arcano. A composicao especifica em Coroa sob Cerco permanece sujeita a avaliacao visual do usuario.
