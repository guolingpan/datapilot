# dwm.dwm_ad_brand_ad_impression_1d

## 业务说明

**定义**：统计每日品牌广告的曝光情况，用于分析品牌广告的展现效果。

**使用场景**：商业化团队和广告运营使用，用于评估品牌广告的每日曝光量和触达用户规模，辅助广告结算与效果复盘。


### 指标含义

- `impression_cnt` — 品牌广告曝光总次数（按事件数累加计算）
- `impression_uv` — 品牌广告曝光总人数（按user_id去重计算）


### 过滤条件含义

- `event_name IN ('brand_ad_impression')` → 仅筛选品牌广告曝光事件
- `NOT user_id IS NULL` → 排除无有效身份的用户


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端用户行为事件的底层明细数据

---

文件：dwm/dwm_ad_brand_ad_impression_1d.sql
层级：dwm

## CTE 血缘

### CTE: a

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：dt, event_id, event_name, user_id, event_extra, server_time, platform, os_version, sys_language, app_language, country_code, app_version
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('brand_ad_impression') AND NOT user_id IS NULL

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

**全部来源表**：dwd.dwd_flow_app_event_all_view