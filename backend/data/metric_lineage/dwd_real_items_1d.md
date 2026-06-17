# dwd.dwd_real_items_1d

## 业务说明

**定义**：每日真实有效广告曝光与收益明细表，用于商业化变现分析。

**使用场景**：商业化团队及数据分析师使用，用于追踪单用户或国家的广告变现效率，辅助ROI计算与投放策略优化。


### 过滤条件含义

- `event_name = 'ad_impressions' AND GET_JSON_DOUBLE(event_extra, 'ecpm') > 0` → 筛选产生实际价值(eCPM>0)的广告曝光


### 来源表作用

- `src.src_app_event_all` — 提供App端广告曝光行为明细及预估收益
- `o` — 提供设备与用户的映射关系及国家等属性
- `ods.ods_mg_admob_income` — 提供AdMob渠道的实际广告收益数据

---

文件：dwd/dwd_real_items_1d.sql
层级：dwd


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`
    来源表：src.src_app_event_all, o
    过滤条件：event_name = 'ad_impressions' AND day = '${date_var}' AND GET_JSON_DOUBLE(event_extra, 'ecpm') > 0) AS hel LEFT JOIN (SELECT id AS uid, COALESCE(user_id, 0) AS user_id, country_code FROM o

  [LEFT] 内联子查询 `t2`
    来源表：ods.ods_mg_admob_income
    过滤条件：stat_date = '${date_var}'

**全部来源表**：