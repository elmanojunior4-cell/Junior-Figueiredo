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

# ---------- Resumo ----------
echo; echo "== FEITO";  printf '  %s\n' "${FEITO[@]:-nada}"
echo "== PULADO"; printf '  %s\n' "${PULADO[@]:-nada}"
echo; echo "Reinicie o Claude Code para ele enxergar as skills novas."
