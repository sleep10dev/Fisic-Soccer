# Fisic Soccer — futebol 3D physics-based para Android

Jogo de futebol 3D original, feito em **Godot 4.5 + GDScript**, com partidas 5x5,
física dinâmica, IA local e controles 100% touchscreen. Funciona **offline**, sem
permissão de internet, sem telemetria e sem assets externos: campo, estádio,
torcida, uniformes, bola, efeitos e sons são gerados em tempo de execução.

## Baixar / instalar

- APK de teste: `build/FisicSoccer.apk` (debug, chave de debug).
- APK de release assinado: `build/FisicSoccer-release.apk` (chave própria).
- Instalação: `adb install -r build/FisicSoccer-release.apk` ou copie o APK para o celular
  e permita "instalar de fontes desconhecidas".
- Requisitos: Android 7.0 (API 24) ou superior, landscape, 1 GB RAM+.
- Build desktop para teste rápido: `build/FisicSoccer.exe`.

## Controles

Touch (padrão, canhoto e reposicionável em Ajustes):

| Controle | Ação |
| --- | --- |
| Analógico (lado do polegar) | Correr e girar; nasce onde o dedo encosta |
| PASSE | Passe rasteiro para o companheiro mais bem posicionado na direção do analógico |
| CHUTE | Segure para carregar (anel de força) e solte para finalizar |
| CORRIDA | Segure para sprint; consome energia |
| CARRINHO | Carrinho deslizante: rouba a bola e desequilibra o adversário |
| TROCAR | Alterna o jogador controlado (há troca automática quando a bola muda de lado) |

Teclado no desktop (para testes): WASD/setas, J passe, K chute (segure), Shift
corrida, X carrinho, Tab trocar, Esc pausa.

## Clubes

| Clube | Sigla | Cor |
| --- | --- | --- |
| Chape | CHA | verde |
| Pouso Alegre | POU | vermelho |
| Novo Horizonte | NHO | amarelo |
| Náutico Azul | NAU | azul |
| Mogiana FC | MOG | roxo |
| Brazuca FC | BRA | verde/amarelo |

## Personagens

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

## Sistemas implementados

- **Física**: bola é `RigidBody3D` livre (nunca "grudada"), com atrito de rolagem,
  curva por rotação, rebote em traves e no chão, transferência de momento no corpo
  a corpo, condução por toques e domínio que reduz a velocidade de bolas fortes.
- **Jogadores**: `CharacterBody3D` com aceleração/desaceleração progressiva,
  penalidade em curvas fechadas, sprint com energia, chute carregado, passe com
  lead, carrinho, separação corporal, desequilíbrio e comemoração. A locomoção é
  responsiva por cápsula; a queda é **ragdoll físico** (ver abaixo).
- **Personagens**: os 8 modelos GLB do pacote do mannequin entram em campo com
  animações de idle/andar/correr/mergulhar/levantar do próprio rig e uniforme
  recolorido para o clube. Cada um tem atributos próprios (velocidade, aceleração,
  potência de chute, energia e força), exibidos no elenco do menu. Goleiros usam
  Laranja/Neon; a pele do ragdoll acompanha o personagem.
- **IA offline**: máquina de estados por função (goleiro, zagueiro, meio, ataque)
  com perseguição com predição, marcação, pressão, passe, finalização, defesa de
  goleiro com mergulho e três níveis de dificuldade (reação, precisão, agressão).
- **Regras**: dois tempos configuráveis (2/3/5 min), kickoff, gol, lateral,
  escanteio, tiro de meta, intervalo com troca de lado, placar, posse, finalizações
  e passes no resumo final.
- **Câmera**: terceira pessoa baixa, atrás dos ombros/cabeça do jogador,
  acompanhando suavemente a direção em que ele olha. Visão horizontal, personagem
  centralizado, amortecimento de posição/rotação, colisão com placas, rede e
  arquibancadas, distância/altura ajustáveis e tremor em gols e carrinhos.
- **Interface**: HUD (placar, relógio, energia, posse, avisos), menus completos,
  pausa, resultado, tutorial e ajustes persistentes (`user://settings.cfg`).
- **Controles touch**: multitouch real (analógico + botões simultâneos), feedback
  visual, vibração opcional, opacidade/escala, canhoto e layout arrastável.
- **Ragdoll**: cada jogador monta sob demanda um rig de 11 corpos rígidos e 10
  juntas `Generic6DOFJoint3D` com limites anatômicos (coluna, pescoço, ombros,
  cotovelos, quadris e joelhos) em `scripts/entities/ragdoll.gd`. Massas realistas,
  autocolisão entre membros, CCD nos segmentos rápidos e impulso coerente com a
  pose atual do jogador. Ele substitui o corpo em carrinhos, choques acima de
  ~8,6 m/s e dives: os corpos tombam, colidem com gramado, bola, placas e outros
  jogadores, e o jogador se levanta com transição suave. A cápsula de gameplay
  fica desativada durante a queda e volta ao levantar; no máximo 3 ragdolls
  simultâneos para manter o FPS.
- **Áudio**: síntese procedural (chute, passe, apito, gol, trave, carrinho, torcida).

## Estrutura

```
main.tscn                 cena raiz
scripts/main.gd           shell do app: menu, partida, pausa, resultado
scripts/autoload/         settings, áudio procedural, clubes/formação
scripts/core/match.gd     regras, estados, câmera, estatísticas, input
scripts/entities/         ball.gd, player.gd, brain.gd (+ shader da bola)
scripts/world/            stadium.gd, camera_rig.gd, pitch.gdshader
scripts/ui/               ui_kit, menu, HUD, touch, pausa, resultado
assets/characters/       8 personagens GLB derivados do mannequin + packing original
tools/characters/        pipeline de variações (materiais apenas; rig intacto)
tests/                   simulação acelerada de IA x IA e geradores de screenshots
```

## Rodar e buildar

Pré-requisitos: Godot 4.5 (templates de exportação), JDK 17, Android SDK
(platform 35, build-tools 34+).

```bash
# abrir no editor
godot --path .

# testar um jogo inteiro com IA x IA em headless
godot --headless --path . res://tests/sim_test.tscn

# exportar APK de debug
godot --headless --path . --export-debug "Android" build/FisicSoccer.apk

# exportar build desktop Windows
godot --headless --path . --export-debug "Windows Desktop" build/FisicSoccer.exe
```

O preset Android usa `package/unique_name="ai.particle.fisicsoccer"`, minSdk 24,
targetSdk 35, arm64-v8a + armeabi-v7a, ícone adaptativo, modo imersivo,
landscape, `permissions/internet=false` e `permissions/vibrate=true`.

### Assinar versão de release

Gere uma keystore e preencha `keystore/release*` em `export_presets.cfg`:

```bash
keytool -genkeypair -v -keystore fisicsoccer-release.keystore -alias fisicsoccer \
  -keyalg RSA -keysize 2048 -validity 10000
godot --headless --path . --export-release "Android" build/FisicSoccer-release.apk
```

## Ajustes rápidos de gameplay

- Velocidade/energia: `scripts/entities/player.gd` (`WALK_SPEED`, `SPRINT_SPEED`,
  `ACCEL`, dreno de stamina).
- Bola: `scripts/entities/ball.gd` (`gravity_scale`, atrito em `_integrate_forces`,
  massa, bounce) e `scripts/entities/ball.gdshader`.
- Dificuldade da IA: `scripts/entities/brain.gd` (`_interval`, `_accuracy`,
  `_aggression`) e `scripts/autoload/teams.gd` (formação).
- Câmera: `scripts/world/camera_rig.gd` (distância, altura, amortecimento, FOV).
- Layout dos controles: `scripts/autoload/settings.gd` (`DEFAULT_LAYOUT`).

## Originalidade

Não há código, modelos, textos, interface ou assets de *Rabona*. O jogo usa
apenas referência de conceito (futebol arcade com física). Clubes, nomes,
uniformes, slogans, paleta e identidade **Fisic Soccer** são fictícios e originais.


## Pacote de personagens (GLB)

Em `assets/characters/` estão 8 variações do Rizz Wizards Mannequin, geradas sem
alterar geometria, esqueleto, nomes de ossos, pesos, bind matrices ou animações —
apenas a atribuição de material por triângulo e as cores mudam:

| # | Personagem | Pele | Camisa | Padrão | Manga |
|---|---|---|---|---|---|
| 01 | Esmeralda | `#E7B48B` | `#10C08A` | listras | curta |
| 02 | Coral | `#C98A5E` | `#E1482E` | sólida | longa |
| 03 | Azul | `#8C5A3C` | `#2760DB` | listras | curta |
| 04 | Areia | `#6B4229` | `#F2C94C` | sólida | longa |
| 05 | Violeta | `#3E2418` | `#7B3FE4` | metades | curta |
| 06 | Serra | `#F1C7A5` | `#F7F7F2` / `#1E7A46` | metades | longa |
| 07 | Laranja | `#A66A42` | `#FF7A1A` | sólida | curta |
| 08 | Neon | `#5A3524` | `#101418` / `#19E0C0` | listras | longa |

Cada `character.glb` tem 24 ossos, 10 animações e os mesmos 11.032 triângulos do
original (ver `assets/characters/validation.json` e `assets/characters/README.md`).
O pack está pronto para a próxima etapa: ligar o modelo e as animações ao
gameplay e ao ragdoll por osso. O jogo em campo ainda usa os bonecos procedurais.
