#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
本地生成支付宝 App 支付 orderString，用于 DHPaySDK Demo 真机测试支付功能。

orderString 是支付宝 App 支付（alipay.trade.app.pay）的下单串，**纯本地用应用私钥
签名生成，不需要请求支付宝网关**。把生成结果填进 Demo 的 alipayCredential 即可在真机
拉起支付宝完成真实付款。

================ 准备（一次性）================
1. 登录 https://open.alipay.com ，进入「网页&移动应用」里你的 App（或先用沙箱：
   控制台 → 研发服务 → 沙箱）。
2. 拿到 APPID（沙箱在「沙箱应用」页）。
3. 用支付宝官方「密钥工具」生成 RSA2 密钥对，把【应用私钥】粘到下面 APP_PRIVATE_KEY，
   并把对应【应用公钥】配置到支付宝后台。
4. 确认 App 已签约「App 支付」产品（正式环境需要；沙箱默认可用）。

注意（iOS 真机）：
- 正式环境：设备装正式支付宝 App，用真实 APPID + 真实买家账号，可小额(0.01)真实扣款。
- 沙箱环境：App 支付的沙箱钱包以 Android 为主，iOS 沙箱支持有限；iOS 优先用正式环境小额测试。

================ 运行 ================
  pip3 install cryptography
  python3 tools/gen_alipay_order.py --amount 0.01 --subject "测试商品"

把打印出的 orderString 整段复制，替换 Demo（DHViewController.m / DHSwiftExample.swift）里的
"ALIPAY_ORDER_STRING"。
"""

import argparse
import base64
import json
import sys
import time
from datetime import datetime
from urllib.parse import quote_plus

# ======================= 在这里填你的支付宝参数 =======================
APPID = ""  # 例如沙箱 APPID "9021000xxxxxxxxx"
# 应用私钥（PKCS#8 或 PKCS#1，PEM；可带或不带 -----BEGIN----- 头）
APP_PRIVATE_KEY = """
"""
# 可选：支付结果异步通知地址（仅服务端到账判断用，客户端测试可留空）
NOTIFY_URL = ""
# ===================================================================


def _load_private_key(pem_text):
    try:
        from cryptography.hazmat.primitives import serialization
    except ImportError:
        sys.exit("缺少依赖，请先运行：pip3 install cryptography")

    pem = pem_text.strip()
    if not pem:
        sys.exit("APP_PRIVATE_KEY 为空，请先在脚本顶部填入支付宝【应用私钥】。")

    # 纯 base64（无 PEM 头）时，按 PKCS#8 包装
    if "-----BEGIN" not in pem:
        body = "\n".join(pem[i:i + 64] for i in range(0, len(pem), 64))
        pem = f"-----BEGIN PRIVATE KEY-----\n{body}\n-----END PRIVATE KEY-----"

    return serialization.load_pem_private_key(pem.encode(), password=None)


def build_order_string(appid, private_key, out_trade_no, total_amount, subject, notify_url=""):
    from cryptography.hazmat.primitives import hashes
    from cryptography.hazmat.primitives.asymmetric import padding

    biz_content = {
        "out_trade_no": out_trade_no,
        "total_amount": total_amount,
        "subject": subject,
        "product_code": "QUICK_MSECURITY_PAY",
    }
    params = {
        "app_id": appid,
        "method": "alipay.trade.app.pay",
        "charset": "utf-8",
        "sign_type": "RSA2",
        "timestamp": datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
        "version": "1.0",
        "biz_content": json.dumps(biz_content, separators=(",", ":"), ensure_ascii=False),
    }
    if notify_url:
        params["notify_url"] = notify_url

    # 待签名串：key 升序，原始值，& 连接
    sign_source = "&".join(f"{k}={params[k]}" for k in sorted(params))
    signature = private_key.sign(sign_source.encode("utf-8"), padding.PKCS1v15(), hashes.SHA256())
    params["sign"] = base64.b64encode(signature).decode()

    # orderString：每个 value 做 URL 编码
    return "&".join(f"{k}={quote_plus(params[k])}" for k in sorted(params))


def main():
    parser = argparse.ArgumentParser(description="生成支付宝 App 支付 orderString")
    parser.add_argument("--amount", default="0.01", help="金额（元），默认 0.01")
    parser.add_argument("--subject", default="DHPaySDK 测试商品", help="商品标题")
    parser.add_argument("--out-trade-no", default="", help="商户订单号，默认按时间戳生成")
    args = parser.parse_args()

    if not APPID.strip():
        sys.exit("APPID 为空，请先在脚本顶部填入支付宝 APPID。")

    out_trade_no = args.out_trade_no or f"DHPAY{int(time.time())}"
    private_key = _load_private_key(APP_PRIVATE_KEY)
    order_string = build_order_string(APPID, private_key, out_trade_no, args.amount, args.subject, NOTIFY_URL)

    print("\n===== orderString（整段复制，填进 Demo 的 alipayCredential）=====\n")
    print(order_string)
    print(f"\n（订单号 out_trade_no = {out_trade_no}，金额 = {args.amount} 元）")


if __name__ == "__main__":
    main()
