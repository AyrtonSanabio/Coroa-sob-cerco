extends RefCounted

const PRIORITIES := ["Primeiro", "Ultimo", "Mais forte", "Mais fraco"]
const RARITY_COLORS := {
	"comum": Color("#d8d1bd"),
	"rara": Color("#75b7d6"),
	"lendaria": Color("#e0ad4f"),
}

const TOWER_ORDER := ["archer", "bombard", "storm", "solar", "crypt", "banner", "frost", "dragon_roost"]

const TOWERS := {
	"archer": {
		"name": "Torre de Arqueiros",
		"short_name": "Arqueiros",
		"cost": 70,
		"color": Color("#4f7f57"),
		"base_damage": 18.0,
		"base_range": 165.0,
		"base_cooldown": 0.72,
		"upgrade_costs": [55, 95, 145, 210],
		"branches": {
			"ranger": {"name": "Patrulheiros", "description": "Cadencia e disparos criticos."},
			"ballista": {"name": "Grande Balista", "description": "Alcance e impacto muito altos."},
		},
		"masteries": {
			"royal_pack": {"branch": "ranger", "name": "Matilha Real", "description": "Cadencia extrema e disparos adicionais."},
			"kings_eye": {"branch": "ranger", "name": "Olho do Rei", "description": "Criticos e alcance contra alvos prioritarios."},
			"scorpion": {"branch": "ballista", "name": "Escorpiao Perfurante", "description": "Virotes atravessam uma linha inteira."},
			"siege_harpoon": {"branch": "ballista", "name": "Arpao de Cerco", "description": "Dano massivo contra chefes e elites."},
		},
	},
	"bombard": {
		"name": "Bombarda",
		"short_name": "Bombarda",
		"cost": 105,
		"color": Color("#9d5b3b"),
		"base_damage": 42.0,
		"base_range": 145.0,
		"base_cooldown": 1.65,
		"upgrade_costs": [75, 120, 175, 250],
		"branches": {
			"mortar": {"name": "Morteiro Alquimico", "description": "Explosao ampla e fogo persistente."},
			"trebuchet": {"name": "Grande Trebuchet", "description": "Impacto enorme e atordoamento."},
		},
		"masteries": {
			"greek_fire": {"branch": "mortar", "name": "Fogo Grego", "description": "Chamas mais fortes e explosoes maiores."},
			"acid_cauldron": {"branch": "mortar", "name": "Caldeirao Acido", "description": "Explosoes tornam grupos vulneraveis."},
			"shaker": {"branch": "trebuchet", "name": "Abalador", "description": "Grande area de controle e impacto."},
			"stone_meteor": {"branch": "trebuchet", "name": "Meteoro de Pedra", "description": "Troca controle por dano devastador."},
		},
	},
	"storm": {
		"name": "Torre da Tempestade",
		"short_name": "Tempestade",
		"cost": 125,
		"color": Color("#587f9e"),
		"base_damage": 25.0,
		"base_range": 158.0,
		"base_cooldown": 1.08,
		"upgrade_costs": [90, 135, 190, 270],
		"branches": {
			"lightning": {"name": "Pinaculo Relampejante", "description": "Mais saltos e dano entre grupos."},
			"thunder_bell": {"name": "Sino do Trovao", "description": "Ataques lentos com fortes atordoamentos."},
		},
		"masteries": {
			"chain_storm": {"branch": "lightning", "name": "Tempestade Encadeada", "description": "Mais saltos e alcance entre descargas."},
			"static_reactor": {"branch": "lightning", "name": "Reator Estatico", "description": "Acumula e detona cargas condutivas."},
			"last_toll": {"branch": "thunder_bell", "name": "Ultimo Badalar", "description": "Causa dano adicional durante Determinacao."},
			"resonance": {"branch": "thunder_bell", "name": "Ressonancia", "description": "O impacto tambem desacelera a marcha."},
		},
	},
	"solar": {
		"name": "Torre Solar",
		"short_name": "Solar",
		"cost": 145,
		"color": Color("#d2aa4e"),
		"base_damage": 15.0,
		"base_range": 178.0,
		"base_cooldown": 0.38,
		"upgrade_costs": [105, 155, 220, 310],
		"branches": {
			"beacon": {"name": "Farol do Julgamento", "description": "Concentra poder crescente no mesmo alvo."},
			"prism": {"name": "Prisma Sagrado", "description": "Divide a luz entre varios inimigos."},
		},
		"masteries": {
			"solar_inquisitor": {"branch": "beacon", "name": "Inquisidor Solar", "description": "Executa alvos enfraquecidos e chefes."},
			"dawn_spear": {"branch": "beacon", "name": "Lanca da Aurora", "description": "O feixe perfura inimigos alinhados."},
			"cathedral": {"branch": "prism", "name": "Catedral de Luz", "description": "Divide o raio entre ainda mais alvos."},
			"mirror_court": {"branch": "prism", "name": "Corte dos Espelhos", "description": "Amplifica redes de concentracao solar."},
		},
	},
	"crypt": {
		"name": "Cripta Necromante", "short_name": "Cripta", "cost": 135, "color": Color("#756287"),
		"base_damage": 22.0, "base_range": 170.0, "base_cooldown": 1.18,
		"upgrade_costs": [95, 145, 205, 285],
		"branches": {
			"bone_legion": {"name": "Legiao Ossea", "description": "Converte almas em disparos espectrais adicionais."},
			"curse_well": {"name": "Poco de Maldicoes", "description": "Espalha vulnerabilidade entre os inimigos."},
		},
		"masteries": {
			"ossuary": {"branch": "bone_legion", "name": "Ossuario Real", "description": "Armazena mais almas e dispara uma legiao."},
			"soul_harvest": {"branch": "bone_legion", "name": "Colheita de Almas", "description": "Abates proximos fortalecem o proximo tiro."},
			"plague_pit": {"branch": "curse_well", "name": "Fosso da Peste", "description": "Maldicoes atingem uma pequena area."},
			"death_oracle": {"branch": "curse_well", "name": "Oraculo da Morte", "description": "A vulnerabilidade dura mais e fica mais forte."},
		},
	},
	"banner": {
		"name": "Estandarte Real", "short_name": "Estandarte", "cost": 110, "color": Color("#a33f43"),
		"base_damage": 0.0, "base_range": 185.0, "base_cooldown": 99.0,
		"upgrade_costs": [80, 125, 180, 240],
		"branches": {
			"war_banner": {"name": "Estandarte de Guerra", "description": "Aumenta dano e cadencia de torres proximas."},
			"royal_mint": {"name": "Casa da Moeda", "description": "Produz ouro ao concluir cada onda."},
		},
		"masteries": {
			"high_command": {"branch": "war_banner", "name": "Alto Comando", "description": "Aura equilibrada de dano e cadencia."},
			"war_drums": {"branch": "war_banner", "name": "Tambores de Guerra", "description": "Prioriza uma enorme cadencia de ataque."},
			"grand_treasury": {"branch": "royal_mint", "name": "Grande Tesouro", "description": "Renda elevada ao final das ondas."},
			"royal_patronage": {"branch": "royal_mint", "name": "Patrocinio Real", "description": "Combina renda com uma aura menor de dano."},
		},
	},
	"frost": {
		"name": "Bastiao de Gelo", "short_name": "Gelo", "cost": 130, "color": Color("#79aebe"),
		"base_damage": 26.0, "base_range": 165.0, "base_cooldown": 1.05,
		"upgrade_costs": [95, 145, 205, 285],
		"branches": {
			"glacier": {"name": "Glaciar", "description": "Lentidao intensa e controle de grupos terrestres."},
			"crystal": {"name": "Canhao de Cristal", "description": "Estilhaca inimigos que ja estejam lentos."},
		},
		"masteries": {
			"permafrost": {"branch": "glacier", "name": "Permafrost", "description": "Lentidao prolongada em uma area maior."},
			"winter_heart": {"branch": "glacier", "name": "Coracao do Inverno", "description": "Inimigos muito lentos recebem dano continuo."},
			"diamond_lance": {"branch": "crystal", "name": "Lanca de Diamante", "description": "Grande dano contra inimigos sob controle."},
			"shatterstorm": {"branch": "crystal", "name": "Tempestade de Estilhacos", "description": "O estilhacamento atinge alvos proximos."},
		},
	},
	"dragon_roost": {
		"name": "Poleiro Draconico", "short_name": "Poleiro", "cost": 250, "color": Color("#a55135"),
		"base_damage": 95.0, "base_range": 220.0, "base_cooldown": 2.35,
		"upgrade_costs": [165, 240, 330, 450],
		"branches": {
			"fire_dragon": {"name": "Dragao de Fogo", "description": "Chamas em area e queimadura persistente."},
			"storm_dragon": {"name": "Dragao da Tempestade", "description": "Relampagos encadeados e cargas condutivas."},
		},
		"masteries": {
			"inferno": {"branch": "fire_dragon", "name": "Inferno Alado", "description": "Explosoes e queimaduras devastadoras."},
			"ancient_flame": {"branch": "fire_dragon", "name": "Chama Ancestral", "description": "Fogo concentrado contra chefes."},
			"sky_tempest": {"branch": "storm_dragon", "name": "Tempestade Celeste", "description": "Mais saltos entre alvos distantes."},
			"thunder_wyrm": {"branch": "storm_dragon", "name": "Serpe do Trovao", "description": "Descargas mais fortes contra alvos condutivos."},
		},
	},
}

const FACTIONS := {
	"iron": {"name": "Legiao de Ferro", "color": Color("#89939c"), "units": ["soldier", "scout", "crossbow"], "boss": "commander"},
	"wild": {"name": "Clas Selvagens", "color": Color("#9b7649"), "units": ["wild_raider", "dire_wolf", "splitter"], "boss": "wild_chief"},
	"undead": {"name": "Corte dos Mortos", "color": Color("#8b9c82"), "units": ["skeleton", "wraith", "necromancer"], "boss": "death_lord"},
	"conclave": {"name": "Conclave Rubro", "color": Color("#934c64"), "units": ["cultist", "blink_hound", "warlock"], "boss": "red_magister"},
	"draconic": {"name": "Dominio Draconico", "color": Color("#9f5c3d"), "units": ["draconian", "wyvern", "flamecaller"], "boss": "elder_dragon"},
}

const ENEMIES := {
	"soldier": {
		"name": "Soldado de Ferro", "hp": 62.0, "speed": 52.0, "gold": 7,
		"radius": 13.0, "color": Color("#89939c"), "ranged": false, "faction": "iron", "shield": 18.0,
	},
	"scout": {
		"name": "Batedor", "hp": 40.0, "speed": 78.0, "gold": 6,
		"radius": 11.0, "color": Color("#b08a5a"), "ranged": false, "faction": "iron",
	},
	"crossbow": {
		"name": "Besteiro", "hp": 70.0, "speed": 44.0, "gold": 10,
		"radius": 13.0, "color": Color("#687890"), "ranged": true, "faction": "iron", "elite": true,
	},
	"commander": {
		"name": "Comandante da Legiao", "hp": 820.0, "speed": 28.0, "gold": 90,
		"radius": 25.0, "color": Color("#9a3841"), "ranged": true, "boss": true, "faction": "iron", "shield": 130.0,
	},
	"wild_raider": {"name": "Saqueador", "hp": 78.0, "speed": 58.0, "gold": 9, "radius": 14.0, "color": Color("#936944"), "ranged": false, "faction": "wild"},
	"dire_wolf": {"name": "Lobo Terrivel", "hp": 50.0, "speed": 104.0, "gold": 8, "radius": 11.0, "color": Color("#6d6258"), "ranged": false, "faction": "wild"},
	"splitter": {"name": "Brutamontes Instavel", "hp": 150.0, "speed": 42.0, "gold": 15, "radius": 18.0, "color": Color("#75864d"), "ranged": false, "faction": "wild", "elite": true, "split_kind": "dire_wolf", "split_count": 2},
	"wild_chief": {"name": "Chefe Quebra-Muralhas", "hp": 1050.0, "speed": 34.0, "gold": 110, "radius": 27.0, "color": Color("#8b4b32"), "ranged": false, "boss": true, "faction": "wild", "split_kind": "wild_raider", "split_count": 3},
	"skeleton": {"name": "Esqueleto Juramentado", "hp": 74.0, "speed": 55.0, "gold": 9, "radius": 12.0, "color": Color("#b7b49c"), "ranged": false, "faction": "undead", "revives": true},
	"wraith": {"name": "Espectro", "hp": 58.0, "speed": 82.0, "gold": 11, "radius": 12.0, "color": Color("#75958d"), "ranged": false, "faction": "undead", "flying": true},
	"necromancer": {"name": "Necromante", "hp": 120.0, "speed": 38.0, "gold": 17, "radius": 15.0, "color": Color("#65577c"), "ranged": true, "faction": "undead", "elite": true, "summons": "skeleton"},
	"death_lord": {"name": "Lorde do Tumulo", "hp": 1500.0, "speed": 27.0, "gold": 135, "radius": 28.0, "color": Color("#53675f"), "ranged": true, "boss": true, "faction": "undead", "revives": true, "summons": "skeleton"},
	"cultist": {"name": "Cultista Rubro", "hp": 95.0, "speed": 57.0, "gold": 11, "radius": 13.0, "color": Color("#8f3f55"), "ranged": false, "faction": "conclave"},
	"blink_hound": {"name": "Fera de Fenda", "hp": 88.0, "speed": 68.0, "gold": 13, "radius": 13.0, "color": Color("#77507f"), "ranged": false, "faction": "conclave", "blinks": true},
	"warlock": {"name": "Bruxo Carmesim", "hp": 135.0, "speed": 40.0, "gold": 18, "radius": 15.0, "color": Color("#a54b67"), "ranged": true, "faction": "conclave", "elite": true, "haste_aura": 1.18},
	"red_magister": {"name": "Magister Rubro", "hp": 1850.0, "speed": 29.0, "gold": 150, "radius": 29.0, "color": Color("#7f2948"), "ranged": true, "boss": true, "faction": "conclave", "blinks": true, "haste_aura": 1.22},
	"draconian": {"name": "Draconiano", "hp": 170.0, "speed": 48.0, "gold": 16, "radius": 17.0, "color": Color("#9d5d3e"), "ranged": false, "faction": "draconic", "shield": 35.0},
	"wyvern": {"name": "Wyvern", "hp": 125.0, "speed": 92.0, "gold": 18, "radius": 17.0, "color": Color("#86624d"), "ranged": false, "faction": "draconic", "flying": true},
	"flamecaller": {"name": "Arauto das Chamas", "hp": 155.0, "speed": 42.0, "gold": 21, "radius": 16.0, "color": Color("#b24d32"), "ranged": true, "faction": "draconic", "elite": true, "burns_hero": true},
	"elder_dragon": {"name": "Dragao Anciao", "hp": 2700.0, "speed": 25.0, "gold": 220, "radius": 34.0, "color": Color("#873b2e"), "ranged": true, "boss": true, "faction": "draconic", "flying": true, "burns_hero": true},
}

const CARDS := [
	{"id": "fletching", "title": "Flechas Temperadas", "description": "+22% de dano para Arqueiros.", "category": "Disparos", "rarity": "comum", "kind": "tower", "effect": "archer_damage", "value": 0.22, "max": 3},
	{"id": "rapid_volley", "title": "Salva Rapida", "description": "+18% de cadencia para Arqueiros.", "category": "Disparos", "rarity": "comum", "kind": "tower", "effect": "archer_rate", "value": 0.18, "max": 3},
	{"id": "split_arrow", "title": "Flecha Bifurcada", "description": "Disparos de Arqueiros causam 45% do dano a um segundo alvo.", "category": "Disparos", "rarity": "rara", "kind": "tower", "effect": "archer_split", "value": 1.0, "max": 1},
	{"id": "black_powder", "title": "Polvora Negra", "description": "+25% de dano para Bombardas.", "category": "Cerco", "rarity": "comum", "kind": "tower", "effect": "bombard_damage", "value": 0.25, "max": 3},
	{"id": "wide_blast", "title": "Carga Fragmentaria", "description": "+22% de area para Bombardas.", "category": "Cerco", "rarity": "comum", "kind": "tower", "effect": "bombard_radius", "value": 0.22, "max": 3},
	{"id": "burning_pitch", "title": "Piche Ardente", "description": "Explosoes queimam inimigos por 3 segundos.", "category": "Cerco", "rarity": "rara", "kind": "tower", "effect": "bombard_burn", "value": 5.0, "max": 2},
	{"id": "storm_coils", "title": "Runas Condutoras", "description": "+24% de dano para Torres da Tempestade.", "category": "Tempestade", "rarity": "comum", "kind": "tower", "effect": "storm_damage", "value": 0.24, "max": 3},
	{"id": "storm_echo", "title": "Eco do Trovao", "description": "Raios saltam para um alvo adicional.", "category": "Tempestade", "rarity": "rara", "kind": "tower", "effect": "storm_chain", "value": 1.0, "max": 2},
	{"id": "charged_air", "title": "Ar Carregado", "description": "Atordoamentos eletricos duram mais.", "category": "Tempestade", "rarity": "comum", "kind": "tower", "effect": "storm_stun", "value": 0.18, "max": 3},
	{"id": "solar_lens", "title": "Lentes Consagradas", "description": "+22% de dano para Torres Solares.", "category": "Sagrado", "rarity": "comum", "kind": "tower", "effect": "solar_damage", "value": 0.22, "max": 3},
	{"id": "white_flame", "title": "Chama Branca", "description": "A luz causa dano crescente mais rapido no mesmo alvo.", "category": "Sagrado", "rarity": "rara", "kind": "tower", "effect": "solar_focus", "value": 0.18, "max": 2},
	{"id": "holy_refraction", "title": "Refracao Sagrada", "description": "Prismas atingem um alvo adicional.", "category": "Sagrado", "rarity": "rara", "kind": "tower", "effect": "solar_split", "value": 1.0, "max": 2},
	{"id": "royal_training", "title": "Treino Real", "description": "+24% de dano para o Guardiao.", "category": "Guardiao", "rarity": "comum", "kind": "hero", "effect": "hero_damage", "value": 0.24, "max": 3},
	{"id": "battle_focus", "title": "Foco de Batalha", "description": "Recargas do Guardiao ficam 15% menores.", "category": "Guardiao", "rarity": "rara", "kind": "hero", "effect": "hero_cooldown", "value": 0.15, "max": 2},
	{"id": "long_watch", "title": "Vigia do Trono", "description": "+28 de alcance para o Guardiao.", "category": "Guardiao", "rarity": "comum", "kind": "hero", "effect": "hero_range", "value": 28.0, "max": 2},
	{"id": "tower_tithe", "title": "Dizimo das Torres", "description": "Cada torre construida rende 5 de ouro ao fim da onda.", "category": "Realeza", "rarity": "comum", "kind": "economy", "effect": "tower_income", "value": 5.0, "max": 3},
	{"id": "bounty_charter", "title": "Carta de Recompensa", "description": "Cada inimigo derrotado rende +2 de ouro.", "category": "Realeza", "rarity": "comum", "kind": "economy", "effect": "kill_gold", "value": 2.0, "max": 3},
	{"id": "compound_treasury", "title": "Tesouro Composto", "description": "Ao fim da onda, receba juros de 10% sobre o ouro guardado.", "category": "Realeza", "rarity": "rara", "kind": "economy", "effect": "interest", "value": 0.10, "max": 3},
	{"id": "war_bonds", "title": "Titulos de Guerra", "description": "Receba 80 de ouro agora. As proximas escolhas ainda precisam sustentar a defesa.", "category": "Realeza", "rarity": "rara", "kind": "economy", "effect": "gold_now", "value": 80.0, "max": 2},
	{"id": "war_auction", "title": "Leilao de Guerra", "description": "Depois do draft, voce pode comprar por 120 ouro uma das cartas rejeitadas.", "category": "Realeza", "rarity": "lendaria", "kind": "economy", "effect": "auction", "value": 120.0, "max": 1},
	{"id": "reroll_debt", "title": "Divida de Rerrolagem", "description": "Rerrolamentos ficam gratuitos, mas cada uso concede +5% de vida aos inimigos da proxima onda.", "category": "Realeza", "rarity": "rara", "kind": "economy", "effect": "free_rerolls", "value": 0.05, "max": 1},
	{"id": "elite_spoils", "title": "Espolios de Elite", "description": "Comuns pagam 25% menos; elites e draconianos pagam 75% mais; chefes pagam o dobro.", "category": "Realeza", "rarity": "rara", "kind": "economy", "effect": "elite_spoils", "value": 1.0, "max": 1},
	{"id": "salvage_rights", "title": "Direitos de Salvamento", "description": "Torres vendidas devolvem 100% do investimento, mas o ponto fica bloqueado durante uma onda.", "category": "Realeza", "rarity": "rara", "kind": "economy", "effect": "full_refund", "value": 1.0, "max": 1},
	{"id": "hero_insurance", "title": "Seguro do Heroi", "description": "Enquanto estiver caido, o heroi pode gastar 500 ouro para ressuscitar imediatamente.", "category": "Guardiao", "rarity": "lendaria", "kind": "economy", "effect": "hero_insurance", "value": 500.0, "max": 1},
	{"id": "risk_contract", "title": "Contrato de Risco", "description": "Antes da onda, adicione 25% mais inimigos em troca de 60% mais recompensa de conclusao.", "category": "Realeza", "rarity": "rara", "kind": "economy", "effect": "risk_contract", "value": 1.0, "max": 1},
	{"id": "tiered_interest", "title": "Juros da Casa Real", "description": "Cada 100 ouro guardados rende 8; construir uma torre zera os juros daquela preparacao.", "category": "Realeza", "rarity": "rara", "kind": "economy", "effect": "interest_per_100", "value": 8.0, "max": 1},
	{"id": "piercing_arrow", "title": "Flecha Perfurante", "description": "Cada quarto disparo atravessa ate tres inimigos. Graus aumentam dano e frequencia.", "category": "Disparos", "rarity": "rara", "kind": "tower", "effect": "archer_pierce", "value": 1.0, "max": 3},
	{"id": "hunter_mark", "title": "Marca do Cacador", "description": "Ataques repetidos acumulam dano no mesmo alvo, chegando a 30% no grau 3.", "category": "Disparos", "rarity": "rara", "kind": "tower", "effect": "hunter_mark", "value": 1.0, "max": 3},
	{"id": "armor_break", "title": "Ruptura de Armadura", "description": "Explosoes fazem os alvos receberem mais dano durante 3 segundos, ate +20% no grau 3.", "category": "Cerco", "rarity": "rara", "kind": "tower", "effect": "armor_break", "value": 1.0, "max": 3},
	{"id": "long_fuse", "title": "Pavio Longo", "description": "Projeteis ficam mais lentos, mas ganham dano, chegando a +50% no grau 3.", "category": "Cerco", "rarity": "rara", "kind": "tower", "effect": "long_fuse", "value": 1.0, "max": 3},
	{"id": "storm_polarity", "title": "Polaridade Inversa", "description": "O primeiro e o ultimo inimigo da rota compartilham ate 25% do dano eletrico.", "category": "Tempestade", "rarity": "lendaria", "kind": "tower", "effect": "storm_polarity", "value": 1.0, "max": 3},
	{"id": "storm_overload", "title": "Sobrecarga", "description": "O quinto choque no mesmo alvo detona as cargas, chegando a 140% do dano no grau 3.", "category": "Tempestade", "rarity": "rara", "kind": "tower", "effect": "storm_overload", "value": 1.0, "max": 3},
	{"id": "royal_capacitor", "title": "Capacitor Real", "description": "Periodicamente, o ataque e quase instantaneo e recebe saltos adicionais.", "category": "Tempestade", "rarity": "rara", "kind": "tower", "effect": "storm_capacitor", "value": 1.0, "max": 3},
	{"id": "grounding", "title": "Aterramento", "description": "Torres da Tempestade perdem stun contra chefes, mas ganham ate 45% de dano contra eles.", "category": "Tempestade", "rarity": "rara", "kind": "tower", "effect": "storm_grounding", "value": 1.0, "max": 3},
	{"id": "solar_executor", "title": "Raio Executor", "description": "Causa dano adicional contra inimigos abaixo de 25% de vida, chegando a +65%.", "category": "Sagrado", "rarity": "rara", "kind": "tower", "effect": "solar_executor", "value": 1.0, "max": 3},
	{"id": "mirror_network", "title": "Rede de Espelhos", "description": "Torres Solares proximas compartilham ate 50% da concentracao no mesmo alvo.", "category": "Sagrado", "rarity": "lendaria", "kind": "tower", "effect": "solar_mirrors", "value": 1.0, "max": 3},
	{"id": "static_field", "title": "Campo Estatico", "description": "Descargas deixam inimigos condutivos; Bombardas detonam as cargas acumuladas.", "category": "Tempestade", "rarity": "lendaria", "kind": "tower", "effect": "static_field", "value": 1.0, "max": 1},
	{"id": "bounty_hunt", "title": "Cacada Premiada", "description": "Uma presa por onda recebe +75% de vida e vale 100 mais 5 por onda em ouro.", "category": "Realeza", "rarity": "rara", "kind": "economy", "effect": "bounty_hunt", "value": 1.0, "max": 1},
	{"id": "fire_arrows", "title": "Flechas Incendiarias", "description": "Arqueiros espalham para um alvo proximo o fogo aplicado por Bombardas.", "category": "Disparos", "rarity": "lendaria", "kind": "tower", "effect": "fire_arrows", "value": 1.0, "max": 1},
	{"id": "lightning_arrows", "title": "Flechas do Relampago", "description": "Arqueiros possuem 25% de chance de adicionar uma carga condutiva.", "category": "Disparos", "rarity": "rara", "kind": "tower", "effect": "lightning_arrows", "value": 1.0, "max": 1},
	{"id": "command_line", "title": "Linha de Comando", "description": "Torres em um raio de 185 do heroi recebem +22% de cadencia.", "category": "Guardiao", "rarity": "rara", "kind": "hero", "effect": "command_line", "value": 1.0, "max": 1},
	{"id": "forced_march", "title": "Marcha Forcada", "description": "Ondas concedem +35% de ouro de conclusao, mas inimigos ficam 12% mais rapidos.", "category": "Realeza", "rarity": "rara", "kind": "economy", "effect": "forced_march", "value": 1.0, "max": 1},
	{"id": "royal_archers", "title": "Arqueiros do Palacio", "description": "O trono dispara periodicamente contra o invasor mais proximo.", "category": "Realeza", "rarity": "lendaria", "kind": "core", "effect": "core_attack", "value": 1.0, "max": 1},
]

const RELICS := [
	{"id": "dragon_heart", "title": "Coracao Draconico", "description": "Queimaduras possuem 25% de chance de causar o dobro do dano, mas todos os inimigos ficam 10% mais rapidos.", "rarity": "lendaria", "effect": "dragon_heart"},
]

const CARD_EVOLUTIONS := {
	"piercing_arrow": [
		{"id": "piercing_volley", "title": "Salva Perfurante", "description": "A Flecha Perfurante acontece a cada terceiro disparo.", "effect": "pierce_frequency", "value": 1.0},
		{"id": "siege_bolt", "title": "Virote de Cerco", "description": "Atravessa mais dois inimigos e preserva mais dano.", "effect": "pierce_power", "value": 1.0},
	],
	"hunter_mark": [
		{"id": "execution_mark", "title": "Marca da Execucao", "description": "O limite da Marca do Cacador aumenta de 30% para 45%.", "effect": "mark_cap", "value": 0.15},
		{"id": "shared_quarry", "title": "Presa Compartilhada", "description": "Todos os Arqueiros contribuem para a mesma marca no alvo.", "effect": "shared_mark", "value": 1.0},
	],
	"armor_break": [
		{"id": "deep_breach", "title": "Brecha Profunda", "description": "Ruptura aumenta o dano recebido em mais 10%.", "effect": "armor_break_power", "value": 0.10},
		{"id": "shrapnel_breach", "title": "Estilhaco Debilitante", "description": "Ruptura tambem afeta inimigos perto da explosao.", "effect": "armor_break_spread", "value": 1.0},
	],
	"long_fuse": [
		{"id": "mega_charge", "title": "Carga Monumental", "description": "Pavio Longo recebe +25% de dano e +20% de area.", "effect": "long_fuse_power", "value": 0.25},
		{"id": "guided_fuse", "title": "Pavio Guiado", "description": "Remove a penalidade de velocidade do projetil.", "effect": "long_fuse_speed", "value": 1.0},
	],
	"storm_polarity": [
		{"id": "closed_circuit", "title": "Circuito Fechado", "description": "A parcela compartilhada aumenta em 15 pontos percentuais.", "effect": "polarity_power", "value": 0.15},
		{"id": "four_poles", "title": "Quatro Polos", "description": "Qualquer alvo atingido ativa a ligacao entre as extremidades.", "effect": "polarity_always", "value": 1.0},
	],
	"storm_overload": [
		{"id": "unstable_grid", "title": "Rede Instavel", "description": "Sobrecarga detona no quarto choque.", "effect": "overload_frequency", "value": 1.0},
		{"id": "violent_discharge", "title": "Descarga Violenta", "description": "A detonacao recebe mais 60% do dano do ataque.", "effect": "overload_power", "value": 0.60},
	],
	"royal_capacitor": [
		{"id": "double_capacitor", "title": "Capacitor Duplo", "description": "A ativacao acontece um disparo antes.", "effect": "capacitor_frequency", "value": 1.0},
		{"id": "far_arc", "title": "Arco Distante", "description": "Ataques de Capacitor recebem dois saltos adicionais.", "effect": "capacitor_chain", "value": 2.0},
	],
	"grounding": [
		{"id": "giant_slayer", "title": "Mata-Gigantes", "description": "Recebe mais 30% de dano contra chefes.", "effect": "grounding_power", "value": 0.30},
		{"id": "stable_ground", "title": "Solo Estavel", "description": "Choques contra chefes aplicam lentidao em vez de stun.", "effect": "grounding_slow", "value": 1.0},
	],
	"solar_executor": [
		{"id": "last_light", "title": "Ultima Luz", "description": "Raio Executor ativa abaixo de 35% de vida.", "effect": "executor_threshold", "value": 0.10},
		{"id": "execution_ray", "title": "Raio da Sentenca", "description": "O bonus de execucao recebe mais 35% de dano.", "effect": "executor_power", "value": 0.35},
	],
	"mirror_network": [
		{"id": "grand_network", "title": "Grande Rede", "description": "Compartilha mais 25% da concentracao.", "effect": "mirror_power", "value": 0.25},
		{"id": "mirror_chorus", "title": "Coro dos Espelhos", "description": "A distancia da rede aumenta em 80.", "effect": "mirror_range", "value": 80.0},
	],
}

static func get_tower_stats(tower_type: String, level: int, branch: String = "", mastery: String = "") -> Dictionary:
	var definition: Dictionary = TOWERS[tower_type]
	var damage: float = definition.base_damage
	var attack_range: float = definition.base_range
	var cooldown: float = definition.base_cooldown
	var splash := 0.0
	var burn := 0.0
	var stun := 0.0
	var crit_chance := 0.0
	var chain_count := 0
	var split_count := 0
	var focus_growth := 0.0
	var slow := 1.0
	var slow_duration := 0.0
	var vulnerability := 0.0
	var vulnerability_duration := 0.0
	var support_damage := 0.0
	var support_rate := 0.0
	var wave_income := 0
	var boss_damage := 1.0
	var pierce_count := 0
	if level >= 2:
		damage *= 1.35
		attack_range += 10.0
	if tower_type == "archer":
		if branch == "ranger":
			cooldown *= 0.62 if level >= 4 else 0.76
			crit_chance = 0.24 if level >= 4 else 0.14
		elif branch == "ballista":
			damage *= 2.25 if level >= 4 else 1.72
			attack_range += 80.0 if level >= 4 else 45.0
			cooldown *= 1.28
	elif tower_type == "bombard":
		splash = 62.0
		if branch == "mortar":
			splash += 42.0 if level >= 4 else 24.0
			burn = 8.0 if level >= 4 else 5.0
		elif branch == "trebuchet":
			damage *= 2.0 if level >= 4 else 1.55
			splash += 15.0
			stun = 1.35 if level >= 4 else 0.75
			cooldown *= 1.25
	elif tower_type == "storm":
		chain_count = 2
		stun = 0.12
		if branch == "lightning":
			chain_count = 5 if level >= 4 else 4
			damage *= 1.42 if level >= 4 else 1.18
		elif branch == "thunder_bell":
			damage *= 1.75 if level >= 4 else 1.38
			cooldown *= 1.45
			stun = 1.15 if level >= 4 else 0.72
	elif tower_type == "solar":
		focus_growth = 0.12
		if branch == "beacon":
			focus_growth = 0.32 if level >= 4 else 0.22
			damage *= 1.22 if level >= 4 else 1.08
		elif branch == "prism":
			split_count = 3 if level >= 4 else 2
			damage *= 0.88
	elif tower_type == "crypt":
		if branch == "bone_legion":
			damage *= 1.30 if level >= 4 else 1.15
			split_count = 2 if level >= 4 else 1
		elif branch == "curse_well":
			vulnerability = 0.20 if level >= 4 else 0.12
			vulnerability_duration = 4.5 if level >= 4 else 3.5
	elif tower_type == "banner":
		support_damage = 0.08
		support_rate = 0.06
		wave_income = 5
		if branch == "war_banner":
			support_damage = 0.18 if level >= 4 else 0.12
			support_rate = 0.14 if level >= 4 else 0.10
		elif branch == "royal_mint":
			support_damage = 0.04
			support_rate = 0.04
			wave_income = 25 if level >= 4 else 15
	elif tower_type == "frost":
		slow = 0.72
		slow_duration = 2.3
		if branch == "glacier":
			slow = 0.46 if level >= 4 else 0.58
			slow_duration = 4.5 if level >= 4 else 3.2
			splash = 62.0 if level >= 4 else 38.0
		elif branch == "crystal":
			damage *= 1.70 if level >= 4 else 1.34
			crit_chance = 0.18 if level >= 4 else 0.10
	elif tower_type == "dragon_roost":
		if branch == "fire_dragon":
			splash = 92.0 if level >= 4 else 68.0
			burn = 20.0 if level >= 4 else 12.0
		elif branch == "storm_dragon":
			chain_count = 5 if level >= 4 else 3
			stun = 0.30 if level >= 4 else 0.18

	if level >= 5:
		damage *= 1.28
		attack_range += 10.0
		match mastery:
			"royal_pack": cooldown *= 0.72; split_count += 1
			"kings_eye": crit_chance += 0.20; attack_range += 35.0
			"scorpion": pierce_count += 4
			"siege_harpoon": boss_damage = 1.75; damage *= 1.18
			"greek_fire": burn += 12.0; splash *= 1.25
			"acid_cauldron": vulnerability = 0.24; vulnerability_duration = 4.0
			"shaker": splash *= 1.35; stun += 0.55
			"stone_meteor": damage *= 1.65; stun = 0.0
			"chain_storm": chain_count += 3
			"static_reactor": damage *= 1.20; chain_count += 1
			"last_toll": boss_damage = 1.55; damage *= 1.15
			"resonance": slow = 0.68; slow_duration = 2.8
			"solar_inquisitor": boss_damage = 1.45; focus_growth += 0.12
			"dawn_spear": pierce_count = 3
			"cathedral": split_count += 3
			"mirror_court": focus_growth += 0.20
			"ossuary": split_count += 3
			"soul_harvest": damage *= 1.35
			"plague_pit": splash = 72.0; vulnerability = maxf(vulnerability, 0.20)
			"death_oracle": vulnerability += 0.16; vulnerability_duration += 2.0
			"high_command": support_damage += 0.10; support_rate += 0.08
			"war_drums": support_rate += 0.18
			"grand_treasury": wave_income += 35
			"royal_patronage": wave_income += 20; support_damage += 0.10
			"permafrost": splash *= 1.35; slow_duration += 2.0
			"winter_heart": damage *= 1.25; slow = minf(slow, 0.40)
			"diamond_lance": damage *= 1.65; crit_chance += 0.18
			"shatterstorm": splash = maxf(splash, 82.0); damage *= 1.28
			"inferno": splash *= 1.35; burn += 18.0
			"ancient_flame": boss_damage = 1.80; burn += 10.0
			"sky_tempest": chain_count += 4
			"thunder_wyrm": damage *= 1.35; stun += 0.20
	return {
		"damage": damage, "range": attack_range, "cooldown": cooldown,
		"splash": splash, "burn": burn, "stun": stun, "crit_chance": crit_chance,
		"chain_count": chain_count, "split_count": split_count, "focus_growth": focus_growth,
		"slow": slow, "slow_duration": slow_duration,
		"vulnerability": vulnerability, "vulnerability_duration": vulnerability_duration,
		"support_damage": support_damage, "support_rate": support_rate, "wave_income": wave_income,
		"boss_damage": boss_damage, "pierce_count": pierce_count,
	}

static func get_upgrade_cost(tower_type: String, level: int) -> int:
	if not TOWERS.has(tower_type) or level < 1 or level > 4:
		return 0
	return int(TOWERS[tower_type].upgrade_costs[level - 1])

static func get_masteries(tower_type: String, branch: String) -> Dictionary:
	var result := {}
	for mastery_id in TOWERS[tower_type].masteries:
		var mastery: Dictionary = TOWERS[tower_type].masteries[mastery_id]
		if str(mastery.branch) == branch:
			result[mastery_id] = mastery
	return result

static func get_total_investment(tower_type: String, level: int) -> int:
	var total: int = int(TOWERS[tower_type].cost)
	for current_level in range(1, level):
		total += get_upgrade_cost(tower_type, current_level)
	return total

static func get_sell_value(tower_type: String, level: int) -> int:
	return int(floor(get_total_investment(tower_type, level) * 0.75))

static func get_wave(wave: int, faction_order: Array[String] = ["iron", "wild", "undead", "draconic"]) -> Array[Dictionary]:
	if wave < 1 or faction_order.size() < 4:
		return []
	var active_routes := get_active_route_count(wave)
	var chapter := mini(3, int((wave - 1) / 5))
	var local_wave := int((wave - 1) % 5) + 1
	var endless_level := maxi(0, wave - 20)
	var hp_scale := 1.0 + chapter * 0.22 + (local_wave - 1) * 0.055 + endless_level * 0.09
	var speed_scale := minf(1.32, 1.0 + chapter * 0.025 + endless_level * 0.006)
	var result: Array[Dictionary] = []
	for route_index in active_routes:
		var faction_id := faction_order[route_index]
		var faction: Dictionary = FACTIONS[faction_id]
		var available_units := mini(3, maxi(1, local_wave - 1))
		if wave > 20:
			available_units = 3
		var count := 6 + local_wave * 2 + chapter
		if local_wave == 5:
			count = 5 + chapter * 2
		for unit_index in count:
			var kind_index := unit_index % available_units
			if unit_index % 5 == 4 and available_units >= 3:
				kind_index = 2
			var spawn_time := unit_index * maxf(0.32, 0.72 - local_wave * 0.055) + route_index * 0.16
			result.append({
				"kind": faction.units[kind_index], "at": spawn_time, "route": route_index,
				"hp_scale": hp_scale, "speed_scale": speed_scale,
			})
	if local_wave == 5:
		var boss_route := active_routes - 1
		var boss_faction: Dictionary = FACTIONS[faction_order[boss_route]]
		result.append({
			"kind": boss_faction.boss, "at": 7.8 + chapter * 0.6, "route": boss_route,
			"hp_scale": hp_scale, "speed_scale": speed_scale,
		})
		if wave > 20 and int(wave / 5) % 2 == 0:
			var second_route := (boss_route + 2) % 4
			var second_faction: Dictionary = FACTIONS[faction_order[second_route]]
			result.append({"kind": second_faction.boss, "at": 10.0, "route": second_route, "hp_scale": hp_scale * 0.85, "speed_scale": speed_scale})
	return _ordered(result)

static func get_active_route_count(wave: int) -> int:
	return mini(4, 1 + maxi(0, int((wave - 1) / 5)))

static func get_wave_bonus(wave: int) -> int:
	return 28 + wave * 9 + get_active_route_count(wave) * 6

static func draw_cards(rng: RandomNumberGenerator, owned: Dictionary, minimum_rarity: String = "", count: int = 4, excluded_ids: Array[String] = []) -> Array[Dictionary]:
	var available: Array[Dictionary] = []
	for raw_card in CARDS:
		var card: Dictionary = raw_card
		if int(owned.get(card.id, 0)) < int(card.max) and str(card.id) not in excluded_ids:
			available.append(card)
	if available.size() <= count:
		return available.duplicate(true)

	var result: Array[Dictionary] = []
	var tower_cards: Array[Dictionary] = available.filter(func(card: Dictionary) -> bool: return card.kind == "tower")
	if not tower_cards.is_empty():
		var guaranteed := _weighted_pick(rng, tower_cards, minimum_rarity)
		result.append(guaranteed)
		available.erase(guaranteed)
	while result.size() < count and not available.is_empty():
		var picked := _weighted_pick(rng, available, minimum_rarity if result.is_empty() else "")
		result.append(picked)
		available.erase(picked)
	result.shuffle()
	return result

static func get_card_evolutions(card_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for evolution in CARD_EVOLUTIONS.get(card_id, []):
		result.append(evolution)
	return result

static func available_relics(owned_relics: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for relic in RELICS:
		if not bool(owned_relics.get(relic.id, false)):
			result.append(relic)
	return result

static func category_bonus_text(category: String, count: int) -> String:
	match category:
		"Disparos":
			return "2: +15% cadencia | 4: flechas bifurcam" if count < 4 else "Sinergia maxima: flechas bifurcam"
		"Cerco":
			return "2: +15% area | 4: fogo reforcado" if count < 4 else "Sinergia maxima: fogo reforcado"
		"Guardiao":
			return "2: +20% dano | 4: -20% recarga" if count < 4 else "Sinergia maxima: recargas reduzidas"
		"Realeza":
			return "2: +25% bonus de onda | 4: +3 ouro por abate" if count < 4 else "Sinergia maxima: tesouro de guerra"
		"Tempestade":
			return "2: +1 salto | 4: choque prolongado" if count < 4 else "Sinergia maxima: tempestade prolongada"
		"Sagrado":
			return "2: +15% alcance | 4: prisma adicional" if count < 4 else "Sinergia maxima: refracao total"
		"Necromancia":
			return "2: +2 almas | 4: maldicoes ampliadas" if count < 4 else "Sinergia maxima: colheita sombria"
		"Inverno":
			return "2: +10% lentidao | 4: estilhacos ampliados" if count < 4 else "Sinergia maxima: inverno eterno"
		"Draconico":
			return "2: +15% queimadura | 4: sopro ancestral" if count < 4 else "Sinergia maxima: dominio draconico"
	return ""

static func _group(kind: String, count: int, interval: float, start: float = 0.0) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for index in count:
		result.append({"kind": kind, "at": start + index * interval})
	return result

static func _interleave(pattern: Array[String], repetitions: int, interval: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var index := 0
	for _repeat in repetitions:
		for kind in pattern:
			result.append({"kind": kind, "at": index * interval})
			index += 1
	return result

static func _ordered(entries: Array[Dictionary]) -> Array[Dictionary]:
	entries.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return float(left.at) < float(right.at))
	return entries

static func _weighted_pick(rng: RandomNumberGenerator, pool: Array[Dictionary], minimum_rarity: String = "") -> Dictionary:
	var candidates := pool
	if not minimum_rarity.is_empty():
		var minimum_rank := _rarity_rank(minimum_rarity)
		var filtered: Array[Dictionary] = pool.filter(func(card: Dictionary) -> bool: return _rarity_rank(card.rarity) >= minimum_rank)
		if not filtered.is_empty():
			candidates = filtered
	var total_weight := 0.0
	for card in candidates:
		total_weight += _rarity_weight(card.rarity)
	var roll := rng.randf() * total_weight
	for card in candidates:
		roll -= _rarity_weight(card.rarity)
		if roll <= 0.0:
			return card
	return candidates.back()

static func _rarity_weight(rarity: String) -> float:
	match rarity:
		"rara": return 0.34
		"lendaria": return 0.09
		_: return 1.0

static func _rarity_rank(rarity: String) -> int:
	match rarity:
		"rara": return 1
		"lendaria": return 2
		_: return 0
