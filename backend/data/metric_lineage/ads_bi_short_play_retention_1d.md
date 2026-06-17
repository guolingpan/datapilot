# ads.ads_bi_short_play_retention_1d

## 业务说明

**定义**：统计每日各短剧的用户留存及付费情况，面向短剧运营分析场景。

**使用场景**：短剧运营和管理层使用，用于评估各短剧的用户留存表现及变现能力，辅助内容采购和推广决策。


### 指标含义

- `pay_amt` — 短剧每日产生的有效支付总金额


### 过滤条件含义

- `order_status IN (2, 5)` → 筛选支付成功或已完成的有效订单
- `status IN (1, 2, 5)` → 筛选处于生效或成功状态的订阅记录


### 来源表作用

- `dwm.dwm_trade_user_order_1d` — 提供用户购买短剧的有效订单及金额
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户订阅短剧的有效记录
- `dim.dim_short_play_id_info` — 提供短剧名称、分类等基础属性维度

---

文件：ads/ads_bi_short_play_retention_1d.sql
层级：ads

## CTE 血缘

### CTE: pay

  [MAIN] `dwm.dwm_trade_user_order_1d`  别名 `a`
    用到字段：dt, user_id, country_code, platform, reg_tm, pay_amt, short_play_id, order_status
    过滤条件：WHERE dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dim.dim_short_play_id_info`  别名 `b`
    用到字段：dt, short_play_code, reg_tm, pay_amt, short_play_id, order_status
    过滤条件：WHERE dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：user_id, country_code, platform, short_play_code, reg_tm, pay_amt, dt, status
    过滤条件：WHERE dt = '${date_var}' AND status IN (1, 2, 5)

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

  [LEFT] `dim.dim_short_play_id_info`  别名 `sp`
    用到字段：short_play_name, short_play_name_alias, short_play_type, class_id, sub_class_id, class_name, sub_class_name, label_id, label_name, total_episodes, pub_time, short_play_code, language_code
    JOIN ON：t1.short_play_code = sp.short_play_code

**全部来源表**：dwm.dwm_trade_user_order_1d | dim.dim_short_play_id_info | dwm.dwm_trade_user_subscribe_1d