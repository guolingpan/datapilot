# Flink 项目血缘关系分析

**项目路径**: `/Users/mac/Desktop/bigdata/FlinkProject`
**分析时间**: 2026-03-04
**任务总数**: 7 个

---

## 一、配置信息

### 生产环境 (application.properties)
- **Kafka**: bigdata-server-01:6667, bigdata-server-02:6667, bigdata-server-03:6667
- **StarRocks**: us-feha:6033 (用户: dwuser)

### 测试环境 (application.test.properties)
- **StarRocks**: `<starrocks-test-host>:9030`（使用只读测试账号）

---

## 二、血缘关系汇总

### 1. 埋点数据 → StarRocks（实时）

| 任务名称 | 数据源 | 数据目标 | 说明 |
|---------|--------|---------|------|
| EntryPointAppEvent | Kafka: `ffff-app-appEventV1` | StarRocks: `src.src_app_event_all` | App 埋点事件实时写入 |
| EntryPointAudienceEvent | Kafka: `ffff-app-audiences-event` | StarRocks: `src.src_app_audiences_event` | 服务端埋点事件实时写入 |
| EntryPointClickAdLpV1 | Kafka: `ffff-app-bs-ad-click-lp` | StarRocks: `ods.ods_mg_click_ad_lp` | 广告点击落地页数据 V1 |
| EntryPointClickAdLp | Kafka: `ffff-app-android-lp`, `ffff-app-ios-lp` | StarRocks: `ods.ods_mg_click_ad_lp` | 广告点击落地页数据（多端） |

### 2. 埋点数据 → Hive（离线）

| 任务名称 | 数据源 | 数据目标 | 说明 |
|---------|--------|---------|------|
| EntryMain | Kafka: `sourceevent.ffff-app-appEventV1` | Hive: `src.src_app_event_all` | App 埋点事件离线归档 |
| EntryPointAudience | Kafka: `sourceaudiences.ffff-app-audiences-event` | Hive: `src.src_app_audiences_event` | 服务端埋点事件离线归档 |

### 3. MySQL CDC → StarRocks（实时同步）

| 任务名称 | 数据源 | 数据目标 | 说明 |
|---------|--------|---------|------|
| AwsEntryPoint | Kafka: `Flareflow_maxwell` (Maxwell CDC) | StarRocks: 动态表映射 | MySQL 单表 CDC 同步 |
| AwsEntryPointMulti | Kafka: `Flareflow_maxwell` (Maxwell CDC) | StarRocks: 动态多表映射 | MySQL 多表 CDC 同步 |

---

## 三、详细血缘关系

### 3.1 埋点数据流（Kafka → StarRocks/Hive）

#### 任务 1: EntryPointAppEvent
**文件**: `com.bigdata.flink.appeventtosr.EntryPointAppEvent`

**血缘关系**:
```
Kafka Topic: ffff-app-appEventV1
    ↓ (Consumer Group: app_event_all_to_sr_flink)
    ↓ (处理: AppEventProcessFunction)
    ↓
StarRocks: src.src_app_event_all
```

**字段映射**: JSON 格式，包含 event_name, user_id, device_id, timestamp 等

---

#### 任务 2: EntryPointAudienceEvent
**文件**: `com.bigdata.flink.appeventtosr.EntryPointAudienceEvent`

**血缘关系**:
```
Kafka Topic: ffff-app-audiences-event
    ↓ (Consumer Group: ffff-app-audiences-event_flink)
    ↓ (处理: AudienceEventProcessFunction)
    ↓
StarRocks: src.src_app_audiences_event
```

---

#### 任务 3: EntryPointClickAdLpV1
**文件**: `com.bigdata.flink.appeventtosr.EntryPointClickAdLpV1`

**血缘关系**:
```
Kafka Topic: ffff-app-bs-ad-click-lp
    ↓ (Consumer Group: ffff-app-bs-ad-click-lp)
    ↓ (处理: ClickAdLpV1ProcessFunction)
    ↓
StarRocks: ods.ods_mg_click_ad_lp
```

**用途**: 广告点击落地页数据采集

---

#### 任务 4: EntryPointClickAdLp
**文件**: `com.bigdata.flink.appeventtosr.EntryPointClickAdLp`

**血缘关系**:
```
Kafka Topic: ffff-app-android-lp (Android 端)
Kafka Topic: ffff-app-ios-lp (iOS 端)
    ↓ (Consumer Group: ffff-app-click-ad-lp)
    ↓ (处理: ClinkAdLpProcessFunction)
    ↓ (合并)
    ↓
StarRocks: ods.ods_mg_click_ad_lp
```

---

#### 任务 5: EntryMain (Hive)
**文件**: `com.bigdata.flink.appeventtohive.EntryMain`

**血缘关系**:
```
Kafka Topic: sourceevent.ffff-app-appEventV1
    ↓ (Consumer Group: sourceevent_ffff_app_appEventV1_flink)
    ↓ (Flink Table API)
    ↓
Hive: src.src_app_event_all
```

**特点**: 使用 Hive Catalog，支持分区写入

---

#### 任务 6: EntryPointAudience (Hive)
**文件**: `com.bigdata.flink.appeventtohive.EntryPointAudience`

**血缘关系**:
```
Kafka Topic: sourceaudiences.ffff-app-audiences-event
    ↓ (Consumer Group: sourceaudiences_ffff_app_audiences_event_flink)
    ↓ (Flink Table API)
    ↓
Hive: src.src_app_audiences_event
```

---

### 3.2 MySQL CDC 同步（Maxwell → StarRocks）

#### 任务 7: AwsEntryPoint (单表同步)
**文件**: `com.bigdata.flink.mysqltosr.AwsEntryPoint`

**血缘关系**:
```
MySQL 数据库 (任意表)
    ↓ (Maxwell CDC)
    ↓
Kafka Topic: Flareflow_maxwell
    ↓ (解析 Maxwell JSON)
    ↓ (按主键分组)
    ↓ (UPSERT/DELETE 操作)
    ↓
StarRocks: {动态配置的目标表}
```

**配置方式**: 通过 JobInfo 参数传入
```json
{
  "sourceTableName": "mysql_db.source_table",
  "targetTableName": "ods.target_table",
  "primaryKeys": ["id"]
}
```

**支持的操作**:
- INSERT → UPSERT
- UPDATE → UPSERT
- DELETE → DELETE

---

#### 任务 8: AwsEntryPointMulti (多表同步)
**文件**: `com.bigdata.flink.mysqltosr.AwsEntryPointMulti`

**血缘关系**:
```
MySQL 数据库 (多个表)
    ↓ (Maxwell CDC)
    ↓
Kafka Topic: Flareflow_maxwell
    ↓ (解析 Maxwell JSON)
    ↓ (按表名路由)
    ├─→ StarRocks: ods.table1
    ├─→ StarRocks: ods.table2
    └─→ StarRocks: ods.table3
```

**配置方式**: 通过 MultiJobInfo 参数传入多个表映射

---

## 四、数据流向总览

```
┌─────────────────────────────────────────────────────────────┐
│                        Kafka 集群                            │
├─────────────────────────────────────────────────────────────┤
│  埋点 Topics:                                                │
│  - ffff-app-appEventV1                                      │
│  - ffff-app-audiences-event                                 │
│  - ffff-app-bs-ad-click-lp                                  │
│  - ffff-app-android-lp                                      │
│  - ffff-app-ios-lp                                          │
│                                                              │
│  CDC Topics:                                                 │
│  - Flareflow_maxwell (Maxwell CDC)                          │
└─────────────────────────────────────────────────────────────┘
                          ↓
┌─────────────────────────────────────────────────────────────┐
│                     Flink 实时处理                           │
├─────────────────────────────────────────────────────────────┤
│  - 数据清洗与转换                                            │
│  - 字段映射                                                  │
│  - 主键去重                                                  │
│  - CDC 操作解析 (UPSERT/DELETE)                             │
└─────────────────────────────────────────────────────────────┘
                          ↓
        ┌─────────────────┴─────────────────┐
        ↓                                     ↓
┌──────────────────┐              ┌──────────────────┐
│  StarRocks (实时) │              │   Hive (离线)     │
├──────────────────┤              ├──────────────────┤
│ src 层:          │              │ src 层:          │
│ - src_app_event  │              │ - src_app_event  │
│ - src_audiences  │              │ - src_audiences  │
│                  │              │                  │
│ ods 层:          │              │                  │
│ - ods_mg_*       │              │                  │
│ - ods_bs_*       │              │                  │
└──────────────────┘              └──────────────────┘
```

---

## 五、需要手动补丁的血缘关系

以下血缘关系无法从 SQL 文件自动提取，需要通过手动补丁录入：

### 5.1 Kafka → StarRocks (实时埋点)

| 源 | 目标 | 工具 | 说明 |
|----|------|------|------|
| Kafka: ffff-app-appEventV1 | src.src_app_event_all | Flink | App 埋点实时流 |
| Kafka: ffff-app-audiences-event | src.src_app_audiences_event | Flink | 服务端埋点实时流 |
| Kafka: ffff-app-bs-ad-click-lp | ods.ods_mg_click_ad_lp | Flink | 广告点击数据 |
| Kafka: ffff-app-android-lp | ods.ods_mg_click_ad_lp | Flink | Android 广告点击 |
| Kafka: ffff-app-ios-lp | ods.ods_mg_click_ad_lp | Flink | iOS 广告点击 |

### 5.2 Kafka → Hive (离线归档)

| 源 | 目标 | 工具 | 说明 |
|----|------|------|------|
| Kafka: sourceevent.ffff-app-appEventV1 | Hive: src.src_app_event_all | Flink | App 埋点离线归档 |
| Kafka: sourceaudiences.ffff-app-audiences-event | Hive: src.src_app_audiences_event | Flink | 服务端埋点离线归档 |

### 5.3 MySQL CDC → StarRocks (ODS 层同步)

**说明**: MySQL CDC 通过 Maxwell + Flink 实时同步到 StarRocks ODS 层。具体的表映射关系需要查看 Airflow/DolphinScheduler 调度配置或运维文档。

**已知的 ODS 表**（可能通过 CDC 同步）:
- ods.ods_bs_user
- ods.ods_bs_order
- ods.ods_bs_subscription_user
- ods.ods_mg_campaign
- ods.ods_mg_short_play
- ods.ods_mg_material
- ... (其他 ods_bs_* 和 ods_mg_* 表)

**建议**: 与运维团队确认具体的 MySQL → StarRocks 表映射关系。

---

## 六、技术特点

### 6.1 Checkpoint 机制
- **间隔**: 5-10 分钟
- **存储**: HDFS/S3
- **作用**: 故障恢复，保证 Exactly-Once 语义

### 6.2 数据格式
- **Kafka**: JSON 格式
- **StarRocks**: JSON 格式，使用 StarRocksSink
- **Hive**: 自定义分隔符 (\x01, \x02)

### 6.3 CDC 同步特性
- **工具**: Maxwell (MySQL Binlog 解析)
- **操作支持**: INSERT, UPDATE, DELETE
- **主键处理**: 自动识别主键，支持 UPSERT
- **过滤**: FilterByStarRocksMode 过滤无效数据

---

## 七、维护建议

1. **监控 Flink 任务状态**: 确保所有任务正常运行
2. **Kafka Lag 监控**: 监控消费延迟，及时发现问题
3. **StarRocks 写入监控**: 监控写入 QPS 和失败率
4. **定期更新血缘补丁**: 当新增 Flink 任务时，及时更新手动补丁
5. **配置管理**: 将 JobInfo 配置集中管理，便于追溯

---

## 八、下一步行动

1. **Step 8**: 识别血缘缺失表（对比 DDL 与 SQL 血缘）
2. **手动补丁录入**: 将上述 Flink 血缘关系录入系统
3. **调研 MySQL CDC 映射**: 与运维确认具体的 MySQL → StarRocks 表映射
4. **Python 脚本分析**: 分析 RealtimeDataWareHouse/python 和 batchdatawarehouse/python 中的数据流向

---

**文档版本**: v1.0
**最后更新**: 2026-03-04
