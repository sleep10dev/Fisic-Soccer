# ⚽ Fisic Soccer

**Futebol 3D com física dinâmica, partidas 5v5 e uma experiência arcade para Android.**

Fisic Soccer é um projeto independente desenvolvido em **Godot 4.5 e GDScript**, que busca combinar futebol arcade com física dinâmica, inteligência artificial e controles adaptados para dispositivos móveis.

## 💡 A ideia

Criar um jogo de futebol original, com partidas rápidas, movimentação dinâmica e liberdade para jogar offline. O projeto possui identidade própria, com clubes, personagens e sistemas desenvolvidos especialmente para o jogo.

## 🛠️ Tecnologias

- Godot Engine 4.5
- GDScript
- Física 3D
- Inteligência artificial local
- Modelos 3D e animações
- Exportação para Android

## ✅ O que já foi desenvolvido

- Partidas 5v5 com IA offline, dois tempos, gols, laterais, escanteios, tiro de meta e intervalo.
- Bola `RigidBody3D` livre, com atrito de rolagem, curva, quique em traves e no chão.
- Sistema de passes, chutes carregados, corrida com energia e carrinhos.
- Oito personagens GLB integrados ao gameplay, com animações de idle/andar/correr/mergulhar/levantar e atributos próprios.
- Ragdoll físico com 11 corpos e 10 juntas anatômicas, autocolisão, CCD e levantada suave.
- Movimento com aceleração progressiva, curvas, separação corporal e desequilíbrio.
- Clubes e uniformes originais, com elenco de personagens no menu.
- Câmera em terceira pessoa baixa, atrás dos ombros, acompanhando suavemente a direção do jogador.
- Controles touchscreen com multitouch, layout editável e opção canhoto.
- Menus, HUD, pausa, resultado, tutorial e configurações persistentes.
- Áudio procedural (chute, passe, apito, gol, trave, carrinho, torcida).
- Funcionamento offline, sem permissão de internet.

## 🏟️ Clubes

| Clube | Sigla | Cor |
| --- | --- | --- |
| Chape | CHA | verde |
| Pouso Alegre | POU | vermelho |
| Novo Horizonte | NHO | amarelo |
| Náutico Azul | NAU | azul |
| Mogiana FC | MOG | roxo |
| Brazuca FC | BRA | verde/amarelo |

## 🧍 Personagens

| Personagem | Característica |
| --- | --- |
| Esmeralda | equilibrada |
| Coral | finalizadora (+12% chute) |
| Azul | velocista (+7% velocidade, +12% aceleração) |
| Areia | forte (+18% resistência, +6% chute) |
| Violeta | ágil (+10% aceleração) |
| Serra | resistente (+15% energia, +6% força) |
| Laranja | goleira |
| Neon | goleira ágil (+15% aceleração) |

## 🎮 Controles

- **Analógico**: correr e girar.
- **PASSE**: passe para o companheiro mais bem posicionado.
- **CHUTE**: segure para carregar e solte para finalizar.
- **CORRIDA**: sprint com consumo de energia.
- **CARRINHO**: rouba a bola e desequilibra o adversário.
- **TROCAR**: alterna o jogador controlado.

Teclado no desktop: WASD/setas, J passe, K chute, Shift corrida, X carrinho, Tab trocar, Esc pausa.

## 📱 Plataforma

**Android 7.0 ou superior**, landscape, 1 GB RAM ou mais. O projeto também possui suporte a builds desktop para testes e desenvolvimento.

## 🚀 Próximas etapas

- Otimizar o desempenho e validar o FPS em dispositivos Android reais.
- Refinar o equilíbrio da IA e a finalização.
- Ampliar opções de câmera e apresentação.
- Realizar testes finais e preparar uma versão de lançamento.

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
tests/                    simulação IA x IA, física, câmera, ragdoll e screenshots
```

## 🔨 Build

Pré-requisitos: Godot 4.5 com templates de exportação, JDK 17 e Android SDK (platform 35, build-tools 34+).

```bash
# rodar no editor
godot --path .

# APK de debug
godot --headless --path . --export-debug "Android" build/FisicSoccer.apk

# APK de release assinado
godot --headless --path . --export-release "Android" build/FisicSoccer-release.apk

# build desktop
godot --headless --path . --export-release "Windows Desktop" build/FisicSoccer.exe
```

## 🎯 Objetivo

Construir uma experiência de futebol independente, com personalidade própria, física diferenciada e foco na diversão.

---

**Fisic Soccer** — Um novo jeito de jogar futebol.
