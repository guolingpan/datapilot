# ads.ads_bi_click_task_group_info

## 业务说明

**定义**：统计近30天点击任务分组用户的留存、LTV及付费转化表现。

**使用场景**：供运营和商业化团队评估各点击任务分组的流量质量、用户粘性及变现ROI，优化投放与任务策略。


### 指标含义

- `pay_amt` — 近30天内用户的订单及订阅支付总金额
- `watch_times` — 近30天内用户的实际观看次数或时长
- `ecpm` — 广告千次展现收益，反映广告变现效率
- `ltv` — 基于近30天付费金额计算的用户生命周期价值
- `retention` — 基于用户活跃记录计算的留存率


### 过滤条件含义

- `order_status IN (2, 5)` → 筛选已支付或成功的有效订单
- `status IN (1, 2, 5)` → 筛选生效中或已完成的有效订阅


### 来源表作用

- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户每日广告变现收益数据
- `dwm.dwm_trade_user_order_1d` — 提供用户购买订单的付费数据
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户订阅服务的付费数据
- `ads.ads_bi_click_task_group_info_mid` — 提供点击任务分组的基础用户底表
- `dwm.dwm_watch_user_play_time_real_1d` — 提供用户真实的观看行为数据
- `dwm.dwm_user_wide_active_1d` — 提供用户活跃记录用于计算留存

---

文件：ads/ads_bi_click_task_group_info.sql
层级：ads

## CTE 血缘

### CTE: pay

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`
    用到字段：dt, user_id, ecpm
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', '30', DAY) AND dt <= '${date_var}'

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：dt, user_id, pay_amt, fst_tm, order_status
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', '30', DAY) AND dt <= '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：dt, user_id, pay_amt, fst_tm, status
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', '30', DAY) AND dt <= '${date_var}' AND status IN (1, 2, 5)

### CTE: play_pay

  [MAIN] `ads.ads_bi_click_task_group_info_mid`  别名 `a`
    用到字段：dt, platform, group_name, user_id, watch_times, fst_tm, reg_tm
    过滤条件：WHERE a.dt >= DATE_SUB('${date_var}', '30', DAY) AND a.dt <= '${date_var}'

  [MAIN] `dwm.dwm_watch_user_play_time_real_1d`
    用到字段：dt, user_id, watch_times
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', '30', DAY) AND dt <= '${date_var}'

  [MAIN] `pay`
    用到字段：user_id, fst_tm

### CTE: ltv

  [MAIN] `ads.ads_bi_click_task_group_info_mid`  别名 `a`
    用到字段：dt, platform, group_name, user_id, pay_amt
    过滤条件：WHERE a.dt >= DATE_SUB('${date_var}', '30', DAY) AND a.dt <= '${date_var}'

  [MAIN] `pay`
    用到字段：user_id, pay_amt, dt
    过滤条件：WHERE a.dt >= DATE_SUB('${date_var}', '30', DAY) AND a.dt <= '${date_var}'

### CTE: retention

  [MAIN] `ads.ads_bi_click_task_group_info_mid`  别名 `a`
    用到字段：dt, platform, group_name, user_id
    过滤条件：WHERE a.dt >= DATE_SUB('${date_var}', '30', DAY) AND a.dt <= '${date_var}'

  [MAIN] `dwm.dwm_user_wide_active_1d`
    用到字段：dt, user_id
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', '30', DAY) AND dt <= '${date_var}'

## 最终 SELECT 血缘

  [MAIN] `play_pay`
    用到字段：dt, group_name, platform

  [LEFT] `retention`
    用到字段：group_name, dt, platform
    JOIN ON：play_pay.dt = retention.dt AND play_pay.platform = retention.platform AND play_pay.group_name = retention.group_name

  [LEFT] `ltv`
    用到字段：group_name, dt, platform
    JOIN ON：play_pay.dt = ltv.dt AND play_pay.platform = ltv.platform AND play_pay.group_name = ltv.group_name

**全部来源表**：dwm.dwm_ad_user_ad_revenue_1d | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | ads.ads_bi_click_task_group_info_mid | dwm.dwm_watch_user_play_time_real_1d | pay | dwm.dwm_user_wide_active_1d | play_pay | retention | ltv