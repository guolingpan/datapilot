# ads.ads_bi_user_login_device_1d

## 业务说明

**定义**：统计每日各平台机型的用户与设备活跃数，用于日活分析。

**使用场景**：供产品和运营团队使用，监控APP日活趋势与主流机型分布，辅助产品兼容性优化及促活策略制定。


### 指标含义

- `login_user_cnt` — 每日启动APP的去重用户数
- `login_device_cnt` — 每日启动APP的去重设备数


### 过滤条件含义

- `event_name = 'app_start'` → 筛选APP启动事件，代表用户活跃


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供APP端用户行为事件明细
- `user_login` — 提取每日APP启动事件的中间数据集

---

文件：ads/ads_bi_user_login_device_1d.sql
层级：ads

## CTE 血缘

### CTE: user_login

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：user_id, platform, device_id, device_model, server_time, dt, event_name
    过滤条件：WHERE dt = '${date_var}' AND event_name = 'app_start'

## 最终 SELECT 血缘

  [MAIN] `user_login`

**全部来源表**：dwd.dwd_flow_app_event_all_view | user_login