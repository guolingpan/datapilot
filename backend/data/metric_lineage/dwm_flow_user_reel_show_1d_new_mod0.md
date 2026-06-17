# dwm.dwm_flow_user_reel_show_1d_new

## 业务说明

**定义**：统计单日用户粒度的短视频(Reel)曝光汇总数据，用于流量分析

**使用场景**：推荐算法和产品运营团队使用，用于评估短视频分发效果、用户触达频次及推荐转化


### 指标含义

- `reel_show_cnt` — 用户单日内短视频的累计曝光总次数
- `reel_show_duration` — 用户单日内短视频曝光的累计停留时长


### 过滤条件含义

- `action_type = 'show' and module = 'reel'` → 筛选短视频模块的有效曝光行为


### 来源表作用

- `dwd_flow_log_di` — 提供基础的用户流量与行为明细数据

---

文件：dwm/dwm_flow_user_reel_show_1d_new_mod0.sql
层级：dwm


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `v`

**全部来源表**：