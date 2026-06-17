# ads.ads_bi_abtest_data_1h

## 业务说明

**定义**：统计短剧AB实验的小时级曝光与点击人数，用于评估策略效果。

**使用场景**：算法和产品经理使用，用于监控短剧AB实验效果，通过对比不同策略的曝光与点击转化率，辅助全量决策。


### 指标含义

- `show_unt` — 短剧曝光人数，基于曝光事件按用户去重计算
- `click_unt` — 短剧点击进房人数，基于进房事件按用户去重计算


### 过滤条件含义

- `WHERE dt = '${date_var}' AND event_name = 'reel_show'` → 限定为短剧曝光事件


### 来源表作用

- `dim.dim_short_play_id_info` — 提供短剧基础维度信息
- `dwd.dwd_flow_app_event_all_view` — 提供客户端短剧曝光行为明细
- `dwd.dwd_flow_server_event_view` — 提供服务端相关行为明细
- `dwm.dwm_watch_user_enter_reel_play_1d` — 提供用户进入短剧播放页行为
- `base_data` — 整合曝光与短剧维度的中间数据

---

文件：ads/ads_bi_abtest_data_1h.sql
层级：ads

## CTE 血缘

### CTE: base_data

  [MAIN] `dim.dim_short_play_id_info`  别名 `b`
    用到字段：short_play_code, short_play_id, dt, user_id, event_extra

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：dt, user_id, event_name, event_extra
    过滤条件：WHERE dt = '${date_var}' AND event_name = 'reel_show'

  [MAIN] `dwd.dwd_flow_server_event_view`
    用到字段：dt, user_id, event_extra
    过滤条件：WHERE dt = '${date_var}'

## 最终 SELECT 血缘

  [MAIN] `base_data`  别名 `a`
    用到字段：dt, strategy_id, short_play_code, user_id, short_play_id

  [LEFT] 内联子查询 `b`
    来源表：dwm.dwm_watch_user_enter_reel_play_1d
    过滤条件：dt = '${date_var}'

**分组维度**：1 / 2

**输出指标（聚合）**：
  - `show_unt` = `COALESCE(COUNT(DISTINCT a.user_id), 0) AS show_unt`
  - `click_unt` = `COALESCE(COUNT(DISTINCT b.user_id), 0) AS click_unt`

**全部来源表**：dim.dim_short_play_id_info | dwd.dwd_flow_app_event_all_view | dwd.dwd_flow_server_event_view | base_data