#!/bin/sh
# Builds the site into public/, which is generated: it is wiped on every run.
# -Q keeps personal Emacs config out of the build.
set -e
cd "$(dirname "$0")"
rm -rf public
emacs -Q --script build-site.el
