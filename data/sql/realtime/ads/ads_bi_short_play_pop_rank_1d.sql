insert overwrite  ads.ads_bi_short_play_pop_rank_1d PARTITION(dt = '${date_var}')

with play_time_real as (
    select 
        regexp_replace(a.app_language ,'_h|_H|-h','-H')              app_language
        ,a.short_play_code
        ,sum(a.watch_cnt)                                             watch_cnt
        ,count(distinct if(a.episode = a.lock_begin, user_id,null))   acc_unlock_unt    
        ,count(distinct if(a.eff_watch_cnt > 0, user_id,null))            eff_watch_unt      
    from dwm.dwm_watch_user_play_time_real_1d  a
    left join dim.dim_short_play_id_info         b on a.short_play_code = b.short_play_code
    where  dt =  '${date_var}'
    group by 1,2
)
,play_time_real_td as  (
    select 
        regexp_replace(a.app_language ,'_h|_H|-h','-H')              app_language
        ,a.short_play_code
        ,bitmap_union_count(watch_unt)                                               reel_play_total_unt
        ,bitmap_union_count(end_episode_watch_unt)                                   finish_reel_play_total_unt
    from dws.dws_watch_short_play_td       a 
    where  dt =  '${date_var}'
    group by 1,2
)

,ad_impressions as  (
    select 
        regexp_replace(app_language ,'_h|_H|-h','-H')              app_language
        ,short_play_code
        ,sum(show_cnt)                                                          impressions_cnt
    from dwm.dwm_ad_user_ad_impressions_1d  a 
    where  dt =  '${date_var}'
    group by 1,2
)

,short_play_grow as (
   select
        regexp_replace(app_language ,'_h|_H|-h','-H')              app_language
        ,short_play_code
        ,sum(if(dt between date_sub('${date_var}',2)  and date_sub('${date_var}',0) ,watch_cnt,null))       cur_watch_cnt
        ,sum(if(dt between date_sub('${date_var}',3)  and date_sub('${date_var}',1) ,watch_cnt,null))       pre_watch_cnt
   from  dwm.dwm_watch_user_play_time_real_1d  a
   where a.dt between date_sub('${date_var}',3)  and '${date_var}'
   group by 1,2
)


, cost as (
    select
        regexp_replace(a.app_language ,'_h|_H|-h','-H')              app_language
        ,a.short_play_code
        ,sum(cost_amt     )  spend
        ,sum(click_cnt    )  clicks
        ,sum(impress_cnt  )  impressions
    from  dwm.dwm_ad_advert_place_cost_1d  a
    where  dt =  '${date_var}'
    group by 1,2
)

,unlock as (
   select
        get_json_object(a.event_extra,'$.reel_id') short_play_code
        ,regexp_replace(a.app_language ,'_h|_H|-h','-H')              app_language
        ,count(distinct if(cast(get_json_object(a.event_extra,'$.episode') as int) = cast(get_json_object(a.event_extra,'$.lock_begin') as int) + 1, a.user_id,null))      unlock_unt
   from  dwd.dwd_flow_app_event_all_view  a
   where a.dt =  '${date_var}' and event_name  in  ('episode_unlock_success', 'episode_unlock_ad_success', 'episode_unlock_free_success')
   group by 1,2
)
,like_click as (
   select
         get_json_object(a.event_extra,'$.reel_id') short_play_code
        ,regexp_replace(a.app_language ,'_h|_H|-h','-H')              app_language
        ,count(distinct if(event_name='like_click', a.user_id,null))                                                                     like_click_unt
   from  dwd.dwd_flow_app_event_all_view  a
   where a.dt =  '${date_var}' and event_name  =  'like_click'
   group by 1,2
)
,pay as (
    select 
      short_play_code
      ,regexp_replace(app_language ,'_h|_H|-h','-H')              app_language
      ,count(distinct if(is_order_user = 1 or is_subscription_user = 1, user_id,null)) pay_unt
      ,sum(all_income_fix_amt)                                                 all_income_fix_amt
      ,sum(ad_amt_fix)                                                         ad_amt_fix                      
    from  ads.ads_wide_user_order_subscrible_ad_1d
    where dt =  '${date_var}'
    group by 1,2
)

,search as (
    select  regexp_replace(app_language ,'_h|_H|-h','-H')              app_language
    ,short_play_code,sum(enter_cnt) * (floor(rand() * 10)%5 + 5) search_score
    from  dwm.dwm_watch_user_enter_reel_play_1d
    where dt =  '${date_var}' and page_from in ('search_result','all_search','search_recommend')
    group by 1,2
)




,temp1 as (

    select 
        app_language
        ,short_play_code
        ,spend
        ,if(watch_cnt         > 0,watch_cnt,null)  watch_cnt
        ,finish_reel_play_total_unt
        ,reel_play_total_unt
        ,if(finish_watch_rate > 0,finish_watch_rate,null)  finish_watch_rate
        ,pay_unt
        ,eff_watch_unt
        ,if(pay_rate          > 0,pay_rate,null)         pay_rate
        ,all_income_fix_amt
        ,if(avg_pay_amt       > 0,avg_pay_amt,null)      avg_pay_amt 
        ,ad_amt_fix
        ,impressions_cnt
        ,if(ad_k_amt          > 0,ad_k_amt,null)         ad_k_amt
        ,cur_watch_cnt
        ,pre_watch_cnt
        ,if(watch_grow_rate   > 0,watch_grow_rate,null)  watch_grow_rate
        ,clicks
        ,impressions
        ,if(ctr               > 0,ctr,null)              ctr
        ,unlock_unt
        ,acc_unlock_unt
        ,if(lock_rate         > 0,lock_rate,null)        lock_rate
        ,like_click_unt
        ,if(like_rate         > 0,like_rate,null)        like_rate
        ,search_score
    from (
        select 
            COALESCE(t1.app_language    ,t2.app_language   ,t3.app_language   ,t4.app_language   ,t5.app_language   ,t6.app_language   ,t7.app_language   ,t8.app_language   ,t9.app_language   ,'other')     app_language
            ,COALESCE(t1.short_play_code,t2.short_play_code,t3.short_play_code,t4.short_play_code,t5.short_play_code,t6.short_play_code,t7.short_play_code,t8.short_play_code,t9.short_play_code,0)  short_play_code
            
            ,sum(t5.spend)                                                                                                spend
            ,sum(t1.watch_cnt)                                                                                            watch_cnt

            ,max(t2.finish_reel_play_total_unt)                                                                           finish_reel_play_total_unt
            ,max(t2.reel_play_total_unt)                                                                                  reel_play_total_unt
            ,max(t2.finish_reel_play_total_unt)/max(t2.reel_play_total_unt)                                               finish_watch_rate

            ,max(t8.pay_unt)                                                                                              pay_unt
            ,max(t1.eff_watch_unt)                                                                                        eff_watch_unt
            ,max(t8.pay_unt)/max(t1.eff_watch_unt)                                                                        pay_rate


            ,sum(t8.all_income_fix_amt)                                                                                   all_income_fix_amt
            ,sum(t8.all_income_fix_amt)/max(t1.watch_cnt)                                                                 avg_pay_amt


            ,sum(t8.ad_amt_fix)                                                                                           ad_amt_fix
            ,sum(t3.impressions_cnt)                                                                                      impressions_cnt
            ,sum(t8.ad_amt_fix)/sum(t3.impressions_cnt) * 1000                                                            ad_k_amt


            ,sum(t4.cur_watch_cnt)                                                                                        cur_watch_cnt
            ,sum(t4.pre_watch_cnt)                                                                                        pre_watch_cnt
            ,(sum(t4.cur_watch_cnt) - sum(t4.pre_watch_cnt))/sum(t4.pre_watch_cnt)                                        watch_grow_rate

            ,sum(t5.clicks)                                                                                               clicks
            ,sum(t5.impressions)                                                                                          impressions
            ,sum(t5.clicks)/sum(t5.impressions)                                                                           ctr



            ,max(t6.unlock_unt)                                                                                           unlock_unt
            ,max(t1.acc_unlock_unt)                                                                                       acc_unlock_unt
            ,max(t6.unlock_unt)/max(t1.acc_unlock_unt)                                                                    lock_rate


            ,max(t7.like_click_unt)                                                                                       like_click_unt
            ,max(t7.like_click_unt)/max(t1.watch_cnt)                                                                     like_rate


            ,max(t9.search_score)                                                                                         search_score
        from      play_time_real           t1   
        full join play_time_real_td        t2   on  t1.short_play_code = t2.short_play_code and t1.app_language = t2.app_language
        full join ad_impressions           t3   on  t1.short_play_code = t3.short_play_code and t1.app_language = t3.app_language
        full join short_play_grow          t4   on  t1.short_play_code = t4.short_play_code and t1.app_language = t4.app_language 
        full join cost                     t5   on  t1.short_play_code = t5.short_play_code and t1.app_language = t5.app_language 
        full join unlock                   t6   on  t1.short_play_code = t6.short_play_code and t1.app_language = t6.app_language
        full join like_click               t7   on  t1.short_play_code = t7.short_play_code and t1.app_language = t7.app_language 
        full join pay                      t8   on  t1.short_play_code = t8.short_play_code and t1.app_language = t8.app_language
        full join search                   t9   on  t1.short_play_code = t9.short_play_code and t1.app_language = t9.app_language
        group by 1,2
    )  t
)


,temp2 as (
        select 
            app_language
            ,percentile_cont(if(watch_cnt > 30,watch_cnt,null) ,0.25)                   watch_q1_cnt
            ,percentile_cont(if(watch_cnt > 30,watch_cnt,null) ,0.5)                    watch_q2_cnt
            ,percentile_cont(if(watch_cnt > 30,watch_cnt,null) ,0.75)                   watch_q3_cnt
            ,percentile_cont(if(watch_cnt > 30,watch_cnt,null) ,1)                      watch_q4_cnt

            ,percentile_cont(if(finish_watch_rate > 0, finish_watch_rate,null) ,0.25)   finish_watch_q1_rate
            ,percentile_cont(if(finish_watch_rate > 0, finish_watch_rate,null) ,0.5)    finish_watch_q2_rate
            ,percentile_cont(if(finish_watch_rate > 0, finish_watch_rate,null) ,0.75)   finish_watch_q3_rate
            ,percentile_cont(if(finish_watch_rate > 0, finish_watch_rate,null) ,1)      finish_watch_q4_rate

            ,percentile_cont(if(pay_rate>0,pay_rate,null),0.25)                         pay_q1_rate
            ,percentile_cont(if(pay_rate>0,pay_rate,null),0.5)                          pay_q2_rate
            ,percentile_cont(if(pay_rate>0,pay_rate,null),0.75)                         pay_q3_rate
            ,percentile_cont(if(pay_rate>0,pay_rate,null),1)                            pay_q4_rate

            ,percentile_cont(if(avg_pay_amt > 0 ,avg_pay_amt,null),0.25)                avg_pay_q1_amt
            ,percentile_cont(if(avg_pay_amt > 0 ,avg_pay_amt,null),0.5)                 avg_pay_q2_amt
            ,percentile_cont(if(avg_pay_amt > 0 ,avg_pay_amt,null),0.75)                avg_pay_q3_amt
            ,percentile_cont(if(avg_pay_amt > 0 ,avg_pay_amt,null),1)                   avg_pay_q4_amt

            ,percentile_cont(if(ad_k_amt >0, ad_k_amt,null),0.25)                       ad_k_q1_amt
            ,percentile_cont(if(ad_k_amt >0, ad_k_amt,null),0.5)                        ad_k_q2_amt
            ,percentile_cont(if(ad_k_amt >0, ad_k_amt,null),0.75)                       ad_k_q3_amt
            ,percentile_cont(if(ad_k_amt >0, ad_k_amt,null),1)                          ad_k_q4_amt

            ,percentile_cont(if(watch_grow_rate > 0,watch_grow_rate,null),0.25)         watch_grow_q1_rate
            ,percentile_cont(if(watch_grow_rate > 0,watch_grow_rate,null),0.5)          watch_grow_q2_rate
            ,percentile_cont(if(watch_grow_rate > 0,watch_grow_rate,null),0.75)         watch_grow_q3_rate
            ,percentile_cont(if(watch_grow_rate > 0,watch_grow_rate,null),1)            watch_grow_q4_rate

            ,percentile_cont(if(ctr > 0,ctr,null),0.25)                                 ctr_q1_rate
            ,percentile_cont(if(ctr > 0,ctr,null),0.5)                                  ctr_q2_rate
            ,percentile_cont(if(ctr > 0,ctr,null),0.75)                                 ctr_q3_rate
            ,percentile_cont(if(ctr > 0,ctr,null),1)                                    ctr_q4_rate

            ,percentile_cont(if(lock_rate > 0,lock_rate,null),0.25)                     lock_q1_rate
            ,percentile_cont(if(lock_rate > 0,lock_rate,null),0.5)                      lock_q2_rate
            ,percentile_cont(if(lock_rate > 0,lock_rate,null),0.75)                     lock_q3_rate
            ,percentile_cont(if(lock_rate > 0,lock_rate,null),1)                        lock_q4_rate

            ,percentile_cont(if(like_rate > 0,like_rate,null),0.25)                     like_q1_rate
            ,percentile_cont(if(like_rate > 0,like_rate,null),0.5)                      like_q2_rate
            ,percentile_cont(if(like_rate > 0,like_rate,null),0.75)                     like_q3_rate
            ,percentile_cont(if(like_rate > 0,like_rate,null),1)                        like_q4_rate
        from temp1
        group by 1
)



, temp3 as (
    select 
         temp1.*
        ,temp2.watch_q1_cnt
        ,temp2.watch_q2_cnt
        ,temp2.watch_q3_cnt
        ,temp2.watch_q4_cnt

        ,temp2.finish_watch_q1_rate
        ,temp2.finish_watch_q2_rate
        ,temp2.finish_watch_q3_rate
        ,temp2.finish_watch_q4_rate

        ,temp2.pay_q1_rate
        ,temp2.pay_q2_rate
        ,temp2.pay_q3_rate
        ,temp2.pay_q4_rate

        ,temp2.avg_pay_q1_amt
        ,temp2.avg_pay_q2_amt
        ,temp2.avg_pay_q3_amt
        ,temp2.avg_pay_q4_amt

        ,temp2.ad_k_q1_amt
        ,temp2.ad_k_q2_amt
        ,temp2.ad_k_q3_amt
        ,temp2.ad_k_q4_amt

        ,temp2.watch_grow_q1_rate
        ,temp2.watch_grow_q2_rate
        ,temp2.watch_grow_q3_rate
        ,temp2.watch_grow_q4_rate

        ,temp2.ctr_q1_rate
        ,temp2.ctr_q2_rate
        ,temp2.ctr_q3_rate
        ,temp2.ctr_q4_rate

        ,temp2.lock_q1_rate
        ,temp2.lock_q2_rate
        ,temp2.lock_q3_rate
        ,temp2.lock_q4_rate

        ,temp2.like_q1_rate
        ,temp2.like_q2_rate
        ,temp2.like_q3_rate
        ,temp2.like_q4_rate


        ,(((rank() over(PARTITION by temp1.app_language order by watch_cnt         asc NULLS LAST)) - 1 ) + ((count(watch_cnt)         over(PARTITION by temp1.app_language,watch_cnt)        ) + 1)/2)     /count(watch_cnt)          over(PARTITION by temp1.app_language)    watch_percent
        ,(((rank() over(PARTITION by temp1.app_language order by finish_watch_rate asc NULLS LAST)) - 1 ) + ((count(finish_watch_rate) over(PARTITION by temp1.app_language,finish_watch_rate)) + 1)/2)     /count(finish_watch_rate)  over(PARTITION by temp1.app_language)    finish_watch_percent
        ,(((rank() over(PARTITION by temp1.app_language order by pay_rate          asc NULLS LAST)) - 1 ) + ((count(pay_rate)          over(PARTITION by temp1.app_language,pay_rate)         ) + 1)/2)     /count(pay_rate)           over(PARTITION by temp1.app_language)    pay_percent
        ,(((rank() over(PARTITION by temp1.app_language order by avg_pay_amt       asc NULLS LAST)) - 1 ) + ((count(avg_pay_amt)       over(PARTITION by temp1.app_language,avg_pay_amt)      ) + 1)/2)     /count(avg_pay_amt)        over(PARTITION by temp1.app_language)    avg_pay_percent
        ,(((rank() over(PARTITION by temp1.app_language order by ad_k_amt          asc NULLS LAST)) - 1 ) + ((count(ad_k_amt)          over(PARTITION by temp1.app_language,ad_k_amt)         ) + 1)/2)     /count(ad_k_amt)           over(PARTITION by temp1.app_language)    ad_k_percent
        ,(((rank() over(PARTITION by temp1.app_language order by watch_grow_rate   asc NULLS LAST)) - 1 ) + ((count(watch_grow_rate)   over(PARTITION by temp1.app_language,watch_grow_rate)  ) + 1)/2)     /count(watch_grow_rate)    over(PARTITION by temp1.app_language)    watch_grow_percent
        ,(((rank() over(PARTITION by temp1.app_language order by ctr               asc NULLS LAST)) - 1 ) + ((count(ctr)               over(PARTITION by temp1.app_language,ctr)              ) + 1)/2)     /count(ctr)                over(PARTITION by temp1.app_language)    ctr_percent
        ,(((rank() over(PARTITION by temp1.app_language order by lock_rate         asc NULLS LAST)) - 1 ) + ((count(lock_rate)         over(PARTITION by temp1.app_language,lock_rate)        ) + 1)/2)     /count(lock_rate)          over(PARTITION by temp1.app_language)    lock_percent
        ,(((rank() over(PARTITION by temp1.app_language order by like_rate         asc NULLS LAST)) - 1 ) + ((count(like_rate)         over(PARTITION by temp1.app_language,like_rate)        ) + 1)/2)     /count(like_rate)          over(PARTITION by temp1.app_language)    like_percent
        ,now()
    from temp1
    left join  temp2     on temp1.app_language = temp2.app_language
)





select  '${date_var}'  dt
        ,app_language
        ,short_play_code
        ,spend
        ,watch_cnt
        ,finish_reel_play_total_unt
        ,reel_play_total_unt
        ,finish_watch_rate
        ,pay_unt
        ,eff_watch_unt
        ,pay_rate
        ,all_income_fix_amt
        ,avg_pay_amt 
        ,ad_amt_fix
        ,impressions_cnt
        ,ad_k_amt
        ,cur_watch_cnt
        ,pre_watch_cnt
        ,watch_grow_rate
        ,clicks
        ,impressions
        ,ctr
        ,unlock_unt
        ,acc_unlock_unt
        ,lock_rate
        ,like_click_unt
        ,like_rate
        ,search_score

        ,watch_q1_cnt
        ,watch_q2_cnt
        ,watch_q3_cnt
        ,watch_q4_cnt

        ,finish_watch_q1_rate
        ,finish_watch_q2_rate
        ,finish_watch_q3_rate
        ,finish_watch_q4_rate

        ,pay_q1_rate
        ,pay_q2_rate
        ,pay_q3_rate
        ,pay_q4_rate

        ,avg_pay_q1_amt
        ,avg_pay_q2_amt
        ,avg_pay_q3_amt
        ,avg_pay_q4_amt

        ,ad_k_q1_amt
        ,ad_k_q2_amt
        ,ad_k_q3_amt
        ,ad_k_q4_amt

        ,watch_grow_q1_rate
        ,watch_grow_q2_rate
        ,watch_grow_q3_rate
        ,watch_grow_q4_rate

        ,ctr_q1_rate
        ,ctr_q2_rate
        ,ctr_q3_rate
        ,ctr_q4_rate

        ,lock_q1_rate
        ,lock_q2_rate
        ,lock_q3_rate
        ,lock_q4_rate

        ,like_q1_rate
        ,like_q2_rate
        ,like_q3_rate
        ,like_q4_rate

        ,if(watch_percent        >1,null,watch_percent)        watch_percent
        ,if(finish_watch_percent >1,null,finish_watch_percent) finish_watch_percent  
        ,if(pay_percent          >1,null,pay_percent)          pay_percent
        ,if(avg_pay_percent      >1,null,avg_pay_percent)      avg_pay_percent
        ,if(ad_k_percent         >1,null,ad_k_percent)         ad_k_percent
        ,if(watch_grow_percent   >1,null,watch_grow_percent)   watch_grow_percent
        ,if(ctr_percent          >1,null,ctr_percent)          ctr_percent
        ,if(lock_percent         >1,null,lock_percent)         lock_percent
        ,if(like_percent         >1,null,like_percent)         like_percent
        ,now()

from temp3




/*
CREATE TABLE `ads_bi_short_play_pop_rank_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `app_language` varchar(20) NOT NULL COMMENT "APP_语言",
  `short_play_code` int(11) NOT NULL COMMENT "短剧CODE",
  `spend` decimal(20, 6) NULL COMMENT "消耗",
  `watch_cnt` int(11) NULL COMMENT "观看次数",
  `finish_reel_play_total_unt` int(11) NULL COMMENT "看完该剧的用户数",
  `reel_play_total_unt` int(11) NULL COMMENT "看过该剧的用户数",
  `finish_watch_rate` decimal(20, 6) NULL COMMENT "完播率",
  `pay_unt` int(11) NULL COMMENT "付费用户数",
  `eff_watch_unt` int(11) NULL COMMENT "有效播放人数",
  `pay_rate` decimal(20, 6) NULL COMMENT "付费率",
  `all_income_fix_amt` decimal(20, 6) NULL COMMENT "总付费金额",
  `avg_pay_amt` decimal(20, 6) NULL COMMENT "平均付费金额",
  `ad_amt_fix` decimal(20, 6) NULL COMMENT "广告收入",
  `impressions_cnt` int(11) NULL COMMENT "广告展示场景数",
  `ad_k_amt` decimal(20, 6) NULL COMMENT "每千次广告收入",
  `cur_watch_cnt` int(11) NULL COMMENT "最近3小时累计播放量",
  `pre_watch_cnt` int(11) NULL COMMENT "上一3小时累计播放量",
  `watch_grow_rate` decimal(20, 6) NULL COMMENT "播放增长率",
  `clicks` int(11) NULL COMMENT "点击数",
  `impressions` int(11) NULL COMMENT "场景数",
  `ctr` decimal(20, 6) NULL COMMENT "广告CTR",
  `unlock_unt` int(11) NULL COMMENT "卡点剧集解锁人数",
  `acc_unlock_unt` int(11) NULL COMMENT "触达卡点剧集解锁的人数",
  `lock_rate` decimal(20, 6) NULL COMMENT "卡点转化率",
  `like_click_unt` int(11) NULL COMMENT "点赞人数",
  `like_rate` decimal(20, 6) NULL COMMENT "点赞率",
  `search_score` int(11) NULL COMMENT "搜索分",
  `watch_q1_cnt` decimal(20, 6) NULL COMMENT "播放次数q1",
  `watch_q2_cnt` decimal(20, 6) NULL COMMENT "播放次数q2",
  `watch_q3_cnt` decimal(20, 6) NULL COMMENT "播放次数q3",
  `watch_q4_cnt` decimal(20, 6) NULL COMMENT "播放次数q4",
  `finish_watch_q1_rate` decimal(20, 6) NULL COMMENT "完播率q1",
  `finish_watch_q2_rate` decimal(20, 6) NULL COMMENT "完播率q2",
  `finish_watch_q3_rate` decimal(20, 6) NULL COMMENT "完播率q3",
  `finish_watch_q4_rate` decimal(20, 6) NULL COMMENT "完播率q4",
  `pay_q1_rate` decimal(20, 6) NULL COMMENT "付费率q1",
  `pay_q2_rate` decimal(20, 6) NULL COMMENT "付费率q2",
  `pay_q3_rate` decimal(20, 6) NULL COMMENT "付费率q3",
  `pay_q4_rate` decimal(20, 6) NULL COMMENT "付费率q4",
  `avg_pay_q1_amt` decimal(20, 6) NULL COMMENT "平均付费金额q1",
  `avg_pay_q2_amt` decimal(20, 6) NULL COMMENT "平均付费金额q2",
  `avg_pay_q3_amt` decimal(20, 6) NULL COMMENT "平均付费金额q3",
  `avg_pay_q4_amt` decimal(20, 6) NULL COMMENT "平均付费金额q4",
  `ad_k_q1_amt` decimal(20, 6) NULL COMMENT "每千次广告收入q1",
  `ad_k_q2_amt` decimal(20, 6) NULL COMMENT "每千次广告收入q2",
  `ad_k_q3_amt` decimal(20, 6) NULL COMMENT "每千次广告收入q3",
  `ad_k_q4_amt` decimal(20, 6) NULL COMMENT "每千次广告收入q4",
  `watch_grow_q1_rate` decimal(20, 6) NULL COMMENT "播放增长率q1",
  `watch_grow_q2_rate` decimal(20, 6) NULL COMMENT "播放增长率q2",
  `watch_grow_q3_rate` decimal(20, 6) NULL COMMENT "播放增长率q3",
  `watch_grow_q4_rate` decimal(20, 6) NULL COMMENT "播放增长率q4",
  `ctr_q1_rate` decimal(20, 6) NULL COMMENT "广告CTRq1",
  `ctr_q2_rate` decimal(20, 6) NULL COMMENT "广告CTRq2",
  `ctr_q3_rate` decimal(20, 6) NULL COMMENT "广告CTRq3",
  `ctr_q4_rate` decimal(20, 6) NULL COMMENT "广告CTRq4",
  `lock_q1_rate` decimal(20, 6) NULL COMMENT "卡点转化率q1",
  `lock_q2_rate` decimal(20, 6) NULL COMMENT "卡点转化率q2",
  `lock_q3_rate` decimal(20, 6) NULL COMMENT "卡点转化率q3",
  `lock_q4_rate` decimal(20, 6) NULL COMMENT "卡点转化率q4",
  `like_q1_rate` decimal(20, 6) NULL COMMENT "点赞率q1",
  `like_q2_rate` decimal(20, 6) NULL COMMENT "点赞率q2",
  `like_q3_rate` decimal(20, 6) NULL COMMENT "点赞率q3",
  `like_q4_rate` decimal(20, 6) NULL COMMENT "点赞率q4",
  `watch_percent` decimal(20, 6) NULL COMMENT "播放百分位标准化",
  `finish_watch_percent` decimal(20, 6) NULL COMMENT "完播率百分位标准化",
  `pay_percent` decimal(20, 6) NULL COMMENT "付费率百分位标准化",
  `avg_pay_percent` decimal(20, 6) NULL COMMENT "平均付费金额百分位标准化",
  `ad_k_percent` decimal(20, 6) NULL COMMENT "每千次广告收入百分位标准化",
  `watch_grow_percent` decimal(20, 6) NULL COMMENT "播放增长率百分位标准化",
  `ctr_percent` decimal(20, 6) NULL COMMENT "广告CTR百分位标准化",
  `lock_percent` decimal(20, 6) NULL COMMENT "卡点转化率百分位标准化",
  `like_percent` decimal(20, 6) NULL COMMENT "点赞率百分位标准化",
  `etl_time` datetime NULL COMMENT "更新时间"
) ENGINE=OLAP 
PRIMARY KEY(`dt`, `app_language`, `short_play_code`)
COMMENT "短剧热度值｜短剧排行榜 - 产品需求说明"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`, `app_language`, `short_play_code`) BUCKETS 5 


*/