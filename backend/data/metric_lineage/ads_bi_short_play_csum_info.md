# ads.ads_bi_short_play_csum_info

## 业务说明

**定义**：统计短剧特定金币解锁消费与广告成本汇总，用于短剧ROI分析。

**使用场景**：短剧运营和商业化团队使用，用于评估短剧广告变现效率及用户解锁成本，优化投放策略。


### 指标含义

- `total_unlock_cnt` — 特定条件下的短剧总解锁次数
- `total_ad_cost` — 关联广告位的总消耗成本


### 过滤条件含义

- `unlock.unlock_method = 2 AND bonus.gold_type = 1 AND bonus.source = 11` → 筛选看广告获取的免费金币解锁记录


### 来源表作用

- `dwd.dwd_csum_bs_drama_unlock_view` — 提供短剧解锁及金币消耗明细
- `dwm.dwm_ad_advert_place_cost_1d` — 提供广告位的日均消耗成本数据

---

文件：ads/ads_bi_short_play_csum_info.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwd.dwd_csum_bs_drama_unlock_view
    过滤条件：unlock.unlock_method = 2 AND bonus.gold_type = 1 AND bonus.source = 11 AND dt = '${date_var}'

  [OUTER] 内联子查询 `b`
    来源表：dwm.dwm_ad_advert_place_cost_1d
    过滤条件：a.dt = '${date_var}'

**全部来源表**：