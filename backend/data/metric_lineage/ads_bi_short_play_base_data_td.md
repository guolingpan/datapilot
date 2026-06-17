# ads.ads_bi_short_play_base_data_td

## 业务说明

**定义**：统计短剧业务每日基础播放与营收数据，面向日常运营与BI看板展示

**使用场景**：短剧运营和管理层使用，用于追踪各部短剧的播放热度、用户活跃及付费转化情况，辅助投流决策


### 指标含义

- `total_play_pv` — 短剧当日总播放次数
- `total_play_uv` — 短剧当日总播放人数（按用户ID去重）
- `total_pay_amount` — 短剧当日产生的总付费/充值金额


### 过滤条件含义

- `event_type = 'play' and is_valid = 1` → 筛选有效的短剧播放行为事件


### 来源表作用

- `dwd_short_play_event_di` — 提供短剧用户播放等行为明细数据
- `dwd_short_play_order_di` — 提供短剧相关的交易与付费明细数据

---

文件：ads/ads_bi_short_play_base_data_td.sql
层级：ads


## 最终 SELECT 血缘

**全部来源表**：