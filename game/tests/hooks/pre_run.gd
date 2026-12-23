extends GutHookScript
## Antes de todos os testes (Módulo 7): o save vai para uma pasta só dos testes,
## para os testes que abrem o mundo (e salvam sozinhos) nunca tocarem no save de
## verdade desta máquina.

const TEST_DIR := "user://gut_saves/"


func run() -> void:
	SaveManager.dir = TEST_DIR
	DirAccess.make_dir_recursive_absolute(TEST_DIR)
	for name in [SaveManager.MAIN, SaveManager.BACKUP, SaveManager.TEMP, SaveManager.BAD]:
		if FileAccess.file_exists(TEST_DIR + name):
			DirAccess.remove_absolute(TEST_DIR + name)
