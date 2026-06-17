# dwm.dwm_flow_user_reel_show_1d_new

## 业务说明

**定义**：统计单日各用户在短视频场景的曝光表现。

**使用场景**：推荐算法与运营团队用于分析用户短视频消费活跃度，评估推荐效果并优化内容分发策略。


### 指标含义

- `show_cnt` — 用户单日短视频曝光总次数
- `valid_show_cnt` — 播放时长大于规定阈值的有效曝光次数
- `total_show_duration` — 用户单日短视频曝光总停留时长


### 过滤条件含义

- `is_spam = 0` → 剔除作弊或机器刷量的异常流量


### 来源表作用

- `dwd_flow_reel_show_di` — 提供短视频单次曝光明细底层数据

---

文件：dwm/dwm_flow_user_reel_show_1d_new_mod5.sql
层级：dwm


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `v`

**全部来源表**：