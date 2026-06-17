# ads.ads_bs_financial_stast_daily_rep_v2

## 业务说明

**定义**：统计每日各平台、渠道及国家的财务收支与虚拟资产流转情况。

**使用场景**：财务与运营团队用于监控每日充值收入、金币及赠币的发放与消耗，评估平台财务健康度。


### 指标含义

- `MAX(COALESCE(charge, 0.00000))` — 统计期内最大单笔充值金额或累计充值峰值
- `SUM(COALESCE(charge_coins, 0))` — 用户充值获取的金币总额
- `SUM(COALESCE(wallet_coins, 0))` — 用户钱包金币结余或变动总额
- `SUM(COALESCE(charge_bonus, 0))` — 用户充值获赠的代币/书券总额
- `SUM(COALESCE(task_bonus, 0))` — 用户完成任务获取的代币/书券总额
- `SUM(COALESCE(wallet_bonus, 0))` — 用户钱包代币/书券结余或变动总额
- `SUM(COALESCE(unlock_cost_coins, 0))` — 用户解锁内容消耗的金币总额
- `SUM(COALESCE(wallet_cost_coins, 0))` — 用户钱包扣除或消耗的金币总额
- `SUM(COALESCE(unlock_cost_bonus, 0))` — 用户解锁内容消耗的代币/书券总额
- `SUM(COALESCE(auto_expired_cost_bonus, 0))` — 自动过期失效的代币/书券总额
- `SUM(COALESCE(wallet_cost_bonus, 0))` — 用户钱包扣除或消耗的代币/书券总额
- `SUM(COALESCE(other_gain_coins, 0))` — 其他途径获取的金币总额
- `SUM(COALESCE(other_gain_bonus, 0))` — 其他途径获取的代币/书券总额
- `SUM(COALESCE(other_cost_coins, 0))` — 其他途径消耗的金币总额
- `SUM(COALESCE(other_cost_bonus, 0))` — 其他途径消耗的代币/书券总额


### 来源表作用

- `t1` — 提供底层的财务收支及虚拟资产流转明细数据

---

文件：ads/ads_bs_financial_stast_daily_rep_v2_bak.sql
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