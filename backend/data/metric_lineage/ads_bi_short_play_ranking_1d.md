# ads.ads_bi_short_play_ranking_1d

## 业务说明

**定义**：统计近30天各短剧的播放与各项收入数据，用于生成短剧综合排行榜。

**使用场景**：内容与运营团队使用，用于评估短剧吸金能力与热度，指导内容采购与流量分发策略。


### 指标含义

- `member_amount` — 近30天短剧带来的会员分摊总收入
- `play_uv` — 近30天观看该短剧的去重用户数
- `subscribe_pay_amt` — 近30天该短剧的有效订阅支付总金额
- `order_pay_amt` — 近30天该短剧的有效订单支付总金额


### 过滤条件含义

- `status IN (1, 2, 5)` → 筛选支付成功或有效的订阅记录
- `order_status IN (2, 5)` → 筛选支付成功或有效的订单记录
- `order_status IN (2, 5)` → 筛选特定状态的有效短剧信息


### 来源表作用

- `ads.ads_wide_short_play_member_amt_1d` — 提供短剧维度的会员分摊收入
- `dwm.dwm_watch_user_reel_play_1d` — 提供短剧播放用户明细用于计算热度
- `dwm.dwm_trade_user_subscribe_1d` — 提供短剧的订阅支付金额数据
- `dwm.dwm_trade_user_order_1d` — 提供短剧的单片购买订单金额数据
- `dim.dim_short_play_id_info` — 提供短剧ID与编码的映射及基础属性

---

文件：ads/ads_bi_short_play_ranking_1d.sql
层级：ads

## CTE 血缘

### CTE: base_data

  [MAIN] `ads.ads_wide_short_play_member_amt_1d`
    用到字段：dt, short_play_code, member_amount
    过滤条件：WHERE dt >= DATE_ADD('${date_var}', -30, 'DAY') AND dt <= '${date_var}'

  [MAIN] `dwm.dwm_watch_user_reel_play_1d`  别名 `a`
    用到字段：dt, short_play_code, user_id
    过滤条件：WHERE a.dt >= DATE_ADD('${date_var}', -30, 'DAY') AND a.dt <= '${date_var}'

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`  别名 `a`
    用到字段：dt, short_play_code, pay_amt, status
    过滤条件：WHERE a.dt >= DATE_ADD('${date_var}', -30, 'DAY') AND a.dt <= '${date_var}' AND status IN (1, 2, 5)

  [MAIN] `dwm.dwm_trade_user_order_1d`  别名 `a`
    用到字段：dt, pay_amt, short_play_id, order_status
    过滤条件：WHERE a.dt >= DATE_ADD('${date_var}', -30, 'DAY') AND a.dt <= '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dim.dim_short_play_id_info`  别名 `b`
    用到字段：dt, short_play_code, short_play_id, order_status
    过滤条件：WHERE a.dt >= DATE_ADD('${date_var}', -30, 'DAY') AND a.dt <= '${date_var}' AND order_status IN (2, 5)

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：base_data

**全部来源表**：ads.ads_wide_short_play_member_amt_1d | dwm.dwm_watch_user_reel_play_1d | dwm.dwm_trade_user_subscribe_1d | dwm.dwm_trade_user_order_1d | dim.dim_short_play_id_info