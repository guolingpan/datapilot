# ads.ads_login_metrics

## 业务说明

**定义**：统计APP账号登录结果指标，用于监控登录转化与失败异常情况。

**使用场景**：产品经理和研发团队使用，用于监控登录流程健康度，排查非用户主动取消的登录失败异常，优化登录体验。


### 指标含义

- `login_fail_count` — 登录失败次数（排除用户主动取消的失败情况）
- `start_login_count` — 发起登录的总次数（按触发登录结果事件统计）


### 过滤条件含义

- `WHERE dt = '${date_var}' AND event_name = 'account_login_result'` → 筛选“账号登录结果”事件的数据


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供APP端所有行为事件的底层明细数据

---

文件：ads/ads_login_metrics.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    过滤条件：WHERE dt = '${date_var}' AND event_name = 'account_login_result'

**分组维度**：1 / 2 / 3 / 4

**输出指标（聚合）**：
  - `login_fail_count` = `COUNT(CASE WHEN GET_JSON_OBJECT(event_extra, '$.is_success') = 0 AND STR_POSITION(LOWER(GET_JSON_OBJECT(event_extra, '$.reason')), 'cancel') < 1 THEN user_id ELSE NULL END) AS login_fail_count`
  - `start_login_count` = `COUNT(user_id) AS start_login_count`

**全部来源表**：dwd.dwd_flow_app_event_all_view