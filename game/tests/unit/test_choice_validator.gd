extends GutTest
## Módulo 5a: ChoiceValidator (multiple_choice / predict_output) e os vetores de
## paridade cliente/servidor (tests/vectors/answers.json, TESTING §2).

const VECTORS := "res://tests/vectors/answers.json"


func test_vetores_de_paridade() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(VECTORS))
	assert_gt(data["vectors"].size(), 10)
	for v: Dictionary in data["vectors"]:
		var c := ContentDB.get_challenge(v["challenge"])
		assert_false(c.is_empty(), "desafio do vetor existe: " + v["challenge"])
		assert_eq(ChoiceValidator.is_correct(c, v["answer"]), v["expected"], "%s ← %s" % [v["challenge"], v["answer"]])


func test_cada_opcao_errada_de_todo_desafio_de_escolha() -> void:
	var n := 0
	for region in ["tutorial"]:
		for id in ContentDB.challenges_in_region(region):
			var c := ContentDB.get_challenge(id)
			if not c["type"] in ["multiple_choice", "predict_output"]:
				continue
			for option_id in ChoiceValidator.option_ids(c):
				var right: bool = option_id == c["answer"]["option"]
				assert_eq(ChoiceValidator.is_correct(c, {"option": option_id}), right, "%s %s" % [id, option_id])
				n += 1
	assert_gt(n, 4)


func test_desafio_malformado_nao_quebra() -> void:
	var answer := {"option": "a"}
	for c in [{}, {"answer": null}, {"answer": {"option": 1}}, {"answer": {"option": "a"}},
			{"answer": {"option": "a"}, "options": "a"}, {"answer": {"option": "a"}, "options": [null, {"id": 3}]}]:
		assert_false(ChoiceValidator.is_correct(c, answer), str(c))
	assert_true(ChoiceValidator.is_correct({"answer": {"option": "a"}, "options": [{"id": "a"}]}, answer))
