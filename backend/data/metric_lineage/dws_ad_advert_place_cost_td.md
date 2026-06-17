# dws.dws_ad_advert_place_cost_td

## 业务说明

**定义**：统计各广告位截至当日的累计消耗成本，用于广告投放监控。

**使用场景**：广告优化师使用，用于评估各广告位的历史累计花费与投放效率，辅助调整预算分配和出价策略。


### 指标含义

- `total_cost_amt` — 广告位历史至今累计消耗总金额
- `total_show_cnt` — 广告位历史至今累计曝光总次数
- `total_click_cnt` — 广告位历史至今累计点击总次数


### 过滤条件含义

- `is_valid = 1` → 仅统计有效的广告消耗记录


### 来源表作用

- `dwd_ad_cost_detail_di` — 提供广告位基础消耗金额明细

---

文件：dws/dws_ad_advert_place_cost_td.sql
层级：dws


## 最终 SELECT 血缘

**全部来源表**：