# ⚽ Fisic Soccer

**Futebol 3D com física dinâmica, partidas 5v5 e arbitragem por dificuldade — feito em Godot 4.5 para Android.**

Fisic Soccer é um jogo de futebol independente, 100% offline, com partidas rápidas, ragdoll anatômico e um árbitro que muda conforme a dificuldade escolhida.

![Menu](screenshots/menu.png)
![Partida](screenshots/match.png)

## Destaques

- Partidas 5v5 com dois tempos, IA com pressão, cobertura e corridas de apoio.
- Bola física livre: passe, chute com carga, curva, quique e rolagem.
- Movimentação com aceleração, sprint, energia, carrinho e desequilíbrio.
- Câmera que enquadra jogador e bola, abrindo o campo quando a jogada se afasta.
- Controles touch multi-touch, com botões redimensionáveis e layout editável.
- Ragdoll com juntas anatômicas usando o próprio modelo do personagem.
- Oito personagens com atributos próprios e seis clubes originais.
- Clima com quatro condições, chuva em partículas e refletores noturnos.
- Controles touch com layout ajustável e opção para canhotos.
- Áudio 100% procedural, sem arquivos externos.

## Arbitragem por dificuldade

As regras ficam em um livro central (`scripts/core/rules.gd`), então nenhuma regra desativada interrompe a partida.

| Regra | Fácil | Normal | Difícil |
|---|:---:|:---:|:---:|
| Faltas | — | ✔️ | ✔️ |
| Escanteios | — | ✔️ | ✔️ |
| Pênaltis | — | — | ✔️ |
| Laterais | — | — | ✔️ |

- **Fácil — sem juiz:** carrinhos, empurrões e quedas não param o jogo; a bola rebate nas linhas e a física segue normal. Vale tudo.
- **Normal:** faltas e escanteios. Falta dentro da área vira cobrança na entrada da área e a lateral rebate.
- **Difícil:** faltas, pênaltis, escanteios e laterais, com detecção de contato mais rigorosa.

Cada infração monta a cobrança: bola parada, cobrador posicionado, barreira de três, goleiro na linha e demais jogadores reorganizados. Os avisos da HUD mostram sempre a equipe que vai cobrar.

## Qualidade gráfica

- Gramado procedural com listras de corte, variação de tom, desgaste e linhas nítidas.
- Materiais PBR em jogadores, bola, traves e arquibancadas, com normal map de tecido.
- Rede de gol em malha procedural e sombras dinâmicas do sol com ajuste por qualidade.
- Idle procedural: respiração, ombros, tronco, cabeça e transferência de peso.
- Presets **Baixo / Médio / Alto / Ultra** controlando MSAA, debanding, sombras, chuva e pós-processamento.

## Controles

| Ação | Touch | Desktop |
|---|---|---|
| Mover | analógico | WASD / setas |
| Passe | PASSE | J |
| Chute | CHUTE (segurar) | K |
| Corrida | CORRIDA | Shift |
| Carrinho | CARRINHO | X |
| Trocar jogador | TROCAR | Tab |
| Pausar | — | Esc |

## Estrutura

```
scripts/core/match.gd      partida, estados e set pieces
scripts/core/rules.gd      configuração de regras por dificuldade
scripts/entities/          jogador, bola, ragdoll, IA e idle
scripts/world/             estádio, clima, câmera e shaders
scripts/ui/                menus, HUD e controles touch
tests/                     cenários de teste headless
```

## Build

Pré-requisitos: Godot 4.5 com templates de exportação, JDK 17 e Android SDK.

```bash
godot --headless --path . --export-release "Android" build/FisicSoccer-release.apk
godot --headless --path . --export-release "Windows Desktop" build/FisicSoccer.exe
```

Requisitos do jogo: Android 7.0+, modo paisagem, 1 GB de RAM.

## Testes

```bash
godot --headless --path . tests/rules_test.tscn       # regras nas 3 dificuldades
godot --headless --path . tests/rules_match_sim.tscn  # partida completa por dificuldade
godot --headless --path . tests/physics_test.tscn     # física e colisões
```

## Créditos

- Estádio: "Football Stadium" por vinish.dev (CC BY 4.0).
- Bola: modelo Adidas Cafusa fornecido pelo projeto.
- Céu e atmosfera: addon Sky3D por Cory Petkovsek, J. Cuéllar e contribuidores (MIT).
