# Skills aplicadas na conversao pixel art 2D

Direcao visual: ARPG pixel sombrio top-down (Hero Siege como referencia de
genero, sem copiar arte/personagens/interface).

## 20 skills profissionais
- Game Director: identidade 100% idle preservada, nada 3D.
- Senior Game Developer: port da logica 3D->2D sem perder sistemas.
- Game Architect: camadas logica (items/progression/save) x apresentacao
  (pixel_factory/world2d/fx) x HUD; coordenadas logicas preservadas.
- ARPG Systems Designer: loot/raridades/afixos/equipamentos intactos.
- Idle Game Specialist: piloto, trajeto ida/volta, temperamentos, offline.
- Gameplay Programmer: movimento/combate/habilidades automaticas em 2D.
- Combat Designer: 4 habilidades, critico, fases do Guardiao, investida.
- AI & Behavior Designer: alvo prioritario (xama>elite>perto), fuga de
  atiradores, cura do xama, anti-travamento por clamp de mapa.
- Level Designer: Acampamento -> Estrada -> Floresta Morta -> Ruinas/Portal.
- 3D Environment Artist (adaptada): composicao de cenario virou tiles/props
  pixel com Y-sort e luz 2D.
- 3D Character Artist (adaptada): silhuetas de Kael/inimigos viraram sprites.
- 3D Animator (adaptada): idle/walk/attack por frames + flash de dano.
- VFX Artist: aneis, feixes, arco de corte, particulas, floaters, shake.
- Technical Artist: nearest filter, snap de pixel, CanvasModulate +
  PointLight2D, chao unico pre-pintado (1 draw), props instanciados por cena.
- UI/UX Designer: orbes, barra de skills, minimapa, paineis V/C/G/H/Tab,
  icones pixel no inventario.
- Game Economy Designer: taxas de drop e ouro preservados.
- Game Balancing Specialist: formulas intactas (progression.gd sem mudanca).
- QA Automation Engineer: testes headless + 1800 frames + print real.
- Performance Engineer: renderer Compatibility, sem 3D, luzes 2D baratas.
- Security & Backend Engineer: save local compativel; online segue
  documentado sem integracao falsa (docs/ONLINE.md).

## 9 skills 3D (adaptadas para pixel art)
Tripo/Meshy/Rodin/Hunyuan3D/TRELLIS/CSM/Kaedim: referencia de silhueta,
leitura de personagem e pipeline de asset -> viraram sprites originais
gerados por tools/gen_pixel_art.py. Sloyd: props modulares repetiveis.
Higgsfield: enquadramento/camera top-down e zoom cinematografico suave.

## Godot Expert + Studio Visual
Godot 4.8: Node2D/Y-sort/Camera2D/CanvasModulate/PointLight2D/
GPUParticles2D/AnimatedSprite2D, import configurado, testes headless.
Studio Visual: brief de direcao, contact sheet conferida, print real de
gameplay conferido e corrigido antes da entrega.
