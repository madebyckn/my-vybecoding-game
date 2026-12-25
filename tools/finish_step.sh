#!/usr/bin/env bash
set -euo pipefail
branch=$(git branch --show-current)
[[ $branch =~ ^step-[0-9]+-[A-Za-z0-9_-]+$ ]] || { echo "Выбери ветку хода step-*"; exit 1; }
[[ -z $(git status --porcelain) ]] || { echo "Проверь незаписанные изменения"; exit 1; }
git fetch --no-tags origin refs/heads/main
git merge-base --is-ancestor FETCH_HEAD HEAD || { echo "Сначала объедини изменения из main"; exit 1; }
[[ $(git rev-parse FETCH_HEAD) != $(git rev-parse HEAD) ]] || { echo "main уже обновлена"; exit 0; }
git log --format='%h %an %s' FETCH_HEAD..HEAD
git push --atomic origin "HEAD:refs/heads/$branch" HEAD:refs/heads/main
