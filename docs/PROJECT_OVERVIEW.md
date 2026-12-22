# Visão Geral do Projeto

> Status: **Planejamento — revisão 2 (pós-auditoria)** · 2026-12-21 · Autor: Agente Arquiteto

## 1. O que é

**Algoritmia** é um RPG 2D **épico**, visto de cima, para celular e navegador. O personagem anda por cenários, conversa com NPCs e entra em regiões/"dungeons" de cada assunto. No MVP são **Lógica** e **Python**; C# e Kotlin vêm em versões futuras. Para avançar, o jogador resolve **desafios de código sem execução real**:

| Tipo de desafio | Exemplo no jogo |
|---|---|
| Múltipla escolha | O sábio pergunta qual tipo de dado guarda `3.14` |
| Prever a saída | O selo da porta só se rompe se você disser o que o `print` mostra |
| Completar lacunas | Reacender a forja encaixando `for`, `in` e `range` |
| Ordenar linhas | Remontar o pergaminho de código despedaçado |
| Achar o bug | Tocar na linha corrompida do golem |
| Montar comandos do personagem | Programar o autômato com `andar`, `virar` e `repetir` para atravessar o salão |

Todos os desafios são respondidos **tocando ou arrastando**, sem teclado.

**Premissa épica (rascunho, sujeita à revisão do usuário):** o Grande Compilador, que mantinha os Reinos em ordem, foi corrompido pelo *Erro Primordial*. As regiões caíram em caos: portas seladas, máquinas paradas, criaturas de bugs. O herói é um aprendiz de "Arquiteto de Feitiços" e precisa dominar a Lógica (a língua-mãe dos reinos) e depois as línguas de cada reino (Python, C#, Kotlin) para restaurar o Compilador.

## 2. Público-alvo
- Estudantes de TI (curso técnico e faculdade), em pt-BR, com **idade mínima de 13 anos** (decisão do usuário).
- Como há menores de 18, valem a **LGPD art. 14** e o **ECA Digital (Lei 15.211/2025)**. Ver SECURITY.md §6–7.

## 3. Plataformas e distribuição
- **Web/PWA (canal principal, todas as plataformas):** GitHub Pages a partir de repositório público, publicado por uma organização GitHub dedicada. No Android, o jogador pode "Instalar app" pelo Chrome; no iPhone, "Adicionar à Tela de Início" pelo Safari.
- **APK Android (secundário):** usado apenas para testes do desenvolvedor, instalado via ADB. A distribuição de APK para alunos está **suspensa** por causa da verificação de desenvolvedor do Android, em vigor no Brasil desde 30/09/2026. As opções futuras estão em ADR-005.
- **iOS nativo (IPA):** fora de escopo, porque exige conta paga da Apple.

## 4. Decisões principais (detalhes em DECISIONS.md)

| Tema | Decisão | Status |
|---|---|---|
| Motor | Godot 4.8.x (GDScript), Web single-threaded + PWA | Aceita |
| Backend | Supabase Free. Desenvolvimento local com Supabase CLI + Docker; nuvem para staging/produção | Aceita |
| Anti-trapaça | Respostas validadas no servidor em lote; pontos calculados no servidor | Aceita (técnica) |
| Conta | E-mail + senha, sem SMTP. Recuperação por **código de recuperação** | Aceita |
| Web | GitHub Pages, repositório público | Aceita |
| Idade | 13+, ranking opt-in, ciência do responsável para 13–17 | Aceita |
| Escopo MVP | Lógica + Python | Aceita |
| Tom e nome | Épico; nome **Algoritmia** | Aceita |

## 5. Escopo

### MVP (fatia vertical jogável)
1. **Vila Inicial** (tutorial épico): movimento, diálogo e primeiro desafio.
2. **Região da Lógica** (~10 desafios): sequência, condição, repetição e variáveis, em pseudocódigo pt-BR e no desafio de comandos.
3. **Dungeon Python – Introdução** (~10–12 desafios + chefe): `print`, variáveis, tipos, `if/else`, `for/range`.
4. Conta (e-mail + senha + código de recuperação), consentimento LGPD/ECA Digital, exclusão de conta.
5. Save local + sincronização na nuvem (envio em lote).
6. Ranking opt-in (top 50 + minha posição).
7. Web/PWA publicado e APK de desenvolvimento funcionando.

Tamanho total: **~20–25 desafios, 6–10 NPCs, 3 mapas**. O formato de conteúdo será validado com **fixtures de teste** de C# e Kotlin, que não são distribuídas no jogo.

### Futuro
- **V2:** Python intermediário (listas, funções) e Região C# – introdução.
- **V3:** Região Kotlin – introdução e desafios "o mesmo código em 3 linguagens".
- **Depois:** Códex/glossário, inventário cosmético (sem loot boxes), conquistas, ranking por turma, modo professor, OAuth, distribuição de APK (se viável sem custo), diálogos ramificados, desafios de comandos no ranking.

> **Realismo:** o maior custo do projeto é **conteúdo** (desafios, diálogos e mapas), não código. Cada desafio leva de 20 a 40 minutos para escrever e revisar.

## 6. Papéis
- **Arquiteto:** documentação e decisões.
- **Desenvolvedor:** implementa os módulos do ROADMAP.
- **Auditor:** aprova cada módulo pelos critérios definidos.
- **Usuário:** aprova decisões, revisa conteúdo, testa em Android e iPhone e executa as ações que só ele pode fazer:
  - criar a organização GitHub e a conta Supabase;
  - guardar os backups;
  - aceitar termos de serviço.

## 7. Pendências

### Respondidas pelo usuário em 2026-12-21
| Pergunta | Resposta |
|---|---|
| Motor | Godot aprovado |
| Repositório | Público |
| Idade mínima | 13+ |
| iPhone para testes | Tem |
| Escopo do MVP | Lógica + Python |
| Contas GitHub e Supabase | Confirmadas |
| Contato da política | suportealgoritmia@gmail.com |
| Docker | Pode instalar |
| Tom | Épico |

### PERGUNTAS AO USUÁRIO (abertas)
1. ~~**Nome definitivo** do jogo.~~ Resolvido: **Algoritmia** (2026-12-22).
2. **Organização GitHub dedicada** para publicar o jogo: aceita criar (grátis)? Qual nome?
3. **Ranking:** o global basta no MVP, ou já precisa de ranking por turma?
4. **Celulares fracos:** algum modelo de referência (RAM e ano) para definir o orçamento de memória?
5. **Responsável legal / controlador:** a política terá só o e-mail de contato, ou também um nome (pessoa ou instituição)?
6. **Ciência dos responsáveis (13–17):** depois da revisão do texto oficial do ECA Digital, pode ser preciso um mecanismo mais forte que uma declaração (ex.: confirmação do responsável). Aceita essa possibilidade?
7. **Retenção de dados:** remover contas inativas após 24 meses e agregar tentativas com mais de 90 dias? (proposta em SECURITY.md)
