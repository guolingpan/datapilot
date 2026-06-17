# ads.ads_bi_short_play_member_td

## 业务说明

**定义**：统计各短剧历史至今的累计收入、付费用户及观看指标，用于短剧整体表现评估。

**使用场景**：短剧运营和管理层使用，用于评估短剧长期盈利能力及用户转化效果，指导内容采买与制作决策。


### 指标含义

- `short_play_name` — 取最新记录的短剧名称
- `short_play_name_alias` — 取最新记录的短剧别名
- `short_play_type` — 取最新记录的短剧类型
- `language_name` — 取最新记录的短剧语言名称
- `all_pay_user_cnt` — 历史至今累计总付费去重用户数
- `pay_user_cnt` — 历史至今累计付费去重用户数
- `first_pay_user_cnt` — 历史至今累计首次付费去重用户数
- `all_income` — 历史至今累计总收入金额
- `coin_value` — 历史至今累计消耗的金币总价值
- `first_pay_amt` — 历史至今累计首次付费总金额
- `member_value_split` — 历史至今累计分摊的会员价值总额
- `reward_ad_income` — 历史至今累计激励广告总收入
- `all_seconds` — 历史至今累计总观看时长（秒）
- `boin_amt` — 历史至今累计消耗的赠币总金额
- `boin_cnt` — 历史至今累计消耗的赠币总次数
- `coin_amt` — 历史至今累计消耗的金币总金额
- `coin_cnt` — 历史至今累计消耗的金币总次数
- `refund_coin_amt` — 历史至今累计退款金币总金额
- `refund_coin_cnt` — 历史至今累计退款金币总次数


### 过滤条件含义

- `dt <= '${date_var}'` → 限定统计日期及以前，用于计算历史累计值


### 来源表作用

- `ads.ads_bi_short_play_member_1d` — 提供每日短剧各项指标数据，用于累加计算

---

文件：ads/ads_bi_short_play_member_td.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t`
    来源表：ads.ads_bi_short_play_member_1d
    过滤条件：dt <= '${date_var}'

**分组维度**：1 / 2

**输出指标（聚合）**：
  - `short_play_name` = `MAX(CASE WHEN rnk = 1 THEN short_play_name ELSE NULL END) AS short_play_name`
  - `short_play_name_alias` = `MAX(CASE WHEN rnk = 1 THEN short_play_name_alias ELSE NULL END) AS short_play_name_alias`
  - `short_play_type` = `MAX(CASE WHEN rnk = 1 THEN short_play_type ELSE NULL END) AS short_play_type`
  - `language_name` = `MAX(CASE WHEN rnk = 1 THEN language_name ELSE NULL END) AS language_name`
  - `all_pay_user_cnt` = `BITMAP_UNION(all_pay_user_cnt) AS all_pay_user_cnt`
  - `pay_user_cnt` = `BITMAP_UNION(pay_user_cnt) AS pay_user_cnt`
  - `first_pay_user_cnt` = `BITMAP_UNION(first_pay_user_cnt) AS first_pay_user_cnt`
  - `all_income` = `SUM(all_income) AS all_income`
  - `coin_value` = `SUM(coin_value) AS coin_value`
  - `first_pay_amt` = `SUM(first_pay_amt) AS first_pay_amt`
  - `member_value_split` = `SUM(member_value_split) AS member_value_split`
  - `reward_ad_income` = `SUM(reward_ad_income) AS reward_ad_income`
  - `all_seconds` = `SUM(all_seconds) AS all_seconds`
  - `boin_amt` = `SUM(boin_amt) AS boin_amt`
  - `boin_cnt` = `SUM(boin_cnt) AS boin_cnt`
  - `coin_amt` = `SUM(coin_amt) AS coin_amt`
  - `coin_cnt` = `SUM(coin_cnt) AS coin_cnt`
  - `refund_coin_amt` = `SUM(refund_coin_amt) AS refund_coin_amt`
  - `refund_coin_cnt` = `SUM(refund_coin_cnt) AS refund_coin_cnt`

**全部来源表**：