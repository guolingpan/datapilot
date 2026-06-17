# ads.ads_wide_short_play_member_amt_1d

## 业务说明

**定义**：统计每日各短剧按用户观看时长占比分摊的会员收入金额。

**使用场景**：内容运营和财务使用。用于评估各短剧对会员收入的实际贡献，指导短剧采购、制作及推广资源的分配决策。


### 指标含义

- `member_amount` — 按短剧观看时长占用户总时长的比例，分摊计算出的会员收入金额。


### 来源表作用

- `dwm.dwm_watch_user_play_time_real_1d` — 提供用户在各短剧的观看时长及总时长
- `b表(会员价值表)` — 提供用户的会员价值或收入金额

---

文件：ads/ads_wide_short_play_member_amt_1d.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwm.dwm_watch_user_play_time_real_1d
    过滤条件：dt = '${date_var}') AS t

  [LEFT] 内联子查询 `b`

**分组维度**：1 / 2

**输出指标（聚合）**：
  - `short_play_code /*  ,sum(seconds) seconds */` = `short_play_code /*  ,sum(seconds) seconds */`
  - `member_amount` = `SUM(b.member_value * a.seconds / NULLIF(a.total_seconds, 0)) AS member_amount`

**全部来源表**：