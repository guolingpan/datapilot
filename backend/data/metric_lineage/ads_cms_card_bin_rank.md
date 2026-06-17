# ads.ads_cms_card_bin_rank

## 业务说明

**定义**：统计各银行卡BIN的支付成功与拒付情况，用于评估卡BIN质量排行。

**使用场景**：风控与支付运营人员使用，通过监控各卡BIN的支付成功量与拒付率，优化支付路由策略或拦截高风险卡BIN。


### 指标含义

- `success_pay_cnt` — 支付成功订单数（指定成功状态的订单总数）
- `refuse_pay_cnt` — 拒付订单数（支付成功且发生争议的订单数）
- `rate` — 拒付率（拒付订单数占支付成功订单数的比例）


### 来源表作用

- `dwd.dwd_trade_third_pay_order_view` — 提供第三方支付订单明细及状态数据

---

文件：ads/ads_cms_card_bin_rank.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] `dwd.dwd_trade_third_pay_order_view`

**分组维度**：1 / 2

**输出指标（聚合）**：
  - `success_pay_cnt` = `COUNT(CASE WHEN order_status IN (2, 3, 8, 4, 5) THEN 1 ELSE NULL END) AS success_pay_cnt`
  - `refuse_pay_cnt` = `COUNT(CASE WHEN dispute_status > 0 AND order_status IN (2, 3, 8, 4, 5) THEN 1 ELSE NULL END) AS refuse_pay_cnt`
  - `rate` = `COALESCE(ROUND(COUNT(CASE WHEN dispute_status > 0 AND order_status IN (2, 3, 8, 4, 5) THEN 1 ELSE NULL END) / NULLIF(COUNT(CASE WHEN order_status IN (2, 3, 8, 4, 5) THEN 1 ELSE NULL END), 0), 4), 0) A`

**全部来源表**：dwd.dwd_trade_third_pay_order_view