# 
文件：test/ads_bi_scene_pay_1d.sql
层级：test

## CTE 血缘

### CTE: pay_info

  [MAIN] `dwm.dwm_trade_user_pay_success_1d`  别名 `b`
    用到字段：scene, order_no, user_id, platform, dt, dollar
    过滤条件：WHERE b.order_no IS NULL

  [MAIN] `dwd.dwd_trade_bs_order_view`
    用到字段：user_id, platform, order_no, dollar, dt
    过滤条件：WHERE dt = '2025-09-14'

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwd.dwd_trade_bs_order_view
    过滤条件：dt = '2025-09-14'

  [LEFT] `dwm.dwm_trade_user_pay_success_1d`  别名 `b`
    用到字段：scene, order_no, dt
    JOIN ON：a.order_no = b.order_no AND a.dt = b.dt

**全部来源表**：dwm.dwm_trade_user_pay_success_1d | dwd.dwd_trade_bs_order_view