# ads.ads_bi_short_play_recharge

## 业务说明

**定义**：统计各国家及语言的短剧充值与订阅总营收，用于营收分析。

**使用场景**：运营与管理层使用，分析各国家及语言的短剧营收表现，评估盈利能力，指导内容采购与投放策略。


### 指标含义

- `all_pay` — 短剧总营收，包含成功的单次订单充值与订阅金额


### 过滤条件含义

- `WHERE NOT a.short_play_id IS NULL` → 剔除未关联具体短剧的账户数据
- `WHERE order_status IN (2, 5)` → 仅统计支付成功或已完成的订单
- `WHERE status IN (1, 2, 5)` → 仅统计生效或成功的订阅记录
- `WHERE NOT sp.short_play_id IS NULL AND NOT sp.fst_language_code IS NULL AND NOT pi.country_code IS NULL` → 剔除短剧、语言或国家缺失的脏数据


### 来源表作用

- `dim.dim_user_account_view` — 提供用户账户及基础属性信息
- `dwm.dwm_trade_user_order_1d` — 提供用户单次充值订单的金额数据
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户订阅带来的营收数据
- `pay_info` — 汇总订单与订阅的有效支付基础数据
- `dim.dim_short_play_id_info` — 提供短剧的语言和编码等维度信息

---

文件：ads/ads_bi_short_play_recharge.sql
层级：ads

## CTE 血缘

### CTE: pay_info

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：country_code, dollar, user_id, campaign_id, short_play_id, pay_amt, order_status, status
    过滤条件：WHERE NOT a.short_play_id IS NULL

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：user_id, campaign_id, short_play_id, pay_amt, order_status
    过滤条件：WHERE order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：user_id, campaign_id, short_play_id, pay_amt, status
    过滤条件：WHERE status IN (1, 2, 5)

## 最终 SELECT 血缘

  [MAIN] `pay_info`  别名 `pi`
    用到字段：country_code, all_pay, short_play_id
    过滤条件：WHERE NOT sp.short_play_id IS NULL AND NOT sp.fst_language_code IS NULL AND NOT pi.country_code IS NULL

  [LEFT] `dim.dim_short_play_id_info`  别名 `sp`
    用到字段：short_play_id, fst_language_code, short_play_code
    JOIN ON：pi.short_play_id = sp.short_play_id

**全部来源表**：dim.dim_user_account_view | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | pay_info | dim.dim_short_play_id_info