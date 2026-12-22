# Algoritmia

RPG 2D épico, com mapa explorável, para ensinar **lógica de programação** e o básico de **Python** (MVP), e depois de **C#** e **Kotlin**, a estudantes de TI (pt-BR, 13+).
O jogador explora uma vila e regiões, conversa com NPCs e resolve desafios de código (sem executar código real) para abrir portas, vencer inimigos e consertar máquinas. O progresso fica salvo na nuvem e há um ranking opcional (opt-in).

- **Canal principal:** **Web/PWA** em todas as plataformas (Chrome no Android, Safari no iPhone), hospedado no GitHub Pages.
- **APK Android:** secundário, só para testes do desenvolvedor via ADB.
- **Motor:** Godot 4.8 (GDScript) · **Backend:** Supabase Free.
- **Orçamento:** R$ 0. Sem cartão de crédito, sem lojas de apps, sem serviços pagos por uso.
- **Repositório público:** nunca commitar segredos, keystores, `.env`, dumps ou backups do banco (ver `docs/SECURITY.md`).
- **Status:** 🟡 **PLANEJAMENTO (revisão 2, pós-auditoria)**. Ainda não há código de aplicação.

## Documentos

| Documento | Conteúdo |
|---|---|
| [docs/PROJECT_OVERVIEW.md](docs/PROJECT_OVERVIEW.md) | Visão geral, conceito, escopo MVP x futuro, pendências |
| [docs/REQUIREMENTS.md](docs/REQUIREMENTS.md) | Requisitos funcionais (RF-xx) e não funcionais (RNF-xx) |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Tecnologia, backend, pastas, modelo de dados, fluxograma, custos, riscos |
| [docs/DECISIONS.md](docs/DECISIONS.md) | Decisões no formato ADR e divergências com a auditoria |
| [docs/ROADMAP.md](docs/ROADMAP.md) | Módulos de implementação com critérios de aprovação |
| [docs/TESTING.md](docs/TESTING.md) | Plano de testes |
| [docs/SECURITY.md](docs/SECURITY.md) | Segurança, anti-trapaça, LGPD e ECA Digital |
| [docs/AUDIT_PLANNING.md](docs/AUDIT_PLANNING.md) | Relatório do Auditor sobre o planejamento (somente leitura) |

Contato do projeto (política de privacidade): suportealgoritmia@gmail.com

## Licença
- **Código:** MIT — [LICENSE](LICENSE).
- **Conteúdo** (história, desafios, documentação, arte própria): CC BY 4.0 — [LICENSE-CONTENT.md](LICENSE-CONTENT.md).
- **Terceiros** (Kenney CC0, GUT MIT): [game/assets/LICENSES.md](game/assets/LICENSES.md).
