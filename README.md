# ⚽ FISIC SOCCER

<p align="center">
  <strong>O futebol é imprevisível. A física também.</strong>
</p>

<p align="center">
  Um jogo de futebol 3D onde cada contato, dividida e finalização pode mudar o rumo da partida.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/ENGINE-Godot%204.5-478CBF?style=for-the-badge&logo=godot-engine&logoColor=white" />
  <img src="https://img.shields.io/badge/PLATFORM-Android-3DDC84?style=for-the-badge&logo=android&logoColor=white" />
  <img src="https://img.shields.io/badge/MODE-OFFLINE-8A2BE2?style=for-the-badge" />
  <img src="https://img.shields.io/badge/3D-PHYSICS-FF8C00?style=for-the-badge" />
</p>

---

## 🎮 Sobre o projeto

**Fisic Soccer** é um jogo independente de futebol 3D desenvolvido em **Godot 4.5**, com foco em física dinâmica, movimentação natural e partidas rápidas de 5 contra 5.

Aqui, o futebol não segue apenas animações predefinidas: a bola possui física própria, os jogadores podem perder o equilíbrio, os contatos geram reações físicas e cada partida oferece situações diferentes.

Tudo isso acompanhado de uma arbitragem adaptável, que altera as regras de acordo com a dificuldade escolhida.

**100% offline. Sem servidores. Sem dependência de conexão. Apenas futebol e física.**

## ⚡ Principais funcionalidades

| Sistema | Recursos |
|---|---|
| ⚽ Partidas | Futebol 5v5, dois tempos, IA e goleiros |
| 🏐 Bola física | Passe, chute carregado, curva, quique e rolagem |
| 🏃 Movimentação | Aceleração, sprint, energia, carrinho e desequilíbrio |
| 🦴 Ragdoll | Física anatômica com juntas e modelo original dos personagens |
| 👥 Elenco | 8 personagens com atributos individuais |
| 🏆 Clubes | 6 clubes originais |
| 🌦️ Clima | 4 condições climáticas, chuva e iluminação noturna |
| 🎥 Câmera | Enquadra jogador e bola, com abertura dinâmica do campo |
| 📱 Controles | Touch multi-touch ajustável, botões maiores e suporte para canhotos |
| 🧠 IA | Pressão organizada, cobertura e corridas de apoio |
| 🔊 Áudio | Sistema sonoro 100% procedural, sem arquivos externos |

## 🧑‍⚖️ Arbitragem inteligente

No Fisic Soccer, a dificuldade não altera apenas a força dos adversários. Ela também determina como o futebol será apitado.

O sistema de regras é centralizado em `scripts/core/rules.gd`, permitindo ativar ou desativar infrações sem interferir no funcionamento da partida.

### ⚖️ Regras por dificuldade

| Infração | Fácil | Normal | Difícil |
|:---|:---:|:---:|:---:|
| Faltas | ❌ | ✅ | ✅ |
| Escanteios | ❌ | ✅ | ✅ |
| Pênaltis | ❌ | ❌ | ✅ |
| Laterais | ❌ | ❌ | ✅ |

### 🟢 Fácil — Vale tudo

Sem arbitragem e sem interrupções por infrações.

- Carrinhos e empurrões são permitidos.
- Quedas e contatos não interrompem a partida.
- A bola rebate nas linhas laterais e segue em jogo.
- A física continua funcionando normalmente.

**Aqui, quem manda é a bola.**

### 🟡 Normal — Futebol controlado

Uma experiência intermediária, com algumas regras fundamentais.

- Detecção de faltas.
- Cobranças de escanteio.
- Laterais com rebatida da bola.
- Faltas dentro da área convertidas em cobranças na entrada da área.

### 🔴 Difícil — Regras completas

A experiência mais rigorosa de arbitragem.

- Detecção de faltas mais rigorosa.
- Escanteios e laterais.
- Pênaltis.
- Organização dos jogadores para cada cobrança.

### 🎯 Sistema de cobranças

Quando uma infração é detectada, o jogo organiza automaticamente a situação:

- Bola posicionada no local da cobrança.
- Cobrador selecionado e posicionado.
- Barreira de três jogadores quando aplicável.
- Goleiro organizado na linha do gol.
- Demais jogadores reposicionados.
- HUD indicando corretamente qual equipe realizará a cobrança.

Tudo integrado ao fluxo da partida, sem precisar reconstruir o jogo a cada infração.

## 🎨 Gráficos e apresentação

O Fisic Soccer utiliza sistemas procedurais para construir boa parte de sua apresentação visual.

### 🌱 Gramado procedural
- Listras de corte.
- Variação de tonalidade.
- Desgaste visual.
- Marcação do campo com linhas nítidas.

### 🧵 Materiais e iluminação
- Materiais PBR em jogadores, bola, traves e arquibancadas.
- Normal maps para detalhes dos tecidos.
- Rede dos gols construída proceduralmente.
- Sombras dinâmicas do sol com ajustes por qualidade gráfica.
- Refletores para partidas noturnas.

### 🧍 Animações procedurais
Os personagens possuem movimentos de repouso que simulam comportamentos naturais:

- Respiração.
- Movimento dos ombros.
- Inclinação do tronco.
- Movimento da cabeça.
- Transferência de peso.

### ⚙️ Configurações gráficas

Quatro níveis de qualidade permitem adaptar o desempenho ao dispositivo:

| Preset | Objetivo |
|---|---|
| Baixo | Priorizar desempenho |
| Médio | Equilíbrio entre desempenho e qualidade |
| Alto | Maior qualidade visual |
| Ultra | Aproveitar ao máximo os recursos gráficos |

Os presets controlam MSAA, debanding, sombras, partículas de chuva e pós-processamento.

## 📱 Controles

Controles pensados para dispositivos Android, com suporte adicional para teclado no desktop.

| Ação | Android / Touch | Desktop |
|---|---|---|
| Movimentar | Analógico virtual | WASD / Setas |
| Passe | PASSE | J |
| Chute | CHUTE (segurar) | K |
| Correr | CORRIDA | Shift |
| Carrinho | CARRINHO | X |
| Trocar jogador | TROCAR | Tab |
| Pausar | Interface de pausa | Esc |

**Personalização:** layout touch ajustável e opção de configuração para jogadores canhotos.

## 🔊 Sistema de áudio

O áudio é inteiramente procedural.

Isso significa que o jogo não depende de arquivos externos de áudio para produzir seus sons, mantendo o sistema integrado ao próprio projeto.

## 🛠️ Tecnologias

- **Engine:** Godot 4.5
- **Linguagem:** GDScript
- **Renderização:** 3D
- **Física:** Sistemas físicos da Godot e lógica personalizada
- **Plataforma principal:** Android
- **Conectividade:** Totalmente offline

## 🚀 Filosofia do projeto

O objetivo do Fisic Soccer é criar uma experiência de futebol onde as situações não pareçam sempre iguais.

Uma dividida pode desequilibrar um jogador. Um chute pode ganhar uma trajetória inesperada. Uma disputa pela bola pode terminar em uma situação completamente diferente da anterior.

A proposta é simples:

**Menos movimentos engessados. Mais física. Mais imprevisibilidade. Mais futebol.**

---

<p align="center">
  <strong>⚽ FISIC SOCCER</strong>
  <br />
  <sub>O futebol acontece. A física decide.</sub>
</p>
