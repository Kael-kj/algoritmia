# Auditoria do Planejamento (Agente 3 — Auditor Técnico e QA)

> Data: 2026-12-21 · Escopo: `README.md`, `.gitignore`, `docs/PROJECT_OVERVIEW.md`, `REQUIREMENTS.md`, `ARCHITECTURE.md`, `DECISIONS.md`, `ROADMAP.md`, `TESTING.md`, `SECURITY.md`.
> Método: leitura integral dos documentos, comparação com os requisitos do usuário e com o ambiente realmente instalado, e checagem de fatos recentes na web (documentação oficial do Godot, do Supabase, do Android e do GitHub; para a legislação, fontes secundárias, indicadas como tal).
> Os documentos do Arquiteto **não foram alterados**.

## Veredito

**APROVADO COM RESSALVAS.** A arquitetura geral é boa: Godot 4 + GDScript, offline-first, desafios sem digitação, pontuação derivada no servidor, schema `private`, nenhuma chave secreta no cliente e um spike de plataformas logo no início. Mas há **1 achado CRÍTICO e 4 ALTOS** que precisam ser corrigidos nos documentos e decididos com o usuário **antes do Módulo 1**. O Módulo 0 pode começar já, com o ajuste de JDK/SDK do achado A2.

---

## Pontos fortes (confirmados)

- Aderência ao núcleo do pedido: RPG 2D visto de cima, Android + Web/PWA, conta na nuvem + ranking, desafios sem execução de código, conteúdo escrito pela equipe e custo R$ 0 (nenhum item do plano exige cartão, exceto o ponto levantado em C1).
- Godot 4 com export Web **single-threaded** é de fato o padrão e o caminho recomendado para Safari/iOS; a decisão de não usar C# no Godot (sem export Web) está correta.
- Anti-trapaça bem pensado: o cliente nunca envia pontos; `SECURITY DEFINER` com `search_path` fixo; RLS em todas as tabelas; limitações assumidas com honestidade.
- Critério de reversão explícito (Flutter + Flame) se o Safari iOS falhar.
- Os riscos de conteúdo (R2) e de keystore (R8) estão bem identificados.

---

## Achados

### CRÍTICO

#### C1 — Verificação de desenvolvedor do Android não foi considerada (o Brasil está entre os primeiros países)
- **Problema:** o plano inteiro de Android se apoia em "APK no GitHub Releases + permitir fontes desconhecidas" (ADR-005, R7, Módulo 14). Desde **30/09/2026** valem as proteções do *Android developer verification* no **Brasil**, Indonésia, Singapura e Tailândia, em dispositivos certificados com Android 8+. A página oficial diz: *"Any package names not registered by this date will no longer be installable on certified Android devices in those regions."* A página principal fala em instalação a partir de "participating stores" e em expansão **global para todos os apps em 2027**. O alcance exato para download direto de um site em 2026 é ambíguo, mas em 2027 ele certamente será atingido.
  - Conta completa (registro irrestrito): taxa única de **US$ 25** + documento, o que **viola o orçamento zero**.
  - Conta de **distribuição limitada** (estudantes/hobbistas): **grátis** e sem documento, mas limitada a **50 dispositivos** autorizados um a um (QR/link). Também exige Conta Google com verificação em 2 etapas e um **perfil de pagamentos do Google** vinculado (é preciso confirmar se esse perfil pede cartão; a página fala só em nome e endereço).
  - "Advanced flow" para o usuário instalar apps não verificados: ativar o modo desenvolvedor, reiniciar, **esperar 1 dia**, autenticar. Feito uma vez, mas é atrito alto para alunos.
- **Impacto:** o canal Android do MVP pode ficar inviável ou muito trabalhoso para uma turma (mais de 50 alunos), e o R7 está subestimado. A premissa "sem Play Store, de graça" continua possível, mas não da forma descrita.
- **Solução sugerida:**
  1. Tornar a **Web/PWA o canal principal também no Android** (Chrome Android instala PWA). O APK passa a ser um canal secundário.
  2. Para o APK: registrar o nome de pacote numa **conta de distribuição limitada** (beta de até 50 aparelhos), depois de confirmar que o perfil de pagamentos não pede cartão. Se pedir, depende de decisão do usuário. Para os demais, documentar o *advanced flow*.
  3. Para desenvolvimento no celular do usuário, usar instalação por **ADB** (verificar no Módulo 0 se o ADB continua isento).
  4. Atualizar README, OVERVIEW §3, ADR-005, R7, RNF/RF, Módulo 14 e TESTING §4.1 ("Instala APK do zero"). Criar a **PERGUNTA AO USUÁRIO** sobre isso.

### ALTO

#### A1 — Recuperação de senha (RF-41, MVP/A) é inviável com o SMTP embutido do Supabase
- **Problema:** a documentação oficial diz que o provedor de e-mail embutido **só entrega para endereços da equipe do projeto** e tem limite de **2 e-mails/hora**, em todos os planos. A opção 1 da ARCHITECTURE §2.3 ("desativar confirmação **e manter recuperação de senha**") é contraditória: sem SMTP próprio, nenhum aluno recebe o e-mail de recuperação. O ADR-004 adia a decisão para o Módulo 9, mas ela afeta o RF-41 e a política de privacidade (operador de e-mail).
- **Impacto:** aluno que esquecer a senha perde a conta e o ranking, gerando suporte manual e frustração. É um requisito MVP/A que não pode ser cumprido como está escrito.
- **Solução sugerida:** decidir agora, entre opções sem custo:
  - (a) SMTP gratuito sem cartão, como o plano free da Brevo com remetente verificado (**a verificar**: exige cartão? entrega para Gmail/Outlook com remetente sem domínio próprio, DMARC?). Resend e similares exigem **domínio próprio**, que tem custo, e portanto ficam fora.
  - (b) Conta Gmail **dedicada** ao projeto com senha de app (SMTP do Google, ~500/dia).
  - (c) Tirar a recuperação por e-mail do MVP e adotar um **código de recuperação** exibido uma vez no cadastro.
  
  Ajustar o limite de e-mails em *Auth → Rate Limits* após configurar o SMTP. Registrar o operador escolhido na política (LGPD). Atualizar ADR-004, RF-41 e R5.

#### A2 — Ambiente/JDK/SDK do Módulo 0 não bate com a realidade nem com a versão atual do Godot
- **Problema:**
  - O plano cita Godot "4.5/4.6" e "documentação até 4.7". A documentação estável atual é do **Godot 4.8**.
  - O plano diz que o JBR do Android Studio é **21**. O instalado é **OpenJDK 25**.
  - A documentação do 4.8 diz *"Download and install OpenJDK 17"*, acrescenta que versões superiores são suportadas e recomenda a 17. Ela lista `build-tools/36.1.0`, `platforms/android-36`, `cmdline-tools/latest`, `ndk/29.0.14206865` e `cmake/3.22.1`. O ambiente tem build-tools **36**, platform **37**, **sem** cmdline-tools e **sem** NDK.
  - O plano fala em "nível 34 ou 35", o que está desatualizado.
  - O critério do Módulo 0 "`java -version` (17.x)" **falha** com o `JAVA_HOME` atual.
  - Builds **Gradle** em JDK 25 tendem a falhar, porque a versão do Gradle do template pode não suportar Java 25.
- **Impacto:** o Módulo 0 não pode ser aprovado como está escrito, e há risco de horas perdidas com erros de export.
- **Solução sugerida:**
  - Fixar **Godot 4.8.x** (edição padrão) e templates da mesma versão.
  - Instalar **Temurin 17** e apontá-lo **apenas** em *Editor Settings → Java SDK Path*. Não é preciso mudar o JBR do Android Studio. Alternativa: usar o novo *Project → Setup Android Build...* do 4.8, que baixa JDK e SDK num local próprio do Godot.
  - No MVP, usar o **export com template pré-compilado (sem Gradle)**, que dispensa NDK e CMake. Instalar `cmdline-tools` e `build-tools 36.1.0` pelo SDK Manager do Android Studio só se a validação do editor reclamar (**a confirmar** no Módulo 0). NDK e CMake ficam para quando houver build Gradle.
  - Trocar o critério de aprovação para: "Godot aponta para JDK 17; export de APK debug instala via ADB/one-click deploy".
  - Corrigir ARCHITECTURE §1.2, ROADMAP M0 e R11.

#### A3 — ECA Digital (Lei 15.211/2025) ausente da análise legal
- **Problema:** o SECURITY §6 trata só da LGPD art. 14 e propõe "13+ autodeclarado". Segundo fontes secundárias (não conferi o texto no Planalto), o **ECA Digital** está em vigor desde **17/03/2026**, com decreto regulamentador (Decreto 12.880/2026). Ele se aplica a produtos de **acesso provável** por crianças e adolescentes, o que inclui o público de cursos técnicos integrados, admitido pelo próprio plano. Exige privacidade por padrão e mecanismos de supervisão parental em certos casos, veda *loot boxes* em jogos e restringe a autodeclaração de idade em alguns contextos. Há guia da ANPD sobre aferição de idade, com prazo de adequação citado para **março/2027**.
- **Impacto:** risco regulatório para um serviço com contas e ranking público de menores. A política de privacidade e o fluxo de cadastro podem nascer desatualizados.
- **Solução sugerida:**
  - Incluir uma seção "ECA Digital" no SECURITY.md e uma PERGUNTA ao usuário. Opção de menor risco: **conta na nuvem e ranking só para 18+** (ou 16+, conforme análise), enquanto menores jogam como **convidado**, sem dado pessoal no servidor. O plano já suporta isso.
  - Alternativa: consentimento do responsável.
  - Manter ranking **opt-in desmarcado**, sem chat, sem texto livre além do apelido, sem anúncios/analytics/loot boxes.
  - Revisar com fonte primária antes do Módulo 9.

#### A4 — A barreira de aprovação do Módulo 1 depende de um iPhone que não está garantido
- **Problema:** o Módulo 1 exige teste no Safari iOS (≥ 30 FPS, áudio, teclado) e aciona a reversão do ADR-001 se falhar. Mas a PERGUNTA 6 (acesso a um iPhone) está aberta, e não há forma **gratuita** e confiável de testar Safari iOS sem iPhone ou Mac. O Módulo 1 também publica no GitHub Pages, o que depende da PERGUNTA 2 (repositório público ou privado → Cloudflare Pages).
- **Impacto:** o Módulo 1 pode ficar travado, ou ser "aprovado" sem evidência no iOS, que é justamente o maior risco técnico (R1).
- **Solução sugerida:** resolver as PERGUNTAS 2 e 6 **antes** do Módulo 1. Se não houver iPhone próprio, definir o protocolo com um colega: URL publicada, checklist curto do TESTING §4.2, registro com prints/vídeo e versão do iOS. Definir o que acontece se nenhum iPhone estiver disponível (ex.: aprovar o M1 apenas para Android e manter o R1 aberto até o M13, com risco aceito explicitamente pelo usuário).

### MÉDIO

#### M1 — Keepalive do Supabase pode falhar em silêncio nas férias
- **Problema:** o GitHub **desativa workflows agendados após 60 dias sem atividade** em repositório público, exatamente o período de férias longas. Orientação da comunidade (não oficial): conexões ou leituras podem não contar como atividade, e uma escrita é mais segura. Os termos do Supabase não proíbem keepalive explicitamente (não confirmado). Mitigação existente: a documentação oficial diz que um projeto pausado pode ser **restaurado por até 1 ano**.
- **Impacto:** ranking e login fora do ar até reativação manual. O jogo segue offline, então o impacto é moderado.
- **Solução:**
  - `ping()` grava um *heartbeat* numa tabela de uma linha.
  - Workflow do keepalive com commit periódico ou reativação documentada.
  - Checklist de "volta às aulas": checar o painel e restaurar.
  - Aceitar a pausa como risco conhecido.

#### M2 — Não há estratégia de backup do banco `prod`
- **Problema:** o plano Free não oferece backups baixáveis com retenção útil (**a confirmar** no painel). Não há rotina de backup nem teste de restauração.
- **Impacto:** perda de contas e ranking por erro de migração ou exclusão acidental.
- **Solução:** `pg_dump` periódico **manual para a máquina do usuário** (o dump contém e-mails, ou seja, dados pessoais). **Não** guardar como artifact do GitHub Actions num repositório público. Ignorar dumps no `.gitignore` (ver B1). Testar restauração no projeto `dev`.

#### M3 — Mudanças recentes do Supabase não refletidas
- **Problema:**
  - Desde 30/05/2026 (novos projetos) e 30/10/2026 (projetos existentes), tabelas novas no `public` **não são expostas automaticamente** ao Data API; é preciso `GRANT` explícito.
  - As chaves legadas `anon`/`service_role` estão em depreciação (final de 2026 / início de 2027, conforme a página consultada).
  - O RNF-09 e o SECURITY §1 falam em "publishable/anon".
- **Impacto:** RPCs que "não funcionam" sem motivo aparente, ou o uso de uma chave que vai deixar de funcionar.
- **Solução:**
  - Usar **somente** `sb_publishable_...` no cliente e `sb_secret_...` (se necessário) apenas em segredos de CI.
  - Nas migrações, `GRANT EXECUTE` explícito em cada RPC para `authenticated` e `REVOKE` de `anon`/`public`, exceto `ping`.
  - Aproveitar a mudança: tabelas **sem** grants ao Data API (todo acesso via RPC), o que simplifica o S1–S3.

#### M4 — A fila offline conflita com o limite de taxa e com a heurística anti-trapaça
- **Problema:**
  - Um aluno que jogou offline e sincroniza 20 conclusões de uma vez estoura "> 10 tentativas/min".
  - A heurística "todos os desafios concluídos em minutos → `flagged`" gera **falso positivo** para quem sincroniza em lote.
  - O "bônus por 1ª tentativa contado no servidor" é quase sempre concedido, porque erros offline não sobem.
- **Impacto:** jogadores honestos penalizados ou bloqueados; bônus sem sentido.
- **Solução:**
  - RPC em lote (`submit_answers`, com até N itens) ou fila que respeite o limite com *backoff* e trate o erro de taxa como "tentar depois", não como falha.
  - A heurística deve considerar o envio em lote.
  - Remover o bônus por 1ª tentativa do MVP.
  - Incluir esses casos no TESTING §5 e no Módulo 10.

#### M5 — Limites do Supabase Auth por IP versus sala de aula com NAT
- **Problema:** cadastro e login têm limite padrão de **30 requisições a cada 5 min por IP**. Uma turma no Wi-Fi da escola compartilha o mesmo IP.
- **Impacto:** cadastro em massa na primeira aula falha para parte da turma.
- **Solução:** ajustar o limite em *Auth → Rate Limits* (configurável), testar o cenário e documentar uma orientação para o professor. Incluir no Módulo 9 e no R5.

#### M6 — O modelo de dados não cobre o que os outros documentos exigem
- **Problema:**
  - O SECURITY prevê o consentimento "aparecer no ranking" e os campos `banned` e `flagged`; o ER (ARCHITECTURE §4.5) não tem `show_in_ranking`, `banned` nem `flagged`.
  - Falta definir unicidade case-insensitive (`unique(lower(nickname))`) e a FK `profiles.id → auth.users on delete cascade`.
  - O S3 do TESTING cita `profiles.points`, que não existe.
  - Após `delete_my_account`, o JWT continua válido até expirar (~1 h), e as RPCs precisam tratar "perfil inexistente".
- **Impacto:** retrabalho no Módulo 8 e ranking expondo quem não consentiu.
- **Solução:** atualizar o ER e o SECURITY; `get_leaderboard` filtra `show_in_ranking AND NOT banned`; adicionar casos de teste (S14: usuário sem opt-in não aparece; S15: token antigo após exclusão não recria dados).

#### M7 — Alguns módulos são grandes demais para uma aprovação "pequena e sequencial"
- **Problema:**
  - O **Módulo 5** junta 5 widgets, drag-and-drop, realce de sintaxe de 4 linguagens e o serviço.
  - O **Módulo 8** junta 2 projetos, schema, RLS, 9 RPCs, limite de taxa, filtro de apelido e a suíte de segurança.
  - O **Módulo 9** junta 8 fluxos + LGPD + páginas web.
- **Impacto:** revisões longas, aprovação parcial difícil e risco de o desenvolvedor travar.
- **Solução:** dividir em 5a (múltipla escolha/prever saída + tela + validadores), 5b (lacunas/ordenar/bug + arraste), 5c (realce); 8a (schema + RLS + grants + testes S1–S4), 8b (RPCs + taxa + apelido + S5–S13); 9a (cadastro/login/refresh), 9b (perfil/apelido/exclusão/LGPD). Critérios como "usável com o polegar" e "Security Advisor sem alertas críticos" devem virar checklists objetivos.

#### M8 — C# e Kotlin ficam fora do MVP
- **Problema:** o usuário pediu "o básico de C#, Python e Kotlin". O MVP cobre só lógica + Python, e C# e Kotlin ficam para V2/V3. É uma escolha de escopo razoável, mas não foi validada pelo usuário. O RF-26 já pede realce de C#/Kotlin no MVP sem nenhum conteúdo dessas linguagens.
- **Impacto:** expectativa frustrada e risco de o formato de conteúdo não servir para C#/Kotlin (ex.: `fill_blanks` com chaves e `;`, indentação no `order_lines`).
- **Solução:** confirmar com o usuário. Recomendo incluir no MVP **3–5 desafios de amostra** de C# e de Kotlin, mesmo fora de uma região própria, para validar o formato, o linter e o realce de ponta a ponta.

#### M9 — O plano de testes tem lacunas
- **Problema:**
  - O runner dos testes de backend sem Docker não está definido (linguagem, onde ficam as contas de teste A/B, se roda no CI e com que segredo). Sugestão: GUT headless com `HTTPRequest`, ou script PowerShell/`curl`, sempre contra `dev`, nunca `prod`.
  - Faltam casos de:
    - token expirado/refresh;
    - exclusão de conta com fila pendente;
    - atualização do service worker (PWA servindo versão velha);
    - orçamento de memória em aparelho fraco (PERGUNTA 8) e iOS (crash por memória/perda de contexto WebGL relatados em fóruns);
    - checklist LGPD (consentimento gravado, link da política, opt-in do ranking);
    - keepalive e restauração de backup;
    - migração de convidado → conta (o `outbox` precisa guardar a resposta dada, não só `completed`);
    - compatibilidade do **GUT com Godot 4.8** (a verificar).
- **Impacto:** defeitos em áreas sensíveis (conta, sync, PWA) chegando ao beta.
- **Solução:** adicionar esses casos ao TESTING.md e aos critérios dos Módulos 7, 9, 10 e 13.

#### M10 — Origem compartilhada no GitHub Pages
- **Problema:** sites de projeto em `<usuario>.github.io/<repo>` compartilham **a mesma origem**. Qualquer outro site Pages do mesmo usuário pode ler o IndexedDB/`user://` do jogo, inclusive os tokens de sessão.
- **Impacto:** vazamento de token se o usuário publicar outro projeto com script de terceiros.
- **Solução:** publicar o jogo numa conta/organização dedicada (`reinos.github.io`) ou no Cloudflare Pages (`*.pages.dev` próprio). Registrar no ADR-005 e no SECURITY.

### BAIXO

#### B1 — `.gitignore`
Está adequado no essencial:
- `.godot/` cobre `export_credentials.cfg`.
- `*.jks`, `*.keystore`, `*.p12`, `*.pem`, `.env*` (com `!.env.example`), `secrets/`, `service-account*.json` e `supabase/.temp` estão cobertos.
- Arquivos `*.import` **não** são ignorados, o que está correto no Godot 4.

Sugestões:
- Adicionar `local.properties` (build Gradle).
- Adicionar `*.dump`, `*.backup`, `backups/`, `*.sql.gz` (backups com dados pessoais, ver M2).
- Adicionar `.claude/settings.local.json`.
- `.import/` é legado do Godot 3 (inofensivo).
- `build/` e `export/` sem barra casam com pastas de qualquer nível; preferir `/game/build/` para evitar ignorar fontes.
- Conferir que o `export_presets.cfg` commitado não contém `script_encryption_key` nem caminho absoluto pessoal do keystore.

#### B2 — Preferência não rastreável no ADR-001
O ADR-001 cita "preferência inicial do usuário: Kotlin + Compose", algo que não consta nos requisitos fornecidos ao auditor. Confirmar ou remover.

#### B3 — Versão mínima do Android
O RNF-02 (API 26) é uma suposição. Registrar o `min_sdk` real do Godot 4.8 no Módulo 0. A verificação de desenvolvedor (C1) também atinge Android 8+.

#### B4 — Logout
O logout deve chamar `/auth/v1/logout` para revogar o refresh token no servidor, e não só apagar localmente (SECURITY §4).

#### B5 — Prazos de retenção
"24 meses / 90 dias — a definir": definir antes de publicar a política.

#### B6 — Estimativas que dependem de verificação
Tamanho do download Web (RNF-04 ≤ 15 MB) e região São Paulo no Free estão "a verificar". OK, mas registrar os valores medidos no `docs/ENVIRONMENT.md`.

---

## Consistência entre documentos (resumo)

| Tema | Onde diverge | Ajuste |
|---|---|---|
| Versão Godot / JDK | ARCH §1.2 ("até 4.7"), ROADMAP M0 ("4.5/4.6", "JBR 21", "34 ou 35") × realidade (4.8, JBR 25, SDK 36/37) | A2 |
| Recuperação de senha | RF-41 (MVP/A) × ARCH §2.3 opção 1 × ADR-004 | A1 |
| Distribuição Android | README/ADR-005/M14 × regra de verificação em vigor no Brasil | C1 |
| Ranking opt-in / banned / flagged | SECURITY §3, §5, §6 × ER (ARCH §4.5) | M6 |
| `profiles.points` | TESTING S3 × ER | M6 |
| Chave anon | RNF-09 / SECURITY §1 ("publishable/anon") × depreciação das chaves legadas | M3 |
| Realce C#/Kotlin no MVP | RF-26 × escopo MVP só Python | M8 |

## Condições para seguir

1. **Antes do Módulo 0 terminar:** aplicar A2 (Godot 4.8 fixado, JDK 17 no Godot, critério de aprovação corrigido).
2. **Antes do Módulo 1:** decisões do usuário sobre C1 (canal Android), A4 (iPhone e repositório público ou privado) e M8 (escopo de linguagens); documentos atualizados.
3. **Antes dos Módulos 8/9:** A1 (SMTP/recuperação), A3 (ECA Digital/idade), M3, M5, M6 incorporados.

## Fontes consultadas

- Godot 4.8 — Exporting for Android: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html
- Godot — Web export / 4.3 single-threaded: https://godotengine.org/article/progress-report-web-export-in-4-3/
- Android developer verification: https://developer.android.com/developer-verification · contas limitadas: https://developer.android.com/developer-verification/guides/limited-distribution · advanced flow: https://android-developers.googleblog.com/2026/03/android-developer-verification.html
- Supabase — SMTP: https://supabase.com/docs/guides/auth/auth-smtp · Auth rate limits: https://supabase.com/docs/guides/auth/rate-limits · Pausa: https://supabase.com/docs/guides/platform/free-project-pausing · Chaves: https://supabase.com/docs/guides/api/api-keys · Grants do Data API: https://supabase.com/changelog/45329-breaking-change-tables-not-exposed-to-data-and-graphql-api-automatically
- GitHub — desativação de workflows agendados (60 dias): https://docs.github.com/en/actions/reference/usage-limits-billing-and-administration
- ECA Digital (fontes secundárias; conferir texto oficial): https://www.fadc.org.br/noticias/eca-digital-entenda-nova-lei · https://lawletter.com.br/articulista/camila-betanin-1/verificacao-de-idade-obrigatoria-games-eca-digital-lei-15211

---

# Re-auditoria 2026-12-21

> Escopo: revisão 2 de `README.md`, `.gitignore` e todos os `docs/*.md`, feita pelo Arquiteto depois da auditoria acima e das decisões do usuário.
> As decisões do usuário são tratadas como definitivas: Godot 4, Web/PWA como canal principal com APK via ADB, 13+ com ECA Digital, iPhone disponível, recuperação por código sem SMTP, MVP com Lógica + Python, repositório público, Docker/Supabase local e tom épico. Aqui avalio apenas se foram bem aplicadas.
> Fontes novas consultadas:
> - FAQ oficial da verificação de desenvolvedor Android: https://developer.android.com/developer-verification/guides/faq
> - Supabase, Edge Functions auth: https://supabase.com/docs/guides/functions/auth
> - Supabase, backup/restore via CLI: https://supabase.com/docs/guides/platform/migrating-within-supabase/backup-restore

## Veredito da re-auditoria

**APROVADO COM RESSALVAS.** O CRÍTICO e os ALTOS da primeira auditoria foram tratados: quatro estão resolvidos e um (A3, ECA Digital) está **parcial por desenho**, com uma pré-condição bloqueante antes do Módulo 9b, o que considero aceitável. **Não há novos achados CRÍTICO nem ALTO.** Há 6 novos MÉDIOS e alguns BAIXOS, que devem ser corrigidos até os módulos indicados. **O Módulo 0 pode começar**, com os ajustes de execução listados na seção final.

## Correção do próprio Auditor sobre o C1

A FAQ oficial (atualizada em 15/07/2026) diz que o prazo de 30/09/2026 vale **só para lojas participantes**. Para APK instalado direto ("sideload"), as exigências **ainda não se aplicam** e chegam na expansão global de 2027. A FAQ também confirma que **instalações via ADB não exigem verificação** e não passam pela espera de 24 h.

O C1 original tinha o rumo certo, porque a regra chega a todos os APKs em 2027, mas exagerou o efeito imediato. A decisão do usuário (PWA principal, APK só via ADB) continua sendo a mais robusta. Ver o BAIXO R-B1 sobre a redação do OVERVIEW.

## Status dos achados da primeira auditoria

| Achado | Status | Evidência e observações |
|---|---|---|
| **C1** Verificação Android | **RESOLVIDO** | ADR-005 (PWA principal, APK só via ADB), OVERVIEW §3, R7, M14 com dossiê para decisão futura. A isenção do ADB está confirmada na FAQ oficial |
| **A1** Recuperação sem SMTP | **RESOLVIDO** | ADR-004, RF-41a–d, SECURITY §4 (código de 80 bits, bcrypt, bloqueio, resposta genérica), testes S17–S21. Há ressalvas de implementação em R-M1 e R-M2 |
| **A2** JDK/SDK/Godot | **RESOLVIDO** | Godot 4.8.x; Temurin 17 só no Godot; JBR 25 mantido; export sem Gradle e sem NDK/CMake; critérios objetivos no M0. Há ajustes de execução na seção do Módulo 0 |
| **A3** ECA Digital | **PARCIAL (aceitável)** | SECURITY §7, ADR-012, RF-47/RF-53, S23/S24 e checklist §6. A análise continua preliminar, com fontes secundárias, mas a revisão do texto oficial é **pré-condição bloqueante do M9b** e há plano B (menores de 16 só como convidado). Precisa estar concluída antes do M9b |
| **A4** iPhone/repositório | **RESOLVIDO** | O usuário tem iPhone e o repositório é público. Nova dependência criada pela organização dedicada: ver R-M3 |
| M1 Keepalive | **RESOLVIDO** | Heartbeat com escrita e checklist "volta às aulas" (ADR-011, SECURITY §8). Risco de abuso do `ping` em R-M4 |
| M2 Backup | **RESOLVIDO** (com ajuste) | Dump local cifrado, nunca em artifacts. O comando precisa de ajuste: ver R-B3 |
| M3 Chaves/grants | **RESOLVIDO** | RNF-09, RNF-10, SECURITY §2, ARCH §2.2. Faltou o efeito das novas chaves nas Edge Functions: ver R-M1 |
| M4 Fila × limite/heurística | **RESOLVIDO** | Lote de até 25, limites por usuário, sem bônus, `flagged` só para revisão, S16 e teste no M10 |
| M5 Limite do Auth por IP | **RESOLVIDO** | RNF-17, critério 2 do M9a. Ver R-B4 sobre onde o teste é válido |
| M6 Modelo de dados | **RESOLVIDO** | ER com `show_in_ranking`, `banned`, `flagged`, `lower(nickname)`, cascata; S14/S15 |
| M7 Tamanho dos módulos | **RESOLVIDO** | Divisão em 5a/5b/5c, 8a/8b/8c e 9a/9b, com critérios objetivos |
| M8 C#/Kotlin | **RESOLVIDO** (decisão do usuário) | MVP com Lógica + Python; fixtures de C#/Kotlin no linter e no tokenizador |
| M9 Lacunas de teste | **RESOLVIDO** | pgTAP local, refresh/expiração, outbox na exclusão, atualização do PWA, perda de contexto WebGL, LGPD/ECA, operação, GUT no M1 |
| M10 Origem compartilhada | **PARCIAL** | Organização dedicada proposta, mas ainda não decidida (R-M3). O fallback está documentado |
| B1 `.gitignore` | **RESOLVIDO** | Ancoragem, `local.properties`, dumps, `.claude/settings.local.json`. Ver R-B3 sobre arquivos `.sql` |
| B2 Preferência Kotlin | **RESOLVIDO** | Fonte indicada no ADR-001 |
| B3 `min_sdk` | **RESOLVIDO** | RNF-02 + critério 8 do M0 |
| B4 Logout | **RESOLVIDO** | RF-41d |
| B5 Retenção | **PARCIAL** | Proposta em SECURITY §6, ainda aberta como PERGUNTA 7; deve ser fechada antes do M9b |
| B6 Medições | **RESOLVIDO** | `ENVIRONMENT.md`, M1 e M13 |

## Divergências registradas em DECISIONS.md

| Divergência | Avaliação |
|---|---|
| A3: manter 13+ | **Aceitável.** É decisão do usuário, com salvaguardas e bloqueio antes do M9b |
| M8: só fixtures de C#/Kotlin | **Aceitável.** Cobre o risco técnico e respeita o escopo decidido |
| A1: opção (c), código de recuperação | **Aceitável.** É decisão do usuário |
| C1: sem conta limitada agora | **Aceitável.** É coerente com APK só via ADB, que a FAQ confirma estar isento |
| B2: manter a citação | **Aceitável** |
| **M10: organização GitHub dedicada** | **Não aceitável do jeito que está registrado.** Ver R-M3. A medida é tecnicamente adequada, mas foi **introduzida sem decisão do usuário** e marcada como **"Aceita"** no ADR-005, enquanto o OVERVIEW §7 a lista como PERGUNTA 2 em aberto |

## Novos achados

### CRÍTICO
Nenhum.

### ALTO
Nenhum.

### MÉDIO

#### R-M1 — Edge Functions e as novas chaves (`verify_jwt`)
- **Problema:** as chaves `sb_publishable_`/`sb_secret_` **não são JWT**, e a verificação de JWT da plataforma nas Edge Functions só entende JWTs. A documentação oficial recomenda `verify_jwt = false` no `config.toml` e autorização feita no código da função. O plano não define isso para `recover-account`, que é chamada anonimamente com a publishable, nem para `delete-account`, que exige o JWT do usuário. Também falta dizer que a publishable vai no cabeçalho `apikey` e não no `Authorization`.
- **Impacto:** erros 401 "Invalid JWT" ou, pior, uma função aberta sem verificação do usuário.
- **Solução:**
  - `verify_jwt = false` nas duas funções.
  - `delete-account` valida o token do usuário no código (getUser/getClaims) e apaga **somente** `sub`.
  - Acrescentar testes: S25 (`delete-account` sem token ou com token de outro usuário → negado) e S26 (`recover-account` sem `apikey` → negado). Corrigir no M8c.

#### R-M2 — E-mail real coletado sem uso e sem verificação (minimização de dados)
- **Problema:** sem SMTP, o e-mail não serve para contato, recuperação nem aviso de incidente. A tabela de incidente do SECURITY §6 fala em comunicar titulares, o que não é possível. Mesmo assim, o plano coleta um dado pessoal real, de menores inclusive, e não verificado, o que permite cadastrar o e-mail de terceiros. O próprio ADR-004 registra a alternativa "apelido + senha com e-mail sintético interno".
- **Impacto:** fica difícil justificar a coleta pela LGPD (art. 6º, III) e pelo ECA Digital, e cria-se o risco de cadastro com e-mail alheio.
- **Solução:** decidir **antes do M9a**: adotar login por identificador/apelido com e-mail sintético (zero e-mail real, o que se encaixa melhor no código de recuperação), **ou** registrar na política a finalidade concreta do e-mail. Esta é uma escolha do usuário; apresentar como PERGUNTA.

#### R-M3 — Organização GitHub dedicada marcada como decidida sem aprovação
- **Problema:**
  - O ADR-005 tem status **"Aceita"** e o item 4 (organização dedicada) faz parte dele.
  - O OVERVIEW §7 traz "aceita criar? Qual nome?" como pergunta aberta.
  - O M0 manda o usuário "criar a organização dedicada".
  - O M1 publica "no GitHub Pages da organização".
  
  Isso contradiz a convenção do próprio DECISIONS.md, que reserva "Aceita" para o que o usuário aprovou.
- **Impacto:** o M1 depende de uma ação não decidida, e o histórico de decisões perde confiabilidade.
- **Solução:**
  - Separar o item 4 num ADR **"Proposta"** (ou anotar "item 4: Proposta").
  - No M0/M1, permitir o fallback: publicar na conta pessoal, confirmando que ela não tem outro site Pages.
  - Fazer a PERGUNTA ao usuário.

#### R-M4 — `ping()` anônimo que "grava uma linha" é um vetor de abuso
- **Problema:** o SECURITY §8 diz que o `ping` "grava uma linha em `private.heartbeat`", e ele pode ser executado por `anon` com a chave pública (que está no repositório e no jogo). Qualquer pessoa pode chamá-lo em laço e inflar o banco, cujo limite Free é de 500 MB, além de consumir o egress.
- **Impacto:** o projeto pode ser restringido por excesso de uso.
- **Solução:** usar uma tabela com **uma única linha** e fazer `UPDATE ... SET at = now()`, sem `INSERT`. Opcionalmente, não fazer nada se a última atualização tiver menos de 1 min. Ajustar o S22 para "chamar 100× não aumenta o número de linhas".

#### R-M5 — Detalhes de implementação da recuperação por código
- **Problema:**
  - (a) Falta especificar como fazer o "*sign out global*": a API admin de signOut usa um JWT da sessão. Para revogar todas as sessões de um `user_id`, é preciso apagar via SQL privilegiado em `auth.sessions`/`auth.refresh_tokens` ou usar um mecanismo equivalente.
  - (b) O bloqueio por conta (5 falhas → 1 h) permite que quem conhece o e-mail de um colega **bloqueie a recuperação** dele. Isso afeta só a recuperação, não o login.
  - (c) O IP do cliente na Edge Function vem de cabeçalhos (`x-forwarded-for`); é preciso definir qual cabeçalho é confiável.
- **Impacto:** S17 pode passar sem que as sessões sejam realmente revogadas; há um incômodo deliberado possível entre alunos.
- **Solução:** detalhar (a) e (c) no SECURITY §4 antes do M8c e registrar (b) como risco aceito. Se o R-M2 levar a identificador sem e-mail real, o (b) diminui.

#### R-M6 — Divergência de dados entre a aba do Safari e o PWA instalado no iOS
- **Problema:** no iOS, o app "Adicionar à Tela de Início" tem **armazenamento separado** da aba do Safari. O progresso de convidado feito na aba não aparece no PWA instalado, e vice-versa.
- **Impacto:** a sensação de "perdi meu progresso" no canal principal dos alunos de iPhone.
- **Solução:**
  - Incluir o caso no TESTING §4.2.
  - Mostrar uma mensagem no jogo: "instale antes de jogar como convidado, ou crie uma conta para levar seu progresso".
  - Para o convidado: oferecer exportar/importar um código de save (opcional, futuro).

### BAIXO

- **R-B1 — Redação imprecisa no OVERVIEW §3 e no R7.** O texto diz que a distribuição de APK está "suspensa por causa da verificação... em vigor no Brasil". Pela FAQ, hoje a exigência vale só para lojas participantes; para APK baixado diretamente ela chega em 2027. Ajustar o texto e o dossiê do M14. Não muda a decisão.
- **R-B2 — E-mail pessoal no README.** O contato fornecido pelo usuário aparece no README do repositório **público**, exposto a raspagem e spam, quando a finalidade é a política de privacidade. Sugestão: deixá-lo só na política publicada, ou usar um e-mail dedicado ao projeto (decisão do usuário).
- **R-B3 — Backup.** O guia oficial usa três dumps: `--role-only`, o de schema e `--data-only`. Um `supabase db dump` sozinho exporta só o schema. O dump inclui `auth.users` com hashes de senha, o que é sensível, e a cifragem já está prevista. Na restauração, `auth` vem antes das tabelas com FK. Além disso, arquivos `*.sql` gerados por dump **não** são ignorados pelo `.gitignore`: gravar sempre fora do repositório (já previsto) ou nomear como `*.dump.sql` e acrescentar esse padrão.
- **R-B4 — Teste dos 40 cadastros (M9a).** Os limites de taxa do ambiente local (`config.toml`, `[auth.rate_limit]`) não são os da nuvem. O critério precisa dizer **onde** o teste vale: no local com `config.toml` espelhando a nuvem, mais a conferência do painel de `prod`.
- **R-B5 — Heurística de respostas erradas.** "Erros indicam manipulação" gera falso positivo quando o cliente tem uma versão de conteúdo anterior a uma correção de resposta. Enviar `content_version`/`rev` no lote e ignorar a divergência de `rev` na heurística.
- **R-B6 — Desempate do ranking por "quem atingiu primeiro".** Usa o horário do servidor no momento da sincronização, o que prejudica quem joga offline. É aceitável, mas deve ser documentado.

## Módulo 0: os critérios são objetivos e executáveis nesta máquina?

**Sim, com 5 ajustes de execução que não bloqueiam o início.**

| Crit. | Executável? | Observação |
|---|---|---|
| 1 Godot 4.8.x + templates | Sim | Baixar só de godotengine.org (ou GitHub oficial); registrar o hash/versão |
| 2 Temurin 17 no Godot | Sim | `"<temurin>\bin\java" -version`; não alterar o `JAVA_HOME` (que hoje aponta para o JBR 25) |
| 3 Validação do preset sem erros | Sim, mas | A tabela pede `cmdline-tools (latest)`, e a máquina **não tem `sdkmanager`**. Instalar pelo **SDK Manager do Android Studio (GUI)** ou pelo zip oficial de dl.google.com. Instalar `build-tools 36.1.0` e `android-36` **só se** a validação pedir, e registrar o que ela exigiu |
| 4 `adb devices` | Depende do usuário | Depuração USB + aceite da chave RSA no celular |
| 5 APK via ADB/one-click | Sim | Isento da verificação de desenvolvedor (FAQ oficial). Confirmar onde o Godot gera a debug keystore |
| 6 Web em `localhost` | Sim | Usar o "Run in Browser"/servidor do próprio editor, porque `file://` não funciona |
| 7 Docker + `supabase start` | Sim, com pré-requisitos | Virtualização ativa na BIOS, WSL2 e **reinício**. Licença do Docker Desktop aceita pelo usuário. O Scoop provavelmente não está instalado: preferir o binário oficial de `supabase/cli` (GitHub Releases). `supabase start` exige `supabase init` antes, numa pasta de trabalho; incluir no critério |
| 8 `ENVIRONMENT.md` | Sim | Incluir as versões de Docker, Supabase CLI, build-tools e platforms realmente usadas |

A ação "criar organização dedicada" listada no M0 **não deve** ser tratada como critério nem como pré-requisito (ver R-M3).

## Condições para seguir

1. **Módulo 0:** pode começar agora, com os ajustes da tabela acima.
2. **Antes do Módulo 1:** resolver R-M3 (status da organização e fallback de publicação).
3. **Antes do Módulo 8c:** R-M1, R-M4, R-M5 e R-B3 refletidos no SECURITY e no TESTING.
4. **Antes do Módulo 9a:** decisão do usuário sobre R-M2 (e-mail real ou identificador sintético).
5. **Antes do Módulo 9b:** A3 concluído (texto oficial do ECA Digital e do Decreto 12.880/2026) e B5 (retenção) respondido.
