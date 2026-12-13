# ⚽ Fisic Soccer

**Futebol 3D com física dinâmica, partidas 5v5 e uma experiência arcade para Android.**

O **Fisic Soccer** é um jogo independente de futebol desenvolvido em **Godot 4.5 e GDScript**. A proposta é oferecer partidas rápidas e divertidas, com movimentação dinâmica, física realista e uma experiência adaptada para dispositivos móveis.

## 💡 Sobre o projeto

O objetivo é criar um jogo de futebol com identidade própria, reunindo clubes, personagens, uniformes e sistemas desenvolvidos especialmente para o projeto.

O jogo funciona offline, sem depender de conexão com a internet, e também possui build desktop para testes.

## ✅ Principais recursos

- Partidas de futebol 5 contra 5, com dois tempos e regras completas.
- Inteligência artificial para jogadores de linha e goleiros.
- Bola física livre, com passes, chutes, curva, quique e rolagem.
- Movimentação com aceleração, sprint, energia, carrinhos e desequilíbrio.
- Ragdoll físico com juntas anatômicas, usando o próprio modelo 3D do personagem e recuperação suave.
- Oito personagens com características e atributos próprios.
- Estádio 3D com campo, arquibancadas, traves e rede.
- Câmera em terceira pessoa, atrás do jogador e próxima à altura dos ombros.
- Sistema de clima com quatro condições, chuva 3D, refletores noturnos e transições suaves.
- Qualidade gráfica em quatro níveis, com MSAA, sombras dinâmicas e filtragem anisotrópica.
- Controles touchscreen com layout ajustável e opção para canhotos.
- Menus, placar, cronômetro, pausa, resultado e áudio procedural.
- Funcionamento 100% offline.

## ⚽ Estádio e bola

- **Estádio:** modelo `football-stadium.glb` fornecido pelo projeto, alinhado à área de jogo de 100 × 64 m, com colisão no gramado, traves, rede e limites.
- **Bola:** modelo Adidas Cafusa convertido do arquivo `.blend` fornecido. A física original foi preservada: `RigidBody3D`, colisão esférica de 0,16 m, massa, gravidade, quique, atrito, rolagem e chutes.
- Como as texturas externas do `.blend` não vieram no pacote, o visual da Cafusa utiliza um shader procedural sobre a geometria original.

## 🌦️ Clima e iluminação

O clima é sorteado no início de cada partida e não repete a condição da partida anterior:

| Condição | Céu e luz | Chuva | Refletores |
|---|---|---|---|
| Tempo firme | Céu limpo, sol forte | Não | Desligados |
| Nublado | Céu encoberto, luz difusa | Não | Desligados |
| Chuva | Céu carregado, névoa densa | Sim, partículas 3D | Ligados em intensidade baixa |
| Noite | Céu estrelado, lua | Não | Ligados |

- O céu, o sol, a lua e a atmosfera usam o addon **Sky3D**.
- A chuva usa `GPUParticles3D` nativo do Godot, acompanha a câmera e só existe na condição de chuva.
- As probabilidades de cada condição são ajustáveis em **Ajustes → Clima** e normalizadas no sorteio.
- A iluminação do estádio acompanha a condição, com refletores na noite e luz de preenchimento suave.
- As mudanças de clima durante a partida são opcionais e podem ser desativadas nos ajustes.

## 🎨 Gráficos e apresentação

- Materiais PBR nos personagens, com detalhe de tecido, brilho controlado e filtragem anisotrópica.
- Gramado procedural com listras de corte, variação natural, linhas nítidas e relevo sutil.
- Bola com painéis definidos, costuras e microtextura de superfície.
- Sombras dinâmicas do sol e sombras de contato para jogadores e bola.
- Animações de idle procedurais: respiração, ombros, cabeça e transferência de peso.
- Vinheta e grão discretos para dar profundidade à imagem.
- Níveis **Baixo**, **Médio**, **Alto** e **Ultra**, ajustando MSAA, sombras e efeitos.

## 🧑‍⚖️ Arbitragem por dificuldade

O árbitro é configurado por um livro de regras central (`scripts/core/rules.gd`), então nenhuma regra desativada consegue interromper a partida.

| Regra | Fácil | Normal | Difícil |
|---|:---:|:---:|:---:|
| Faltas | — | ✔️ | ✔️ |
| Escanteios | — | ✔️ | ✔️ |
| Pênaltis | — | — | ✔️ |
| Laterais | — | — | ✔️ |

- **Fácil:** jogo sem juiz. Carrinhos, empurrões e quedas não param a partida; a bola rebate nas linhas e o jogo segue (a física continua intacta).
- **Normal:** faltas e escanteios. Falta dentro da área vira cobrança na entrada da área, e a bola rebate na lateral.
- **Difícil:** faltas, pênaltis, escanteios e laterais, com detecção de contato mais rigorosa.

Cada infração prepara a cobrança: bola parada, cobrador posicionado, barreira de três, goleiro na linha e demais jogadores reorganizados. Os avisos da HUD mostram sempre a equipe que vai cobrar.

## 🏟️ Clubes

| Clube | Sigla | Cor |
|---|---|---|
| Chape | CHA | Verde |
| Pouso Alegre | POU | Vermelho |
| Novo Horizonte | NHO | Amarelo |
| Náutico Azul | NAU | Azul |
| Mogiana FC | MOG | Roxo |
| Brazuca FC | BRA | Verde e amarelo |

## 🧍 Personagens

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

## 🙂 Cabelo e expressões

O corpo e a cabeça do manequim original continuam intactos: cabelo e rosto são camadas extras presas ao osso `head` por um `BoneAttachment3D`, então acompanham animações e quedas sem deformar o modelo.

- **Cabelo** (`scripts/entities/character_look.gd`): seis estilos gerados em código (`buzz`, `short`, `bun`, `ponytail`, `mohawk`, `long`) e uma paleta de cores. Estilo e cor vêm do personagem e podem ser trocados por kit (`hair`, `hair_style`), o que já deixa o caminho aberto para customização.
- **Rosto** (`scripts/entities/face_controller.gd`): olhos com esclera e íris, sobrancelhas móveis, nariz e boca em malhas separadas. Cinco expressões — neutro, sorriso, esforço, surpresa e impacto — interpoladas suavemente, com piscada automática.
- **Gatilhos em jogo**: esforço ao correr/chutar, impacto em carrinho, queda e defesa, sorriso na comemoração e surpresa da goleira com bola rápida chegando.

## 🎮 Controles

- **Analógico:** movimentar e girar o jogador.
- **PASSE:** passar a bola para um companheiro.
- **CHUTE:** carregar e soltar para finalizar.
- **CORRIDA:** sprint com consumo de energia.
- **CARRINHO:** roubar a bola e desequilibrar o adversário.
- **TROCAR:** alternar o jogador controlado.

No desktop: WASD/setas para mover, J para passe, K para chute, Shift para corrida, X para carrinho, Tab para trocar e Esc para pausar.

## 🏃 Animações

O jogo usa clips retargetados de dois pacotes mocap (KinemIQ e MotionSmith), aplicados ao esqueleto dos jogadores existentes sem trocar nenhum modelo.

| Clip | Uso |
|---|---|
| `idle_loose` | respiração parado |
| `walk2` / `run2` / `sprint` | locomoção em três ritmos |
| `backpedal` / `dribble` | recuada e condução de bola |
| `kick` / `header` | chute e cabeceio |
| `keeper_ready` / `dive` | posição base e defesa da goleira |
| `jump_off` / `jump_air` / `jump_land` | pulo |
| `stumble` / `getup` / `fall_back` | cambaleio, levantar e queda |

Os clipes ficam em `assets/animations/*.res` e entram no `AnimationPlayer` do personagem como biblioteca `pack`. A camada aditiva de respiração (`IdleMotion`) continua atuando por cima.

Para regerar os clipes, copie os GLBs originais para `anim_pack_src/` e rode:

```bash
godot --headless --path . --script tools/bake_animations.gd
```

O baker transfere as rotações em espaço global (funciona tanto com rigs de esqueleto quanto com os GLBs de animação pura), separa o balanço vertical do quadril e descarta o deslocamento horizontal, que continua sendo controlado pela física do jogo.

## 📱 Plataforma

**Android 7.0 ou superior**, em modo paisagem, com 1 GB de RAM ou mais. Build desktop disponível para desenvolvimento e testes.

## 🔨 Build

Pré-requisitos: Godot 4.5 com templates de exportação, JDK 17 e Android SDK.

```bash
godot --headless --path . --export-debug "Android" build/FisicSoccer.apk
godot --headless --path . --export-release "Android" build/FisicSoccer-release.apk
godot --headless --path . --export-release "Windows Desktop" build/FisicSoccer.exe
```

## 🎯 Objetivo

Construir uma experiência de futebol independente, com personalidade própria, física diferenciada e foco na diversão.

## 📝 Créditos

- Estádio: “Football Stadium” por vinish.dev, licença CC BY 4.0.
- Bola: modelo Adidas Cafusa fornecido pelo responsável do projeto.
- Céu e atmosfera: addon Sky3D por Cory Petkovsek, J. Cuéllar e contribuidores, licença MIT.

---

**Fisic Soccer** — Um novo jeito de jogar futebol.
