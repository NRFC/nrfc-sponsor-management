#!/bin/bash -e

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
TEMP_DIR=$(mktemp -d)
trap 'rm -rf "$TEMP_DIR"' EXIT

PLUGIN_TOKEN='new-plugin-name''-placeholder'
IDENTIFIER_TOKEN='new_plugin_name_placeholder'
VENDOR_TOKEN='vendor''-placeholder'
BIN_DIR="$TEMP_DIR/bin"
mkdir "$BIN_DIR"
for utility in basename dirname find grep sed mv rm; do
    ln -s "$(command -v "$utility")" "$BIN_DIR/$utility"
done

assert_contains() {
    if ! grep -Fq -- "$2" "$1"; then
        printf 'Expected %s to contain: %s\n' "$1" "$2" >&2
        exit 1
    fi
}

assert_not_contains() {
    if grep -Fq -- "$2" "$1"; then
        printf 'Expected %s not to contain: %s\n' "$1" "$2" >&2
        exit 1
    fi
}

create_fixture() {
    local directory=$1
    mkdir -p "$directory/src" "$directory/tests" "$directory/.git" "$directory/vendor" \
        "$directory/node_modules" "$directory/assets" "$directory/.idea"
    cp "$ROOT_DIR/install.sh" "$directory/install.sh"
    chmod +x "$directory/install.sh"
    cp "$ROOT_DIR/new-plugin-name-placeholder.php" "$directory/"
    cp "$ROOT_DIR/src/new-plugin-name-placeholder.class.php" "$directory/src/"
    cp "$ROOT_DIR/composer.json" "$ROOT_DIR/package.json" "$ROOT_DIR/compose.yaml" \
        "$ROOT_DIR/phpunit.xml.dist" "$ROOT_DIR/README.md" "$ROOT_DIR/.release-script.js" "$directory/"
    cp "$ROOT_DIR/tests/bootstrap.php" "$directory/tests/"
    cp "$ROOT_DIR/.idea/wp-plugin-template.iml" "$directory/.idea/"
    printf '%s %s\n' "$PLUGIN_TOKEN" "$VENDOR_TOKEN" > "$directory/.git/marker"
    printf '%s %s\n' "$PLUGIN_TOKEN" "$VENDOR_TOKEN" > "$directory/vendor/marker"
    printf '%s %s\n' "$PLUGIN_TOKEN" "$VENDOR_TOKEN" > "$directory/node_modules/marker"
    printf 'unrelated content\n' > "$directory/assets/unrelated.txt"
}

run_installer() {
    local directory=$1
    local plugin_input=$2
    local vendor_input=$3
    (
        cd "$directory"
        printf '%s\n%s\n' "$plugin_input" "$vendor_input" |
            env -u VENDOR PATH="$BIN_DIR" ./install.sh >/dev/null
    )
}

assert_initialized() {
    local directory=$1
    local plugin_name=$2
    local vendor_name=$3
    local plugin_file="$directory/$plugin_name.php"
    local class_file="$directory/src/$plugin_name.class.php"

    test -f "$plugin_file"
    test -f "$class_file"
    test ! -e "$directory/new-plugin-name-placeholder.php"
    test ! -e "$directory/src/new-plugin-name-placeholder.class.php"
    test ! -e "$directory/install.sh"
    assert_contains "$plugin_file" "Plugin Name: $plugin_name"
    assert_contains "$class_file" "final class ${plugin_name//-/_}"
    assert_contains "$plugin_file" "function ${plugin_name//-/_}_render_settings_page()"
    assert_contains "$plugin_file" "'${plugin_name//-/_}_render_settings_page'"
    assert_contains "$directory/composer.json" "\"name\": \"$vendor_name/$plugin_name\""
    assert_contains "$directory/composer.json" "\"${plugin_name//-/_}\\\\Tests\\\\\": \"tests/\""
    assert_contains "$directory/package.json" "\"name\": \"$plugin_name\""
    assert_contains "$directory/compose.yaml" "$plugin_name.php"
    assert_contains "$directory/tests/bootstrap.php" "$plugin_name.class.php"
    assert_contains "$directory/.release-script.js" "$plugin_name.php"
    assert_contains "$directory/.idea/wp-plugin-template.iml" "$plugin_name"
    assert_contains "$directory/README.md" "$PLUGIN_TOKEN"
    assert_contains "$directory/README.md" "$VENDOR_TOKEN"
    assert_contains "$directory/.git/marker" "$PLUGIN_TOKEN"
    assert_contains "$directory/.git/marker" "$VENDOR_TOKEN"
    assert_contains "$directory/vendor/marker" "$PLUGIN_TOKEN"
    assert_contains "$directory/node_modules/marker" "$VENDOR_TOKEN"
    assert_contains "$directory/assets/unrelated.txt" 'unrelated content'

    for file in "$plugin_file" "$class_file" "$directory/composer.json" "$directory/package.json" \
        "$directory/compose.yaml" "$directory/phpunit.xml.dist" "$directory/tests/bootstrap.php" \
        "$directory/.release-script.js" "$directory/.idea/wp-plugin-template.iml"; do
        assert_not_contains "$file" "$PLUGIN_TOKEN"
        assert_not_contains "$file" "$IDENTIFIER_TOKEN"
        assert_not_contains "$file" "$VENDOR_TOKEN"
    done

    php -l "$plugin_file" >/dev/null
    php -l "$class_file" >/dev/null
    for file in "$directory/composer.json" "$directory/package.json"; do
        php -r 'json_decode(file_get_contents($argv[1])); exit(json_last_error() === JSON_ERROR_NONE ? 0 : 1);' "$file"
    done
}

bash -n "$ROOT_DIR/install.sh"

explicit_directory="$TEMP_DIR/explicit-case"
mkdir "$explicit_directory"
create_fixture "$explicit_directory"
run_installer "$explicit_directory" 'custom-plugin' 'custom-vendor'
assert_initialized "$explicit_directory" 'custom_plugin' 'custom_vendor'

default_directory="$TEMP_DIR/default-case"
mkdir "$default_directory"
create_fixture "$default_directory"
run_installer "$default_directory" '' ''
assert_initialized "$default_directory" 'default_case' 'my_vendor'

printf 'Installer integration tests passed.\n'