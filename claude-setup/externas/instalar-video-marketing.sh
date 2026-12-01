#!/usr/bin/env bash
# Instala no Mac as ferramentas e skills de vídeo para o marketing (lista "15 repos" do Instagram).
# Não sobrescreve skill que já exista em ~/.claude/skills (avisa e pula).
# Uso: bash ~/estudio-jf-config/claude-setup/externas/instalar-video-marketing.sh
set -euo pipefail

SKILLS="$HOME/.claude/skills"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$SKILLS"

FEITO=(); PULADO=()

# ---------- 1. Programas (Homebrew) ----------
if ! command -v brew >/dev/null; then
  echo "Homebrew não encontrado. Instale em https://brew.sh e rode de novo."; exit 1
fi
for p in yt-dlp ffmpeg node jq; do
  if command -v "$p" >/dev/null; then PULADO+=("$p (já instalado)")
  else brew install "$p" && FEITO+=("$p"); fi
done

# ---------- 2. Skills (versões fixas, conferidas em 30/11/2026) ----------
# repo | commit | pasta das skills dentro do repo
baixa() { # $1=repo $2=commit
  local d="$TMP/$(echo "$1" | tr / _)"
  git clone -q --filter=blob:none "https://github.com/$1" "$d"
  git -C "$d" -c advice.detachedHead=false checkout -q "$2"
  echo "$d"
}
copia() { # $1=pasta da skill  $2=nome
  if [ -e "$SKILLS/$2" ]; then PULADO+=("skill $2 (já existe)")
  else cp -R "$1" "$SKILLS/$2" && FEITO+=("skill $2"); fi
}

# Motion graphics: B-roll animado, explainers, efeitos sonoros, recorte de pessoa/produto (MIT)
d=$(baixa Barty-Bart/motion-graphics 3d83d987d658601d8a1269eb691622bdcd427335)
for s in motion-broll explainer-default explainer-engaging explainer-high-energy sound-effects object-separation; do
  copia "$d/skills/$s" "$s"
done

# Diretor de motion graphics (sem licença declarada: uso pessoal)
d=$(baixa mattypark/Motion-graphics-skill 5db5896235cb2894dab70a94e89d004dfc28d444)
copia "$d/skills/motion-video-director" motion-video-director

# Three.js: cenas 3D para web e vídeo (MIT)
d=$(baixa cloudai-x/threejs-skills 0e181866f095b5f06d005133876e926515390d95)
for s in "$d"/skills/*/; do copia "$s" "$(basename "$s")"; done

# Claude Shorts: corta vídeo longo em Shorts/Reels verticais (MIT) — usa o instalador do próprio repo
d=$(baixa agricidaniel/claude-shorts a369fad9d84287edbb8fa3ab515f268e770f683b)
if [ -e "$SKILLS/shorts" ]; then PULADO+=("skill shorts (já existe)")
else
  bash "$d/install.sh" >/dev/null && FEITO+=("skill shorts")
  echo "Instalando dependências do Shorts (Python em ~/.shorts-skill + Remotion). Pode demorar alguns minutos..."
  cp "$d/setup.sh" "$SKILLS/shorts/" && (cd "$SKILLS/shorts" && bash setup.sh) && FEITO+=("dependências do shorts") || PULADO+=("dependências do shorts (falhou; rode bash ~/.claude/skills/shorts/setup.sh)")
fi

# ---------- 3. Scrapling: coleta dados de sites (pesquisa de concorrentes, preços, referências) (BSD-3) ----------
# Biblioteca + skill oficial + servidor MCP no Claude Code. Python próprio em ~/.scrapling-venv.
SV="$HOME/.scrapling-venv"
if [ -x "$SV/bin/scrapling-mcp" ]; then PULADO+=("scrapling (já instalado)")
else
  brew list python@3.12 >/dev/null 2>&1 || brew install python@3.12
  "$(brew --prefix python@3.12)/bin/python3.12" -m venv "$SV"
  "$SV/bin/pip" install --quiet --upgrade pip
  "$SV/bin/pip" install --quiet "scrapling[ai]==0.5.2"
  "$SV/bin/scrapling" install && FEITO+=("scrapling 0.5.2 + navegadores")
fi
d=$(baixa D4Vinci/Scrapling b5f017b881784cb430fca4f2c9d499ce9ac0d1ad)
copia "$d/agent-skill/Scrapling-Skill" scrapling-official
if command -v claude >/dev/null; then
  if claude mcp list 2>/dev/null | grep -q '^scrapling'; then PULADO+=("MCP scrapling (já registrado)")
  else claude mcp add --scope user scrapling -- "$SV/bin/scrapling-mcp" && FEITO+=("MCP scrapling no Claude Code"); fi
else PULADO+=("MCP scrapling (comando claude não encontrado)"); fi

# ---------- 4. /watch (claude-video): o Claude "assiste" vídeos por link ou arquivo (MIT) ----------
# Baixa com yt-dlp, tira quadros com ffmpeg e usa a legenda do vídeo ou transcrição. Conferido em 30/11/2026 (commit 03ceb42).
if command -v claude >/dev/null; then
  if claude plugin list 2>/dev/null | grep -q 'watch@claude-video'; then PULADO+=("plugin /watch (já instalado)")
  else
    claude plugin marketplace add bradautomates/claude-video >/dev/null 2>&1 || true
    claude plugin install watch@claude-video && FEITO+=("plugin /watch") || PULADO+=("plugin /watch (falhou; dentro do Claude: /plugin marketplace add bradautomates/claude-video e /plugin install watch@claude-video)")
  fi
else PULADO+=("plugin /watch (comando claude não encontrado)"); fi

# ---------- Resumo ----------
echo; echo "== FEITO";  printf '  %s\n' "${FEITO[@]:-nada}"
echo "== PULADO"; printf '  %s\n' "${PULADO[@]:-nada}"
echo; echo "Reinicie o Claude Code para ele enxergar as skills novas."
