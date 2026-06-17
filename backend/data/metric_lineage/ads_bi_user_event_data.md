# ads.ads_bi_user_event_data

## 业务说明

**定义**：统计每日App各事件的活跃与新增用户数，支撑BI多维报表分析。

**使用场景**：产品运营和分析师用于监控App各版本、地区的用户活跃度及拉新转化效果，指导运营策略。


### 指标含义

- `active_unt` — 触发App事件的去重活跃用户数
- `active_new_unt` — 触发App事件的去重新增（当日注册）用户数


### 过滤条件含义

- `is_stat_report = 1` → 仅统计有效（需上报）的广告匹配数据


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端用户行为事件明细及活跃判定
- `dim.dim_user_account_view` — 提供用户国家平台等属性及新增判定
- `dwd.dwd_ad_bs_ad_match_view` — 提供广告匹配相关维度信息

---

文件：ads/ads_bi_user_event_data.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, event_name, app_version, user_id
    过滤条件：WHERE a.dt = '${date_var}'

  [LEFT] `dim.dim_user_account_view`  别名 `b`
    用到字段：platform, country_code, user_id, dt
    JOIN ON：a.user_id = b.user_id AND a.dt = b.dt

  [LEFT] 内联子查询 `c`
    来源表：dwd.dwd_ad_bs_ad_match_view
    过滤条件：is_stat_report = 1

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7

**输出指标（聚合）**：
  - `active_unt` = `COUNT(DISTINCT a.user_id) AS active_unt`
  - `active_new_unt` = `COUNT(DISTINCT b.user_id) AS active_new_unt`

**全部来源表**：dwd.dwd_flow_app_event_all_view | dim.dim_user_account_view