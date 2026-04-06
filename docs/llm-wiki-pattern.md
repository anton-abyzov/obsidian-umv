# LLM Wiki Pattern

> Reference document. Based on Andrej Karpathy's gist on LLM knowledge bases
> (https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f) and the
> Nate Herk walkthrough on implementing it with Obsidian + Claude Code.

## Core Idea

Use an LLM to build and maintain personal knowledge bases using nothing but markdown files. No vector databases, no embedding models, no complex infrastructure. Just folders of well-organized markdown and an LLM that acts as librarian.

The LLM reads raw source documents, distills them into structured wiki pages with proper frontmatter and cross-references, and maintains the entire knowledge graph through wikilinks. When you query the wiki, the LLM searches indexes and follows links rather than using similarity search -- giving deeper understanding of relationships.

## Architecture

### Three Layers

1. **Raw Sources** -- Immutable input. PDFs, articles, notes, transcripts, clippings. The LLM reads but never modifies. Organized by domain.

2. **Wiki** -- LLM-generated and LLM-maintained knowledge layer. Contains:
   - Entity pages (people, companies, teams, places, products)
   - Concept pages (technologies, methodologies, patterns)
   - Source summaries (distilled versions of raw documents)
   - Synthesis pages (comparisons, decisions, multi-source analyses)
   - Maps of Content (thematic navigation indexes)
   - Master index with Dataview queries
   - Append-only activity log

3. **Schema** (CLAUDE.md) -- Rules governing how the LLM operates. Defines page types, required fields, naming conventions, workflows.

### Folder Structure

```
vault/
  CLAUDE.md               # schema rules
  raw/
    inbox/                # unsorted new files
    projects/             # active work
    areas/                # ongoing responsibilities
    resources/            # reference materials
    archive/              # completed/inactive
    assets/               # images, attachments
  wiki/
    index.md              # master catalog
    log.md                # activity log
    entities/             # people, companies, etc.
    concepts/             # technologies, patterns
    sources/              # summaries of raw files
    synthesis/            # multi-source analyses
    maps/                 # thematic navigation
```

## Operations

### Ingest

The primary operation. Drop a file into `raw/inbox/`, tell the LLM to ingest it.

1. LLM reads and triages the file
2. Creates a source summary in `wiki/sources/`
3. Creates or updates entity and concept pages (stubs for new ones)
4. Files the original to its correct location in `raw/`
5. Adds cross-references between related wiki pages
6. Logs every mutation

One raw file can generate 5-25 wiki pages depending on density. A batch of 36 YouTube transcripts took about 14 minutes.

### Query

Ask the LLM a question about the knowledge base.

1. Searches wiki first (filenames, tags, full-text)
2. Falls back to raw sources if needed
3. Cites wiki paths in answers
4. Creates stubs for any raw sources lacking wiki representation

### Lint

Health checks on the wiki structure:

- Orphan pages (zero inbound links)
- Stale stubs (not promoted past stub status for 14+ days)
- Missing frontmatter fields
- Broken wikilinks
- Stale pages (not updated in 90+ days)
- Inbox backlog
- Index freshness
- Credential leaks
- Log size (archive when large)

## Wiki Page Format

Every wiki page has YAML frontmatter:

```yaml
---
type: entity          # entity | concept | source | synthesis | map
title: "Page Title"
created: 2026-04-05
updated: 2026-04-05
tags: [tag1, tag2]
status: draft         # stub | draft | reviewed | stable
related:
  - "[[other-page]]"
entity-kind: company  # for entities only: person|company|team|place|product
domain: devops        # for concepts only
source-file: "raw/inbox/original.md"  # for sources only
source-type: article  # for sources only: note|article|conversation|screenshot|document
---
```

### Naming Conventions

- Entities: `entities/slugified-name.md` (e.g., `easychamp.md`)
- Concepts: `concepts/slugified-name.md` (e.g., `kubernetes.md`)
- Sources: `sources/YYYY-MM-DD-slugified-title.md`
- Synthesis: `synthesis/slugified-topic.md`
- Maps: `maps/slugified-topic.md`
- Slugs: lowercase, hyphens for spaces, no special chars, max 60 chars

## Why Not Traditional RAG?

| Aspect | LLM Wiki | Semantic Search RAG |
|--------|----------|-------------------|
| How it finds info | Reads indexes, follows links | Embedding similarity search |
| Understanding | Deep (relationship traversal) | Shallow (chunk similarity) |
| Infrastructure | Markdown files | Embedding model + vector DB + chunking |
| Cost | Token usage only | Ongoing compute and storage |
| Maintenance | Lint + add articles | Re-embed on content changes |
| Scale ceiling | ~1000s of pages | Millions of documents |

One user reported a 95% reduction in token usage after converting 383 scattered files and 100+ meeting transcripts into a wiki structure.

The key insight: at personal knowledge base scale, the LLM can read indexes and follow links more effectively than similarity search. The structured relationships give it better understanding than raw chunk retrieval.

## Usage with Obsidian

Obsidian serves as the frontend. It renders markdown, visualizes the knowledge graph, and provides navigation via wikilinks. The LLM (Claude Code) is the backend that maintains the wiki layer.

Useful Obsidian features:
- **Graph view** -- see relationships emerge as the LLM creates and links pages
- **Backlinks** -- follow references between entities, concepts, and sources
- **Dataview** -- query frontmatter across the wiki for structured views
- **Web Clipper** -- drop articles directly into `raw/inbox/` from the browser
- **Obsidian Sync** -- keep the vault synced across devices

## Customization

Karpathy intentionally left the pattern vague for customization. Common variations:

- **Flat vs structured wiki** -- some prefer no subfolders in wiki, just flat files. Others use entities/concepts/etc. Both work.
- **Hot cache** -- a small file (`wiki/hot.md`) with the most recent context, useful when the wiki is accessed by another project (e.g., an executive assistant).
- **Domain-specific schemas** -- YouTube transcript wiki vs personal second brain vs research wiki will have different entity types and tag taxonomies.
- **Multiple wikis** -- separate wikis for separate concerns (work, personal, research) that can reference each other.

## Key Constraints

1. No credentials in wiki. Ever. Route to secure folders.
2. Preserve original filenames in raw layer.
3. Max 1500 lines per wiki file (split if larger).
4. Frontmatter is mandatory for all wiki files.
5. Log every mutation (append-only log).
6. Wiki is LLM-maintained. User reads; LLM writes.
