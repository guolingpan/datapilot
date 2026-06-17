# ads.ads_bi_user_latest_active_td

## 业务说明

**定义**：统计全量用户的最新活跃时间，用于用户生命周期管理。

**使用场景**：运营和增长团队使用，用于判断用户流失状态、圈选沉默用户及制定精准唤醒策略。


### 指标含义

- `last_active_time` — 用户历史至今的最后一次活跃时间


### 过滤条件含义

- `QUALIFY ROW_NUMBER() OVER (PARTITIO...` → 获取用户最新的一次活跃记录


### 来源表作用

- `ads.ads_bi_user_latest_active_td` — 提供历史截至昨日的全量用户活跃状态
- `ads.ads_bi_user_latest_active_1d` — 提供当日最新活跃的用户增量数据

---

文件：ads/ads_bi_user_latest_active_td.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：ads.ads_bi_user_latest_active_td, ads.ads_bi_user_latest_active_1d
    过滤条件：dt = CAST(DATE_SUB('${date_var}', '1', DAY) AS DATE) UNION ALL SELECT user_id, last_active_time FROM ads.ads_bi_user_latest_active_1d WHERE dt = '${date_var}') AS a QUALIFY ROW_NUMBER() OVER (PARTITIO

**全部来源表**：