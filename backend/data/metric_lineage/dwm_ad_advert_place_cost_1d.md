# dwm.dwm_ad_advert_place_cost_1d

## 业务说明

**定义**：每日广告投放成本汇总表，包含按国家和App语言分摊的花费、展示与点击数据。

**使用场景**：广告投放优化师和运营人员使用，用于评估不同国家及语言的广告投放成本与转化效果，优化预算分配。


### 指标含义

- `spend` — 广告实际花费金额（含按语言分摊后的金额）
- `impressions` — 广告有效展示次数
- `gross_impressions` — 广告总展示次数
- `clicks` — 广告点击次数


### 过滤条件含义

- `event_name IN ('app_start', 'app_launch', 'interactive', 'active', 'active_user')` → 筛选用户的活跃相关事件
- `a.is_valid_report_v3 = 1` → 筛选V3版本的有效广告归因上报数据
- `NOT app_language IS NULL` → 剔除未获取到语言信息的用户
- `NOT campaign_id IS NULL AND campaign_id <> ''` → 剔除广告计划ID为空的无效数据
- `r.needs_distribution = 1` → 筛选需要按语言进行成本分摊的广告数据


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供用户活跃事件以提取App语言
- `dwd.dwd_ad_bs_ad_match_view` — 提供有效的广告归因匹配明细
- `dwd.dwd_ad_mg_ad_daily_report_view` — 提供广告计划维度的每日原始花费与展现数据

---

文件：dwm/dwm_ad_advert_place_cost_1d.sql
层级：dwm

## CTE 血缘

### CTE: fst_app_language

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：dt, user_id, app_language, server_time, event_name, event_id
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('app_start', 'app_launch', 'interactive', 'active', 'active_user')

### CTE: ad_match_user

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`  别名 `a`
    用到字段：dt, campaign_id, user_id, is_valid_report_v3
    过滤条件：WHERE a.dt = '${date_var}' AND a.is_valid_report_v3 = 1

  [MAIN] `fst_app_language`  别名 `b`
    用到字段：app_language, campaign_id, dt, user_id
    过滤条件：WHERE a.dt = '${date_var}' AND a.is_valid_report_v3 = 1

### CTE: lang_dis

  [MAIN] `ad_match_user`
    用到字段：app_language
    过滤条件：WHERE NOT app_language IS NULL

### CTE: base_data

  [MAIN] `ad_match_user`  别名 `b`
    用到字段：app_language, campaign_id, dt, country_code, unt, spend, impressions, gross_impressions, clicks, update_time

  [MAIN] `dwd.dwd_ad_mg_ad_daily_report_view`
    用到字段：dt, campaign_id, country_code, spend, impressions, gross_impressions, clicks, update_time
    过滤条件：WHERE dt = '${date_var}' AND /*   and spend > 0 */ NOT campaign_id IS NULL AND campaign_id <> ''

### CTE: dis_spend

  [MAIN] `base_data`  别名 `r`
    用到字段：dt, campaign_id, country_code, update_time, spend, impressions, gross_impressions, clicks, needs_distribution
    过滤条件：WHERE r.needs_distribution = 1

  [MAIN] `lang_dis`  别名 `l`
    用到字段：app_language, language_count, total_count
    过滤条件：WHERE r.needs_distribution = 1

### CTE: app_language_fix

  [MAIN] `base_data`
    用到字段：dt, campaign_id, country_code, app_language, spend, impressions, gross_impressions, clicks, update_time, needs_distribution
    过滤条件：WHERE needs_distribution = 0

  [MAIN] `dis_spend`
    用到字段：dt, campaign_id, country_code, app_language, spend, impressions, gross_impressions, clicks, update_time

### CTE: platform_ad_match

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：dt, campaign_id, platform, is_valid_report_v3
    过滤条件：WHERE dt = '${date_var}' AND /*   and campaign_id =120214391389520618 */ is_valid_report_v3 = 1 AND NOT campaign_id IS NULL AND campaign_id <> '' AND NOT platform IS NULL

### CTE: platform_rate

  [MAIN] `platform_ad_match`
    用到字段：dt, campaign_id, platform

  [MAIN] `app_language_fix`
    用到字段：dt, campaign_id
    过滤条件：WHERE NOT campaign_id IN (SELECT campaign_id FROM platform_ad_match GROUP BY 1)

### CTE: channel_rate

  [MAIN] `dim.dim_channel_fee_config_view`
    用到字段：rate, start_time, end_time, channel_type, channel
    过滤条件：WHERE '${date_var}' >= CAST(start_time AS DATE) AND '${date_var}' < CAST(end_time AS DATE) /*  当前跑数时间(即投放时间）在生效时间与结束时间之间 */ AND channel_type = 1

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `bs`

  [LEFT] 内联子查询 `op`
    来源表：dim.dim_mg_optimizer_view
    过滤条件：del_flag = 0 AND NOT optimizer_short_name IS NULL AND optimizer_short_name <> ''

  [LEFT] `channel_rate`  别名 `fix`
    用到字段：channel, rate
    JOIN ON：bs.channel = fix.channel /* and  bs.dt>=(fix.start_time) and bs.dt<date(fix.end_time)  --   投放时间大于等于生效时间，小于结束时间 */ /* ) bbb  group by  1 order by 1 */

**全部来源表**：dwd.dwd_flow_app_event_all_view | dwd.dwd_ad_bs_ad_match_view | fst_app_language | ad_match_user | dwd.dwd_ad_mg_ad_daily_report_view | base_data | lang_dis | dis_spend | platform_ad_match | app_language_fix | dim.dim_channel_fee_config_view | channel_rate