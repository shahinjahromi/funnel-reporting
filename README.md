# AI Blueprint Template

Generic, reusable template for creating a new application's **specs repository** — the requirements-to-code pipeline powered by the shared `ai-development-tooling`.

## Quick Start

### Option A: Automated setup

```bash
./setup.sh \
  --app-name "My App" \
  --app-slug "my-app" \
  --app-identifier "my_app_main" \
  --app-repo-dir "my_app-main" \
  --specs-repo-dir "my-app-specs" \
  --impl-id "MYAPP_NODEJS_01"
```

### Option B: Manual setup

1. Copy this entire directory to `/media/psf/z-work-ai-enablement/projects/<your-app>-specs/`
2. Search-and-replace all `{PLACEHOLDER}` tokens (see table below)
3. Rename `02-implementation/01-implementations/__IMPL_ID__/` to your actual implementation ID
4. Copy `manifest-template.yaml` to your app repo at `manifests/requirements-manifest.yaml`
5. Fill in `.commands/codebase-context.yaml` with your project's structure

## Placeholders

| Placeholder | Example | Description |
|---|---|---|
| `{APP_NAME}` | `My App` | Human-readable application name |
| `{APP_SLUG}` | `my-app` | Kebab-case slug, used as `requirement_set_id` |
| `{APP_IDENTIFIER}` | `my_app_main` | Underscore identifier for manifests |
| `{APP_REPO_DIR}` | `my_app-main` | Application repo directory name |
| `{SPECS_REPO_DIR}` | `my-app-specs` | This specs repo directory name |
| `{IMPL_ID}` | `MYAPP_NODEJS_01` | Implementation ID (PROJECT_STACK_SEQ) |
| `{APP_SLUG_UPPER}` | `MYAPP` | Uppercase slug prefix for future impl IDs |
| `{DATE}` | `2026-03-11` | Current date (auto-filled by setup.sh) |

## Configuration Design

All project identity and paths are consolidated in **one file**: `.commands/config.yaml`.

- `config.yaml → identity` — `requirement_set_id`, `app_identifier`, `app_name` (single source of truth)
- `config.yaml → paths` — workspace, tooling, specs root, implementations root, mappings root
- `config.yaml → implementations` — per-implementation app repo linkage
- `_control.yaml` — only version management (`current_version`, `next_version`, `iteration_id`)

The implementation subdirectory layout (01-delta-current through 08-update-history) is a **fixed convention** documented in `ai-tooling-hints.yaml → specs_layout.implementation_subdirs`. No per-implementation manifest files are needed.

Implementation mappings (which implementations each requirement type applies to) are documented in `ai-tooling-hints.yaml → implementation_mapping` with examples.

## Tooling

All commands point to the shared tooling at:

```
/media/psf/z-work-ai-enablement/projects/ai-development-tooling-andrewq/ai-tooling.sh
```

This tooling is application-agnostic. The specs repo provides the application-specific context (requirements, config, codebase-context) while the tooling provides the pipeline logic.

## Directory Structure

```
<specs-repo>/
├── .commands/                           — Configuration and AI context
│   ├── config.yaml                      — Identity, paths, implementations (SINGLE config file)
│   ├── _commands.txt                    — Command reference (env vars + pipeline steps)
│   ├── explanation.txt                  — How the pipeline works (detailed guide)
│   ├── codebase-context.yaml            — Per-implementation project structure for AI
│   ├── ai-tooling-hints.yaml            — Layout conventions, mappings guide, gotchas, patterns
│   └── add-or-update-pending-requirement-prompt.txt — Prompt for adding requirements
├── .schemas/                            — JSON schemas validating requirement YAML
│   ├── functional_requirements.json
│   ├── non_functional_requirements.json
│   ├── technology_selection.json
│   ├── acceptance_criteria.json
│   ├── acceptance_tests.json
│   ├── requirement_change.json
│   ├── _ac_definition.json
│   └── contracts/
│       ├── data_and_api_contracts.json
│       ├── domain_model.json
│       ├── logical_database_schema.json
│       ├── physical_database_schema.json
│       └── ui_contracts.json
├── .cursor/                             — Cursor IDE agent configuration
│   ├── agent-config.yaml
│   └── rules/000-planning-memory-history.mdc
├── 01-requirements/
│   ├── 01-pending-promotion/            — Staging area (empty YAML templates)
│   │   └── _control.yaml               — Version management only (iteration, current/next version)
│   ├── 02-diff/                         — Version-stamped diffs from promotion
│   └── 03-current/                      — Canonical requirements (source of truth)
│       ├── *.yaml                       — Grouped requirement files
│       ├── contract_specs/              — OpenAPI, GraphQL, domain model specs
│       └── merged/merged_requirements.yaml
├── 02-implementation/
│   ├── 00-prompts/                      — Shared prompts (implementation-agnostic)
│   │   ├── 01-prompt-diff.txt
│   │   ├── 02-prompt-plan.txt
│   │   ├── 03-prompt-execute.txt
│   │   ├── 04-prompt-extract-library-interfaces.txt
│   │   └── 05-prompt-fix.txt
│   ├── 01-implementations/{IMPL_ID}/   — Per-implementation artifacts (fixed layout)
│   │   ├── ai-app-hints.yaml            — Implementation-specific app hints
│   │   ├── 01-delta-current/            — structured-diff.yaml (work order)
│   │   ├── 02-delta-history/
│   │   ├── 03-ai-plan-current/
│   │   ├── 04-ai-plan-execution/
│   │   ├── 05-plan-execution-history/
│   │   ├── 06-extract-library-interfaces/
│   │   ├── 07-fix/
│   │   └── 08-update-history/
│   └── 02-implementation-mapping/       — Which implementations each req type applies to
│       ├── scope.yaml                   — Default file globs per implementation
│       └── <type>.yaml                  — Per-type mapping (see ai-hints for examples)
├── scripts/
│   └── ensure-specs-agent-config.sh     — Verify/create agent config files
├── update-history/                      — Tooling-level change history
├── notes/                               — Freeform project notes
├── manifest-template.yaml               — Template for app's requirements-manifest.yaml
├── readme-command-sequence.txt          — Quick command reference
├── readme-files.yaml                    — File layout documentation
├── setup.sh                             — Automated setup script
└── README.md                            — This file
```

## Pipeline Overview

1. **Add Requirement** — Describe a feature; AI writes structured YAML
2. **Promote** — Tooling validates and moves to canonical set
3. **Diff** — Compare current requirements vs app manifest
4. **Plan** — AI reads diff + code, produces implementation plan
5. **Execute** — AI implements code, updates manifest
6. **Fix** — AI fixes any startup errors (if needed)
7. **Verify** — E2E tests confirm acceptance criteria

See `.commands/explanation.txt` for the full detailed guide.
