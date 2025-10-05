#!/bin/bash
# ==========================================
#  Script TeraBox → M3U com subpastas
# ==========================================

REMOTE="terabox"        # Remote do TeraBox no Rclone
PORT="8080"             # Porta do servidor HTTP
OUTPUT="lista.m3u"      # Nome do arquivo M3U
FILMES_DIR="Filmes"     # Pasta de filmes
SERIES_DIR="Series"     # Pasta de séries

# ===============================
# Passo 1: Configurar Rclone
# ===============================
if ! rclone listremotes | grep -q "$REMOTE:"; then
    echo "⚡ Rclone não configurado para $REMOTE. Abra a configuração:"
    rclone config
fi

# ===============================
# Passo 2: Iniciar servidor HTTP
# ===============================
SERVER_URL="http://$(hostname -I | awk '{print $1}'):$PORT"
if ! pgrep -f "rclone serve http $REMOTE" > /dev/null; then
    echo "🚀 Iniciando servidor Rclone em $SERVER_URL..."
    nohup rclone serve http "$REMOTE:" --addr :$PORT --vfs-cache-mode full > /dev/null 2>&1 &
    sleep 2
fi
echo "📡 Servidor rodando em: $SERVER_URL"

# ===============================
# Passo 3: Criar arquivo M3U
# ===============================
echo "#EXTM3U" > "$OUTPUT"

gerar_m3u() {
    local PASTA="$1"
    local GRUPO="$2"

    echo "📝 Gerando lista para $GRUPO..."

    # Lista todos os arquivos, incluindo subpastas
    rclone lsf "$REMOTE:$PASTA" --files-only --recursive | while read -r FILE; do
        EXT="${FILE##*.}"
        if [[ "$EXT" =~ ^(mp4|mkv|avi)$ ]]; then
            # Formata o nome: substitui '/' por ' - ' para subpastas
            NAME=$(echo "$FILE" | sed 's/\// - /g' | sed "s/\.$EXT//")
            URL="$SERVER_URL/$PASTA/$FILE"
            echo "#EXTINF:-1 group-title=\"$GRUPO\",$NAME" >> "$OUTPUT"
            echo "$URL" >> "$OUTPUT"
        fi
    done
}

# Gerar listas
gerar_m3u "$FILMES_DIR" "Filmes"
gerar_m3u "$SERIES_DIR" "Séries"

echo "✅ Lista M3U criada: $OUTPUT"
echo "🌐 Acesse os vídeos via: $SERVER_URL"
