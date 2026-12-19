# DARK REALM - Godot 4.8 (pixel art 2D)

ARPG 100% idle em pixel art top-down: Kael explora, caca, usa habilidades
e coleta loot sozinho; voce comanda estrategia, inventario e build.

## Rodar
1. Abra o Godot 4.8 -> Importar -> selecione esta pasta (project.godot)
2. Aperte F5

## Teclas
V inventario - C atributos - G estrategia - Tab/M mapa - H teclas -
Esc fechar - scroll zoom. Sem combate manual, sem coop/guildas.

## Estrutura
- scenes/main.tscn - cena 2D (Camera2D, CanvasModulate, Y-sort)
- scripts/game.gd - piloto idle/combate/progressao
- scripts/pixel_factory.gd, world2d.gd, fx.gd - apresentacao pixel
- scripts/items.gd, progression.gd, save_system.gd - logica pura
- assets/pixel/ - sprites/props/chao (gerados por tools/gen_pixel_art.py)
- tests/test_runner.gd - testes: godot --headless --path . --script res://tests/test_runner.gd
- docs/ - relatorio, arte, skills aplicadas, online (futuro)

## GitHub
Codigo, docs e prints (prints.html, imagens embutidas) versionados aqui.
Os sprites PNG binarios (assets/pixel/, assets/ia_raw/) nao sobem pelo
conector GitHub (so texto UTF-8); a versao completa e jogavel e o ZIP
dark-realm-godot-full.zip entregue ao Filipe. Testado antes de entregar:
14/14 testes automatizados, 0 SCRIPT ERROR headless, print conferido.
