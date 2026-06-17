# dwm.dwm_trade_user_order_1d

## 业务说明

**定义**：统计用户每日交易订单汇总数据，用于分析用户充值与消费表现。

**使用场景**：运营与财务人员使用，用于监控每日营收、评估用户付费意愿及核算净收入，辅助制定商业化策略。


### 指标含义

- `pay_cnt` — 支付次数，按用户ID统计的订单数量
- `pay_amt` — 支付总金额，用户支付的美元总额
- `pay_net_amt` — 支付净收入，优先取实际净收入，历史数据按支付金额的85%估算
- `fst_tm` — 首次支付时间，统计周期内最早的支付时间
- `lst_tm` — 最后支付时间，统计周期内最晚的支付时间


### 来源表作用

- `dwd.dwd_trade_bs_order_view` — 提供交易订单基础明细及金额数据
- `dim.dim_user_account_view` — 提供用户账户维度的基础属性信息
- `ods.ods_mg_sku_product` — 提供商品(SKU)的名称等基础信息

---

文件：dwm/dwm_trade_user_order_1d.sql
层级：dwm


## 最终 SELECT 血缘

  [MAIN] `dwd.dwd_trade_bs_order_view`  别名 `a`
    用到字段：user_id, sku_id, sku_type, order_type, platform, order_status, app_version, app_language, campaign_id, campaign_id_v5, ad_match_id, ad_match_id_v5, short_play_id, episode, country_code, pay_time, dollar, real_dollar_net

  [LEFT] `dim.dim_user_account_view`  别名 `b`
    用到字段：create_time, device_id, country_code, platform, short_play_id, user_id
    JOIN ON：a.user_id = b.user_id

  [LEFT] `ods.ods_mg_sku_product`  别名 `c`
    用到字段：product_name, id
    JOIN ON：a.sku_id = c.id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16 / 17 / 18 / 19 / 20 / 21 / 22 / 23 / 24

**输出指标（聚合）**：
  - `pay_cnt` = `COUNT(a.user_id) AS pay_cnt`
  - `pay_amt` = `SUM(a.dollar) AS pay_amt`
  - `pay_net_amt` = `SUM(COALESCE(a.real_dollar_net, a.dollar * 0.85)) AS pay_net_amt /*  2025-05-15增加了净收入字段，历史数据默认按充值数据*0.85来算 */`
  - `fst_tm` = `MIN(a.pay_time) AS fst_tm`
  - `lst_tm` = `MAX(a.pay_time) AS lst_tm`

**全部来源表**：dwd.dwd_trade_bs_order_view | dim.dim_user_account_view | ods.ods_mg_sku_product