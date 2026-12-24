#
# Homebrew-specific scripts, functions and aliases
#

export PATH="/usr/local/sbin:$PATH"

_add_alias brewup "brew update; brew cleanup; echo '==> Outdated brews:'; brew outdated --verbose; echo '==> Outdated casks:'; brew outdated --cask --verbose" "Update homebrew and list outdated packages"
_add_alias brewupd "brewup; echo '==> Doctor Brew:'; brew doctor" "Update homebrew, list outdated packages, and run brew doctor"
_add_alias brewupg "echo '==> Upgrading brews:'; brew upgrade; echo '----------------'; brewup" "Updating homebrew packages list"

_add_alias brewserv "brew services" "Manage homebrew services"

__myzsh_brew_installed() {
    if ! command -v brew &> /dev/null; then
        echo "Homebrew is required for this function. Please install it first."
        return 1
    fi
}

_add_function cdbrew "Change to install dir of any Homebrew package" \
    "cdbrew <package>" "cdbrew mysql => cd /usr/local/opt/mysql"
cdbrew() {
    __myzsh_brew_installed || return 1
    if [ -z "$1" ]; then
        echo "Returns the install directory of a Homebrew package"
        echo "Example: cdbrew mysql => cd /usr/local/opt/mysql"
        echo "\nUsage: cdbrew <package>"
        return 1
    fi
    # For formulae
    DIR=$(brew --prefix $1) 2>/dev/null
    # For casks
    if [ $? -ne 0 ]; then
        DIR=$(brew --prefix)/Caskroom/$1
    fi
    echo "cd $DIR"
    cd $DIR
}

_add_function brew_name "Get the canonical name of a Homebrew package (needs jq installed)" \
    "brew_name <package>" "brew_name clasp => clingo"
brew_name() {
    __myzsh_brew_installed || return 1
    if ! command -v jq &> /dev/null; then
        echo "jq is required for this function. Please install it first."
        return 1
    fi
    if [ -z "$1" ]; then
        echo "Returns the canonical name of a Homebrew package"
        echo "Example: brew_name clasp => clingo"
        echo "\nUsage: brew_name <package>"
        return 1
    fi
    brew info --json=v2 "$1" | jq -r '.formulae[0].name';
}
