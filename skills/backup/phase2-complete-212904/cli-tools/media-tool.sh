#!/bin/bash
set -e
cmd=$1; shift

case "$cmd" in
    resize)  # media-tool.sh resize input output width height
        convert "$1" -resize "${3}x${4}" "$2" && echo "OK: $2" ;;
    thumb)   # media-tool.sh thumb input output width
        convert "$1" -resize "${3}x${3}^" -gravity center -extent "${3}x${3}" -quality 85 "$2" && echo "OK: $2" ;;
    format)  # media-tool.sh format input output
        convert "$1" "$2" && echo "OK: $2" ;;
    info)    # media-tool.sh info file
        identify -verbose "$1" | grep -E "Geometry|Depth|Filesize" ;;
    extract-audio) # media-tool.sh extract-audio input.mp4 output.mp3
        ffmpeg -i "$1" -vn -acodec libmp3lame -q:a 2 "$2" -y 2>/dev/null && echo "OK: $2" || echo "Error: no audio or convert failed" ;;
    thumbnail) # media-tool.sh thumbnail input.mp4 output.jpg [time]
        ffmpeg -i "$1" -ss "${3:-00:00:01}" -vframes 1 "$2" -y 2>/dev/null && echo "OK: $2" || echo "Error: thumbnail failed" ;;
    help|--help|-h|"") 
        echo "用法: media-tool.sh <命令> [参数]"
        echo "命令: resize thumb format info extract-audio thumbnail help"
        echo ""
        echo "示例:"
        echo "  media-tool.sh resize input.jpg output.jpg 800 600"
        echo "  media-tool.sh thumb input.jpg output.jpg 300"
        echo "  media-tool.sh extract-audio video.mp4 audio.mp3"
        echo "  media-tool.sh thumbnail video.mp4 thumb.jpg 00:00:02"
        ;;
esac
