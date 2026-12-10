class_name HeroDB
extends RefCounted

## Dados dos 3 personagens do protótipo (modelos novos em assets/models/heroes/).
## yaw: ajuste de rotação do modelo (graus) se ele estiver "olhando" pro lado errado.

static func get_def(hid: String) -> Dictionary:
	return DEFS[hid]

static func ids() -> Array:
	return ["mono", "luma", "masq"]

const DEFS := {
	"mono": {
		"name": "Mono", "title": "O Catador de Goticas", "role": "Atirador (ADC)",
		"icon": "mono", "model": "mono", "normal_ext": "png", "yaw": 0.0, "height": 2.3,
		"color": Color(0.65, 0.35, 1.0),
		"hp": 700.0, "mana": 300.0, "dmg": 52.0, "range": 9.0, "speed": 6.2, "interval": 0.9,
		"ranged": true, "proj_speed": 24.0,
		"passive": "Góticas: a cada 5º ataque dispara uma gótica que causa +60 de dano.",
		"skills": [
			{"name": "Osso", "type": "skillshot", "mana": 40.0, "cd": 5.0, "dmg": 95.0, "range": 15.0, "radius": 1.0, "speed": 28.0,
			 "desc": "Arremessa um osso em linha reta."},
			{"name": "Lamento", "type": "buff", "mana": 50.0, "cd": 12.0, "spd": 0.25, "atk": 0.6, "t": 4.0,
			 "desc": "Velocidade de ataque +60% e movimento +25% por 4s."},
			{"name": "Queixada", "type": "aoe_self", "mana": 50.0, "cd": 10.0, "dmg": 85.0, "radius": 5.0, "stun": 1.2,
			 "desc": "Mordida em área ao redor: dano e atordoa 1,2s."},
			{"name": "Chuva de Góticas", "type": "aoe_target", "mana": 80.0, "cd": 30.0, "dmg": 45.0, "radius": 5.0, "range": 16.0, "ticks": 5, "interval": 0.5,
			 "desc": "Chuva de góticas na área do mouse (5 pulsos)."},
		],
	},
	"luma": {
		"name": "Luma", "title": "A Gatinha Testinha", "role": "Assassina",
		"icon": "luminha", "model": "luma", "normal_ext": "jpg", "yaw": 0.0, "height": 2.0,
		"color": Color(0.3, 1.0, 0.7),
		"hp": 600.0, "mana": 350.0, "dmg": 48.0, "range": 8.0, "speed": 6.8, "interval": 0.95,
		"ranged": true, "proj_speed": 22.0,
		"passive": "Quadrakill: abater um campeão zera todos os recargas e dá velocidade por 3s.",
		"skills": [
			{"name": "Pega pra mimmm", "type": "skillshot", "mana": 50.0, "cd": 8.0, "dmg": 70.0, "range": 13.0, "radius": 1.2, "speed": 22.0, "charm": 1.3,
			 "desc": "Charme: puxa o primeiro inimigo atingido até você."},
			{"name": "Testa reluzente", "type": "aoe_self", "mana": 50.0, "cd": 9.0, "dmg": 85.0, "radius": 4.5, "slow": 0.4, "slow_t": 2.0,
			 "desc": "Clarão em área: dano e lentidão de 40%."},
			{"name": "Passeio pelo valão", "type": "dash", "mana": 40.0, "cd": 11.0, "dist": 8.0, "spd": 0.3, "t": 2.0,
			 "desc": "Avança até o mouse e ganha velocidade."},
			{"name": "Finamentos", "type": "aoe_target", "mana": 100.0, "cd": 35.0, "dmg": 220.0, "radius": 4.0, "range": 14.0, "delay": 0.8, "exec": true,
			 "desc": "Golpe retardado na área do mouse. +50% dano em alvos com pouca vida."},
		],
	},
	"masq": {
		"name": "Masqueico", "title": "O Rei da Bagunça", "role": "Lutador",
		"icon": "masqueico", "model": "masq", "normal_ext": "jpg", "yaw": 0.0, "height": 2.4,
		"color": Color(1.0, 0.35, 0.55),
		"hp": 780.0, "mana": 250.0, "dmg": 58.0, "range": 3.6, "speed": 6.4, "interval": 1.0,
		"ranged": false, "proj_speed": 0.0,
		"passive": "Modo TikTok: cada ataque dá +8% de velocidade de ataque (até 5 acúmulos).",
		"skills": [
			{"name": "Manda Celular", "type": "skillshot", "mana": 40.0, "cd": 6.0, "dmg": 80.0, "range": 12.0, "radius": 0.9, "speed": 26.0, "slow": 0.3, "slow_t": 1.5,
			 "desc": "Arremessa o celular: dano e lentidão."},
			{"name": "Vai Romeu / Joaquim", "type": "skillshot", "mana": 60.0, "cd": 10.0, "dmg": 70.0, "range": 11.0, "radius": 2.0, "speed": 12.0, "stun": 0.6, "pierce": true,
			 "desc": "Gato ciclone atravessa os inimigos e os atordoa."},
			{"name": "Testuda", "type": "buff", "mana": 50.0, "cd": 12.0, "shield": 150.0, "dr": 0.3, "t": 3.0, "radius": 3.0, "dmg": 40.0,
			 "desc": "Cabeçada: escudo, -30% de dano recebido por 3s e dano em volta."},
			{"name": "Modo Depressão", "type": "aoe_self", "mana": 90.0, "cd": 40.0, "dmg": 120.0, "radius": 8.0, "slow": 0.5, "slow_t": 3.0,
			 "desc": "Onda de tristeza: dano e lentidão de 50% em área grande."},
		],
	},
}
