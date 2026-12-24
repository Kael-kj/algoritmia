# Plano de Testes

> **Revisão 3 (2026-12-23):** a 1.0 não tem backend, contas nem ranking (ADR-018). As seções sobre Supabase, RLS, RPCs, anti-trapaça, autenticação, apelido, sincronização e LGPD de conta ficam **suspensas**, como referência para o futuro. Na 1.0 nenhum dado sai do aparelho. Partes novas (grade, duelos, eventos de história, Montar o programa) são detalhadas no plano de cada módulo.

> Revisão 2 — 2026-12-21.

## 1. Estratégia

| Nível | Ferramenta | Onde roda |
|---|---|---|
| Unitário (lógica pura) | **GUT** (MIT). Compatibilidade com o Godot 4.8 confirmada no M1; alternativa: gdUnit4 | Editor e CI headless |
| Linter de conteúdo | `content_linter.gd` headless | Local e CI |
| Backend SQL (RLS, grants, RPC) | **pgTAP** via `supabase test db` no **Supabase local (Docker)** | Local. No CI do repositório público é opcional (Docker no runner, sem segredos) |
| Edge Functions | `supabase functions serve` + scripts de teste (Deno test ou `curl`/PowerShell) contra o **local** | Local |
| Integração | Cenas em GUT | Local e CI |
| Manual | Checklists abaixo | Android real, **iPhone do usuário**, desktop |

**Regras para os testes:**
- Os testes **nunca** rodam contra `reinos-prod`.
- As contas de teste A/B são criadas pelo próprio seed local.
- **Cobertura obrigatória:** validadores, simulador, linter, tokenizador, outbox, `save_migrator` e `DialogueRunner`.

## 2. Validadores (unitários)

Para cada tipo de desafio:
- resposta certa;
- cada alternativa errada;
- entrada malformada (nula, tipo errado, ids inexistentes, número errado de lacunas), que retorna `false` sem lançar erro;
- `alternatives` em `order_lines`;
- `find_bug` com e sem `fix`.

**Paridade cliente/servidor:** o arquivo `tests/vectors/answers.json` é usado pelo GUT **e** pelo pgTAP. Criado no Módulo 5a com os vetores de escolha; o 5b acrescentou lacunas, ordenar e achar o bug (51 vetores, lidos por `AnswerValidator` em `test_choice_validator.gd`). Validador local e `submit_answers` precisam concordar em 100% dos vetores.

**`ProgramSim` (Módulos 8a a 8c, `test_program_sim.gd`):**
- cada comando e cada erro (árvore, borda, pegar sem chave);
- programa vazio;
- laço que não acaba (para em 500 passos; 500 exatos ainda valem), inclusive o `enquanto` vazio: cada teste de condição conta passo;
- cada sensor; `se` com e sem `senão`; `enquanto`; variáveis e comparações; `e`, `ou`, `não`; `expect` em vários cenários; aninhamento (`repita` › `enquanto` › `se`);
- a forma das peças novas (condição com no máximo 2 partes, sensor e variável liberados);
- `repita` aninhado; vários cenários; `max_blocks`;
- a lista de passos da animação bate com o estado final.
- 8c: procedimento chamado 0, 1 e várias vezes, vazio, com `repita`/`se`/`enquanto` dentro; o caminho dos passos entrando e saindo da definição; chamada dentro de definição, definição faltando, repetida ou fora do topo; o corpo conta blocos uma vez e níveis a partir de 1; `para_cada` com listas de 1 a 6 itens e com `pedido = 0`; entregas a mais, a menos, fora de ordem e sem ninguém na frente; `pedido` fora do laço; procedimento vazio num `enquanto` encerrado em 500.

Os vetores de `build_program` ficam no mesmo `answers.json` (programas certos e errados, com duas soluções diferentes aceitas em cada desafio).

**Eventos e rotas (Módulo 10a):** `test_event_data.gd` (o caso bom e o conteúdo real; um exemplo inválido por regra; o caminho segue a posição do NPC; diálogo que abre desafio; condições `won`/`not_won`; rodar uma vez e `repeat`; NPC com condição); `test_event_world.gd` (na vila e na Rota 1, com teclas: passagem trancada até a Íris; a cena de entrada roda uma vez, prende os controles até o fim e não deixa salvar nem abrir o menu; ida e volta pelo mesmo ponto; o Gabriel some depois da cena; sem repetir depois de carregar; fechar no meio faz recomeçar; evento de tile; NPC parado pelo herói no caminho; duelo numa cena, com vitória e com derrota; direção ao chegar por porta lateral).

**Currículo (Módulo 11):** `test_curriculum_data.gd` (o currículo real e a ordem de exemplo passam; conceitos tirados dos blocos, aninhados e das condições, e das palavras do código fora de texto; tamanho; um caso inválido por regra: pré-requisito, conceito fora do currículo, duas ideias novas, inclusive escondidas em blocos, tamanho no limite e acima, queda de dificuldade, desafio inexistente, Python e guardião; 14 erros de formato); fixture `invalid/bad_curriculum.json`. 12 mutações pegas.

**Desafios próprios por duelo (Módulo 10c):** `test_duel_rules.gd` (errar repete e acertar passa; errar guarda as dicas; ponto inicial; mínimo de desafios; os duelos reais, em todo ponto inicial e no pior caso de golpe, nunca repetem desafio numa luta); `test_content_linter.gd` (desafio de duelo num terminal, em dois duelos, conjunto pequeno, energia maior pedindo mais, dificuldade maior pedindo menos, Conquistas sem contar os do duelo); `test_duel_screen.gd` (a revanche começa em pontos sorteados); `test_duel_world.gd` (errar no mundo repete o desafio). 10 mutações pegas.

**Menu da jornada (Módulo 10b):**
- `test_journey_data.gd`: o conteúdo real; um exemplo inválido por regra dos três arquivos; o estado vindo das flags; ganhar uma vez; o diário liberado por desafio ou flag.
- `test_content_linter.gd`: o exemplo do diário passa pelas regras de código; o desafio citado existe.
- `test_journey_menu.gd`, em 960×540 com cliques de verdade:
  - os 6 botões à vista e com ≥ 48 pt;
  - Selos, Conquistas e Diário refletem o save, também no pior caso de texto;
  - a conquista e o aviso saem uma vez, sem repetir depois de carregar;
  - o progresso antigo é ganho sem aviso;
  - o aviso espera o menu fechar;
  - a conquista vai no save da hora;
  - o Voltar duplo do Android e o Esc.

**Duelos (Módulo 9):** `test_duel_rules.gd` (regra: vitória, derrota, golpe por dificuldade, dica dá a vez ao rival, fuga proibida contra o guardião, desafios em ordem e em volta; nível e energia; linha de visão nas 4 direções, alcance, bloqueio, de lado e atrás); `test_duel_world.gd` (na vila, com teclas: a Lia vê, anda e desafia; árvore e lado não; vitória com experiência e sem desafiar de novo, nem depois de salvar e carregar; derrota no descanso sem perder nada; erro com explicação, dica com custo; sair do golpe sem responder; fuga e novo desafio só depois de sair da vista; guardiã com Selo e sem fuga; sem save no duelo); `test_duel_screen.gd` (pior caso em 480×270, cliques de verdade, Voltar e tecla repetida); save schema 2 em `test_save_data.gd`; experiência só na primeira vez em `test_challenge_service.gd`; regras de `duels.json` e dos NPCs de duelo em `test_content_linter.gd`.

**Tela do montar o programa (`test_program_widget.gd` no 8a, `test_program_widget_8b.gd` no 8b, `test_program_widget_8c.gd` no 8c):** cliques e toques de verdade (a camada do GUT fica escondida). No 8b: `se`/`senão`/`enquanto`, painel de condição (cada botão, Voltar, Pronto), `←`, sim/não na animação, Mapa, layout em 480×270 (inclusive o pior caso, com todos os blocos), M8A-R1 e M8A-R2.
No 8c: a definição fixa no topo (não sai), montar o procedimento e o programa só com cliques, a animação entrando na definição e voltando, as mensagens novas, `repita pedido vezes` só dentro do `para cada`, a lista e as entregas na tela, o `pedido` no painel só dentro do laço, M8B-04 e o pior caso de layout com a estimativa de largura da paleta conferida contra os botões de verdade.

**Mutações com vigia de memória (desde o 8b):** uma mutação que tira um limite pode fazer o Godot crescer sem parar. Em 2026-12-23, a mutação S9 (o teste de condição deixou de contar passo) encheu a memória e o Windows caiu com tela azul. Desde então, as mutações rodam com um vigia que encerra o Godot aberto pelo script se ele passar de **2 GB** (conta como mutação pega). Nunca rode uma mutação que tira um limite sem o vigia.

## 3. Linter de conteúdo

Casos que o linter deve rejeitar:
- ID duplicado ou fora do padrão;
- tipo de desafio desconhecido;
- `answer` inexistente entre as opções;
- número de lacunas diferente do número de tokens;
- diálogo referenciando desafio inexistente;
- `points` fora da tabela de dificuldade;
- texto vazio;
- `schema_version` ausente.

Além disso:
- **Fixtures de C# e Kotlin** (chaves, `;`, `val`/`var`, indentação) devem passar no linter e no tokenizador.
- Correspondência 1:1 entre o conteúdo e o `seed.sql` gerado. (**Módulo 8b**, quando o seed existir.)
- Implementação (Módulo 4): uma fixture por código de erro em `tests/fixtures/content/invalid/<codigo>.json`, que deve gerar só aquele código; as válidas ficam em `valid/`. Regras e códigos: `docs/CONTENT_GUIDE.md` §7.

## 4. Manuais em dispositivo

### 4.1 Android (PWA no Chrome = canal principal; APK via ADB = desenvolvimento)
- [ ] PWA: abrir a URL, "Instalar app", abrir pelo ícone, jogar offline após o 1º carregamento.
- [ ] APK: `adb install`/one-click deploy abre sem crash; `adb install -r` mantém o progresso.
- [ ] Movimento, colisões, transições; diálogos; todos os tipos de desafio com o dedo.
- [ ] Minimizar e voltar; fechar e reabrir mantém o progresso.
- [ ] Modo avião → jogar → reconectar → sincroniza.
- [ ] FPS ≥ 30; memória anotada. Se o usuário indicar um modelo fraco de referência, testar nele ou em emulador com pouca RAM.

### 4.2 Safari iPhone (aba e "Adicionar à Tela de Início")
- [ ] Carregamento: tempo e tamanho anotados (4G e Wi-Fi); versão do iOS registrada.
- [ ] Renderização correta (sem tela preta); ≥ 30 FPS. Jogar 15 min contínuos sem crash nem **perda de contexto WebGL**.
- [ ] Áudio após o 1º toque, sem estalos graves.
- [ ] Toque e arraste sem zoom ou rolagem acidental; áreas seguras (notch).
- [ ] Teclado virtual no login, ou fallback HTML.
- [ ] Persistência após fechar o Safari. Atenção: o Safari pode apagar dados de sites não visitados por ~7 dias. O jogo deve avisar o convidado de que criar uma conta protege o progresso.
- [ ] PWA instalado: tela cheia e funcionamento offline.
- [ ] **Atualização:** publicar uma versão nova → o PWA instalado mostra "Atualizar" e carrega a nova versão.

### 4.3 Desktop
- [ ] Teclado (WASD/setas, Enter); redimensionar a janela.

## 5. Segurança do backend (Supabase local)

Identidades usadas nos testes:
- **anônimo:** só a `sb_publishable`;
- **A** e **B:** usuários autenticados;
- **B_menor:** faixa etária 13–15.

| # | Caso | Esperado |
|---|---|---|
| S1 | Anônimo acessa qualquer tabela via `/rest/v1/<tabela>` | Negado (sem grant) |
| S2 | A acessa tabelas diretamente (`/rest/v1/completions` etc.) | Negado (sem grant). Dados só via RPC, que filtra por `auth.uid()` |
| S3 | A tenta `insert`/`update` direto em `completions`, `profiles` ou `save_states` | Negado |
| S4 | Qualquer um tenta acessar o schema `private` | Negado / não exposto |
| S5 | `submit_answers` com resposta errada | Sem `completion`; registra `attempt` |
| S6 | Resposta certa enviada 2× (no mesmo lote e em lotes diferentes) | Pontos contados uma vez |
| S7 | `challenge_id` inexistente ou `ranked=false` | Item rejeitado ou 0 pontos; o resto do lote segue |
| S8 | Lote com > 25 itens; > 120 itens/hora; > 6 lotes/min | Erro de taxa claro, com código próprio |
| S9 | Apelido com palavrão (incluindo leetspeak), caracteres inválidos ou duplicado sem diferenciar maiúsculas | Rejeitado |
| S10 | `get_leaderboard` | Só apelido e pontos; sem id e sem e-mail |
| S11 | `delete-account` por A | Dados de A removidos; B intacto; A não consegue mais logar |
| S12 | `upsert_save` > 64 KB | Rejeitado |
| S13 | Funções `SECURITY DEFINER` com `search_path` fixo; `EXECUTE` revogado de `public`/`anon` (exceto `ping`) | Conferido por consulta ao catálogo |
| S14 | Usuário sem opt-in, ou banido, consulta o ranking | Não aparece no ranking |
| S15 | JWT antigo de A após a exclusão chama RPCs | Erro; nada é recriado |
| S16 | Lote de 25 conclusões válidas de uma vez (sync offline) | Aceito, sem `flagged` |
| S17 | `recover-account` com código certo | Senha trocada; sessões antigas revogadas; novo código emitido; o código antigo não funciona mais |
| S18 | `recover-account` com código errado 5× | Bloqueio temporário (`locked_until`); resposta genérica igual para e-mail inexistente |
| S19 | `recover-account` > 10 tentativas/hora do mesmo IP | Erro de taxa |
| S20 | `regenerate_recovery_code` | O código anterior é invalidado |
| S21 | Nenhum código ou hash aparece em resposta de RPC ou em logs | Conferido |
| S22 | `ping` por anônimo | Grava o heartbeat; não expõe dados |
| S23 | Menor sem `guardian_ack` em `create_profile` | Rejeitado |
| S24 | Faixa etária < 13 | Rejeitado |

## 6. Checklist LGPD / ECA Digital (Módulo 9b)
- [ ] Caixas de consentimento desmarcadas; versão e data gravadas.
- [ ] Ranking opt-in desmarcado; é possível desativar depois.
- [ ] Ciência ou consentimento do responsável exigido para 13–17, conforme o mecanismo definido.
- [ ] Política e termos acessíveis a partir do cadastro e das configurações, em linguagem simples.
- [ ] Sem chat, mensagens, texto livre público, anúncios, analytics de terceiros ou loot boxes.
- [ ] Exclusão de conta completa, testada.
- [ ] Contato suportealgoritmia@gmail.com presente na política.

## 7. Operação
- [ ] Keepalive grava o heartbeat (conferir a tabela após uma execução).
- [ ] Procedimento de restauração: dump → `supabase db reset` local → restaurar → contagens conferidas.
- [ ] Checklist "volta às aulas" executado uma vez como simulação.

## 8. Conteúdo (humano)
- Revisão técnica de cada desafio (o código está correto? a saída está exata? as alternativas erradas são plausíveis?).
- Revisão pedagógica e de português pelo usuário.
- Playtest com pelo menos 3 pessoas de fora da equipe.

## 9. "Pronto" por módulo
- CI verde.
- Checklist do módulo preenchido.
- Nenhum segredo no diff.
- Critérios do ROADMAP aprovados pelo Auditor.
