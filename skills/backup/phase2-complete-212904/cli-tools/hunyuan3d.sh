#!/bin/bash
API_KEY="sk-eHbFGYDO6Pe3i8PMd5PlDIUfYsWHCjBHJxEQakbYzS9DfElH"
API_SUBMIT="https://api.ai3d.cloud.tencent.com/v1/ai3d/submit"
API_QUERY="https://api.ai3d.cloud.tencent.com/v1/ai3d/query"

submit_task() {
    curl -s --location "$API_SUBMIT" \
        --header "Authorization: $API_KEY" \
        --header "Content-Type: application/json" \
        --data "{\"Prompt\": \"$1\", \"Model\": \"${2:-3.1}\"}"
}

query_task() {
    curl -s --location "$API_QUERY" \
        --header "Authorization: $API_KEY" \
        --header "Content-Type: application/json" \
        --data "{\"JobId\": \"$1\"}"
}

case "$1" in
    submit) submit_task "$2" "$3" | python3 -m json.tool ;;
    query) query_task "$2" | python3 -m json.tool ;;
    *) echo "用法: $0 submit 'Prompt' [3.0|3.1] / $0 query JobId" ;;
esac
