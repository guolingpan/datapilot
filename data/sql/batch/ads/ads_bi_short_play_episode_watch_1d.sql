

insert overwrite table  ads.ads_bi_short_play_episode_watch_1d partition(dt='${date_var}')

select
 md5(concat_ws(a.app_language,a.user_type,a.short_play_code)) md5_key
,a.app_language
,a.user_type
,a.country_code
,cast(a.platform as bigint) platform
,a.short_play_code
,b.short_play_type
,b.short_play_name
,b.short_play_name_alias
, array_join(array_sort(b.language_name),',')  language_name 
,b.short_play_business
,b.short_play_screenwriter
,b.short_play_chief_editor_of
,b.short_play_chief_editor_of_z
,b.short_play_content_team
,b.total_episodes
,b.origin_release_time
,max(if(episode = 1,watch_unt,null))        episode1
,max(if(episode = 2,watch_unt,null))        episode2
,max(if(episode = 3,watch_unt,null))        episode3
,max(if(episode = 4,watch_unt,null))        episode4
,max(if(episode = 5,watch_unt,null))        episode5
,max(if(episode = 6,watch_unt,null))        episode6
,max(if(episode = 7,watch_unt,null))        episode7
,max(if(episode = 8,watch_unt,null))        episode8
,max(if(episode = 9,watch_unt,null))        episode9
,max(if(episode = 10,watch_unt,null))       episode10
,max(if(episode = 11,watch_unt,null))       episode11
,max(if(episode = 12,watch_unt,null))       episode12
,max(if(episode = 13,watch_unt,null))       episode13
,max(if(episode = 14,watch_unt,null))       episode14
,max(if(episode = 15,watch_unt,null))       episode15
,max(if(episode = 16,watch_unt,null))       episode16
,max(if(episode = 17,watch_unt,null))       episode17
,max(if(episode = 18,watch_unt,null))       episode18
,max(if(episode = 19,watch_unt,null))       episode19
,max(if(episode = 20,watch_unt,null))       episode20
,max(if(episode = 21,watch_unt,null))       episode21
,max(if(episode = 22,watch_unt,null))       episode22
,max(if(episode = 23,watch_unt,null))       episode23
,max(if(episode = 24,watch_unt,null))       episode24
,max(if(episode = 25,watch_unt,null))       episode25
,max(if(episode = 26,watch_unt,null))       episode26
,max(if(episode = 27,watch_unt,null))       episode27
,max(if(episode = 28,watch_unt,null))       episode28
,max(if(episode = 29,watch_unt,null))       episode29
,max(if(episode = 30,watch_unt,null))       episode30
,max(if(episode = 31,watch_unt,null))       episode31
,max(if(episode = 32,watch_unt,null))       episode32
,max(if(episode = 33,watch_unt,null))       episode33
,max(if(episode = 34,watch_unt,null))       episode34
,max(if(episode = 35,watch_unt,null))       episode35
,max(if(episode = 36,watch_unt,null))       episode36
,max(if(episode = 37,watch_unt,null))       episode37
,max(if(episode = 38,watch_unt,null))       episode38
,max(if(episode = 39,watch_unt,null))       episode39
,max(if(episode = 40,watch_unt,null))       episode40
,max(if(episode = 41,watch_unt,null))       episode41
,max(if(episode = 42,watch_unt,null))       episode42
,max(if(episode = 43,watch_unt,null))       episode43
,max(if(episode = 44,watch_unt,null))       episode44
,max(if(episode = 45,watch_unt,null))       episode45
,max(if(episode = 46,watch_unt,null))       episode46
,max(if(episode = 47,watch_unt,null))       episode47
,max(if(episode = 48,watch_unt,null))       episode48
,max(if(episode = 49,watch_unt,null))       episode49
,max(if(episode = 50,watch_unt,null))       episode50
,max(if(episode = 51,watch_unt,null))       episode51
,max(if(episode = 52,watch_unt,null))       episode52
,max(if(episode = 53,watch_unt,null))       episode53
,max(if(episode = 54,watch_unt,null))       episode54
,max(if(episode = 55,watch_unt,null))       episode55
,max(if(episode = 56,watch_unt,null))       episode56
,max(if(episode = 57,watch_unt,null))       episode57
,max(if(episode = 58,watch_unt,null))       episode58
,max(if(episode = 59,watch_unt,null))       episode59
,max(if(episode = 60,watch_unt,null))       episode60
,max(if(episode = 61,watch_unt,null))       episode61
,max(if(episode = 62,watch_unt,null))       episode62
,max(if(episode = 63,watch_unt,null))       episode63
,max(if(episode = 64,watch_unt,null))       episode64
,max(if(episode = 65,watch_unt,null))       episode65
,max(if(episode = 66,watch_unt,null))       episode66
,max(if(episode = 67,watch_unt,null))       episode67
,max(if(episode = 68,watch_unt,null))       episode68
,max(if(episode = 69,watch_unt,null))       episode69
,max(if(episode = 70,watch_unt,null))       episode70
,max(if(episode = 71,watch_unt,null))       episode71
,max(if(episode = 72,watch_unt,null))       episode72
,max(if(episode = 73,watch_unt,null))       episode73
,max(if(episode = 74,watch_unt,null))       episode74
,max(if(episode = 75,watch_unt,null))       episode75
,max(if(episode = 76,watch_unt,null))       episode76
,max(if(episode = 77,watch_unt,null))       episode77
,max(if(episode = 78,watch_unt,null))       episode78
,max(if(episode = 79,watch_unt,null))       episode79
,max(if(episode = 80,watch_unt,null))       episode80
,max(if(episode = 81,watch_unt,null))       episode81
,max(if(episode = 82,watch_unt,null))       episode82
,max(if(episode = 83,watch_unt,null))       episode83
,max(if(episode = 84,watch_unt,null))       episode84
,max(if(episode = 85,watch_unt,null))       episode85
,max(if(episode = 86,watch_unt,null))       episode86
,max(if(episode = 87,watch_unt,null))       episode87
,max(if(episode = 88,watch_unt,null))       episode88
,max(if(episode = 89,watch_unt,null))       episode89
,max(if(episode = 90,watch_unt,null))       episode90
,max(if(episode = 91,watch_unt,null))       episode91
,max(if(episode = 92,watch_unt,null))       episode92
,max(if(episode = 93,watch_unt,null))       episode93
,max(if(episode = 94,watch_unt,null))       episode94
,max(if(episode = 95,watch_unt,null))       episode95
,max(if(episode = 96,watch_unt,null))       episode96
,max(if(episode = 97,watch_unt,null))       episode97
,max(if(episode = 98,watch_unt,null))       episode98
,max(if(episode = 99,watch_unt,null))       episode99
,max(if(episode = 100,watch_unt,null))      episode100
,max(if(episode = 101,watch_unt,null))      episode101
,max(if(episode = 102,watch_unt,null))      episode102
,max(if(episode = 103,watch_unt,null))      episode103
,max(if(episode = 104,watch_unt,null))      episode104
,max(if(episode = 105,watch_unt,null))      episode105
,max(if(episode = 106,watch_unt,null))      episode106
,max(if(episode = 107,watch_unt,null))      episode107
,max(if(episode = 108,watch_unt,null))      episode108
,max(if(episode = 109,watch_unt,null))      episode109
,max(if(episode = 110,watch_unt,null))      episode110
,max(if(episode = 111,watch_unt,null))      episode111
,max(if(episode = 112,watch_unt,null))      episode112
,max(if(episode = 113,watch_unt,null))      episode113
,max(if(episode = 114,watch_unt,null))      episode114
,max(if(episode = 115,watch_unt,null))      episode115
,max(if(episode = 116,watch_unt,null))      episode116
,max(if(episode = 117,watch_unt,null))      episode117
,max(if(episode = 118,watch_unt,null))      episode118
,max(if(episode = 119,watch_unt,null))      episode119
,max(if(episode = 120,watch_unt,null))      episode120
,max(if(episode = 121,watch_unt,null))      episode121
,max(if(episode = 122,watch_unt,null))      episode122
,max(if(episode = 123,watch_unt,null))      episode123
,max(if(episode = 124,watch_unt,null))      episode124
,max(if(episode = 125,watch_unt,null))      episode125
,max(if(episode = 126,watch_unt,null))      episode126
,max(if(episode = 127,watch_unt,null))      episode127
,max(if(episode = 128,watch_unt,null))      episode128
,max(if(episode = 129,watch_unt,null))      episode129
,max(if(episode = 130,watch_unt,null))      episode130
,max(if(episode = 131,watch_unt,null))      episode131
,max(if(episode = 132,watch_unt,null))      episode132
,max(if(episode = 133,watch_unt,null))      episode133
,max(if(episode = 134,watch_unt,null))      episode134
,max(if(episode = 135,watch_unt,null))      episode135
,max(if(episode = 136,watch_unt,null))      episode136
,max(if(episode = 137,watch_unt,null))      episode137
,max(if(episode = 138,watch_unt,null))      episode138
,max(if(episode = 139,watch_unt,null))      episode139
,max(if(episode = 140,watch_unt,null))      episode140
,max(if(episode = 141,watch_unt,null))      episode141
,max(if(episode = 142,watch_unt,null))      episode142
,max(if(episode = 143,watch_unt,null))      episode143
,max(if(episode = 144,watch_unt,null))      episode144
,max(if(episode = 145,watch_unt,null))      episode145
,max(if(episode = 146,watch_unt,null))      episode146
,max(if(episode = 147,watch_unt,null))      episode147
,max(if(episode = 148,watch_unt,null))      episode148
,max(if(episode = 149,watch_unt,null))      episode149
,max(if(episode = 150,watch_unt,null))      episode150
,max(if(episode > 150,watch_unt,null))      gt150

from  (
    select
        w1.app_language
        ,if(w3.dt is null,'老','新') user_type
        ,w1.country_code
        ,w1.platform
        ,w1.short_play_code
        ,w1.episode
        ,count(distinct w1.user_id) watch_unt
    from dwm.dwm_watch_user_reel_play_1d   w1
    left join dim.dim_short_play_id_info   w2 on w1.short_play_code = w2.short_play_code
    left join ads.ads_wide_user_create_v3_1d   w3 on w1.user_id = coalesce(w3.user_id,w3.match_id) and w1.dt = w3.dt
    where w1.dt = '${date_var}' and (default.version_compare(w1.app_version,'1.2.5') >= 0 or default.version_compare(w1.app_version,'1.2.5') < 0  and w2.total_episodes >= w1.episode )
    group by 1,2,3,4,5,6
) a 
left join dim.dim_short_play_id_info b on a.short_play_code = b.short_play_code
group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17