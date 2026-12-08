#!/usr/bin/env bats

setup() {
    export PATH="$HOME/.local/bin:$PATH"
    eval "$(mise activate bash)"
}

@test "mise minimum_release_age is 7d" {
    run mise settings get minimum_release_age
    [[ "$output" == *"7d"* ]]
}

@test "npm applies min-release-age cooldown from npmrc" {
    # npm CLI #9368 (npm 11.14+) keeps min-release-age as a first-class
    # config instead of converting it to a derived `before` date.
    run npm config list
    [[ "$output" == *"min-release-age = 7"* ]]
}

@test "uv exclude-newer is configured" {
    run cat "$HOME/.config/uv/uv.toml"
    [[ "$output" == *'exclude-newer = "7 days"'* ]]
}

@test "encrypted files are not deployed without the age key" {
    if [[ -e "$HOME/.config/chezmoi/key.txt" ]]; then
        skip "age key is present"
    fi
    [[ ! -e "$HOME/repos/works/.gitconfig" ]]
}

@test "gitconfig has includeIf for repos/works" {
    grep -q 'includeIf "gitdir:~/repos/works/"' "$HOME/.gitconfig"
}
