# ads.ads_bi_short_play_member_1d

## 业务说明

**定义**：统计短剧每日会员订阅、订单、广告收入及播放时长，用于短剧营收分析。

**使用场景**：运营和管理层使用，用于评估短剧吸金能力（充值、广告、会员）和用户粘性，优化短剧投放与变现策略。


### 指标含义

- `all_pay_user_cnt` — 总付费用户数（含首次订阅和下单用户去重）
- `pay_user_cnt` — 下单付费用户数（按用户去重）
- `first_pay_user_cnt` — 首次订阅会员的用户数（按用户去重）
- `all_income` — 总收入（含金币、首充、广告及会员分成）
- `coin_value` — 金币消耗或充值价值总额
- `first_pay_amt` — 首次订阅产生的美元收入总额
- `member_value_split` — 会员观看产生的按比例分成收入总额
- `reward_ad_income` — 用户观看激励广告产生的收入总额
- `all_seconds` — 用户观看短剧的总播放时长（秒）
- `boin_amt` — 赠送金币（Boin）的总金额


### 过滤条件含义

- `a.dt = '${date_var}' AND a.first_subscription = 1 AND status IN (1, 2, 5)` → 筛选当日首次订阅且状态有效的记录


### 来源表作用

- `dwd.dwd_trade_subscription_user_view` — 提供用户首次订阅会员及金额数据
- `dwd.dwd_trade_bs_order_view` — 提供用户下单购买及金币消耗数据
- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户观看激励广告的收入数据
- `dwm.dwm_watch_user_play_time_real_1d` — 提供用户观看短剧的播放时长数据
- `dim.dim_short_play_id_info` — 提供短剧基础属性维度信息

---

文件：ads/ads_bi_short_play_member_1d.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`
    来源表：dwd.dwd_trade_subscription_user_view
    过滤条件：a.dt = '${date_var}' AND a.first_subscription = 1 AND status IN (1, 2, 5)

  [LEFT] 内联子查询 `t2`
    来源表：dwd.dwd_trade_bs_order_view
    过滤条件：a.dt = '${date_var}' AND

  [LEFT] 内联子查询 `t3`
    来源表：dwm.dwm_ad_user_ad_revenue_1d
    过滤条件：dt = '${date_var}'

  [LEFT] 内联子查询 `t4`
    来源表：dwm.dwm_watch_user_play_time_real_1d
    过滤条件：dt = '${date_var}') AS t

  [LEFT] 内联子查询 `t5`

  [LEFT] 内联子查询 `t6`
    来源表：dim.dim_short_play_id_info

**分组维度**：1 / 2 / 3 / 4 / 5 / 6

**输出指标（聚合）**：
  - `all_pay_user_cnt` = `BITMAP_UNION(BITMAP_OR(COALESCE(first_subscrible_user_cnt, BITMAP_EMPTY()), COALESCE(order_user_cnt, BITMAP_EMPTY()))) AS all_pay_user_cnt`
  - `pay_user_cnt` = `BITMAP_UNION(order_user_cnt) AS pay_user_cnt`
  - `first_pay_user_cnt` = `BITMAP_UNION(first_subscrible_user_cnt) AS first_pay_user_cnt`
  - `all_income` = `COALESCE(SUM(coin_value), 0) + COALESCE(SUM(first_subscrible_dollar), 0) + COALESCE(SUM(reward_ad_income), 0) + COALESCE(SUM(member_split), 0) AS all_income`
  - `coin_value` = `COALESCE(SUM(coin_value), 0) AS coin_value`
  - `first_pay_amt` = `COALESCE(SUM(first_subscrible_dollar), 0) AS first_pay_amt`
  - `member_value_split` = `COALESCE(SUM(member_split), 0) AS member_value_split`
  - `reward_ad_income` = `COALESCE(SUM(reward_ad_income), 0) AS reward_ad_income`
  - `all_seconds` = `COALESCE(SUM(seconds), 0) AS all_seconds`
  - `boin_amt` = `COALESCE(SUM(boin_amt), 0) AS boin_amt`
  - `boin_cnt` = `COALESCE(SUM(boin_cnt), 0) AS boin_cnt`
  - `coin_amt` = `COALESCE(SUM(coin_amt), 0) AS coin_amt`
  - `coin_cnt` = `COALESCE(SUM(coin_cnt), 0) AS coin_cnt`
  - `refund_coin_amt` = `COALESCE(SUM(refund_coin_amt), 0) AS refund_coin_amt`
  - `refund_coin_cnt` = `COALESCE(SUM(refund_coin_cnt), 0) AS refund_coin_cnt`

**全部来源表**：