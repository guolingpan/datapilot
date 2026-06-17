# dwm.dwm_ad_material_cost_1d

## 业务说明

**定义**：统计每日广告素材在不同应用语言下的花费、展现和点击，用于素材成本分析。

**使用场景**：广告优化师和市场人员使用，用于评估不同素材和语言受众的获客成本，指导广告预算的优化分配。


### 指标含义

- `spend` — 广告素材的消耗金额（部分按语言分布拆分）
- `impressions` — 广告素材的曝光次数
- `clicks` — 广告素材的点击次数


### 过滤条件含义

- `event_name IN ('app_start', 'app_launch', 'interactive', 'active', 'active_user')` → 筛选用户启动和活跃类事件
- `a.is_valid_report_v3 = 1` → 仅保留有效的V3版本归因数据
- `NOT campaign_id IS NULL AND campaign_id <> ''` → 剔除广告计划ID为空的无效数据
- `r.needs_distribution = 1` → 筛选需要按语言比例拆分成本的数据


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供活跃用户的应用语言信息
- `dwd.dwd_ad_bs_ad_match_view` — 提供广告与用户的归因匹配关系
- `dwd.dwd_ad_mg_material_daily_report_view` — 提供广告素材的原始消耗和曝光点击数据

---

文件：dwm/dwm_ad_material_cost_1d.sql
层级：dwm

## CTE 血缘

### CTE: fst_app_language

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：dt, user_id, app_language, server_time, event_name, event_id
    过滤条件：WHERE dt = '2025-07-30' AND event_name IN ('app_start', 'app_launch', 'interactive', 'active', 'active_user')

### CTE: ad_match_user

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`  别名 `a`
    用到字段：dt, campaign_id, user_id, is_valid_report_v3
    过滤条件：WHERE a.dt = '2025-07-30' AND a.is_valid_report_v3 = 1

  [MAIN] `fst_app_language`  别名 `b`
    用到字段：app_language, campaign_id, dt, user_id
    过滤条件：WHERE a.dt = '2025-07-30' AND a.is_valid_report_v3 = 1

### CTE: lang_dis

  [MAIN] `ad_match_user`
    用到字段：app_language
    过滤条件：WHERE NOT app_language IS NULL

### CTE: base_data

  [MAIN] `ad_match_user`  别名 `b`
    用到字段：app_language, campaign_id, ad_id, unt, start_time_day, spend, impressions, clicks, update_time

  [MAIN] `dwd.dwd_ad_mg_material_daily_report_view`
    用到字段：campaign_id, ad_id, start_time_day, spend, impressions, clicks, update_time
    过滤条件：WHERE start_time_day = '2025-07-30' AND /*   and spend > 0 */ NOT campaign_id IS NULL AND campaign_id <> ''

### CTE: dis_spend

  [MAIN] `base_data`  别名 `r`
    用到字段：dt, campaign_id, ad_id, update_time, spend, impressions, clicks, needs_distribution
    过滤条件：WHERE r.needs_distribution = 1

  [MAIN] `lang_dis`  别名 `l`
    用到字段：app_language, language_count, total_count
    过滤条件：WHERE r.needs_distribution = 1

### CTE: app_language_fix

  [MAIN] `base_data`
    用到字段：dt, campaign_id, ad_id, app_language, spend, impressions, clicks, update_time, needs_distribution
    过滤条件：WHERE needs_distribution = 0

  [MAIN] `dis_spend`
    用到字段：dt, campaign_id, ad_id, app_language, spend, impressions, clicks, update_time

### CTE: platform_rate

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：dt, campaign_id, user_id, is_valid_report_v3, platform
    过滤条件：WHERE dt = '2025-07-30' AND /*   and campaign_id =120214391389520618 */ is_valid_report_v3 = 1 AND NOT campaign_id IS NULL AND campaign_id <> ''

### CTE: channel_rate

  [MAIN] `dim.dim_channel_fee_config_view`
    用到字段：rate, start_time, end_time, channel_type, channel
    过滤条件：WHERE '2025-07-30' >= CAST(start_time AS DATE) AND '2025-07-30' < CAST(end_time AS DATE) /*  当前跑数时间(即投放时间）在生效时间与结束时间之间 */ AND channel_type = 1

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `bs`

  [LEFT] 内联子查询 `op`
    来源表：dim.dim_mg_optimizer_view
    过滤条件：del_flag = 0 AND NOT optimizer_short_name IS NULL AND optimizer_short_name <> ''

  [LEFT] `channel_rate`  别名 `fix`
    用到字段：channel, rate
    JOIN ON：bs.channel = fix.channel

**全部来源表**：dwd.dwd_flow_app_event_all_view | dwd.dwd_ad_bs_ad_match_view | fst_app_language | ad_match_user | dwd.dwd_ad_mg_material_daily_report_view | base_data | lang_dis | dis_spend | dim.dim_channel_fee_config_view | channel_rate