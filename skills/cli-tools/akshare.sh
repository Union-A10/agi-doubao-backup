#!/bin/bash
case "$1" in
index)
    python3 -c "import akshare as ak; df=ak.stock_zh_index_spot_sina(); print(df[['名称','最新价','涨跌幅']].head(6).to_string())"
    ;;
stock)
    if [ -z "$2" ]; then
        echo "请提供股票代码，如: akshare stock 000001"
        exit 1
    fi
    python3 -c "import akshare as ak; df=ak.stock_zh_a_hist(symbol='$2', period='daily', adjust='qfq').tail(5); print(df.to_string())"
    ;;
help|--help)
    echo "AKShare金融数据 v1.0"
    echo "用法: akshare {index|stock <代码>|help}"
    echo ""
    echo "示例:"
    echo "  akshare index       # 大盘指数"
    echo "  akshare stock 000001  # 平安银行"
    ;;
*)
    echo "用法: akshare {index|stock <代码>|help}"
    ;;
esac
