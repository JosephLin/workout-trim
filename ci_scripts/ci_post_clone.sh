#!/bin/sh
# Xcode Cloud runs this right after cloning, before it resolves dependencies or
# builds. WorkoutTrim.xcodeproj is gitignored (project.yml is the source of
# truth), so it must be generated here or there is nothing to build.
#
# Apple's rule is that ci_scripts sits "in the same directory as your Xcode
# project or workspace". xcodegen writes the project at the repo root, next to
# project.yml, so this directory is at the root too.
#
# Signing lives in Config/, not project.yml, so forks can build with their own
# team: Config/Signing.xcconfig has neutral defaults and includes the gitignored
# Config/Local.xcconfig. The Release workflow sets DEVELOPMENT_TEAM and
# PRODUCT_BUNDLE_IDENTIFIER as environment variables, and this rebuilds
# Local.xcconfig from them so the archive signs as the real app. Without both,
# it writes nothing and the build stays on the defaults (simulator-only), the
# same as a fresh fork. Don't move the team or bundle ID into project.yml.
set -ex

cd "$CI_PRIMARY_REPOSITORY_PATH"

if [ -n "${DEVELOPMENT_TEAM:-}" ] && [ -n "${PRODUCT_BUNDLE_IDENTIFIER:-}" ]; then
  printf 'DEVELOPMENT_TEAM = %s\nPRODUCT_BUNDLE_IDENTIFIER = %s\n' \
    "$DEVELOPMENT_TEAM" "$PRODUCT_BUNDLE_IDENTIFIER" > Config/Local.xcconfig
fi

command -v xcodegen >/dev/null || brew install xcodegen
xcodegen generate
