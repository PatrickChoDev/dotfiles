#!/usr/bin/env bash

# Common functions and variables for dotfiles installation
# This file should be sourced by install scripts

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Backup timestamp - shared across all backups in this session
if [ -z "$BACKUP_TIMESTAMP" ]; then
    BACKUP_TIMESTAMP=$(date +%Y%m%d_%H%M%S)
fi

# Print colored output functions
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Ask user for confirmation
ask_confirmation() {
    local prompt="$1"
    local response

    while true; do
        if ! read -r -p "$(echo -e "${YELLOW}[?]${NC}") $prompt [y/n]: " response; then
            # No input available (EOF) — treat as "no" so scripts never hang
            [ -n "$response" ] || echo ""
            return 1
        fi

        case "$response" in
            [Yy]* ) return 0;;
            [Nn]* ) return 1;;
            * ) echo "Please answer y or n.";;
        esac
    done
}

# Expand a leading ~ to $HOME
expand_home() {
    printf '%s\n' "${1/#\~/$HOME}"
}

# Parse a "source -> target" entry into LINK_SRC and LINK_TARGET (target expanded)
parse_link_entry() {
    LINK_SRC="$(echo "${1%% ->*}" | xargs)"
    LINK_TARGET="$(expand_home "$(echo "${1##*-> }" | xargs)")"
}

# Resolve a module-relative source into LINK_ABS_SRC ("." means the module dir)
resolve_link_source() {
    local module_dir="$1"
    local src="$2"

    if [ "$src" = "." ]; then
        LINK_ABS_SRC="$module_dir"
    else
        LINK_ABS_SRC="$module_dir/$src"
    fi
}

# Check if a path exists and handle conflicts
handle_conflict() {
    local target="$1"
    local source="$2"

    if [ -e "$target" ] || [ -L "$target" ]; then
        # Check if it's already a symlink pointing to our source
        if [ -L "$target" ] && [ "$(readlink "$target")" = "$source" ]; then
            print_info "Already linked: $target -> $source"
            return 0
        fi

        print_warning "Conflict detected: $target already exists"

        if ask_confirmation "Do you want to backup and replace it?"; then
            local backup="${target}.backup.${BACKUP_TIMESTAMP}"
            mv "$target" "$backup"
            print_success "Backed up to: $backup"
            return 0
        else
            print_info "Skipping: $target"
            return 1
        fi
    fi

    return 0
}

# Create a symlink with conflict handling
create_symlink() {
    local source="$1"
    local target="$2"

    if ! handle_conflict "$target" "$source"; then
        return 1
    fi

    # Create parent directory if it doesn't exist
    local target_dir="$(dirname "$target")"
    if [ ! -d "$target_dir" ]; then
        mkdir -p "$target_dir"
        print_info "Created directory: $target_dir"
    fi

    ln -sfn "$source" "$target"
    print_success "Linked: $target -> $source"
    return 0
}

# Load module metadata from links.sh
# Sets DESCRIPTION and LINKS in the calling scope
load_module_links() {
    local module_dir="$1"
    local links_file="$module_dir/links.sh"

    if [ ! -f "$links_file" ]; then
        print_error "No links.sh found in $module_dir"
        return 1
    fi

    DESCRIPTION=""
    LINKS=()
    source "$links_file"
}

# Install a module: read links.sh, init submodules, create all symlinks
install_module() {
    local module_dir="$1"

    # Derive DOTFILES_DIR if not already set (standalone execution)
    if [ -z "$DOTFILES_DIR" ]; then
        DOTFILES_DIR="$(dirname "$module_dir")"
    fi

    load_module_links "$module_dir" || return 1

    print_info "Installing ${DESCRIPTION}..."
    init_submodules "$module_dir"

    for entry in "${LINKS[@]}"; do
        local abs_src target
        parse_link_entry "$entry"
        resolve_link_source "$module_dir" "$LINK_SRC"
        abs_src="$LINK_ABS_SRC"
        target="$LINK_TARGET"

        # Skip if source doesn't exist (optional links)
        if [ ! -e "$abs_src" ]; then
            print_warning "Source not found, skipping: $abs_src"
            continue
        fi

        create_symlink "$abs_src" "$target"
    done

    print_success "${DESCRIPTION} installation completed!"
}

# Print the newest <target>.backup.<timestamp> path, or return 1
newest_backup() {
    local target="$1"
    local candidates=()
    local f

    for f in "$target".backup.*; do
        { [ -e "$f" ] || [ -L "$f" ]; } || continue
        candidates+=("$f")
    done

    [ ${#candidates[@]} -gt 0 ] || return 1
    printf '%s\n' "${candidates[@]}" | sort | tail -n 1
}

# Restore the newest backup for a target and delete the remaining backups
restore_backup() {
    local target="$1"
    local newest f
    local stale=()

    if ! newest="$(newest_backup "$target")"; then
        print_info "No backup to restore for: $target"
        return 0
    fi

    for f in "$target".backup.*; do
        { [ -e "$f" ] || [ -L "$f" ]; } || continue
        [ "$f" = "$newest" ] || stale+=("$f")
    done

    if mv "$newest" "$target"; then
        print_success "Restored backup: $target"
    else
        print_error "Failed to restore backup: $newest"
        return 1
    fi

    for f in "${stale[@]}"; do
        rm -rf "$f"
        print_info "Removed stale backup: $f"
    done

    return 0
}

# Remove empty parent dirs left behind, but only inside ~/.config
prune_empty_parents() {
    local path="$1"
    local dry_run="${DRY_RUN:-false}"
    local config_root="$HOME/.config"
    local dir

    dir="$(dirname "$path")"
    while [ "$dir" != "$config_root" ] && [ "$dir" != "$HOME" ] && [ "$dir" != "/" ]; do
        case "$dir" in
            "$config_root"/*) ;;
            *) return 0 ;;
        esac

        if [ ! -d "$dir" ]; then
            dir="$(dirname "$dir")"
            continue
        fi

        # Stop at the first non-empty directory (nothing above it is removable)
        if [ -n "$(ls -A "$dir" 2>/dev/null)" ]; then
            return 0
        fi

        if [ "$dry_run" = "true" ]; then
            print_info "[dry-run] Would remove empty dir: $dir"
        elif rmdir "$dir" 2>/dev/null; then
            print_info "Removed empty dir: $dir"
        else
            return 0
        fi

        dir="$(dirname "$dir")"
    done

    return 0
}

# Remove all symlinks declared in a module's links.sh
# Honors DRY_RUN and RESTORE_BACKUPS (defaults: false/true)
uninstall_module() {
    local module_dir="$1"
    local dry_run="${DRY_RUN:-false}"
    local restore="${RESTORE_BACKUPS:-true}"

    load_module_links "$module_dir" || return 1

    print_info "Uninstalling ${DESCRIPTION}..."

    local removed=0 skipped=0 failed=0
    local entry target abs_src link_dest newest

    for entry in "${LINKS[@]}"; do
        parse_link_entry "$entry"
        resolve_link_source "$module_dir" "$LINK_SRC"
        target="$LINK_TARGET"
        abs_src="$LINK_ABS_SRC"

        if [ ! -L "$target" ]; then
            if [ -e "$target" ]; then
                print_warning "Not a symlink, leaving in place: $target"
                skipped=$((skipped + 1))
            else
                print_info "Already removed: $target"
            fi
            continue
        fi

        link_dest="$(readlink "$target")"
        if [ "$link_dest" != "$abs_src" ]; then
            print_warning "Symlink not managed by this repo, leaving: $target -> $link_dest"
            skipped=$((skipped + 1))
            continue
        fi

        if [ "$dry_run" = "true" ]; then
            print_info "[dry-run] Would remove: $target"
            if [ "$restore" = "true" ] && newest="$(newest_backup "$target")"; then
                print_info "[dry-run] Would restore: $newest -> $target"
            fi
            removed=$((removed + 1))
            continue
        fi

        if rm -f "$target"; then
            print_success "Removed: $target"
            removed=$((removed + 1))
        else
            print_error "Failed to remove: $target"
            failed=$((failed + 1))
            continue
        fi

        if [ "$restore" = "true" ]; then
            restore_backup "$target" || failed=$((failed + 1))
        fi

        prune_empty_parents "$target"
    done

    if [ "$failed" -gt 0 ]; then
        print_error "${DESCRIPTION}: $removed removed, $skipped skipped, $failed failed"
        return 1
    fi

    print_success "${DESCRIPTION}: $removed removed, $skipped skipped"
    return 0
}

# Discover programs: any subdirectory containing a links.sh
get_programs() {
    local programs=()
    local dir

    for dir in "$DOTFILES_DIR"/*/; do
        if [ -f "${dir}links.sh" ]; then
            programs+=("$(basename "$dir")")
        fi
    done

    echo "${programs[@]}"
}

# Report link status for a program: installed | conflict | not-installed | unknown
check_install_status() {
    local program="$1"
    local program_dir="$DOTFILES_DIR/$program"

    load_module_links "$program_dir" 2>/dev/null || { echo "unknown"; return 0; }

    local installed=0 conflict=0 free=0
    local entry abs_src target

    for entry in "${LINKS[@]}"; do
        parse_link_entry "$entry"
        resolve_link_source "$program_dir" "$LINK_SRC"
        abs_src="$LINK_ABS_SRC"
        target="$LINK_TARGET"

        # Skip entries whose source doesn't exist (optional links)
        [ -e "$abs_src" ] || continue

        if [ -e "$target" ] || [ -L "$target" ]; then
            if [ -L "$target" ] && [ "$(readlink "$target")" = "$abs_src" ]; then
                installed=$((installed + 1))
            else
                conflict=$((conflict + 1))
            fi
        else
            free=$((free + 1))
        fi
    done

    if [ $installed -gt 0 ] && [ $conflict -eq 0 ] && [ $free -eq 0 ]; then
        echo "installed"
    elif [ $conflict -gt 0 ]; then
        echo "conflict"
    else
        echo "not-installed"
    fi
}

# List all available programs with status
list_programs() {
    echo -e "${BLUE}Available programs:${NC}"
    echo ""

    local programs program program_dir description status
    local status_icon status_text

    read -ra programs <<< "$(get_programs)"

    for program in "${programs[@]}"; do
        program_dir="$DOTFILES_DIR/$program"

        load_module_links "$program_dir" 2>/dev/null || continue
        description="${DESCRIPTION:-No description available}"

        status=$(check_install_status "$program")

        case "$status" in
        installed)
            status_icon="${GREEN}✓${NC}"; status_text="${GREEN}installed${NC}" ;;
        conflict)
            status_icon="${YELLOW}⚠${NC}"; status_text="${YELLOW}conflict${NC}" ;;
        not-installed)
            status_icon="${BLUE}○${NC}"; status_text="${BLUE}not installed${NC}" ;;
        *)
            status_icon="${RED}?${NC}"; status_text="${RED}unknown${NC}" ;;
        esac

        echo -e "  $status_icon ${YELLOW}$program${NC} [$status_text]"
        echo -e "    $description"
        echo ""
    done
}

# Check if directory is a git repository
is_git_repo() {
    local dir="$1"
    if [ -d "$dir/.git" ] || git -C "$dir" rev-parse --git-dir > /dev/null 2>&1; then
        return 0
    fi
    return 1
}

# Initialize git submodules in program directory
init_submodules() {
    local program_dir="$1"

    # Check if we're in a git repository
    if ! is_git_repo "$DOTFILES_DIR"; then
        return 0
    fi

    # Check if .gitmodules exists
    if [ ! -f "$DOTFILES_DIR/.gitmodules" ]; then
        return 0
    fi

    # Get the relative path from DOTFILES_DIR to program_dir
    local rel_path="${program_dir#$DOTFILES_DIR/}"

    # Check if there are submodules for this program (with or without trailing slash)
    if grep -q "path = $rel_path" "$DOTFILES_DIR/.gitmodules" 2>/dev/null; then
        print_info "Checking git submodules for $rel_path..."

        # Check if submodules are initialized (check if ext/ dirs are empty)
        local needs_init=false
        while IFS= read -r line; do
            if [[ "$line" =~ path\ =\ ($rel_path[^[:space:]]*) ]]; then
                local submod_path="${BASH_REMATCH[1]}"
                local full_path="$DOTFILES_DIR/$submod_path"

                # Check if submodule directory is empty or doesn't exist
                if [ ! -d "$full_path" ] || [ -z "$(ls -A "$full_path" 2>/dev/null)" ]; then
                    needs_init=true
                    break
                fi
            fi
        done < "$DOTFILES_DIR/.gitmodules"

        if [ "$needs_init" = true ]; then
            print_info "Initializing git submodules..."
            (cd "$DOTFILES_DIR" && git submodule update --init --recursive) > /dev/null 2>&1
            if [ $? -eq 0 ]; then
                print_success "Git submodules initialized"
            else
                print_warning "Failed to initialize submodules (git may not be available)"
            fi
        else
            print_info "Git submodules already initialized"
        fi
    fi

    return 0
}
