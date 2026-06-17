# ads.ads_bi_core_indicators

## 业务说明

**定义**：统计App短剧播放的核心指标，按小时聚合，用于BI报表展示。

**使用场景**：BI分析师和产品运营使用，用于监控短剧每小时播放趋势，辅助日常运营和流量策略调整。


### 指标含义

- `play_cnt` — 短剧播放次数（统计reel_play事件数）。


### 过滤条件含义

- `WHERE a.dt >= DATE_SUB('${date_var}', '1', DAY) AND a.dt <= '${date_var}' AND a.event_name = 'reel_play'` → 筛选最近两天的短剧播放事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端用户行为事件明细数据
- `reel_play` — 提取短剧播放事件的中间数据集

---

文件：ads/ads_bi_core_indicators.sql
层级：ads

## CTE 血缘

### CTE: reel_play

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, event_id, event_name, user_id, server_time
    过滤条件：WHERE a.dt >= DATE_SUB('${date_var}', '1', DAY) AND a.dt <= '${date_var}' AND a.event_name = 'reel_play'

## 最终 SELECT 血缘

  [MAIN] `reel_play`
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', '1', DAY) AND dt <= '${date_var}'

**分组维度**：dt / HOUR(server_time)

**输出指标（聚合）**：
  - `play_cnt` = `COUNT(event_id) AS play_cnt`

**全部来源表**：dwd.dwd_flow_app_event_all_view | reel_play