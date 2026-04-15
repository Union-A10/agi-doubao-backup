#!/usr/bin/env python3
import sys
import akshare as ak

# 插动项羃 def cmd_index():
    try:
        df = ak.stock_zh_index_spot_sina()
        print("~nb统�实名设计:")
        print(df.to_string(width=60, max_cols=3))
    except Exception as e:
        print(f"必用 |0: 
{e}")

# 量并中，登录之断-Python script
done