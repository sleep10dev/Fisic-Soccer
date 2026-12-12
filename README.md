# ⚽ Fisic Soccer

**Futebol 3D com física dinâmica, partidas 5v5 e uma experiência arcade para Android.**

O **Fisic Soccer** é um jogo independente de futebol desenvolvido na Godot. A proposta é oferecer partidas rápidas e divertidas, com movimentação dinâmica, física realista e uma experiência adaptada para dispositivos móveis.

## 💡 Sobre o projeto

O objetivo é criar um jogo de futebol com identidade própria, reunindo clubes, personagens, uniformes e sistemas desenvolvidos especialmente para o projeto.

O jogo também pode ser aproveitado offline, sem depender de uma conexão com a internet.

## ✅ Principais recursos

- Partidas de futebol 5 contra 5.
- Inteligência artificial para jogadores e goleiros.
- Física dinâmica da bola, com passes, chutes e colisões.
- Sistema de corrida, energia e carrinhos.
- Personagens com características e habilidades próprias.
- Animações de movimento e reações físicas.
- Câmera em terceira pessoa, posicionada atrás do jogador e próxima à altura dos ombros.
- Controles adaptados para telas touchscreen.
- Opção de personalização dos controles e layout para canhotos.
- Menus, placar, cronômetro, pausa e resultado das partidas.
- Efeitos sonoros e áudio do ambiente.
- Funcionamento offline.

## 🏟️ Clubes

O Fisic Soccer conta com seis clubes fictícios, cada um com sua própria identidade visual.

| Clube | Sigla | Cor |
|---|---|---|
| Chape | CHA | Verde |
| Pouso Alegre | POU | Vermelho |
| Novo Horizonte | NHO | Amarelo |
| Náutico Azul | NAU | Azul |
| Mogiana FC | MOG | Roxo |
| Brazuca FC | BRA | Verde e amarelo |

## 🧍 Personagens

O jogo possui oito personagens, com diferentes características e estilos de jogo.

| Personagem | Característica |
|---|---|
| Esmeralda | Equilibrada |
| Coral | Especialista em finalizações |
| Azul | Velocidade e aceleração |
| Areia | Resistência e força |
| Violeta | Agilidade |
| Serra | Resistência física |
| Laranja | Goleira |
| Neon | Goleira ágil |

## 🎮 Controles

Os controles foram pensados para oferecer uma experiência simples e intuitiva.

- **Analógico:** movimentar e girar o jogador.
- **PASSE:** passar a bola para um companheiro.
- **CHUTE:** carregar

## ⚽ Estádio e bola

- **Estádio:** modelo `football-stadium.glb` fornecido pelo projeto, alinhado à área de jogo de 100 x 64 m, com gramado, traves e limites com colisão. Crédito: “Football Stadium” por vinish.dev, CC BY 4.0.
- **Bola:** modelo Adidas Cafusa convertido do `.blend` fornecido. A representação visual foi trocada, mas a física continua a mesma: `RigidBody3D`, colisão esférica de 0,16 m de raio, massa, gravidade, quique, atrito, rolagem e chutes.
- Como as texturas externas do `.blend` não vieram no pacote, o visual da Cafusa usa um shader procedural sobre a geometria original.

## 🎮 Controles

Os controles foram pensados para oferecer uma experiência simples e intuitiva.

- **Analógico:** movimentar e girar o jogador.
- **PASSE:** passar a bola para um companheiro.
- **CHUTE:** carregar e soltar para finalizar.
- **CORRIDA:** sprint com consumo de energia.
- **CARRINHO:** roubar a bola e desequilibrar o adversário.
- **TROCAR:** alternar o jogador controlado.

Teclado no desktop: WASD/setas, J passe, K chute, Shift corrida, X carrinho, Tab trocar e Esc pausa.

## 🧱 Estrutura

```
main.tscn                 cena raiz
scripts/main.gd           shell do app: menu, partida, pausa, resultado
scripts/autoload/         settings, áudio procedural, clubes/formação/personagens
scripts/core/match.gd     regras, estados, câmera, estatísticas, input
scripts/entities/         ball.gd, player.gd, brain.gd, ragdoll.gd
scripts/world/            stadium.gd, camera_rig.gd, pitch.gdshader
scripts/ui/               ui_kit, menu, HUD, touch, pausa, resultado
assets/characters/        8 personagens GLB derivados do mannequin
assets/ball/              modelo Adidas Cafusa (GLB) e créditos
assets/stadium/           estádio fornecido (GLB) e créditos
tests/                    física, bola, câmera, ragdoll, IA e screenshots
```

## 🔨 Build

Pré-requisitos: Godot 4.5 com templates de exportação, JDK 17 e Android SDK (platform 35, build-tools 34+).

```bash
godot --headless --path . --export-debug "Android" build/FisicSoccer.apk
godot --headless --path . --export-release "Android" build/FisicSoccer-release.apk
godot --headless --path . --export-release "Windows Desktop" build/FisicSoccer.exe
```

## 📱 Plataforma

Android 7.0 ou superior, landscape, 1 GB de RAM ou mais. Também há build desktop para testes.

## 🎯 Objetivo

Construir uma experiência de futebol independente, com personalidade própria, física diferenciada e foco na diversão.

---

**Fisic Soccer** — Um novo jeito de jogar futebol.
