# dwm.dwm_watch_user_play_time_real_1d

## 业务说明

**定义**：统计单日用户维度的实际观看总时长，用于分析用户内容消费粘性。

**使用场景**：产品与运营团队用于监控大盘用户活跃度，评估内容吸引力及制定促活策略。


### 指标含义

- `play_time_real_1d` — 用户单日累计实际观看时长（剔除异常或无效播放）


### 过滤条件含义

- `play_time > 0` → 剔除播放时长为0的无效记录


### 来源表作用

- `dwd_watch_play_detail` — 提供用户每次观看行为的明细时长数据

---

文件：dwm/dwm_watch_user_play_time_real_1d.sql
层级：dwm


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `v`

**全部来源表**：