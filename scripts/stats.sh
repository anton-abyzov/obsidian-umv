#!/usr/bin/env bash
set -euo pipefail

VAULT_PATH="/Users/antonabyzov/Projects/Obsidian/personal-docs"
WIKI_PATH="$VAULT_PATH/wiki"
RAW_PATH="$VAULT_PATH/raw"

BOLD='\033[1m'
CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m'

echo -e "${BOLD}=== LLM Wiki Stats ===${NC}"
echo "Vault: $VAULT_PATH"
echo "Date:  $(date '+%Y-%m-%d %H:%M')"
echo ""

if [ ! -d "$WIKI_PATH" ]; then
    echo "ERROR: Wiki directory not found at $WIKI_PATH"
    exit 1
fi

# ── Wiki Layer ──
echo -e "${BOLD}--- Wiki Layer ---${NC}"

entity_count=$(find "$WIKI_PATH/entities" -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
concept_count=$(find "$WIKI_PATH/concepts" -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
source_count=$(find "$WIKI_PATH/sources" -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
synthesis_count=$(find "$WIKI_PATH/synthesis" -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
map_count=$(find "$WIKI_PATH/maps" -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
total_wiki=$(find "$WIKI_PATH" -name "*.md" 2>/dev/null | wc -l | tr -d ' ')

printf "  ${CYAN}%-14s${NC} %s\n" "Entities:" "$entity_count"
printf "  ${CYAN}%-14s${NC} %s\n" "Concepts:" "$concept_count"
printf "  ${CYAN}%-14s${NC} %s\n" "Sources:" "$source_count"
printf "  ${CYAN}%-14s${NC} %s\n" "Synthesis:" "$synthesis_count"
printf "  ${CYAN}%-14s${NC} %s\n" "Maps:" "$map_count"
printf "  ${CYAN}%-14s${NC} %s\n" "Total wiki:" "$total_wiki"
echo ""

# ── Status Breakdown ──
echo -e "${BOLD}--- Status Breakdown ---${NC}"
wiki_files=$(find "$WIKI_PATH" -name "*.md" -not -name "log.md" -not -name "log-archive-*" -not -name "index.md")

stub_count=0
draft_count=0
reviewed_count=0
stable_count=0
no_status=0

while IFS= read -r f; do
    [ -z "$f" ] && continue
    # Extract status from frontmatter (between first two --- lines)
    status=$(awk '/^---$/{n++; next} n==1 && /^status:/{sub(/^status: */, ""); print; exit}' "$f" 2>/dev/null)
    case "$status" in
        stub) ((stub_count++)) ;;
        draft) ((draft_count++)) ;;
        reviewed) ((reviewed_count++)) ;;
        stable) ((stable_count++)) ;;
        *) ((no_status++)) ;;
    esac
done <<< "$wiki_files"

printf "  ${YELLOW}%-14s${NC} %s\n" "Stub:" "$stub_count"
printf "  ${CYAN}%-14s${NC} %s\n" "Draft:" "$draft_count"
printf "  ${GREEN}%-14s${NC} %s\n" "Reviewed:" "$reviewed_count"
printf "  ${GREEN}%-14s${NC} %s\n" "Stable:" "$stable_count"
if [ "$no_status" -gt 0 ]; then
    printf "  ${YELLOW}%-14s${NC} %s\n" "No status:" "$no_status"
fi
echo ""

# ── Raw Layer ──
echo -e "${BOLD}--- Raw Layer ---${NC}"

raw_total=$(find "$RAW_PATH" -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
inbox_count=$(find "$RAW_PATH/inbox" -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
projects_count=$(find "$RAW_PATH/projects" -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
areas_count=$(find "$RAW_PATH/areas" -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
resources_count=$(find "$RAW_PATH/resources" -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
archive_count=$(find "$RAW_PATH/archive" -name "*.md" 2>/dev/null | wc -l | tr -d ' ')

printf "  ${CYAN}%-14s${NC} %s\n" "Projects:" "$projects_count"
printf "  ${CYAN}%-14s${NC} %s\n" "Areas:" "$areas_count"
printf "  ${CYAN}%-14s${NC} %s\n" "Resources:" "$resources_count"
printf "  ${CYAN}%-14s${NC} %s\n" "Archive:" "$archive_count"
printf "  ${YELLOW}%-14s${NC} %s\n" "Inbox:" "$inbox_count"
printf "  ${CYAN}%-14s${NC} %s\n" "Total raw:" "$raw_total"
echo ""

# ── Overall ──
echo -e "${BOLD}--- Overall ---${NC}"

vault_total=$(find "$VAULT_PATH" -name "*.md" -not -path "*/.obsidian/*" 2>/dev/null | wc -l | tr -d ' ')
vault_size=$(du -sh "$VAULT_PATH" 2>/dev/null | cut -f1)

printf "  ${CYAN}%-14s${NC} %s\n" "Total .md:" "$vault_total"
printf "  ${CYAN}%-14s${NC} %s\n" "Vault size:" "$vault_size"
echo ""

# ── Log Activity ──
echo -e "${BOLD}--- Log Activity ---${NC}"
if [ -f "$WIKI_PATH/log.md" ]; then
    log_lines=$(wc -l < "$WIKI_PATH/log.md" | tr -d ' ')
    printf "  ${CYAN}%-14s${NC} %s\n" "Log lines:" "$log_lines"

    # Count entries by prefix
    creates=$(grep -c "+page" "$WIKI_PATH/log.md" 2>/dev/null || echo "0")
    updates=$(grep -c "~page" "$WIKI_PATH/log.md" 2>/dev/null || echo "0")
    ingests=$(grep -c ">ingest" "$WIKI_PATH/log.md" 2>/dev/null || echo "0")
    queries=$(grep -c "?query" "$WIKI_PATH/log.md" 2>/dev/null || echo "0")
    lints=$(grep -c "!lint" "$WIKI_PATH/log.md" 2>/dev/null || echo "0")
    links=$(grep -c "@link" "$WIKI_PATH/log.md" 2>/dev/null || echo "0")

    printf "  ${CYAN}%-14s${NC} %s\n" "  +page:" "$creates"
    printf "  ${CYAN}%-14s${NC} %s\n" "  ~page:" "$updates"
    printf "  ${CYAN}%-14s${NC} %s\n" "  >ingest:" "$ingests"
    printf "  ${CYAN}%-14s${NC} %s\n" "  ?query:" "$queries"
    printf "  ${CYAN}%-14s${NC} %s\n" "  !lint:" "$lints"
    printf "  ${CYAN}%-14s${NC} %s\n" "  @link:" "$links"

    # Last activity
    last_entry=$(grep -E "^[0-9]{4}-" "$WIKI_PATH/log.md" 2>/dev/null | tail -1)
    if [ -n "$last_entry" ]; then
        printf "  ${CYAN}%-14s${NC} %s\n" "Last entry:" "$last_entry"
    fi
else
    echo "  No log.md found"
fi
echo ""

# ── Wikilink Density ──
echo -e "${BOLD}--- Wikilink Density ---${NC}"
total_links=$(grep -roh '\[\[[^]]*\]\]' "$WIKI_PATH" 2>/dev/null | wc -l | tr -d ' ')
if [ "$total_wiki" -gt 0 ]; then
    avg_links=$((total_links / total_wiki))
    printf "  ${CYAN}%-14s${NC} %s\n" "Total links:" "$total_links"
    printf "  ${CYAN}%-14s${NC} %s per page\n" "Avg density:" "$avg_links"
else
    echo "  No wiki pages to analyze"
fi
echo ""

# ── Top Entity Kinds ──
echo -e "${BOLD}--- Entity Kinds ---${NC}"
if [ -d "$WIKI_PATH/entities" ]; then
    grep -rh "^entity-kind:" "$WIKI_PATH/entities/" 2>/dev/null | sed 's/entity-kind: *//' | sort | uniq -c | sort -rn | while IFS= read -r line; do
        count=$(echo "$line" | awk '{print $1}')
        kind=$(echo "$line" | awk '{$1=""; print $0}' | sed 's/^ //')
        printf "  ${CYAN}%-14s${NC} %s\n" "$kind:" "$count"
    done
fi
echo ""

# ── Top Concept Domains ──
echo -e "${BOLD}--- Concept Domains ---${NC}"
if [ -d "$WIKI_PATH/concepts" ]; then
    grep -rh "^domain:" "$WIKI_PATH/concepts/" 2>/dev/null | sed 's/domain: *//' | sort | uniq -c | sort -rn | head -10 | while IFS= read -r line; do
        count=$(echo "$line" | awk '{print $1}')
        domain=$(echo "$line" | awk '{$1=""; print $0}' | sed 's/^ //')
        printf "  ${CYAN}%-14s${NC} %s\n" "$domain:" "$count"
    done
fi
