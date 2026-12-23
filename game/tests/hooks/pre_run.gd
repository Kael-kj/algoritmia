extends GutHookScript
## Antes de todos os testes (Módulo 7): o save vai para uma pasta só dos testes,
## que começa vazia. Cada arquivo de teste que toca o save também chama
## SaveSandbox.enter() (M7-05), para valer fora da linha de comando.


func run() -> void:
	SaveSandbox.enter()
	for name in [SaveManager.MAIN, SaveManager.BACKUP, SaveManager.TEMP, SaveManager.BAD]:
		if FileAccess.file_exists(SaveSandbox.DIR + name):
			DirAccess.remove_absolute(SaveSandbox.DIR + name)
