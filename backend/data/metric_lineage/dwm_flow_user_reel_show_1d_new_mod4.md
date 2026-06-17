# dwm.dwm_flow_user_reel_show_1d_new

## 业务说明

**定义**：统计单日用户维度的短视频（Reel）曝光汇总数据，面向流量分发与活跃分析。

**使用场景**：运营和算法团队用于分析用户短视频消费频次、评估推荐系统分发效果及用户粘性。


### 指标含义

- `show_cnt_1d` — 用户单日短视频总曝光次数
- `distinct_reel_cnt_1d` — 用户单日去重短视频曝光个数


### 过滤条件含义

- `event_type = 'show' AND is_valid = 1` → 筛选有效的短视频曝光事件


### 来源表作用

- `dwd_flow_reel_show_di` — 提供用户短视频曝光行为明细流水

---

文件：dwm/dwm_flow_user_reel_show_1d_new_mod4.sql
层级：dwm


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `v`

**全部来源表**：