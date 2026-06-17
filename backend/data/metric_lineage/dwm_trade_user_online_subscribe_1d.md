# dwm.dwm_trade_user_online_subscribe_1d

## 业务说明

**定义**：统计每日有效订阅用户明细及首末次订阅时间，用于订阅业务分析。

**使用场景**：运营和产品人员使用，用于分析各维度每日有效订阅用户规模，评估订阅产品健康度及营销效果。


### 指标含义

- `fst_tm` — 用户在该统计维度下的首次订阅创建时间
- `lst_tm` — 用户在该统计维度下的最后一次订阅创建时间


### 过滤条件含义

- `WHERE status = 1` → 筛选处于有效状态的订阅记录
- `a.status = 1 AND CAST(a.start_time AS DATE) <= dt_range.dt AND CAST(a.end_time AS DATE) >= dt_range.dt` → 筛选在统计日期当天处于有效订阅期内的记录


### 来源表作用

- `dwd.dwd_trade_subscription_user_view` — 提供用户订阅明细、状态及起止时间
- `se` — 提取有效订阅记录用于生成日期范围
- `dt_range` — 生成有效订阅覆盖的连续日期序列
- `dim.dim_user_account_view` — 提供用户账户基础维度信息

---

文件：dwm/dwm_trade_user_online_subscribe_1d.sql
层级：dwm

## CTE 血缘

### CTE: se

  [MAIN] `dwd.dwd_trade_subscription_user_view`
    用到字段：status, start_time, end_time
    过滤条件：WHERE status = 1

### CTE: dt_range

  [MAIN] `se`
    用到字段：start_dt, end_dt

## 最终 SELECT 血缘

  [MAIN] `dt_range`
    用到字段：dt

  [LEFT] `dwd.dwd_trade_subscription_user_view`  别名 `a`
    用到字段：user_id, product_id, platform, country_code, source, app_version, campaign_id, ad_match_id, short_play_id, short_play_code, episode, end_time, create_time, status, start_time
    JOIN ON：a.status = 1 AND CAST(a.start_time AS DATE) <= dt_range.dt AND CAST(a.end_time AS DATE) >= dt_range.dt

  [LEFT] `dim.dim_user_account_view`  别名 `b`
    用到字段：create_time, device_id, country_code, platform, short_play_id, user_id
    JOIN ON：a.user_id = b.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16 / 17 / 18 / 19 / 20 / 21

**输出指标（聚合）**：
  - `fst_tm` = `MIN(a.create_time) AS fst_tm`
  - `lst_tm` = `MAX(a.create_time) AS lst_tm`

**全部来源表**：dwd.dwd_trade_subscription_user_view | se | dt_range | dim.dim_user_account_view