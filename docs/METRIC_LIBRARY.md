# 指标库文档

> 投放业务核心指标定义，供 NL2SQL 系统检索和理解使用。
> 机器可读版本见 `data/metrics/metrics.json`。

---

## 核心数据表

| 表名 | 粒度 | 说明 |
|------|------|------|
| `ads.ads_bs_day_report_v5` | dt + campaign_id | **主表**，核心投放日报，覆盖消耗/收入/用户/素材全链路 |
| `ads.ads_bs_day_stats_v5` | dt | 全量日汇总，已预聚合，用于顶部卡片 |
| `ads.ads_bs_income_reg_day_report_v5` | reg_date + days | 按注册日追踪收入，用于 RROI 计算 |
| `ads.ads_cms_material_designer_info_v5` | dt + producer + des_group_id | 设计师素材绩效表 |
| `ods.ods_mg_campaign` | campaign_id | Campaign 主数据（名称、渠道、优化师、短剧等） |
| `ods.ods_mg_short_play` | short_play_code | 短剧主数据（名称、类型、上线时间） |
| `ods.ods_mg_short_play_language` | short_play_code + language_code | 短剧语言信息 |
| `ods.ods_mg_ad_group` | campaign_id | 广告组（含 pixel_id） |

**标准 JOIN 结构（核心报表）：**
```sql
FROM ads.ads_bs_day_report_v5 report
LEFT JOIN ods.ods_mg_campaign hc ON report.campaign_id = hc.campaign_id
LEFT JOIN ods.ods_mg_short_play_language hsp ON hc.short_play_code = hsp.short_play_code
```

---

## 一、基础指标（来自 ads_bs_day_report_v5）

### 用户量指标

| 指标名 | 字段 | 公式 | 说明 |
|--------|------|------|------|
| **新增用户** | `new_user_count` | `SUM(new_user_count)` | 当日新注册用户数 |
| **DAU** | `active_user_count` | `SUM(active_user_count)` | 当日活跃用户总数（含新老） |
| **充值用户** | `pay_user_count` | `SUM(pay_user_count)` | 全量用户中当日充值人数 |
| **新增充值用户** | `new_user_pay_count` | `SUM(new_user_pay_count)` | 新用户中当日充值人数 |
| **订阅人数(去重)** | `subscription_user_count` | `SUM(subscription_user_count)` | 当日有效订阅用户（去重） |
| **退订人数** | `subscription_refund_count` | `SUM(subscription_refund_count)` | 当日取消订阅用户数 |
| **新增订阅人数(去重)** | `new_user_subscription_count` | `SUM(new_user_subscription_count)` | 新用户中订阅的去重人数 |
| **新增退订人数** | `new_user_subscription_refund_count` | `SUM(new_user_subscription_refund_count)` | 新用户中退订人数 |

### 消耗指标

| 指标名 | 字段 | 公式 | 说明 |
|--------|------|------|------|
| **消耗** | `spend` | `SUM(spend)` | 当日广告实际消耗（USD） |

### 收入指标

| 指标名 | 字段 | 公式 | 说明 |
|--------|------|------|------|
| **总收入(修正口径)** | `all_income_fix` | `SUM(all_income_fix)` | 内购+广告修正后综合收入（USD） |
| **充值金额** | `all_pay` | `SUM(all_pay)` | 全量用户内购充值总额（USD） |
| **广告收入** | `all_ad_income` | `SUM(all_ad_income)` | 全量广告变现收入（USD） |
| **订阅金额** | `all_subscription` | `SUM(all_subscription)` | 全量订阅收入（USD） |
| **新用户收入** | `new_user_income` | `SUM(new_user_income)` | 新用户总收入（内购+广告，USD） |
| **新增内购收入** | `new_user_pay` | `SUM(new_user_pay)` | 新用户内购收入（USD） |
| **新增广告收入** | `new_ad_income` | `SUM(new_ad_income)` | 新用户广告变现收入（USD） |
| **新增订阅金额** | `new_user_subscription` | `SUM(new_user_subscription)` | 新用户订阅收入（USD） |

> `new_user_income_fix` 字段（修正口径）用于 ROI 计算，不单独展示。

### 素材效果指标

| 指标名 | 字段 | 公式 | 说明 |
|--------|------|------|------|
| **展示次数** | `impressions` | `SUM(impressions)` | 广告展示总次数 |
| **点击量** | `clicks` | `SUM(clicks)` | 广告点击总次数 |
| **落地页PV** | `pv` | `SUM(pv)` | 落地页访问次数 |
| **按钮点击次数** | `button_clicks` | `SUM(button_clicks)` | CTA 按钮点击次数 |

---

## 二、衍生指标（计算公式）

| 指标名 | 公式 | 单位 | 说明 |
|--------|------|------|------|
| **收支比** | `SUM(all_income_fix) * 100 / NULLIF(SUM(spend), 0)` | % | 总收入/总消耗，核心盈利指标 |
| **新用户ROI** | `SUM(new_user_income_fix) * 100 / NULLIF(SUM(spend), 0)` | % | 新用户修正收入/消耗 |
| **CPI** | `SUM(spend) / NULLIF(SUM(new_user_count), 0)` | USD | 每新增用户成本 |
| **CAC** | `SUM(spend) / NULLIF(SUM(new_user_pay_count), 0)` | USD | 每新增付费用户成本 |
| **新增付费率** | `SUM(new_user_pay_count) * 100 / NULLIF(SUM(new_user_count), 0)` | % | 新用户付费转化率 |
| **CTR** | `SUM(clicks) * 100 / NULLIF(SUM(impressions), 0)` | % | 广告点击率 |
| **CVR** | `SUM(new_user_count) * 100 / NULLIF(SUM(clicks), 0)` | % | 点击到注册转化率 |
| **CPC** | `SUM(spend) / NULLIF(SUM(clicks), 0)` | USD | 每次点击成本 |
| **CPM** | `SUM(spend) * 1000 / NULLIF(SUM(impressions), 0)` | USD | 千次曝光成本 |
| **新增用户ARPPU** | `SUM(new_user_income) / NULLIF(SUM(new_user_pay_count), 0)` | USD | 新增付费用户平均收入 |

> 所有百分比指标在 SQL 中用 `CONCAT(ROUND(..., 2), '%')` 格式化展示。

---

## 三、RROI（Rolling ROI）

来源双表，需 CTE 结构。

```
base 表：ads_bs_day_report_v5  → 按 dt 聚合消耗和用户数
ltv 表：ads_bs_income_reg_day_report_v5 → 按 (reg_date, days) 追踪累计收入
JOIN：b.dt = l.reg_date
透视：CASE WHEN days = N THEN all_income_fix END → ROI_N
```

| 指标名 | 说明 |
|--------|------|
| **ROI1** | 注册当天累计收入 / 消耗 |
| **ROI2~10** | 注册后第 N 天的累计生命周期收入 / 首日消耗 |

---

## 四、顶部数据概览（ads_bs_day_stats_v5）

全量预聚合，查询时**无需 JOIN，无需 GROUP BY**。

| 指标名 | 字段 | 说明 |
|--------|------|------|
| **总消耗** | `all_cost` | 全量广告消耗（USD） |
| **总收入(修正口径)** | `all_income_fix` | 全量修正综合收入（USD） |
| **总付费收入** | `all_pay` | 全量内购收入（USD） |
| **总广告收入(修正口径)** | `all_ad_income_fix` | 全量修正广告收入（USD） |
| **总净收入** | `all_income_net` | 扣除渠道分成后净收入（USD） |
| **总净消耗** | `all_cost_net` | 扣除返点后净消耗（USD） |

---

## 五、设计师数据（ads_cms_material_designer_info_v5）

独立表，与主报表无关联。

| 指标名 | 字段 | 公式 |
|--------|------|------|
| **消耗** | `spend` | `SUM(spend)` |
| **展示数** | `impressions` | `SUM(impressions)` |
| **点击数** | `clicks` | `SUM(clicks)` |
| **CTR** | 衍生 | `SUM(clicks)*100/NULLIF(SUM(impressions),0)` |
| **CPC** | 衍生 | `SUM(spend)/NULLIF(SUM(clicks),0)` |
| **CPM** | 衍生 | `SUM(spend)*1000/NULLIF(SUM(impressions),0)` |
| **充值人数** | `pay_unt` | `SUM(pay_unt)` |
| **充值次数** | `pay_cnt` | `SUM(pay_cnt)` |

GROUP BY 维度：`producer`（设计师）、`des_group_id`（所属分组）

---

## 六、报表维度（GROUP BY 组合）

| 报表名 | GROUP BY | 主表 |
|--------|----------|------|
| 核心报表 | dt | ads_bs_day_report_v5 |
| 顶部数据概览 | 无 | ads_bs_day_stats_v5 |
| 投放国家数据 | dt, country_code | ads_bs_day_report_v5 |
| Campaign 数据 | dt, campaign_id | ads_bs_day_report_v5 |
| 投放短剧数据 | dt, short_play_code | ads_bs_day_report_v5 |
| RROI 数据 | dt（via CTE） | ads_bs_day_report_v5 + ads_bs_income_reg_day_report_v5 |
| 优化师数据 | dt, optimizer | ads_bs_day_report_v5 |
| 设计师数据 | producer, des_group_id | ads_cms_material_designer_info_v5 |

---

## 七、常用过滤条件

| 过滤项 | 字段来源 | 示例 |
|--------|---------|------|
| 日期范围 | `report.dt` | `dt >= '2026-04-01' AND dt <= '2026-04-30'` |
| 仅有消耗 | `report.spend` | `spend > 0` |
| 平台 | `report.platform` | `platform = 'facebook'` |
| 国家 | `report.country_code` | `country_code = 'US'` |
| 渠道 | `hc.channel` | `LOWER(hc.channel) = 'facebook'` |
| 优化师 | `hc.optimizer` | `hc.optimizer = 'zhangsan'` |
| 广告账号 | `hc.account_id` | `hc.account_id = '123456'` |
| 短剧 | `hc.short_play_code` | `hc.short_play_code = '122511'` |
| Campaign | `report.campaign_id` | `report.campaign_id = 'xxx'` |
| 语言 | `hsp.language_code` (via EXISTS) | 见 Campaign/短剧查询模板 |
| 投放方式 | `hc.invest` | `hc.invest = 'auto'` |
| 投放状态 | `hc.advertising_status` | `hc.advertising_status = 'active'` |

---

---

## 八、实时数仓衍生逻辑（StarRocks）

> 源文件：`/Users/mac/Desktop/bigcode/realtimedatawarehouse/starrocks/ads/`

### 8.1 ads_bs_day_report_v5 — 5路 FULL JOIN 合并

核心投放日报由 **5 个独立 CTE** FULL JOIN 合并，每路数据独立来源：

```
pay_info  ←  ads.ads_wide_user_order_subscrible_ad_v5_1d
               + dim.dim_user_account_view（country_code 映射）
active    ←  dwm.dwm_user_wide_active_1d
               + dim.dim_user_account_view
               + dwd.dwd_ad_bs_ad_match_view（v5 归因匹配，7日窗口）
user_create ← ads.ads_wide_user_create_v5_1d
ad_click  ←  dwm.dwm_ad_click_ad_lp_1h
cost      ←  dwm.dwm_ad_advert_place_cost_v5_1d
```

JOIN 键：`(country_code, campaign_id_v5, platform)`

#### 各字段来源说明

| 指标字段 | 来源 CTE | 原始计算逻辑 |
|---------|---------|------------|
| `new_user_count` | user_create | `COUNT(DISTINCT IFNULL(user_id, match_id))` from `ads_wide_user_create_v5_1d` |
| `active_user_count` | active | `COUNT(DISTINCT user_id)` from `dwm_user_wide_active_1d` |
| `spend` | cost | `SUM(cost_amt)` from `dwm_ad_advert_place_cost_v5_1d` |
| `clicks` | cost | `SUM(click_cnt)` |
| `impressions` | cost | `SUM(impress_cnt)` |
| `pv` | ad_click | `SUM(pv_cnt)` from `dwm_ad_click_ad_lp_1h` |
| `button_clicks` | ad_click | `SUM(click_cnt)` from `dwm_ad_click_ad_lp_1h` |
| `all_pay` | pay_info | `SUM(order_amt) + SUM(subscription_amt)` |
| `all_ad_income` | pay_info | `SUM(ad_amt)` |
| `all_income_fix` | pay_info | `SUM(all_income_fix_amt)` |
| `new_user_pay_count` | pay_info | `COUNT(DISTINCT user_id) WHERE new_user_order_cnt>0 OR new_user_subscription_cnt>0` |
| `subscription_user_count` | pay_info | `bitmap_agg(IF(subscription_cnt>0, user_id, null))` |
| `subscription_refund_count` | pay_info | `COUNT(DISTINCT user_id) WHERE refund_subscription_cnt>0` |
| `dau` | active | `bitmap_agg(user_id)` — bitmap 精确去重 |

#### v5 归因规则（新用户识别）

```sql
-- 7日窗口内有效匹配（is_valid_report_v5=1）
-- 同一用户+短剧组合取最近一次匹配
qualify row_number() over(partition by user_id, short_play_code order by create_time desc) = 1
```

#### 修正口径（fix）说明

```
all_income_fix     = 内购净收入(pay_net_amt) + 订阅净收入(all_subscription_net) + 广告修正收入(all_ad_income_fix)
new_user_income_fix = new_user_pay_net_amt + new_user_subscription_net + new_ad_income_fix
```
> 修正 = 扣除渠道手续费后的口径，用于 ROI 计算更准确

---

### 8.2 ads_bs_day_stats_v5 — 实际是 VIEW

```sql
-- 这是一个 VIEW，不是物理表！
CREATE VIEW ads_bs_day_stats_v5 AS
SELECT
  dt,
  SUM(all_income)        AS all_income,
  SUM(all_pay)           AS all_pay,
  SUM(all_ad_income)     AS all_ad_income,
  SUM(spend)             AS all_cost,
  SUM(all_order)         AS all_order,
  SUM(all_subscription)  AS all_subscription,
  SUM(all_income_fix)    AS all_income_fix,
  SUM(all_ad_income_fix) AS all_ad_income_fix,
  -- 净总收入 = 订阅净 + 广告修正 + 内购净
  SUM(all_subscription_net) + SUM(all_ad_income_fix) + SUM(pay_net_amt)  AS all_income_net,
  SUM(spend_net)         AS all_cost_net
FROM ads.ads_bs_day_report_v5
GROUP BY dt;
```

查询此视图时无需 JOIN，等同于对 `ads_bs_day_report_v5` 按日汇总。

---

### 8.3 ads_bs_income_reg_day_report_v5 — RROI 源表

```sql
-- 核心逻辑：按注册日追踪累计收入
FROM ads.ads_wide_user_order_subscrible_ad_v5_1d a   -- 当日行为数据
LEFT JOIN (
    -- 取用户最后一次注册记录
    SELECT dt, user_id, match_id FROM ads.ads_wide_user_create_v5_1d
    qualify row_number() over(PARTITION by IFNULL(user_id, match_id) ORDER BY dt DESC) = 1
) b ON a.user_id = IFNULL(b.user_id, b.match_id)

-- days = 统计日 - 注册日，即第 N 天
days = datediff(a.dt, b.dt)
```

RROI 计算逻辑：
```sql
-- 同一 reg_date 的用户，在 days=N 时的累计收入 / 该批用户首日消耗
ROI_N = MAX(CASE WHEN days = N THEN all_income_fix END) / SUM(spend) * 100
```

---

### 8.4 ads_cms_material_designer_info_v5 — 设计师归因逻辑

```
dwd.dwd_ad_mg_material_daily_report_view   → 素材基础数据（spend, impressions, clicks）
dim.dim_mg_material_view                   → producer（设计师名）、short_play_id
dim.dim_mg_optimizer_view                  → des_group_id（设计师分组）
match_pay CTE                              → pay_unt、pay_cnt
```

充值归因算法（match_pay）：
```sql
-- 用户在广告匹配时间窗口内的充值才算归因
-- 时间窗口：adm.create_time <= pay_time < next_match_time
lead(create_time, 1, '9999-12-31') over(partition by user_id order by create_time) as create_time2

-- 匹配条件：same user_id + pay_time 在 [create_time, create_time2) 内
JOIN pay ON user_id AND create_time <= pay_time AND create_time2 > pay_time
```

---

## 九、离线数仓衍生逻辑（Hive + Spark）

> **状态：TODO — 待补充**
> 源文件：`/Users/mac/Desktop/bigcode/batchdatawarehouse/spark/`（120 个 SQL）
> 离线数仓以 T+1 产出 Hive 表，架构分层：ODS → DIM → DWD → DWM → DWS → ADS

### 9.1 整体架构对比

| 维度 | 实时（StarRocks） | 离线（Hive） |
|------|----------------|------------|
| 调度频率 | 小时 + 日级 | T+1 日级 |
| 数据接入 | Flink CDC 实时写入 | ODS 定时从 MySQL 同步 |
| 投放报表源表 | `ads.ads_bs_day_report_v5` | 无对应表（投放报表只在实时仓） |
| 用户行为来源 | `src.src_app_event_all`（Flink写入） | `src.src_app_event_all`（Flink归档到Hive） |
| 唯一标识 | bitmap 精确去重 | COUNT(DISTINCT) |

### 9.2 离线 DWM 层业务域（8个域并行）

与实时层对应但数据更全（含历史），主要用于复杂分析：

| 业务域 | 核心表 | 说明 |
|--------|--------|------|
| 交易域 | `dwm_trade_user_order_1d` | 用户订单明细 |
| 观看域 | `dwm_watch_user_reel_play_1d` | 播放明细 |
| 用户域 | `dwm_user_wide_active_1d` | 活跃宽表 |
| 广告域 | `dwm_ad_user_ad_impressions_1d` | 广告曝光 |
| 流量域 | `dwm_flow_user_reel_request_1d` | 请求明细 |
| 营销域 | `dwm_market_user_push_info_1d` | 推送信息 |
| 累计域 | `dwm_csum_user_episode_unlock_success_1d` | 解锁累计 |
| 互动域 | `dwm_inter_user_task_finish_1d` | 任务完成 |

### 9.3 离线 ADS 层（46个任务）

离线 ADS 层主要输出 BI 分析类报表，与实时的投放报表不重叠：

**短剧分析**：`ads_bi_short_play_base_data_1d/td`、`ads_bi_short_play_episode_watch_1d`
**支付分析**：`ads_bi_base_pay_data_1d`、`ads_bi_wide_pay_data_1d`
**用户行为**：`ads_bi_user_match_behavior_1d`、`ads_bi_search_info`
**任务奖励**：`ads_bi_reward_task_*` 系列（7个表）

### 9.4 数据流向（Flink 实时入口）

```
App 埋点
  ↓ Kafka: ffff-app-appEventV1
  ↓ Flink: EntryPointAppEvent
  ├─→ StarRocks: src.src_app_event_all  （实时消费）
  └─→ Hive: src.src_app_event_all       （离线归档）

MySQL 业务库
  ↓ Maxwell CDC → Kafka: Flareflow_maxwell
  ↓ Flink: AwsEntryPoint/AwsEntryPointMulti
  └─→ StarRocks: ods.ods_bs_* / ods.ods_mg_*  （实时同步）
  ↓ DolphinScheduler ODS 同步（T+1）
  └─→ Hive: ods.ods_bs_* / ods.ods_mg_*       （离线全量）
```
