# ads.ads_bi_short_play_hot_1d

## 业务说明

**定义**：统计每日短剧播放热度及收入表现，用于短剧热度榜单与趋势分析。

**使用场景**：内容与运营团队使用。用于监控短剧每日播放热度及收入表现，辅助制定内容推荐、投流策略及评估变现能力。


### 指标含义

- `SUM(play_cnt)` — 短剧在统计周期内的总播放次数。
- `SUM(play_cnt_diff)` — 短剧播放量较前一天的增长量。
- `SUM(vip_income)` — 短剧在统计周期内带来的VIP会员收入总和。


### 过滤条件含义

- `a.dt >= DATE_ADD('${date_var}', -1, 'DAY') AND a.dt <= '${date_var}'` → 获取当日及前一日数据用于计算增量。


### 来源表作用

- `dwm.dwm_watch_user_reel_play_1d` — 提供短剧每日播放量及收入等事实明细。
- `dim.dim_short_play_id_info` — 关联短剧ID、语言等基础属性维度。

---

文件：ads/ads_bi_short_play_hot_1d.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwm.dwm_watch_user_reel_play_1d
    过滤条件：a.dt >= DATE_ADD('${date_var}', -1, 'DAY') AND a.dt <= '${date_var}'

  [LEFT] `dim.dim_short_play_id_info`  别名 `b`
    用到字段：short_play_id, fst_language_code, short_play_code
    JOIN ON：a.short_play_code = b.short_play_code

**分组维度**：1 / 2 / 3

**输出指标（聚合）**：
  - `SUM(play_cnt)` = `SUM(play_cnt)`
  - `SUM(play_cnt_diff)` = `SUM(play_cnt_diff)`
  - `SUM(vip_income)` = `SUM(vip_income)`

**全部来源表**：dim.dim_short_play_id_info