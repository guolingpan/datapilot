# DolphinScheduler 离线调度分析

**数据来源**: dolphin_hive.json
**分析时间**: 2026-03-04
**调度类型**: 离线批处理（T+1）

---

## 一、调度总览

### 1.1 基本信息

| 指标 | 数值 |
|------|------|
| 工作流总数 | 125 |
| 在线工作流 | 120 |
| 离线工作流 | 5 |
| SHELL 任务总数 | 198 |
| 调度频率 | 每日（T+1） |
| 全局参数 | `date_var = $[yyyy-MM-dd-1]` |
| 执行引擎 | Spark SQL / Python |

### 1.2 任务执行模式

离线调度中存在两种任务执行模式：

**模式一：Spark Submit（ODS 层）**
```bash
spark-submit \
  --master yarn \
  --deploy-mode cluster \
  /data/dataware/batchdatawarehouse/python/ods_sync.py \
  ${table} ${date_var}
```
- 用途：从 MySQL 全量/增量同步数据到 Hive ODS 层
- 脚本路径：`/data/dataware/batchdatawarehouse/python/`

**模式二：Python 调用 Spark SQL（DWM/DWS/ADS 层）**
```bash
python3 /data/dataware/batchdatawarehouse/python/public_run_sql.py \
  ${table} ${date_var}
```
- 用途：执行 SQL 文件进行数据加工
- SQL 文件路径：`/data/dataware/batchdatawarehouse/spark/{layer}/{table}.sql`
- 对应本地路径：`/Users/mac/Desktop/bigdata/batchdatawarehouse/spark/`

---

## 二、调度架构

### 2.1 总调度流程（sch_all）

```
sch_all (总调度入口)
│
├── 第一层：数据接入
│   ├── sch_ods ──────────── ODS 层数据同步（MySQL → Hive）
│   │   ├── sch_ods_dayinit_1 ── 25 个表（全量初始化 - 第一批）
│   │   ├── sch_ods_dayinit_2 ── 32 个表（全量初始化 - 第二批）
│   │   ├── sch_ods_updateadd ── 12 个表（增量追加）
│   │   └── sch_ods_updatesplit ─ 5 个表（增量分片）
│   │
│   └── sch_dim ──────────── DIM 维度表加工
│       ├── dim_short_play_id_info
│       └── dim_admob_amt_fix_rate_info
│
├── 第二层：明细数据加工
│   └── sch_dwd ──────────── DWD 明细层
│       └── dwd_flow_app_event_all_user
│
├── 第三层：中间汇总（按业务域并行）
│   ├── sch_trade ────────── 交易域（8 个任务）
│   ├── sch_watch ────────── 观看域（5 个任务）
│   ├── sch_user ─────────── 用户域（4 个任务）
│   ├── sch_ad ───────────── 广告域（5 个任务）
│   ├── sch_flow ─────────── 流量域（6 个任务）
│   ├── sch_csum ─────────── 累计域（3 个任务）
│   ├── sch_market ───────── 营销域（3 个任务）
│   └── sch_inter ────────── 互动域（8 个任务）
│
└── 第四层：应用层输出
    ├── sch_ads ──────────── ADS 应用层（46 个任务）
    └── sch_wide ─────────── 宽表层（4 个任务）
```

### 2.2 执行依赖关系

```
sch_ods (ODS 同步)
    ↓ 完成后触发
sch_dim (维度表加工)
    ↓ 完成后触发
sch_dwd (明细层加工)
    ↓ 完成后触发
┌───────────────────────────────────────────────────┐
│  以下业务域并行执行                                  │
│  sch_trade | sch_watch | sch_user | sch_ad        │
│  sch_flow  | sch_csum  | sch_market | sch_inter   │
└───────────────────────────────────────────────────┘
    ↓ 全部完成后触发
sch_ads + sch_wide (应用层输出)
```

---

## 三、ODS 层详情

### 3.1 ODS 同步策略

ODS 层负责将 MySQL 业务库数据同步到 Hive，分为三种同步策略：

| 策略 | 工作流 | 表数量 | 说明 |
|------|--------|--------|------|
| 全量初始化 | sch_ods_dayinit_1 | 25 | 每日全量覆盖（第一批） |
| 全量初始化 | sch_ods_dayinit_2 | 32 | 每日全量覆盖（第二批） |
| 增量追加 | sch_ods_updateadd | 12 | 按日期增量追加新数据 |
| 增量分片 | sch_ods_updatesplit | 5 | 大表按分片增量同步 |

### 3.2 ODS 全量初始化表（sch_ods_dayinit_1，25 个表）

| 序号 | 表名 | 数据源 | 说明 |
|------|------|--------|------|
| 1 | ods.ods_bs_collect | MySQL: bs_collect | 用户收藏 |
| 2 | ods.ods_bs_subscription_user | MySQL: bs_subscription_user | 订阅用户 |
| 3 | ods.ods_bs_sign_bonus | MySQL: bs_sign_bonus | 签到奖励 |
| 4 | ods.ods_bs_order | MySQL: bs_order | 订单 |
| 5 | ods.ods_bs_country_timezone | MySQL: bs_country_timezone | 国家时区 |
| 6 | ods.ods_mg_ad_group | MySQL: mg_ad_group | 广告组 |
| 7 | ods.ods_mg_ad_daily_report | MySQL: mg_ad_daily_report | 广告日报 |
| 8 | ods.ods_bs_white_device | MySQL: bs_white_device | 白名单设备 |
| 9 | ods.ods_bs_user_bind | MySQL: bs_user_bind | 用户绑定 |
| 10 | ods.ods_bs_third_pay_marketing | MySQL: bs_third_pay_marketing | 三方支付营销 |
| 11 | ods.ods_mg_channel_fee_config | MySQL: mg_channel_fee_config | 渠道费率配置 |
| 12 | ods.ods_mg_campaign | MySQL: mg_campaign | 投放计划 |
| 13 | ods.ods_mg_banner_short_play | MySQL: mg_banner_short_play | Banner 短剧 |
| 14 | ods.ods_mg_admob_income_day | MySQL: mg_admob_income_day | AdMob 日收入 |
| 15 | ods.ods_mg_admob_income | MySQL: mg_admob_income | AdMob 收入 |
| 16 | ods.ods_mg_country_currency | MySQL: mg_country_currency | 国家货币 |
| 17 | ods.ods_mg_class_language | MySQL: mg_class_language | 分类语言 |
| 18 | ods.ods_mg_drama | MySQL: mg_drama | 短剧信息 |
| 19 | ods.ods_mg_drama_price | MySQL: mg_drama_price | 短剧定价 |
| 20 | ods.ods_mg_class | MySQL: mg_class | 分类 |
| 21 | ods.ods_mg_label | MySQL: mg_label | 标签 |
| 22 | ods.ods_mg_language_manger | MySQL: mg_language_manger | 语言管理 |
| 23 | ods.ods_mg_material | MySQL: mg_material | 素材 |
| 24 | ods.ods_mg_hour_country_report | MySQL: mg_hour_country_report | 小时国家报表 |
| 25 | ods.ods_mg_drama_trailer | MySQL: mg_drama_trailer | 短剧预告片 |

<!-- PLACEHOLDER_DAYINIT2 -->

### 3.3 ODS 全量初始化表（sch_ods_dayinit_2，32 个表）

包括：
- ods.ods_mg_material_daily_report（素材日报）
- ods.ods_mg_price_country_level（国家定价级别）
- ods.ods_mg_pixel（像素追踪）
- ods.ods_mg_short_play（短剧）
- ods.ods_mg_sku_model（SKU 模型）
- ods.ods_mg_subscription_config（订阅配置）
- ods.ods_sys_country（国家信息）
- ... 等 32 个表

### 3.4 ODS 增量追加表（sch_ods_updateadd，12 个表）

| 表名 | 说明 |
|------|------|
| ods.ods_bs_ad_match | 广告匹配记录 |
| ods.ods_bs_app_report | App 报表 |
| ods.ods_mg_ad_daily_report | 广告日报 |
| ods.ods_mg_material_daily_report | 素材日报 |
| ... | 等 12 个表 |

### 3.5 ODS 增量分片表（sch_ods_updatesplit，5 个表）

| 表名 | 说明 | 特点 |
|------|------|------|
| ods.ods_bs_bonus_record | 奖励记录 | 大表，按日期分片 |
| ods.ods_bs_watch_history | 观看历史 | 大表，按日期分片 |
| ods.ods_bs_drama_unlock | 短剧解锁 | 大表，按日期分片 |
| ods.ods_bs_user | 用户信息 | 大表，按日期分片 |
| ods.ods_bs_order | 订单 | 大表，按日期分片 |

---

## 四、DIM 层详情

### 4.1 维度表列表（2 个）

| 表名 | 说明 | 依赖 |
|------|------|------|
| dim.dim_short_play_id_info | 短剧 ID 维度 | ods.ods_mg_short_play |
| dim.dim_admob_amt_fix_rate_info | AdMob 汇率维度 | ods.ods_mg_admob_income |

---

## 五、DWD 层详情

### 5.1 明细表列表（1 个）

| 表名 | 说明 | 依赖 |
|------|------|------|
| dwd.dwd_flow_app_event_all_user | 用户埋点事件明细 | src.src_app_event_all |

---

## 六、DWM 层详情（按业务域）

### 6.1 交易域（8 个任务）

| 表名 | 说明 |
|------|------|
| dwm.dwm_trade_user_order_1d | 用户订单明细 |
| dwm.dwm_trade_user_subscribe_1d | 用户订阅明细 |
| dwm.dwm_trade_user_pay_success_1d | 用户支付成功明细 |
| dwm.dwm_trade_wide_order_create_info_1d | 订单创建宽表 |
| dwm.dwm_trade_user_recharge_show_1d | 用户充值展示 |
| dwm.dwm_user_trade_third_party_payment_info_1d | 三方支付信息 |
| dwm.dwm_trade_user_online_subscribe_1d | 在线订阅 |

### 6.2 观看域（5 个任务）

| 表名 | 说明 |
|------|------|
| dwm.dwm_watch_user_reel_cut_1d | 用户短视频切换 |
| dwm.dwm_watch_user_playback_progress_track_1d | 播放进度追踪 |
| dwm.dwm_watch_user_reel_play_1d | 用户短视频播放 |
| dwm.dwm_watch_user_play_time_real_1d | 真实播放时长 |
| dwm.dwm_watch_user_enter_reel_play_1d | 进入播放 |

### 6.3 用户域（46 个任务）

包括用户行为、用户活跃、用户权限、用户搜索、用户互动等多个子域。

**用户活跃**：
- dwm.dwm_user_wide_active_1d（用户活跃宽表）
- dwm.dwm_user_session_app_usage_duration_1d（用户会话时长）

**用户搜索**：
- dwm.dwm_flow_user_search_page_1d（搜索页面）
- dwm.dwm_flow_user_search_result_1d（搜索结果）
- dwm.dwm_flow_user_fuzzy_search_1d（模糊搜索）

**用户互动**：
- dwm.dwm_inter_user_check_in_click_1d（签到点击）
- dwm.dwm_inter_user_reward_click_1d（奖励点击）
- dwm.dwm_inter_user_task_finish_1d（任务完成）

### 6.4 广告域（12 个任务）

| 表名 | 说明 |
|------|------|
| dwm.dwm_ad_user_ad_real_impressions_1d | 真实广告曝光 |
| dwm.dwm_ad_user_ad_placement_show_1d | 广告位展示 |
| dwm.dwm_ad_user_ad_impressions_1d | 广告曝光 |
| dwm.dwm_ad_advert_place_cost_1d | 广告位成本 |
| dwm.dwm_ad_user_ad_revenue_1d | 广告收入 |
| dwm.dwm_csum_user_episode_unlock_ad_success_1d | 广告解锁成功累计 |

### 6.5 流量域（6 个任务）

| 表名 | 说明 |
|------|------|
| dwm.dwm_flow_user_reel_request_1d | 短视频请求 |
| dwm.dwm_flow_user_reel_show_1d | 短视频展示 |
| dwm.dwm_flow_user_search_page_1d | 搜索页面 |
| dwm.dwm_flow_user_search_result_1d | 搜索结果 |
| dwm.dwm_flow_user_fuzzy_search_1d | 模糊搜索 |
| dwm.dwm_flow_user_gdpr_message_1d | GDPR 消息 |

### 6.6 营销域（3 个任务）

| 表名 | 说明 |
|------|------|
| dwm.dwm_market_user_push_info_1d | 推送信息 |
| dwm.dwm_market_user_bf_act_entry_show_click_all_1d | 活动入口展示点击 |
| dwm.dwm_market_user_activity_reel_show_1d | 活动短视频展示 |

### 6.7 累计域（3 个任务）

| 表名 | 说明 |
|------|------|
| dwm.dwm_csum_user_bonus_record_1d | 用户奖励累计 |
| dwm.dwm_csum_user_episode_unlock_success_1d | 剧集解锁成功累计 |
| dwm.dwm_csum_user_episode_unlock_ad_success_1d | 广告解锁成功累计 |

### 6.8 互动域（8 个任务）

| 表名 | 说明 |
|------|------|
| dwm.dwm_inter_user_check_in_click_1d | 签到点击 |
| dwm.dwm_inter_user_check_in_double_reward_click_1d | 双倍奖励点击 |
| dwm.dwm_inter_user_check_in_double_reward_show_1d | 双倍奖励展示 |
| dwm.dwm_inter_user_reward_click_1d | 奖励点击 |
| dwm.dwm_inter_user_reward_show_1d | 奖励展示 |
| dwm.dwm_inter_user_task_click_1d | 任务点击 |
| dwm.dwm_inter_user_task_finish_1d | 任务完成 |
| dwm.dwm_inter_user_task_finish_reward_fail_1d | 任务奖励失败 |

---

## 七、DWS 层详情

### 7.1 汇总表列表（2 个）

| 表名 | 说明 | 依赖 |
|------|------|------|
| dws.dws_trade_user_first_activity_1d | 用户首次活动汇总 | dwm.dwm_trade_* |

---

## 八、ADS 层详情

### 8.1 应用层表列表（46 个任务）

ADS 层是面向业务应用的最终输出层，主要服务于 BI 报表和数据分析。

**核心指标类**：
- ads.ads_bi_short_play_base_data_1d（短剧基础数据）
- ads.ads_bi_short_play_base_data_td（短剧累计数据）
- ads.ads_bi_core_link_info_1d（核心链路信息）

**广告分析类**：
- ads.ads_bi_ad_placement_info_1d（广告位信息）
- ads.ads_bi_ad_short_cost_info_1d（广告成本）
- ads.ads_bi_ad_new_user_metrics_report_1d（新用户广告指标）

**支付分析类**：
- ads.ads_bi_third_party_payment_info_1d（三方支付信息）
- ads.ads_bi_third_pay_info_1d（三方支付）
- ads.ads_bi_base_pay_data_1d（基础支付数据）
- ads.ads_bi_wide_pay_data_1d（支付宽表）

**用户行为类**：
- ads.ads_bi_user_auth_push_info_1d（用户授权推送）
- ads.ads_bi_user_match_behavior_1d（用户匹配行为）
- ads.ads_bi_search_info（搜索信息）
- ads.ads_bi_search_content_info（搜索内容）

**短剧分析类**：
- ads.ads_bi_short_play_episode_watch_1d（剧集观看）
- ads.ads_bi_short_play_unlock_1d（短剧解锁）
- ads.ads_bi_short_play_pay_watch_1d（付费观看）
- ads.ads_bi_short_play_revenue_data_1d（短剧收入）
- ads.ads_bi_h5_short_play_data_1d（H5 短剧数据）

**任务奖励类**：
- ads.ads_bi_reward_task_page_info_1d（任务页面）
- ads.ads_bi_reward_task_finish_info_1d（任务完成）
- ads.ads_bi_reward_task_base_data_1d（任务基础数据）
- ads.ads_bi_reward_task_bonus_data_1d（任务奖励数据）
- ads.ads_bi_reward_task_type_data_1d（任务类型数据）
- ads.ads_bi_reward_click_detail_data_1d（奖励点击明细）
- ads.ads_bi_reward_check_in_data_1d（签到数据）
- ads.ads_bi_check_in_double_reward_data_1d（双倍奖励）

**订单分析类**：
- ads.ads_bi_order_scene_1d（订单场景）
- ads.ads_bi_order_strategy_1d（订单策略）
- ads.ads_bi_order_activity_1d（订单活动）
- ads.ads_bi_order_activity_td（订单活动累计）

**资源分析类**：
- ads.ads_bi_resource_base_data_1d（资源基础数据）
- ads.ads_bi_resource_summary_1d（资源汇总）
- ads.ads_bi_resource_summary_td（资源累计汇总）

**其他**：
- ads.ads_bi_gdpr_info_1d（GDPR 信息）
- ads.ads_bi_app_flow_info（App 流量信息）
- ads.ads_bi_online_renewal_info（在线续费信息）
- ads.ads_bi_show_module_data_1d（展示模块数据）
- ads.ads_bi_show_scene_data_1d（展示场景数据）
- ads.ads_bi_show_from_data_1d（展示来源数据）

---

## 九、宽表层详情

### 9.1 宽表列表（4 个）

| 表名 | 说明 | 用途 |
|------|------|------|
| ads.ads_wide_user_create_v3_1d | 用户创建宽表 V3 | 用户画像分析 |
| ads.ads_wide_user_order_subscrible_ad_1d | 用户订单订阅广告宽表 | 综合分析 |
| ads.ads_wide_user_channel_info_td | 用户渠道信息累计宽表 | 渠道分析 |
| ads.ads_wide_user_short_play_1d | 用户短剧宽表 | 短剧用户分析 |

---

## 十、调度时间与依赖

### 10.1 调度时间

- **触发时间**：每日凌晨 2:00（预估）
- **数据日期**：T-1 日（`date_var = $[yyyy-MM-dd-1]`）
- **完成时间**：预计 4-6 小时（视数据量而定）

### 10.2 分层依赖关系

```
时间轴：
02:00 ─── ODS 同步开始（74 个表）
03:00 ─── ODS 完成，DIM 开始（2 个表）
03:15 ─── DIM 完成，DWD 开始（1 个表）
03:30 ─── DWD 完成，DWM 并行开始（8 个业务域，共 42 个任务）
05:00 ─── DWM 完成，ADS + Wide 并行开始（50 个任务）
07:00 ─── 全部完成
```

### 10.3 关键路径分析

**最长路径**：
```
ODS → DIM → DWD → DWM(交易域) → ADS(支付分析) → Wide(用户宽表)
```

**并行度最高的阶段**：
- DWM 层：8 个业务域并行
- ADS 层：46 个任务可并行

---

## 十一、血缘关系映射

### 11.1 SQL 文件与表的映射关系

根据调度脚本分析，SQL 文件路径规则：

```
/data/dataware/batchdatawarehouse/spark/{layer}/{table}.sql
```

对应本地路径：
```
/Users/mac/Desktop/bigdata/batchdatawarehouse/spark/{layer}/{table}.sql
```

**示例**：
- 任务：`dwm_trade_user_order_1d`
- SQL 文件：`/Users/mac/Desktop/bigdata/batchdatawarehouse/spark/dwm/dwm_trade_user_order_1d.sql`
- 目标表：`dwm.dwm_trade_user_order_1d`

### 11.2 已扫描的 SQL 文件

根据 Step 6 的扫描结果：
- **扫描文件数**：120 个 SQL
- **成功解析**：120 个（100%）
- **提取血缘事件**：119 个
- **标注类型**：`BATCH`（离线）

### 11.3 血缘关系示例

**示例 1：交易域**
```
ods.ods_bs_order (MySQL 同步)
    ↓
dwm.dwm_trade_user_order_1d (订单明细)
    ↓
ads.ads_bi_order_scene_1d (订单场景分析)
    ↓
ads.ads_wide_user_order_subscrible_ad_1d (用户订单宽表)
```

**示例 2：观看域**
```
src.src_app_event_all (Flink 实时写入)
    ↓
dwd.dwd_flow_app_event_all_user (埋点明细)
    ↓
dwm.dwm_watch_user_reel_play_1d (播放明细)
    ↓
ads.ads_bi_short_play_base_data_1d (短剧基础数据)
```

---

## 十二、技术特点

### 12.1 调度特点

1. **分层调度**：严格按照数仓分层（ODS → DIM → DWD → DWM → DWS → ADS）依次执行
2. **业务域并行**：DWM 层按业务域（交易、观看、用户等）并行执行，提升效率
3. **子流程复用**：通过 SUB_PROCESS 实现工作流复用，便于维护
4. **参数化执行**：通过全局参数 `date_var` 实现日期参数化

### 12.2 数据同步策略

| 策略 | 适用场景 | 优点 | 缺点 |
|------|---------|------|------|
| 全量覆盖 | 小表、配置表 | 简单可靠 | 数据量大时效率低 |
| 增量追加 | 日志表、事件表 | 效率高 | 需要分区字段 |
| 增量分片 | 大表 | 并行度高 | 实现复杂 |

### 12.3 容错机制

1. **任务重试**：DolphinScheduler 支持任务失败自动重试
2. **依赖检查**：上游任务失败时，下游任务不会执行
3. **数据校验**：通过 `set -e` 确保脚本执行失败时立即退出
4. **告警通知**：任务失败时发送告警（需配置）

---

## 十三、优化建议

### 13.1 性能优化

1. **ODS 层优化**：
   - 将 57 个全量表按数据量分批，避免资源竞争
   - 大表（如 ods_bs_watch_history）考虑分区增量同步

2. **DWM 层优化**：
   - 增加业务域内的并行度
   - 识别可以合并的小任务

3. **ADS 层优化**：
   - 46 个任务可以进一步分组并行
   - 识别依赖关系，优化执行顺序

### 13.2 监控建议

1. **关键指标监控**：
   - 每层的执行时长
   - 数据量变化趋势
   - 任务失败率

2. **告警规则**：
   - ODS 同步失败立即告警
   - 关键 ADS 表延迟超过 1 小时告警
   - 数据量异常波动告警

### 13.3 维护建议

1. **定期清理**：
   - 清理离线的工作流（当前有 5 个）
   - 清理重复的任务定义

2. **文档维护**：
   - 为每个表添加业务说明
   - 记录重要的数据口径变更

3. **血缘维护**：
   - 新增表时及时更新血缘关系
   - 定期校验血缘准确性

---

## 十四、与实时数仓的关系

### 14.1 数据流向

```
实时数仓（StarRocks）
    ↓ (Flink 实时写入)
src.src_app_event_all
    ↓ (离线 ETL)
dwd.dwd_flow_app_event_all_user (Hive)
    ↓
dwm/ads 层（Hive）
```

### 14.2 互补关系

| 维度 | 实时数仓 | 离线数仓 |
|------|---------|---------|
| 延迟 | 秒级 | T+1 |
| 数据量 | 近期数据 | 全量历史 |
| 查询性能 | 高 | 中 |
| 成本 | 高 | 低 |
| 用途 | 实时监控、实时报表 | 历史分析、复杂计算 |

---

## 十五、总结

### 15.1 调度规模

- **工作流数**：125 个（120 个在线）
- **任务数**：198 个 SHELL 任务
- **表数**：约 150+ 张表
- **SQL 文件**：120 个

### 15.2 架构优势

1. ✅ **分层清晰**：严格遵循数仓分层理论
2. ✅ **业务域划分**：按业务域组织，便于维护
3. ✅ **并行度高**：DWM 层 8 个域并行，ADS 层 46 个任务并行
4. ✅ **可扩展性强**：通过子流程复用，易于新增任务

### 15.3 待改进点

1. ⚠️ **ODS 层优化**：57 个全量表可以进一步优化同步策略
2. ⚠️ **监控完善**：需要增加更细粒度的监控和告警
3. ⚠️ **文档补充**：部分表缺少业务说明
4. ⚠️ **血缘可视化**：需要将调度关系与血缘关系打通

---

**文档版本**: v1.0
**最后更新**: 2026-03-04
**下次更新**: 根据实时调度 JSON 补充完整血缘关系

