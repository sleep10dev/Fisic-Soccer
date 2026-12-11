# Fisic Soccer — variações de personagem (Rizz Wizards Mannequin)

Pacote com **8 personagens** derivados do mesmo modelo original, com tons de pele, camisas, padrões e meias diferentes. A geometria, o esqueleto (24 ossos), os nomes dos ossos, os pesos de skinning, as matrizes de bind e as 10 animações são **idênticos ao original** — mudam apenas materiais e a atribuição de material por triângulo.

## Estrutura

- `original/mannequin.glb` — arquivo original intacto (referência).
- `variants/<id>/character.glb` — personagem pronto para uso.
- `variants/<id>/palette.json` — cores e contagem de triângulos por material.
- `previews/` — contact sheet e retratos.
- `validation.json` — hashes e checagens de integridade do rig/geometria.
- `tools/make_variants.py` — pipeline reprodutível (só materiais, nunca geometria).
- `CREDITS.txt` — licença original (Rizz Wizards Studios).

## Personagens

| # | Nome | Pele | Camisa | Padrão | Manga | Calção | Meias |
|---|---|---|---|---|---|---|---|
| 01 | Esmeralda | `#E7B48B` | `#10C08A` | stripes | curta | `#0B2B2E` | `#10C08A` |
| 02 | Coral | `#C98A5E` | `#E1482E` | solid | longa | `#F5F2EA` | `#E1482E` |
| 03 | Azul | `#8C5A3C` | `#2760DB` | stripes | curta | `#122B5C` | `#F2F6FF` |
| 04 | Areia | `#6B4229` | `#F2C94C` | solid | longa | `#1B1F24` | `#F2C94C` |
| 05 | Violeta | `#3E2418` | `#7B3FE4` | halves | curta | `#16101F` | `#7B3FE4` |
| 06 | Serra | `#F1C7A5` | `#F7F7F2` | halves | longa | `#F7F7F2` | `#1E7A46` |
| 07 | Laranja | `#A66A42` | `#FF7A1A` | solid | curta | `#16202B` | `#FF7A1A` |
| 08 | Neon | `#5A3524` | `#101418` | stripes | longa | `#101418` | `#19E0C0` |

## Como as roupas foram feitas

O mannequin original tem dois materiais (corpo e juntas). O pipeline classifica cada triângulo pela **ossatura dominante** dos seus vértices (head/chest/hips/upper_arm/forearm/thigh/shin/foot) e reatribui o material correspondente a pele, camisa, calção, meia ou chuteira. Mangas curtas/longas e listras/faixas são variações dessa atribuição. Nenhum vértice, triângulo, osso ou peso é criado, removido ou movido.

## Compatibilidade com ragdoll

- Skeleton idêntico: 24 juntas, mesmos nomes e hierarquia.
- `INVERSE_BIND_MATRICES` e `JOINTS_0/WEIGHTS_0` copiados byte a byte.
- 10 animações preservadas (`idle`, `walk`, `run`, `sneak`, `turn_left`, `turn_right`, `jump`, `sit_down`, `sit`, `stand_up`).
- O conjunto de 11.032 triângulos é idêntico ao original (hash do conjunto ordenado).
- Teste de importação no Godot 4.5: 8/8 com 24 ossos e 10 animações.

## Uso

Godot 4: arraste o `character.glb` para o projeto. O importador cria `Skeleton3D` + `AnimationPlayer`; o corpo é um `MeshInstance3D` skinned. Configure o ragdoll/física por osso normalmente, pois o rig é o original.

Unity/Unreal: importe o FBX original equivalente ou o GLB; o esqueleto e os nomes são os mesmos do pacote original.

## Verificação

- Geometria (hash dos accessors POSITION/NORMAL/JOINTS/WEIGHTS): `cdf654d87be2eec5…` igual em todas as variantes.
- Triângulos: `11032` e hash `0b1c06aca35250ed…` igual em todas.
- Ossos: 24.
- Animações: 10.
- Cada GLB tem ~628 KB.

## Licença

Modelo base: Free Rizz Wizards Mannequin — (c) 2026 Rizz Wizards Studios. Uso permitido em jogos/projetos, inclusive comerciais; **não redistribuir o modelo como asset**. Veja `CREDITS.txt`.
