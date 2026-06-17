# ads.ads_cms_short_play_ai_1h

## 业务说明

**定义**：统计短剧维度的小时级投放消耗、新增用户、播放及收入情况

**使用场景**：供短剧运营和投放人员使用，用于实时监控短剧ROI、买量成本及变现效果，及时调整投放策略


### 指标含义

- `watch` — 短剧实际播放总时长或次数
- `cost` — 短剧广告投放总消耗金额
- `new_user` — 短剧带来的有效新增用户数
- `all_income` — 短剧带来的总收入（含内购、订阅及广告变现）


### 过滤条件含义

- `event_name = 'play_time_real'` → 筛选实际播放时长事件
- `is_valid_report_v3 = 1` → 筛选有效的广告归因上报数据
- `order_status IN (2, 5)` → 筛选支付成功或已完成的订单
- `status IN (1, 2, 5)` → 筛选生效中或已完成的订阅记录
- `event_name = 'ad_revenue'` → 筛选广告变现收入事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供用户播放行为和广告变现事件明细
- `dwd.dwd_ad_mg_material_daily_report_view` — 提供广告素材维度的投放消耗金额
- `dim.dim_mg_campaign_info_view` — 提供广告计划与短剧的关联关系
- `dwd.dwd_ad_bs_ad_match_view` — 提供用户广告归因匹配明细
- `dim.dim_user_account_view` — 提供用户账户基础信息
- `dim.dim_short_play_info_view` — 提供短剧基础属性信息作为分析主维度
- `dim.dim_admob_amt_fix_rate_info` — 提供广告变现汇率及修正信息
- `dwd.dwd_trade_bs_order_view` — 提供用户单次购买订单明细
- `dwd.dwd_trade_subscription_user_view` — 提供用户订阅内购明细

---

文件：ads/ads_cms_short_play_ai_1h.sql
层级：ads

## CTE 血缘

### CTE: watch

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：user_id, server_time, event_extra, dt, event_name
    过滤条件：WHERE dt = '${date_var}' AND event_name = 'play_time_real'

### CTE: cost

  [MAIN] `dwd.dwd_ad_mg_material_daily_report_view`  别名 `a`
    用到字段：spend, campaign_id, start_time_day
    过滤条件：WHERE start_time_day = '${date_var}'

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `b`
    用到字段：short_play_code, create_time, campaign_id, start_time_day
    过滤条件：WHERE start_time_day = '${date_var}'

### CTE: new_user

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：short_play_code, create_time, user_id, dt, is_valid_report_v3
    过滤条件：WHERE dt = '${date_var}' AND is_valid_report_v3 = 1

  [MAIN] `dim.dim_user_account_view`  别名 `a`
    用到字段：create_time, user_id, short_play_id, dt
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dim.dim_short_play_info_view`  别名 `b`
    用到字段：short_play_code, short_play_id, dt
    过滤条件：WHERE dt = '${date_var}'

### CTE: all_income

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `a2`
    用到字段：short_play_code, campaign_id, ecpm, id, user_id, ad_id, create_time, create_time2, order_status, status, event_extra, app_version, dt, event_name, is_valid_report_v3

  [MAIN] `dim.dim_admob_amt_fix_rate_info`  别名 `t2`
    用到字段：ecpm, ad_unit, id, user_id, campaign_id, ad_id, create_time, create_time2, rate, dt, event_extra, country_code, app_version, event_name, is_valid_report_v3

  [MAIN] `dwd.dwd_trade_bs_order_view`  别名 `a`
    用到字段：create_time, campaign_id, dollar, ad_match_id, dt, order_status
    过滤条件：WHERE a.dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`  别名 `b`
    用到字段：id, order_status
    过滤条件：WHERE a.dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwd.dwd_trade_subscription_user_view`  别名 `a`
    用到字段：create_time, campaign_id, real_dollar, ad_match_id, dt, status
    过滤条件：WHERE a.dt = '${date_var}' AND status IN (1, 2, 5)

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：event_extra, app_version, dt, event_name
    过滤条件：WHERE dt = '${date_var}' AND event_name = 'ad_revenue'

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：watch

  [LEFT] `dim.dim_short_play_info_view`  别名 `b`
    用到字段：short_play_name, language_code, language_name, origin_release_time, label_name, short_play_code, create_time, campaign_id, short_play_id, id
    JOIN ON：a.short_play_code = b.short_play_code /* CREATE TABLE ads.`ads_cms_short_play_ai_1h` ( */ /*   `dt` date NOT NULL COMMENT "日期(事件时间）", */ /*   `hours` varchar(10) NOT NULL COMMENT "小时", */ /*   `short_play_code` varchar(100) NOT NULL COMMENT "短剧id", */ /*   `fst_episode_watch_unt` bitmap NULL COMMENT "首集观看人数", */ /*   `snd_episode_watch_unt` bitmap NULL COMMENT "次集观看人数", */ /*   `reach_lock_unt` bitmap NULL COMMENT "到达卡点人数", */ /*   `spend` decimal(20, 6) NULL COMMENT "小时短剧在投放侧的汇总消耗", */ /*   `new_unt` bitmap NULL COMMENT "小时短剧在投放侧的汇总新增用户", */ /*   `all_income` decimal(20, 6) NULL COMMENT "小时短剧在投放侧的会在DO收入", */ /*   `short_play_name` varchar(1048576) NULL COMMENT "短剧名称", */ /*   `language_code` varchar(1048576) NULL COMMENT "短剧语言", */ /*   `language_name` varchar(1048576) NULL COMMENT "短剧语言中文名称", */ /*   `origin_release_time` datetime NULL COMMENT "短剧上线时间", */ /*   `label_name`     varchar(1024) NULL COMMENT "短剧标签", */ /*   `etl_time` datetime NOT NULL COMMENT "etl时间" */ /* ) ENGINE=OLAP */ /* PRIMARY KEY(`dt`, `hours`, `short_play_code`) */ /* COMMENT "AI优化师-短剧" */ /* PARTITION BY date_trunc('day', dt) */ /* DISTRIBUTED BY HASH(`dt`, `hours`, `short_play_code`) BUCKETS 5 */

**全部来源表**：dwd.dwd_flow_app_event_all_view | dwd.dwd_ad_mg_material_daily_report_view | dim.dim_mg_campaign_info_view | dwd.dwd_ad_bs_ad_match_view | dim.dim_user_account_view | dim.dim_short_play_info_view | dim.dim_admob_amt_fix_rate_info | dwd.dwd_trade_bs_order_view | dwd.dwd_trade_subscription_user_view