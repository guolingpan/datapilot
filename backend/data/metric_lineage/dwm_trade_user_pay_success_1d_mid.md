# dwm.dwm_trade_user_pay_success_1d_mid

## 业务说明

**定义**：统计每日App用户支付成功事件的中间层数据，用于交易分析。

**使用场景**：数据开发和分析师使用，作为底层明细与上层报表的桥梁，用于计算支付转化率等交易指标。


### 过滤条件含义

- `a.event_name IN ('pay_success')` → 仅筛选“支付成功”的埋点事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端所有埋点事件的底层明细数据
- `pay_success` — 提取支付成功事件的临时数据集

---

文件：dwm/dwm_trade_user_pay_success_1d_mid.sql
层级：dwm

## CTE 血缘

### CTE: pay_success

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time, event_name
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('pay_success')

## 最终 SELECT 血缘

  [MAIN] `pay_success`  别名 `a`
    用到字段：dt, user_id, event_id, server_time, platform, os_version, sys_language, app_language, country_code, app_version, event_extra, event_name

**全部来源表**：dwd.dwd_flow_app_event_all_view | pay_success