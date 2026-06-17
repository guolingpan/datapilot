# dwd.dwd_app_event_ad_income_1d

## 业务说明

**定义**：每日APP广告曝光收益明细，用于记录用户维度的广告变现数据。

**使用场景**：商业化运营和分析师使用，用于分析广告计划与用户群的变现效率，支撑ROI计算与策略调整。


### 过滤条件含义

- `event_name = 'ad_impressions' AND "day" = TO_DATE('${date_var}')` → 限定获取当日的广告曝光事件
- `is_valid_report_v3 = 1 AND TRIM(campaign_id) <> ''` → 筛选有效且归属具体广告计划的记录


### 来源表作用

- `src.src_app_event_all` — 提供APP端广告曝光行为基础明细数据
- `ods.ods_bs_user` — 补充发生广告曝光用户的业务属性信息
- `ods.ods_bs_ad_match` — 提供广告匹配结果及具体收益金额等信息

---

文件：dwd/dwd_app_event_ad_income_1d.sql
层级：dwd


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：src.src_app_event_all
    过滤条件：event_name = 'ad_impressions' AND "day" = TO_DATE('${date_var}')

  [LEFT] 内联子查询 `b`
    来源表：ods.ods_bs_user

  [LEFT] 内联子查询 `c`
    来源表：ods.ods_bs_ad_match
    过滤条件：is_valid_report_v3 = 1 AND TRIM(campaign_id) <> '') AS t

**全部来源表**：