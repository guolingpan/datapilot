# dwm.dwm_csum_user_bonus_record_1d

## 业务说明

**定义**：统计用户每日积分或红包的发放与消耗汇总，用于福利分析。

**使用场景**：运营和财务人员使用，用于追踪每日用户奖励成本，评估营销活动效果及辅助财务对账。


### 指标含义

- `bonus_amount_1d` — 用户当日获取或消耗的总奖励金额或积分
- `bonus_cnt_1d` — 用户当日发生奖励变动的总次数


### 过滤条件含义

- `record_status = 1` → 仅统计状态为有效的奖励记录


### 来源表作用

- `dwd_csum_user_bonus_record_di` — 提供用户每日奖励变动的明细数据

---

文件：dwm/dwm_csum_user_bonus_record_1d.sql
层级：dwm


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

**全部来源表**：