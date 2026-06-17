# ads.ads_bs_financial_stast_daily_rep_v2

## 业务说明

**定义**：按日期、平台、渠道和国家统计的每日财务与虚拟资产收支日报。

**使用场景**：财务和运营团队使用。用于监控各维度的充值收入、虚拟币发放与消耗情况，评估平台营收健康度及活动成本。


### 指标含义

- `MAX(COALESCE(charge, 0.00000))` — 每日充值金额（底层已汇总，取最大值去重）
- `SUM(COALESCE(charge_coins, 0))` — 每日用户通过充值获取的金币总数
- `SUM(COALESCE(wallet_coins, 0))` — 每日用户钱包金币总余额
- `SUM(COALESCE(charge_bonus, 0))` — 每日用户充值附赠的赠币总数
- `SUM(COALESCE(task_bonus, 0))` — 每日用户通过完成任务获取的赠币总数
- `SUM(COALESCE(wallet_bonus, 0))` — 每日用户钱包赠币总余额
- `SUM(COALESCE(unlock_cost_coins, 0))` — 每日用户解锁内容消耗的金币总数
- `SUM(COALESCE(wallet_cost_coins, 0))` — 每日用户钱包扣除或消耗的金币总数
- `SUM(COALESCE(unlock_cost_bonus, 0))` — 每日用户解锁内容消耗的赠币总数
- `SUM(COALESCE(auto_expired_cost_bonus, 0))` — 每日因到期自动作废的赠币总数
- `SUM(COALESCE(wallet_cost_bonus, 0))` — 每日用户钱包扣除或消耗的赠币总数
- `SUM(COALESCE(other_gain_coins, 0))` — 每日通过其他途径获取的金币总数
- `SUM(COALESCE(other_gain_bonus, 0))` — 每日通过其他途径获取的赠币总数
- `SUM(COALESCE(other_cost_coins, 0))` — 每日通过其他途径消耗的金币总数
- `SUM(COALESCE(other_cost_bonus, 0))` — 每日通过其他途径消耗的赠币总数


### 来源表作用

- `t1` — 提供基础的财务充值与虚拟资产收支流水明细数据

---

文件：ads/ads_bs_financial_stast_daily_rep_v2.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

**分组维度**：dt / platform / utm_source / country_code

**输出指标（聚合）**：
  - `MAX(COALESCE(charge, 0.00000))` = `MAX(COALESCE(charge, 0.00000))`
  - `SUM(COALESCE(charge_coins, 0))` = `SUM(COALESCE(charge_coins, 0))`
  - `SUM(COALESCE(wallet_coins, 0))` = `SUM(COALESCE(wallet_coins, 0))`
  - `SUM(COALESCE(charge_bonus, 0))` = `SUM(COALESCE(charge_bonus, 0))`
  - `SUM(COALESCE(task_bonus, 0))` = `SUM(COALESCE(task_bonus, 0))`
  - `SUM(COALESCE(wallet_bonus, 0))` = `SUM(COALESCE(wallet_bonus, 0))`
  - `SUM(COALESCE(unlock_cost_coins, 0))` = `SUM(COALESCE(unlock_cost_coins, 0))`
  - `SUM(COALESCE(wallet_cost_coins, 0))` = `SUM(COALESCE(wallet_cost_coins, 0))`
  - `SUM(COALESCE(unlock_cost_bonus, 0))` = `SUM(COALESCE(unlock_cost_bonus, 0))`
  - `SUM(COALESCE(auto_expired_cost_bonus, 0))` = `SUM(COALESCE(auto_expired_cost_bonus, 0))`
  - `SUM(COALESCE(wallet_cost_bonus, 0))` = `SUM(COALESCE(wallet_cost_bonus, 0))`
  - `SUM(COALESCE(other_gain_coins, 0))` = `SUM(COALESCE(other_gain_coins, 0))`
  - `SUM(COALESCE(other_gain_bonus, 0))` = `SUM(COALESCE(other_gain_bonus, 0))`
  - `SUM(COALESCE(other_cost_coins, 0))` = `SUM(COALESCE(other_cost_coins, 0))`
  - `SUM(COALESCE(other_cost_bonus, 0))` = `SUM(COALESCE(other_cost_bonus, 0))`

**全部来源表**：