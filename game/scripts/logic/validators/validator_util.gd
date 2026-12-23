class_name ValidatorUtil
extends RefCounted
## Utilidades comuns dos validadores.


## Ids (texto) de uma lista de itens {"id": ...}; ignora itens malformados.
static func ids(items: Variant) -> Array:
	var out := []
	if not items is Array:
		return out
	for item in items:
		if item is Dictionary and item.get("id") is String:
			out.append(item["id"])
	return out
