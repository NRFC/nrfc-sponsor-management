#!/bin/bash -e

DEFAULT_NAME=$(basename "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)")
DEFAULT_NAME="${DEFAULT_NAME//[^a-zA-Z0-9]/_}"

read -r -p "Enter plugin name [$DEFAULT_NAME]: " USER_INPUT

PLUGIN_NAME="${USER_INPUT:-$DEFAULT_NAME}"
PLUGIN_NAME="${PLUGIN_NAME//[^a-zA-Z0-9]/_}"

DEFAULT_VENDOR="${VENDOR:-my_vendor}"
read -r -p "Enter vendor [$DEFAULT_VENDOR]: " VENDOR_INPUT
VENDOR="${VENDOR_INPUT:-$DEFAULT_VENDOR}"
VENDOR="${VENDOR//[^a-zA-Z0-9]/_}"

if [[ ! -f new-plugin-name-placeholder.php || ! -f src/new-plugin-name-placeholder.class.php ]]; then
    echo "Template placeholder files are missing." >&2
    exit 1
fi

while IFS= read -r -d '' file; do
    if grep -IqE 'new-plugin-name-placeholder|new_plugin_name_placeholder|vendor-placeholder' "$file"; then
        sed -i \
            -e "s/new-plugin-name-placeholder/$PLUGIN_NAME/g" \
            -e "s/new_plugin_name_placeholder/$PLUGIN_NAME/g" \
            -e "s/vendor-placeholder/$VENDOR/g" \
            "$file"
    fi
done < <(find . \
    -type d \( -name '.git' -o -name 'vendor' -o -name 'node_modules' \) -prune -o \
    -type f \
    ! -name 'install.sh' \
    ! -name 'README.md' \
    ! -path './tests/install_test.sh' \
    -print0)

mv -- new-plugin-name-placeholder.php "${PLUGIN_NAME}.php"
mv -- src/new-plugin-name-placeholder.class.php "src/${PLUGIN_NAME}.class.php"

if command -v composer &> /dev/null; then
    echo "Composer found. Running composer install..."
    composer install
else
    echo "Composer not found, skipping dependency installation."
fi

if command -v node &> /dev/null; then
    export NVM_DIR="$([ -z "${XDG_CONFIG_HOME-}" ] && printf %s "${HOME}/.nvm" || printf %s "${XDG_CONFIG_HOME}/nvm")"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
    
    if command -v nvm &> /dev/null || [ -f "$NVM_DIR/nvm.sh" ]; then
        echo "NVM found. Switching Node version..."
        nvm use
    else
        echo "NVM not found, skipping Node version switch."
    fi
    
    if command -v yarn &> /dev/null; then
        echo "Yarn found. Running yarn install..."
        yarn install
    else
        echo "Yarn not found. Installing Yarn globally..."
        if command -v npm &> /dev/null; then
            npm install -g yarn
            yarn install
        else
            echo "npm not found, cannot install Yarn. Skipping JavaScript dependency installation."
        fi
    fi
else
    echo "Node not found, skipping set up"
fi

rm install.sh

echo "Successfully initialized plugin as: $PLUGIN_NAME"
