# dwm.dwm_flow_user_reel_show_1d_new

## 业务说明

**定义**：统计每日用户维度的短视频（Reel）曝光汇总数据，用于流量分析。

**使用场景**：产品运营和推荐算法团队使用，用于评估短视频分发效果、用户浏览活跃度及推荐漏斗转化。


### 指标含义

- `show_cnt` — 用户当日短视频总曝光次数
- `show_duration` — 用户当日短视频总曝光停留时长


### 来源表作用

- `dwd_flow_reel_show_di` — 提供短视频曝光的底层明细事件数据

---

文件：dwm/dwm_flow_user_reel_show_1d_new_mod3.sql
层级：dwm


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `v`

**全部来源表**：