extends Node
## Captura print real do jogo (QA visual): instancia a cena principal,
## espera o idle soltar uma habilidade e captura o efeito dinamico em acao.
func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.5).timeout
	var prev: Array = [0.0, 0.0, 0.0, 0.0]
	var waited := 0.0
	var cast_seen := false
	while waited < 20.0 and not cast_seen:
		var cds: Array = main.get("skill_cds")
		for i in 4:
			if float(cds[i]) > float(prev[i]) + 1.0:
				cast_seen = true
			prev[i] = float(cds[i])
		if not cast_seen:
			await get_tree().create_timer(0.05).timeout
			waited += 0.05
	# Pico do efeito: apos a antecipacao, cone/onda/nova/feixe no auge.
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://docs/print-pixel.png")
	print("PRINT SALVO ", img.get_size(), " cast=", cast_seen)
	get_tree().quit()
