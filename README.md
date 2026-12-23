# Algoritmia

RPG 2D de história, no estilo dos jogos de Game Boy (andar em grade nas 4 direções), para ensinar **lógica de programação** do zero a estudantes (pt-BR, 13+). Python, C# e Kotlin vêm depois.
O jogador viaja por 8 cidades, cada uma com um conceito, vence **duelos de lógica** contra rivais e guardiões, ganha Selos e termina montando os próprios programas. Mundo, personagens, arte e música são originais. Tudo fica salvo no próprio aparelho: sem conta e sem ranking na 1.0.

- **Canal principal:** **Web/PWA** em todas as plataformas (Chrome no Android, Safari no iPhone), hospedado no GitHub Pages.
- **APK Android:** secundário, só para testes do desenvolvedor via ADB.
- **Motor:** Godot 4.8 (GDScript) · **Backend:** nenhum na 1.0 (ADR-018).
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
