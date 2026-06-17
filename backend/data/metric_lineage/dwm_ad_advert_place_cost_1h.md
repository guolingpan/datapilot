# dwm.dwm_ad_advert_place_cost_1h

## 业务说明

**定义**：统计广告计划及广告位的小时级消耗数据，用于短剧投放实时监控。

**使用场景**：广告优化师和投放主管使用，用于实时监控各渠道、短剧的广告消耗进度，及时调整投放策略和预算。


### 过滤条件含义

- `is_valid_report_v3 = 1 AND NOT campaign_id IS NULL AND campaign_id <> ''` → 仅保留有效且关联了广告计划的数据


### 来源表作用

- `dwd.dwd_ad_bs_ad_match_view` — 提供广告匹配及消耗的基础明细数据
- `dim.dim_mg_campaign_info_view` — 补充广告计划关联的短剧及渠道等维度信息

---

文件：dwm/dwm_ad_advert_place_cost_1h.sql
层级：dwm

## CTE 血缘

### CTE: rate

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：dt, campaign_id, user_id, is_valid_report_v3, platform
    过滤条件：WHERE dt = '${date_var}' /* and dt<=date_add('${date_var}',interval 1 day ) -- and month(create_time)=month('${date_var}') */ AND /*   and campaign_id =120214391389520618 */ is_valid_report_v3 = 1 AND NOT campaign_id IS NULL AND campaign_id <> ''

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`

  [LEFT] `dim.dim_mg_campaign_info_view`  别名 `b`
    用到字段：campaign_name, channel, invest, optimizer, short_play_id, short_play_code, account_id, campaign_id
    JOIN ON：a.campaign_id = b.campaign_id

**全部来源表**：dwd.dwd_ad_bs_ad_match_view | dim.dim_mg_campaign_info_view