#!/usr/bin/env bash

set -e

# Get the directory where this script is located
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Source common functions (install helpers, link parsing, status listing)
source "$DOTFILES_DIR/lib/common.sh"

export DOTFILES_DIR
export BACKUP_TIMESTAMP

DRY_RUN=false
ASSUME_YES=false
RESTORE_BACKUPS=true

# Show usage information
show_usage() {
    local programs
    read -ra programs <<< "$(get_programs)"

    cat <<EOF
Usage: $0 [OPTIONS] [PROGRAM...]

Remove the symlinks created by install.sh. For each removed link the newest
<target>.backup.<timestamp> file is restored in place, and any other backups
for that target are deleted.

Options:
  -n, --dry-run       Show what would be removed without changing anything
  -y, --yes           Do not ask for confirmation
  -k, --keep-backups  Leave backups alone instead of restoring/deleting them
  -l, --list          Show programs and their current link status
  -h, --help          Show this help message

Arguments:
  PROGRAM     Optional. Program(s) to uninstall (${programs[*]})
              If not provided, all programs are uninstalled.

Examples:
  $0 --dry-run        # Preview the uninstall
  $0 zsh nvim         # Uninstall only zsh and nvim
  $0 --yes            # Uninstall everything without prompting

EOF
    list_programs
}

# Resolve requested programs against the discovered list, defaulting to all
# Sets PROGRAMS in the calling scope; exits on unknown program names
resolve_programs() {
    local requested=("$@")
    local all=()
    local program candidate found

    read -ra all <<< "$(get_programs)"

    if [ ${#requested[@]} -eq 0 ]; then
        PROGRAMS=("${all[@]}")
        return 0
    fi

    for program in "${requested[@]}"; do
        found=false
        for candidate in "${all[@]}"; do
            if [ "$candidate" = "$program" ]; then
                found=true
                break
            fi
        done

        if ! $found; then
            print_error "Unknown program: $program"
            echo ""
            show_usage
            exit 1
        fi
    done

    PROGRAMS=("${requested[@]}")
}

# Main uninstall logic
main() {
    local requested=()

    while [ $# -gt 0 ]; do
        case "$1" in
        -h|--help) show_usage; exit 0 ;;
        -l|--list) list_programs; exit 0 ;;
        -n|--dry-run) DRY_RUN=true; shift ;;
        -y|--yes) ASSUME_YES=true; shift ;;
        -k|--keep-backups) RESTORE_BACKUPS=false; shift ;;
        --) shift; requested+=("$@"); break ;;
        -*) print_error "Unknown option: $1"; echo ""; show_usage; exit 1 ;;
        *) requested+=("$1"); shift ;;
        esac
    done

    local programs=()
    resolve_programs "${requested[@]}"
    programs=("${PROGRAMS[@]}")

    echo -e "${BLUE}╔════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║       Dotfiles Uninstall Script        ║${NC}"
    echo -e "${BLUE}╚════════════════════════════════════════╝${NC}"
    echo ""

    if [ "$DRY_RUN" = "true" ]; then
        print_info "[dry-run] No changes will be made"
        echo ""
    elif [ "$ASSUME_YES" != "true" ]; then
        if ! ask_confirmation "Uninstall links for: ${programs[*]}?"; then
            print_info "Aborted."
            exit 0
        fi
        echo ""
    fi

    local failed=()
    local program program_dir

    for program in "${programs[@]}"; do
        program_dir="$DOTFILES_DIR/$program"

        if [ ! -d "$program_dir" ]; then
            print_error "Program '$program' not found in $DOTFILES_DIR"
            failed+=("$program")
            continue
        fi

        if ! uninstall_module "$program_dir"; then
            failed+=("$program")
        fi

        echo ""
    done

    echo -e "${BLUE}╔════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║           Uninstall Summary            ║${NC}"
    echo -e "${BLUE}╚════════════════════════════════════════╝${NC}"

    if [ ${#failed[@]} -eq 0 ]; then
        print_success "Uninstall completed successfully!"
        echo ""
        print_info "This repository was not modified. Remove it with:"
        echo "  rm -rf \"$DOTFILES_DIR\""
        exit 0
    else
        print_warning "Some programs failed to uninstall:"
        for program in "${failed[@]}"; do
            echo "  - $program"
        done
        exit 1
    fi
}

main "$@"
