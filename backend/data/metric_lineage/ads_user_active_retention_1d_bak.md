# ads.ads_user_active_retention_1d_bak

## 业务说明

**定义**：统计近12个月新用户的次日活跃留存及相关转化指标。

**使用场景**：运营和投放团队用于分析不同国家、渠道、短剧的次日留存率及ROI，优化投放策略。


### 指标含义

- `retention_day` — 留存天数（通常为1，即次日留存）
- `country_code` — 用户所属国家代码
- `platform` — 操作系统平台（如iOS/Android）
- `os_version` — 操作系统版本号
- `app_language` — App使用的语言
- `app_version` — App版本号
- `channel` — 获客渠道
- `short_play_code` — 关联的短剧唯一编码
- `short_play_name` — 关联的短剧名称
- `campaign_id` — 广告投放计划ID
- `campaign_name` — 广告投放计划名称
- `optimizer` — 广告投放优化师名称
- `optimizer_set_id` — 广告投放优化师团队/组ID
- `invest` — 广告投放消耗金额
- `subscription` — 订阅带来的收入或转化数
- `inapp` — App内购带来的收入或转化数
- `new_user_cnt` — 注册新用户去重总数
- `retention_user_cnt` — 触发次日活跃的留存用户去重总数


### 过滤条件含义

- `WHERE reg_dt >= DATE_SUB(TIMESTAMP_TRUNC('${date_var}', MONTH), '12', MONTH) AND reg_dt <= DATE_ADD('${date_var}', '1', 'DAY') AND reg_dt < DATE_ADD(TIMESTAMP_TRUNC('${date_var}', MONTH), '1', 'MONTH')` → 限定注册时间为近12个月内至当前查询月


### 来源表作用

- `ads.ads_user_active_retention_1d_mid` — 提供基础的留存、投放及转化明细数据

---

文件：ads/ads_user_active_retention_1d_bak.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] `ads.ads_user_active_retention_1d_mid`
    过滤条件：WHERE reg_dt >= DATE_SUB(TIMESTAMP_TRUNC('${date_var}', MONTH), '12', MONTH) AND reg_dt <= DATE_ADD('${date_var}', '1', 'DAY') AND reg_dt < DATE_ADD(TIMESTAMP_TRUNC('${date_var}', MONTH), '1', 'MONTH')

**分组维度**：1 / 2

**输出指标（聚合）**：
  - `retention_day` = `MAX(retention_day) AS retention_day`
  - `country_code` = `MAX(country_code) AS country_code`
  - `platform` = `MAX(platform) AS platform`
  - `os_version` = `MAX(os_version) AS os_version`
  - `app_language` = `MAX(app_language) AS app_language`
  - `app_version` = `MAX(app_version) AS app_version`
  - `channel` = `MAX(channel) AS channel`
  - `short_play_code` = `MAX(short_play_code) AS short_play_code`
  - `short_play_name` = `MAX(short_play_name) AS short_play_name`
  - `campaign_id` = `MAX(campaign_id) AS campaign_id`
  - `campaign_name` = `MAX(campaign_name) AS campaign_name`
  - `optimizer` = `MAX(optimizer) AS optimizer`
  - `optimizer_set_id` = `MAX(optimizer_set_id) AS optimizer_set_id`
  - `invest` = `MAX(invest) AS invest`
  - `subscription` = `MAX(subscription) AS subscription`
  - `inapp` = `MAX(inapp) AS inapp`
  - `new_user_cnt` = `BITMAP_UNION(new_user_cnt) AS new_user_cnt`
  - `retention_user_cnt` = `BITMAP_UNION(retention_user_cnt) AS retention_user_cnt`

**全部来源表**：ads.ads_user_active_retention_1d_mid