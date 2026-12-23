# Replanejamento — Revisão 3 (jogo de história)

> Agente 1 (Arquiteto), 2026-12-23. **Aguarda aprovação do usuário.** Depois de aprovado, vira a Revisão 3 do ROADMAP, do REQUIREMENTS e do PROJECT_OVERVIEW, com ADR-017 a ADR-020 no DECISIONS.

## 1. O que o usuário pediu (2026-12-23)

1. **Desafios progressivos:** os de hoje são complexos demais. A progressão precisa levar quem nunca viu lógica até o ponto em que **cria a própria lógica**.
2. **História no estilo de um RPG clássico de Game Boy:** andar só nas 4 direções, sem diagonal, numa sequência de cidades e rotas com história, batalhas e conquistas.
3. **Sem ranking por enquanto:** é um jogo de história.

Decisões do usuário, tomadas nas perguntas:
- **Batalhas:** *duelos de lógica*.
- **Python:** entra *depois da lógica*.
- **Tamanho da 1.0:** *jornada completa*, com 8 Selos e um final.

## 2. Limite de originalidade (vale para todo o projeto)

Seguimos o **gênero e a sensação** dos RPGs de Game Boy:
- andar em grade em 4 direções;
- cidades ligadas por rotas;
- rivais que desafiam quando te veem;
- um guardião por cidade que dá uma insígnia;
- um lugar para recuperar as energias;
- menu de pausa.

**Não copiamos nenhum jogo existente:**
- nada de nomes, criaturas, personagens, mapas, músicas, sons, sprites ou textos da Pokémon nem de outro jogo;
- o mundo, a história, os personagens, a arte (gerada pelo nosso script ou CC0) e a música (CC0) são originais e ficam registrados em `LICENSES.md`.

Isso protege o repositório público e o site.

## 3. Efeito no que já existe

| Parte | Destino |
|---|---|
| Módulos 0–5b (mundo, diálogo, flags, ContentDB, linter, tela e 5 tipos de desafio) | **Mantidos.** Os desafios passam a ser usados dentro dos duelos e da história |
| Movimento livre com joystick (Módulo 2) | **Trocado** por andar em grade (Módulo 6 novo) |
| Os 5 desafios de exemplo | Saem do tutorial. Os de Python ficam guardados para o capítulo de Python; os de lógica são reescritos no nível certo |
| Pontos 10/20/30 (ADR-016) | Viram **experiência**, que sobe o nível do jogador (energia nos duelos) |
| Módulos 8a–11 (backend, contas, ranking, sincronização) | **Saem da 1.0** e vão para "Futuro, sem data". Sem Supabase e sem Docker (o ADR-013 deixa de bloquear) |
| LGPD/ECA de contas (Módulo 9b) | **Simplifica muito:** nenhum dado sai do aparelho. Basta uma política de privacidade curta dizendo isso e os créditos. Sem cadastro, sem e-mail, sem idade |
| Outbox, fila e validação no servidor | Saem; o save é só local |
| C#/Kotlin | Continuam "futuro" |

Custo continua **R$ 0**: GitHub Pages, APK de debug e assets CC0.

## 4. Progressão pedagógica (o coração do pedido)

### 4.1 Princípios
- **Uma ideia nova por desafio.** O verificador confere isso (4.3).
- **Ver → praticar → criar em cada Selo:**
  - **ver:** exemplo comentado pelo Gabriel e múltipla escolha;
  - **praticar:** ordenar, lacunas, achar o bug;
  - **criar:** o jogador **monta o próprio programa** com blocos, e o jogo testa rodando o programa. Qualquer solução que funciona vale.
- **Do concreto ao abstrato:**
  - primeiro setas e ações do dia a dia ("pegar a chave", "abrir a porta");
  - depois blocos com palavras;
  - depois pseudocódigo em português (`repita 3 vezes`, `se ... então`);
  - Python só no capítulo seguinte à 1.0, como tradução do que o jogador já sabe.
- **Errar não pune:** o erro mostra a explicação, e perder um duelo só devolve o jogador ao último ponto de descanso, sem perder nada.
- **Desafios curtos no começo:** 1 a 3 linhas nos primeiros Selos e no máximo 8 nos últimos.

### 4.2 Os 8 Selos (jornada da 1.0)
| # | Cidade (nome provisório) | Selo / conceito | "Criar" no fim do Selo |
|---|---|---|---|
| 0 | Vila inicial (tutorial com o Gabriel) | Instrução: o computador faz exatamente o que você manda | Levar o herói até a porta com 3 comandos |
| 1 | Cidade 1 | **Sequência:** a ordem importa | Programa de 4 a 6 passos para atravessar a praça |
| 2 | Cidade 2 | **Repetição:** repetir N vezes | Trocar 8 passos iguais por um `repita` |
| 3 | Cidade 3 | **Condição:** se / senão | Desviar de obstáculos que mudam a cada tentativa |
| 4 | Cidade 4 | **Variáveis:** guardar e mudar valores | Contar moedas no caminho |
| 5 | Cidade 5 | **Repetir enquanto:** laço com condição | Andar até a parede sem saber a distância |
| 6 | Cidade 6 | **Lógica combinada:** e / ou / não e comparações | Abrir portas com duas condições |
| 7 | Cidade 7 | **Procedimentos:** dar nome a um bloco e reusar | Criar o próprio comando `contornar` |
| 8 | Cidade 8 | **Listas:** percorrer uma coleção | Entregar itens a uma fila de NPCs |
| ★ | Torre final | Tudo junto | 5 desafios "crie você mesmo" com várias soluções → final da história |

Cada Selo tem cerca de 8 a 12 desafios, entre a rota, a cidade, os rivais e o guardião. A 1.0 fica com **~90 desafios**. A quantidade fecha na escrita de cada capítulo.

### 4.3 Garantias no verificador de conteúdo
- **Pré-requisitos:** cada desafio declara `concepts`. O verificador reprova um desafio que use um conceito ainda não apresentado na ordem da jornada.
- **Uma ideia nova:** o verificador reprova um desafio que apresente mais de um conceito novo.
- **Tamanho por Selo:** limite de linhas de código que cresce com o Selo.
- **Dificuldade:** a dificuldade não cai mais de 1 nível entre desafios seguidos da mesma rota.

## 5. Desenho do jogo

### 5.1 Movimento (estilo Game Boy)
- Grade de 16 px; 4 direções; um passo por tile, com animação.
- Toque rápido: o herói vira sem andar. Segurar: ele anda continuamente.
- Na troca de direção, vale a última tecla pressionada. Nunca anda na diagonal.
- **D-pad virtual** de 4 botões no lugar do joystick, com botões **A** (interagir) e **B** (correr segurando). Teclado: setas/WASD, Z/Enter e X/Backspace; Esc e o Voltar do Android fecham diálogos e desafios (ajustado no Módulo 6, M6-07).
- Colisão por tile; NPCs também ocupam tiles.

### 5.2 Duelos de lógica
- Batalha por turnos com retratos e duas barras de **energia**: a do jogador e a do rival.
- **Turno:** o jogador escolhe **Programar**, **Dica** ou **Fugir** (fugir só contra rivais opcionais).
  - **Programar** abre um mini-desafio do conceito do rival. Se acertar, o golpe do jogador acerta, com dano pela dificuldade. Se errar, o rival acerta o golpe dele e a explicação aparece.
  - **Dica:** o Gabriel ajuda, mas o rival ganha a vez.
- **Rivais nas rotas:** quando o herói passa na linha de visão, o rival se aproxima e desafia.
  - São 2 a 4 desafios por duelo.
  - Vencer dá experiência.
  - Cada rival só desafia uma vez.
- **Guardião da cidade:** duelo de 4 a 6 desafios, sempre terminando num "criar". Vencer dá o **Selo** e libera a próxima rota.
- **Derrota:** volta ao **ponto de descanso** da cidade (uma biblioteca) com a energia cheia, sem perder nada.
- **Nível do jogador:** a experiência sobe o nível, e o nível aumenta a energia máxima. Não existe "farmar": o rival vencido não luta de novo, mas há um **campo de treino** em cada cidade com desafios de revisão.

### 5.3 História, mapas e conquistas
- Cidades e rotas como mapas separados, ligados por transições. Cada rota tem entre 1 e 3 telas.
- **Eventos de história em JSON**, sem texto no código: mover um NPC, falar, dar uma flag, iniciar um duelo, esperar, virar.
- **Menu de pausa:** Selos, Conquistas, Diário (os conceitos aprendidos, com um exemplo de cada; é o "Códex" do plano antigo), Salvar e Opções.
- **Conquistas locais:** por exemplo, "venceu um guardião sem usar dica" ou "criou um programa com o menor número de blocos". Não há ranking.
- **Enredo provisório**, a escrever no Módulo 12 e aprovar com o usuário: o Conselheiro Gabriel guia um aprendiz pelas 8 cidades do reino, onde os guardiões ensinam e testam um conceito cada. O rival recorrente é outro aprendiz, e o final fica na Torre.

### 5.4 Novo tipo de desafio: "Montar o programa"
É o Módulo 6 antigo (simulador em grade), ampliado:
- **Peças e regras:**
  - blocos arrastáveis ou com toque → toque, liberados por Selo: `andar`, `virar`, `pegar`, `repita N`, `se/senão`, `enquanto`, variável, comparação, procedimento;
  - o programa roda numa grade pequena, com animação passo a passo;
  - limite de passos para laços infinitos.
- **Avaliação:** a resposta é aceita se o **objetivo** for cumprido (chegar, coletar, abrir), em vez de bater com uma resposta fixa. O desafio pode exigir mais de um cenário, com obstáculos diferentes, para que não valha uma solução decorada.
- **Vetores de teste:** como os de hoje, com programas certos e errados.

## 6. Novo roteiro (Revisão 3)

| ID | Módulo | Entrega | Depende de |
|---|---|---|---|
| 5c | Realce de sintaxe | Pseudocódigo pt-BR (Python fica para o capítulo de Python) | 5a |
| 6 | Movimento em grade + D-pad | 4 direções, um tile por passo, virar sem andar, A/B | 2 |
| 7 | Save local + menus | Tela de título (Novo jogo / Continuar), menu de pausa, salvar e carregar, migração de versão do save, arquivo corrompido | 3 |
| 8a | Montar o programa: base | Simulador, blocos `andar`/`virar`/`pegar`/`repita`, avaliação por objetivo, vetores | 5a, 6 |
| 8b | Montar o programa: lógica | `se/senão`, `enquanto`, variáveis, comparações e e/ou/não | 8a |
| 8c | Montar o programa: procedimentos e listas | Criar e reusar blocos com nome; percorrer listas | 8b |
| 9 | Duelos de lógica | Tela de duelo, energia, turnos, rivais com linha de visão, guardião, derrota → descanso, experiência e nível | 5b, 7 |
| 10 | Mundo da jornada | Vários mapas, eventos de história em JSON, ponto de descanso, Selos, conquistas, diário | 6, 7, 9 |
| 11 | Currículo e verificador | Matriz de conceitos, regras do 4.3, guia pedagógico no CONTENT_GUIDE, revisão dos 5 desafios atuais | 4 |
| 12 | **Capítulo 1:** Vila + Selos 1–2 | Enredo aprovado, mapas e ~25 desafios; **marco jogável: beta para alunos** | 8a, 10, 11 |
| 13 | **Capítulo 2:** Selos 3–5 | ~30 desafios | 8b, 12 |
| 14 | **Capítulo 3:** Selos 6–8 + Torre | ~35 desafios e o final | 8c, 13 |
| 15 | Som, música e acessibilidade | Música e efeitos CC0, texto grande, volume, revisão de contraste | 12 |
| 16 | Web/PWA de produção | Botão Atualizar, ícones, tela de carregamento, política de privacidade curta e créditos | 14 |
| 17 | APK + dossiê Android | Como o Módulo 14 antigo | 16 |
| 18 | Playtest e 1.0 | 5–10 alunos jogando a jornada, correções e a versão **1.0** | 17 |

**Futuro, sem data:**
- capítulo de Python (tradução dos 8 Selos);
- C# e Kotlin;
- contas, nuvem e ranking (os Módulos 8a–11 antigos, se um dia fizerem sentido);
- viagem rápida.

Os critérios objetivos de cada módulo seguem o formato de hoje: testes verdes, mutações, tablet e iPhone. Eles serão escritos no `PLAN_MODULE_<id>.md` de cada um, como nos módulos anteriores.

## 7. Documentos que mudam depois da aprovação
- **ROADMAP:** Revisão 3, com a tabela acima.
- **REQUIREMENTS:**
  - novos RF de grade, duelos, Selos, eventos, conquistas, diário e "Montar o programa";
  - RF-40 a 52 vão para FUT;
  - RNF-09, 10, 16 e 17 vão para FUT;
  - RF-01 e RF-02 são reescritos.
- **DECISIONS:**
  - **ADR-017:** jogo de história, com o limite de originalidade da §2;
  - **ADR-018:** sem ranking nem contas na 1.0 (suspende os ADR-002/003/004/011/012/013);
  - **ADR-019:** progressão pedagógica e regras do verificador;
  - **ADR-020:** duelos e experiência no lugar dos pontos (substitui o ADR-016).
- **PROJECT_OVERVIEW, ARCHITECTURE, SECURITY e TESTING:** tirar o backend e o ranking da 1.0; segurança e LGPD ficam no "nenhum dado sai do aparelho".
- **STATUS:** novo próximo passo.

## 8. Riscos
| Risco | Mitigação |
|---|---|
| Jornada completa é longa (~90 desafios, 9 cidades) | O Capítulo 1 sai como beta jogável e é testado com alunos antes dos capítulos 2 e 3 |
| Parecer cópia de um jogo famoso | §2. O Auditor confere nomes, arte e textos a cada capítulo |
| "Montar o programa" no celular (arrastar blocos) | Reusa o que já foi provado no 5b: arrasto com o dedo e toque → toque, testados no tablet e no iPhone |
| Desafios ainda difíceis | Regras do verificador (4.3) e playtest no fim do Capítulo 1 com alunos de verdade |
| Arte de 9 cidades | Tilesets CC0 de 16 px e o gerador de personagens. Cidades com tema por conceito, reusando tiles |

## 9. Próximo passo, se aprovado
1. Atualizar os documentos da §7 (um commit só de documentação).
2. Planejar o **Módulo 6** (movimento em grade + D-pad), que dá a cara de Game Boy e não depende de nada novo, e pedir aprovação.

O Módulo 5c continua no roteiro, mas fica para depois do 6: o realce de pseudocódigo só faz diferença quando o conteúdo novo começar a ser escrito.
