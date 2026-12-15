#!/usr/bin/env bash
# Publica a versão de AVALIAÇÃO do site no GitHub Pages: https://tohz0.github.io/grupobb-site/
#
# Monta o ramo gh-pages a partir do main, sem mexer no main (que é a versão oficial, para grupobb.com.br):
#   - caminhos que começam com "/" (404.html e obrigado.html) passam a apontar para /grupobb-site/,
#     porque no GitHub Pages o site fica numa subpasta;
#   - o site fica fora do Google: robots.txt bloqueia tudo e as páginas ganham <meta name="robots" content="noindex">;
#   - sai a pasta scripts/ (não faz parte do site) e entra o .nojekyll (o GitHub Pages serve os arquivos como estão).
#
# Uso (na pasta do site): bash scripts/publicar-avaliacao.sh
set -euo pipefail
cd "$(dirname "$0")/.."

BASE=/grupobb-site
TMP="$(mktemp -d)"
trap 'git worktree remove --force "$TMP/pages" 2>/dev/null || true; rm -rf "$TMP"' EXIT

git fetch -q origin || true
git worktree add -q --detach "$TMP/pages" main
cd "$TMP/pages"

rm -rf scripts
touch .nojekyll
printf 'User-agent: *\nDisallow: /\n' > robots.txt
rm -f sitemap.xml

python3 - "$BASE" <<'EOF'
import re, sys
base = sys.argv[1]
for f in ['404.html', 'obrigado.html']:
    s = open(f, encoding='utf-8').read()
    # href="/", src="/img/...", url(/...) etc. → com a subpasta do GitHub Pages
    s = re.sub(r'(href|src|srcset)="/(?!/)', lambda m: f'{m.group(1)}="{base}/', s)
    s = re.sub(r'(, )/(img|fontes|css)/', lambda m: f'{m.group(1)}{base}/{m.group(2)}/', s)
    open(f, 'w', encoding='utf-8').write(s)
# todas as páginas: fora do Google
for f in ['index.html', '404.html', 'obrigado.html']:
    s = open(f, encoding='utf-8', newline='').read()
    nl = '\r\n' if '\r\n' in s else '\n'
    tag = '<meta name="robots" content="noindex, nofollow">'
    s = re.sub(r'<meta name="robots" content="noindex">', tag, s)
    if tag not in s:
        s = s.replace('<meta charset="UTF-8">', '<meta charset="UTF-8">' + nl + tag + '  <!-- versão de avaliação (GitHub Pages) -->', 1)
    open(f, 'w', encoding='utf-8', newline='').write(s)
EOF

# commit sem pai e sem ramo local: o gh-pages só guarda a versão publicada mais recente
git add -A
COMMIT=$(git commit-tree "$(git write-tree)" -m "Versão de avaliação (gerada de main $(git rev-parse --short main))")
git push -q -f origin "$COMMIT:refs/heads/gh-pages"
echo "Publicado no ramo gh-pages a partir de main $(git rev-parse --short main)."
echo "Endereço: https://tohz0.github.io$BASE/"
