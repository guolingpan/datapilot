# ads.ads_bi_short_play_content_retention_1d

## 业务说明

**定义**：统计短剧各集有效播放人数及消耗，用于分析短剧内容留存。

**使用场景**：内容运营和投放人员使用，用于评估短剧质量、各集流失率，从而优化剧集剪辑与投放策略。


### 指标含义

- `cost_amt` — 短剧相关的广告投放消耗总金额
- `watch_unt` — 发生过播放行为的去重用户数
- `unlock_unt` — 发生过剧集解锁行为的去重用户数
- `eff_watch_unt` — 产生有效播放行为的去重用户数
- `eff_watch_unt1` — 第1集产生有效播放的去重用户数
- `eff_watch_unt2` — 第2集产生有效播放的去重用户数
- `eff_watch_unt10` — 第10集产生有效播放的去重用户数
- `eff_watch_unt20` — 第20集产生有效播放的去重用户数
- `eff_watch_unt30` — 第30集产生有效播放的去重用户数
- `eff_watch_unt40` — 第40集产生有效播放的去重用户数


### 过滤条件含义

- `w1.eff_watch_cnt > 0 AND (VERSION_COMPARE(app_version, '1.2.5') >= 0 OR VERSION_COMPARE(app_version, '1.2.5') < 0 AND w2.total_episodes >= w1.episode)` → 筛选有效播放，并兼容新老版本集数逻辑


### 来源表作用

- `dim.dim_short_play_id_info` — 提供短剧基础维度信息
- `dwm.dwm_watch_user_play_time_real_1d` — 提供用户播放、解锁及有效播放明细
- `dwm.dwm_ad_advert_place_cost_1d` — 提供短剧广告投放消耗数据

---

文件：ads/ads_bi_short_play_content_retention_1d.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] `dim.dim_short_play_id_info`  别名 `t1`
    用到字段：short_play_code

  [LEFT] 内联子查询 `t2`
    来源表：dwm.dwm_watch_user_play_time_real_1d
    过滤条件：dt = '${date_var}' AND w1.eff_watch_cnt > 0 AND (VERSION_COMPARE(app_version, '1.2.5') >= 0 OR VERSION_COMPARE(app_version, '1.2.5') < 0 AND w2.total_episodes >= w1.episode)

  [LEFT] 内联子查询 `t3`
    来源表：dwm.dwm_watch_user_play_time_real_1d

  [LEFT] 内联子查询 `t4`
    来源表：dwm.dwm_ad_advert_place_cost_1d
    过滤条件：dt = '${date_var}'

**分组维度**：1 / 2

**输出指标（聚合）**：
  - `cost_amt` = `MAX(t4.cost_amt) AS cost_amt /* 消耗 */`
  - `watch_unt` = `COUNT(DISTINCT t3.watch_unt) AS watch_unt /* 播放用户数 */`
  - `unlock_unt` = `COUNT(DISTINCT t3.unlock_unt) AS unlock_unt /* 解锁用户数 */`
  - `eff_watch_unt` = `COUNT(DISTINCT t2.eff_watch_unt) AS eff_watch_unt /* 有效播放用户数 */`
  - `eff_watch_unt1` = `COUNT(DISTINCT CASE WHEN episode = 1 THEN t2.eff_watch_unt ELSE NULL END) AS eff_watch_unt1`
  - `eff_watch_unt2` = `COUNT(DISTINCT CASE WHEN episode = 2 THEN t2.eff_watch_unt ELSE NULL END) AS eff_watch_unt2`
  - `eff_watch_unt10` = `COUNT(DISTINCT CASE WHEN episode = 10 THEN t2.eff_watch_unt ELSE NULL END) AS eff_watch_unt10`
  - `eff_watch_unt20` = `COUNT(DISTINCT CASE WHEN episode = 20 THEN t2.eff_watch_unt ELSE NULL END) AS eff_watch_unt20`
  - `eff_watch_unt30` = `COUNT(DISTINCT CASE WHEN episode = 30 THEN t2.eff_watch_unt ELSE NULL END) AS eff_watch_unt30`
  - `eff_watch_unt40` = `COUNT(DISTINCT CASE WHEN episode = 40 THEN t2.eff_watch_unt ELSE NULL END) AS eff_watch_unt40`
  - `eff_watch_unt50` = `COUNT(DISTINCT CASE WHEN episode = 50 THEN t2.eff_watch_unt ELSE NULL END) AS eff_watch_unt50`
  - `eff_watch_unt60` = `COUNT(DISTINCT CASE WHEN episode = 60 THEN t2.eff_watch_unt ELSE NULL END) AS eff_watch_unt60`
  - `eff_watch_unt70` = `COUNT(DISTINCT CASE WHEN episode = 70 THEN t2.eff_watch_unt ELSE NULL END) AS eff_watch_unt70`
  - `eff_watch_unt80` = `COUNT(DISTINCT CASE WHEN episode = 80 THEN t2.eff_watch_unt ELSE NULL END) AS eff_watch_unt80`
  - `eff_watch_unt90` = `COUNT(DISTINCT CASE WHEN episode = 90 THEN t2.eff_watch_unt ELSE NULL END) AS eff_watch_unt90`
  - `eff_watch_unt100` = `COUNT(DISTINCT CASE WHEN episode = 100 THEN t2.eff_watch_unt ELSE NULL END) AS eff_watch_unt100`
  - `eff_watch_unt101` = `COUNT(DISTINCT CASE WHEN episode >= 101 THEN t2.eff_watch_unt ELSE NULL END) AS eff_watch_unt101`
  - `eff_watch_unt1_l15` = `COUNT(DISTINCT eff_watch_unt1_l15) AS eff_watch_unt1_l15`
  - `finish_play_unt` = `COUNT(DISTINCT finish_play_unt) AS finish_play_unt`

**全部来源表**：dim.dim_short_play_id_info