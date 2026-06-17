# DolphinScheduler 实时调度分析

**数据来源**: workflow_1.json + workflow_2.json
**分析时间**: 2026-03-04
**调度类型**: 实时调度（分钟/小时/日级混合）
**存储引擎**: StarRocks

---

## 一、调度总览

### 1.1 基本信息

| 指标 | 数值 |
|------|------|
| 工作流总数 | 15（workflow_1: 7，workflow_2: 8） |
| 总调度入口 | `sch_all` |
| 总调度子流程 | 13 |
| ADS 层子流程 | 86 |
| 小时级任务数 | 23（`sch_ads_hourly`） |
| SQL 扫描文件数 | 266 |
| 血缘事件数 | 267 |
| 血缘解析成功率 | 100% |
| 标注类型 | `REALTIME` |
| 存储引擎 | StarRocks |

### 1.2 调度频率概览

实时调度采用双频并行体系：

1. **日级主链路（sch_all）**
   - 负责核心全链路汇总与业务域加工
   - 覆盖 DIM / DWM / DWS / ADS / 宽表

2. **小时级快链路（sch_ads_hourly）**
   - 负责高时效指标补充
   - 重点覆盖核心指标、广告指标、短剧关键指标和监控指标

### 1.3 实时数仓特点

与离线数仓不同，实时数仓在调度上体现为：

- 无 ODS 离线同步层
- 数据由 Flink CDC 实时写入 StarRocks
- DolphinScheduler 主要承担“实时聚合 + 指标发布 + 外部同步触发”职责

---

## 二、调度架构（总调度流程图）

### 2.1 总调度流程（sch_all）

```text
sch_all (总调度入口)
│
├── sch_watch     (观看域)
├── sch_wide      (宽表层)
├── sch_ads       (ADS 应用层)
├── sch_dim       (DIM 维度层)
├── sch_trade     (交易域)
├── sch_ad        (广告域)
├── sch_user      (用户域)
├── sch_market    (营销域)
├── sch_flow      (流量域)
├── sch_csum      (累计域)
├── sch_inter     (互动域)
├── ffff_flareflow
└── ffff_ads_cms_material
```

### 2.2 分层执行视角

```text
Flink CDC → StarRocks 明细/基础表
                  ↓
            sch_dim（维度层）
                  ↓
    多业务域 DWM/DWS 并行（trade/watch/user/ad/...）
                  ↓
         sch_ads（应用指标层）+ sch_wide（宽表）
                  ↓
     flareflow API 同步（部分 ADS 结果对外分发）
```

### 2.3 调度触发补充

- `sch_all_invoke`：通过 curl 调用 DolphinScheduler API 触发总链路
- `sch_ads_hourly_invoke`：通过 curl 调用 DolphinScheduler API 触发小时链路

---

## 三、各层详情（DIM / DWM / DWS / ADS / 宽表）

### 3.1 DIM 层（2 个任务）

| 表/任务 | 说明 |
|---------|------|
| `dim_short_play_id_info` | 短剧主数据维度 |
| `dim_admob_amt_fix_rate_info` | AdMob 汇率/修正维度 |

### 3.2 DWM 层（按业务域组织）

#### 交易域（sch_trade，11 个任务）

- `dwm_trade_user_order_1d`
- `dwm_trade_user_subscribe_1d`
- `dwm_trade_user_pay_success_1d`
- `dwm_trade_wide_order_create_info_1d`
- `dwm_trade_user_recharge_show_1d`
- `dwm_user_trade_third_party_payment_info_1d`
- `dwm_trade_user_order_click_1d`
- `dwm_trade_user_recharge_subscribe_temple_show_1d`
- `dwm_trade_user_subscrible_thing_show_1d`
- `dwm_trade_user_online_subscribe_1d`
- `dws_trade_user_first_activity_1d`（DWS 汇总任务，编排于交易域流程内）

#### 观看域（sch_watch，13 个任务）

- `dwm_watch_user_reel_cut_1d`
- `dwm_watch_user_reel_play_1d`
- `dwm_watch_user_playback_progress_track_1d`
- `dws_watch_epis_playback_progress_track_1d`
- `dws_watch_epis_playback_progress_track_td`
- `dws_watch_user_short_play_new_episode_td`
- `dws_watch_short_play_td`
- `dws_watch_epis_play_time_real_1d`
- `dwm_watch_user_play_time_real_1d`
- `dwm_watch_user_reel_play_fail_1d`
- `dwm_watch_user_reel_play_buffering_1d`
- `dwm_watch_user_initial_loading_time_1d`
- `dwm_watch_user_enter_reel_play_1d`

#### 用户域（sch_user，6 个任务）

- `dwm_user_wide_active_1d`
- `dwm_user_session_app_usage_duration_1d`
- `dwm_user_system_not_permission_show_1d`
- `dwm_user_not_permission_success_1d`
- `dws_user_wide_active_td`
- `dwm_user_wide_event_all_1d`

#### 广告域（sch_ad，12 个任务）

- `dwm_ad_user_ad_impressions_1d`
- `dwm_ad_advert_place_cost_1d`
- `dwm_ad_click_ad_lp_1h`
- `dwm_ad_advert_place_cost_1h`
- `dwm_ad_user_ad_placement_show_1d`
- `dwm_ad_user_ad_real_impressions_1d`
- `dws_ad_advert_place_cost_td`
- `dws_ad_user_admatch_td`
- `dwm_ad_user_ad_revenue_1d`
- `dwm_ad_start_to_parse_1d`
- `dwm_ad_parse_to_jump_1d`
- `dwm_ad_advert_place_cost_v5_1d`

#### 流量域（sch_flow，4 个任务）

- `dwm_flow_user_reel_request_1d`
- `dwm_flow_user_fuzzy_search_1d`
- `dwm_flow_user_search_page_1d`
- `dwm_flow_user_search_result_1d`

#### 营销域（sch_market，2 个任务）

- `dwm_market_user_push_info_1d`
- `dwm_market_user_bf_act_entry_show_click_all_1d`

#### 累计域（sch_csum，3 个任务）

- `dwm_csum_user_bonus_record_1d`
- `dwm_csum_user_episode_unlock_success_1d`
- `dwm_csum_user_episode_unlock_ad_success_1d`

#### 互动域（sch_inter，2 个任务）

- `dwm_inter_user_task_click_1d`
- `dwm_inter_user_task_finish_1d`

### 3.3 DWS 层（汇总层）

实时链路中的 DWS 任务分布在各业务域内，典型包括：

- `dws_trade_user_first_activity_1d`
- `dws_user_wide_active_td`
- `dws_watch_epis_playback_progress_track_1d`
- `dws_watch_epis_playback_progress_track_td`
- `dws_watch_user_short_play_new_episode_td`
- `dws_watch_short_play_td`
- `dws_watch_epis_play_time_real_1d`
- `dws_ad_advert_place_cost_td`
- `dws_ad_user_admatch_td`

### 3.4 ADS 层（sch_ads，86 个子流程）

#### 核心指标类

- `ads_bi_core_indicators`
- `ads_core_metrics`
- `ads_login_metrics`

#### 短剧分析类（节选）

- `ads_bi_short_play_base_data_1d` / `ads_bi_short_play_base_data_td`
- `ads_bi_short_play_content_1d` / `ads_bi_short_play_content_td`
- `ads_bi_short_play_member_1d` / `ads_bi_short_play_member_td`
- `ads_bi_short_play_retention_1d` / `ads_bi_short_play_recharge`
- `ads_bi_short_play_ranking_1d` / `ads_bi_short_play_ranking_3d`
- `ads_bi_short_play_hot_1d`
- `ads_bi_short_play_pop_rank_1d`
- `ads_bi_short_play_csum_info`
- `ads_bi_short_play_content_retention_1d`

#### 广告分析类（节选）

- `ads_ad_perspective_v4` / `ads_ad_perspective_v5`
- `ads_ad_scene_metrics`
- `ads_bi_ad_data`
- `ads_bi_ad_daily_report_1d`
- `ads_bi_campaign_report_1d`
- `ads_bi_campaign_pay_1d`
- `ads_bi_campaign_pay_report_1d`

#### 用户分析类（节选）

- `ads_bi_user_event_data`
- `ads_bi_user_latest_active_1d` / `ads_bi_user_latest_active_td`
- `ads_bi_user_login_device_1d` / `ads_bi_user_login_device_td`
- `ads_bi_user_dau_composition_1d`
- `ads_bi_user_subscrible_info_1d`
- `ads_user_active_retention_1d`

#### 监控类

- `ads_core_hours_metrics_monitoring_1h`
- `ads_core_day_metrics_monitoring_1d`
- `ads_core_hours_error_campaign_data_1h`

#### CMS/产品/策略/活动类（节选）

- `ads_product_content_meta_1d`
- `ads_product_user_short_play_1d`
- `ads_cms_audiences_user_info`
- `ads_cms_card_bin_rank`
- `ads_cms_payment_statistics`
- `ads_bi_strategy_conversion_income_1d`
- `ads_bi_coupon_total_pay_1d`
- `ads_bi_activity_sku_info`

### 3.5 宽表层（sch_wide，7 个任务）

| 表/任务 | 说明 |
|---------|------|
| `ads_wide_short_play_trailer_info_1d` | 短剧预告片宽表 |
| `ads_wide_reel_episode_info_1d` | 剧集宽表 |
| `ads_wide_user_create_v3_1d` | 用户创建宽表 V3 |
| `ads_wide_user_order_subscrible_ad_1d` | 用户订单订阅广告宽表 |
| `ads_wide_short_play_member_amt_1d` | 会员金额宽表 |
| `ads_wide_short_play_base_data_1d` | 短剧基础宽表 |
| `ads_wide_user_create_v5_1d` | 用户创建宽表 V5 |

---

## 四、按业务域分类

### 4.1 交易域（Trade）

- 目标：订单、订阅、支付成功链路与首活转化分析
- 核心任务：`dwm_trade_user_order_1d`、`dwm_trade_user_pay_success_1d`、`dws_trade_user_first_activity_1d`

### 4.2 观看域（Watch）

- 目标：播放行为、播放质量、进度轨迹、剧集消费过程
- 核心任务：`dwm_watch_user_reel_play_1d`、`dwm_watch_user_reel_play_fail_1d`、`dws_watch_short_play_td`

### 4.3 用户域（User）

- 目标：活跃、会话时长、权限状态与事件宽表
- 核心任务：`dwm_user_wide_active_1d`、`dws_user_wide_active_td`、`dwm_user_wide_event_all_1d`

### 4.4 广告域（Ad）

- 目标：曝光、成本、收入、广告链路质量
- 核心任务：`dwm_ad_user_ad_impressions_1d`、`dwm_ad_advert_place_cost_1h`、`dws_ad_advert_place_cost_td`

### 4.5 流量域（Flow）

- 目标：请求、搜索入口、搜索行为效果
- 核心任务：`dwm_flow_user_reel_request_1d`、`dwm_flow_user_search_result_1d`

### 4.6 营销域（Market）

- 目标：Push 触达与活动入口点击转化
- 核心任务：`dwm_market_user_push_info_1d`、`dwm_market_user_bf_act_entry_show_click_all_1d`

### 4.7 累计域（Csum）

- 目标：关键累计指标沉淀（奖励、解锁、广告解锁）
- 核心任务：`dwm_csum_user_bonus_record_1d`、`dwm_csum_user_episode_unlock_success_1d`

### 4.8 互动域（Inter）

- 目标：任务点击与任务完成行为
- 核心任务：`dwm_inter_user_task_click_1d`、`dwm_inter_user_task_finish_1d`

---

## 五、小时级调度详情（sch_ads_hourly）

### 5.1 小时级任务结构（23 个）

#### 核心指标

- `tbl_ads_bi_core_indicators`
- `tbl_ads_bi_core_indicators_flareflow_sync`

#### 广告

- `ads_ad_perspective_v4`
- `ads_ad_scene_metrics`

#### 短剧

- `ads_bi_short_play_recharge`
- `ads_bi_short_play_recharge_flareflow_sync`
- `ads_bi_short_play_csum_info`
- `ads_bi_short_play_csum_info_flareflow_sync`

#### 监控与质量

- `ads_core_metrics`
- `ads_drama_play_metrics`
- `ads_login_metrics`
- `ads_drama_play_error_metrics`
- `ads_core_hours_metrics_monitoring_1h`
- `ads_core_hours_error_campaign_data_1h`

#### AB 测试与用户

- `ads_bi_abtest_data_1h`
- `ads_bi_audiences_event_user_group`
- `ads_bi_user_login_device_1d`
- `ads_bi_user_login_device_td`

#### CMS / 宽表 / API

- `ads_cms_audiences_user_info`
- `ads_cms_card_bin_rank`
- `ads_cms_payment_statistics`
- `ads_wide_user_create_v3_1d`
- `ads_api_user_watch_short_play_all`

### 5.2 小时级调度定位

- 用于补齐日级链路间隙中的监控和经营指标
- 优先保障看板场景中的“近 1 小时”与“当日累计”可见性
- 对外同步任务（flareflow）更多分布在小时链路，满足快速消费场景

---

## 六、数据同步机制（flareflow sync）

### 6.1 同步方式

部分 ADS 任务完成后会执行 **SHELL 类型同步任务**，通过 curl 调用 flareflow API 进行数据下发或刷新。

典型任务：

- `ads_bi_short_play_ranking_1d_flareflow_sync`
- `ads_bi_short_play_hot_1d_flareflow_sync`
- `tbl_ads_bi_core_indicators_flareflow_sync`
- `ads_bi_short_play_recharge_flareflow_sync`
- `ads_bi_short_play_csum_info_flareflow_sync`

### 6.2 同步链路示意

```text
StarRocks 指标表更新完成
        ↓
DolphinScheduler SHELL 节点执行 curl
        ↓
flareflow API 接收并触发下游系统刷新
        ↓
看板/服务端读取最新指标
```

### 6.3 机制价值

- 解耦“数仓计算”与“应用消费刷新”
- 避免业务系统轮询数据库
- 通过显式任务节点保证可观测性与可重试性

---

## 七、与离线数仓的对比

| 维度 | 实时数仓（本调度） | 离线数仓（批调度） |
|------|-------------------|-------------------|
| 存储引擎 | StarRocks | Hive |
| 数据接入 | Flink CDC 实时写入 | ODS 定时同步 |
| ODS 层 | 无独立 ODS 调度 | 有（全量/增量/分片） |
| 计算频率 | 小时 + 日级混合 | 日级 T+1 |
| 结果时效 | 分钟到小时级 | 次日可用 |
| 调度重点 | 指标快速产出与同步 | 全量稳定加工 |
| 外部同步 | flareflow API 同步 | 较少实时推送 |

对比结论：

1. 实时链路更偏“低延迟服务”。
2. 离线链路更偏“高稳定全量口径”。
3. 两者形成“实时监控 + 离线复盘”的互补体系。

---

## 八、血缘关系映射

### 8.1 SQL 与任务映射规则

SQL 文件根目录：

```text
/Users/mac/Desktop/bigdata/RealtimeDataWareHouse/starrocks/
```

通用映射模式：

```text
{任务名} -> {layer}/{任务名}.sql -> StarRocks 目标表
```

### 8.2 扫描结果

- 扫描 SQL：**266 个**
- 血缘事件：**267 个**
- 成功率：**100%**
- 标签类型：`REALTIME`

### 8.3 典型血缘链路示例

#### 示例 1：交易到 ADS

```text
dwm_trade_user_order_1d
    ↓
dws_trade_user_first_activity_1d
    ↓
ads_bi_core_indicators / ads_core_metrics
```

#### 示例 2：观看到短剧指标

```text
dwm_watch_user_reel_play_1d
    ↓
dws_watch_short_play_td
    ↓
ads_bi_short_play_base_data_td / ads_bi_short_play_content_td
```

#### 示例 3：广告成本到监控

```text
dwm_ad_advert_place_cost_1h
    ↓
dws_ad_advert_place_cost_td
    ↓
ads_ad_scene_metrics / ads_core_hours_error_campaign_data_1h
```

---

## 九、技术特点

1. **分层清晰且贴近实时分析场景**
   - DIM → DWM/DWS → ADS → 外部同步，结构稳定。

2. **双频调度协同**
   - 日级产出全局口径，小时级补充高时效看板。

3. **业务域解耦并行**
   - trade/watch/user/ad/flow/market/csum/inter 域独立演进。

4. **StarRocks 原生面向分析查询**
   - 面向高并发报表和近实时聚合查询。

5. **同步机制内建在工作流中**
   - flareflow_sync 作为显式节点，便于追踪状态与失败重试。

6. **血缘覆盖完整**
   - 266 SQL 全量扫描，267 事件提取，支持可追溯分析。

---

## 十、优化建议

### 10.1 调度与资源

1. 将 `sch_ads` 的 86 个子流程按主题拆分资源组，减少高峰资源抢占。
2. 对小时链路设置严格 SLA 分级（核心指标 > 运营指标 > 长尾指标）。
3. 对 1h 与 1d 混合任务设置错峰触发窗口，降低写入冲突概率。

### 10.2 稳定性与可观测性

1. 为所有 flareflow_sync 任务补齐统一超时、重试、告警模板。
2. 增加“上游完成时间 - 同步完成时间”延迟指标，监控端到端时效。
3. 对核心 ADS 表增加行数波动监控和空数据保护阈值。

### 10.3 血缘与治理

1. 将 267 个血缘事件接入可视化平台，展示跨层依赖图。
2. 对命名中拼写不一致任务（如 `subscrible`）建立别名规范，减少口径歧义。
3. 建议补充“任务级口径说明”元数据，支持 BI 与数据开发共用。

### 10.4 与离线协同

1. 建立实时-离线口径自动对账任务，按日输出差异报告。
2. 对核心指标（DAU、付费、播放）形成“实时快照 + 离线校准”双轨产物。
3. 以离线结果作为基线，定期评估实时任务延迟与精度偏差。

---

## 十一、总结

### 11.1 规模结论

- 实时工作流总计 15 个，主链路 `sch_all` 聚合 13 个关键子流程。
- ADS 层规模最大（86 子流程），承担最终业务指标产出。
- 小时级链路（23 任务）保障高时效看板与监控可用性。

### 11.2 架构结论

1. 已形成“Flink CDC + StarRocks + DolphinScheduler + flareflow”的完整实时生产闭环。
2. 分层结构与业务域划分清晰，可维护性与扩展性较好。
3. 通过外部 API 同步机制，打通了指标生产与业务消费链路。

### 11.3 后续重点

1. 进一步提升小时链路 SLA 稳定性与告警精度。
2. 深化实时-离线一致性治理，降低口径分歧成本。
3. 持续完善血缘可视化与任务元数据，提升故障排查效率。

---

**文档版本**: v1.0
**最后更新**: 2026-03-04
**下次更新**: 补充 workflow 节点级依赖明细与任务耗时统计
