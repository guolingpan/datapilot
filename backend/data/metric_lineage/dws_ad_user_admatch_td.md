# dws.dws_ad_user_admatch_td

## 业务说明

**定义**：统计用户维度的历史至今广告匹配汇总数据，面向广告分发场景

**使用场景**：广告运营与算法团队使用，用于评估用户广告匹配策略效果，辅助优化推荐算法及提升广告转化率


### 过滤条件含义

- `is_valid_report_v3 = 1` → 仅筛选V3版本的有效上报数据


### 来源表作用

- `dwd.dwd_ad_bs_ad_match_view` — 提供基础的用户广告匹配明细记录

---

文件：dws/dws_ad_user_admatch_td.sql
层级：dws


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwd.dwd_ad_bs_ad_match_view
    过滤条件：dt >= '2025-04-19' AND dt <= '${date_var}' AND is_valid_report_v3 = 1

**全部来源表**：