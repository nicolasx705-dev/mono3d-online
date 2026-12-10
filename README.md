# Liga dos Babacas 3D EDITION REMAKE REMASTERED

**Protótipo jogável (3x3)** — MOBA 3D single-player com bots, torres, nexus e minions.

---

## 🎮 Visão Geral

Versão prototype do seu jogo Mono3D portada para **Godot 4.3+**. Roda direto no Editor (F5 na cena `Proto.tscn`).

**3 Heróis jogáveis:**
| Herói | Papel | Estilo |
|-------|-------|--------|
| **Mono** | Atirador (ADC) | Range 9.0, Góticas passivas, skills de controle/área |
| **Luma** | Assassina | Alta mobilidade, charm, burst, reset de CDs no abate |
| **Masqueico** | Lutador | Melee, sustain, shields, controle de área |

---

## 🗺️ Mapa (Arena 3x3)

```
Time Azul (esquerda)          Time Vermelho (direita)
[ Nexus ] —— [ Torre ] —— [ Lane 3x3 ] —— [ Torre ] —— [ Nexus ]
```

- **Arena**: 80x30 unidades (X=±40, Z=±15)
- **Lane central**: faixa 12u de largura
- **Nexus**: 3200 HP, raio 2.4
- **Torres**: 1600 HP, range 13, ataque à distância
- **Minions**: spawn a cada 18s, 3 por onda por time

---

## ⚔️ Controles (Em Jogo)

| Input | Ação |
|-------|------|
| **Botão Direito** | Mover / Atacar alvo clicado |
| **Botão Esquerdo** | Ataque-mover (move e ataca inimigos no caminho) |
| **A** | Ataque-mover (mesmo do botão esquerdo) |
| **S** | Parar |
| **Q / W / E / R** | Habilidades (miram no mouse) |
| **Esc** | Reiniciar partida |

---

## 🤖 Bots & IA

- **Aliados (2)**: Escolhem alvos, usam skills, fogem se <30% HP
- **Inimigos (3)**: Mesmo comportamento, protegem torres/nexus
- **Target priority**: Minions > Heróis > Torres/Nexus (ajustável por `minion_first`)

---

## 📁 Estrutura Principal

```
mono3d_online/
├── project.godot
├── scenes/
│   ├── Proto.tscn          # ← CENA PRINCIPAL (F5 aqui)
│   ├── Main.tscn           # (vazio, legacy)
│   └── Hero.tscn           # Template herói
├── scripts/
│   └── proto/
│       ├── Game.gd         # Lógica principal (arena, spawn, waves, input)
│       ├── Hero.gd         # Herói (movimento, skills, CDs, passivas)
│       ├── HeroDB.gd       # Stats dos 3 heróis (modelos .obj + texturas)
│       ├── Unit.gd         # Base: minion, torre, nexus, herói
│       ├── Proj.gd         # Projéteis (homing, skillshots, aoe)
│       ├── Hud.gd          # UI: vida, mana, CDs, kills, msg de fim
│       └── SelectScreen.gd # Tela de escolha de herói
├── assets/
│   └── models/heroes/
│       ├── mono.obj/.jpg/.png
│       ├── luma.obj/.jpg
│       └── masq.obj/.jpg
```

---

## 🚀 Como Rodar

1. **Godot 4.3+** → Import → Selecione pasta `mono3d_online`
2. **FileSystem** → `scenes/Proto.tscn` → **F5** (Play)
3. **Tela de seleção** → Clique num herói → Jogo inicia

**Autoteste (headless):**
```bash
# Linux/Mac
PROTO_AUTOTEST=mono godot --headless --scene res://scenes/Proto.tscn

# Windows PowerShell
$env:PROTO_AUTOTEST="mono"; godot --headless --scene res://scenes/Proto.tscn
```

---

## 🔧 Ajustes Rápidos

**HeroDB.gd** — stats, skills, modelo, yaw, height:
```gdscript
"mono": {
    "hp": 700.0, "mana": 300.0, "dmg": 52.0, "range": 9.0,
    "speed": 6.2, "interval": 0.9, "ranged": true,
    "skills": [ { "name": "Osso", "type": "skillshot", ... }, ... ]
}
```

**Game.gd** — constantes de arena:
```gdscript
const ARENA_X := 40.0
const ARENA_Z := 15.0
# Wave interval: 18.0s (linha 418)
```

---

## 📦 Assets Necessários

Coloque em `assets/models/heroes/`:
```
mono.obj          + mono_basecolor.jpg + mono_normal.png
luma.obj          + luma_basecolor.jpg + luma_normal.jpg
masq.obj          + masq_basecolor.jpg + masq_normal.jpg
```

*(Os modelos originais .glb do LÖVR não são usados aqui — usa .obj + texturas)*

---

## 🧱 Código Legado (Não Usado)

O projeto contém o código completo de **multiplayer (ENet listen server)** nas pastas:
- `scripts/core/` — HeroData, MapData, AbilitySystem
- `scripts/network/` — NetworkManager, GameState (autoritative)
- `scripts/gameplay/` — HeroController, MapController, etc.
- `scenes/` — Menu.tscn, Map.tscn, Tower.tscn, Minion.tscn, etc.

**Não estão conectados ao Proto.tscn atual.** Servem como base para futura versão online.

---

## 🐛 Troubleshooting

| Problema | Solução |
|----------|---------|
| Modelo não aparece | Confira `.obj` + texturas em `assets/models/heroes/` |
| Modelo de lado errado | Ajuste `yaw` no `HeroDB.gd` (graus) |
| Tamanho errado | Ajuste `height` no `HeroDB.gd` |
| Erro de textura normal | Verifique `normal_ext` (png/jpg) no `HeroDB.gd` |
| Minions não spawnam | Verifique se `started == true` e `wave_t` roda no `_process` |

---

## 📄 Licença

Projeto pessoal para jogar com amigos. Assets originais do seu jogo Mono3D (LÖVR).

---

**Divirtam-se!** 🎮 Qualquer dúvida, é só chamar.