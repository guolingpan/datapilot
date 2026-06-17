# ads.ads_bi_short_play_perspective_kanban_1d

## 业务说明

**定义**：统计每日各短剧的新增用户等指标，用于短剧业务看板展示。

**使用场景**：短剧运营和投放人员使用。用于评估各短剧的获客能力、广告归因效果及自然量占比，辅助优化投放策略。


### 过滤条件含义

- `is_valid_report_v3 = 1 /* 注意条件，v3的规则 */ AND NOT campaign_id IS NULL AND campaign_id <> ''` → 筛选符合v3规则且有广告计划的有效数据
- `NOT user_id IN (SELECT user_id FROM dwd.dwd_ad_bs_ad_match_view WHERE dt = '${date_var}' AND is_valid_report_v3 = 1 /* 注意条件，v3的规则 */ AND NOT campaign_id IS NULL AND campaign_id <> '' GROUP BY 1)` → 排除已广告归因用户，获取自然新增用户


### 来源表作用

- `dwd.dwd_ad_bs_ad_match_view` — 提供广告归因明细，识别广告带来的新用户
- `dim.dim_user_account_view` — 提供全量用户信息，识别非广告自然新增用户
- `dim.dim_short_play_id_info` — 提供短剧维度信息，将短剧code映射为ID

---

文件：ads/ads_bi_short_play_perspective_kanban_1d.sql
层级：ads

## CTE 血缘

### CTE: new_user

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：dt, user_id, short_play_code, campaign_id, is_valid_report_v3
    过滤条件：WHERE dt = '${date_var}' AND is_valid_report_v3 = 1 /* 注意条件，v3的规则 */ AND NOT campaign_id IS NULL AND campaign_id <> ''

  [MAIN] `dim.dim_user_account_view`
    用到字段：dt, user_id, campaign_id, is_valid_report_v3
    过滤条件：WHERE dt = '${date_var}' AND NOT user_id IN (SELECT user_id FROM dwd.dwd_ad_bs_ad_match_view WHERE dt = '${date_var}' AND is_valid_report_v3 = 1 /* 注意条件，v3的规则 */ AND NOT campaign_id IS NULL AND campaign_id <> '' GROUP BY 1)

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

  [LEFT] `dim.dim_short_play_id_info`  别名 `t2`
    用到字段：short_play_id, short_play_code
    JOIN ON：t1.short_play_code = t2.short_play_code

**全部来源表**：dwd.dwd_ad_bs_ad_match_view | dim.dim_user_account_view | dim.dim_short_play_id_info