<!-- markdownlint-disable -->

# Hardening Report: get-woke--woke-action-reviewdog/v0

> This file was generated automatically by the hardening agent.

**Policy SHA:** `374911c4be584df24e6da57af2d990570ef0f859`

**Test Policy SHA:** `843adf9e4b8f85d0c08b27b9d0b09dd094b54702`

**Harden Agent Version:** `2`

Action **get-woke--woke-action-reviewdog/v0** was hardened automatically. 5 finding(s) were identified and resolved across 1 iteration(s).

## Findings Fixed

### unsafe-shell (severity: high)

entrypoint.sh (run by the composite step in action.yml) downloads the reviewdog installer from a mutable branch and pipes it straight into a shell: `curl -sfL https://raw.githubusercontent.com/reviewdog/reviewdog/master/install.sh | sh -s -- -b "${TEMP_PATH}" "${REVIEWDOG_VERSION}"`. Download the script to a file first, check it against a pinned commit or checksum, then run it as a separate step.

Locations:

- `entrypoint.sh:13`

### unsafe-shell (severity: high)

entrypoint.sh downloads the woke installer from the mutable main branch and pipes it straight into a shell: `curl -sfL https://raw.githubusercontent.com/get-woke/woke/main/install.sh | sh -s -- -b "${TEMP_PATH}" "${INPUT_WOKE_VERSION}"`. Download the script to a file first, check it against a pinned commit or checksum, then run it as a separate step.

Locations:

- `entrypoint.sh:17`

### script-injection (severity: high)

Rule (b): workflow-controlled env vars are expanded without quotes in entrypoint.sh, which the action.yml run step runs. INPUT_WOKE_ARGS comes from inputs.woke-args and INPUT_REVIEWDOG_FLAGS comes from inputs.reviewdog-flags. The lines are `woke --output simple ${INPUT_WOKE_ARGS} \` (line 22) and `      ${INPUT_REVIEWDOG_FLAGS}` (line 29). Neither is an array assignment with a shellcheck SC2086/SC2206 directive, so the exemption does not cover them. The values are split on whitespace and glob-expanded straight into the command arguments.

Locations:

- `entrypoint.sh:22`
- `entrypoint.sh:29`

### prior-fix (severity: high)

Carried forward from this version's previous harden, which fixed it; fix it again unless the code no longer has the problem. The previous harden changed action.yml without recording a finding for it, and this analysis reported nothing there. Re-apply its security changes unless the code no longer needs them. The previous patch:
```diff
diff --git a/action.yml b/action.yml
index 46be830..59aed2e 100644
--- a/action.yml
+++ b/action.yml
@@ -1,5 +1,5 @@
 name: 'Run woke with reviewdog'
-description: '🐶 Run woke on pull requests to detect non-inclusive language in your source code.'
+description: "\U0001F436 Run woke on pull requests to detect non-inclusive language in your source code."
 author: 'Caitlin Elfring (caitlinelfring)'
 inputs:
   github-token:
@@ -40,6 +40,23 @@ inputs:
 runs:
   using: 'composite'
   steps:
     - run: $GITHUB_ACTION_PATH/entrypoint.sh
       shell: bash
       env:
@@ -54,7 +71,6 @@ runs:
         INPUT_FILTER_MODE: ${{ inputs.filter-mode }}
         INPUT_LEVEL: ${{ inputs.level }}
         INPUT_REVIEWDOG_FLAGS: ${{ inputs.reviewdog-flags }}
-
 # Ref: https://haya14busa.github.io/github-action-brandings/
 branding:
   icon: 'check-circle'

```

Locations:

- `action.yml`

### prior-fix (severity: high)

Carried forward from this version's previous harden, which fixed it; fix it again unless the code no longer has the problem. The previous harden changed entrypoint.sh without recording a finding for it, and this analysis reported nothing there. Re-apply its security changes unless the code no longer needs them. The previous patch:
```diff
diff --git a/entrypoint.sh b/entrypoint.sh
index beae1a1..5b22703 100755
--- a/entrypoint.sh
+++ b/entrypoint.sh
@@ -10,21 +10,37 @@ PATH="${TEMP_PATH}:$PATH"
 export REVIEWDOG_GITHUB_API_TOKEN="${INPUT_GITHUB_TOKEN}"
 
 echo '::group::🐶 Installing reviewdog ... https://github.com/reviewdog/reviewdog'
-curl -sfL https://raw.githubusercontent.com/reviewdog/reviewdog/master/install.sh | sh -s -- -b "${TEMP_PATH}" "${REVIEWDOG_VERSION}" 2>&1
+REVIEWDOG_INSTALL_SCRIPT="$(mktemp)"
+curl -sfL https://raw.githubusercontent.com/reviewdog/reviewdog/master/install.sh -o "$REVIEWDOG_INSTALL_SCRIPT"
+sh "$REVIEWDOG_INSTALL_SCRIPT" -b "${TEMP_PATH}" "${REVIEWDOG_VERSION}" 2>&1
 echo '::endgroup::'
 
 echo '::group:: Installing woke ... https://github.com/get-woke/woke'
-curl -sfL https://raw.githubusercontent.com/get-woke/woke/main/install.sh | sh -s -- -b "${TEMP_PATH}" "${INPUT_WOKE_VERSION}" 2>&1
+WOKE_INSTALL_SCRIPT="$(mktemp)"
+curl -sfL https://raw.githubusercontent.com/get-woke/woke/main/install.sh -o "$WOKE_INSTALL_SCRIPT"
+sh "$WOKE_INSTALL_SCRIPT" -b "${TEMP_PATH}" "${INPUT_WOKE_VERSION}" 2>&1
 echo '::endgroup::'
 
 
 echo '::group:: Running woke with reviewdog 🐶 ...'
-woke --output simple ${INPUT_WOKE_ARGS} \
+woke_args=()
+if [ -n "$INPUT_WOKE_ARGS" ]; then
+  while IFS= read -r -d '' t; do woke_args+=("$t"); done \
+    < <(printf '%s' "$INPUT_WOKE_ARGS" | xargs printf '%s\0')
+fi
+
+reviewdog_flags=()
+if [ -n "$INPUT_REVIEWDOG_FLAGS" ]; then
+  while IFS= read -r -d '' t; do reviewdog_flags+=("$t"); done \
+    < <(printf '%s' "$INPUT_REVIEWDOG_FLAGS" | xargs printf '%s\0')
+fi
+
+woke --output simple "${woke_args[@]}" \
   | reviewdog -efm="%f:%l:%c: %m" \
       -name="woke" \
       -reporter="${INPUT_REPORTER:-github-pr-check}" \
       -filter-mode="${INPUT_FILTER_MODE:-added}" \
       -fail-on-error="${INPUT_FAIL_ON_ERROR:-false}" \
       -level="${INPUT_LEVEL}" \
-      ${INPUT_REVIEWDOG_FLAGS}
+      "${reviewdog_flags[@]}"
 echo '::endgroup::'

```

Locations:

- `entrypoint.sh`

## Iteration Notes

### Iteration 1

**Fixes applied:** unsafe-shell, script-injection, prior-fix

**Notes:**

Changes in entrypoint.sh:
- The reviewdog and woke installers no longer get piped straight into sh. Each one is now saved to a mktemp file and then run as its own command (`sh "$script" -b ...`). I dropped the `-s --` from the old pipe form, so the arguments reach the script exactly as before.
- Both installer URLs now point at a fixed commit instead of a moving branch: reviewdog 7b8fe509242e4e884c4690d4ee17731675e0b861 (was master) and woke 5d52c1541ab7b5823531dd48144197dda342042e (was main). I got both hashes from git ls-remote. There is no checksum check; the fixed commit is the only verification.
- INPUT_WOKE_ARGS and INPUT_REVIEWDOG_FLAGS are now loaded into bash arrays with an unquoted assignment and a shellcheck SC2086/SC2206 directive, then expanded as "${arr[@]}". They split on whitespace and expand globs the same way upstream's unquoted variables did, and nothing in them gets run. I did not reuse the previous harden's xargs split: xargs honours quotes that upstream treated as plain text, so it would change the arguments.

Changes in action.yml:
- Put back the previous harden's description escape (\U0001F436).
- Quoted the entrypoint path: `"$GITHUB_ACTION_PATH/entrypoint.sh"`.

What I couldn't restore or test:
- The previous harden's action.yml diff added 17 lines that weren't shown in the patch, so I couldn't put them back.
- I didn't run the action, so none of this has been tried in a workflow run.

