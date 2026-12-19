# Arte - pixel art 2D original

- Sprites/props/icones/chao gerados por `tools/gen_pixel_art.py`
  (deterministico, reproduzivel) em `assets/pixel/*.png`.
- Personagens 40x48 (lobo 48x32, Guardiao 64x72), 4 frames:
  idle/walk1/walk2/attack, contorno escuro, paleta sombria.
- Chao do mundo inteiro pre-pintado (2304x4928): praca, estrada de pedra,
  floresta, ruinas, pocas e manchas.
- Filtro nearest + snap de pixel no project.godot; luz moderna por cima
  (CanvasModulate + PointLight2D + particulas), como nos ARPG pixel atuais.
- Nenhum asset copiado de Hero Siege/Diablo/PoE; apenas direcao de genero.
- Proximo salto opcional: sprites desenhados a mao/importados substituindo
  os PNGs de assets/pixel/ mantendo os mesmos tamanhos de frame.
