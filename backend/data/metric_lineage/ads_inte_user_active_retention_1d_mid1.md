# ads.ads_inte_user_active_retention_1d_mid1

## 业务说明

**定义**：统计每日活跃用户的留存中间数据，用于分析App用户粘性。

**使用场景**：产品和运营团队使用，用于监控App启动及互动用户的留存趋势，评估促活策略效果。


### 指标含义

- `active_user_cnt` — 当日发生启动或互动行为的活跃用户总数
- `retention_user_cnt` — 当日活跃且在次日仍活跃的留存用户数


### 过滤条件含义

- `event_name IN ('app_start', 'app_launch', 'interactive')` → 筛选发生启动或互动的真实活跃用户


### 来源表作用

- `dwm.dwm_user_wide_active_1d` — 提供当日活跃用户及具体行为事件明细
- `ads.ads_wide_user_create_v3_1d` — 提供历史注册新增用户基础信息用于关联

---

文件：ads/ads_inte_user_active_retention_1d_mid1.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwm.dwm_user_wide_active_1d
    过滤条件：dt = '${date_var}' AND event_name IN ('app_start', 'app_launch', 'interactive')

  [LEFT] 内联子查询 `b`
    来源表：ads.ads_wide_user_create_v3_1d
    过滤条件：dt <= '${date_var}') AS t1 WHE

**全部来源表**：