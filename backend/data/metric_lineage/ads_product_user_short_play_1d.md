# ads.ads_product_user_short_play_1d

## 业务说明

**定义**：统计用户维度的短剧单日播放行为，用于分析短剧观看及转化情况。

**使用场景**：产品和运营团队使用，用于评估短剧吸引力、付费解锁转化率及完播率，辅助内容策略调整。


### 指标含义

- `fst_watch_tm` — 单日首次观看时间
- `lst_watch_tm` — 单日最后观看时间
- `watch_tm` — 单日累计观看时长或总次数
- `episode_cnt` — 单日观看的去重集数统计
- `is_cross_lock` — 是否解锁付费集（观看至锁定集之后）
- `is_finish_watch` — 是否完播（观看集数达到该剧总集数）
- `is_like` — 是否点赞（存在点赞行为记录即为1）
- `watch_cnt` — 单日累计播放次数总和


### 来源表作用

- `dwm.dwm_watch_user_play_time_real_1d` — 提供用户单日观看短剧的基础行为数据

---

文件：ads/ads_product_user_short_play_1d.sql
层级：ads

## CTE 血缘

### CTE: play_time_real

  [MAIN] `dwm.``  别名 `dwm_watch_user_play_time_real_1d`
    用到字段：watch_cnt

## 最终 SELECT 血缘

  [MAIN] `dwm.``  别名 `dwm_watch_user_play_time_real_1d`

**输出指标（聚合）**：
  - `fst_watch_tm` = `MIN(a.fst_tm) AS fst_watch_tm`
  - `lst_watch_tm` = `MIN(a.lst_tm) AS lst_watch_tm`
  - `watch_tm` = `SUM(a.watch_times) AS watch_tm`
  - `episode_cnt` = `BITMAP_AGG(a.episode) AS episode_cnt`
  - `is_cross_lock` = `MAX(CASE WHEN a.episode >= a.lock_begin + 1 THEN 1 ELSE 0 END) AS is_cross_lock`
  - `is_finish_watch` = `MAX(CASE WHEN a.episode >= b.total_episodes THEN 1 ELSE 0 END) AS is_finish_watch`
  - `is_like` = `MAX(CASE WHEN NOT c.user_id IS NULL THEN 1 ELSE 0 END) AS is_like`
  - `watch_cnt` = `SUM(watch_cnt) AS watch_cnt`

**全部来源表**：dwm.`