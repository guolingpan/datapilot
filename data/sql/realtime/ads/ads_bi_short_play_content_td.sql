

/*

 CREATE TABLE `ads_bi_short_play_content_td` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `short_play_id` bigint(20) NOT NULL COMMENT "剧id",
  `short_play_code` bigint(20) NOT NULL COMMENT "剧code",
  `short_play_name` varchar(500)  NULL COMMENT "短剧名称",
  `short_play_name_alias` varchar(500)  NULL COMMENT "短剧名称（别名）",
  `short_play_type` varchar(500)  NULL COMMENT "短剧类型 1-自制剧 2-解说剧 3-配音翻译剧 ,4-字幕翻译剧，5-版权剧,6-测试剧，7-AI翻译剧，8-自制翻译剧",
  `language_name` varchar(500)  NULL COMMENT "语言中文名称",

  `total_episode` int NULL COMMENT "总集数",
  `release_time` date NULL COMMENT "上线时间",
  `cost_amt` decimal(38, 9) NULL COMMENT "累计消耗",
  `cost_net_amt` decimal(38, 9) NULL COMMENT "累计净消耗",


    `episode1_user_cnt` bitmap NULL COMMENT "第1集播放人数",
    `episode2_user_cnt` bitmap NULL COMMENT "第2集播放人数",
    `episode3_user_cnt` bitmap NULL COMMENT "第3集播放人数",
    `episode4_user_cnt` bitmap NULL COMMENT "第4集播放人数",
    `episode5_user_cnt` bitmap NULL COMMENT "第5集播放人数",
    `episode6_user_cnt` bitmap NULL COMMENT "第6集播放人数",
    `episode7_user_cnt` bitmap NULL COMMENT "第7集播放人数",
    `episode8_user_cnt` bitmap NULL COMMENT "第8集播放人数",
    `episode9_user_cnt` bitmap NULL COMMENT "第9集播放人数",
    `episode10_user_cnt` bitmap NULL COMMENT "第10集播放人数",
    `episode11_user_cnt` bitmap NULL COMMENT "第11集播放人数",
    `episode12_user_cnt` bitmap NULL COMMENT "第12集播放人数",
    `episode13_user_cnt` bitmap NULL COMMENT "第13集播放人数",
    `episode14_user_cnt` bitmap NULL COMMENT "第14集播放人数",
    `episode15_user_cnt` bitmap NULL COMMENT "第15集播放人数",
    `episode16_user_cnt` bitmap NULL COMMENT "第16集播放人数",
    `episode17_user_cnt` bitmap NULL COMMENT "第17集播放人数",
    `episode18_user_cnt` bitmap NULL COMMENT "第18集播放人数",
    `episode19_user_cnt` bitmap NULL COMMENT "第19集播放人数",
    `episode20_user_cnt` bitmap NULL COMMENT "第20集播放人数",
    `episode21_user_cnt` bitmap NULL COMMENT "第21集播放人数",
    `episode22_user_cnt` bitmap NULL COMMENT "第22集播放人数",
    `episode23_user_cnt` bitmap NULL COMMENT "第23集播放人数",
    `episode24_user_cnt` bitmap NULL COMMENT "第24集播放人数",
    `episode25_user_cnt` bitmap NULL COMMENT "第25集播放人数",
    `episode26_user_cnt` bitmap NULL COMMENT "第26集播放人数",
    `episode27_user_cnt` bitmap NULL COMMENT "第27集播放人数",
    `episode28_user_cnt` bitmap NULL COMMENT "第28集播放人数",
    `episode29_user_cnt` bitmap NULL COMMENT "第29集播放人数",
    `episode30_user_cnt` bitmap NULL COMMENT "第30集播放人数",
    `episode31_user_cnt` bitmap NULL COMMENT "第31集播放人数",
    `episode32_user_cnt` bitmap NULL COMMENT "第32集播放人数",
    `episode33_user_cnt` bitmap NULL COMMENT "第33集播放人数",
    `episode34_user_cnt` bitmap NULL COMMENT "第34集播放人数",
    `episode35_user_cnt` bitmap NULL COMMENT "第35集播放人数",
    `episode36_user_cnt` bitmap NULL COMMENT "第36集播放人数",
    `episode37_user_cnt` bitmap NULL COMMENT "第37集播放人数",
    `episode38_user_cnt` bitmap NULL COMMENT "第38集播放人数",
    `episode39_user_cnt` bitmap NULL COMMENT "第39集播放人数",
    `episode40_user_cnt` bitmap NULL COMMENT "第40集播放人数",
    `episode41_user_cnt` bitmap NULL COMMENT "第41集播放人数",
    `episode42_user_cnt` bitmap NULL COMMENT "第42集播放人数",
    `episode43_user_cnt` bitmap NULL COMMENT "第43集播放人数",
    `episode44_user_cnt` bitmap NULL COMMENT "第44集播放人数",
    `episode45_user_cnt` bitmap NULL COMMENT "第45集播放人数",
    `episode46_user_cnt` bitmap NULL COMMENT "第46集播放人数",
    `episode47_user_cnt` bitmap NULL COMMENT "第47集播放人数",
    `episode48_user_cnt` bitmap NULL COMMENT "第48集播放人数",
    `episode49_user_cnt` bitmap NULL COMMENT "第49集播放人数",
    `episode50_user_cnt` bitmap NULL COMMENT "第50集播放人数",
    `episode51_user_cnt` bitmap NULL COMMENT "第51集播放人数",
    `episode52_user_cnt` bitmap NULL COMMENT "第52集播放人数",
    `episode53_user_cnt` bitmap NULL COMMENT "第53集播放人数",
    `episode54_user_cnt` bitmap NULL COMMENT "第54集播放人数",
    `episode55_user_cnt` bitmap NULL COMMENT "第55集播放人数",
    `episode56_user_cnt` bitmap NULL COMMENT "第56集播放人数",
    `episode57_user_cnt` bitmap NULL COMMENT "第57集播放人数",
    `episode58_user_cnt` bitmap NULL COMMENT "第58集播放人数",
    `episode59_user_cnt` bitmap NULL COMMENT "第59集播放人数",
    `episode60_user_cnt` bitmap NULL COMMENT "第60集播放人数",
    `episode61_user_cnt` bitmap NULL COMMENT "第61集播放人数",
    `episode62_user_cnt` bitmap NULL COMMENT "第62集播放人数",
    `episode63_user_cnt` bitmap NULL COMMENT "第63集播放人数",
    `episode64_user_cnt` bitmap NULL COMMENT "第64集播放人数",
    `episode65_user_cnt` bitmap NULL COMMENT "第65集播放人数",
    `episode66_user_cnt` bitmap NULL COMMENT "第66集播放人数",
    `episode67_user_cnt` bitmap NULL COMMENT "第67集播放人数",
    `episode68_user_cnt` bitmap NULL COMMENT "第68集播放人数",
    `episode69_user_cnt` bitmap NULL COMMENT "第69集播放人数",
    `episode70_user_cnt` bitmap NULL COMMENT "第70集播放人数",
    `episode71_user_cnt` bitmap NULL COMMENT "第71集播放人数",
    `episode72_user_cnt` bitmap NULL COMMENT "第72集播放人数",
    `episode73_user_cnt` bitmap NULL COMMENT "第73集播放人数",
    `episode74_user_cnt` bitmap NULL COMMENT "第74集播放人数",
    `episode75_user_cnt` bitmap NULL COMMENT "第75集播放人数",
    `episode76_user_cnt` bitmap NULL COMMENT "第76集播放人数",
    `episode77_user_cnt` bitmap NULL COMMENT "第77集播放人数",
    `episode78_user_cnt` bitmap NULL COMMENT "第78集播放人数",
    `episode79_user_cnt` bitmap NULL COMMENT "第79集播放人数",
    `episode80_user_cnt` bitmap NULL COMMENT "第80集播放人数",
    `episode81_user_cnt` bitmap NULL COMMENT "第81集播放人数",
    `episode82_user_cnt` bitmap NULL COMMENT "第82集播放人数",
    `episode83_user_cnt` bitmap NULL COMMENT "第83集播放人数",
    `episode84_user_cnt` bitmap NULL COMMENT "第84集播放人数",
    `episode85_user_cnt` bitmap NULL COMMENT "第85集播放人数",
    `episode86_user_cnt` bitmap NULL COMMENT "第86集播放人数",
    `episode87_user_cnt` bitmap NULL COMMENT "第87集播放人数",
    `episode88_user_cnt` bitmap NULL COMMENT "第88集播放人数",
    `episode89_user_cnt` bitmap NULL COMMENT "第89集播放人数",
    `episode90_user_cnt` bitmap NULL COMMENT "第90集播放人数",
    `episode91_user_cnt` bitmap NULL COMMENT "第91集播放人数",
    `episode92_user_cnt` bitmap NULL COMMENT "第92集播放人数",
    `episode93_user_cnt` bitmap NULL COMMENT "第93集播放人数",
    `episode94_user_cnt` bitmap NULL COMMENT "第94集播放人数",
    `episode95_user_cnt` bitmap NULL COMMENT "第95集播放人数",
    `episode96_user_cnt` bitmap NULL COMMENT "第96集播放人数",
    `episode97_user_cnt` bitmap NULL COMMENT "第97集播放人数",
    `episode98_user_cnt` bitmap NULL COMMENT "第98集播放人数",
    `episode99_user_cnt` bitmap NULL COMMENT "第99集播放人数",
    `episode100_user_cnt` bitmap NULL COMMENT "第100集播放人数",
    `episode101_user_cnt` bitmap NULL COMMENT "第101集播放人数",
    `episode102_user_cnt` bitmap NULL COMMENT "第102集播放人数",
    `episode103_user_cnt` bitmap NULL COMMENT "第103集播放人数",
    `episode104_user_cnt` bitmap NULL COMMENT "第104集播放人数",
    `episode105_user_cnt` bitmap NULL COMMENT "第105集播放人数",
    `episode106_user_cnt` bitmap NULL COMMENT "第106集播放人数",
    `episode107_user_cnt` bitmap NULL COMMENT "第107集播放人数",
    `episode108_user_cnt` bitmap NULL COMMENT "第108集播放人数",
    `episode109_user_cnt` bitmap NULL COMMENT "第109集播放人数",
    `episode110_user_cnt` bitmap NULL COMMENT "第110集播放人数",
    `episode111_user_cnt` bitmap NULL COMMENT "第111集播放人数",
    `episode112_user_cnt` bitmap NULL COMMENT "第112集播放人数",
    `episode113_user_cnt` bitmap NULL COMMENT "第113集播放人数",
    `episode114_user_cnt` bitmap NULL COMMENT "第114集播放人数",
    `episode115_user_cnt` bitmap NULL COMMENT "第115集播放人数",
    `episode116_user_cnt` bitmap NULL COMMENT "第116集播放人数",
    `episode117_user_cnt` bitmap NULL COMMENT "第117集播放人数",
    `episode118_user_cnt` bitmap NULL COMMENT "第118集播放人数",
    `episode119_user_cnt` bitmap NULL COMMENT "第119集播放人数",
    `episode120_user_cnt` bitmap NULL COMMENT "第120集播放人数",
    `episode121_user_cnt` bitmap NULL COMMENT "第121集播放人数",
    `episode122_user_cnt` bitmap NULL COMMENT "第122集播放人数",
    `episode123_user_cnt` bitmap NULL COMMENT "第123集播放人数",
    `episode124_user_cnt` bitmap NULL COMMENT "第124集播放人数",
    `episode125_user_cnt` bitmap NULL COMMENT "第125集播放人数",
    `episode126_user_cnt` bitmap NULL COMMENT "第126集播放人数",
    `episode127_user_cnt` bitmap NULL COMMENT "第127集播放人数",
    `episode128_user_cnt` bitmap NULL COMMENT "第128集播放人数",
    `episode129_user_cnt` bitmap NULL COMMENT "第129集播放人数",
    `episode130_user_cnt` bitmap NULL COMMENT "第130集播放人数",
    `episode131_user_cnt` bitmap NULL COMMENT "第131集播放人数",
    `episode132_user_cnt` bitmap NULL COMMENT "第132集播放人数",
    `episode133_user_cnt` bitmap NULL COMMENT "第133集播放人数",
    `episode134_user_cnt` bitmap NULL COMMENT "第134集播放人数",
    `episode135_user_cnt` bitmap NULL COMMENT "第135集播放人数"

) ENGINE=OLAP
PRIMARY KEY(`dt`, `short_play_id`)
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`, `short_play_id`) BUCKETS 1


*/


insert overwrite ads.ads_bi_short_play_content_td PARTITION(dt='${date_var}')

with short_play_info as (

    select
           '${date_var}' dt
            ,ifnull(t1.app_language,t2.app_language)  app_language
            ,COALESCE(t3.short_play_id,0)  short_play_id
            ,COALESCE(t1.short_play_code,t2.short_play_code,t3.short_play_code,0)  short_play_code
            ,t3.short_play_name
            ,t3.short_play_name_alias
            ,t3.short_play_type

            ,t3.language_name
            ,t3.total_episodes  total_episode
            ,t3.origin_release_time  release_time
            ,max(t2.cost_amt)  cost_amt
            ,max(t2.cost_net_amt)   cost_net_amt
            ,bitmap_union(if(t1.episode = 1   and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode1_user_cnt
            ,bitmap_union(if(t1.episode = 2   and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode2_user_cnt
            ,bitmap_union(if(t1.episode = 3   and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode3_user_cnt
            ,bitmap_union(if(t1.episode = 4   and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode4_user_cnt
            ,bitmap_union(if(t1.episode = 5   and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode5_user_cnt
            ,bitmap_union(if(t1.episode = 6   and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode6_user_cnt
            ,bitmap_union(if(t1.episode = 7   and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode7_user_cnt
            ,bitmap_union(if(t1.episode = 8   and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode8_user_cnt
            ,bitmap_union(if(t1.episode = 9   and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode9_user_cnt
            ,bitmap_union(if(t1.episode = 10  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode10_user_cnt
            ,bitmap_union(if(t1.episode = 11  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode11_user_cnt
            ,bitmap_union(if(t1.episode = 12  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode12_user_cnt
            ,bitmap_union(if(t1.episode = 13  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode13_user_cnt
            ,bitmap_union(if(t1.episode = 14  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode14_user_cnt
            ,bitmap_union(if(t1.episode = 15  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode15_user_cnt
            ,bitmap_union(if(t1.episode = 16  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode16_user_cnt
            ,bitmap_union(if(t1.episode = 17  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode17_user_cnt
            ,bitmap_union(if(t1.episode = 18  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode18_user_cnt
            ,bitmap_union(if(t1.episode = 19  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode19_user_cnt
            ,bitmap_union(if(t1.episode = 20  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode20_user_cnt
            ,bitmap_union(if(t1.episode = 21  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode21_user_cnt
            ,bitmap_union(if(t1.episode = 22  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode22_user_cnt
            ,bitmap_union(if(t1.episode = 23  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode23_user_cnt
            ,bitmap_union(if(t1.episode = 24  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode24_user_cnt
            ,bitmap_union(if(t1.episode = 25  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode25_user_cnt
            ,bitmap_union(if(t1.episode = 26  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode26_user_cnt
            ,bitmap_union(if(t1.episode = 27  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode27_user_cnt
            ,bitmap_union(if(t1.episode = 28  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode28_user_cnt
            ,bitmap_union(if(t1.episode = 29  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode29_user_cnt
            ,bitmap_union(if(t1.episode = 30  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode30_user_cnt
            ,bitmap_union(if(t1.episode = 31  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode31_user_cnt
            ,bitmap_union(if(t1.episode = 32  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode32_user_cnt
            ,bitmap_union(if(t1.episode = 33  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode33_user_cnt
            ,bitmap_union(if(t1.episode = 34  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode34_user_cnt
            ,bitmap_union(if(t1.episode = 35  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode35_user_cnt
            ,bitmap_union(if(t1.episode = 36  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode36_user_cnt
            ,bitmap_union(if(t1.episode = 37  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode37_user_cnt
            ,bitmap_union(if(t1.episode = 38  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode38_user_cnt
            ,bitmap_union(if(t1.episode = 39  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode39_user_cnt
            ,bitmap_union(if(t1.episode = 40  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode40_user_cnt
            ,bitmap_union(if(t1.episode = 41  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode41_user_cnt
            ,bitmap_union(if(t1.episode = 42  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode42_user_cnt
            ,bitmap_union(if(t1.episode = 43  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode43_user_cnt
            ,bitmap_union(if(t1.episode = 44  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode44_user_cnt
            ,bitmap_union(if(t1.episode = 45  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode45_user_cnt
            ,bitmap_union(if(t1.episode = 46  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode46_user_cnt
            ,bitmap_union(if(t1.episode = 47  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode47_user_cnt
            ,bitmap_union(if(t1.episode = 48  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode48_user_cnt
            ,bitmap_union(if(t1.episode = 49  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode49_user_cnt
            ,bitmap_union(if(t1.episode = 50  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode50_user_cnt
            ,bitmap_union(if(t1.episode = 51  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode51_user_cnt
            ,bitmap_union(if(t1.episode = 52  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode52_user_cnt
            ,bitmap_union(if(t1.episode = 53  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode53_user_cnt
            ,bitmap_union(if(t1.episode = 54  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode54_user_cnt
            ,bitmap_union(if(t1.episode = 55  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode55_user_cnt
            ,bitmap_union(if(t1.episode = 56  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode56_user_cnt
            ,bitmap_union(if(t1.episode = 57  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode57_user_cnt
            ,bitmap_union(if(t1.episode = 58  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode58_user_cnt
            ,bitmap_union(if(t1.episode = 59  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode59_user_cnt
            ,bitmap_union(if(t1.episode = 60  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode60_user_cnt
            ,bitmap_union(if(t1.episode = 61  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode61_user_cnt
            ,bitmap_union(if(t1.episode = 62  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode62_user_cnt
            ,bitmap_union(if(t1.episode = 63  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode63_user_cnt
            ,bitmap_union(if(t1.episode = 64  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode64_user_cnt
            ,bitmap_union(if(t1.episode = 65  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode65_user_cnt
            ,bitmap_union(if(t1.episode = 66  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode66_user_cnt
            ,bitmap_union(if(t1.episode = 67  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode67_user_cnt
            ,bitmap_union(if(t1.episode = 68  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode68_user_cnt
            ,bitmap_union(if(t1.episode = 69  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode69_user_cnt
            ,bitmap_union(if(t1.episode = 70  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode70_user_cnt
            ,bitmap_union(if(t1.episode = 71  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode71_user_cnt
            ,bitmap_union(if(t1.episode = 72  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode72_user_cnt
            ,bitmap_union(if(t1.episode = 73  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode73_user_cnt
            ,bitmap_union(if(t1.episode = 74  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode74_user_cnt
            ,bitmap_union(if(t1.episode = 75  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode75_user_cnt
            ,bitmap_union(if(t1.episode = 76  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode76_user_cnt
            ,bitmap_union(if(t1.episode = 77  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode77_user_cnt
            ,bitmap_union(if(t1.episode = 78  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode78_user_cnt
            ,bitmap_union(if(t1.episode = 79  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode79_user_cnt
            ,bitmap_union(if(t1.episode = 80  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode80_user_cnt
            ,bitmap_union(if(t1.episode = 81  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode81_user_cnt
            ,bitmap_union(if(t1.episode = 82  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode82_user_cnt
            ,bitmap_union(if(t1.episode = 83  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode83_user_cnt
            ,bitmap_union(if(t1.episode = 84  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode84_user_cnt
            ,bitmap_union(if(t1.episode = 85  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode85_user_cnt
            ,bitmap_union(if(t1.episode = 86  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode86_user_cnt
            ,bitmap_union(if(t1.episode = 87  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode87_user_cnt
            ,bitmap_union(if(t1.episode = 88  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode88_user_cnt
            ,bitmap_union(if(t1.episode = 89  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode89_user_cnt
            ,bitmap_union(if(t1.episode = 90  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode90_user_cnt
            ,bitmap_union(if(t1.episode = 91  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode91_user_cnt
            ,bitmap_union(if(t1.episode = 92  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode92_user_cnt
            ,bitmap_union(if(t1.episode = 93  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode93_user_cnt
            ,bitmap_union(if(t1.episode = 94  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode94_user_cnt
            ,bitmap_union(if(t1.episode = 95  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode95_user_cnt
            ,bitmap_union(if(t1.episode = 96  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode96_user_cnt
            ,bitmap_union(if(t1.episode = 97  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode97_user_cnt
            ,bitmap_union(if(t1.episode = 98  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode98_user_cnt
            ,bitmap_union(if(t1.episode = 99  and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode99_user_cnt
            ,bitmap_union(if(t1.episode = 100 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode100_user_cnt
            ,bitmap_union(if(t1.episode = 101 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode101_user_cnt
            ,bitmap_union(if(t1.episode = 102 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode102_user_cnt
            ,bitmap_union(if(t1.episode = 103 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode103_user_cnt
            ,bitmap_union(if(t1.episode = 104 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode104_user_cnt
            ,bitmap_union(if(t1.episode = 105 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode105_user_cnt
            ,bitmap_union(if(t1.episode = 106 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode106_user_cnt
            ,bitmap_union(if(t1.episode = 107 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode107_user_cnt
            ,bitmap_union(if(t1.episode = 108 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode108_user_cnt
            ,bitmap_union(if(t1.episode = 109 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode109_user_cnt
            ,bitmap_union(if(t1.episode = 110 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode110_user_cnt
            ,bitmap_union(if(t1.episode = 111 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode111_user_cnt
            ,bitmap_union(if(t1.episode = 112 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode112_user_cnt
            ,bitmap_union(if(t1.episode = 113 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode113_user_cnt
            ,bitmap_union(if(t1.episode = 114 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode114_user_cnt
            ,bitmap_union(if(t1.episode = 115 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode115_user_cnt
            ,bitmap_union(if(t1.episode = 116 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode116_user_cnt
            ,bitmap_union(if(t1.episode = 117 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode117_user_cnt
            ,bitmap_union(if(t1.episode = 118 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode118_user_cnt
            ,bitmap_union(if(t1.episode = 119 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode119_user_cnt
            ,bitmap_union(if(t1.episode = 120 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode120_user_cnt
            ,bitmap_union(if(t1.episode = 121 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode121_user_cnt
            ,bitmap_union(if(t1.episode = 122 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode122_user_cnt
            ,bitmap_union(if(t1.episode = 123 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode123_user_cnt
            ,bitmap_union(if(t1.episode = 124 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode124_user_cnt
            ,bitmap_union(if(t1.episode = 125 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode125_user_cnt
            ,bitmap_union(if(t1.episode = 126 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode126_user_cnt
            ,bitmap_union(if(t1.episode = 127 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode127_user_cnt
            ,bitmap_union(if(t1.episode = 128 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode128_user_cnt
            ,bitmap_union(if(t1.episode = 129 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode129_user_cnt
            ,bitmap_union(if(t1.episode = 130 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode130_user_cnt
            ,bitmap_union(if(t1.episode = 131 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode131_user_cnt
            ,bitmap_union(if(t1.episode = 132 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode132_user_cnt
            ,bitmap_union(if(t1.episode = 133 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode133_user_cnt
            ,bitmap_union(if(t1.episode = 134 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode134_user_cnt
            ,bitmap_union(if(t1.episode = 135 and  t1.episode <= t3.total_episodes,t1.user_cnt,null)) episode135_user_cnt
        from (
            select
                app_language,
                short_play_code,
                episode,
                bitmap_agg(user_id) user_cnt
            from dwm.dwm_watch_user_reel_play_1d
            where dt = '${date_var}'
            group by 1,2,3
        )  t1
        full join (
            select
                app_language,
                short_play_code,
                sum(cost_amt) cost_amt ,
                sum(cost_net_amt)  cost_net_amt
            from dwm.dwm_ad_advert_place_cost_1d
            where dt = '${date_var}'
            group by 1,2
        )  t2 on  t1.app_language = t2.app_language and  t1.short_play_code = t2.short_play_code
        left join  (
                select
                    short_play_id,
                    short_play_code,
                    short_play_name,
                    short_play_name_alias,
                    origin_release_time,
                    case short_play_type when 1 then '自制剧'
                                        when 2 then '解说剧'
                                        when 3 then '翻译剧'
                                        when 4 then '字幕剧'
                                        when 5 then '版权剧'
                                        when 6 then '测试剧'
                                        when 7 then 'AI翻译剧'
                                        when 8 then '自制字幕翻译剧'
                                        when 9 then '自制配音翻译剧'
                                        when 11 then 'AI-配音漫'
                                        when 12 then 'AI-字幕漫'
                                        else '' end short_play_type,
                    array_join(language_name,',')  language_name,
                    total_episodes
                from  dim.dim_short_play_id_info
        ) t3 on t1.short_play_code = t3.short_play_code
             or t2.short_play_code = t3.short_play_code


        group by 1,2,3,4,5,6,7,8,9,10


)


select
'${date_var}' dt
,ifnull(app_language,'') app_language
 ,short_play_id
 ,short_play_code
 ,short_play_name
 ,short_play_name_alias
 ,short_play_type

 ,language_name
 ,max(total_episode) total_episode
 ,min(release_time)  release_time
 ,sum(cost_amt)      cost_amt
 ,sum(cost_net_amt)  cost_net_amt
 ,bitmap_union(episode1_user_cnt)    episode1_user_cnt
 ,bitmap_union(episode2_user_cnt)    episode2_user_cnt
 ,bitmap_union(episode3_user_cnt)    episode3_user_cnt
 ,bitmap_union(episode4_user_cnt)    episode4_user_cnt
 ,bitmap_union(episode5_user_cnt)    episode5_user_cnt
 ,bitmap_union(episode6_user_cnt)    episode6_user_cnt
 ,bitmap_union(episode7_user_cnt)    episode7_user_cnt
 ,bitmap_union(episode8_user_cnt)    episode8_user_cnt
 ,bitmap_union(episode9_user_cnt)    episode9_user_cnt
 ,bitmap_union(episode10_user_cnt)    episode10_user_cnt
 ,bitmap_union(episode11_user_cnt)    episode11_user_cnt
 ,bitmap_union(episode12_user_cnt)    episode12_user_cnt
 ,bitmap_union(episode13_user_cnt)    episode13_user_cnt
 ,bitmap_union(episode14_user_cnt)    episode14_user_cnt
 ,bitmap_union(episode15_user_cnt)    episode15_user_cnt
 ,bitmap_union(episode16_user_cnt)    episode16_user_cnt
 ,bitmap_union(episode17_user_cnt)    episode17_user_cnt
 ,bitmap_union(episode18_user_cnt)    episode18_user_cnt
 ,bitmap_union(episode19_user_cnt)    episode19_user_cnt
 ,bitmap_union(episode20_user_cnt)    episode20_user_cnt
 ,bitmap_union(episode21_user_cnt)    episode21_user_cnt
 ,bitmap_union(episode22_user_cnt)    episode22_user_cnt
 ,bitmap_union(episode23_user_cnt)    episode23_user_cnt
 ,bitmap_union(episode24_user_cnt)    episode24_user_cnt
 ,bitmap_union(episode25_user_cnt)    episode25_user_cnt
 ,bitmap_union(episode26_user_cnt)    episode26_user_cnt
 ,bitmap_union(episode27_user_cnt)    episode27_user_cnt
 ,bitmap_union(episode28_user_cnt)    episode28_user_cnt
 ,bitmap_union(episode29_user_cnt)    episode29_user_cnt
 ,bitmap_union(episode30_user_cnt)    episode30_user_cnt
 ,bitmap_union(episode31_user_cnt)    episode31_user_cnt
 ,bitmap_union(episode32_user_cnt)    episode32_user_cnt
 ,bitmap_union(episode33_user_cnt)    episode33_user_cnt
 ,bitmap_union(episode34_user_cnt)    episode34_user_cnt
 ,bitmap_union(episode35_user_cnt)    episode35_user_cnt
 ,bitmap_union(episode36_user_cnt)    episode36_user_cnt
 ,bitmap_union(episode37_user_cnt)    episode37_user_cnt
 ,bitmap_union(episode38_user_cnt)    episode38_user_cnt
 ,bitmap_union(episode39_user_cnt)    episode39_user_cnt
 ,bitmap_union(episode40_user_cnt)    episode40_user_cnt
 ,bitmap_union(episode41_user_cnt)    episode41_user_cnt
 ,bitmap_union(episode42_user_cnt)    episode42_user_cnt
 ,bitmap_union(episode43_user_cnt)    episode43_user_cnt
 ,bitmap_union(episode44_user_cnt)    episode44_user_cnt
 ,bitmap_union(episode45_user_cnt)    episode45_user_cnt
 ,bitmap_union(episode46_user_cnt)    episode46_user_cnt
 ,bitmap_union(episode47_user_cnt)    episode47_user_cnt
 ,bitmap_union(episode48_user_cnt)    episode48_user_cnt
 ,bitmap_union(episode49_user_cnt)    episode49_user_cnt
 ,bitmap_union(episode50_user_cnt)    episode50_user_cnt
 ,bitmap_union(episode51_user_cnt)    episode51_user_cnt
 ,bitmap_union(episode52_user_cnt)    episode52_user_cnt
 ,bitmap_union(episode53_user_cnt)    episode53_user_cnt
 ,bitmap_union(episode54_user_cnt)    episode54_user_cnt
 ,bitmap_union(episode55_user_cnt)    episode55_user_cnt
 ,bitmap_union(episode56_user_cnt)    episode56_user_cnt
 ,bitmap_union(episode57_user_cnt)    episode57_user_cnt
 ,bitmap_union(episode58_user_cnt)    episode58_user_cnt
 ,bitmap_union(episode59_user_cnt)    episode59_user_cnt
 ,bitmap_union(episode60_user_cnt)    episode60_user_cnt
 ,bitmap_union(episode61_user_cnt)    episode61_user_cnt
 ,bitmap_union(episode62_user_cnt)    episode62_user_cnt
 ,bitmap_union(episode63_user_cnt)    episode63_user_cnt
 ,bitmap_union(episode64_user_cnt)    episode64_user_cnt
 ,bitmap_union(episode65_user_cnt)    episode65_user_cnt
 ,bitmap_union(episode66_user_cnt)    episode66_user_cnt
 ,bitmap_union(episode67_user_cnt)    episode67_user_cnt
 ,bitmap_union(episode68_user_cnt)    episode68_user_cnt
 ,bitmap_union(episode69_user_cnt)    episode69_user_cnt
 ,bitmap_union(episode70_user_cnt)    episode70_user_cnt
 ,bitmap_union(episode71_user_cnt)    episode71_user_cnt
 ,bitmap_union(episode72_user_cnt)    episode72_user_cnt
 ,bitmap_union(episode73_user_cnt)    episode73_user_cnt
 ,bitmap_union(episode74_user_cnt)    episode74_user_cnt
 ,bitmap_union(episode75_user_cnt)    episode75_user_cnt
 ,bitmap_union(episode76_user_cnt)    episode76_user_cnt
 ,bitmap_union(episode77_user_cnt)    episode77_user_cnt
 ,bitmap_union(episode78_user_cnt)    episode78_user_cnt
 ,bitmap_union(episode79_user_cnt)    episode79_user_cnt
 ,bitmap_union(episode80_user_cnt)    episode80_user_cnt
 ,bitmap_union(episode81_user_cnt)    episode81_user_cnt
 ,bitmap_union(episode82_user_cnt)    episode82_user_cnt
 ,bitmap_union(episode83_user_cnt)    episode83_user_cnt
 ,bitmap_union(episode84_user_cnt)    episode84_user_cnt
 ,bitmap_union(episode85_user_cnt)    episode85_user_cnt
 ,bitmap_union(episode86_user_cnt)    episode86_user_cnt
 ,bitmap_union(episode87_user_cnt)    episode87_user_cnt
 ,bitmap_union(episode88_user_cnt)    episode88_user_cnt
 ,bitmap_union(episode89_user_cnt)    episode89_user_cnt
 ,bitmap_union(episode90_user_cnt)    episode90_user_cnt
 ,bitmap_union(episode91_user_cnt)    episode91_user_cnt
 ,bitmap_union(episode92_user_cnt)    episode92_user_cnt
 ,bitmap_union(episode93_user_cnt)    episode93_user_cnt
 ,bitmap_union(episode94_user_cnt)    episode94_user_cnt
 ,bitmap_union(episode95_user_cnt)    episode95_user_cnt
 ,bitmap_union(episode96_user_cnt)    episode96_user_cnt
 ,bitmap_union(episode97_user_cnt)    episode97_user_cnt
 ,bitmap_union(episode98_user_cnt)    episode98_user_cnt
 ,bitmap_union(episode99_user_cnt)    episode99_user_cnt
 ,bitmap_union(episode100_user_cnt)    episode100_user_cnt
 ,bitmap_union(episode101_user_cnt)    episode101_user_cnt
 ,bitmap_union(episode102_user_cnt)    episode102_user_cnt
 ,bitmap_union(episode103_user_cnt)    episode103_user_cnt
 ,bitmap_union(episode104_user_cnt)    episode104_user_cnt
 ,bitmap_union(episode105_user_cnt)    episode105_user_cnt
 ,bitmap_union(episode106_user_cnt)    episode106_user_cnt
 ,bitmap_union(episode107_user_cnt)    episode107_user_cnt
 ,bitmap_union(episode108_user_cnt)    episode108_user_cnt
 ,bitmap_union(episode109_user_cnt)    episode109_user_cnt
 ,bitmap_union(episode110_user_cnt)    episode110_user_cnt
 ,bitmap_union(episode111_user_cnt)    episode111_user_cnt
 ,bitmap_union(episode112_user_cnt)    episode112_user_cnt
 ,bitmap_union(episode113_user_cnt)    episode113_user_cnt
 ,bitmap_union(episode114_user_cnt)    episode114_user_cnt
 ,bitmap_union(episode115_user_cnt)    episode115_user_cnt
 ,bitmap_union(episode116_user_cnt)    episode116_user_cnt
 ,bitmap_union(episode117_user_cnt)    episode117_user_cnt
 ,bitmap_union(episode118_user_cnt)    episode118_user_cnt
 ,bitmap_union(episode119_user_cnt)    episode119_user_cnt
 ,bitmap_union(episode120_user_cnt)    episode120_user_cnt
 ,bitmap_union(episode121_user_cnt)    episode121_user_cnt
 ,bitmap_union(episode122_user_cnt)    episode122_user_cnt
 ,bitmap_union(episode123_user_cnt)    episode123_user_cnt
 ,bitmap_union(episode124_user_cnt)    episode124_user_cnt
 ,bitmap_union(episode125_user_cnt)    episode125_user_cnt
 ,bitmap_union(episode126_user_cnt)    episode126_user_cnt
 ,bitmap_union(episode127_user_cnt)    episode127_user_cnt
 ,bitmap_union(episode128_user_cnt)    episode128_user_cnt
 ,bitmap_union(episode129_user_cnt)    episode129_user_cnt
 ,bitmap_union(episode130_user_cnt)    episode130_user_cnt
 ,bitmap_union(episode131_user_cnt)    episode131_user_cnt
 ,bitmap_union(episode132_user_cnt)    episode132_user_cnt
 ,bitmap_union(episode133_user_cnt)    episode133_user_cnt
 ,bitmap_union(episode134_user_cnt)    episode134_user_cnt
 ,bitmap_union(episode135_user_cnt)    episode135_user_cnt
from (
    select * from short_play_info
    union all
    select * from ads.ads_bi_short_play_content_td where dt = date(date_sub('${date_var}',1))
) t
group by 1,2,3,4,5,6,7,8
