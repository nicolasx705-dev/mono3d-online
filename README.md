# Liga dos Babacas 3D EDITION REMAKE REMASTERED - MOBA 3D Multiplayer

Versão online do seu jogo Mono3D (LÖVR) portada para **Godot 4.3+** com multiplayer via ENet.

## 🎮 Características

- **4 Heróis**: Mono, Luminha, Jaj, Masqueico (modelos .glb originais)
- **Mapa completo**: 3 lanes, torres, nexus, minions (ondas a cada 22s)
- **Matinhos (Bushes)**: Fog of war determinístico (portado do bush.lua)
- **Habilidades Q/W/E/R**: Com cooldown, mana, ranks (1-5), passivas
- **Teteu**: Passiva secreta Mono + Masqueico (evento multiplayer único)
- **IA dos Bots**: Last-hit, roam, recall <30% HP, skills vs campeões
- **Multiplayer**: Listen Server (ENet) - um host, até 9 clientes
- **Export Web**: Jogue no browser (WebAssembly)

## 📁 Estrutura

```
mono3d_online/
├── project.godot              # Config do projeto
├── export_presets.cfg         # Preset Web export
├── assets/
│   ├── models/                # .glb originais (toothy, luminha, jaj, masqueico)
│   ├── textures/              # map.jpg, collision.png
│   ├── ui/                    # Portraits, ícones skills
│   └── environments/          # Sky + Environment
├── scenes/
│   ├── Main.tscn              # Entry point (autoloads + Menu/Map)
│   ├── Menu.tscn              # Seleção de herói + Host/Join
│   ├── Map.tscn               # Mapa do jogo
│   ├── Hero.tscn              # Template herói
│   ├── Tower.tscn             # Torre
│   ├── Minion.tscn            # Minion
│   ├── Nexus.tscn             # Nexus
│   ├── Projectile.tscn        # Projéteis
│   ├── Bush.tscn              # Matinho
│   └── AoEEffect.tscn         # Áreas de efeito
├── scripts/
│   ├── core/
│   │   ├── HeroData.gd        # Stats/heróis (abilities.lua + aidata.lua)
│   │   ├── MapData.gd         # Mapa, lanes, colisão, bushes (world.lua + bush.lua)
│   │   └── AbilitySystem.gd   # Q/W/E/R + Teteu (abilities.lua + teteu.lua)
│   ├── network/
│   │   ├── NetworkManager.gd  # ENet host/join, RPCs, state sync
│   │   └── GameState.gd       # Estado autoritativo (heróis, minions, torres)
│   └── gameplay/
│       ├── MenuController.gd  # Menu UI + network panel
│       ├── MapController.gd   # Spawn visual, camera, input
│       ├── HeroController.gd  # Movimento, skills, previsão cliente
│       ├── Tower.gd           # IA torre
│       ├── Minion.gd          # IA minion (lane, target, attack)
│       ├── Nexus.gd           # IA nexus
│       ├── Projectile.gd      # Projéteis (homing, bounce, explosive)
│       ├── Bush.gd            # Matinho animado + fog of war
│       └── AoEEffect.gd       # Áreas de efeito expandindo
```

## 🚀 Como Rodar

### 1. Abra no Godot 4.3+
```
Godot 4.3+ → Import → Selecione a pasta "mono3d_online"
```

### 2. Configure os Assets
Os modelos `.glb` já estão em `assets/models/`. Se quiser usar os originais do LÖVR:
```bash
# Copie seus .glb para assets/models/
cp /caminho/para/seus/*.glb assets/models/
```

### 3. Teste Local (Single Player / Treino)
1. Abra a cena `Main.tscn`
2. Pressione **F5** (Play)
3. No menu: clique num herói → **TREINO (Espaço)** para arena
4. Controles: WASD mover, Q/W/E/R skills, Click esquerdo ataque, Y camera livre, Esc menu

### 4. Multiplayer LAN (Listen Server)

**Host (quem cria a partida):**
1. No menu: digite seu nome → **HOSTEAR PARTIDA**
2. Aguarde jogadores conectarem
3. Escolha herói → **JOGAR**

**Clients (quem entra):**
1. No menu: digite seu nome → IP do host (ex: `192.168.1.50`) → **CONECTAR**
2. Escolha herói → **JOGAR**

> **Dica**: Porta padrão `7777` (UDP). Configure port forward no roteador se jogarem pela internet.

### 5. Export Web (Jogar no Browser)

1. **Project → Export** → Selecione preset **"Web"**
2. **Export Project** → Pasta `export/web/`
3. Sirva com servidor HTTPS (necessário para WebAssembly + SharedArrayBuffer):
```bash
cd export/web
python3 -m http.server 8080
# Ou use: npx serve -s -l 8080
```
4. Acesse `https://localhost:8080` (ou seu IP local)
5. **Importante**: Use `mkcert` para gerar certificado local HTTPS:
```bash
mkcert -install
mkcert localhost 127.0.0.1 ::1
# Sirva com: npx serve -s -l 8080 --ssl-cert localhost.pem --ssl-key localhost-key.pem
```

## 🎯 Controles (Em Jogo)

| Tecla | Ação |
|-------|------|
| **WASD** | Mover |
| **Q / W / E / R** | Habilidades |
| **Click Esquerdo** | Ataque básico (mira no mouse) |
| **F** | Jaj: Troca Água/Cachaça |
| **T** | Mono: Teteu (se Masqueico por perto) |
| **= / -** | Up/Down rank skills |
| **H** | Auto-dano (teste cura/escudo) |
| **Y** | Camera livre ↔ Travada no herói |
| **Setas / Espaço** | Modo espectar (quando morto) |
| **Esc** | Voltar ao menu |

## 🔧 Arquitetura de Rede

```
┌─────────────────────────────────────────────────────────┐
│                    HOST (Listen Server)                 │
│  ┌─────────────────────────────────────────────────┐   │
│  │ GameState (Autoritativo - 60 FPS physics)       │   │
│  │ • Heróis, Minions, Torres, Nexus, Projéteis     │   │
│  │ • Colisão, IA, Spawn waves, Vitória             │   │
│  └─────────────────────────────────────────────────┘   │
│                         │                               │
│                    ENet UDP (20-30 Hz)                  │
│                         │                               │
│  ┌─────────────────────────────────────────────────┐   │
│  │ HeroController (Local Player - Previsão)        │   │
│  │ • Input imediato → RPC para server              │   │
│  │ • Reconciliação via state_received              │   │
│  └─────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────┘
                         │
                    Internet/LAN
                         │
┌─────────────────────────────────────────────────────────┐
│                      CLIENTS                            │
│  • HeroController (Local Player - Previsão)             │
│  • Recebe state_received → interpola entidades remotas  │
│  • Render local apenas                                  │
└─────────────────────────────────────────────────────────┘
```

## 📦 Próximos Passos (Sugestões)

1. **Rollback Netcode**: Substitua state sync por `godot-ggpo` para competitivo
2. **Matchmaking**: Integre Nakama ou Matchbox para salas automáticas
3. **Reconexão**: Salve `GameState` em arquivo → reconecta e restaura
4. **Spectate/Replay**: Grave ticks do `GameState` → replay determinístico
5. **Balance**: Ajuste stats em `HeroData.gd` (já rank 1-5)
6. **Skins/Visuals**: Adicione variações nos modelos `.glb`

## 🐛 Troubleshooting

| Problema | Solução |
|----------|---------|
| "Collision shape empty" | Verifique se `collision.png` está em `assets/textures/` |
| Modelo não carrega | Confira se `.glb` tem `AnimationPlayer` com anims `idle`/`walk` |
| Multiplayer não conecta | Firewall UDP 7777; teste `ping` entre máquinas |
| Web export falha | Use HTTPS + headers COEP/COOP (já no `export_presets.cfg`) |
| Lag alto | Reduza `tick_rate` no `NetworkManager` (padrão 20Hz) |

## 📄 Licença

Projeto pessoal para jogar com amigos. Assets originais do seu jogo Mono3D.

---

**Divirtam-se!** 🎮 Qualquer dúvida, é só chamar.