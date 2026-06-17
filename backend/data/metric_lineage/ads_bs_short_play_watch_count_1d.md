# ads.ads_bs_short_play_watch_count_1d

## 业务说明

**定义**：统计每日各短剧的播放量及有效播放人数，用于短剧播放效果评估。

**使用场景**：短剧运营和内容团队使用。用于监控短剧播放热度，评估内容吸引力，指导短剧推广策略及内容采购制作决策。


### 指标含义

- `play_count` — 每日短剧总播放次数（基于watch_cnt求和）
- `play_user_count` — 每日观看短剧的去重用户总数
- `effective_play_count` — 每日短剧的有效播放总次数
- `effective_play_user_count` — 每日产生有效播放的去重用户总数


### 过滤条件含义

- `NOT b.short_play_id IS NULL AND NOT b.short_play_name IS NULL` → 剔除短剧ID或名称为空的无效数据


### 来源表作用

- `dwm.dwm_watch_user_play_time_real_1d` — 提供用户每日观看短剧的播放明细
- `dim.dim_short_play_id_info` — 提供短剧ID、名称等基础维度信息

---

文件：ads/ads_bs_short_play_watch_count_1d.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] `dwm.dwm_watch_user_play_time_real_1d`  别名 `a`
    用到字段：short_play_code, user_id, dt, eff_watch_cnt
    过滤条件：WHERE a.dt = '${date_var}' AND NOT b.short_play_id IS NULL AND NOT b.short_play_name IS NULL

  [LEFT] `dim.dim_short_play_id_info`  别名 `b`
    用到字段：short_play_id, short_play_name, short_play_code
    JOIN ON：a.short_play_code = b.short_play_code

**分组维度**：1 / 2 / 3 / 4

**输出指标（聚合）**：
  - `play_count` = `SUM(watch_cnt) AS play_count`
  - `play_user_count` = `COUNT(DISTINCT a.user_id) AS play_user_count`
  - `effective_play_count` = `SUM(eff_watch_cnt) AS effective_play_count`
  - `effective_play_user_count` = `COUNT(DISTINCT CASE WHEN a.eff_watch_cnt > 0 THEN a.user_id ELSE NULL END) AS effective_play_user_count`

**全部来源表**：dwm.dwm_watch_user_play_time_real_1d | dim.dim_short_play_id_info