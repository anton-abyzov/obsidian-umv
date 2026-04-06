# obsidian-umv

Tooling, schema, and documentation for an LLM Wiki system that operates on an Obsidian vault.

The vault itself is **not** in this repo (it uses Obsidian Sync). This repo contains the schema template, maintenance scripts, and reference documentation.

## What is an LLM Wiki?

An LLM Wiki is a pattern for building personal knowledge bases where an LLM acts as a tireless librarian. Instead of fancy RAG pipelines, vector databases, or embedding models, you give a well-organized folder of markdown files to an LLM and let it maintain structured knowledge on your behalf.

The idea originates from [Andrej Karpathy's gist](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f) on using LLMs to build personal knowledge bases. The core insight: at the scale of a personal wiki (hundreds to low thousands of pages), an LLM can read indexes, follow links, and maintain structure more effectively than similarity-based retrieval -- and the infrastructure is literally just files.

## Three Layers

```
┌─────────────────────────────────────────────┐
│  CLAUDE.md (schema)                         │
│  Rules the LLM follows for all operations   │
├─────────────────────────────────────────────┤
│  wiki/                                      │
│  LLM-generated knowledge layer              │
│  entities, concepts, sources, synthesis,    │
│  maps, index, log                           │
├─────────────────────────────────────────────┤
│  raw/                                       │
│  Immutable source files                     │
│  Organized by life domain (PARA method)     │
│  LLM reads but never modifies               │
└─────────────────────────────────────────────┘
```

### Raw Sources (`raw/`)

Immutable input layer. Organized by domain: projects, areas, resources, archive, inbox. The LLM reads these but never modifies them. New files land in `raw/inbox/` for ingestion.

### Wiki (`wiki/`)

LLM-generated and LLM-maintained knowledge layer. Contains:

- **entities/** -- people, companies, teams, places, products
- **concepts/** -- technologies, methodologies, patterns
- **sources/** -- summaries of ingested raw files
- **synthesis/** -- comparisons, decisions, multi-source analyses
- **maps/** -- Maps of Content linking related pages by theme
- **index.md** -- master catalog with Dataview queries
- **log.md** -- append-only activity log

Every file has YAML frontmatter with required fields per type. The LLM maintains all cross-references via `[[wikilinks]]`.

### Schema (`CLAUDE.md`)

The rules file that governs how the LLM operates on the wiki. Defines page types, required frontmatter, naming conventions, ingest/query/lint workflows, and constraints. Lives in the vault root. A template copy is in this repo at `schema/CLAUDE.md`.

## Operations

### Ingest

Drop a file into `raw/inbox/`. Tell the LLM to ingest it. It will:

1. Read and triage the file
2. Create a source summary in `wiki/sources/`
3. Create or update entity and concept pages
4. File the original to its correct PARA location
5. Log every mutation to `wiki/log.md`
6. Cross-reference related wiki pages

### Query

Ask the LLM a question. It searches `wiki/` first (filenames, tags, full-text), falls back to raw sources if needed, and cites wiki paths in answers. If raw sources lack wiki representation, it creates stubs.

### Lint

Run health checks on the wiki:

- Orphan pages (zero inbound links)
- Stale stubs (older than 14 days)
- Missing frontmatter fields
- Broken wikilinks
- Stale pages (not updated in 90+ days)
- Inbox backlog
- Credential leaks
- Index freshness

Use `scripts/lint.sh` to run these checks automatically.

## How It Works with Obsidian

Obsidian is the frontend. It renders the markdown, visualizes the graph of relationships, and provides navigation via wikilinks. The LLM (Claude Code) is the backend that reads, writes, and maintains the wiki layer.

The vault syncs via Obsidian Sync. Claude Code operates on the local copy. You see changes in real time in Obsidian's graph view as the LLM creates and links pages.

## Setup

1. Clone this repo (for scripts and schema reference):
   ```bash
   git clone https://github.com/antonoly/obsidian-umv.git
   ```

2. The Obsidian vault lives at:
   ```
   ~/Projects/Obsidian/personal-docs/
   ```

3. Run stats to see the current state:
   ```bash
   ./scripts/stats.sh
   ```

4. Run lint to check wiki health:
   ```bash
   ./scripts/lint.sh
   ```

5. The schema template is at `schema/CLAUDE.md`. The live version is in the vault root.

## Repository Structure

```
obsidian-umv/
├── README.md                     # This file
├── schema/
│   └── CLAUDE.md                 # Template schema (reference copy)
├── scripts/
│   ├── lint.sh                   # Wiki lint checks
│   └── stats.sh                  # Wiki statistics
├── docs/
│   └── llm-wiki-pattern.md      # Full LLM Wiki idea document
├── .gitignore
└── LICENSE
```

## LLM Wiki vs Traditional RAG

| Aspect | LLM Wiki | Semantic Search RAG |
|--------|----------|-------------------|
| How it finds info | Reads indexes, follows links | Embedding similarity search |
| Infrastructure | Markdown files | Embedding model + vector DB + chunking pipeline |
| Cost | Token usage only | Ongoing compute and storage |
| Maintenance | Run lint, add articles | Re-embed when content changes |
| Understanding | Deep (follows relationships) | Shallow (chunk similarity) |
| Scale ceiling | Hundreds to low thousands of pages | Millions of documents |

For personal knowledge bases, the wiki pattern wins on simplicity, cost, and depth of understanding. Traditional RAG is better when you need to scale to enterprise-level document volumes.

## License

MIT
