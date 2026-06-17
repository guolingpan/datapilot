# ads.ads_bi_short_play_content_td

## 业务说明

**定义**：统计短剧累计观看用户数、投放消耗及基础信息，面向短剧运营与投放分析。

**使用场景**：短剧运营与投放优化师使用，用于评估短剧前6集观看留存及投放成本，辅助制定买量策略与内容优化决策。


### 指标含义

- `total_episode` — 短剧更新或发行的最大总集数
- `release_time` — 短剧的最早首发上线时间
- `cost_amt` — 短剧累计广告投放总消耗金额
- `cost_net_amt` — 短剧累计广告投放净消耗金额
- `episode1_user_cnt` — 第1集累计去重观看用户数
- `episode2_user_cnt` — 第2集累计去重观看用户数
- `episode3_user_cnt` — 第3集累计去重观看用户数
- `episode4_user_cnt` — 第4集累计去重观看用户数
- `episode5_user_cnt` — 第5集累计去重观看用户数
- `episode6_user_cnt` — 第6集累计去重观看用户数


### 来源表作用

- `dwm.dwm_watch_user_reel_play_1d` — 提供用户每日观看短剧各集的明细数据
- `dwm.dwm_ad_advert_place_cost_1d` — 提供短剧每日广告投放消耗金额数据
- `dim.dim_short_play_id_info` — 提供短剧名称、类型、语言等基础属性
- `ads.ads_bi_short_play_content_td` — 提供历史截至T-1的累计指标用于滚动计算

---

文件：ads/ads_bi_short_play_content_td.sql
层级：ads

## CTE 血缘

### CTE: short_play_info

  [MAIN] `dwm.dwm_watch_user_reel_play_1d`
    用到字段：app_language, short_play_code, episode, user_id, dt
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwm.dwm_ad_advert_place_cost_1d`
    用到字段：app_language, short_play_code, cost_amt, cost_net_amt, dt
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dim.dim_short_play_id_info`
    用到字段：short_play_id, short_play_code, short_play_name, short_play_name_alias, origin_release_time, total_episodes, short_play_type, language_name

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t`
    来源表：short_play_info, ads.ads_bi_short_play_content_td
    过滤条件：dt = DATE(DATE_SUB('${date_var}', 1))

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8

**输出指标（聚合）**：
  - `total_episode` = `MAX(total_episode) AS total_episode`
  - `release_time` = `MIN(release_time) AS release_time`
  - `cost_amt` = `SUM(cost_amt) AS cost_amt`
  - `cost_net_amt` = `SUM(cost_net_amt) AS cost_net_amt`
  - `episode1_user_cnt` = `BITMAP_UNION(episode1_user_cnt) AS episode1_user_cnt`
  - `episode2_user_cnt` = `BITMAP_UNION(episode2_user_cnt) AS episode2_user_cnt`
  - `episode3_user_cnt` = `BITMAP_UNION(episode3_user_cnt) AS episode3_user_cnt`
  - `episode4_user_cnt` = `BITMAP_UNION(episode4_user_cnt) AS episode4_user_cnt`
  - `episode5_user_cnt` = `BITMAP_UNION(episode5_user_cnt) AS episode5_user_cnt`
  - `episode6_user_cnt` = `BITMAP_UNION(episode6_user_cnt) AS episode6_user_cnt`
  - `episode7_user_cnt` = `BITMAP_UNION(episode7_user_cnt) AS episode7_user_cnt`
  - `episode8_user_cnt` = `BITMAP_UNION(episode8_user_cnt) AS episode8_user_cnt`
  - `episode9_user_cnt` = `BITMAP_UNION(episode9_user_cnt) AS episode9_user_cnt`
  - `episode10_user_cnt` = `BITMAP_UNION(episode10_user_cnt) AS episode10_user_cnt`
  - `episode11_user_cnt` = `BITMAP_UNION(episode11_user_cnt) AS episode11_user_cnt`
  - `episode12_user_cnt` = `BITMAP_UNION(episode12_user_cnt) AS episode12_user_cnt`
  - `episode13_user_cnt` = `BITMAP_UNION(episode13_user_cnt) AS episode13_user_cnt`
  - `episode14_user_cnt` = `BITMAP_UNION(episode14_user_cnt) AS episode14_user_cnt`
  - `episode15_user_cnt` = `BITMAP_UNION(episode15_user_cnt) AS episode15_user_cnt`
  - `episode16_user_cnt` = `BITMAP_UNION(episode16_user_cnt) AS episode16_user_cnt`
  - `episode17_user_cnt` = `BITMAP_UNION(episode17_user_cnt) AS episode17_user_cnt`
  - `episode18_user_cnt` = `BITMAP_UNION(episode18_user_cnt) AS episode18_user_cnt`
  - `episode19_user_cnt` = `BITMAP_UNION(episode19_user_cnt) AS episode19_user_cnt`
  - `episode20_user_cnt` = `BITMAP_UNION(episode20_user_cnt) AS episode20_user_cnt`
  - `episode21_user_cnt` = `BITMAP_UNION(episode21_user_cnt) AS episode21_user_cnt`
  - `episode22_user_cnt` = `BITMAP_UNION(episode22_user_cnt) AS episode22_user_cnt`
  - `episode23_user_cnt` = `BITMAP_UNION(episode23_user_cnt) AS episode23_user_cnt`
  - `episode24_user_cnt` = `BITMAP_UNION(episode24_user_cnt) AS episode24_user_cnt`
  - `episode25_user_cnt` = `BITMAP_UNION(episode25_user_cnt) AS episode25_user_cnt`
  - `episode26_user_cnt` = `BITMAP_UNION(episode26_user_cnt) AS episode26_user_cnt`
  - `episode27_user_cnt` = `BITMAP_UNION(episode27_user_cnt) AS episode27_user_cnt`
  - `episode28_user_cnt` = `BITMAP_UNION(episode28_user_cnt) AS episode28_user_cnt`
  - `episode29_user_cnt` = `BITMAP_UNION(episode29_user_cnt) AS episode29_user_cnt`
  - `episode30_user_cnt` = `BITMAP_UNION(episode30_user_cnt) AS episode30_user_cnt`
  - `episode31_user_cnt` = `BITMAP_UNION(episode31_user_cnt) AS episode31_user_cnt`
  - `episode32_user_cnt` = `BITMAP_UNION(episode32_user_cnt) AS episode32_user_cnt`
  - `episode33_user_cnt` = `BITMAP_UNION(episode33_user_cnt) AS episode33_user_cnt`
  - `episode34_user_cnt` = `BITMAP_UNION(episode34_user_cnt) AS episode34_user_cnt`
  - `episode35_user_cnt` = `BITMAP_UNION(episode35_user_cnt) AS episode35_user_cnt`
  - `episode36_user_cnt` = `BITMAP_UNION(episode36_user_cnt) AS episode36_user_cnt`
  - `episode37_user_cnt` = `BITMAP_UNION(episode37_user_cnt) AS episode37_user_cnt`
  - `episode38_user_cnt` = `BITMAP_UNION(episode38_user_cnt) AS episode38_user_cnt`
  - `episode39_user_cnt` = `BITMAP_UNION(episode39_user_cnt) AS episode39_user_cnt`
  - `episode40_user_cnt` = `BITMAP_UNION(episode40_user_cnt) AS episode40_user_cnt`
  - `episode41_user_cnt` = `BITMAP_UNION(episode41_user_cnt) AS episode41_user_cnt`
  - `episode42_user_cnt` = `BITMAP_UNION(episode42_user_cnt) AS episode42_user_cnt`
  - `episode43_user_cnt` = `BITMAP_UNION(episode43_user_cnt) AS episode43_user_cnt`
  - `episode44_user_cnt` = `BITMAP_UNION(episode44_user_cnt) AS episode44_user_cnt`
  - `episode45_user_cnt` = `BITMAP_UNION(episode45_user_cnt) AS episode45_user_cnt`
  - `episode46_user_cnt` = `BITMAP_UNION(episode46_user_cnt) AS episode46_user_cnt`
  - `episode47_user_cnt` = `BITMAP_UNION(episode47_user_cnt) AS episode47_user_cnt`
  - `episode48_user_cnt` = `BITMAP_UNION(episode48_user_cnt) AS episode48_user_cnt`
  - `episode49_user_cnt` = `BITMAP_UNION(episode49_user_cnt) AS episode49_user_cnt`
  - `episode50_user_cnt` = `BITMAP_UNION(episode50_user_cnt) AS episode50_user_cnt`
  - `episode51_user_cnt` = `BITMAP_UNION(episode51_user_cnt) AS episode51_user_cnt`
  - `episode52_user_cnt` = `BITMAP_UNION(episode52_user_cnt) AS episode52_user_cnt`
  - `episode53_user_cnt` = `BITMAP_UNION(episode53_user_cnt) AS episode53_user_cnt`
  - `episode54_user_cnt` = `BITMAP_UNION(episode54_user_cnt) AS episode54_user_cnt`
  - `episode55_user_cnt` = `BITMAP_UNION(episode55_user_cnt) AS episode55_user_cnt`
  - `episode56_user_cnt` = `BITMAP_UNION(episode56_user_cnt) AS episode56_user_cnt`
  - `episode57_user_cnt` = `BITMAP_UNION(episode57_user_cnt) AS episode57_user_cnt`
  - `episode58_user_cnt` = `BITMAP_UNION(episode58_user_cnt) AS episode58_user_cnt`
  - `episode59_user_cnt` = `BITMAP_UNION(episode59_user_cnt) AS episode59_user_cnt`
  - `episode60_user_cnt` = `BITMAP_UNION(episode60_user_cnt) AS episode60_user_cnt`
  - `episode61_user_cnt` = `BITMAP_UNION(episode61_user_cnt) AS episode61_user_cnt`
  - `episode62_user_cnt` = `BITMAP_UNION(episode62_user_cnt) AS episode62_user_cnt`
  - `episode63_user_cnt` = `BITMAP_UNION(episode63_user_cnt) AS episode63_user_cnt`
  - `episode64_user_cnt` = `BITMAP_UNION(episode64_user_cnt) AS episode64_user_cnt`
  - `episode65_user_cnt` = `BITMAP_UNION(episode65_user_cnt) AS episode65_user_cnt`
  - `episode66_user_cnt` = `BITMAP_UNION(episode66_user_cnt) AS episode66_user_cnt`
  - `episode67_user_cnt` = `BITMAP_UNION(episode67_user_cnt) AS episode67_user_cnt`
  - `episode68_user_cnt` = `BITMAP_UNION(episode68_user_cnt) AS episode68_user_cnt`
  - `episode69_user_cnt` = `BITMAP_UNION(episode69_user_cnt) AS episode69_user_cnt`
  - `episode70_user_cnt` = `BITMAP_UNION(episode70_user_cnt) AS episode70_user_cnt`
  - `episode71_user_cnt` = `BITMAP_UNION(episode71_user_cnt) AS episode71_user_cnt`
  - `episode72_user_cnt` = `BITMAP_UNION(episode72_user_cnt) AS episode72_user_cnt`
  - `episode73_user_cnt` = `BITMAP_UNION(episode73_user_cnt) AS episode73_user_cnt`
  - `episode74_user_cnt` = `BITMAP_UNION(episode74_user_cnt) AS episode74_user_cnt`
  - `episode75_user_cnt` = `BITMAP_UNION(episode75_user_cnt) AS episode75_user_cnt`
  - `episode76_user_cnt` = `BITMAP_UNION(episode76_user_cnt) AS episode76_user_cnt`
  - `episode77_user_cnt` = `BITMAP_UNION(episode77_user_cnt) AS episode77_user_cnt`
  - `episode78_user_cnt` = `BITMAP_UNION(episode78_user_cnt) AS episode78_user_cnt`
  - `episode79_user_cnt` = `BITMAP_UNION(episode79_user_cnt) AS episode79_user_cnt`
  - `episode80_user_cnt` = `BITMAP_UNION(episode80_user_cnt) AS episode80_user_cnt`
  - `episode81_user_cnt` = `BITMAP_UNION(episode81_user_cnt) AS episode81_user_cnt`
  - `episode82_user_cnt` = `BITMAP_UNION(episode82_user_cnt) AS episode82_user_cnt`
  - `episode83_user_cnt` = `BITMAP_UNION(episode83_user_cnt) AS episode83_user_cnt`
  - `episode84_user_cnt` = `BITMAP_UNION(episode84_user_cnt) AS episode84_user_cnt`
  - `episode85_user_cnt` = `BITMAP_UNION(episode85_user_cnt) AS episode85_user_cnt`
  - `episode86_user_cnt` = `BITMAP_UNION(episode86_user_cnt) AS episode86_user_cnt`
  - `episode87_user_cnt` = `BITMAP_UNION(episode87_user_cnt) AS episode87_user_cnt`
  - `episode88_user_cnt` = `BITMAP_UNION(episode88_user_cnt) AS episode88_user_cnt`
  - `episode89_user_cnt` = `BITMAP_UNION(episode89_user_cnt) AS episode89_user_cnt`
  - `episode90_user_cnt` = `BITMAP_UNION(episode90_user_cnt) AS episode90_user_cnt`
  - `episode91_user_cnt` = `BITMAP_UNION(episode91_user_cnt) AS episode91_user_cnt`
  - `episode92_user_cnt` = `BITMAP_UNION(episode92_user_cnt) AS episode92_user_cnt`
  - `episode93_user_cnt` = `BITMAP_UNION(episode93_user_cnt) AS episode93_user_cnt`
  - `episode94_user_cnt` = `BITMAP_UNION(episode94_user_cnt) AS episode94_user_cnt`
  - `episode95_user_cnt` = `BITMAP_UNION(episode95_user_cnt) AS episode95_user_cnt`
  - `episode96_user_cnt` = `BITMAP_UNION(episode96_user_cnt) AS episode96_user_cnt`
  - `episode97_user_cnt` = `BITMAP_UNION(episode97_user_cnt) AS episode97_user_cnt`
  - `episode98_user_cnt` = `BITMAP_UNION(episode98_user_cnt) AS episode98_user_cnt`
  - `episode99_user_cnt` = `BITMAP_UNION(episode99_user_cnt) AS episode99_user_cnt`
  - `episode100_user_cnt` = `BITMAP_UNION(episode100_user_cnt) AS episode100_user_cnt`
  - `episode101_user_cnt` = `BITMAP_UNION(episode101_user_cnt) AS episode101_user_cnt`
  - `episode102_user_cnt` = `BITMAP_UNION(episode102_user_cnt) AS episode102_user_cnt`
  - `episode103_user_cnt` = `BITMAP_UNION(episode103_user_cnt) AS episode103_user_cnt`
  - `episode104_user_cnt` = `BITMAP_UNION(episode104_user_cnt) AS episode104_user_cnt`
  - `episode105_user_cnt` = `BITMAP_UNION(episode105_user_cnt) AS episode105_user_cnt`
  - `episode106_user_cnt` = `BITMAP_UNION(episode106_user_cnt) AS episode106_user_cnt`
  - `episode107_user_cnt` = `BITMAP_UNION(episode107_user_cnt) AS episode107_user_cnt`
  - `episode108_user_cnt` = `BITMAP_UNION(episode108_user_cnt) AS episode108_user_cnt`
  - `episode109_user_cnt` = `BITMAP_UNION(episode109_user_cnt) AS episode109_user_cnt`
  - `episode110_user_cnt` = `BITMAP_UNION(episode110_user_cnt) AS episode110_user_cnt`
  - `episode111_user_cnt` = `BITMAP_UNION(episode111_user_cnt) AS episode111_user_cnt`
  - `episode112_user_cnt` = `BITMAP_UNION(episode112_user_cnt) AS episode112_user_cnt`
  - `episode113_user_cnt` = `BITMAP_UNION(episode113_user_cnt) AS episode113_user_cnt`
  - `episode114_user_cnt` = `BITMAP_UNION(episode114_user_cnt) AS episode114_user_cnt`
  - `episode115_user_cnt` = `BITMAP_UNION(episode115_user_cnt) AS episode115_user_cnt`
  - `episode116_user_cnt` = `BITMAP_UNION(episode116_user_cnt) AS episode116_user_cnt`
  - `episode117_user_cnt` = `BITMAP_UNION(episode117_user_cnt) AS episode117_user_cnt`
  - `episode118_user_cnt` = `BITMAP_UNION(episode118_user_cnt) AS episode118_user_cnt`
  - `episode119_user_cnt` = `BITMAP_UNION(episode119_user_cnt) AS episode119_user_cnt`
  - `episode120_user_cnt` = `BITMAP_UNION(episode120_user_cnt) AS episode120_user_cnt`
  - `episode121_user_cnt` = `BITMAP_UNION(episode121_user_cnt) AS episode121_user_cnt`
  - `episode122_user_cnt` = `BITMAP_UNION(episode122_user_cnt) AS episode122_user_cnt`
  - `episode123_user_cnt` = `BITMAP_UNION(episode123_user_cnt) AS episode123_user_cnt`
  - `episode124_user_cnt` = `BITMAP_UNION(episode124_user_cnt) AS episode124_user_cnt`
  - `episode125_user_cnt` = `BITMAP_UNION(episode125_user_cnt) AS episode125_user_cnt`
  - `episode126_user_cnt` = `BITMAP_UNION(episode126_user_cnt) AS episode126_user_cnt`
  - `episode127_user_cnt` = `BITMAP_UNION(episode127_user_cnt) AS episode127_user_cnt`
  - `episode128_user_cnt` = `BITMAP_UNION(episode128_user_cnt) AS episode128_user_cnt`
  - `episode129_user_cnt` = `BITMAP_UNION(episode129_user_cnt) AS episode129_user_cnt`
  - `episode130_user_cnt` = `BITMAP_UNION(episode130_user_cnt) AS episode130_user_cnt`
  - `episode131_user_cnt` = `BITMAP_UNION(episode131_user_cnt) AS episode131_user_cnt`
  - `episode132_user_cnt` = `BITMAP_UNION(episode132_user_cnt) AS episode132_user_cnt`
  - `episode133_user_cnt` = `BITMAP_UNION(episode133_user_cnt) AS episode133_user_cnt`
  - `episode134_user_cnt` = `BITMAP_UNION(episode134_user_cnt) AS episode134_user_cnt`
  - `episode135_user_cnt` = `BITMAP_UNION(episode135_user_cnt) AS episode135_user_cnt`

**全部来源表**：dwm.dwm_watch_user_reel_play_1d | dwm.dwm_ad_advert_place_cost_1d | dim.dim_short_play_id_info