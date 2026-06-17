# ads.ads_bi_audiences_third_pay_data_1d

## 业务说明

**定义**：每日受众（人群包）维度的第三方支付及各阶订阅转化数据报表。

**使用场景**：运营和商业化团队使用，用于评估不同人群包的付费转化、订阅续费效果，以优化投放与变现策略。


### 指标含义

- `pay_unt` — 支付总人数（按用户ID去重统计）
- `pay_cnt` — 支付总次数
- `pay_amt` — 支付总金额
- `1_sub_unt` — 首次订阅人数
- `2_sub_unt` — 第2次订阅人数
- `3_sub_unt` — 第3次订阅人数
- `4_sub_unt` — 第4次订阅人数
- `5_sub_unt` — 第5次订阅人数
- `6_sub_unt` — 第6次订阅人数
- `7_sub_unt` — 第7次订阅人数
- `8_sub_unt` — 第8次订阅人数
- `9_sub_unt` — 第9次订阅人数
- `10_sub_unt` — 第10次订阅人数
- `over_10_sub_unt` — 历史订阅次数大于10次的人数
- `re_pay_unt` — 复购或续订人数
- `re_pay_cnt` — 复购或续订次数
- `re_pay_amt` — 复购或续订金额


### 来源表作用

- `dwd.dwd_flow_app_audiences_event_view` — 提供受众事件明细，用于关联用户归属
- `内联子查询 a` — 提供用户维度的底层支付与订阅明细数据

---

文件：ads/ads_bi_audiences_third_pay_data_1d.sql
层级：ads

## CTE 血缘

### CTE: au

  [MAIN] `dwd.dwd_flow_app_audiences_event_view`
    用到字段：dt, user_id, audience_id, event_time
    过滤条件：WHERE dt = '${date_var}' /* and user_id in(13750613  ,37886329) */

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`

  [LEFT] `au`  别名 `b`
    用到字段：audience_id, dt, user_id, gp_sku_id, product_id
    JOIN ON：a.dt = b.dt AND a.user_id = b.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10

**输出指标（聚合）**：
  - `pay_unt` = `COUNT(DISTINCT a.user_id) AS pay_unt`
  - `pay_cnt` = `SUM(a.pay_cnt) AS pay_cnt`
  - `pay_amt` = `SUM(a.pay_amt) AS pay_amt`
  - `1_sub_unt` = `SUM("1_sub_unt") AS "1_sub_unt" /* 首订人数 */`
  - `2_sub_unt` = `SUM("2_sub_unt") AS "2_sub_unt" /* 2订人数 */`
  - `3_sub_unt` = `SUM("3_sub_unt") AS "3_sub_unt" /* 3订人数 */`
  - `4_sub_unt` = `SUM("4_sub_unt") AS "4_sub_unt" /* 4订人数 */`
  - `5_sub_unt` = `SUM("5_sub_unt") AS "5_sub_unt" /* 5订人数 */`
  - `6_sub_unt` = `SUM("6_sub_unt") AS "6_sub_unt" /* 6订人数 */`
  - `7_sub_unt` = `SUM("7_sub_unt") AS "7_sub_unt" /* 7订人数 */`
  - `8_sub_unt` = `SUM("8_sub_unt") AS "8_sub_unt" /* 8订人数 */`
  - `9_sub_unt` = `SUM("9_sub_unt") AS "9_sub_unt" /* 9订人数 */`
  - `10_sub_unt` = `SUM("10_sub_unt") AS "10_sub_unt" /* 10订人数 */`
  - `over_10_sub_unt` = `SUM(over_10_sub_unt) AS over_10_sub_unt /* 大于10订人数 */`
  - `re_pay_unt` = `SUM(re_pay_unt) AS re_pay_unt`
  - `re_pay_cnt` = `SUM(re_pay_cnt) AS re_pay_cnt`
  - `re_pay_amt` = `SUM(re_pay_amt) AS re_pay_amt`
  - `2_reten_unt` = `SUM("2_reten_unt") AS "2_reten_unt" /* 留存指标 */`
  - `3_reten_unt` = `SUM("3_reten_unt") AS "3_reten_unt"`
  - `4_reten_unt` = `SUM("4_reten_unt") AS "4_reten_unt"`
  - `5_reten_unt` = `SUM("5_reten_unt") AS "5_reten_unt"`
  - `6_reten_unt` = `SUM("6_reten_unt") AS "6_reten_unt"`
  - `7_reten_unt` = `SUM("7_reten_unt") AS "7_reten_unt"`
  - `8_reten_unt` = `SUM("8_reten_unt") AS "8_reten_unt"`
  - `9_reten_unt` = `SUM("9_reten_unt") AS "9_reten_unt"`
  - `10_reten_unt` = `SUM("10_reten_unt") AS "10_reten_unt"`
  - `over_10_reten_unt` = `SUM(over_10_reten_unt) AS over_10_reten_unt`

**全部来源表**：dwd.dwd_flow_app_audiences_event_view | au