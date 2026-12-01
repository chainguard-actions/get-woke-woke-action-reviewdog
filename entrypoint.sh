#!/bin/bash

set -e

cd "${GITHUB_WORKSPACE}/${INPUT_WORKDIR}" || exit 1

TEMP_PATH="$(mktemp -d)"
PATH="${TEMP_PATH}:$PATH"

export REVIEWDOG_GITHUB_API_TOKEN="${INPUT_GITHUB_TOKEN}"

# Installer scripts are fetched from pinned commits rather than mutable branches.
REVIEWDOG_INSTALLER_COMMIT="7b8fe509242e4e884c4690d4ee17731675e0b861"
WOKE_INSTALLER_COMMIT="5d52c1541ab7b5823531dd48144197dda342042e"

echo '::group::🐶 Installing reviewdog ... https://github.com/reviewdog/reviewdog'
REVIEWDOG_INSTALL_SCRIPT="$(mktemp)"
curl -sfL "https://raw.githubusercontent.com/reviewdog/reviewdog/${REVIEWDOG_INSTALLER_COMMIT}/install.sh" -o "$REVIEWDOG_INSTALL_SCRIPT"
sh "$REVIEWDOG_INSTALL_SCRIPT" -b "${TEMP_PATH}" "${REVIEWDOG_VERSION}" 2>&1
rm -f "$REVIEWDOG_INSTALL_SCRIPT"
echo '::endgroup::'

echo '::group:: Installing woke ... https://github.com/get-woke/woke'
WOKE_INSTALL_SCRIPT="$(mktemp)"
curl -sfL "https://raw.githubusercontent.com/get-woke/woke/${WOKE_INSTALLER_COMMIT}/install.sh" -o "$WOKE_INSTALL_SCRIPT"
sh "$WOKE_INSTALL_SCRIPT" -b "${TEMP_PATH}" "${INPUT_WOKE_VERSION}" 2>&1
rm -f "$WOKE_INSTALL_SCRIPT"
echo '::endgroup::'


echo '::group:: Running woke with reviewdog 🐶 ...'
# Split and glob exactly like upstream's unquoted expansion; nothing is evaluated.
# shellcheck disable=SC2086,SC2206
woke_args=(${INPUT_WOKE_ARGS})
# shellcheck disable=SC2086,SC2206
reviewdog_flags=(${INPUT_REVIEWDOG_FLAGS})

woke --output simple "${woke_args[@]}" \
  | reviewdog -efm="%f:%l:%c: %m" \
      -name="woke" \
      -reporter="${INPUT_REPORTER:-github-pr-check}" \
      -filter-mode="${INPUT_FILTER_MODE:-added}" \
      -fail-on-error="${INPUT_FAIL_ON_ERROR:-false}" \
      -level="${INPUT_LEVEL}" \
      "${reviewdog_flags[@]}"
echo '::endgroup::'
