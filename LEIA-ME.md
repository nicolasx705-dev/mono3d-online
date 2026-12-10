# Liga dos Babacas 3D EDITION REMAKE REMASTERED – protótipo jogável (3x3)

Abra no Godot 4.6+ e aperte F5 (cena principal: scenes/Proto.tscn).

Personagens (modelos novos em assets/models/heroes/): Mono, Luma, Masqueico.
Você escolhe um; os outros dois viram aliados bots, e o time vermelho tem os 3 como bots.
Objetivo: destruir o Nexus inimigo (torre na frente de cada nexus, minions a cada 18s).

Controles: botão direito mover/atacar | botão esquerdo atacar / ataque-mover | A ataque-mover | S parar | Q W E R habilidades (miram no mouse) | Esc reinicia.

Ajustes rápidos em scripts/proto/HeroDB.gd: stats, skills, yaw (gira o modelo se estiver olhando pro lado errado) e height (tamanho).
Código novo: scripts/proto/. O código antigo (Map/Menu/GameState/rede) continua no projeto mas não é usado por enquanto.
