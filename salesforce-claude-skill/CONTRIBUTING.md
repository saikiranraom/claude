# Contributing to Salesforce Claude Skill

Thank you for your interest in improving this Salesforce Claude Skill! Contributions are welcome from developers, admins, architects, and Salesforce community members worldwide.

## How to Contribute

### Reporting Issues

- **Incorrect information**: If you find outdated limits, deprecated APIs, or factual errors, open an issue with the specific file, line, and correction.
- **Missing topics**: If a major Salesforce feature isn't covered, open a feature request describing the topic and why it matters.
- **Code bugs**: If an example doesn't compile or has logical errors, open an issue with the expected vs. actual behavior.

### Submitting Changes

1. **Fork** this repository
2. **Create a branch** from `main` with a descriptive name (e.g., `docs/add-platform-events`, `fix/apex-batch-example`)
3. **Make your changes** following the content standards below
4. **Test code examples** — all Apex, LWC, and SOQL should be valid and deployable
5. **Submit a Pull Request** with a clear description of what changed and why

### Content Standards

All documentation must follow these guidelines:

#### Writing Style
- Write in clear, concise English suitable for a global developer audience
- Use active voice and direct phrasing
- Explain the "why" behind concepts, not just the "what"
- Avoid jargon without first defining it

#### Code Examples
- All Apex code must compile against API v60.0+
- All LWC code must follow current LWC standards (no Aura syntax in LWC docs)
- Include comments in code explaining non-obvious logic
- Follow Salesforce-recommended naming conventions
- Every Apex class example should have a corresponding test class example
- All examples must enforce CRUD/FLS (no `without sharing` without explicit justification)

#### Documentation Structure
- Use ATX-style headers (`#`, `##`, `###`)
- Include a table of contents for files longer than 200 lines
- Use fenced code blocks with language identifiers (```apex, ```javascript, ```xml, ```soql)
- Add `> **Warning:**` callouts for governor limits and common pitfalls
- Add `> **Best Practice:**` callouts for recommended patterns
- Add `> **Anti-Pattern:**` callouts for things to avoid

#### Version Awareness
- Note the API version when behavior is version-specific
- Mark deprecated features clearly with `[DEPRECATED]` prefix
- Reference the official Salesforce release notes for version-specific changes

### File Naming Conventions

| Location | Convention | Example |
|---|---|---|
| `docs/foundation/` | `NN-kebab-case-title.md` | `01-platform-architecture.md` |
| `docs/development/` | `topic-fundamentals.md` or `topic-best-practices.md` | `apex-fundamentals.md` |
| `docs/[section]/` | `kebab-case-title.md` | `integration-patterns.md` |
| `examples/apex/` | `PascalCase.cls` + `PascalCaseTest.cls` | `AccountService.cls` |
| `examples/lwc/` | `camelCase/` directory with component files | `dataTable/dataTable.js` |
| `reference/` | `kebab-case.md` | `limits-reference.md` |

### What Makes a Good PR

- **Focused**: One topic or fix per PR
- **Complete**: Updated all related sections (if you add a concept to foundation, add examples too)
- **Tested**: Code examples have been validated
- **Sourced**: Major claims reference official Salesforce documentation URLs

## Development Setup

To work on this repository locally:

```bash
# Clone your fork
git clone https://github.com/YOUR_USERNAME/salesforce-claude-skill.git
cd salesforce-claude-skill

# Create a branch
git checkout -b docs/your-topic

# Make changes, then commit
git add .
git commit -m "docs: add Platform Events documentation"

# Push and create a PR
git push origin docs/your-topic
```

## Code of Conduct

- Be respectful and constructive in all interactions
- Welcome newcomers and help them get started
- Focus feedback on content, not contributors
- Assume good intent

## Questions?

Open a Discussion thread for general questions about the project, Salesforce platform questions, or ideas for improvement.

Thank you for helping make Claude smarter about Salesforce!
