

insert overwrite  ads.ads_bi_short_play_content_1d partition(dt='${date_var}')

select
'${date_var}' dt
,md5(concat_ws('-'
    ,short_play_code
    ,short_play_type
    ,short_play_name
    ,short_play_name_alias
    ,app_language
    ,language_name
    ,short_play_business
    ,short_play_screenwriter
    ,short_play_chief_editor_of
    ,short_play_chief_editor_of_z
    ,short_play_content_team
    ,total_episodes
    ,origin_release_time
))
,short_play_code
,short_play_type
,short_play_name
,short_play_name_alias
,app_language
,language_name
,short_play_business
,short_play_screenwriter
,short_play_chief_editor_of
,short_play_chief_editor_of_z
,short_play_content_team
,total_episodes
,origin_release_time
,max(cost_amt)   cost_amt
,bitmap_union(if(episode = 1,watch_unt,null))        episode1
,bitmap_union(if(episode = 2,watch_unt,null))        episode2
,bitmap_union(if(episode = 3,watch_unt,null))        episode3
,bitmap_union(if(episode = 4,watch_unt,null))        episode4
,bitmap_union(if(episode = 5,watch_unt,null))        episode5

,bitmap_union(if(episode = 6,watch_unt,null))        episode6
,bitmap_union(if(episode = 7,watch_unt,null))        episode7
,bitmap_union(if(episode = 8,watch_unt,null))        episode8
,bitmap_union(if(episode = 9,watch_unt,null))        episode9
,bitmap_union(if(episode = 10,watch_unt,null))       episode10
,bitmap_union(if(episode = 11,watch_unt,null))       episode11
,bitmap_union(if(episode = 12,watch_unt,null))       episode12
,bitmap_union(if(episode = 13,watch_unt,null))       episode13
,bitmap_union(if(episode = 14,watch_unt,null))       episode14
,bitmap_union(if(episode = 15,watch_unt,null))       episode15
,bitmap_union(if(episode = 16,watch_unt,null))       episode16
,bitmap_union(if(episode = 17,watch_unt,null))       episode17
,bitmap_union(if(episode = 18,watch_unt,null))       episode18
,bitmap_union(if(episode = 19,watch_unt,null))       episode19
,bitmap_union(if(episode = 20,watch_unt,null))       episode20
,bitmap_union(if(episode = 21,watch_unt,null))       episode21
,bitmap_union(if(episode = 22,watch_unt,null))       episode22
,bitmap_union(if(episode = 23,watch_unt,null))       episode23
,bitmap_union(if(episode = 24,watch_unt,null))       episode24
,bitmap_union(if(episode = 25,watch_unt,null))       episode25
,bitmap_union(if(episode = 26,watch_unt,null))       episode26
,bitmap_union(if(episode = 27,watch_unt,null))       episode27
,bitmap_union(if(episode = 28,watch_unt,null))       episode28
,bitmap_union(if(episode = 29,watch_unt,null))       episode29
,bitmap_union(if(episode = 30,watch_unt,null))       episode30
,bitmap_union(if(episode = 31,watch_unt,null))       episode31
,bitmap_union(if(episode = 32,watch_unt,null))       episode32
,bitmap_union(if(episode = 33,watch_unt,null))       episode33
,bitmap_union(if(episode = 34,watch_unt,null))       episode34
,bitmap_union(if(episode = 35,watch_unt,null))       episode35
,bitmap_union(if(episode = 36,watch_unt,null))       episode36
,bitmap_union(if(episode = 37,watch_unt,null))       episode37
,bitmap_union(if(episode = 38,watch_unt,null))       episode38
,bitmap_union(if(episode = 39,watch_unt,null))       episode39
,bitmap_union(if(episode = 40,watch_unt,null))       episode40
,bitmap_union(if(episode = 41,watch_unt,null))       episode41
,bitmap_union(if(episode = 42,watch_unt,null))       episode42
,bitmap_union(if(episode = 43,watch_unt,null))       episode43
,bitmap_union(if(episode = 44,watch_unt,null))       episode44
,bitmap_union(if(episode = 45,watch_unt,null))       episode45
,bitmap_union(if(episode = 46,watch_unt,null))       episode46
,bitmap_union(if(episode = 47,watch_unt,null))       episode47
,bitmap_union(if(episode = 48,watch_unt,null))       episode48
,bitmap_union(if(episode = 49,watch_unt,null))       episode49
,bitmap_union(if(episode = 50,watch_unt,null))       episode50
,bitmap_union(if(episode = 51,watch_unt,null))       episode51
,bitmap_union(if(episode = 52,watch_unt,null))       episode52
,bitmap_union(if(episode = 53,watch_unt,null))       episode53
,bitmap_union(if(episode = 54,watch_unt,null))       episode54
,bitmap_union(if(episode = 55,watch_unt,null))       episode55
,bitmap_union(if(episode = 56,watch_unt,null))       episode56
,bitmap_union(if(episode = 57,watch_unt,null))       episode57
,bitmap_union(if(episode = 58,watch_unt,null))       episode58
,bitmap_union(if(episode = 59,watch_unt,null))       episode59
,bitmap_union(if(episode = 60,watch_unt,null))       episode60
,bitmap_union(if(episode = 61,watch_unt,null))       episode61
,bitmap_union(if(episode = 62,watch_unt,null))       episode62
,bitmap_union(if(episode = 63,watch_unt,null))       episode63
,bitmap_union(if(episode = 64,watch_unt,null))       episode64
,bitmap_union(if(episode = 65,watch_unt,null))       episode65
,bitmap_union(if(episode = 66,watch_unt,null))       episode66
,bitmap_union(if(episode = 67,watch_unt,null))       episode67
,bitmap_union(if(episode = 68,watch_unt,null))       episode68
,bitmap_union(if(episode = 69,watch_unt,null))       episode69
,bitmap_union(if(episode = 70,watch_unt,null))       episode70
,bitmap_union(if(episode = 71,watch_unt,null))       episode71
,bitmap_union(if(episode = 72,watch_unt,null))       episode72
,bitmap_union(if(episode = 73,watch_unt,null))       episode73
,bitmap_union(if(episode = 74,watch_unt,null))       episode74
,bitmap_union(if(episode = 75,watch_unt,null))       episode75
,bitmap_union(if(episode = 76,watch_unt,null))       episode76
,bitmap_union(if(episode = 77,watch_unt,null))       episode77
,bitmap_union(if(episode = 78,watch_unt,null))       episode78
,bitmap_union(if(episode = 79,watch_unt,null))       episode79
,bitmap_union(if(episode = 80,watch_unt,null))       episode80
,bitmap_union(if(episode = 81,watch_unt,null))       episode81
,bitmap_union(if(episode = 82,watch_unt,null))       episode82
,bitmap_union(if(episode = 83,watch_unt,null))       episode83
,bitmap_union(if(episode = 84,watch_unt,null))       episode84
,bitmap_union(if(episode = 85,watch_unt,null))       episode85
,bitmap_union(if(episode = 86,watch_unt,null))       episode86
,bitmap_union(if(episode = 87,watch_unt,null))       episode87
,bitmap_union(if(episode = 88,watch_unt,null))       episode88
,bitmap_union(if(episode = 89,watch_unt,null))       episode89
,bitmap_union(if(episode = 90,watch_unt,null))       episode90
,bitmap_union(if(episode = 91,watch_unt,null))       episode91
,bitmap_union(if(episode = 92,watch_unt,null))       episode92
,bitmap_union(if(episode = 93,watch_unt,null))       episode93
,bitmap_union(if(episode = 94,watch_unt,null))       episode94
,bitmap_union(if(episode = 95,watch_unt,null))       episode95
,bitmap_union(if(episode = 96,watch_unt,null))       episode96
,bitmap_union(if(episode = 97,watch_unt,null))       episode97
,bitmap_union(if(episode = 98,watch_unt,null))       episode98
,bitmap_union(if(episode = 99,watch_unt,null))       episode99
,bitmap_union(if(episode = 100,watch_unt,null))      episode100
,bitmap_union(if(episode = 101,watch_unt,null))      episode101
,bitmap_union(if(episode = 102,watch_unt,null))      episode102
,bitmap_union(if(episode = 103,watch_unt,null))      episode103
,bitmap_union(if(episode = 104,watch_unt,null))      episode104
,bitmap_union(if(episode = 105,watch_unt,null))      episode105
,bitmap_union(if(episode = 106,watch_unt,null))      episode106
,bitmap_union(if(episode = 107,watch_unt,null))      episode107
,bitmap_union(if(episode = 108,watch_unt,null))      episode108
,bitmap_union(if(episode = 109,watch_unt,null))      episode109
,bitmap_union(if(episode = 110,watch_unt,null))      episode110
,bitmap_union(if(episode = 111,watch_unt,null))      episode111
,bitmap_union(if(episode = 112,watch_unt,null))      episode112
,bitmap_union(if(episode = 113,watch_unt,null))      episode113
,bitmap_union(if(episode = 114,watch_unt,null))      episode114
,bitmap_union(if(episode = 115,watch_unt,null))      episode115
,bitmap_union(if(episode = 116,watch_unt,null))      episode116
,bitmap_union(if(episode = 117,watch_unt,null))      episode117
,bitmap_union(if(episode = 118,watch_unt,null))      episode118
,bitmap_union(if(episode = 119,watch_unt,null))      episode119
,bitmap_union(if(episode = 120,watch_unt,null))      episode120
,bitmap_union(if(episode = 121,watch_unt,null))      episode121
,bitmap_union(if(episode = 122,watch_unt,null))      episode122
,bitmap_union(if(episode = 123,watch_unt,null))      episode123
,bitmap_union(if(episode = 124,watch_unt,null))      episode124
,bitmap_union(if(episode = 125,watch_unt,null))      episode125
,bitmap_union(if(episode = 126,watch_unt,null))      episode126
,bitmap_union(if(episode = 127,watch_unt,null))      episode127
,bitmap_union(if(episode = 128,watch_unt,null))      episode128
,bitmap_union(if(episode = 129,watch_unt,null))      episode129
,bitmap_union(if(episode = 130,watch_unt,null))      episode130
,bitmap_union(if(episode = 131,watch_unt,null))      episode131
,bitmap_union(if(episode = 132,watch_unt,null))      episode132
,bitmap_union(if(episode = 133,watch_unt,null))      episode133
,bitmap_union(if(episode = 134,watch_unt,null))      episode134
,bitmap_union(if(episode = 135,watch_unt,null))      episode135
,bitmap_union(if(episode = 136,watch_unt,null))      episode136
,bitmap_union(if(episode = 137,watch_unt,null))      episode137
,bitmap_union(if(episode = 138,watch_unt,null))      episode138
,bitmap_union(if(episode = 139,watch_unt,null))      episode139
,bitmap_union(if(episode = 140,watch_unt,null))      episode140
,bitmap_union(if(episode = 141,watch_unt,null))      episode141
,bitmap_union(if(episode = 142,watch_unt,null))      episode142
,bitmap_union(if(episode = 143,watch_unt,null))      episode143
,bitmap_union(if(episode = 144,watch_unt,null))      episode144
,bitmap_union(if(episode = 145,watch_unt,null))      episode145
,bitmap_union(if(episode = 146,watch_unt,null))      episode146
,bitmap_union(if(episode = 147,watch_unt,null))      episode147
,bitmap_union(if(episode = 148,watch_unt,null))      episode148
,bitmap_union(if(episode = 149,watch_unt,null))      episode149
,bitmap_union(if(episode = 150,watch_unt,null))      episode150
,bitmap_union(if(episode > 150,watch_unt,null))      gt150

,now() etl_time

from (
                select
                    t1.short_play_code
                    ,case short_play_type when 1 then '自制剧'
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
                        else '' end short_play_type                      --短剧类型
                    ,t1.short_play_name                                  --短剧名称
                    ,t1.short_play_name_alias                            --短剧别名
                    ,t1.origin_release_time                              --初始上架时间
                    ,t1.short_play_business                              --商务
                    ,t1.short_play_screenwriter                          --编剧
                    ,t1.short_play_chief_editor_of                       --主编
                    ,t1.short_play_chief_editor_of_z                     --总编
                    ,t1.short_play_content_team                          --内容团队
                    ,t1.total_episodes                                   --总集数
                    ,t2.app_language                                     --App语言
                    ,t2.episode                                          --剧集
                    ,array_join(language_name,',')      language_name    --语言
                    ,max(t2.cost_amt)                   cost_amt         --消耗
                    ,bitmap_union(watch_unt)            watch_unt         --播放用户数
                from  dim.dim_short_play_id_info                t1
                left join  (
                        select
                            ifnull(a.app_language,b.app_language) app_language
                            ,ifnull(a.short_play_code,b.short_play_code) short_play_code
                            ,a.episode
                            ,bitmap_union(watch_unt)  watch_unt
                            ,max(cost_amt)           cost_amt
                        from  (
                                select
                                    w1.app_language,
                                    w1.short_play_code,
                                    w1.episode,
                                    bitmap_agg(w1.user_id) watch_unt
                                from dwm.dwm_watch_user_reel_play_1d   w1
                                left join dim.dim_short_play_id_info   w2 on w1.short_play_code = w2.short_play_code
                                where dt = '${date_var}' and (version_compare(app_version,'1.2.5') >= 0 or version_compare(app_version,'1.2.5') < 0  and w2.total_episodes >= w1.episode )
                                group by 1,2,3
                            ) a
                            full join
                            (
                                select
                                    app_language
                                    ,short_play_code
                                    ,sum(cost_amt) cost_amt
                                from dwm.dwm_ad_advert_place_cost_1d
                                where dt = '${date_var}'
                                group by 1,2
                            ) b on a.app_language = b.app_language and a.short_play_code = b.short_play_code
                            group by 1,2,3
            ) t2 on t1.short_play_code = t2.short_play_code
                group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14
) ttt
group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
