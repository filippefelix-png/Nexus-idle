# Relatorio de conversao — Dark Realm web -> Godot 4.8

## Convertido / reconstruido
- Projeto Godot nativo: `project.godot` Forward+, cena 3D, GDScript modular
- Mundo 3D: acampamento com fortaleza/torres/palicada/fogueira/tendas, estrada com
  lajes, floresta viva e morta, ruinas com pilares e portal, nevoa, glow, sombras,
  particulas (brasas, portal, vagalumes), luzes pontuais de tocha/fogueira/portal
- Kael procedural detalhado (armadura em placas, ombreiras, elmo c/ viseira e pluma,
  capa que ondula e muda de cor pela melhor raridade equipada, espada com runa, escudo)
- Inimigos com silhueta propria: esqueleto, lobo, cultista, arqueiro, xama,
  brutamontes, Guardiao de Pedra (3 fases: invoca esqueletos a 66%, enfurece a 33%)
- Piloto 100% idle: trajeto ida/volta, alvo prioritario (xama > elite > proximo),
  habilidades automaticas com custo/recarga, pocao automatica, coleta de loot,
  descanso na fogueira sem pocao, morte -> acampamento
- Inventario/equipamentos, raridades/afixos/poder, taxas de drop do web
- Progressao XP/atributos, HUD com orbes, save local + offline
- Testes automatizados de logica em `tests/test_runner.gd`

## Melhorado vs web
- Iluminacao/sombras reais do Forward+, camera isometrica suave com zoom
- Modelos 3D com animacao procedural de andar/atacar (bracos/pernas/capa)

## Pendente / limites (honesto)
- **Arte**: modelos e materiais sao procedurais por codigo. NAO sao arte de producao
  final nem equivalem ao print de referencia. Proximo passo: importar glTF de
  Tripo/Meshy/Rodin/artista para `assets/models/` e texturas PBR para
  `assets/textures/`, trocando `actor_factory.gd`/`world_builder.gd` por cenas.
  Ver `docs/ARTE.md`.
- **Online**: login, save em nuvem e mercado global NAO estao implementados (exigem
  servidor real). Arquitetura preparada e documentada em `docs/ONLINE.md`.
- **Nao executado aqui**: este ambiente nao tem binario Godot, entao o projeto nao
  foi aberto/rodado nem os testes executados nesta conversao. Codigo escrito nas
  APIs estaveis do Godot 4; rode F5 e o comando de testes e reporte qualquer erro
  de parse/runtime para correcao imediata.
- Arvore de passivas/runas/crafting/conjuntos do web: nao portados nesta etapa
  (inventario/atributos/estrategia vieram primeiro). Classes jogaveis e nova regiao
  tambem ficam para etapas seguintes.
- Audio: sem trilha/efeitos nesta etapa.

## Original preservado
O jogo web original nao foi alterado: `your_files/dark-realm/dark-realm.html`
e o link publico seguem como referencia oficial.

## Etapa grafico (19/12/2026) — direcao PoE/Diablo, arte propria
- Iluminacao/ambiente: ceu noturno procedural (ProceduralSky), ambient/reflexo do ceu,
  tonemap ACES + ajuste de cor (contraste/saturacao), glow HDR, fog de altura,
  volumetric fog, SSAO e SSIL (Forward+), lua com sombras PSSM suaves + luz de
  preenchimento quente oposta (rim), luz quente acompanhando o Kael
- Texturas procedurais geradas em runtime (`scripts/proc_textures.gd`): chao
  musgo/terra, estrada de terra com pedrinhas, pedra em blocos com musgo,
  madeira com veio, tecido com trama, detalhe fino + normal maps em todos os
  materiais (acabou o visual "plastico liso")
- Cenario: grama em tufos e arbustos instanciados (MultiMesh, ~1100+130),
  pedras de borda da estrada, pocas refletivas, braseiros com chama em camadas,
  estandartes com emblema, barris/caixas, cogumelos brilhantes, tumulos, ossos,
  arcos de pedra quebrados sobre a estrada, portal em 3 aneis giratorios com
  veu de energia, nevoa baixa em camadas, luzes de fogo tremulando
- Personagens: detalhes extras (joelheiras/espinhos/faixa no Kael, juba/presas
  no lobo, rachaduras emissivas/coroa no Guardiao, amuleto no cultista/xama,
  ombreiras enferrujadas/espada/carcaj nos esqueletos), anel de leitura no chao
  (dourado Kael, laranja elite, vermelho chefe)
- VFX: aneis de habilidade deitados no chao com disco de energia + flash de luz,
  feixes verticais (Laminas do Ceu/level up), arco de corte (Corte de Brasas),
  particulas com fade, rastro em projeteis, loot com faiscas subindo e luz na
  cor da raridade (raro+), tremor de camera em critico/Pulso
- Testado antes de entregar: testes 14/14, jogo rodando headless sem SCRIPT
  ERROR e captura de tela real conferida (`docs/print-etapa-grafico.png`,
  renderizador Compatibility/OpenGL neste ambiente — no PC do Filipe o
  Forward+ adiciona volumetric fog/SSAO/SSIL por cima)
- Limite honesto: continua arte procedural por codigo, nao modelos de producao.
  Proximo salto: glTF de Tripo/Meshy/Rodin/artista (ver docs/ARTE.md)

## Etapa pixel art 2D top-down (19/12/2026)
- Conversao completa: nada 3D. Cena Node2D, Camera2D com zoom no scroll,
  Y-sort, CanvasModulate + PointLight2D, GPUParticles2D, AnimatedSprite2D.
- Arte pixel original (tools/gen_pixel_art.py): Kael, 7 inimigos com
  idle/walk/attack, 20 props, icones de item, chao do mundo pre-pintado.
- Preservados: idle/piloto/trajeto, 4 habilidades, temperamentos,
  inventario/equipamentos/afixos, atributos, HUD/orbes/minimapa,
  formulas, taxas de drop, save compativel (mesmo formato) e offline.
- Backup da versao 3D: ~/workspace/dark-realm-godot-full-backup-3d-pre-pixel/
- Testes: 14/14 automatizados; jogo headless 1800 frames, 0 SCRIPT ERROR;
  print real (Xvfb) em docs/print-pixel.png, conferido e corrigido
  (zoom, anel do heroi, estrada, pocas, densidade de props).
- Limite honesto: sprites procedurais por codigo, nao pixel art desenhada
  a mao de producao; caminho de substituicao em docs/ARTE.md.
  Testado no Godot 4.3 headless deste ambiente; projeto alvo 4.8 do Filipe.

## Etapa FX dinamico + movimento natural (19/12/2026)
- Skills bem dinamicas, sem 3D pesado (tudo Node2D/GPUParticles2D/PointLight2D):
  novo `scripts/fx.gd` com anel runico girando, nova com spokes, cone mirado,
  arco de corte direcional com afterimages, feixe com telegrafo (aviso que
  encolhe -> impacto), estilhacos de gelo brotando do chao, onda viajante,
  carga convergente (antecipacao) e streaks de impacto. Blend aditivo.
- Direcionamento: Corte de Brasas solta cone + onda viajante + brasas na
  direcao do alvo e so acerta quem esta no cone; ataque basico mira no alvo;
  knockback, shake de camera e particulas seguem a direcao do golpe;
  Laminas do Ceu escalonadas com telegrafo; Veu de Gelo com estilhacos;
  Pulso do Abismo com nova + knockback real + hitstop curto.
- Movimento natural, nada robotico: heroi e monstros com aceleracao/freio
  (easing exponencial), virada gradual, desaceleracao ao chegar, bob e lean
  ao andar, squash & stretch com mola (antecipacao comprime, golpe estica),
  lunge com rastro fantasma, camera com lookahead e shake direcional,
  monstros com balanco lateral, separacao entre si, windup telegrafado
  (tiro/melee/investida do Brutamontes), projeteis que aceleram e balancam
  com rastro, numeros de dano com pop (ease-out-back) e deriva variada.
  Variacao por seed em todos os efeitos: nenhum cast sai igual ao outro.
- Backup pre-etapa: ~/workspace/dark-realm-godot-full-backup-pre-fx-dinamico/
- Testado antes de entregar (Godot 4.3 headless deste ambiente; alvo 4.8):
  testes automatizados 14/14; jogo headless 1800 e 5400 frames, 0 SCRIPT
  ERROR; print real (Xvfb) capturado no instante do cast em
  docs/print-pixel.png, conferido visualmente.
- Limite honesto: efeitos desenhados por codigo (vetor + particulas), nao
  sprites de VFX desenhados a mao; sensacao final (peso/ritmo) e o Filipe
  quem valida jogando no 4.8.

## Arte pixel gerada por IA (19/12/2026, noite)
- 4 folhas geradas por geracao de imagem (assets/ia_raw/*.webp), direcao do print alvo ARPG dark fantasy: personagens 3x3 (Kael capa carmesim, esqueleto, arqueiro, cultista, xama, brutamontes, lobo, Guardiao de Pedra, NPC mercador), props 4x4 (pinheiro, arvore morta, rocha, tocha, fogueira, tenda, barril, caixa, tumulo, estandarte, portal, muralha, torre, bau, cogumelo, cerca), icones 4x4 (10 slots + pocoes/gema/ouro/pergaminho/chave), chao 2x2 (grama, estrada, praca, floresta morta).
- Recorte reproduzivel: tools/cut_ia_art.py (chroma-key magenta, despill, trim, frames idle/walk/attack derivados com inclinacao/squash, icones por raridade do comum fosco ao lendario dourado com halo, chao do mundo remontado com blend por regiao + estrada central).
- Integracao: frames 128px, filtro linear+mipmaps, snap de pixel desligado, tamanhos normalizados por prop (PROP_H), icone de loot/inventario por slot+raridade.
- Skills dinamicas direcionadas e movimento natural ja presentes (fx.gd: cone/slash/wave mirados, easing, antecipacao, squash spring, bob, camera lookahead) conferidos no print.
- Testes: 14/14 automatizados, jogo headless 1800 frames 0 SCRIPT ERROR, print real Xvfb conferido (corrigido frame padrao 40x48 que cortava o sprite novo).
- Limite honesto: animacao derivada de sprite unico (inclinacao/squash/bob), nao frames desenhados quadro a quadro; testado Godot 4.3 headless, alvo 4.8 do Filipe.
