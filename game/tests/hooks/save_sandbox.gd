class_name SaveSandbox
## Pasta de save só dos testes (Módulo 7, M7-05). Todo teste que abre o mundo (que
## salva sozinho) ou mexe no save chama [method enter] no before_all, para nunca
## tocar o save de verdade, mesmo rodando pelo painel do GUT no editor, sem o
## pre_run do .gutconfig.json.

const DIR := "user://gut_saves/"


static func enter() -> void:
	SaveManager.dir = DIR
	SaveManager.read_only = false
	DirAccess.make_dir_recursive_absolute(DIR)
