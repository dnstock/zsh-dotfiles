#
# This file is sourced at the start of the shell startup process.
#
# NOTE: Private functions and variables in
#       the global scope should be prefixed
#       with __myzsh_ to avoid conflicts with
#       other scripts.

# Set absolute path of the working directory (Zsh-specific)
# - This handles sourcing, relative paths, and symlinks consistently
# - Do not use $0 as it may not work as expected in all cases
typeset -r __myzsh_path="$(cd -- "$(dirname -- "${(%):-%x}")" && pwd)"

# Info for `alias_info` and `function_info` (name -> value)
typeset -A __myzsh_alias_cmd
typeset -A __myzsh_alias_desc
typeset -A __myzsh_function_desc
typeset -A __myzsh_function_usage
typeset -A __myzsh_function_example

# Summary state (printed and then unset by zz_end.zsh)
typeset -a __myzsh_aliases             # General aliases
typeset -a __myzsh_functions           # General functions
typeset -a __myzsh_projects            # Titles of active projects
typeset -a __myzsh_projects_inactive   # Titles of inactive projects
typeset -A __myzsh_project_items       # Project title -> its aliases and functions

# Project currently being defined (see `_project`)
typeset __myzsh_project=""
typeset __myzsh_project_file=""
typeset -i __myzsh_project_active=1

# Check if a function exists
_function_exists() {
    command -v "$1" &>/dev/null
}

# Check if a file exists
_file_exists() {
    [[ -e "$1" || -L "$1" ]]  # -L is necessary in Zsh (not in Bash)
}

_lsd_note=""
__init_lsd_config() {
    local source_file="$__myzsh_path/lsd_config.yaml"
    local linked_file="$HOME/.config/lsd/config.yaml"
    # Symlink the LSD configuration if a config.yaml file does not already exist
    if _function_exists lsd && _file_exists "$source_file"; then
        if ! _file_exists "$linked_file"; then
            mkdir -p "$(dirname "$linked_file")"
            ln -s "$source_file" "$linked_file"
            _lsd_note="(lsd config symlink created)"
        elif [[ ! -L "$linked_file" ]]; then
            _lsd_note="(lsd config NOT symlinked)"
        fi
    elif ! _function_exists lsd; then
        _lsd_note="(lsd not detected, \`brew install lsd\`)"
    fi
}
__init_lsd_config
unset -f __init_lsd_config

# Add an entry to the summary of the current project or, outside of a
# project, to the general list given as $1 (aliases|functions).
# Returns 1 if the entry belongs to an inactive project and must be skipped.
# NOTE: Must be called directly from `_add_alias` or `_add_function`.
__myzsh_track() {
    # A project ends with the file that started it
    if [[ -n "$__myzsh_project" && "${funcfiletrace[2]%:*}" != "$__myzsh_project_file" ]]; then
        __myzsh_project=""
    fi
    if [[ -z "$__myzsh_project" ]]; then
        if [[ "$1" == aliases ]]; then
            __myzsh_aliases+=($2)
        else
            __myzsh_functions+=($2)
        fi
    elif (( __myzsh_project_active )); then
        __myzsh_project_items[$__myzsh_project]+=" $2"
    else
        return 1
    fi
}

# Usage: __myzsh_print_summary <title> [item...]
__myzsh_print_summary() {
    print "\033[1;33m$1\033[0m"
    shift
    if (( $# )); then
        print -C 10 ${(o)${@/%/"\033[0m"}/#/"\033[38;5;159m"}
    fi
}

# Usage: _add_alias <name>[/<name>...] <command> [description]
# Extra names are created as aliases of the first, e.g. `cdxvision/xv`
_add_alias() {
    __myzsh_track aliases $1 || return 0
    local -a names=(${(s:/:)1})
    local name=${names[1]} cmd=$2
    local alias_name
    for alias_name in $names; do
        alias $alias_name=$cmd
        __myzsh_alias_cmd[$alias_name]=$cmd
        __myzsh_alias_desc[$alias_name]=$3
        cmd=$name
    done
}

# Usage: _add_function <name> [description] [usage] [example]
# e.g. _add_function ver "Get the version of an app" "ver <app>" "ver Safari"
_add_function() {
    __myzsh_track functions $1 || return 0
    __myzsh_function_desc[$1]=$2
    [[ -n "$3" ]] && __myzsh_function_usage[$1]=$3
    [[ -n "$4" ]] && __myzsh_function_example[$1]=$4
    return 0
}

# Usage: _project <title> [inactive]
# Start a project: the aliases and functions added in the rest of the file
# are summarized under its title instead of in the general lists.
# Returns 1 if the project is inactive, in which case `_add_alias` and
# `_add_function` do nothing. Guard any other code with `&& { ... }`.
_project() {
    local title=$1 state=${2:-active}
    if [[ -z "$title" || "$state" != (active|inactive) ]]; then
        print "\033[1;31m_project: usage: _project <title> [inactive]\033[0m" >&2
        __myzsh_project=""
        return 1
    fi
    __myzsh_project=$title
    __myzsh_project_file=${funcfiletrace[1]%:*}
    if [[ "$state" == inactive ]]; then
        __myzsh_project_active=0
        __myzsh_projects_inactive+=($title)
        return 1
    fi
    __myzsh_project_active=1
    (( ${__myzsh_projects[(Ie)$title]} )) || __myzsh_projects+=($title)
}

# Usage: __myzsh_info <alias|function> <plural label> [name|--all|--help]
__myzsh_info() {
    local kind=$1 plural=$2 name=$3
    local desc_var=__myzsh_${kind}_desc
    local -a names=(${(Pko)desc_var})
    # Returns the index of "--verbose" in $@, or 0 if not found
    local -i is_verbose=$(( $@[(Ie)--verbose] > 0 ))
    case "$name" in
        ""|-h|--help)
            print "Usage: ${kind}_info <name> | --all"
            print "Available ${plural}: ${#names}"
            print -C 10 $names
            ;;
        -a|--all)
            print "[ Custom ${plural}: ${#names} ]\n"
            for name in $names; do
                __myzsh_info $kind $plural $name --verbose
                print ""
            done
            ;;
        *)
            if (( ! ${names[(Ie)$name]} )); then
                print "${(C)kind} not found: \033[1m${name}\033[0m"
                print "For a list of available ${(L)plural}, run: ${kind}_info -h"
                return 1
            fi
            if (( is_verbose )); then
                print "${(C)kind}: \033[1m${name}\033[0m"
                print "Description: \033[38;5;156m${${(P)desc_var}[$name]}\033[0m"
            else
                print "\033[38;5;156m${${(P)desc_var}[$name]}\033[0m"
            fi
            # print -r: show usage and example text literally
            if [[ "$kind" == alias ]]; then
                print -r -- "Command: "$'\033[38;5;159m'"${__myzsh_alias_cmd[$name]}"$'\033[0m'
            elif [[ "$kind" == function ]]; then
                if [[ -n "${__myzsh_function_usage[$name]}" ]]; then
                    print -r -- "Usage: "$'\033[38;5;159m'"${__myzsh_function_usage[$name]}"$'\033[0m'
                fi
                if [[ -n "${__myzsh_function_example[$name]}" ]]; then
                    print -r -- "Example: "$'\033[38;5;159m'"${__myzsh_function_example[$name]}"$'\033[0m'
                fi
            fi
            ;;
    esac
}

__myzsh_function_help() {
    # pass the name of the original calling function
    __myzsh_info function Functions "$funcstack[-1]"
}

alias_info() {
    __myzsh_info alias Aliases "$@"
}

function_info() {
    __myzsh_info function Functions "$@"
}
