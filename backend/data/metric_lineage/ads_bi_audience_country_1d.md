# ads.ads_bi_audience_country_1d

## 业务说明

**定义**：统计每日各国家及地区的受众活跃分布情况，面向BI看板展示。

**使用场景**：运营与创作者团队使用，分析受众地域分布，指导区域化内容分发与精准营销策略。


### 过滤条件含义

- `a.audience_id > 0` → 过滤掉无效或未知的受众记录
- `a.audience_id > 0` → 过滤掉无效或未知的受众记录


### 来源表作用

- `dwd.dwd_flow_app_audiences_event_view` — 提供App受众行为事件及受众标识
- `dim.dim_user_account_view` — 提供用户账户基础属性及平台信息
- `temp` — 关联行为明细与用户维度的中间数据集

---

文件：ads/ads_bi_audience_country_1d.sql
层级：ads

## CTE 血缘

### CTE: temp

  [MAIN] `dwd.dwd_flow_app_audiences_event_view`  别名 `a`
    用到字段：audience_id, user_id, event_extra, dt
    过滤条件：WHERE a.dt = '${date_var}' AND a.audience_id > 0

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：platform, user_id
    过滤条件：WHERE a.dt = '${date_var}' AND a.audience_id > 0

## 最终 SELECT 血缘

  [MAIN] `temp`

**全部来源表**：dwd.dwd_flow_app_audiences_event_view | dim.dim_user_account_view | temp