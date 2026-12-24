# Licenças dos assets e dependências

Todo arquivo de terceiros incluído no jogo precisa estar listado aqui (ROADMAP, Módulo 12, critério 4).

| Arquivo(s) no projeto | Origem | Autor | Licença | Versão / data | SHA-256 do zip baixado |
|---|---|---|---|---|---|
| `assets/art/kenney_tiny_town/tilemap_packed.png` | https://kenney.nl/assets/tiny-town | Kenney | CC0 1.0 | 1.1 (2025-01-01), baixado em 2026-12-22 | `9768692DCCFF1D706408A5AEDD6CA4F6CD1409506CBC84CB2F862919764BE977` |
| `assets/art/kenney_tiny_dungeon/tilemap_packed.png` | https://kenney.nl/assets/tiny-dungeon | Kenney | CC0 1.0 | baixado em 2026-12-22 | `C109438AB06F65FD80F9B2686A4CF9C7C11DC64444B47333EC71D602F8BB5FC7` |
| `assets/audio/kenney_interface_sounds/confirmation_001.ogg` | https://kenney.nl/assets/interface-sounds | Kenney | CC0 1.0 | baixado em 2026-12-22 | `F2193D072726D6758A5F7871B2DCC54DCCE0D5C35C6F0A62F92549B327C81232` |
| `assets/fonts/jetbrains_mono/JetBrainsMono-Regular.ttf` (código nos desafios) | https://github.com/JetBrains/JetBrainsMono, tag `v2.304`, arquivo `fonts/ttf/JetBrainsMono-Regular.ttf` | The JetBrains Mono Project Authors | SIL OFL 1.1 (`assets/fonts/jetbrains_mono/OFL.txt`) | 2.304, baixado em 2026-12-22 | SHA-256 do `.ttf`: `A0BF60EF0F83C5ED4D7A75D45838548B1F6873372DFAC88F71804491898D138F` |
| `addons/gut/**` (só testes; fora dos exports) | https://github.com/bitwes/Gut, tag `v9.7.1` (commit `aeb5d4f`) | Butch Wesley e colaboradores | MIT (`addons/gut/LICENSE.md`) | 9.7.1 | `14969AA46ADC84AA08CDD21B9F6D1A64ADDD92AE60B36F02D0521ED305AA4086` |
| `icon.svg` | criado para o projeto | Projeto Algoritmia | CC BY 4.0 (`LICENSE-CONTENT.md`) | 2026-12-22 | — |
| `assets/art/characters/hero.png` | gerado por `tools/art/make-character.ps1` | Projeto Algoritmia | CC BY 4.0 (`LICENSE-CONTENT.md`) | 2026-12-22 | SHA-256 `ea78a855…2203306` (reproduzível: `-Preset hero`) |
| `assets/art/ui/check.png`, `assets/art/ui/cross.png` | gerados por `tools/art/make-icons.ps1` | Projeto Algoritmia | CC BY 4.0 (`LICENSE-CONTENT.md`) | 2026-12-22 | `87e95d70…43be6cba` e `53267024…af0edd6` (reproduzíveis) |
| `assets/art/ui/grip.png` (alça de arrastar) | gerado por `tools/art/make-icons.ps1` | Projeto Algoritmia | CC BY 4.0 (`LICENSE-CONTENT.md`) | 2026-12-23 | `a8a77846…26b4a318` (reproduzível) |
| `assets/art/characters/lia.png`, `assets/art/characters/iris.png` (rival Lia e Mestra Íris) | gerados por `tools/art/make-character.ps1` | Projeto Algoritmia | CC BY 4.0 (`LICENSE-CONTENT.md`) | 2026-12-23 | `be084252…01e92bcd` e `88531cd1…4911a1bd4` (reproduzíveis: `-Preset lia`, `-Preset iris`) |
| `assets/art/characters/caio.png` (rival Caio, provisório) | gerado por `tools/art/make-character.ps1` | Projeto Algoritmia | CC BY 4.0 (`LICENSE-CONTENT.md`) | 2026-12-24 | `953940bc…bd7105c27` (reproduzível: `-Preset caio`) |
| `assets/art/characters/mentor.png` (Conselheiro Gabriel) | gerado por `tools/art/make-character.ps1 -Preset mentor`; versão estilizada a partir de descrição (ADR-015), sem fotos | Projeto Algoritmia | **Todos os direitos reservados** (fora da CC BY e da MIT; ver `LICENSE-CONTENT.md`); uso autorizado pela pessoa retratada só no jogo | 2026-12-22 | SHA-256 `473fa2fc…432def06` (reproduzível: `-Preset mentor`) |

O texto de licença original de cada pacote Kenney está ao lado do arquivo (`License.txt`). O CC0 não exige crédito, mas os créditos do jogo vão citar Kenney (www.kenney.nl).
