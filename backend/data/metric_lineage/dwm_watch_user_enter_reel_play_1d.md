# dwm.dwm_watch_user_enter_reel_play_1d

## 业务说明

**定义**：统计单日各用户进入短剧播放页的行为汇总，用于短剧转化分析。

**使用场景**：产品和运营用于分析短剧播放页的用户触达规模与活跃度，评估引流效果并优化短剧分发与推荐策略。


### 指标含义

- `enter_reel_play_cnt` — 单日内该用户进入短剧播放页的总次数


### 过滤条件含义

- `event_name IN ('enter_reel_play') AND NOT user_id IS NULL` → 筛选进入短剧播放页的有效登录用户


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供APP端底层用户行为事件明细数据

---

文件：dwm/dwm_watch_user_enter_reel_play_1d.sql
层级：dwm

## CTE 血缘

### CTE: a

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：dt, event_id, event_name, user_id, event_extra, server_time, platform, os_version, sys_language, app_language, country_code, app_version
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('enter_reel_play') AND NOT user_id IS NULL

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

**全部来源表**：dwd.dwd_flow_app_event_all_view