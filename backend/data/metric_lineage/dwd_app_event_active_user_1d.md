# dwd.dwd_app_event_active_user_1d

## 业务说明

**定义**：每日APP活跃用户明细表，包含用户基础信息及广告归因情况。

**使用场景**：供运营和增长团队使用，用于分析每日活跃用户规模、用户行为特征及广告投放带来的拉新促活效果。


### 过滤条件含义

- `event_name IN ('active_user', 'app_launch', 'app_start', 'interactive', 'interactive_by_push')` → 筛选代表用户活跃的各类APP事件
- `is_match = 1` → 筛选匹配成功的广告归因记录
- `TO_DATE(create_time) > TO_DATE('${date_var}' - INTERVAL '7' DAY) AND is_match = 1 AND is_valid_report_v3 = 1` → 筛选近7天有效且匹配成功的广告归因


### 来源表作用

- `src.src_app_event_all` — 提供APP端用户的底层行为事件明细
- `ods.ods_bs_user` — 提供活跃用户的账号基础属性信息
- `ods.ods_bs_ad_match` — 提供活跃用户的广告点击与归因匹配信息

---

文件：dwd/dwd_app_event_active_user_1d.sql
层级：dwd


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：src.src_app_event_all
    过滤条件：event_name IN ('active_user', 'app_launch', 'app_start', 'interactive', 'interactive_by_push') AND "day" = TO_DATE('${date_var}')

  [LEFT] `ods.ods_bs_user`  别名 `b`
    用到字段：user_id
    JOIN ON：a.uid = b.user_id

  [LEFT] 内联子查询 `c`
    来源表：ods.ods_bs_ad_match
    过滤条件：is_match /* is_merge = 2 and */ = 1) AS t WHERE ro = 1

  [LEFT] 内联子查询 `d`
    来源表：ods.ods_bs_ad_match
    过滤条件：TO_DATE(create_time) > TO_DATE('${date_var}' - INTERVAL '7' DAY) AND /* and is_merge=2 */ is_match = 1 AND is_valid_report_v3 = 1) AS t WHERE ro = 1

**全部来源表**：ods.ods_bs_user