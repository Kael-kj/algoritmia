extends GutTest
## Módulo 4: ContentDB carrega o manifesto e as regiões e indexa só o que é válido.

const ContentDBScript := preload("res://scripts/autoload/content_db.gd")
const FIXTURE_ROOT := "res://tests/fixtures/content/db/"


func test_conteudo_real_carregado_pelo_autoload() -> void:
	# Total = desafios das regiões do manifesto (o conteúdo real passa no linter).
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/pt_BR/manifest.json"))
	var total := 0
	for name in manifest["regions"]:
		var region: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/pt_BR/regions/%s.json" % [name]))
		total += region["challenges"].size()
	assert_gt(total, 0)
	assert_eq(ContentDB.count(), total)
	assert_eq(ContentDB.content_version, int(manifest["content_version"]))
	assert_true(ContentDB.has_challenge("py.tutorial.print.001"))
	assert_gt(ContentDB.challenges_in_region("tutorial").size(), 0)
	assert_eq(ContentDB.challenges_in_region("tutorial")[0], "lg.tutorial.sequencia.001", "ordem do arquivo")


func test_get_challenge_devolve_copia() -> void:
	var c := ContentDB.get_challenge("py.tutorial.print.001")
	assert_eq(c["type"], "predict_output")
	c["options"].clear()
	assert_eq(ContentDB.get_challenge("py.tutorial.print.001")["options"].size(), 4)
	assert_eq(ContentDB.get_challenge("py.tutorial.nada.001"), {})
	assert_false(ContentDB.has_challenge("py.tutorial.nada.001"))
	assert_eq(ContentDB.challenges_in_region("nada"), [])


func test_desafio_invalido_fica_de_fora() -> void:
	var db: Node = autofree(ContentDBScript.new())
	# boa: 2 válidos; mista: 1 válido + 1 com resposta inexistente;
	# sumida: no manifesto sem arquivo; ../fora: nome que tentaria sair da pasta.
	assert_eq(db.load_from(FIXTURE_ROOT), 3)
	assert_push_error("[bad_answer]")
	assert_push_error("regions/sumida.json ausente")
	assert_push_error("nome de região inválido")
	assert_push_error("nome de região inválido")  # [] no manifesto (M4-R2)
	assert_eq(db.content_version, 7)
	assert_true(db.has_challenge("py.mista.print.001"))
	assert_false(db.has_challenge("py.mista.print.002"))
	assert_eq(db.challenges_in_region("boa").size(), 2)


func test_manifesto_ausente() -> void:
	var db: Node = autofree(ContentDBScript.new())
	assert_eq(db.load_from("res://tests/fixtures/content/nao_existe/"), 0)
	assert_push_error("manifesto ausente")
	assert_eq(db.count(), 0)


func test_content_version_invalida() -> void:
	var db: Node = autofree(ContentDBScript.new())
	assert_eq(db.load_from("res://tests/fixtures/content/db_versao/"), 0)
	assert_push_error("'content_version' inválido")
	assert_eq(db.content_version, 0)
