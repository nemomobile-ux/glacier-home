#!/bin/bash
# Builds glacier-home with the test programs and runs ctest; GitHub CI runs it in .github/workflows/tests.yml.
# There are no unit tests yet (tests/ only holds the lock screen preview app), so this checks that everything builds.
# Add the asan and valgrind variants (see lipstick's tests/ci.sh) together with the first unit test.
# Usage: tests/ci.sh plain [BUILD_DIR]
set -e
cd "$(dirname "$0")/.."
VARIANT=$1
BUILD_DIR=${2:-build}
if [ "$VARIANT" != plain ]; then
    echo "Usage: $0 plain [BUILD_DIR]" >&2
    exit 2
fi
set -x
cmake -S . -B "$BUILD_DIR" -G Ninja -DCMAKE_BUILD_TYPE=Debug -DBUILD_TESTS=ON
cmake --build "$BUILD_DIR"
ctest --test-dir "$BUILD_DIR" --output-on-failure
