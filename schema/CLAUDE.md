---

# Claude Code Instructions for LLM Wiki Vault

**Last Updated:** YYYY-MM-DD
**Vault Type:** LLM Wiki second brain (Obsidian)
**Total Files:** ~X markdown files
**Organization Method:** LLM Wiki (raw sources -> wiki layer -> schema)

---

## Purpose

This vault is an LLM Wiki -- a persistent, compounding knowledge base maintained by LLMs. The three-layer architecture:

- **raw/** -- Immutable source files. The LLM reads but never modifies. Organized by life domain.
- **wiki/** -- LLM-generated knowledge layer. Entities, concepts, source summaries, synthesis, maps. The LLM owns this entirely.
- **CLAUDE.md** -- Schema rules (this file). Governs how the LLM maintains the wiki.

---

## Raw Source Categories

Customize these to match your life domains:

**raw/projects/** -- Active work with defined endpoints

**raw/areas/** -- Ongoing responsibilities

**raw/resources/** -- Reference materials

**raw/archive/** -- Completed/inactive items

**raw/inbox/** -- Unsorted incoming files (to be ingested via wiki workflow)

**raw/assets/** -- Images, diagrams, attachments

---

## LLM Wiki Layer

### Overview

All original files live in `raw/` (immutable source layer). The LLM builds and maintains `wiki/` (knowledge layer) with distilled, structured, Dataview-queryable pages.

**Three layers:**
- **Raw sources** (`raw/`) -- immutable input. LLM reads but never modifies.
- **Wiki** (`wiki/`) -- LLM-generated and LLM-maintained. Entities, concepts, source summaries, synthesis, maps.
- **Schema** (this CLAUDE.md section) -- rules the LLM follows for wiki operations.

### Wiki Folder Structure

```
wiki/
  index.md              # master catalog with Dataview queries
  log.md                # append-only activity log
  entities/             # people, companies, teams, places, products
  concepts/             # technologies, methodologies, patterns
  sources/              # summaries of ingested raw files
  synthesis/            # comparisons, decisions, multi-source analyses
  maps/                 # Maps of Content linking related pages by theme
raw/
  inbox/                # unsorted new files land here
  processing/           # files currently being ingested (temp)
```

### Page Types and Required Frontmatter

Every file in `wiki/` MUST have YAML frontmatter.

**All types (required):** `type`, `title`, `created`, `updated`, `tags`, `status`, `related`

| Type | Extra Required Fields | Folder |
|------|----------------------|--------|
| entity | `entity-kind` (person\|company\|team\|place\|product), `para-refs` | entities/ |
| concept | `domain`, `para-refs` | concepts/ |
| source | `source-file`, `source-type` (note\|article\|conversation\|screenshot\|document), `ingested`, `summary` | sources/ |
| synthesis | `inputs`, `question` | synthesis/ |
| map | `scope` | maps/ |

**Status values:** `stub` | `draft` | `reviewed` | `stable`

**Optional fields:** `aliases` (for Obsidian resolution), `dates` (for entities with start/end dates), `used-at` (for concepts)

### Naming Conventions

- **Entities:** `entities/slugified-name.md` (e.g., `acme-corp.md`, `john-doe.md`)
- **Concepts:** `concepts/slugified-name.md` (e.g., `kafka.md`, `kubernetes.md`)
- **Sources:** `sources/YYYY-MM-DD-slugified-title.md`
- **Synthesis:** `synthesis/slugified-topic.md`
- **Maps:** `maps/slugified-topic.md`
- Slug rules: lowercase, hyphens for spaces, no special chars, max 60 chars

### Ingest Workflow (raw/inbox -> wiki)

When a new source file appears in `raw/inbox/`:

1. **Triage:** Read the file. If it contains credentials/secrets, route to appropriate folder. Do NOT create a wiki page for credentials.
2. **Create source page:** Write `wiki/sources/YYYY-MM-DD-slug.md` with full frontmatter and 3-10 line summary.
3. **Update/create entity and concept pages:** For each entity/concept mentioned -- update existing wiki page or create a stub (`status: stub`).
4. **File the original:** Move raw file from `raw/inbox/` to its correct location. Update `source-file` field.
5. **Log:** Append entries to `wiki/log.md` for every page created/updated.
6. **Index:** Update `wiki/index.md` if new categories were added.
7. **Cross-reference:** Add `[[wikilinks]]` between related wiki pages.

### Query Workflow

1. Search `wiki/` first (filename, tags, full-text grep).
2. If insufficient, search raw source folders.
3. Cite wiki paths in answers: "per [[wiki/entities/some-entity]]".
4. If raw sources were used without wiki representation, create stubs.
5. Log queries in log.md with `?query` prefix.

### Lint Workflow (run on demand)

| Check | What | Action |
|-------|------|--------|
| Orphans | Wiki pages with zero inbound links | Add to relevant maps |
| Stubs | Pages with `status: stub` older than 14 days | Promote or flag |
| Frontmatter | Missing required fields per type | Fix |
| Broken links | `[[wikilinks]]` pointing to nonexistent files | Create stubs or fix |
| Stale pages | `updated` > 90 days, status != stable | Flag for review |
| Duplicates | Overlapping aliases or similar titles | Merge |
| Inbox backlog | `raw/inbox/` has > 20 files | Flag for batch ingest |
| Index freshness | Stats in index.md vs actual page counts | Update |
| Log size | log.md > 1200 lines | Archive to log-archive-YYYY.md |
| Credential leak | Grep wiki/ for ghp_, sk-, password, token patterns | Remove, move to secure location |

### Log Format

```
YYYY-MM-DD HH:MM | PREFIX | target-page | details
```

| Prefix | Meaning |
|--------|---------|
| +page | Created new wiki page |
| ~page | Updated existing wiki page |
| >ingest | Ingested raw file into source summary |
| ^promote | Promoted stub to draft/reviewed/stable |
| !lint | Lint finding or fix |
| ?query | Question answered using wiki |
| -page | Deprecated or removed page |
| @link | Added cross-reference between pages |

Log is append-only. Archive when approaching 1500 lines.

### Critical Wiki Constraints

1. **No credentials in wiki.** Ever. Route to secure folders.
2. **Preserve original filenames.** Wiki slugs can be normalized but raw files keep original names.
3. **Max 1500 lines per wiki file.** Split large pages into sub-pages.
4. **Frontmatter is mandatory.** No exceptions for files in `wiki/`.
5. **Log every mutation.** Every create, update, promote, or delete gets a log entry.
6. **Wiki is LLM-maintained.** The user reads it; the LLM writes and maintains it.

---

*This is a template. Customize the raw source categories, add domain-specific context (people, companies, locations), and adjust constraints to fit your vault.*
