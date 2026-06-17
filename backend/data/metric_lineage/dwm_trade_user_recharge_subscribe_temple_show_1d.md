# dwm.dwm_trade_user_recharge_subscribe_temple_show_1d

## 业务说明

**定义**：每日用户充值与订阅面板曝光汇总，用于分析商业化转化漏斗。

**使用场景**：商业化产品经理与分析师使用，用于评估充值和订阅面板的曝光覆盖率，优化展示策略以提升付费转化率。


### 指标含义

- `recharge_temple_show_cnt` — 单日内用户触发充值面板曝光的总次数
- `subscribe_temple_show_cnt` — 单日内用户触发订阅面板曝光的总次数


### 过滤条件含义

- `event_name IN ('subscribe_temple_show', 'recharge_temple_show') AND NOT user_id IS NULL` → 仅保留已登录用户的充值与订阅面板曝光


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供底层APP所有埋点事件的明细数据

---

文件：dwm/dwm_trade_user_recharge_subscribe_temple_show_1d.sql
层级：dwm

## CTE 血缘

### CTE: a

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：dt, event_id, event_name, user_id, event_extra, server_time, platform, os_version, sys_language, app_language, country_code, app_version
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('subscribe_temple_show', 'recharge_temple_show') AND NOT user_id IS NULL

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

**全部来源表**：dwd.dwd_flow_app_event_all_view