#!/bin/sh
# Copy the site folders the app needs into ios/web (not committed).
set -eu
cd "$(dirname "$0")/.."
rm -rf ios/web && mkdir ios/web
for folder in 1.4 1.4.1 1.4.2 1.4.3 1.4.4 1.4.5 reverse kaizo crashtestleveleditor crashtest1.4.4b \
    dimensions_v101 dimensions_qa_v7 dimensions_qa_v4 dimensions_qa_v3 src assets; do
  cp -R "$folder" ios/web/
done
