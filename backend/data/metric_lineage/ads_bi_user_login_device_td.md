# ads.ads_bi_user_login_device_td

## 业务说明

**定义**：统计截至当日的用户登录设备累计信息及登录次数，面向用户设备画像场景。

**使用场景**：产品和运营团队使用，用于分析用户设备偏好、追踪设备生命周期，辅助制定APP设备适配策略及精准营销。


### 指标含义

- `first_login_time` — 用户在该设备的首次登录时间
- `last_login_time` — 用户在该设备的最近一次登录时间
- `login_count` — 用户在该设备的累计登录总次数


### 来源表作用

- `ads.ads_bi_user_login_device_1d` — 提供单日新增或更新的用户设备登录明细
- `ads.ads_bi_user_login` — 提供历史累计的用户设备登录基础数据

---

文件：ads/ads_bi_user_login_device_td.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：ads.ads_bi_user_login_device_1d, ads.ads_bi_user_login
    过滤条件：dt = '${date_var}' UNION ALL SELECT user_id, platform, device_id, device_model, first_login_time, last_login_time, login_count FROM ads.ads_bi_user_login

**全部来源表**：