#!/usr/bin/env bash
set -euo pipefail

VAULT_PATH="/Users/antonabyzov/Projects/Obsidian/personal-docs"
WIKI_PATH="$VAULT_PATH/wiki"
RAW_PATH="$VAULT_PATH/raw"

RED='\033[0;31m'
YELLOW='\033[0;33m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

WARNINGS=0
ERRORS=0

warn() { ((WARNINGS++)); echo -e "${YELLOW}WARN${NC}  $1"; }
error() { ((ERRORS++)); echo -e "${RED}ERROR${NC} $1"; }
ok() { echo -e "${GREEN}OK${NC}    $1"; }
info() { echo -e "${CYAN}INFO${NC}  $1"; }

echo -e "${BOLD}=== LLM Wiki Lint ===${NC}"
echo "Vault: $VAULT_PATH"
echo "Date:  $(date '+%Y-%m-%d %H:%M')"
echo ""

# ── Check vault exists ──
if [ ! -d "$WIKI_PATH" ]; then
    error "Wiki directory not found at $WIKI_PATH"
    exit 1
fi

# ── 1. Frontmatter check ──
echo -e "${BOLD}--- Frontmatter ---${NC}"
missing_fm=0
missing_type=0
missing_status=0
wiki_files=$(find "$WIKI_PATH" -name "*.md" -not -name "log.md" -not -name "log-archive-*" -not -name "index.md")
total_wiki=$(echo "$wiki_files" | grep -c . || true)

while IFS= read -r f; do
    [ -z "$f" ] && continue
    # Check for frontmatter delimiters
    first_line=$(head -1 "$f" 2>/dev/null || true)
    if [ "$first_line" != "---" ]; then
        ((missing_fm++))
        warn "Missing frontmatter: ${f#$VAULT_PATH/}"
        continue
    fi

    # Extract frontmatter block (between first two --- lines)
    fm=$(awk '/^---$/{n++; next} n==1{print} n>=2{exit}' "$f" 2>/dev/null)

    if ! echo "$fm" | grep -q "^type:"; then
        ((missing_type++))
        warn "Missing 'type' field: ${f#$VAULT_PATH/}"
    fi

    if ! echo "$fm" | grep -q "^status:"; then
        ((missing_status++))
        warn "Missing 'status' field: ${f#$VAULT_PATH/}"
    fi
done <<< "$wiki_files"

if [ "$missing_fm" -eq 0 ] && [ "$missing_type" -eq 0 ] && [ "$missing_status" -eq 0 ]; then
    ok "All $total_wiki wiki pages have valid frontmatter"
else
    info "$missing_fm missing frontmatter, $missing_type missing type, $missing_status missing status"
fi
echo ""

# ── 2. Stubs older than 14 days ──
echo -e "${BOLD}--- Stale Stubs ---${NC}"
stale_stubs=0
fourteen_days_ago=$(date -v-14d '+%Y-%m-%d' 2>/dev/null || date -d '14 days ago' '+%Y-%m-%d' 2>/dev/null || echo "2000-01-01")

while IFS= read -r f; do
    [ -z "$f" ] && continue
    status=$(awk '/^---$/{n++; next} n==1 && /^status:/{sub(/^status: */, ""); print; exit}' "$f" 2>/dev/null)
    created=$(awk '/^---$/{n++; next} n==1 && /^created:/{sub(/^created: */, ""); print; exit}' "$f" 2>/dev/null)

    if [ "$status" = "stub" ] && [ -n "$created" ]; then
        if [[ "$created" < "$fourteen_days_ago" ]]; then
            ((stale_stubs++))
            warn "Stale stub (created $created): ${f#$VAULT_PATH/}"
        fi
    fi
done <<< "$wiki_files"

if [ "$stale_stubs" -eq 0 ]; then
    ok "No stale stubs (older than 14 days)"
fi
echo ""

# ── 3. Broken wikilinks ──
echo -e "${BOLD}--- Broken Wikilinks ---${NC}"
broken_links=0

slug_file=$(mktemp)
links_file=$(mktemp)
targets_file=$(mktemp)
broken_file=$(mktemp)
trap "rm -f '$slug_file' '$links_file' '$targets_file' '$broken_file'" EXIT

# Build sorted list of all vault page names (fast sed pipeline)
find "$VAULT_PATH" -name "*.md" -not -path "*/.obsidian/*" 2>/dev/null \
    | sed 's|.*/||; s|\.md$||' \
    | tr '[:upper:]' '[:lower:]' | sort -u > "$slug_file"

# Extract all wikilinks from wiki files with source info (single pass per file)
while IFS= read -r f; do
    [ -z "$f" ] && continue
    relpath="${f#$VAULT_PATH/}"
    awk -v rp="$relpath" '
        /^---$/ { n++; next }
        n >= 2 {
            while (match($0, /\[\[[^]|]+/)) {
                link = substr($0, RSTART+2, RLENGTH-2)
                # Strip path and anchor
                target = link
                gsub(/.*\//, "", target)
                gsub(/#.*/, "", target)
                print tolower(target) "\t" link "\t" rp
                $0 = substr($0, RSTART+RLENGTH)
            }
        }
    ' "$f" 2>/dev/null
done <<< "$wiki_files" > "$links_file"

# Get unique targets and find which are broken via comm
cut -f1 "$links_file" | sort -u > "$targets_file"
broken_targets=$(comm -23 "$targets_file" "$slug_file")

if [ -z "$broken_targets" ]; then
    ok "No broken wikilinks found"
else
    # Put broken targets in a file for awk lookup
    echo "$broken_targets" > "$broken_file"
    # Report broken links with source file context
    shown=0
    broken_links=$(awk -F'\t' '
        NR==FNR { bad[$1]=1; next }
        $1 in bad { print $2 "\t" $3 }
    ' "$broken_file" "$links_file")
    total_broken=$(echo "$broken_links" | grep -c . 2>/dev/null || echo "0")
    echo "$broken_links" | head -20 | while IFS=$'\t' read -r link relpath; do
        [ -z "$link" ] && continue
        warn "Broken link [[$link]] in $relpath"
    done
    if [ "$total_broken" -gt 20 ]; then
        info "...and $((total_broken - 20)) more broken links (showing first 20)"
    fi
fi
echo ""

# ── 4. Orphan pages (zero inbound links) ──
echo -e "${BOLD}--- Orphan Pages ---${NC}"
orphans=0

# Build index of all referenced slugs across wiki (fast single pass)
referenced_file=$(mktemp)
grep -rohE '\[\[[^]|]+' "$WIKI_PATH" 2>/dev/null | sed 's/\[\[//' | sed 's|.*/||' | sed 's/#.*//' | tr '[:upper:]' '[:lower:]' | sort -u > "$referenced_file"

while IFS= read -r f; do
    [ -z "$f" ] && continue
    slug=$(basename "$f" .md)
    slug_lower=$(echo "$slug" | tr '[:upper:]' '[:lower:]')
    if ! grep -qx "$slug_lower" "$referenced_file" 2>/dev/null; then
        # Also check index.md content directly
        if ! grep -qi "$slug" "$WIKI_PATH/index.md" 2>/dev/null; then
            ((orphans++))
            if [ "$orphans" -le 15 ]; then
                warn "Orphan page (zero inbound links): ${f#$VAULT_PATH/}"
            fi
        fi
    fi
done <<< "$wiki_files"
rm -f "$referenced_file"

if [ "$orphans" -eq 0 ]; then
    ok "No orphan pages"
elif [ "$orphans" -gt 15 ]; then
    info "...and $((orphans - 15)) more orphans (showing first 15)"
fi
echo ""

# ── 5. Stale pages (updated > 90 days ago, not stable) ──
echo -e "${BOLD}--- Stale Pages ---${NC}"
stale_pages=0
ninety_days_ago=$(date -v-90d '+%Y-%m-%d' 2>/dev/null || date -d '90 days ago' '+%Y-%m-%d' 2>/dev/null || echo "2000-01-01")

while IFS= read -r f; do
    [ -z "$f" ] && continue
    status=$(awk '/^---$/{n++; next} n==1 && /^status:/{sub(/^status: */, ""); print; exit}' "$f" 2>/dev/null)
    updated=$(awk '/^---$/{n++; next} n==1 && /^updated:/{sub(/^updated: */, ""); print; exit}' "$f" 2>/dev/null)

    if [ "$status" != "stable" ] && [ -n "$updated" ]; then
        if [[ "$updated" < "$ninety_days_ago" ]]; then
            ((stale_pages++))
            if [ "$stale_pages" -le 10 ]; then
                warn "Stale page (updated $updated, status: $status): ${f#$VAULT_PATH/}"
            fi
        fi
    fi
done <<< "$wiki_files"

if [ "$stale_pages" -eq 0 ]; then
    ok "No stale pages"
elif [ "$stale_pages" -gt 10 ]; then
    info "...and $((stale_pages - 10)) more stale pages (showing first 10)"
fi
echo ""

# ── 6. Inbox backlog ──
echo -e "${BOLD}--- Inbox Backlog ---${NC}"
inbox_count=$(find "$RAW_PATH/inbox" -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
if [ "$inbox_count" -gt 20 ]; then
    warn "Inbox backlog: $inbox_count files waiting for ingest (threshold: 20)"
elif [ "$inbox_count" -gt 0 ]; then
    info "Inbox has $inbox_count files pending ingest"
else
    ok "Inbox is empty"
fi
echo ""

# ── 7. Log size ──
echo -e "${BOLD}--- Log Size ---${NC}"
if [ -f "$WIKI_PATH/log.md" ]; then
    log_lines=$(wc -l < "$WIKI_PATH/log.md" | tr -d ' ')
    if [ "$log_lines" -gt 1200 ]; then
        warn "log.md has $log_lines lines (threshold: 1200, archive at 1500)"
    else
        ok "log.md has $log_lines lines"
    fi
else
    info "No log.md found"
fi
echo ""

# ── 8. Credential leak scan ──
echo -e "${BOLD}--- Credential Leak Scan ---${NC}"
leak_patterns='(ghp_[a-zA-Z0-9]{36}|sk-[a-zA-Z0-9]{32,}|AKIA[0-9A-Z]{16}|password\s*[:=]\s*["\x27][^\s]+|token\s*[:=]\s*["\x27][^\s]+)'
leaks=$(grep -rEn "$leak_patterns" "$WIKI_PATH" 2>/dev/null | grep -v "CLAUDE.md" | grep -v "lint" | head -10 || true)
if [ -n "$leaks" ]; then
    error "Potential credential leaks in wiki:"
    echo "$leaks" | while IFS= read -r line; do
        error "  $line"
    done
else
    ok "No credential patterns detected in wiki"
fi
echo ""

# ── 9. Index freshness ──
echo -e "${BOLD}--- Index Freshness ---${NC}"
if [ -f "$WIKI_PATH/index.md" ]; then
    index_mod=$(stat -f '%Sm' -t '%Y-%m-%d' "$WIKI_PATH/index.md" 2>/dev/null || stat -c '%y' "$WIKI_PATH/index.md" 2>/dev/null | cut -d' ' -f1)
    latest_wiki=$(find "$WIKI_PATH" -name "*.md" -not -name "index.md" -not -name "log.md" -newer "$WIKI_PATH/index.md" 2>/dev/null | wc -l | tr -d ' ')
    if [ "$latest_wiki" -gt 5 ]; then
        warn "Index may be stale: $latest_wiki wiki files modified after index.md (last updated: $index_mod)"
    else
        ok "Index appears current (last updated: $index_mod)"
    fi
else
    warn "No index.md found"
fi
echo ""

# ── 10. Duplicate detection (similar entity/concept names) ──
echo -e "${BOLD}--- Duplicate Detection ---${NC}"
dupes=0
for dir in entities concepts; do
    if [ -d "$WIKI_PATH/$dir" ]; then
        # Find files with very similar names (differ by only a suffix like -1, -2, etc.)
        ls "$WIKI_PATH/$dir/" 2>/dev/null | sed 's/\.md$//' | sort | uniq -d | while IFS= read -r dup; do
            [ -z "$dup" ] && continue
            ((dupes++))
            warn "Exact duplicate filename in $dir/: $dup"
        done
    fi
done
if [ "$dupes" -eq 0 ]; then
    ok "No duplicate filenames detected"
fi
echo ""

# ── Summary ──
echo -e "${BOLD}=== Summary ===${NC}"
echo -e "Warnings: ${YELLOW}$WARNINGS${NC}"
echo -e "Errors:   ${RED}$ERRORS${NC}"
total=$((WARNINGS + ERRORS))
if [ "$total" -eq 0 ]; then
    echo -e "${GREEN}Wiki is clean.${NC}"
else
    echo -e "Total issues: $total"
fi
exit $((ERRORS > 0 ? 1 : 0))
