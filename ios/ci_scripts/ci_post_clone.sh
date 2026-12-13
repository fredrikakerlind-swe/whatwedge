#!/bin/sh
# Xcode Cloud kör det här skriptet direkt efter att repot klonats.
# Xcode-projektet checkas inte in utan skapas från project.yml med XcodeGen.
set -e
brew install xcodegen
cd "$CI_PRIMARY_REPOSITORY_PATH/ios"
xcodegen generate
