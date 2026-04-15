import json, urllib.request, akshare as ak
from datetime import datetime

idx_df = ak.stock_zh_index_spot_sina()
keys = {"sh000001":"上证指数","sh000300":"沪深300","sh000016":"上证50","sz399001":"深证成指","sz399006":"创业板指"}
indices = [{"name": keys.get(r["代码"],r["名称"]), "price": round(r["最新价"],2), "change": round(r["涨跌幅"],2)} for _,r in idx_df.iterrows() if r["代码"] in keys]

today = datetime.now().strftime("%Y%m%d")
try: zt = len(ak.stock_zt_pool_em(date=today))
except: zt = 0
try: dt = len(ak.stock_zt_pool_zbgc_em(date=today))
except: dt = 0

data = {"index": indices, "zt": zt, "dt": dt, "date": datetime.now().strftime("%Y年%m月%d日 %H:%M")}

APP_ID = "cli_a90b48af79b89bd3"
APP_SECRET = "UfjvAC01SAOeXtfU1tOD2edxCBurIJZN"
CHAT_ID = "oc_f2235f21517a2ba3c099b8acbdd160fd"

url = "https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal"
payload = json.dumps({"app_id": APP_ID, "app_secret": APP_SECRET}).encode()
req = urllib.request.Request(url, data=payload, headers={"Content-Type": "application/json"})
with urllib.request.urlopen(req, timeout=10) as resp:
    token = json.loads(resp.read().decode()).get("tenant_access_token")

lines = []
for idx in data["index"]:
    e = "🔴" if idx["change"] < 0 else "🟢"
    s = "+" if idx["change"] > 0 else ""
    lines.append(e + " **" + idx["name"] + "**: " + str(idx["price"]) + " (" + s + str(idx["change"]) + "%)")

card = {"config": {"wide_screen_mode": True}, "elements": [
    {"tag": "div", "text": {"tag": "lark_md", "content": "**📊 A股每日行情**"}},
    {"tag": "div", "text": {"tag": "lark_md", "content": data["date"]}},
    {"tag": "hr"},
    {"tag": "div", "text": {"tag": "lark_md", "content": "\n".join(lines)}},
    {"tag": "hr"},
    {"tag": "div", "text": {"tag": "lark_md", "content": "🔥 涨停 **" + str(data["zt"]) + "** 只 | ⚠️ 跌停 **" + str(data["dt"]) + "** 只"}},
    {"tag": "hr"},
    {"tag": "note", "text": {"tag": "lark_md", "content": "AKShare · " + data["date"]}}
]}

send_url = "https://open.feishu.cn/open-apis/im/v1/messages?receive_id_type=chat_id"
msg_payload = json.dumps({"receive_id": CHAT_ID, "msg_type": "interactive", "content": json.dumps(card)}).encode()
send_req = urllib.request.Request(send_url, data=msg_payload, headers={"Authorization": "Bearer " + token, "Content-Type": "application/json"}, method="POST")
with urllib.request.urlopen(send_req, timeout=15) as resp:
    r = json.loads(resp.read().decode())
    print("code=" + str(r.get("code")) + ", msg_id=" + str(r.get("data",{}).get("message_id","")))

# 定时调度入口
if __name__ == "__main__":
    import sys
    if len(sys.argv) > 1 and sys.argv[1] == "--brief":
        print("📊 A股日报 | 涨停" + str(data["zt"]) + "只 | 跌停" + str(data["dt"]) + "只")
        for idx in data["index"]:
            sign = "+" if idx["change"] > 0 else ""
            print("  " + idx["name"] + ": " + str(idx["price"]) + " (" + sign + str(idx["change"]) + "%)")
