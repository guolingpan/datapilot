# dwm.dwm_trade_user_recharge_show_1d

## 业务说明

**定义**：统计每日用户充值页面的曝光与停留情况，辅助充值转化分析。

**使用场景**：产品和运营使用。用于评估充值页曝光率及用户停留意愿，优化充值入口设计，提升最终充值转化率。


### 指标含义

- `recharge_show_pv` — 用户当日进入充值页面的总次数
- `recharge_show_duration` — 用户当日在充值页面的总停留时长


### 过滤条件含义

- `event_name IN ('recharge_show', 'recharge_show_end')` → 仅筛选充值页面的曝光和离开事件
- `NOT user_id IS NULL` → 排除未登录的匿名用户


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供底层APP端所有埋点行为明细数据

---

文件：dwm/dwm_trade_user_recharge_show_1d.sql
层级：dwm

## CTE 血缘

### CTE: a

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：dt, event_id, event_name, user_id, event_extra, server_time, platform, os_version, sys_language, app_language, country_code, app_version
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('recharge_show', 'recharge_show_end') AND NOT user_id IS NULL

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

**全部来源表**：dwd.dwd_flow_app_event_all_view