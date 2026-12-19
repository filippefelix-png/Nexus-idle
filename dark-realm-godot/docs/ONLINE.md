# Online — o que falta (sem fingir)

Implementado: save local JSON (`user://dark_realm_save.json`) + offline.
NAO implementado: autenticacao, save em nuvem, mercado global compartilhado.
Isso exige backend real (servidor + banco + validacao anti-duplicacao de itens);
nenhuma integracao falsa foi embutida.

Arquitetura preparada:
- Estado serializavel num unico dicionario (`game.gd: save_now/_load`) — o mesmo
  payload pode ir para uma API REST quando existir servidor
- Itens com `id` unico, raridade/afixos/poder calculados em `items.gd` (logica pura,
  reutilizavel no servidor para validar drops/mercado)
- Progressao individual; unico recurso compartilhado futuro = mercado de itens

Proximos passos sugeridos: backend (ex.: Godot + servidor HTTP/WebSocket proprio),
contas, sincronizacao de save, mercado com escrow e logs anti-duplicacao.
