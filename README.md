# Canhão Físico – Jogo de Lançamento Balístico (Godot 4)

Objetivo: acertar a cesta de basquete com a bola. Visual inspirado nos arcades dos anos 90: resolução baixa (384x216) ampliada 3x,
fonte de bits, botões chanfrados, scanlines de CRT e sons 8-bit gerados por código.

## Como abrir
1. Abra o Godot 4.2 ou superior (testado com a interface do 4.7).
2. Importe o arquivo `project.godot` desta pasta.
3. Pressione F5. A cena principal é `scenes/menu.tscn`.

## Controles
Mouse nos botões e sliders. Enter/Espaço: JOGAR (menu) e DISPARAR (jogo).

## Novo jogo / Jogo salvo
Ao clicar em JOGAR aparecem **NOVO JOGO** (tutorial, escolha do planeta e fase 1) e **JOGO SALVO** (continua de onde parou).
O progresso (planeta, fase, tentativas restantes, pontos e os últimos valores dos reguladores) é gravado automaticamente
a cada disparo e a cada início de fase em `user://canhao_fisico_jogo.cfg`. Ao acabar as tentativas ou zerar o jogo o save é encerrado.
Começar um novo jogo substitui o save anterior assim que a fase 1 abre.

## Fases
São 6 fases. A partir da fase 3 o jogador precisa **calcular e digitar** valores nas fórmulas
(clique no campo, digite com 1 casa decimal; Enter/Tab vai ao campo seguinte; Enter no último campo dispara).
Resposta errada não dispara e não gasta tentativa.

| Fase | Reguladores | O que calcular | Fórmula |
|------|-------------|----------------|---------|
| 1, 2 | livres | nada | – |
| 3 | livres | **Vx e Vy** (resultado) | VX = V·cos(A) · VY = V·sen(A) |
| 4 | **travados** | o **ângulo A** (dados V e Vx) | VX = V·cos(A) |
| 5 | **travados** | a **velocidade V** (dados A e Vy) | VY = V·sen(A) |
| 6 | **travados** | **V e A** (dados Vx e Vy) | V = √(VX²+VY²) · A = arctan(VY/VX) |

Nas fases travadas a incógnita aparece como "?" no painel; ao acertar a fórmula, o canhão é regulado
automaticamente (a solução de cada fase/planeta fica em `LEVELS[...]["sol"]` no `global.gd`) e o disparo sai.
Fases 4 e 6 têm mais obstáculos (4 e 5).

## Sons (scripts/sfx.gd, gerados por código)
coin (JOGAR), start (INICIAR JOGO e JOGAR DE NOVO), shot (disparo), swish (cesta), rim (aro/tabela),
miss (erro), win / over (resultado), blip (botões).

## Estrutura
- `scripts/global.gd` – estado, fases (`LEVELS`, com `mode` e `sol`) e recorde salvo em disco.
- `scripts/sfx.gd` – sintetizador de sons. `scripts/crt.gd` – scanlines.
- `scripts/pixel_font.gd` – fonte 5x7. `scripts/arcade_*.gd` – botão, slider, janela e campo de texto numérico (`arcade_input.gd`).
- `scripts/ui.gd` – cenário, canhão, alvo e planetas.
- `scripts/game.gd` – simulação física, colisões, HUD e controles.

## Física
x(t) = x0 + v0·cos(θ)·t · y(t) = y0 + v0·sen(θ)·t − g·t²/2
Alcance = v0²·sen(2θ)/g · Altura máx. = (v0·senθ)²/(2g) · Tempo de voo = 2·v0·senθ/g
