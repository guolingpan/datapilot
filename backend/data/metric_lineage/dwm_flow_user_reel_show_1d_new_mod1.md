# dwm.dwm_flow_user_reel_show_1d_new

## 业务说明

**定义**：统计单用户维度每日短视频(Reel)的曝光汇总数据。

**使用场景**：产品运营与推荐算法团队使用，用于评估短视频分发效果、用户消费活跃度及推荐漏斗转化。


### 指标含义

- `show_cnt` — 用户单日内短视频的曝光总次数
- `distinct_reel_cnt` — 用户单日内曝光的去重短视频数量
- `total_show_duration` — 用户单日内短视频曝光的总时长


### 过滤条件含义

- `action_type = 'show' and page_id = 'reel'` → 仅筛选短视频场景的曝光行为


### 来源表作用

- `dwd_flow_user_action_di` — 提供用户前端行为明细数据

---

文件：dwm/dwm_flow_user_reel_show_1d_new_mod1.sql
层级：dwm


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `v`

**全部来源表**：