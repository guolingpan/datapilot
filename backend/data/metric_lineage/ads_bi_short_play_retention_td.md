# ads.ads_bi_short_play_retention_td

## 业务说明

**定义**：统计各短剧的各集观看人数及完播人数，用于短剧留存与漏斗分析。

**使用场景**：内容运营和产品团队使用，用于评估短剧吸引力、定位用户流失节点，优化内容与投放策略。


### 指标含义

- `complete_unt` — 短剧完播人数（观看最大集数≥总集数）
- `watch_unt` — 短剧总观看人数
- `fst_episode_watch_unt` — 短剧首集观看人数
- `fst_eff_episode_watch_unt` — 短剧首集有效观看人数
- `episode_2_watch_unt` — 短剧第2集观看人数
- `episode_10_watch_unt` — 短剧第10集观看人数
- `episode_20_watch_unt` — 短剧第20集观看人数
- `episode_30_watch_unt` — 短剧第30集观看人数
- `episode_40_watch_unt` — 短剧第40集观看人数
- `episode_50_watch_unt` — 短剧第50集观看人数
- `episode_60_watch_unt` — 短剧第60集观看人数
- `episode_70_watch_unt` — 短剧第70集观看人数
- `episode_80_watch_unt` — 短剧第80集观看人数
- `episode_90_watch_unt` — 短剧第90集观看人数
- `episode_more100_watch_unt` — 短剧100集以上观看人数


### 过滤条件含义

- `newe.max_episode >= total_episodes` → 筛选出观看至最终集的完播用户


### 来源表作用

- `dws.dws_watch_user_short_play_new_episode_td` — 提供用户观看最大集数，用于计算完播人数
- `dim.dim_short_play_id_info` — 提供短剧名称、语言、总集数等基础属性
- `dws.dws_watch_short_play_td` — 提供短剧各特定集数的观看人数汇总数据

---

文件：ads/ads_bi_short_play_retention_td.sql
层级：ads

## CTE 血缘

### CTE: complete

  [MAIN] `dws.dws_watch_user_short_play_new_episode_td`  别名 `newe`
    用到字段：dt, short_play_code, user_id, max_episode, total_episodes
    过滤条件：WHERE dt = '${date_var}' AND newe.max_episode >= total_episodes

  [MAIN] `dim.dim_short_play_id_info`  别名 `sp`
    用到字段：short_play_code, user_id, dt, total_episodes
    过滤条件：WHERE dt = '${date_var}' AND newe.max_episode >= total_episodes

### CTE: result

  [MAIN] `complete`
    用到字段：complete_unt, dt, short_play_code, fst_episode_watch_unt, watch_unt, fst_eff_episode_watch_unt, episode_2_watch_unt, episode_10_watch_unt, episode_20_watch_unt, episode_30_watch_unt, episode_40_watch_unt, episode_50_watch_unt, episode_60_watch_unt, episode_70_watch_unt, episode_80_watch_unt, episode_90_watch_unt, episode_more100_watch_unt

  [MAIN] `dws.dws_watch_short_play_td`
    用到字段：dt, short_play_code, watch_unt, fst_episode_watch_unt, fst_eff_episode_watch_unt, episode_2_watch_unt, episode_10_watch_unt, episode_20_watch_unt, episode_30_watch_unt, episode_40_watch_unt, episode_50_watch_unt, episode_60_watch_unt, episode_70_watch_unt, episode_80_watch_unt, episode_90_watch_unt, episode_more100_watch_unt
    过滤条件：WHERE dt = '${date_var}'

## 最终 SELECT 血缘

  [MAIN] `dim.dim_short_play_id_info`  别名 `t1`
    用到字段：short_play_code, short_play_name, language_name, short_play_type, total_episodes, pub_time

  [LEFT] `result`
    用到字段：short_play_code
    JOIN ON：t1.short_play_code = result.short_play_code

**全部来源表**：dws.dws_watch_user_short_play_new_episode_td | dim.dim_short_play_id_info | complete | dws.dws_watch_short_play_td | result