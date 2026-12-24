#
# This file is sourced at the end of the shell startup process.
#

# Print a summary of aliases and functions to the console
print ""
__myzsh_print_summary "Custom Aliases: ${#__myzsh_aliases}\033[0m $_lsd_note" $__myzsh_aliases
print ""
__myzsh_print_summary "Custom Functions: ${#__myzsh_functions}" $__myzsh_functions
print ""

# Print a summary of each active project
for __myzsh_project in $__myzsh_projects; do
    __myzsh_print_summary "${__myzsh_project}:" ${=__myzsh_project_items[$__myzsh_project]}
    print ""
done

if (( ${#__myzsh_projects_inactive} )); then
    print "\033[2m(${#__myzsh_projects_inactive}) Inactive project${(#)$(( ${#__myzsh_projects_inactive} > 1 ? 115 : 0 ))}:" \
        "${(j:, :)__myzsh_projects_inactive}\033[0m"
    print ""
fi

print "For more info run:\n\033[1malias_info\033[0m <alias_name> | \033[1mfunction_info\033[0m <function_name>"
print ""

# Clean up global namespace
unset _lsd_note
unset __myzsh_aliases __myzsh_functions
unset __myzsh_projects __myzsh_projects_inactive __myzsh_project_items
unset __myzsh_project __myzsh_project_file __myzsh_project_active
unset -f _function_exists _file_exists
unset -f _add_alias _add_function _project
unset -f __myzsh_track __myzsh_print_summary
