# ads.ads_bi_short_play_content_1d

## 业务说明

**定义**：短剧内容每日表现报表，用于分析各集观看留存及成本情况。

**使用场景**：短剧运营和投放人员使用，用于评估短剧单集吸引力、用户留存漏斗及投放成本效益，指导内容优化。


### 指标含义

- `cost_amt` — 当日该短剧的最大消耗金额或成本
- `episode1` — 第1集观看用户数（精确去重）
- `episode2` — 第2集观看用户数（精确去重）
- `episode3` — 第3集观看用户数（精确去重）
- `episode4` — 第4集观看用户数（精确去重）
- `episode5` — 第5集观看用户数（精确去重）
- `episode6` — 第6集观看用户数（精确去重）
- `episode7` — 第7集观看用户数（精确去重）
- `episode8` — 第8集观看用户数（精确去重）
- `episode9` — 第9集观看用户数（精确去重）


### 过滤条件含义

- `a.dt = '${date_var}' AND event_name = 'like_click'` → 筛选用户的点赞行为事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App内用户行为明细数据

---

文件：ads/ads_bi_short_play_content_1d.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a1`

  [LEFT] 内联子查询 `a2`
    来源表：dwd.dwd_flow_app_event_all_view
    过滤条件：a.dt = '${date_var}' AND event_name = 'like_click'

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15

**输出指标（聚合）**：
  - `cost_amt` = `MAX(cost_amt) AS cost_amt`
  - `episode1` = `BITMAP_UNION(CASE WHEN episode = 1 THEN watch_unt ELSE NULL END) AS episode1`
  - `episode2` = `BITMAP_UNION(CASE WHEN episode = 2 THEN watch_unt ELSE NULL END) AS episode2`
  - `episode3` = `BITMAP_UNION(CASE WHEN episode = 3 THEN watch_unt ELSE NULL END) AS episode3`
  - `episode4` = `BITMAP_UNION(CASE WHEN episode = 4 THEN watch_unt ELSE NULL END) AS episode4`
  - `episode5` = `BITMAP_UNION(CASE WHEN episode = 5 THEN watch_unt ELSE NULL END) AS episode5`
  - `episode6` = `BITMAP_UNION(CASE WHEN episode = 6 THEN watch_unt ELSE NULL END) AS episode6`
  - `episode7` = `BITMAP_UNION(CASE WHEN episode = 7 THEN watch_unt ELSE NULL END) AS episode7`
  - `episode8` = `BITMAP_UNION(CASE WHEN episode = 8 THEN watch_unt ELSE NULL END) AS episode8`
  - `episode9` = `BITMAP_UNION(CASE WHEN episode = 9 THEN watch_unt ELSE NULL END) AS episode9`
  - `episode10` = `BITMAP_UNION(CASE WHEN episode = 10 THEN watch_unt ELSE NULL END) AS episode10`
  - `episode11` = `BITMAP_UNION(CASE WHEN episode = 11 THEN watch_unt ELSE NULL END) AS episode11`
  - `episode12` = `BITMAP_UNION(CASE WHEN episode = 12 THEN watch_unt ELSE NULL END) AS episode12`
  - `episode13` = `BITMAP_UNION(CASE WHEN episode = 13 THEN watch_unt ELSE NULL END) AS episode13`
  - `episode14` = `BITMAP_UNION(CASE WHEN episode = 14 THEN watch_unt ELSE NULL END) AS episode14`
  - `episode15` = `BITMAP_UNION(CASE WHEN episode = 15 THEN watch_unt ELSE NULL END) AS episode15`
  - `episode16` = `BITMAP_UNION(CASE WHEN episode = 16 THEN watch_unt ELSE NULL END) AS episode16`
  - `episode17` = `BITMAP_UNION(CASE WHEN episode = 17 THEN watch_unt ELSE NULL END) AS episode17`
  - `episode18` = `BITMAP_UNION(CASE WHEN episode = 18 THEN watch_unt ELSE NULL END) AS episode18`
  - `episode19` = `BITMAP_UNION(CASE WHEN episode = 19 THEN watch_unt ELSE NULL END) AS episode19`
  - `episode20` = `BITMAP_UNION(CASE WHEN episode = 20 THEN watch_unt ELSE NULL END) AS episode20`
  - `episode21` = `BITMAP_UNION(CASE WHEN episode = 21 THEN watch_unt ELSE NULL END) AS episode21`
  - `episode22` = `BITMAP_UNION(CASE WHEN episode = 22 THEN watch_unt ELSE NULL END) AS episode22`
  - `episode23` = `BITMAP_UNION(CASE WHEN episode = 23 THEN watch_unt ELSE NULL END) AS episode23`
  - `episode24` = `BITMAP_UNION(CASE WHEN episode = 24 THEN watch_unt ELSE NULL END) AS episode24`
  - `episode25` = `BITMAP_UNION(CASE WHEN episode = 25 THEN watch_unt ELSE NULL END) AS episode25`
  - `episode26` = `BITMAP_UNION(CASE WHEN episode = 26 THEN watch_unt ELSE NULL END) AS episode26`
  - `episode27` = `BITMAP_UNION(CASE WHEN episode = 27 THEN watch_unt ELSE NULL END) AS episode27`
  - `episode28` = `BITMAP_UNION(CASE WHEN episode = 28 THEN watch_unt ELSE NULL END) AS episode28`
  - `episode29` = `BITMAP_UNION(CASE WHEN episode = 29 THEN watch_unt ELSE NULL END) AS episode29`
  - `episode30` = `BITMAP_UNION(CASE WHEN episode = 30 THEN watch_unt ELSE NULL END) AS episode30`
  - `episode31` = `BITMAP_UNION(CASE WHEN episode = 31 THEN watch_unt ELSE NULL END) AS episode31`
  - `episode32` = `BITMAP_UNION(CASE WHEN episode = 32 THEN watch_unt ELSE NULL END) AS episode32`
  - `episode33` = `BITMAP_UNION(CASE WHEN episode = 33 THEN watch_unt ELSE NULL END) AS episode33`
  - `episode34` = `BITMAP_UNION(CASE WHEN episode = 34 THEN watch_unt ELSE NULL END) AS episode34`
  - `episode35` = `BITMAP_UNION(CASE WHEN episode = 35 THEN watch_unt ELSE NULL END) AS episode35`
  - `episode36` = `BITMAP_UNION(CASE WHEN episode = 36 THEN watch_unt ELSE NULL END) AS episode36`
  - `episode37` = `BITMAP_UNION(CASE WHEN episode = 37 THEN watch_unt ELSE NULL END) AS episode37`
  - `episode38` = `BITMAP_UNION(CASE WHEN episode = 38 THEN watch_unt ELSE NULL END) AS episode38`
  - `episode39` = `BITMAP_UNION(CASE WHEN episode = 39 THEN watch_unt ELSE NULL END) AS episode39`
  - `episode40` = `BITMAP_UNION(CASE WHEN episode = 40 THEN watch_unt ELSE NULL END) AS episode40`
  - `episode41` = `BITMAP_UNION(CASE WHEN episode = 41 THEN watch_unt ELSE NULL END) AS episode41`
  - `episode42` = `BITMAP_UNION(CASE WHEN episode = 42 THEN watch_unt ELSE NULL END) AS episode42`
  - `episode43` = `BITMAP_UNION(CASE WHEN episode = 43 THEN watch_unt ELSE NULL END) AS episode43`
  - `episode44` = `BITMAP_UNION(CASE WHEN episode = 44 THEN watch_unt ELSE NULL END) AS episode44`
  - `episode45` = `BITMAP_UNION(CASE WHEN episode = 45 THEN watch_unt ELSE NULL END) AS episode45`
  - `episode46` = `BITMAP_UNION(CASE WHEN episode = 46 THEN watch_unt ELSE NULL END) AS episode46`
  - `episode47` = `BITMAP_UNION(CASE WHEN episode = 47 THEN watch_unt ELSE NULL END) AS episode47`
  - `episode48` = `BITMAP_UNION(CASE WHEN episode = 48 THEN watch_unt ELSE NULL END) AS episode48`
  - `episode49` = `BITMAP_UNION(CASE WHEN episode = 49 THEN watch_unt ELSE NULL END) AS episode49`
  - `episode50` = `BITMAP_UNION(CASE WHEN episode = 50 THEN watch_unt ELSE NULL END) AS episode50`
  - `episode51` = `BITMAP_UNION(CASE WHEN episode = 51 THEN watch_unt ELSE NULL END) AS episode51`
  - `episode52` = `BITMAP_UNION(CASE WHEN episode = 52 THEN watch_unt ELSE NULL END) AS episode52`
  - `episode53` = `BITMAP_UNION(CASE WHEN episode = 53 THEN watch_unt ELSE NULL END) AS episode53`
  - `episode54` = `BITMAP_UNION(CASE WHEN episode = 54 THEN watch_unt ELSE NULL END) AS episode54`
  - `episode55` = `BITMAP_UNION(CASE WHEN episode = 55 THEN watch_unt ELSE NULL END) AS episode55`
  - `episode56` = `BITMAP_UNION(CASE WHEN episode = 56 THEN watch_unt ELSE NULL END) AS episode56`
  - `episode57` = `BITMAP_UNION(CASE WHEN episode = 57 THEN watch_unt ELSE NULL END) AS episode57`
  - `episode58` = `BITMAP_UNION(CASE WHEN episode = 58 THEN watch_unt ELSE NULL END) AS episode58`
  - `episode59` = `BITMAP_UNION(CASE WHEN episode = 59 THEN watch_unt ELSE NULL END) AS episode59`
  - `episode60` = `BITMAP_UNION(CASE WHEN episode = 60 THEN watch_unt ELSE NULL END) AS episode60`
  - `episode61` = `BITMAP_UNION(CASE WHEN episode = 61 THEN watch_unt ELSE NULL END) AS episode61`
  - `episode62` = `BITMAP_UNION(CASE WHEN episode = 62 THEN watch_unt ELSE NULL END) AS episode62`
  - `episode63` = `BITMAP_UNION(CASE WHEN episode = 63 THEN watch_unt ELSE NULL END) AS episode63`
  - `episode64` = `BITMAP_UNION(CASE WHEN episode = 64 THEN watch_unt ELSE NULL END) AS episode64`
  - `episode65` = `BITMAP_UNION(CASE WHEN episode = 65 THEN watch_unt ELSE NULL END) AS episode65`
  - `episode66` = `BITMAP_UNION(CASE WHEN episode = 66 THEN watch_unt ELSE NULL END) AS episode66`
  - `episode67` = `BITMAP_UNION(CASE WHEN episode = 67 THEN watch_unt ELSE NULL END) AS episode67`
  - `episode68` = `BITMAP_UNION(CASE WHEN episode = 68 THEN watch_unt ELSE NULL END) AS episode68`
  - `episode69` = `BITMAP_UNION(CASE WHEN episode = 69 THEN watch_unt ELSE NULL END) AS episode69`
  - `episode70` = `BITMAP_UNION(CASE WHEN episode = 70 THEN watch_unt ELSE NULL END) AS episode70`
  - `episode71` = `BITMAP_UNION(CASE WHEN episode = 71 THEN watch_unt ELSE NULL END) AS episode71`
  - `episode72` = `BITMAP_UNION(CASE WHEN episode = 72 THEN watch_unt ELSE NULL END) AS episode72`
  - `episode73` = `BITMAP_UNION(CASE WHEN episode = 73 THEN watch_unt ELSE NULL END) AS episode73`
  - `episode74` = `BITMAP_UNION(CASE WHEN episode = 74 THEN watch_unt ELSE NULL END) AS episode74`
  - `episode75` = `BITMAP_UNION(CASE WHEN episode = 75 THEN watch_unt ELSE NULL END) AS episode75`
  - `episode76` = `BITMAP_UNION(CASE WHEN episode = 76 THEN watch_unt ELSE NULL END) AS episode76`
  - `episode77` = `BITMAP_UNION(CASE WHEN episode = 77 THEN watch_unt ELSE NULL END) AS episode77`
  - `episode78` = `BITMAP_UNION(CASE WHEN episode = 78 THEN watch_unt ELSE NULL END) AS episode78`
  - `episode79` = `BITMAP_UNION(CASE WHEN episode = 79 THEN watch_unt ELSE NULL END) AS episode79`
  - `episode80` = `BITMAP_UNION(CASE WHEN episode = 80 THEN watch_unt ELSE NULL END) AS episode80`
  - `episode81` = `BITMAP_UNION(CASE WHEN episode = 81 THEN watch_unt ELSE NULL END) AS episode81`
  - `episode82` = `BITMAP_UNION(CASE WHEN episode = 82 THEN watch_unt ELSE NULL END) AS episode82`
  - `episode83` = `BITMAP_UNION(CASE WHEN episode = 83 THEN watch_unt ELSE NULL END) AS episode83`
  - `episode84` = `BITMAP_UNION(CASE WHEN episode = 84 THEN watch_unt ELSE NULL END) AS episode84`
  - `episode85` = `BITMAP_UNION(CASE WHEN episode = 85 THEN watch_unt ELSE NULL END) AS episode85`
  - `episode86` = `BITMAP_UNION(CASE WHEN episode = 86 THEN watch_unt ELSE NULL END) AS episode86`
  - `episode87` = `BITMAP_UNION(CASE WHEN episode = 87 THEN watch_unt ELSE NULL END) AS episode87`
  - `episode88` = `BITMAP_UNION(CASE WHEN episode = 88 THEN watch_unt ELSE NULL END) AS episode88`
  - `episode89` = `BITMAP_UNION(CASE WHEN episode = 89 THEN watch_unt ELSE NULL END) AS episode89`
  - `episode90` = `BITMAP_UNION(CASE WHEN episode = 90 THEN watch_unt ELSE NULL END) AS episode90`
  - `episode91` = `BITMAP_UNION(CASE WHEN episode = 91 THEN watch_unt ELSE NULL END) AS episode91`
  - `episode92` = `BITMAP_UNION(CASE WHEN episode = 92 THEN watch_unt ELSE NULL END) AS episode92`
  - `episode93` = `BITMAP_UNION(CASE WHEN episode = 93 THEN watch_unt ELSE NULL END) AS episode93`
  - `episode94` = `BITMAP_UNION(CASE WHEN episode = 94 THEN watch_unt ELSE NULL END) AS episode94`
  - `episode95` = `BITMAP_UNION(CASE WHEN episode = 95 THEN watch_unt ELSE NULL END) AS episode95`
  - `episode96` = `BITMAP_UNION(CASE WHEN episode = 96 THEN watch_unt ELSE NULL END) AS episode96`
  - `episode97` = `BITMAP_UNION(CASE WHEN episode = 97 THEN watch_unt ELSE NULL END) AS episode97`
  - `episode98` = `BITMAP_UNION(CASE WHEN episode = 98 THEN watch_unt ELSE NULL END) AS episode98`
  - `episode99` = `BITMAP_UNION(CASE WHEN episode = 99 THEN watch_unt ELSE NULL END) AS episode99`
  - `episode100` = `BITMAP_UNION(CASE WHEN episode = 100 THEN watch_unt ELSE NULL END) AS episode100`
  - `episode101` = `BITMAP_UNION(CASE WHEN episode = 101 THEN watch_unt ELSE NULL END) AS episode101`
  - `episode102` = `BITMAP_UNION(CASE WHEN episode = 102 THEN watch_unt ELSE NULL END) AS episode102`
  - `episode103` = `BITMAP_UNION(CASE WHEN episode = 103 THEN watch_unt ELSE NULL END) AS episode103`
  - `episode104` = `BITMAP_UNION(CASE WHEN episode = 104 THEN watch_unt ELSE NULL END) AS episode104`
  - `episode105` = `BITMAP_UNION(CASE WHEN episode = 105 THEN watch_unt ELSE NULL END) AS episode105`
  - `episode106` = `BITMAP_UNION(CASE WHEN episode = 106 THEN watch_unt ELSE NULL END) AS episode106`
  - `episode107` = `BITMAP_UNION(CASE WHEN episode = 107 THEN watch_unt ELSE NULL END) AS episode107`
  - `episode108` = `BITMAP_UNION(CASE WHEN episode = 108 THEN watch_unt ELSE NULL END) AS episode108`
  - `episode109` = `BITMAP_UNION(CASE WHEN episode = 109 THEN watch_unt ELSE NULL END) AS episode109`
  - `episode110` = `BITMAP_UNION(CASE WHEN episode = 110 THEN watch_unt ELSE NULL END) AS episode110`
  - `episode111` = `BITMAP_UNION(CASE WHEN episode = 111 THEN watch_unt ELSE NULL END) AS episode111`
  - `episode112` = `BITMAP_UNION(CASE WHEN episode = 112 THEN watch_unt ELSE NULL END) AS episode112`
  - `episode113` = `BITMAP_UNION(CASE WHEN episode = 113 THEN watch_unt ELSE NULL END) AS episode113`
  - `episode114` = `BITMAP_UNION(CASE WHEN episode = 114 THEN watch_unt ELSE NULL END) AS episode114`
  - `episode115` = `BITMAP_UNION(CASE WHEN episode = 115 THEN watch_unt ELSE NULL END) AS episode115`
  - `episode116` = `BITMAP_UNION(CASE WHEN episode = 116 THEN watch_unt ELSE NULL END) AS episode116`
  - `episode117` = `BITMAP_UNION(CASE WHEN episode = 117 THEN watch_unt ELSE NULL END) AS episode117`
  - `episode118` = `BITMAP_UNION(CASE WHEN episode = 118 THEN watch_unt ELSE NULL END) AS episode118`
  - `episode119` = `BITMAP_UNION(CASE WHEN episode = 119 THEN watch_unt ELSE NULL END) AS episode119`
  - `episode120` = `BITMAP_UNION(CASE WHEN episode = 120 THEN watch_unt ELSE NULL END) AS episode120`
  - `episode121` = `BITMAP_UNION(CASE WHEN episode = 121 THEN watch_unt ELSE NULL END) AS episode121`
  - `episode122` = `BITMAP_UNION(CASE WHEN episode = 122 THEN watch_unt ELSE NULL END) AS episode122`
  - `episode123` = `BITMAP_UNION(CASE WHEN episode = 123 THEN watch_unt ELSE NULL END) AS episode123`
  - `episode124` = `BITMAP_UNION(CASE WHEN episode = 124 THEN watch_unt ELSE NULL END) AS episode124`
  - `episode125` = `BITMAP_UNION(CASE WHEN episode = 125 THEN watch_unt ELSE NULL END) AS episode125`
  - `episode126` = `BITMAP_UNION(CASE WHEN episode = 126 THEN watch_unt ELSE NULL END) AS episode126`
  - `episode127` = `BITMAP_UNION(CASE WHEN episode = 127 THEN watch_unt ELSE NULL END) AS episode127`
  - `episode128` = `BITMAP_UNION(CASE WHEN episode = 128 THEN watch_unt ELSE NULL END) AS episode128`
  - `episode129` = `BITMAP_UNION(CASE WHEN episode = 129 THEN watch_unt ELSE NULL END) AS episode129`
  - `episode130` = `BITMAP_UNION(CASE WHEN episode = 130 THEN watch_unt ELSE NULL END) AS episode130`
  - `episode131` = `BITMAP_UNION(CASE WHEN episode = 131 THEN watch_unt ELSE NULL END) AS episode131`
  - `episode132` = `BITMAP_UNION(CASE WHEN episode = 132 THEN watch_unt ELSE NULL END) AS episode132`
  - `episode133` = `BITMAP_UNION(CASE WHEN episode = 133 THEN watch_unt ELSE NULL END) AS episode133`
  - `episode134` = `BITMAP_UNION(CASE WHEN episode = 134 THEN watch_unt ELSE NULL END) AS episode134`
  - `episode135` = `BITMAP_UNION(CASE WHEN episode = 135 THEN watch_unt ELSE NULL END) AS episode135`
  - `episode136` = `BITMAP_UNION(CASE WHEN episode = 136 THEN watch_unt ELSE NULL END) AS episode136`
  - `episode137` = `BITMAP_UNION(CASE WHEN episode = 137 THEN watch_unt ELSE NULL END) AS episode137`
  - `episode138` = `BITMAP_UNION(CASE WHEN episode = 138 THEN watch_unt ELSE NULL END) AS episode138`
  - `episode139` = `BITMAP_UNION(CASE WHEN episode = 139 THEN watch_unt ELSE NULL END) AS episode139`
  - `episode140` = `BITMAP_UNION(CASE WHEN episode = 140 THEN watch_unt ELSE NULL END) AS episode140`
  - `episode141` = `BITMAP_UNION(CASE WHEN episode = 141 THEN watch_unt ELSE NULL END) AS episode141`
  - `episode142` = `BITMAP_UNION(CASE WHEN episode = 142 THEN watch_unt ELSE NULL END) AS episode142`
  - `episode143` = `BITMAP_UNION(CASE WHEN episode = 143 THEN watch_unt ELSE NULL END) AS episode143`
  - `episode144` = `BITMAP_UNION(CASE WHEN episode = 144 THEN watch_unt ELSE NULL END) AS episode144`
  - `episode145` = `BITMAP_UNION(CASE WHEN episode = 145 THEN watch_unt ELSE NULL END) AS episode145`
  - `episode146` = `BITMAP_UNION(CASE WHEN episode = 146 THEN watch_unt ELSE NULL END) AS episode146`
  - `episode147` = `BITMAP_UNION(CASE WHEN episode = 147 THEN watch_unt ELSE NULL END) AS episode147`
  - `episode148` = `BITMAP_UNION(CASE WHEN episode = 148 THEN watch_unt ELSE NULL END) AS episode148`
  - `episode149` = `BITMAP_UNION(CASE WHEN episode = 149 THEN watch_unt ELSE NULL END) AS episode149`
  - `episode150` = `BITMAP_UNION(CASE WHEN episode = 150 THEN watch_unt ELSE NULL END) AS episode150`
  - `gt150` = `BITMAP_UNION(CASE WHEN episode > 150 THEN watch_unt ELSE NULL END) AS gt150`
  - `like_unt` = `BITMAP_UNION(like_unt) AS like_unt`

**全部来源表**：