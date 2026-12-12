#!/usr/bin/env bash

set -e

# Fallback installer for hosts without chezmoi. chezmoi is the primary manager
# (see README: it applies home/ from .chezmoiroot); this script creates the same
# symlinks, so both can be used interchangeably.

# Get the directory where this script is located
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Source common functions
source "$DOTFILES_DIR/lib/common.sh"

# Export so child install scripts inherit it
export DOTFILES_DIR
export BACKUP_TIMESTAMP

# Install a specific program
install_program() {
    local program="$1"
    local program_dir="$DOTFILES_DIR/$program"

    if [ ! -d "$program_dir" ]; then
        print_error "Program '$program' not found in $DOTFILES_DIR"
        return 1
    fi

    if [ -f "$program_dir/install.sh" ]; then
        (cd "$program_dir" && bash install.sh)
    else
        print_warning "No install.sh found for $program, skipping"
        return 1
    fi
}

# Update all git submodules
update_deps() {
    if ! is_git_repo "$DOTFILES_DIR"; then
        print_error "Not a git repository: $DOTFILES_DIR"
        return 1
    fi

    print_info "Updating all git submodules..."
    (cd "$DOTFILES_DIR" && git submodule update --init --recursive --remote)
    print_success "All submodules updated!"
}

# Show usage information
show_usage() {
    local programs
    read -ra programs <<< "$(get_programs)"

    cat <<EOF
Usage: $0 [COMMAND|PROGRAM...]

Install dotfiles by creating symlinks to their respective locations.

Commands:
  --list, -l        Show available programs with status
  --update-deps, -u Update all git submodules to latest
  --help, -h        Show this help message

To remove the symlinks created by this script, run ./uninstall.sh

Arguments:
  PROGRAM      Optional. Specific program(s) to install (${programs[*]})
               If not provided, will install all programs.

Examples:
  $0           # Install all programs
  $0 --list    # List available programs with status
  $0 -u        # Update all submodule dependencies
  $0 nvim zsh  # Install only nvim and zsh

EOF
    list_programs
}

# Main installation logic
main() {
    local requested=()

    while [ $# -gt 0 ]; do
        case "$1" in
        -h|--help) show_usage; exit 0 ;;
        -l|--list) list_programs; exit 0 ;;
        -u|--update-deps) update_deps; exit $? ;;
        --) shift; requested+=("$@"); break ;;
        -*) print_error "Unknown option: $1"; echo ""; show_usage; exit 1 ;;
        *) requested+=("$1"); shift ;;
        esac
    done

    echo -e "${BLUE}╔════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║     Dotfiles Installation Script      ║${NC}"
    echo -e "${BLUE}╚════════════════════════════════════════╝${NC}"
    echo ""

    local programs=()
    read -ra programs <<< "$(get_programs)"

    if [ ${#requested[@]} -gt 0 ]; then
        local program candidate found
        for program in "${requested[@]}"; do
            found=false
            for candidate in "${programs[@]}"; do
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

        programs=("${requested[@]}")
    else
        print_info "Installing all programs..."
        echo ""
    fi

    local failed_programs=()
    local program
    for program in "${programs[@]}"; do
        if install_program "$program"; then
            print_success "Installation of $program completed!"
        else
            print_error "Installation of $program failed!"
            failed_programs+=("$program")
        fi
        echo ""
    done

    echo -e "${BLUE}╔════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║          Installation Summary          ║${NC}"
    echo -e "${BLUE}╚════════════════════════════════════════╝${NC}"

    if [ ${#failed_programs[@]} -eq 0 ]; then
        print_success "All programs installed successfully!"
        exit 0
    else
        print_warning "Some programs failed to install:"
        for program in "${failed_programs[@]}"; do
            echo "  - $program"
        done
        exit 1
    fi
}

main "$@"
