# dwm.dwm_trade_user_order_research_1d

## 业务说明

**定义**：每日用户订单多维分析汇总表，用于短剧及广告投放的订单转化研究。

**使用场景**：运营和投放团队使用。用于分析不同短剧、广告计划、国家及平台的用户付费转化情况，优化投放策略。


### 指标含义

- `pay_cnt` — 用户当日成功支付的订单总次数
- `pay_amt` — 用户当日成功支付的订单总金额
- `pay_net_amt` — 用户当日支付的净收益金额（扣除相关费用）


### 来源表作用

- `dwm.dwm_trade_user_order_1d` — 提供用户每日订单基础明细及交易金额数据
- `dwm.dwm_order_fix_decision_1d` — 提供订单归因修复或决策辅助的维度信息

---

文件：dwm/dwm_trade_user_order_research_1d.sql
层级：dwm


## 最终 SELECT 血缘

  [MAIN] `dwm.dwm_trade_user_order_1d`  别名 `a`
    用到字段：dt, sku_id, sku_type, order_type, platform, order_status, app_version, app_language, campaign_id, campaign_id_v5, ad_match_id, ad_match_id_v5, short_play_id, episode, reg_tm, reg_days, reg_device_id, reg_country_code, reg_platform, fst_unlock_sp_id, country_code, sku_name, pay_cnt, pay_amt, pay_net_amt, fst_tm, lst_tm, etl_tm, user_id
    过滤条件：WHERE a.dt = '${date_var}'

  [LEFT] 内联子查询 `m`
    来源表：dwm.dwm_order_fix_decision_1d
    过滤条件：dt = '${date_var}'

**全部来源表**：dwm.dwm_trade_user_order_1d