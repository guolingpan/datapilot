# ads.ads_bi_short_play_ranking_3d

## 业务说明

**定义**：统计近3天各短剧的播放人数、订单收入及会员分摊金额，用于短剧综合排行榜。

**使用场景**：内容运营和投放团队使用。用于评估短剧近3天的吸金能力和热度，指导流量倾斜与投流策略。


### 指标含义

- `play_user_cnt` — 近3天观看该短剧的去重用户数
- `total_pay_amt` — 近3天该短剧的单点及订阅支付总金额
- `total_member_amt` — 近3天该短剧带来的会员分摊收入总计


### 过滤条件含义

- `status IN (1, 2, 5)` → 筛选订阅成功的有效状态
- `order_status IN (2, 5)` → 筛选支付成功的有效订单


### 来源表作用

- `ads.ads_wide_short_play_member_amt_1d` — 提供短剧会员分摊收入数据
- `dwm.dwm_watch_user_reel_play_1d` — 提供短剧用户播放行为数据
- `dwm.dwm_trade_user_subscribe_1d` — 提供短剧用户订阅收入数据
- `dwm.dwm_trade_user_order_1d` — 提供短剧单点购买订单收入数据
- `dim.dim_short_play_id_info` — 提供短剧基础属性信息用于维度关联

---

文件：ads/ads_bi_short_play_ranking_3d.sql
层级：ads

## CTE 血缘

### CTE: base_data

  [MAIN] `ads.ads_wide_short_play_member_amt_1d`
    用到字段：dt, short_play_code, member_amount
    过滤条件：WHERE dt >= DATE_ADD('${date_var}', -3, 'DAY') AND dt <= '${date_var}'

  [MAIN] `dwm.dwm_watch_user_reel_play_1d`  别名 `a`
    用到字段：dt, short_play_code, user_id
    过滤条件：WHERE a.dt >= DATE_ADD('${date_var}', -3, 'DAY') AND a.dt <= '${date_var}'

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`  别名 `a`
    用到字段：dt, short_play_code, pay_amt, status
    过滤条件：WHERE a.dt >= DATE_ADD('${date_var}', -3, 'DAY') AND a.dt <= '${date_var}' AND status IN (1, 2, 5)

  [MAIN] `dwm.dwm_trade_user_order_1d`  别名 `a`
    用到字段：dt, pay_amt, short_play_id, order_status
    过滤条件：WHERE a.dt >= DATE_ADD('${date_var}', -3, 'DAY') AND a.dt <= '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dim.dim_short_play_id_info`  别名 `b`
    用到字段：dt, short_play_code, short_play_id, order_status
    过滤条件：WHERE a.dt >= DATE_ADD('${date_var}', -3, 'DAY') AND a.dt <= '${date_var}' AND order_status IN (2, 5)

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：base_data

**全部来源表**：ads.ads_wide_short_play_member_amt_1d | dwm.dwm_watch_user_reel_play_1d | dwm.dwm_trade_user_subscribe_1d | dwm.dwm_trade_user_order_1d | dim.dim_short_play_id_info