class_name AnswerValidator
extends RefCounted
## Escolhe o validador pelo tipo do desafio. O servidor (Módulo 8b) tem a mesma
## tabela; os vetores de tests/vectors/answers.json garantem que concordam.


static func is_correct(challenge: Dictionary, answer: Variant) -> bool:
	match challenge.get("type", ""):
		"multiple_choice", "predict_output":
			return ChoiceValidator.is_correct(challenge, answer)
		"fill_blanks":
			return FillBlanksValidator.is_correct(challenge, answer)
		"order_lines":
			return OrderLinesValidator.is_correct(challenge, answer)
		"find_bug":
			return FindBugValidator.is_correct(challenge, answer)
		"build_program":
			return ProgramValidator.is_correct(challenge, answer)
	return false
